package io.checkersai.checkers_ai

import android.content.Context
import android.content.SharedPreferences
import android.graphics.Rect
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import org.json.JSONArray
import org.json.JSONObject
import java.util.concurrent.Executors
import kotlin.math.abs
import kotlin.math.max

data class ArrowSettings(
    var showPanel: Boolean = true,
    var showArrow: Boolean = true,
    var color: Int = 0xFFFFB300.toInt(),
    var thicknessDp: Float = 6f,
    var alpha: Float = 0.88f
)

data class AnalysisSettings(
    var side: String = "auto",            // auto | white | black
    var fps: Int = 3,
    var searchDepth: Int = 12,
    var searchTimeMs: Int = 2500,
    var autoPlay: Boolean = false,        // accessibility bot taps the recommended move for the user
    var arrow: ArrowSettings = ArrowSettings()
)

data class OverlayUpdate(
    val active: Boolean,
    val board: BoardRect?,
    val physicalCells: Array<Piece>,
    val flipped: Boolean,
    val pathSquares: List<Int>,
    val showArrow: Boolean,
    val arrow: ArrowSettings,
    val recognitionConfidence: Double
)

/** Single source of truth for capture -> vision -> engine -> panel/arrow. */
object AnalysisController {
    interface Listener {
        fun onState(json: String)
    }

    interface OverlayHost {
        fun onOverlayUpdate(update: OverlayUpdate, state: JSONObject)
        fun onServiceShouldStop()
    }

    private val lock = Any()
    private val main = Handler(Looper.getMainLooper())
    private val engineExecutor = Executors.newSingleThreadExecutor { r -> Thread(r, "checkers-engine").apply { isDaemon = true } }
    private val bridge = EngineBridge()
    private lateinit var prefs: SharedPreferences
    private lateinit var appContext: Context
    private var displayDensity = 1f

    /** How long a previously stable position survives uncertain frames. */
    private const val GRACE_MS = 1100L
    private const val HISTORY_LIMIT = 24
    private const val MASK_FADE_MS = 800L

    private const val KEY_STOPPED = "statusStopped"
    private const val KEY_RECOGNITION = "statusRecognition"
    private const val KEY_ACTIVE = "statusActive"
    private const val KEY_MANUAL_TURN = "statusManualTurn"
    private const val KEY_HIDDEN = "statusHidden"
    private const val KEY_RECOGNITION_FAILED = "statusRecognitionFailed"

    @Volatile
    var listener: Listener? = null

    @Volatile
    var overlayHost: OverlayHost? = null

    var settings = AnalysisSettings()
        private set

    // Pipeline state (guarded by lock).
    private var active = false
    private var captureWidth = 0
    private var captureHeight = 0
    private var captureStamp = 0L

    private var stablePhysical: Array<Piece>? = null
    private var stableLogical: Array<Piece>? = null
    private var stableSignature: String? = null
    // Last position accepted before an uncertain stretch. Unlike stable* it
    // survives long blips (overlay redraw, animation, flash) so the next
    // stable frame is still matched as a legal move from the known position
    // instead of being treated as a fresh mid-game join. Cleared only when
    // tracking itself restarts (new session, resize, restart, side change).
    private var lastAcceptedLogical: Array<Piece>? = null
    private var lastAcceptedSignature: String? = null
    private var lastAcceptedTurn: Boolean? = null
    private var stableConfidence: DoubleArray = DoubleArray(64)
    private var stableBoard: BoardRect? = null
    private var stableOverall = 0.0
    private var stableAt = 0L

    private var orientationFlipped = false
    private var autoFlipped: Boolean? = null
    private var turnWhite: Boolean? = null
    private var manualTurn: Boolean? = null
    private var needsManualTurn = false

    private var pendingSignature: String? = null
    private var pendingSince = 0L
    private var pendingCount = 0
    private var uncertainSince = 0L
    private var currentStableValid = false
    private var boardSeen = false
    private var lastBoardRect: BoardRect? = null
    private var lastDetectionScore = 0.0

    private var requestSeq = 0
    private var activeToken: String? = null
    private var lastAnalyzedKey: String? = null
    private var engineSearching = false
    private var engineError: String? = null
    private var recommendation: JSONObject? = null
    private var legalMoves: JSONArray = JSONArray()
    private var engineLastDepth = 0
    private var engineLastScore: Int? = null
    private var engineLastElapsed = 0L
    private var engineNodes = 0L

    private var lastCaptureMs = 0L
    private var lastVisionMs = 0L
    private var lastEngineMs = 0L
    private var lastOverlayMs = 0L
    private var lastStatus = KEY_STOPPED
    private var lastError: String? = null
    private var frameSizeKnown = false
    private var lastFrameAt = 0L
    private var framesSeen = 0
    private var lastPositionKey = ""
    private val history = ArrayDeque<JSONObject>()

    // Accessibility auto-play state.
    private var accessibilityReady = false
    private var appVisible = false
    private var autoPlayLastKey: String? = null
    private var autoPlayLastAt = 0L
    private var autoPlayLastBoard: String? = null

    // Own-arrow geometry cache for masking our overlay out of captured frames.
    private data class MaskEntry(val key: String, val mask: ArrowMask, val at: Long)
    private var currentMaskKey: String? = null
    private var currentMask: ArrowMask? = null
    private val fadingMasks = ArrayList<MaskEntry>()

