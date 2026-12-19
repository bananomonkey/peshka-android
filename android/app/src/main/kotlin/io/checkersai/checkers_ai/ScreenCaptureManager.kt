package io.checkersai.checkers_ai

import android.content.Context
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.media.Image
import android.media.ImageReader
import android.media.projection.MediaProjection
import android.os.Handler
import android.os.HandlerThread
import android.os.SystemClock
import android.view.Surface

/**
 * Owns the MediaProjection virtual display and converts RGBA_8888 frames into
 * opaque ARGB ints consumed synchronously by AnalysisController.
 *
 * All ImageReader/VirtualDisplay access happens on one HandlerThread. Buffers
 * are reused between frames, so the callback must not retain FrameData.
 */
class ScreenCaptureManager(
    private val context: Context,
    private val projection: MediaProjection,
    width: Int,
    height: Int,
    densityDpi: Int,
    private val fpsProvider: () -> Int,
    private val onFrame: (FrameData) -> Unit,
    private val onError: (String) -> Unit
) {
    private var width = width.coerceAtLeast(16)
    private var height = height.coerceAtLeast(16)
    private var densityDpi = densityDpi.coerceAtLeast(120)

    private var thread: HandlerThread? = null
    private var handler: Handler? = null
    private var reader: ImageReader? = null
    private var virtualDisplay: VirtualDisplay? = null
    private var released = false
    private var lastCaptureAt = 0L
    private var byteBuffer = ByteArray(0)
    private var argbBuffer = IntArray(0)

    fun start() {
        if (handler != null) return
        val t = HandlerThread("checkers-capture").also { it.start() }
        thread = t
        val h = Handler(t.looper)
        handler = h
        h.post {
            if (!released) {
                try {
                    createCapture()
                } catch (t: Throwable) {
                    onError(NativeStrings.format("errCaptureStart", t.message ?: t.javaClass.simpleName))
                }
            }
        }
    }

    /** Called when the display rotates or changes size. */
    fun resize(newWidth: Int, newHeight: Int, newDensityDpi: Int) {
        if (newWidth < 16 || newHeight < 16) return
        val h = handler ?: return
        h.post {
            if (released) return@post
            if (newWidth == width && newHeight == height && newDensityDpi == densityDpi) return@post
            width = newWidth
            height = newHeight
            densityDpi = newDensityDpi.coerceAtLeast(120)
            releaseCapture()
            try {
                createCapture()
            } catch (t: Throwable) {
                onError(NativeStrings.format("errCaptureResize", t.message ?: t.javaClass.simpleName))
            }
        }
    }

    fun stop() {
        if (released) return
        released = true
        val h = handler
        val t = thread
        if (h == null || t == null) {
            releaseCapture()
            reader?.close()
            reader = null
            return
        }
        h.post {
            releaseCapture()
            try {
                reader?.close()
            } catch (_: Throwable) {
            }
            reader = null
            t.quitSafely()
        }
    }

    private fun createCapture() {
        val r = ImageReader.newInstance(width, height, android.graphics.PixelFormat.RGBA_8888, 2)
        reader = r
        r.setOnImageAvailableListener({ ir -> onImageAvailable(ir) }, handler)
        virtualDisplay = projection.createVirtualDisplay(
            "CheckersAI-Capture",
            width,
            height,
            densityDpi,
            DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR,
            r.surface,
            null,
            handler
        )
        val pixels = width * height
        if (argbBuffer.size < pixels) argbBuffer = IntArray(pixels)
    }

    private fun releaseCapture() {
        try {
            virtualDisplay?.release()
        } catch (_: Throwable) {
        }
        virtualDisplay = null
        try {
            reader?.setOnImageAvailableListener(null, null)
        } catch (_: Throwable) {
        }
    }

    private fun onImageAvailable(ir: ImageReader) {
        if (released) return
        var image: Image? = null
        try {
            image = ir.acquireLatestImage() ?: return
            val now = SystemClock.elapsedRealtime()
            val minGap = 1000L / fpsProvider().coerceIn(2, 5)
            if (lastCaptureAt != 0L && now - lastCaptureAt < minGap) return

            val plane = image.planes.firstOrNull() ?: return
            val w = image.width
            val h = image.height
            if (w < 16 || h < 16) return
            val pixelStride = plane.pixelStride
            if (pixelStride != 4) {
                onError(NativeStrings.format("errUnexpectedFormat", pixelStride))
                return
            }
            val rowStride = plane.rowStride
            val buffer = plane.buffer
            val available = buffer.remaining()
            if (available < rowStride * (h - 1) + w * 4) {
                onError(NativeStrings.get("errIncomplete"))
                return
            }
            if (byteBuffer.size < available) byteBuffer = ByteArray(available)
            buffer.get(byteBuffer, 0, available)

            val pixels = w * h
            if (argbBuffer.size < pixels) argbBuffer = IntArray(pixels)
            val src = byteBuffer
            val dst = argbBuffer
            var rowStart = 0
            var out = 0
            for (y in 0 until h) {
                var i = rowStart
                for (x in 0 until w) {
                    val r = src[i].toInt() and 0xff
                    val g = src[i + 1].toInt() and 0xff
                    val b = src[i + 2].toInt() and 0xff
                    dst[out++] = (0xff shl 24) or (r shl 16) or (g shl 8) or b
                    i += 4
                }
                rowStart += rowStride
            }
            val conversionMs = SystemClock.elapsedRealtime() - now
            lastCaptureAt = now
            onFrame(FrameData(w, h, dst, conversionMs))
        } catch (t: Throwable) {
            if (!released) onError(NativeStrings.format("errFrame", t.message ?: t.javaClass.simpleName))
        } finally {
            try {
                image?.close()
            } catch (_: Throwable) {
            }
        }
    }
}
