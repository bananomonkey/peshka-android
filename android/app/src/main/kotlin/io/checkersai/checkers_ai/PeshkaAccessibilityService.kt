package io.checkersai.checkers_ai

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.graphics.Path
import android.hardware.display.DisplayManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.DisplayMetrics
import android.view.Display
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent

/**
 * Opt-in accessibility service used only for auto-play: it performs a short
 * sequence of taps along the move recommended for the user's own side and
 * watches which package is in the foreground so taps stop in our own app.
 */
class PeshkaAccessibilityService : AccessibilityService() {

    companion object {
        @Volatile
        private var instance: PeshkaAccessibilityService? = null

        fun isConnected(): Boolean = instance != null

        fun isOwnAppForeground(): Boolean {
            val svc = instance ?: return false
            return svc.foregroundPackage == svc.packageName
        }

        fun dispatchTapPath(
            points: List<Pair<Float, Float>>,
            captureWidth: Int,
            captureHeight: Int
        ): Boolean {
            val svc = instance ?: return false
            if (points.isEmpty()) return false
            if (Looper.myLooper() == Looper.getMainLooper()) {
                return svc.startTapPath(points, captureWidth, captureHeight)
            }
            return try {
                svc.handler.post { svc.startTapPath(points, captureWidth, captureHeight) }
                true
            } catch (_: Throwable) {
                false
            }
        }

        fun cancelAutoPlay() {
            val svc = instance ?: return
            if (Looper.myLooper() == Looper.getMainLooper()) {
                svc.cancelSequence()
            } else {
                try {
                    svc.handler.post { svc.cancelSequence() }
                } catch (_: Throwable) {
                }
            }
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private var generation = 0
    private var pending: Runnable? = null

    @Volatile
    private var foregroundPackage: String? = null

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
        refreshForeground()
        AnalysisController.refreshAccessibilityState()
    }

    override fun onDestroy() {
        cancelSequence()
        if (instance === this) instance = null
        AnalysisController.refreshAccessibilityState()
        super.onDestroy()
    }

    override fun onInterrupt() {
        cancelSequence()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        refreshForeground()
    }

    private fun refreshForeground() {
        try {
            val pkg = rootInActiveWindow?.packageName?.toString()
            if (!pkg.isNullOrEmpty() && pkg != foregroundPackage) {
                foregroundPackage = pkg
                if (pkg == packageName) AnalysisController.onOwnAppForeground()
            }
        } catch (_: Throwable) {
        }
    }

    private fun screenSize(): Pair<Int, Int> {
        try {
            val wm = getSystemService(WindowManager::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && wm != null) {
                val b = wm.maximumWindowMetrics.bounds
                if (b.width() > 0 && b.height() > 0) return b.width() to b.height()
            }
        } catch (_: Throwable) {
        }
        try {
            val display = getSystemService(DisplayManager::class.java)
                ?.getDisplay(Display.DEFAULT_DISPLAY)
            if (display != null) {
                val real = DisplayMetrics()
                @Suppress("DEPRECATION")
                display.getRealMetrics(real)
                if (real.widthPixels > 0 && real.heightPixels > 0) {
                    return real.widthPixels to real.heightPixels
                }
            }
        } catch (_: Throwable) {
        }
        val dm = resources.displayMetrics
        return dm.widthPixels to dm.heightPixels
    }

    private fun startTapPath(
        points: List<Pair<Float, Float>>,
        captureWidth: Int,
        captureHeight: Int
    ): Boolean {
        if (points.isEmpty()) return false
        cancelSequence()
        val (sw, sh) = screenSize()
        if (sw <= 2 || sh <= 2) return false
        val sx = if (captureWidth > 0) sw.toFloat() / captureWidth else 1f
        val sy = if (captureHeight > 0) sh.toFloat() / captureHeight else 1f
        val coords = points.map { (x, y) ->
            Pair(
                (x * sx).coerceIn(1f, (sw - 2).toFloat()),
                (y * sy).coerceIn(1f, (sh - 2).toFloat())
            )
        }
        val gen = ++generation
        val ok = sendTap(gen, coords, 0)
        if (!ok) cancelSequence()
        return ok
    }

    private fun sendTap(gen: Int, coords: List<Pair<Float, Float>>, index: Int): Boolean {
        if (gen != generation || index >= coords.size) return false
        val (x, y) = coords[index]
        val path = Path().apply {
            moveTo(x, y)
            lineTo(x + 1f, y + 1f)
        }
        val stroke = GestureDescription.StrokeDescription(path, 0L, 45L)
        val gesture = GestureDescription.Builder().addStroke(stroke).build()
        return try {
            dispatchGesture(gesture, object : GestureResultCallback() {
                override fun onCompleted(gestureDescription: GestureDescription?) {
                    if (gen != generation) return
                    if (index + 1 < coords.size) {
                        val next = Runnable {
                            pending = null
                            sendTap(gen, coords, index + 1)
                        }
                        pending = next
                        handler.postDelayed(next, 160L)
                    }
                }

                override fun onCancelled(gestureDescription: GestureDescription?) {
                    if (gen == generation) cancelSequence()
                }
            }, handler)
        } catch (_: Throwable) {
            false
        }
    }

    private fun cancelSequence() {
        generation++
        pending?.let { handler.removeCallbacks(it) }
        pending = null
    }
}