    fun init(context: Context) {
        if (::prefs.isInitialized) return
        appContext = context.applicationContext
        displayDensity = appContext.resources.displayMetrics.density.takeIf { it > 0f } ?: 1f
        prefs = appContext.getSharedPreferences("checkers_ai_native", Context.MODE_PRIVATE)
        NativeStrings.init(appContext)
        loadSettingsLocked()
        loadHistoryLocked()
        accessibilityReady = PeshkaAccessibilityService.isConnected()
    }

    private fun loadSettingsLocked() {
        val s = AnalysisSettings()
        s.side = prefs.getString("side", "auto") ?: "auto"
        s.fps = prefs.getInt("fps", 3).coerceIn(2, 5)
        s.searchDepth = prefs.getInt("depth", 12).coerceIn(1, 30)
        s.searchTimeMs = prefs.getInt("time", 2500).coerceIn(200, 10000)
        s.autoPlay = prefs.getBoolean("auto_play", false)
        s.arrow.showPanel = prefs.getBoolean("show_panel", true)
        s.arrow.showArrow = prefs.getBoolean("show_arrow", true)
        s.arrow.color = prefs.getInt("arrow_color", 0xFFFFB300.toInt())
        s.arrow.thicknessDp = prefs.getFloat("arrow_thickness", 6f).coerceIn(2f, 16f)
        s.arrow.alpha = prefs.getFloat("arrow_alpha", 0.88f).coerceIn(0.15f, 1f)
        settings = s
    }

