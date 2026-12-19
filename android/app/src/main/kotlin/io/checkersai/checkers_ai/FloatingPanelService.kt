package io.checkersai.checkers_ai

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.content.res.Configuration
import android.graphics.PixelFormat
import android.hardware.display.DisplayManager
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.provider.Settings
import android.util.DisplayMetrics
import android.view.Display
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import org.json.JSONObject
import kotlin.math.max

/**
 * Foreground service that owns MediaProjection, the floating panel and the
 * arrow overlay. All analysis state lives in the single AnalysisController;
 * this service only translates its updates into windows.
 */
class FloatingPanelService : Service(), AnalysisController.OverlayHost,
    PanelView.Listener {

    companion object {
        const val ACTION_START = "io.checkersai.checkers_ai.action.START_ANALYSIS"
        const val ACTION_STOP = "io.checkersai.checkers_ai.action.STOP_ANALYSIS"
        const val EXTRA_RESULT_CODE = "resultCode"
        const val EXTRA_RESULT_DATA = "resultData"

        private const val CHANNEL_ID = "checkers_ai_capture"
        private const val NOTIFICATION_ID = 4107
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private lateinit var windowManager: WindowManager

    private var capture: ScreenCaptureManager? = null
    private var projection: MediaProjection? = null
    private var projectionCallback: MediaProjection.Callback? = null

    private var panelView: PanelView? = null
    private var panelParams: WindowManager.LayoutParams? = null
    private var arrowView: ArrowOverlayView? = null
    private var panelCollapsed = false

    private var lastState: JSONObject? = null
    private var lastBoard: BoardRect? = null
    private var sessionActive = false

    private var dragStartX = 0
    private var dragStartY = 0
    private var dragOrigX = 0
    private var dragOrigY = 0

    override fun onCreate() {
        super.onCreate()
        AnalysisController.init(applicationContext)
        NativeStrings.init(applicationContext)
        windowManager = getSystemService(WindowManager::class.java)
        createNotificationChannel()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_START -> handleStart(intent)
            ACTION_STOP -> handleStopAction()
            else -> stopSelf()
        }
        return START_NOT_STICKY
    }

    private fun handleStopAction() {
        if (AnalysisController.overlayHost != null || sessionActive) {
            AnalysisController.stopSession(true)
        } else {
            cleanupSession()
            stopForegroundCompat()
            stopSelf()
        }
    }

    private fun handleStart(intent: Intent) {
        // Android 14+ requires a mediaProjection FGS to be started before the
        // MediaProjection token is obtained from MediaProjectionManager.
        try {
            startForegroundCompat()
        } catch (t: Throwable) {
            stopSelf()
            return
        }
        if (!Settings.canDrawOverlays(this)) {
            AnalysisController.reportStoppedError(NativeStrings.get("errOverlay"))
            stopForegroundCompat()
            stopSelf()
            return
        }
        val resultCode = intent.getIntExtra(EXTRA_RESULT_CODE, -1)
        val resultData: Intent? = if (Build.VERSION.SDK_INT >= 33) {
            intent.getParcelableExtra(EXTRA_RESULT_DATA, Intent::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(EXTRA_RESULT_DATA)
        }
        if (resultCode != android.app.Activity.RESULT_OK || resultData == null) {
            stopForegroundCompat()
            stopSelf()
            return
        }

        cleanupSession()
        val manager = getSystemService(MediaProjectionManager::class.java)
        val mp = try {
            manager.getMediaProjection(resultCode, resultData)
        } catch (t: Throwable) {
            null
        }
        if (mp == null) {
            AnalysisController.reportStoppedError(NativeStrings.get("errProjection"))
            stopForegroundCompat()
            stopSelf()
            return
        }

        try {
            setupOverlays()
        } catch (t: Throwable) {
            mp.stop()
            cleanupSession()
            AnalysisController.reportStoppedError(
                NativeStrings.format("errOverlays", t.message ?: NativeStrings.get("errGeneric"))
            )
            stopForegroundCompat()
            stopSelf()
            return
        }

        val (w, h, dpi) = currentScreenMetrics()
        projection = mp
        val callback = object : MediaProjection.Callback() {
            override fun onStop() {
                mainHandler.post {
                    if (sessionActive) {
                        cleanupSession()
                        stopForegroundCompat()
                        stopSelf()
                    }
                }
            }
        }
        projectionCallback = callback
        try {
            mp.registerCallback(callback, mainHandler)
        } catch (_: Throwable) {
        }

        val captureManager = ScreenCaptureManager(
            context = this,
            projection = mp,
            width = w,
            height = h,
            densityDpi = dpi,
            fpsProvider = { AnalysisController.targetFps() },
            onFrame = { frame -> AnalysisController.onFrame(frame) },
            onError = { message -> mainHandler.post { onCaptureError(message) } }
        )
        capture = captureManager
        sessionActive = true
        AnalysisController.startSession(w, h, this)
        try {
            captureManager.start()
        } catch (t: Throwable) {
            onCaptureError(NativeStrings.format("errCaptureStart", t.message ?: NativeStrings.get("errGeneric")))
        }
    }

    private fun onCaptureError(message: String) {
        if (!sessionActive) return
        cleanupSession()
        AnalysisController.reportStoppedError(message)
        stopForegroundCompat()
        stopSelf()
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        val (w, h, dpi) = currentScreenMetrics()
        if (!sessionActive) return
        AnalysisController.onFrameSizeChanged(w, h)
        capture?.resize(w, h, dpi)
        clampPanelToScreen(w, h)
    }

    override fun onDestroy() {
        cleanupSession()
        super.onDestroy()
    }

    // ----- Overlays -----

    private fun setupOverlays() {
        panelCollapsed = false
        arrowView = ArrowOverlayView(this).also {
            windowManager.addView(it, arrowWindowParams())
        }
        panelView = PanelView(this, this) { view, event -> onPanelDrag(view, event) }.also { panel ->
            val params = WindowManager.LayoutParams(
                dp(288f),
                WindowManager.LayoutParams.WRAP_CONTENT,
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                PixelFormat.TRANSLUCENT
            ).apply {
                gravity = Gravity.TOP or Gravity.START
                x = dp(12f)
                y = dp(96f)
            }
            panelParams = params
            panel.setCollapsed(false)
            windowManager.addView(panel, params)
        }
    }

    private fun arrowWindowParams(): WindowManager.LayoutParams {
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = 0
            y = 0
        }
        applyFullscreenOverlayParams(params)
        return params
    }

    @Suppress("DEPRECATION")
    private fun applyFullscreenOverlayParams(params: WindowManager.LayoutParams) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            params.layoutInDisplayCutoutMode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
            } else {
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            params.fitInsetsTypes = 0
        }
    }

    private fun onPanelDrag(view: View, event: MotionEvent): Boolean {
        val params = panelParams ?: return false
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                dragStartX = event.rawX.toInt()
                dragStartY = event.rawY.toInt()
                dragOrigX = params.x
                dragOrigY = params.y
                return true
            }
            MotionEvent.ACTION_MOVE -> {
                val (sw, sh, _) = currentScreenMetrics()
                val pw = panelView?.width?.takeIf { it > 0 } ?: dp(if (panelCollapsed) 200f else 288f)
                val ph = panelView?.height?.takeIf { it > 0 } ?: dp(120f)
                params.x = (dragOrigX + (event.rawX.toInt() - dragStartX)).coerceIn(0, max(0, sw - pw))
                params.y = (dragOrigY + (event.rawY.toInt() - dragStartY)).coerceIn(0, max(0, sh - ph))
                try {
                    windowManager.updateViewLayout(panelView, params)
                } catch (_: Throwable) {
                }
                return true
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> return true
        }
        return false
    }

    private fun clampPanelToScreen(screenW: Int, screenH: Int) {
        val params = panelParams ?: return
        val pw = panelView?.width?.takeIf { it > 0 } ?: dp(if (panelCollapsed) 200f else 288f)
        val ph = panelView?.height?.takeIf { it > 0 } ?: dp(120f)
        params.x = params.x.coerceIn(0, max(0, screenW - pw))
        params.y = params.y.coerceIn(0, max(0, screenH - ph))
        try {
            panelView?.let { windowManager.updateViewLayout(it, params) }
        } catch (_: Throwable) {
        }
    }

    private fun removeViewSafely(view: View?) {
        if (view == null) return
        try {
            windowManager.removeView(view)
        } catch (_: Throwable) {
        }
    }

    private fun cleanupSession() {
        val hadAnything = sessionActive || capture != null || projection != null ||
            panelView != null || arrowView != null
        sessionActive = false
        panelCollapsed = false

        val c = capture
        capture = null
        try {
            c?.stop()
        } catch (_: Throwable) {
        }
        AnalysisController.stopSession(false)

        removeViewSafely(panelView)
        panelView = null
        panelParams = null
        removeViewSafely(arrowView)
        arrowView = null
        lastBoard = null

        val p = projection
        val cb = projectionCallback
        projection = null
        projectionCallback = null
        if (p != null) {
            try {
                if (cb != null) p.unregisterCallback(cb)
            } catch (_: Throwable) {
            }
            try {
                p.stop()
            } catch (_: Throwable) {
            }
        }
        if (hadAnything) AnalysisController.stopSession(false)
    }

    // ----- AnalysisController.OverlayHost -----

    override fun onOverlayUpdate(update: OverlayUpdate, state: JSONObject) {
        lastState = state
        lastBoard = update.board
        val cw = state.optInt("captureWidth", 0)
        val ch = state.optInt("captureHeight", 0)
        arrowView?.let { arrow ->
            arrow.setCaptureSize(cw, ch)
            if (update.active && update.showArrow && update.board != null && update.pathSquares.size >= 2) {
                arrow.update(update)
            } else {
                arrow.clear()
            }
        }
        val panel = panelView ?: return
        panel.updateState(state)
        val settings = state.optJSONObject("settings")
        val showPanel = settings?.optBoolean("showPanel", true) ?: true
        val visibility = if (showPanel) View.VISIBLE else View.GONE
        if (panel.visibility != visibility) panel.visibility = visibility
    }

    override fun onServiceShouldStop() {
        cleanupSession()
        stopForegroundCompat()
        stopSelf()
    }

    // ----- PanelView.Listener -----

    override fun onToggleCollapsed(collapsed: Boolean) {
        panelCollapsed = collapsed
        val params = panelParams ?: return
        params.width = if (collapsed) WindowManager.LayoutParams.WRAP_CONTENT else dp(288f)
        val (sw, sh, _) = currentScreenMetrics()
        val pw = if (collapsed) dp(210f) else dp(288f)
        params.x = params.x.coerceIn(0, max(0, sw - pw))
        params.y = params.y.coerceIn(0, max(0, sh - dp(64f)))
        try {
            windowManager.updateViewLayout(panelView, params)
        } catch (_: Throwable) {
        }
    }

    override fun onStop() {
        AnalysisController.stopSession(true)
    }

    override fun onFlipTurn() {
        AnalysisController.flipTurn()
    }

    override fun onRestart() {
        AnalysisController.restartAnalysis()
    }

    override fun onOpenApp() {
        try {
            val launch = packageManager.getLaunchIntentForPackage(packageName) ?: Intent(this, MainActivity::class.java)
            launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            startActivity(launch)
        } catch (_: Throwable) {
        }
    }

    // ----- screen metrics / notification -----

    private fun currentScreenMetrics(): Triple<Int, Int, Int> {
        val dm = resources.displayMetrics
        val dpi = dm.densityDpi
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            try {
                val bounds = windowManager.maximumWindowMetrics.bounds
                if (bounds.width() > 0 && bounds.height() > 0) {
                    return Triple(bounds.width(), bounds.height(), dpi)
                }
            } catch (_: Throwable) {
            }
        }
        try {
            val display = getSystemService(DisplayManager::class.java).getDisplay(Display.DEFAULT_DISPLAY)
            if (display != null) {
                val real = DisplayMetrics()
                @Suppress("DEPRECATION")
                display.getRealMetrics(real)
                if (real.widthPixels > 0 && real.heightPixels > 0) {
                    return Triple(real.widthPixels, real.heightPixels, real.densityDpi)
                }
            }
        } catch (_: Throwable) {
        }
        return Triple(dm.widthPixels, dm.heightPixels, dpi)
    }

    private fun dp(value: Float): Int = (value * resources.displayMetrics.density + 0.5f).toInt()

    private fun createNotificationChannel() {
        val nm = getSystemService(NotificationManager::class.java) ?: return
        val channel = NotificationChannel(
            CHANNEL_ID,
            NativeStrings.get("notifChannelName"),
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            description = NativeStrings.get("notifChannelDesc")
            setShowBadge(false)
        }
        nm.createNotificationChannel(channel)
    }

    private fun buildNotification(): Notification {
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val openIntent = packageManager.getLaunchIntentForPackage(packageName)
            ?: Intent(this, MainActivity::class.java)
        openIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        val openPi = PendingIntent.getActivity(this, 1, openIntent, flags)
        val stopIntent = Intent(this, FloatingPanelService::class.java).setAction(ACTION_STOP)
        val stopPi = PendingIntent.getService(this, 2, stopIntent, flags)
        return Notification.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_menu_view)
            .setContentTitle("Peshka")
            .setContentText(NativeStrings.get("notifContent"))
            .setContentIntent(openPi)
            .setOngoing(true)
            .setCategory(Notification.CATEGORY_SERVICE)
            .addAction(android.R.drawable.ic_media_pause, NativeStrings.get("notifStop"), stopPi)
            .build()
    }

    private fun startForegroundCompat() {
        val notification = buildNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun stopForegroundCompat() {
        try {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } catch (_: Throwable) {
        }
    }
}
