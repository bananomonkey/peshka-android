package io.checkersai.checkers_ai

/**
 * Pure, Android-free heuristics used by AnalysisController. Keeping them in a
 * plain object makes the tricky turn / hint-policy decisions unit-testable on
 * the JVM without an emulator or SharedPreferences.
 */
internal object AnalysisLogic {

    /** Which side the user plays, derived from the side setting/orientation. */
    fun userSideWhite(sideSetting: String, orientationFlipped: Boolean): Boolean = when (sideSetting) {
        "white" -> true
        "black" -> false
        else -> !orientationFlipped
    }

    /** Hints are never shown on the opponent's turn. */
    fun hintHidden(
        sideSetting: String,
        orientationFlipped: Boolean,
        turnWhite: Boolean?
    ): Boolean {
        if (turnWhite == null) return false
        return userSideWhite(sideSetting, orientationFlipped) != turnWhite
    }

    /**
     * Last-move grey squares hold the piece that just moved (or only the
     * empty origin). A white piece there means white moved, so black is to
     * move now; a black piece means white is to move. Returns null when no
     * highlighted square holds a piece or the colours are tied.
     */
    fun turnFromGreyHighlight(physical: Array<Piece>, highlighted: BooleanArray): Boolean? {
        if (highlighted.size < 64) return null
        var white = 0
        var black = 0
        for (i in 0..63) {
            if (!highlighted[i]) continue
            val p = physical[i]
            if (p.isWhite) white++ else if (p.isBlack) black++
        }
        if (white > black) return false
        if (black > white) return true
        return null
    }

    /**
     * Pink squares mark pieces of the side to move that must capture. White
     * pink pieces mean white is to move, black pink pieces mean black is to
     * move; null when none/tied.
     */
    fun turnFromCaptureHighlight(physical: Array<Piece>, captureHighlighted: BooleanArray): Boolean? {
        if (captureHighlighted.size < 64) return null
        var white = 0
        var black = 0
        for (i in 0..63) {
            if (!captureHighlighted[i]) continue
            val p = physical[i]
            if (p.isWhite) white++ else if (p.isBlack) black++
        }
        if (white > black) return true
        if (black > white) return false
        return null
    }

    /**
     * Gold mandatory-capture rings surround pieces of the side to move. White
     * ringed pieces mean white is to move, black ringed pieces mean black is
     * to move; null when none/tied. This is the strongest queue signal in the
     * Chat Arena because grey squares there can mark the upcoming capture
     * rather than the last move.
     */
    fun turnFromGoldRingHighlight(physical: Array<Piece>, goldRingHighlighted: BooleanArray): Boolean? {
        if (goldRingHighlighted.size < 64) return null
        var white = 0
        var black = 0
        for (i in 0..63) {
            if (!goldRingHighlighted[i]) continue
            val p = physical[i]
            if (p.isWhite) white++ else if (p.isBlack) black++
        }
        if (white > black) return true
        if (black > white) return false
        return null
    }

    /**
     * Side to move from highlights, strongest signal first:
     * 1. gold mandatory-capture ring (Chat Arena),
     * 2. pink mandatory-capture hint (draughts.io),
     * 3. grey last-move squares (draughts.io) or the capture preview of the
     *    current side on a warm wooden theme (Chat Arena).
     */
    fun turnFromHighlight(
        physical: Array<Piece>,
        highlighted: BooleanArray,
        captureHighlighted: BooleanArray = BooleanArray(0),
        goldRingHighlighted: BooleanArray = BooleanArray(0),
        warmTheme: Boolean = false
    ): Boolean? = turnFromGoldRingHighlight(physical, goldRingHighlighted)
        ?: turnFromCaptureHighlight(physical, captureHighlighted)
        ?: if (warmTheme) turnFromWarmGrey(physical, highlighted)
        else turnFromGreyHighlight(physical, highlighted)

    /**
     * On a warm (wooden) board the grey squares mark the capture that the
     * current side must play: the origin is empty and the destination already
     * shows the mover's piece. The colour of the piece on a grey square is
     * therefore the side to move.
     */
    fun turnFromWarmGrey(physical: Array<Piece>, highlighted: BooleanArray): Boolean? {
        if (highlighted.size < 64) return null
        var white = 0
        var black = 0
        for (i in 0..63) {
            if (!highlighted[i]) continue
            val p = physical[i]
            if (p.isWhite) white++ else if (p.isBlack) black++
        }
        if (white > black) return true
        if (black > white) return false
        return null
    }