    private fun loadHistoryLocked() {
        history.clear()
        val raw = prefs.getString("history", null) ?: return
        try {
            val arr = JSONArray(raw)
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                if (o.optString("signature").isEmpty()) continue
                history.addLast(o)
                if (history.size >= HISTORY_LIMIT) break
            }
        } catch (_: Throwable) {
            history.clear()
        }
    }

    private fun persistHistoryLocked() {
        try {
            prefs.edit().putString("history", JSONArray(history.toList()).toString()).apply()
        } catch (_: Throwable) {
        }
    }

    private fun recordHistoryLocked(entry: JSONObject) {
        history.addFirst(entry)
        while (history.size > HISTORY_LIMIT) history.removeLast()
        persistHistoryLocked()
    }

    private fun saveSettingsLocked() {
        prefs.edit()
            .putString("side", settings.side)
            .putInt("fps", settings.fps)
            .putInt("depth", settings.searchDepth)
            .putInt("time", settings.searchTimeMs)
            .putBoolean("auto_play", settings.autoPlay)
            .putBoolean("show_panel", settings.arrow.showPanel)
            .putBoolean("show_arrow", settings.arrow.showArrow)
            .putInt("arrow_color", settings.arrow.color)
            .putFloat("arrow_thickness", settings.arrow.thicknessDp)
            .putFloat("arrow_alpha", settings.arrow.alpha)
            .remove("only_my_moves")
            .apply()
    }

    fun updateSettings(json: JSONObject) {
        synchronized(lock) {
            val oldSide = settings.side
            val oldDepth = settings.searchDepth
            val oldTime = settings.searchTimeMs
            val oldAutoPlay = settings.autoPlay
            if (json.has("side")) settings.side = json.getString("side").let { if (it == "white" || it == "black") it else "auto" }
            if (json.has("fps")) settings.fps = json.getInt("fps").coerceIn(2, 5)
            if (json.has("depth")) settings.searchDepth = json.getInt("depth").coerceIn(1, 30)
            if (json.has("timeMs")) settings.searchTimeMs = json.getInt("timeMs").coerceIn(200, 10000)
            if (json.has("autoPlay")) settings.autoPlay = json.getBoolean("autoPlay")
            if (json.has("showPanel")) settings.arrow.showPanel = json.getBoolean("showPanel")
            if (json.has("showArrow")) settings.arrow.showArrow = json.getBoolean("showArrow")
            if (json.has("arrowColor")) settings.arrow.color = json.getInt("arrowColor")
            if (json.has("arrowThickness")) settings.arrow.thicknessDp = json.getDouble("arrowThickness").toFloat().coerceIn(2f, 16f)
            if (json.has("arrowAlpha")) settings.arrow.alpha = json.getDouble("arrowAlpha").toFloat().coerceIn(0.15f, 1f)
            if (json.has("language")) NativeStrings.setLanguage(json.getString("language"))
            saveSettingsLocked()
            if (oldAutoPlay && !settings.autoPlay) {
                resetAutoPlayLocked(cancelPending = true)
            }
            if (oldSide != settings.side) {
                resetTrackingLocked()
                if (active) lastStatus = KEY_RECOGNITION
            } else if ((oldDepth != settings.searchDepth || oldTime != settings.searchTimeMs) &&
                active && currentStableValid
            ) {
                val logical = stableLogical
                val sig = stableSignature
                val tw = turnWhite
                if (logical != null && sig != null && tw != null) {
                    if (hintHiddenLocked(tw)) {
                        cancelEngineLocked()
                        recommendation = null
                        legalMoves = JSONArray()
                        lastAnalyzedKey = null
                        lastStatus = KEY_HIDDEN
                        notifyStateLocked()
                    } else {
                        lastAnalyzedKey = null
                        startEngineLocked(logical, tw, sig)
                    }
                    return
                }
            }
            if (settings.autoPlay) maybeAutoPlayLocked()
            notifyStateLocked()
        }
    }

    fun settingsJson(): JSONObject = synchronized(lock) {
        JSONObject().apply {
            put("side", settings.side)
            put("fps", settings.fps)
            put("depth", settings.searchDepth)
            put("timeMs", settings.searchTimeMs)
            put("autoPlay", settings.autoPlay)
            put("showPanel", settings.arrow.showPanel)
            put("showArrow", settings.arrow.showArrow)
            put("arrowColor", settings.arrow.color)
            put("arrowThickness", settings.arrow.thicknessDp.toDouble())
            put("arrowAlpha", settings.arrow.alpha.toDouble())
            put("language", NativeStrings.language())
        }
    }

    fun targetFps(): Int = synchronized(lock) { settings.fps }

    fun setLanguage(code: String) {
        synchronized(lock) {
            NativeStrings.setLanguage(code)
            if (active) notifyStateLocked()
        }
    }

    /** Called from FloatingPanelService after MediaProjection consent. */
    fun startSession(width: Int, height: Int, host: OverlayHost) {
        synchronized(lock) {
            active = true
            overlayHost = host
            captureWidth = width
            captureHeight = height
            frameSizeKnown = true
            resetTrackingLocked()
            lastStatus = KEY_RECOGNITION
            lastError = null
            framesSeen = 0
            notifyStateLocked()
        }
    }

    fun onFrameSizeChanged(width: Int, height: Int) {
        if (width <= 0 || height <= 0) return
        synchronized(lock) {
            if (width == captureWidth && height == captureHeight) return
            captureWidth = width
            captureHeight = height
            resetTrackingLocked()
            lastStatus = KEY_RECOGNITION
            notifyStateLocked()
        }
    }

    fun stopSession(stopService: Boolean = false) {
        var host: OverlayHost? = null
        synchronized(lock) {
            host = overlayHost
            if (!active && host == null) return
            active = false
            requestSeq++
            activeToken?.let { bridge.cancel(it) }
            activeToken = null
            engineSearching = false
            recommendation = null
            legalMoves = JSONArray()
            lastAnalyzedKey = null
            currentStableValid = false
            boardSeen = false
            lastAcceptedLogical = null
            lastAcceptedSignature = null
            lastAcceptedTurn = null
            lastStatus = KEY_STOPPED
            resetAutoPlayLocked(cancelPending = true)
            cancelEngineLocked()
            val state = internalStateLocked()
            val overlay = latestOverlayLocked()
            val json = state.toString()
            overlayHost = null
            main.post {
                listener?.onState(json)
                host?.onOverlayUpdate(overlay, state)
                if (stopService) host?.onServiceShouldStop()
            }
        }
    }

    private fun resetTrackingLocked() {
        resetAutoPlayLocked(cancelPending = true)
        cancelEngineLocked()
        recommendation = null
        stablePhysical = null; stableLogical = null; stableSignature = null
        lastAcceptedLogical = null; lastAcceptedSignature = null; lastAcceptedTurn = null
        stableConfidence = DoubleArray(64)
        stableBoard = null
        stableOverall = 0.0
        stableAt = 0L
        pendingSignature = null
        pendingSince = 0L
        pendingCount = 0
        currentStableValid = false
        boardSeen = false
        lastBoardRect = null
        lastDetectionScore = 0.0
        uncertainSince = 0L
        orientationFlipped = false
        autoFlipped = null
        turnWhite = null
        manualTurn = null
        needsManualTurn = false
        lastAnalyzedKey = null
        engineError = null
        legalMoves = JSONArray()
        lastError = null
        engineLastDepth = 0; engineLastScore = null; engineLastElapsed = 0; engineNodes = 0
    }

    fun onFrame(frame: FrameData) {
        val arrowMasks = synchronized(lock) {
            if (!active) return
            // Never analyse our own app's UI: the offline board would be
            // recognised as a foreign game and fight the overlay.
            if (appVisible) return
            if (frame.width != captureWidth || frame.height != captureHeight) {
                captureWidth = frame.width; captureHeight = frame.height
                stablePhysical = null; stableLogical = null; stableSignature = null
                lastAcceptedLogical = null; lastAcceptedSignature = null; lastAcceptedTurn = null
                pendingSignature = null; pendingCount = 0
                currentStableValid = false
                recommendation = null
                lastAnalyzedKey = null
                requestSeq++
                activeToken?.let { bridge.cancel(it) }
                activeToken = null
                engineSearching = false
                resetAutoPlayLocked(cancelPending = true)
            }
            framesSeen++
            lastFrameAt = SystemClock.elapsedRealtime()
            lastCaptureMs = frame.captureMs
            updateArrowMasksLocked(SystemClock.elapsedRealtime())
        }
        val (rect, detScore) = BoardDetector.detect(frame)
        val visionStart = SystemClock.elapsedRealtime()
        if (rect == null) {
            synchronized(lock) {
                if (!active || appVisible) return
                lastBoardRect = null
                lastDetectionScore = detScore
                onUncertainFrameLocked(KEY_RECOGNITION, boardFound = false)
            }
            return
        }
        val rec = PieceClassifier.classify(frame, rect, arrowMasks)
        val visionEnd = SystemClock.elapsedRealtime()
        synchronized(lock) {
            if (!active || appVisible) return
            lastBoardRect = rect
            lastDetectionScore = detScore
            lastVisionMs = visionEnd - visionStart
            if (!rec.found || !rec.valid || rec.unknownCells > 0) {
                onUncertainFrameLocked(KEY_RECOGNITION, boardFound = true)
                return
            }
            val sig = PositionModel.signature(rec.physicalCells)
            val now = SystemClock.elapsedRealtime()
            if (sig == pendingSignature) {
                pendingCount++
            } else {
                pendingSignature = sig
                pendingCount = 1
                pendingSince = now
            }
            // Two identical frames at least 200 ms apart are stable enough for
            // a recommendation; at 3 fps this is the second consecutive frame.
            if (pendingCount >= 2 && now - pendingSince >= 200) {
                acceptStableLocked(rec, now)
            } else if (!currentStableValid) {
                lastStatus = KEY_RECOGNITION
            }
        }
    }

    private fun onUncertainFrameLocked(status: String, boardFound: Boolean) {
        val now = SystemClock.elapsedRealtime()
        if (uncertainSince == 0L) uncertainSince = now
        // Keep the last stable position, arrow and recommendation through
        // short blips (piece animation, selection halo, overlay re-render).
        if (currentStableValid && now - uncertainSince < GRACE_MS) {
            if (boardFound && !boardSeen) boardSeen = true
            return
        }

        val wasStable = currentStableValid
        val boardChanged = boardSeen != boardFound
        boardSeen = boardFound
        val alreadyUncertain = !wasStable &&
            lastStatus == status &&
            !boardChanged &&
            !needsManualTurn &&
            recommendation == null &&
            legalMoves.length() == 0
        if (alreadyUncertain) return

        if (wasStable) resetAutoPlayLocked(cancelPending = true)
        currentStableValid = false
        recommendation = null
        legalMoves = JSONArray()
        lastAnalyzedKey = null
        needsManualTurn = false
        requestSeq++
        activeToken?.let { bridge.cancel(it) }
        activeToken = null
        engineSearching = false
        engineError = null
        if (wasStable) {
            stablePhysical = null
            stableLogical = null
            stableSignature = null
            stableBoard = null
        }
        lastStatus = status
        notifyStateLocked()
    }

    private fun acceptStableLocked(rec: Recognition, now: Long) {
        val physical = rec.physicalCells.copyOf()
        val flipped = resolveFlippedLocked(physical)
        val logical = PositionModel.physicalToLogical(physical, flipped)
        if (!PositionModel.structurallyValid(logical)) {
            onUncertainFrameLocked(KEY_RECOGNITION_FAILED, boardFound = true)
            return
        }
        // Match against the last accepted position even if a long uncertain
        // stretch already cleared the visible stable snapshot.
        val prevLogical = lastAcceptedLogical ?: stableLogical
        val prevSignature = lastAcceptedSignature ?: stableSignature
        val prevTurn = lastAcceptedTurn ?: turnWhite
        val prevNeedsManual = needsManualTurn
        val wasStable = currentStableValid
        val currentSig = PositionModel.signature(logical)
        val isInitial = PositionModel.isInitial(logical)
        val samePosition = prevLogical != null && prevSignature == currentSig
        // Gold ring > pink > grey; grey polarity depends on the theme.
        val highlightTurn = inferTurnFromHighlight(
            physical, rec.highlighted, rec.captureHighlighted,
            rec.goldRingHighlighted, rec.warmTheme
        )

        var determinedTurn: Boolean? = null
        var transitionOk = true
        var matchedMove: EngineMove? = null
        var combinedPath = emptyList<Int>()
        if (isInitial) {
            determinedTurn = true
            manualTurn = null
        } else if (samePosition) {
            // Same board seen again: keep the established turn unless the user
            // explicitly overrode it, so pink/grey flicker cannot flip the queue.
            determinedTurn = manualTurn ?: prevTurn ?: highlightTurn
            if (determinedTurn == null) transitionOk = false
        } else if (prevLogical != null) {
            // A move happened: prefer a legal move (one or two plies) by the
            // side that was to move in the previous position, then fall back to
            // the other side/highlight.
            val transition = findTransitionLocked(prevLogical, logical, prevTurn)
            val mover = transition.first
            val moves = transition.second
            matchedMove = moves.firstOrNull()
            combinedPath = moves.flatMap { m ->
                if (m.path.size >= 2) m.path else listOf(m.from, m.to)
            }
            manualTurn = null
            determinedTurn = AnalysisLogic.resolveTransitionTurn(
                prevTurn = prevTurn,
                transitionMover = mover,
                matchedTwoPlies = moves.size >= 2,
                highlightTurn = highlightTurn
            )
            transitionOk = mover != null || highlightTurn != null
        } else {
            // First stable frame after starting analysis (joining mid-game):
            // manual choice, highlight color, then home-row advancement.
            determinedTurn = manualTurn ?: highlightTurn ?: inferTurnFromHomeRows(logical)
            if (determinedTurn == null) transitionOk = false
        }
        val needsManual = determinedTurn == null
        val changed = !samePosition || determinedTurn != prevTurn || prevNeedsManual != needsManual

        stablePhysical = physical
        stableLogical = logical
        stableSignature = currentSig
        lastAcceptedLogical = logical
        lastAcceptedSignature = currentSig
        lastAcceptedTurn = determinedTurn
        stableConfidence = rec.confidence.copyOf()
        stableBoard = rec.board
        stableOverall = rec.overallConfidence
        stableAt = now
        orientationFlipped = flipped
        turnWhite = determinedTurn
        needsManualTurn = needsManual
        currentStableValid = true
        boardSeen = true
        uncertainSince = 0L

        if (!samePosition) {
            val moveText = if (combinedPath.size >= 2) {
                combinedPath.joinToString(" → ") { PositionModel.sqToNotation(it) }
            } else ""
            val headSig = history.firstOrNull()?.optString("signature")
            if (headSig != currentSig) {
                val entry = JSONObject().apply {
                    put("time", System.currentTimeMillis())
                    put("signature", currentSig)
                    put("fen", PositionModel.toFen(logical, determinedTurn ?: true))
                    put("turn", if (determinedTurn == null) "unknown" else if (determinedTurn) "white" else "black")
                    put("pieces", rec.pieceCount)
                    put("confidence", rec.overallConfidence)
                    put("transitionOk", transitionOk)
                    put("move", moveText)
                    put("movePath", JSONArray(combinedPath))
                }
                recordHistoryLocked(entry)
            }
            resetAutoPlayLocked(cancelPending = true)
        } else if (changed) {
            // Turn correction on the same board: update the current history entry.
            history.firstOrNull()?.let { head ->
                if (head.optString("signature") == currentSig) {
                    head.put("turn", if (determinedTurn == null) "unknown" else if (determinedTurn) "white" else "black")
                    head.put("fen", PositionModel.toFen(logical, determinedTurn ?: true))
                    persistHistoryLocked()
                }
            }
        }

        if (determinedTurn == null) {
            cancelEngineLocked()
            recommendation = null
            legalMoves = JSONArray()
            lastAnalyzedKey = null
            val already = !changed && wasStable && prevNeedsManual && lastStatus == KEY_MANUAL_TURN
            if (!already) {
                lastStatus = KEY_MANUAL_TURN
                notifyStateLocked()
            }
            return
        }
        if (hintHiddenLocked(determinedTurn)) {
            val needsCancel = recommendation != null || engineSearching || legalMoves.length() > 0 || activeToken != null
            if (needsCancel) {
                cancelEngineLocked()
                recommendation = null
                legalMoves = JSONArray()
                lastAnalyzedKey = null
            }
            val already = !changed && wasStable && !needsCancel && lastStatus == KEY_HIDDEN
            if (!already) {
                recommendation = null
                legalMoves = JSONArray()
                lastAnalyzedKey = null
                lastStatus = KEY_HIDDEN
                notifyStateLocked()
            }
            return
        }
        if (changed || prevNeedsManual || (recommendation == null && !engineSearching && engineError == null)) {
            startEngineLocked(logical, determinedTurn, currentSig)
            return
        }
        maybeAutoPlayLocked()
    }

    private fun inferTurnFromHighlight(
        physical: Array<Piece>,
        highlighted: BooleanArray,
        captureHighlighted: BooleanArray,
        goldRingHighlighted: BooleanArray,
        warmTheme: Boolean
    ): Boolean? = AnalysisLogic.turnFromHighlight(
        physical, highlighted, captureHighlighted, goldRingHighlighted, warmTheme
    )

    private fun inferTurnFromHomeRows(logical: Array<Piece>): Boolean? =
        AnalysisLogic.turnFromHomeRows(logical)

    /** Hints are never shown on the opponent's turn. */
    private fun hintHiddenLocked(turn: Boolean? = turnWhite): Boolean =
        AnalysisLogic.hintHidden(settings.side, orientationFlipped, turn)

    private fun resolveFlippedLocked(physical: Array<Piece>): Boolean {
        when (settings.side) {
            "white" -> { autoFlipped = false; return false }
            "black" -> { autoFlipped = true; return true }
        }
        // Auto: initial layout gives an exact answer; otherwise use the half with more pieces.
        val initNormal = PositionModel.initialLogical(true)
        if (PositionModel.same(PositionModel.physicalToLogical(physical, false), initNormal)) {
            autoFlipped = false; return false
        }
        if (PositionModel.same(PositionModel.physicalToLogical(physical, true), initNormal)) {
            autoFlipped = true; return true
        }
        val existing = autoFlipped
        if (existing != null) return existing
        var bottomWhite = 0; var bottomBlack = 0; var topWhite = 0; var topBlack = 0
        for (r in 0..7) for (c in 0..7) {
            val p = physical[r * 8 + c]
            if (r >= 4) {
                if (p.isWhite) bottomWhite++ else if (p.isBlack) bottomBlack++
            } else {
                if (p.isWhite) topWhite++ else if (p.isBlack) topBlack++
            }
        }
        val bottomScore = bottomWhite - bottomBlack
        val flipped = when {
            bottomScore > 0 -> false
            bottomScore < 0 -> true
            else -> false
        }
        autoFlipped = flipped
        return flipped
    }

    private fun startEngineLocked(logical: Array<Piece>, turnWhiteNow: Boolean, signature: String) {
        val fen = PositionModel.toFen(logical, turnWhiteNow)
        val key = "$fen|$signature"
        if (key == lastAnalyzedKey && (engineSearching || recommendation != null)) {
            notifyStateLocked()
            return
        }
        cancelEngineLocked()
        lastAnalyzedKey = key
        recommendation = null
        engineError = null
        engineSearching = true
        engineLastDepth = 0; engineLastScore = null; engineLastElapsed = 0; engineNodes = 0
        lastStatus = KEY_ACTIVE
        val seq = ++requestSeq
        val token = "req-$seq"
        activeToken = token
        val depth = settings.searchDepth
        val timeMs = settings.searchTimeMs
        val moves = try {
            bridge.legalMoves(fen)
        } catch (_: Throwable) {
            emptyList()
        }
        legalMoves = JSONArray(moves.map { JSONObject().apply {
            put("notation", it.notation); put("path", JSONArray(it.path))
            put("from", it.from); put("to", it.to); put("captures", JSONArray(it.captures))
        } })
        notifyStateLocked()

        engineExecutor.execute {
            val started = SystemClock.elapsedRealtime()
            val result = try {
                bridge.bestMove(fen, depth, timeMs, token)
            } catch (t: Throwable) {
                EngineBestMove(ok = false, error = t.message ?: NativeStrings.get("engineErrorMsg"))
            }
            val took = SystemClock.elapsedRealtime() - started
            main.post { onEngineResult(seq, started, took, token, result, signature) }
        }
    }

    private fun cancelEngineLocked() {
        requestSeq++
        activeToken?.let { bridge.cancel(it) }
        activeToken = null
        engineSearching = false
    }

    private fun onEngineResult(seq: Int, started: Long, took: Long, token: String, result: EngineBestMove, signature: String) {
        synchronized(lock) {
            if (!active || seq != requestSeq || activeToken != token) return
            activeToken = null
            engineSearching = false
            lastEngineMs = took
            if (!result.ok) {
                recommendation = null
                engineError = result.error ?: NativeStrings.get("engineErrorMsg")
                lastError = engineError
                lastStatus = KEY_RECOGNITION_FAILED
                notifyStateLocked()
                return
            }
            recommendation = buildRecommendationLocked(result, signature)
            engineLastDepth = result.depth
            engineLastScore = result.score
            engineLastElapsed = result.elapsedMs
            engineNodes = result.nodes
            lastError = null
            engineError = null
            lastStatus = KEY_ACTIVE
            notifyStateLocked()
            main.post { synchronized(lock) { maybeAutoPlayLocked() } }
        }
    }

    /**
     * Finds the move (or a fast two-ply pair) from [from] producing [to],
     * preferring [preferredMover] (the side that was to move before).
     */
    private fun findTransitionLocked(
        from: Array<Piece>,
        to: Array<Piece>,
        preferredMover: Boolean?
    ): Pair<Boolean?, List<EngineMove>> = AnalysisLogic.findTransition(bridge, from, to, preferredMover)

    private fun buildRecommendationLocked(result: EngineBestMove, signature: String): JSONObject {
        val pathNames = (if (result.path.isNotEmpty()) result.path else listOf(result.from, result.to)).map { PositionModel.sqToNotation(it) }
        val display = pathNames.joinToString(" → ")
        return JSONObject().apply {
            put("notation", result.notation)
            put("display", display)
            put("from", result.from)
            put("to", result.to)
            put("fromName", result.fromName)
            put("toName", result.toName)
            put("path", JSONArray(result.path))
            put("pathNames", JSONArray(pathNames))
            put("captures", JSONArray(result.captures))
            put("promoted", result.promoted)
            put("score", result.score)
            put("scorePawns", result.score / 100.0)
            put("depth", result.depth)
            put("nodes", result.nodes)
            put("elapsedMs", result.elapsedMs)
            put("completed", result.completed)
            put("signature", signature)
            put("sideToMove", if (turnWhite == true) "white" else "black")
            put("mate", abs(result.score) >= 90000)
        }
    }

    fun flipTurn() {
        val next = synchronized(lock) {
            if (!active) return
            val cur = manualTurn ?: turnWhite
            if (cur == true) "black" else "white"
        }
        onTurnOverride(next)
    }

    fun onTurnOverride(turn: String?) {
        synchronized(lock) {
            if (!active) return
            resetAutoPlayLocked(cancelPending = true)
            if (turn == null) {
                manualTurn = null
                turnWhite = null
                lastAcceptedTurn = null
                needsManualTurn = true
                cancelEngineLocked()
                recommendation = null
                legalMoves = JSONArray()
                lastAnalyzedKey = null
                lastStatus = KEY_MANUAL_TURN
                notifyStateLocked()
                return
            }
            val tw = turn == "white"
            manualTurn = tw
            turnWhite = tw
            lastAcceptedTurn = tw
            needsManualTurn = false
            val logical = stableLogical
            val sig = stableSignature
            if (currentStableValid && logical != null && sig != null) {
                lastAnalyzedKey = null
                if (hintHiddenLocked(tw)) {
                    cancelEngineLocked()
                    recommendation = null
                    legalMoves = JSONArray()
                    lastStatus = KEY_HIDDEN
                    notifyStateLocked()
                } else {
                    startEngineLocked(logical, tw, sig)
                }
            } else {
                notifyStateLocked()
            }
        }
    }

    /** Reports a fatal capture/service problem after the session has stopped. */
    fun reportStoppedError(message: String) {
        synchronized(lock) {
            lastError = message
            lastStatus = message
            notifyStateLocked()
        }
    }

    fun stopAnalysis() {
        stopSession(false)
    }

    /**
     * Quick recognition restart requested from the floating panel: forget
     * the current pending/uncertain/transition history and start looking for
     * a stable board again without stopping MediaProjection or auto-play.
     */
    fun restartAnalysis() {
        synchronized(lock) {
            if (!active) return
            resetTrackingLocked()
            lastStatus = KEY_RECOGNITION
            lastError = null
            notifyStateLocked()
        }
    }

    /** Called when the accessibility service connects/disconnects or the app resumes. */
    fun refreshAccessibilityState() {
        var changed = false
        synchronized(lock) {
            val ready = PeshkaAccessibilityService.isConnected()
            if (ready != accessibilityReady) {
                accessibilityReady = ready
                changed = true
                if (!ready) {
                    autoPlayLastKey = null
                    autoPlayLastBoard = null
                }
            }
            if (settings.autoPlay && accessibilityReady) maybeAutoPlayLocked()
            if (changed) notifyStateLocked()
        }
    }

    /** Track whether our own Activity is in the foreground; analysis pauses there. */
    fun setAppVisible(visible: Boolean) {
        synchronized(lock) {
            appVisible = visible
            if (visible) {
                resetAutoPlayLocked(cancelPending = true)
            } else if (active) {
                // Returning to the game screen: re-detect the board fresh.
                resetTrackingLocked()
                lastStatus = KEY_RECOGNITION
                notifyStateLocked()
            }
        }
    }

    /** Accessibility service saw our own window become active. */
    fun onOwnAppForeground() {
        synchronized(lock) {
            appVisible = true
            resetAutoPlayLocked(cancelPending = true)
        }
    }

    private fun resetAutoPlayLocked(cancelPending: Boolean) {
        autoPlayLastKey = null
        autoPlayLastBoard = null
        if (cancelPending) PeshkaAccessibilityService.cancelAutoPlay()
    }

    private fun maybeAutoPlayLocked() {
        if (!active || !settings.autoPlay || !currentStableValid) return
        val sig = stableSignature ?: return
        // Tap the board where it is right now, not where it was when the
        // position became stable: the page may have scrolled.
        val board = lastBoardRect ?: stableBoard ?: return
        val tw = turnWhite ?: return
        if (autoPlayLastBoard != null && autoPlayLastBoard != sig) {
            autoPlayLastKey = null
        }
        autoPlayLastBoard = sig
        val rec = recommendation ?: return
        if (rec.optString("signature") != sig) return
        val arr = rec.optJSONArray("path") ?: return
        val path = (0 until arr.length()).map { arr.getInt(it) }
        if (path.size < 2) return
        val hidden = hintHiddenLocked(tw)
        val ownForeground = appVisible || PeshkaAccessibilityService.isOwnAppForeground()
        val now = SystemClock.elapsedRealtime()
        val stableAge = if (stableAt > 0L) now - stableAt else Long.MAX_VALUE
        val sinceLast = if (autoPlayLastAt > 0L) now - autoPlayLastAt else null
        val key = "$sig|${if (tw) "w" else "b"}|${path.joinToString(",")}"
        val can = AutoPlayLogic.canDispatch(
            active = active,
            autoPlay = settings.autoPlay,
            serviceReady = accessibilityReady && PeshkaAccessibilityService.isConnected(),
            ownAppForeground = ownForeground,
            stable = currentStableValid,
            stableAgeMs = stableAge,
            recommendationMatches = true,
            hintHidden = hidden,
            turnWhite = tw,
            pathLength = path.size,
            key = key,
            lastKey = autoPlayLastKey,
            sinceLastDispatchMs = sinceLast
        )
        if (!can) return
        val points = AutoPlayLogic.tapPoints(board, path, orientationFlipped)
        if (points.size < 2) return
        if (PeshkaAccessibilityService.dispatchTapPath(points, captureWidth, captureHeight)) {
            autoPlayLastKey = key
            autoPlayLastAt = now
        }
    }

    /**
     * Returns arrow masks for the currently drawn recommended arrow plus a
     * short tail of recently drawn arrows, so overlay pixels never leak into
     * piece classification.
     */
    private fun updateArrowMasksLocked(now: Long): List<ArrowMask> {
        val overlay = latestOverlayLocked()
        val thicknessDp = settings.arrow.thicknessDp.coerceIn(2f, 16f)
        val board = overlay.board
        val path = overlay.pathSquares
        val desiredKey = if (overlay.active && overlay.showArrow && board != null && path.size >= 2) {
            val b = "${board.left.toInt()},${board.top.toInt()},${board.size.toInt()}"
            "$b|${overlay.flipped}|${path.joinToString(",")}|$thicknessDp"
        } else null
        if (desiredKey != currentMaskKey) {
            val oldKey = currentMaskKey
            val oldMask = currentMask
            if (oldKey != null && oldMask != null) {
                fadingMasks.removeAll { it.key == oldKey }
                fadingMasks.add(MaskEntry(oldKey, oldMask, now))
                while (fadingMasks.size > 6) fadingMasks.removeAt(0)
            }
            currentMaskKey = desiredKey
            currentMask = if (desiredKey != null && board != null) {
                ArrowMask.forPath(
                    board = board,
                    path = path,
                    flipped = overlay.flipped,
                    thicknessPx = thicknessDp * displayDensity,
                    density = displayDensity,
                    marginPx = 1.5f * displayDensity
                )
            } else null
        }
        val out = ArrayList<ArrowMask>(1 + fadingMasks.size)
        currentMask?.let { out.add(it) }
        val it = fadingMasks.iterator()
        while (it.hasNext()) {
            val e = it.next()
            if (now - e.at > MASK_FADE_MS) it.remove() else out.add(e.mask)
        }
        return out
    }

    fun currentStateJson(): String = synchronized(lock) { internalStateLocked().toString() }

    private fun notifyStateLocked() {
        val state = internalStateLocked()
        val overlay = latestOverlayLocked()
        val json = state.toString()
        val host = overlayHost
        main.post {
            listener?.onState(json)
            if (host != null) {
                val t0 = SystemClock.elapsedRealtime()
                host.onOverlayUpdate(overlay, state)
                val took = SystemClock.elapsedRealtime() - t0
                synchronized(lock) { lastOverlayMs = took }
            }
        }
    }

    private fun latestOverlayLocked(): OverlayUpdate {
        val rect = stableBoard
        val physical = stablePhysical
        if (rect == null || physical == null || !currentStableValid) {
            return OverlayUpdate(
                active = active, board = null, physicalCells = PositionModel.emptyBoard(),
                flipped = orientationFlipped, pathSquares = emptyList(),
                showArrow = settings.arrow.showArrow, arrow = settings.arrow.copy(),
                recognitionConfidence = 0.0
            )
        }
        val hidden = hintHiddenLocked(turnWhite)
        val rec = if (currentStableValid && settings.arrow.showArrow && !hidden) recommendation else null
        val path = if (rec != null) {
            val arr = rec.optJSONArray("path")
            if (arr != null) (0 until arr.length()).map { arr.getInt(it) } else emptyList()
        } else emptyList()
        val visibleRec = rec != null && rec.optString("signature") == stableSignature
        return OverlayUpdate(
            active = active, board = rect, physicalCells = physical.copyOf(), flipped = orientationFlipped,
            pathSquares = if (visibleRec) path else emptyList(),
            showArrow = settings.arrow.showArrow && visibleRec,
            arrow = settings.arrow.copy(), recognitionConfidence = stableOverall
        )
    }

    /** Maps a stored status key to the current language (passes through raw). */
    private fun localizedStatus(status: String): String = NativeStrings.get(status)

    private fun internalStateLocked(): JSONObject {
        val s = JSONObject()
        s.put("active", active)
        s.put("accessibilityReady", accessibilityReady)
        s.put("captureStatus", when {
            active && framesSeen == 0 -> NativeStrings.get("statusWaitFrame")
            active -> NativeStrings.get("statusCaptureActive")
            else -> NativeStrings.get("statusCaptureStopped")
        })
        s.put("boardFound", boardSeen && lastBoardRect != null)
        s.put("board", lastBoardRect?.let { JSONObject().apply { put("left", it.left); put("top", it.top); put("size", it.size) } } ?: JSONObject.NULL)
        s.put("detectionScore", lastDetectionScore)
        s.put("recognitionStatus", when {
            !active -> "off"
            currentStableValid -> "stable"
            boardSeen -> "uncertain"
            else -> "searching"
        })
        s.put("statusText", localizedStatus(lastStatus))
        s.put("error", lastError ?: JSONObject.NULL)
        val turned = turnWhite
        s.put("turn", if (turned == null) "unknown" else if (turned) "white" else "black")
        s.put("needsManualTurn", needsManualTurn)
        s.put("hintHidden", hintHiddenLocked(turned))
        val userSide = when (settings.side) {
            "white" -> "white"
            "black" -> "black"
            else -> if (orientationFlipped) "black" else "white"
        }
        s.put("userSide", if (settings.side == "auto") "auto" else settings.side)
        s.put("resolvedUserSide", userSide)
        s.put("flipped", orientationFlipped)
        s.put("confidence", stableOverall)
        s.put("runningConfidence", stableOverall)
        s.put("engineStatus", when {
            engineSearching -> "searching"
            engineError != null -> "error"
            recommendation != null -> "ready"
            else -> "idle"
        })
        s.put("engineError", engineError ?: JSONObject.NULL)
        s.put("recommendation", recommendation ?: JSONObject.NULL)
        s.put("legalMoves", legalMoves)
        s.put("depth", engineLastDepth)
        if (engineLastScore == null) s.put("score", JSONObject.NULL) else s.put("score", engineLastScore)
        s.put("nodes", engineNodes)
        s.put("searchElapsedMs", engineLastElapsed)
        s.put("timings", JSONObject().apply {
            put("captureMs", lastCaptureMs); put("visionMs", lastVisionMs)
            put("engineMs", lastEngineMs); put("overlayMs", lastOverlayMs)
        })
        s.put("settings", settingsJson())
        val cells = JSONArray()
        val conf = JSONArray()
        val phys = stablePhysical
        for (i in 0..63) {
            if (phys != null && currentStableValid) {
                cells.put(phys[i].code.toString()); conf.put(stableConfidence[i])
            } else {
                cells.put("?"); conf.put(0.0)
            }
        }
        s.put("physicalCells", cells)
        s.put("cellConfidence", conf)
        s.put("logicalFen", stableLogical?.let { PositionModel.toFen(it, turnWhite ?: true) } ?: JSONObject.NULL)
        s.put("logicalCells", stableLogical?.let { l -> JSONArray(l.map { it.code.toString() }) } ?: JSONObject.NULL)
        s.put("captureWidth", captureWidth)
        s.put("captureHeight", captureHeight)
        s.put("history", JSONArray(history.toList()))
        s.put("positionKey", stableSignature ?: JSONObject.NULL)
        return s
    }
}

// FrameData is only consumed synchronously by AnalysisController.onFrame.