    /**
     * Fallback for the first frame when highlight detection is unavailable:
     * in canonical logical coordinates white starts on rows 5..7 and advances
     * toward row 0, black starts on rows 0..2 and advances toward row 7. The
     * side whose pieces advanced further is the one that just moved, so the
     * other side is to move.
     */
    fun turnFromHomeRows(logical: Array<Piece>): Boolean? {
        var whiteAdvanced = false
        var blackAdvanced = false
        var whiteProgress = 0
        var blackProgress = 0
        for (r in 0..7) for (c in 0..7) {
            val p = logical[r * 8 + c]
            if (p.isWhite) {
                if (r < 5) whiteAdvanced = true
                whiteProgress += kotlin.math.max(0, 5 - r)
            } else if (p.isBlack) {
                if (r > 2) blackAdvanced = true
                blackProgress += kotlin.math.max(0, r - 2)
            }
        }
        return when {
            whiteProgress > blackProgress -> false
            blackProgress > whiteProgress -> true
            whiteAdvanced && !blackAdvanced -> false
            blackAdvanced && !whiteAdvanced -> true
            else -> null
        }
    }

    /**
     * Resolves whose turn it is after a legal transition from the previously
     * accepted position. The legal mover is authoritative, even when a warm
     * theme's grey "last move" squares would point at the mover instead of
     * the opponent. Highlight/home-row fallbacks are only for unknown moves.
     */
    fun resolveTransitionTurn(
        prevTurn: Boolean?,
        transitionMover: Boolean?,
        matchedTwoPlies: Boolean,
        highlightTurn: Boolean?
    ): Boolean? = when {
        transitionMover != null && matchedTwoPlies -> transitionMover
        transitionMover != null -> !transitionMover
        highlightTurn != null -> highlightTurn
        prevTurn != null -> !prevTurn
        else -> null
    }

    /**
     * Searches for a legal move by [preferredMover] from [from] producing [to];
     * if that fails, searches one and two plies for a move whose captured
     * pieces land the mover on [to]. Returns the sequence of mover colours and
     * the combined path/captures of every matched move.
     */
    fun findTransition(
        bridge: EngineBridge,
        from: Array<Piece>,
        to: Array<Piece>,
        preferredMover: Boolean?
    ): Pair<Boolean?, List<EngineMove>> {
        val order = if (preferredMover != null) listOf(preferredMover, !preferredMover) else listOf(true, false)
        for (mover in order) {
            val single = try {
                PositionModel.matchingMoves(bridge, from, mover, to)
            } catch (_: Throwable) {
                emptyList()
            }
            if (single.isNotEmpty()) return mover to single
        }
        // Two consecutive moves (a fast reply or a combined multi-capture that
        // the frame pipeline saw as a single jump): try mover -> opponent, then
        // opponent -> mover.
        for (mover in order) {
            val other = !mover
            val firstMoves = try {
                PositionModel.legalMovesFor(bridge, from, mover)
            } catch (_: Throwable) {
                emptyList()
            }
            for (first in firstMoves) {
                val mid = try {
                    PositionModel.applyEngineMove(from, first)
                } catch (_: Throwable) {
                    continue
                }
                val second = try {
                    PositionModel.matchingMoves(bridge, mid, other, to)
                } catch (_: Throwable) {
                    emptyList()
                }
                if (second.isNotEmpty()) {
                    return mover to listOf(first, second.first())
                }
            }
        }
        return null to emptyList()
    }
}

/** Pure guards for opt-in auto-play (bot taps the recommended move for the user). */
internal object AutoPlayLogic {
    const val COOLDOWN_MS = 1000L
    const val MAX_STABLE_AGE_MS = 1600L

    fun canDispatch(
        active: Boolean,
        autoPlay: Boolean,
        serviceReady: Boolean,
        ownAppForeground: Boolean,
        stable: Boolean,
        stableAgeMs: Long,
        recommendationMatches: Boolean,
        hintHidden: Boolean,
        turnWhite: Boolean?,
        pathLength: Int,
        key: String,
        lastKey: String?,
        sinceLastDispatchMs: Long?
    ): Boolean {
        if (!active || !autoPlay || !serviceReady) return false
        if (ownAppForeground) return false
        if (!stable || stableAgeMs < 0L || stableAgeMs > MAX_STABLE_AGE_MS) return false
        if (!recommendationMatches || hintHidden || turnWhite == null) return false
        if (pathLength < 2 || key.isEmpty()) return false
        if (key == lastKey) return false
        if (sinceLastDispatchMs != null && sinceLastDispatchMs < COOLDOWN_MS) return false
        return true
    }

    /**
     * Tap points for a multi-capture move: the source piece and the final
     * landing square. Chat-arena and draughts.io both resolve a long capture
     * from two taps (own piece, then the last square of the path).
     */
    fun tapPoints(board: BoardRect, path: List<Int>, flipped: Boolean): List<Pair<Float, Float>> {
        if (path.size < 2) return emptyList()
        val cell = board.size / 8f
        val out = ArrayList<Pair<Float, Float>>(2)
        val squares = listOf(path.first(), path.last())
        for (sq in squares) {
            if (sq !in 0..31) return emptyList()
            val (r, c) = PositionModel.sqToRowCol(sq)
            val pr = if (flipped) 7 - r else r
            val pc = if (flipped) 7 - c else c
            out.add(
                Pair(
                    board.left + (pc + 0.5f) * cell,
                    board.top + (pr + 0.5f) * cell
                )
            )
        }
        return out
    }
}
