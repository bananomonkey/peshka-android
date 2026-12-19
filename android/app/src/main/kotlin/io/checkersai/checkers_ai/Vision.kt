package io.checkersai.checkers_ai

import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sqrt

data class BoardRect(val left: Float, val top: Float, val size: Float) {
    val right: Float get() = left + size
    val bottom: Float get() = top + size
}

data class FrameData(val width: Int, val height: Int, val argb: IntArray, val captureMs: Long = 0L)

data class Recognition(
    val found: Boolean,
    val board: BoardRect?,
    val detectionScore: Double,
    val physicalCells: Array<Piece>,
    val confidence: DoubleArray,
    val overallConfidence: Double,
    val unknownCells: Int,
    val valid: Boolean,
    val pieceCount: Int,
    /** Playable cells with the neutral grey last-move highlight (from/to). */
    val highlighted: BooleanArray = BooleanArray(64),
    /** Playable cells with the pink "this piece must capture" highlight. */
    val captureHighlighted: BooleanArray = BooleanArray(64),
    /** Playable cells with the gold mandatory-capture ring around the piece. */
    val goldRingHighlighted: BooleanArray = BooleanArray(64),
    /**
     * Warm (wooden/beige) board background, e.g. the Chat Arena theme. Grey
     * squares mean "the capture the current side must play" there, while on the
     * cool draughts.io theme grey squares always mean "last move".
     */
    val warmTheme: Boolean = false
)

/**
 * Pixel mask for arrows drawn by our own overlay. MediaProjection captures
 * the overlay together with the board, so pixels covered by the arrow must be
 * ignored by the classifier: otherwise the gold shaft turns a man into a king
 * and the arrow tip can even look like an extra piece.
 */
data class ArrowMask(
    private val segments: List<Segment>,
    private val triangles: List<Triangle>,
    private val bounds: FloatArray
) {
    data class Segment(val x1: Float, val y1: Float, val x2: Float, val y2: Float, val radius: Float)
    data class Triangle(val ax: Float, val ay: Float, val bx: Float, val by: Float, val cx: Float, val cy: Float)

    fun isMasked(x: Int, y: Int): Boolean {
        val fx = x.toFloat()
        val fy = y.toFloat()
        if (fx < bounds[0] || fy < bounds[1] || fx > bounds[2] || fy > bounds[3]) return false
        for (t in triangles) if (pointInTriangle(fx, fy, t)) return true
        for (s in segments) {
            val dx = s.x2 - s.x1
            val dy = s.y2 - s.y1
            val len2 = dx * dx + dy * dy
            if (len2 < 1e-4f) {
                val ex = fx - s.x1
                val ey = fy - s.y1
                if (ex * ex + ey * ey <= s.radius * s.radius) return true
                continue
            }
            var t = ((fx - s.x1) * dx + (fy - s.y1) * dy) / len2
            if (t < 0f) t = 0f else if (t > 1f) t = 1f
            val qx = s.x1 + t * dx
            val qy = s.y1 + t * dy
            val ex = fx - qx
            val ey = fy - qy
            if (ex * ex + ey * ey <= s.radius * s.radius) return true
        }
        return false
    }

    private fun pointInTriangle(px: Float, py: Float, t: Triangle): Boolean {
        val d1 = cross(t.ax, t.ay, t.bx, t.by, px, py)
        val d2 = cross(t.bx, t.by, t.cx, t.cy, px, py)
        val d3 = cross(t.cx, t.cy, t.ax, t.ay, px, py)
        val hasNeg = d1 < 0f || d2 < 0f || d3 < 0f
        val hasPos = d1 > 0f || d2 > 0f || d3 > 0f
        return !(hasNeg && hasPos)
    }

    private fun cross(ax: Float, ay: Float, bx: Float, by: Float, px: Float, py: Float): Float =
        (bx - ax) * (py - ay) - (by - ay) * (px - ax)

    companion object {
        /**
         * Builds the mask for the exact geometry drawn by ArrowOverlayView.
         * [thicknessPx] and [marginPx] are in capture pixels.
         */
        fun forPath(
            board: BoardRect,
            path: List<Int>,
            flipped: Boolean,
            thicknessPx: Float,
            density: Float,
            marginPx: Float = 0f
        ): ArrowMask? {
            if (path.size < 2) return null
            val cell = board.size / 8f
            val points = path.map { sq ->
                val (r, c) = PositionModel.sqToRowCol(sq)
                val pr = if (flipped) 7 - r else r
                val pc = if (flipped) 7 - c else c
                Pair(board.left + (pc + 0.5f) * cell, board.top + (pr + 0.5f) * cell)
            }
            val end = points.last()
            val prev = points[points.size - 2]
            val dx = end.first - prev.first
            val dy = end.second - prev.second
            val len = kotlin.math.hypot(dx, dy)
            if (len < 0.01f) return null
            val ux = dx / len
            val uy = dy / len
            val nx = -uy
            val ny = ux
            val headLen = max(cell * 0.26f, 6f * density)
            val headHalf = max(cell * 0.17f, 4.5f * density)
            val baseX = end.first - ux * headLen
            val baseY = end.second - uy * headLen
            val tipX = end.first + ux * cell * 0.08f
            val tipY = end.second + uy * cell * 0.08f
            val b1x = baseX + nx * headHalf
            val b1y = baseY + ny * headHalf
            val b2x = baseX - nx * headHalf
            val b2y = baseY - ny * headHalf
            val radius = thicknessPx * 0.5f + marginPx
            val segments = ArrayList<Segment>(points.size + 3)
            for (i in 0 until points.size - 1) {
                val a = points[i]
                val b = points[i + 1]
                val tx = if (i == points.size - 2) baseX else b.first
                val ty = if (i == points.size - 2) baseY else b.second
                segments.add(Segment(a.first, a.second, tx, ty, radius))
            }
            val headRadius = max(radius, headHalf * 0.35f)
            segments.add(Segment(tipX, tipY, b1x, b1y, headRadius * 0.55f))
            segments.add(Segment(b1x, b1y, b2x, b2y, headRadius * 0.55f))
            segments.add(Segment(b2x, b2y, tipX, tipY, headRadius * 0.55f))
            val triangles = listOf(Triangle(tipX, tipY, b1x, b1y, b2x, b2y))
            var minX = Float.MAX_VALUE; var minY = Float.MAX_VALUE
            var maxX = -Float.MAX_VALUE; var maxY = -Float.MAX_VALUE
            fun grow(x: Float, y: Float, r: Float) {
                if (x - r < minX) minX = x - r
                if (y - r < minY) minY = y - r
                if (x + r > maxX) maxX = x + r
                if (y + r > maxY) maxY = y + r
            }
            for (s in segments) {
                grow(s.x1, s.y1, s.radius)
                grow(s.x2, s.y2, s.radius)
            }
            for (p in listOf(tipX to tipY, b1x to b1y, b2x to b2y)) grow(p.first, p.second, headRadius)
            return ArrowMask(segments, triangles, floatArrayOf(minX, minY, maxX, maxY))
        }
    }
}

/**
 * Lightweight, dependency-free pixel analysis for draughts.io screenshots.
 *
 * Board detection is based on the actual 8x8 board appearance: eight rows of
 * alternating light/dark playable squares. The board usually spans the full
 * width of the game area (often literally edge to edge), so detection first
 * finds the dense band of light squares and then the matching set of columns.
 * It does not assume a hard-coded resolution and supports boards touching the
 * frame edges.
 */
object BoardDetector {

    private fun rgbAt(frame: FrameData, x: Int, y: Int): Int =
        frame.argb[y.coerceIn(0, frame.height - 1) * frame.width + x.coerceIn(0, frame.width - 1)]

    private fun lum(rgb: Int): Double {
        val r = (rgb shr 16) and 0xff
        val g = (rgb shr 8) and 0xff
        val b = rgb and 0xff
        return 0.299 * r + 0.587 * g + 0.114 * b
    }

    fun detect(frame: FrameData): Pair<BoardRect?, Double> {
        val w = frame.width
        val h = frame.height
        if (w < 200 || h < 200) return null to 0.0
        val minDim = min(w, h)

        // Adaptive light-square threshold from sampled luma percentiles. This
        // keeps the classic draughts.io theme (cream squares on a dark page)
        // working across brightness/exposure variations. We try a few
        // thresholds and keep the best verified 8x8 grid, which makes the
        // detector resilient to different themes, dimming overlays and glare.
        val sampleStep = max(4, max(w, h) / 180)
        val samples = ArrayList<Int>(9000)
        var sy = 0
        while (sy < h) {
            var sx = 0
            while (sx < w) {
                samples.add(lum(rgbAt(frame, sx, sy)).toInt())
                sx += sampleStep
            }
            sy += sampleStep
        }
        if (samples.size < 100) return null to 0.0
        samples.sort()
        val p10 = samples[(samples.size * 0.10).toInt().coerceIn(0, samples.size - 1)].toDouble()
        val p90 = samples[(samples.size * 0.90).toInt().coerceIn(0, samples.size - 1)].toDouble()
        val spread = p90 - p10
        if (spread < 45.0) return null to 0.0
        val baseThreshold = (p10 + 0.55 * spread).coerceIn(105.0, 200.0)
        val thresholds = linkedSetOf(
            baseThreshold,
            (p10 + 0.42 * spread).coerceIn(95.0, 220.0),
            (p10 + 0.68 * spread).coerceIn(95.0, 225.0)
        )
        var bestRect: BoardRect? = null
        var bestScore = 0.0
        for (threshold in thresholds) {
            val candidate = detectWithThreshold(frame, threshold)
            if (candidate != null && candidate.first != null && candidate.second > bestScore) {
                bestRect = candidate.first
                bestScore = candidate.second
            }
        }
        if (bestRect != null && bestScore >= 20.0) {
            val refined = refineGrid(frame, bestRect.left.toDouble(), bestRect.top.toDouble(), bestRect.size.toDouble())
            return BoardRect(refined[0].toFloat(), refined[1].toFloat(), refined[2].toFloat()) to bestScore
        }
        return null to bestScore
    }

    /**
     * Snaps the rough threshold-derived rectangle to the true cell grid by
     * maximising RGB gradient energy on the 7 internal vertical/horizontal
     * cell lines. This removes the 1-8 px drift caused by dark wooden frames,
     * HUD elements and pieces touching the edge cells.
     */
    private fun refineGrid(frame: FrameData, l0: Double, t0: Double, s0: Double): DoubleArray {
        val w = frame.width
        val h = frame.height
        if (w < 16 || h < 16 || s0 <= 0.0) return doubleArrayOf(l0, t0, s0)
        val x0 = max(0, l0.toInt())
        val x1 = min(w, (l0 + s0).toInt())
        val y0 = max(0, t0.toInt())
        val y1 = min(h, (t0 + s0).toInt())
        if (x1 - x0 < 8 || y1 - y0 < 8) return doubleArrayOf(l0, t0, s0)

        val px = DoubleArray(w - 1)
        val rows = (y1 - y0).coerceAtLeast(1)
        for (y in y0 until y1) {
            val base = y * w
            for (x in 0 until w - 1) {
                val a = frame.argb[base + x]
                val b = frame.argb[base + x + 1]
                px[x] += (abs(((a shr 16) and 0xff) - ((b shr 16) and 0xff)) +
                    abs(((a shr 8) and 0xff) - ((b shr 8) and 0xff)) +
                    abs((a and 0xff) - (b and 0xff))).toDouble()
            }
        }
        for (x in px.indices) px[x] /= rows

        val py = DoubleArray(h - 1)
        val cols = (x1 - x0).coerceAtLeast(1)
        for (y in 0 until h - 1) {
            val rowA = y * w
            val rowB = (y + 1) * w
            var sum = 0.0
            for (x in x0 until x1) {
                val a = frame.argb[rowA + x]
                val b = frame.argb[rowB + x]
                sum += (abs(((a shr 16) and 0xff) - ((b shr 16) and 0xff)) +
                    abs(((a shr 8) and 0xff) - ((b shr 8) and 0xff)) +
                    abs((a and 0xff) - (b and 0xff))).toDouble()
            }
            py[y] = sum / cols
        }

        fun pad(p: DoubleArray): DoubleArray {
            val out = p.copyOf()
            for (i in 1 until p.size) if (p[i - 1] > out[i]) out[i] = p[i - 1]
            for (i in p.size - 2 downTo 0) if (p[i + 1] > out[i]) out[i] = p[i + 1]
            return out
        }
        val pxm = pad(px)
        val pym = pad(py)

        fun score(p: DoubleArray, start: Double, size: Double): Double {
            var total = 0.0
            for (k in 1..7) {
                val pos = start + k * size / 8.0
                val i = kotlin.math.floor(pos).toInt()
                val frac = pos - i
                if (i < 0 || i + 1 >= p.size) return -1e18
                total += p[i] * (1.0 - frac) + p[i + 1] * frac
            }
            return total
        }

        val cell = s0 / 8.0
        val sMin = max(10.0, s0 - cell * 0.25)
        val sMax = min(min(w.toDouble(), h.toDouble()), s0 + cell * 0.25)
        val lMinBase = max(0.0, l0 - cell * 0.5)
        val lMaxOffset = l0 + cell * 0.5
        val tMinBase = max(0.0, t0 - cell * 0.5)
        val tMaxOffset = t0 + cell * 0.5
        var bestScore = -1e18
        var bestL = l0
        var bestT = t0
        var bestS = s0
        var s = sMin
        while (s <= sMax + 1e-3) {
            val lMax = min(w - s, lMaxOffset)
            var bestLS = -1e18
            var bestLForS = l0
            var l = lMinBase
            while (l <= lMax + 1e-3) {
                val v = score(pxm, l, s)
                if (v > bestLS) { bestLS = v; bestLForS = l }
                l += 1.0
            }
            val tMax = min(h - s, tMaxOffset)
            var bestTS = -1e18
            var bestTForS = t0
            var t = tMinBase
            while (t <= tMax + 1e-3) {
                val v = score(pym, t, s)
                if (v > bestTS) { bestTS = v; bestTForS = t }
                t += 1.0
            }
            val total = bestLS + bestTS
            if (total > bestScore) {
                bestScore = total
                bestL = bestLForS
                bestT = bestTForS
                bestS = s
            }
            s += 1.0
        }
        return doubleArrayOf(bestL, bestT, bestS)
    }

    private fun detectWithThreshold(frame: FrameData, threshold: Double): Pair<BoardRect?, Double>? {
        val w = frame.width
        val h = frame.height
        val minDim = min(w, h)

        val rowFill = DoubleArray(h)
        val xStep = max(1, w / 240)
        var n = 0
        for (y in 0 until h) {
            var bright = 0
            var count = 0
            var x = 0
            while (x < w) {
                if (lum(rgbAt(frame, x, y)) >= threshold) bright++
                count++
                x += xStep
            }
            rowFill[y] = bright.toDouble() / count
            n++
        }
        val minBoard = minDim * 0.22
        val verticalGap = max(4, h / 300)
        val rowRuns = spans(rowFill, 0.16, verticalGap, minBoard.toInt())
        if (rowRuns.isEmpty()) return null to 0.0
        val vRun = rowRuns.maxByOrNull { it.second - it.first }!!
        var top = vRun.first
        var bottom = vRun.second
        var height = bottom - top + 1

        // Columns inside the vertical band.
        val colFill = DoubleArray(w)
        val yStep = max(1, height / 220)
        for (x in 0 until w) {
            var bright = 0
            var count = 0
            var y = top
            while (y <= bottom) {
                if (lum(rgbAt(frame, x, y)) >= threshold) bright++
                count++
                y += yStep
            }
            colFill[x] = bright.toDouble() / max(1, count)
        }
        val horizontalGap = max(4, w / 300)
        val colRuns = spans(colFill, 0.16, horizontalGap, minBoard.toInt())
        if (colRuns.isEmpty()) return null to 0.0
        val hRun = colRuns.maxByOrNull { it.second - it.first }!!
        var left = hRun.first
        var right = hRun.second
        var width = right - left + 1

        val maxSide = max(width, height).toDouble()
        if (abs(width - height) > 0.12 * maxSide) {
            // Board may be partially clipped or have a bright strip next to it:
            // fall back to the smaller plausible side, centred on the band.
            val side = min(width, height)
            if (side < minBoard) return null to 0.0
            left += ((width - side) / 2.0).toInt()
            width = side
            top += ((height - side) / 2.0).toInt()
            height = side
        }
        // Refine boundaries to exact pixels by re-checking the sampled fills
        // near each edge. This removes 1-3 px error from grouped samples.
        top = refineEdge(top, true, frame, threshold, left, right, rowFill)
        bottom = refineEdge(bottom, false, frame, threshold, left, right, rowFill)
        left = refineColumn(left, true, frame, threshold, top, bottom, colFill)
        right = refineColumn(right, false, frame, threshold, top, bottom, colFill)
        height = bottom - top + 1
        width = right - left + 1
        if (abs(width - height) > 0.12 * max(width, height)) return null to 0.0
        var size = (width + height) / 2.0
        var l = ((left + right + 1 - size) / 2.0).coerceAtLeast(0.0)
        var t = ((top + bottom + 1 - size) / 2.0).coerceAtLeast(0.0)
        if (l + size > w) l = (w - size).coerceAtLeast(0.0)
        if (t + size > h) t = (h - size).coerceAtLeast(0.0)
        var s = size
        var score = checkerScore(frame, l, t, s)

        // The row/column runs give exact integer board edges. Only allow a
        // sub-cell refinement (max 1px) if it clearly improves the grid check;
        // wider climbs used to drift the sampled grid by several pixels and
        // made corners fall onto neighbouring squares.
        val initL = l; val initT = t; val initS = s
        val dirs = arrayOf(
            doubleArrayOf(1.0, 0.0, 0.0), doubleArrayOf(-1.0, 0.0, 0.0),
            doubleArrayOf(0.0, 1.0, 0.0), doubleArrayOf(0.0, -1.0, 0.0),
            doubleArrayOf(0.0, 0.0, 1.0), doubleArrayOf(0.0, 0.0, -1.0)
        )
        for (d in dirs) {
            val nl = l + d[0]
            val nt = t + d[1]
            val ns = s + d[2]
            if (nl < 0 || nt < 0 || ns < minBoard || nl + ns > w + 0.5 || nt + ns > h + 0.5) continue
            if (abs(nl - initL) > 1.0 || abs(nt - initT) > 1.0 || abs(ns - initS) > 1.0) continue
            val sc = checkerScore(frame, nl, nt, ns)
            if (sc > score + 4.0) {
                score = sc; l = nl; t = nt; s = ns
            }
        }
        if (score < 20.0) return null to score.coerceAtLeast(0.0)
        return BoardRect(l.toFloat(), t.toFloat(), s.toFloat()) to score
    }

    private fun refineEdge(
        edge: Int,
        isTop: Boolean,
        frame: FrameData,
        threshold: Double,
        left: Int,
        right: Int,
        fill: DoubleArray
    ): Int {
        // The sampled fill is already high precision (1 row per value); keep
        // it but clamp to the run. Sequentially expand while the next row is
        // still mostly alternating (light) and contract if edge row is not.
        var e = edge.coerceIn(0, fill.size - 1)
        if (isTop) {
            while (e > 0 && fill[e - 1] >= 0.14) e--
            while (e < fill.size - 1 && fill[e] < 0.12) e++
        } else {
            while (e < fill.size - 1 && fill[e + 1] >= 0.14) e++
            while (e > 0 && fill[e] < 0.12) e--
        }
        return e
    }

    private fun refineColumn(
        edge: Int,
        isLeft: Boolean,
        frame: FrameData,
        threshold: Double,
        top: Int,
        bottom: Int,
        fill: DoubleArray
    ): Int {
        var e = edge.coerceIn(0, fill.size - 1)
        if (isLeft) {
            while (e > 0 && fill[e - 1] >= 0.14) e--
            while (e < fill.size - 1 && fill[e] < 0.12) e++
        } else {
            while (e < fill.size - 1 && fill[e + 1] >= 0.14) e++
            while (e > 0 && fill[e] < 0.12) e--
        }
        return e
    }

    private fun spans(fill: DoubleArray, minFill: Double, gap: Int, minLen: Int): List<Pair<Int, Int>> {
        val out = ArrayList<Pair<Int, Int>>()
        var start = -1
        var last = -1
        for (i in fill.indices) {
            if (fill[i] >= minFill) {
                if (start < 0) start = i
                last = i
            } else if (start >= 0 && i - last > gap) {
                if (last - start + 1 >= minLen) out.add(start to last)
                start = -1
                last = -1
            }
        }
        if (start >= 0 && last - start + 1 >= minLen) out.add(start to last)
        return out
    }

    /**
     * Checks the 8x8 alternating cell pattern using corner patches of each
     * cell (pieces cover the cell centre, so corners are the stable
     * background). Returns contrast weighted by consistency.
     */
    private fun checkerScore(frame: FrameData, left: Double, top: Double, size: Double): Double {
        val cell = size / 8.0
        if (cell < 3.0) return 0.0
        val inset = cell * 0.27
        val patch = max(1, (cell * 0.045).toInt())
        val w = frame.width
        val h = frame.height
        val n = DoubleArray(2)
        val sr = DoubleArray(2)
        val sg = DoubleArray(2)
        val sb = DoubleArray(2)
        val cellLum = DoubleArray(64)
        for (r in 0..7) for (c in 0..7) {
            val cx = left + (c + 0.5) * cell
            val cy = top + (r + 0.5) * cell
            var ar = 0.0; var ag = 0.0; var ab = 0.0; var an = 0
            for (sx in intArrayOf(-1, 1)) for (sy in intArrayOf(-1, 1)) {
                val px = (cx + sx * inset).toInt()
                val py = (cy + sy * inset).toInt()
                if (px < 0 || py < 0 || px >= w || py >= h) return 0.0
                for (dy in -patch..patch) for (dx in -patch..patch) {
                    val rgb = rgbAt(frame, px + dx, py + dy)
                    ar += (rgb shr 16) and 0xff
                    ag += (rgb shr 8) and 0xff
                    ab += rgb and 0xff
                    an++
                }
            }
            val rr = ar / an; val gg = ag / an; val bb = ab / an
            val p = (r + c) and 1
            n[p] += 1.0; sr[p] += rr; sg[p] += gg; sb[p] += bb
            cellLum[r * 8 + c] = 0.299 * rr + 0.587 * gg + 0.114 * bb
        }
        val mr0 = sr[0] / n[0]; val mg0 = sg[0] / n[0]; val mb0 = sb[0] / n[0]
        val mr1 = sr[1] / n[1]; val mg1 = sg[1] / n[1]; val mb1 = sb[1] / n[1]
        val contrast = sqrt(
            (mr0 - mr1) * (mr0 - mr1) + (mg0 - mg1) * (mg0 - mg1) + (mb0 - mb1) * (mb0 - mb1)
        )
        val lum0 = 0.299 * mr0 + 0.587 * mg0 + 0.114 * mb0
        val lum1 = 0.299 * mr1 + 0.587 * mg1 + 0.114 * mb1
        val lumContrast = abs(lum0 - lum1)
        if (lumContrast < 10.0 || contrast < 14.0) return 0.0
        var variance = 0.0
        for (r in 0..7) for (c in 0..7) {
            val m = if (((r + c) and 1) == 0) lum0 else lum1
            variance += abs(cellLum[r * 8 + c] - m)
        }
        variance /= 64.0
        val consistency = 1.0 / (1.0 + variance / 30.0)
        return contrast * (0.55 + 0.45 * consistency)
    }
}

object PieceClassifier {
    private fun px(frame: FrameData, x: Int, y: Int): Int =
        frame.argb[y.coerceIn(0, frame.height - 1) * frame.width + x.coerceIn(0, frame.width - 1)]

    private fun masked(masks: List<ArrowMask>, x: Int, y: Int): Boolean {
        for (m in masks) if (m.isMasked(x, y)) return true
        return false
    }

    private fun lumOf(r: Double, g: Double, b: Double): Double = 0.299 * r + 0.587 * g + 0.114 * b

    private fun median(values: DoubleArray): Double {
        if (values.isEmpty()) return 0.0
        values.sort()
        val n = values.size
        return if (n % 2 == 1) values[n / 2] else (values[n / 2 - 1] + values[n / 2]) / 2.0
    }

    private fun medianRgb(pixels: IntArray, count: Int): DoubleArray {
        if (count <= 0) return doubleArrayOf(0.0, 0.0, 0.0)
        val r = DoubleArray(count); val g = DoubleArray(count); val b = DoubleArray(count)
        for (i in 0 until count) {
            val p = pixels[i]
            r[i] = ((p shr 16) and 0xff).toDouble()
            g[i] = ((p shr 8) and 0xff).toDouble()
            b[i] = (p and 0xff).toDouble()
        }
        return doubleArrayOf(median(r), median(g), median(b))
    }

    private data class CellResult(
        val piece: Piece,
        val confidence: Double,
        val bgR: Double,
        val bgG: Double,
        val bgB: Double,
        val bgValid: Boolean,
        val crown: Double,
        val ring: Double
    )

    /**
     * A drawn king crown is a localized gold emblem whose pixels are warm but
     * not the pure saturated gold of a mandatory-capture ring: the crown gold
     * keeps a relatively high blue channel even when the ring bleeds through
     * a piece. The synthetic tests draw the crown with the same realistic
     * shade (232,189,85) used by real-king fixtures.
     */
    private fun isCrownGold(r: Int, g: Int, b: Int): Boolean =
        r >= 200 && g >= 150 && b >= 82 && b <= 215 &&
            r - b <= 170 && r >= g + 15 && g >= b + 25

    private fun isRingGold(r: Int, g: Int, b: Int): Boolean =
        r >= 150 && r - b >= 52 && g - b >= 28 && r >= g

    fun classify(
        frame: FrameData,
        rect: BoardRect,
        arrowMasks: List<ArrowMask> = emptyList()
    ): Recognition {
        val cells = PositionModel.emptyBoard()
        val conf = DoubleArray(64)
        val highlighted = BooleanArray(64)
        val captureHighlighted = BooleanArray(64)
        val goldRingHighlighted = BooleanArray(64)
        if (rect.size < 8 * 14f) {
            return Recognition(false, rect, 0.0, cells, conf, 0.0, 32, false, 0,
                highlighted, captureHighlighted, goldRingHighlighted)
        }
        val cell = rect.size / 8f
        var unknown = 0
        var pieceCount = 0
        var confSum = 0.0
        // Per-playable cell measurements kept for the highlight classifier.
        val bgR = DoubleArray(64) { Double.NaN }
        val bgG = DoubleArray(64) { Double.NaN }
        val bgB = DoubleArray(64) { Double.NaN }
        val crowns = DoubleArray(64)
        val rings = DoubleArray(64)
        val bgSamplesR = ArrayList<Double>(32)
        val bgSamplesG = ArrayList<Double>(32)
        val bgSamplesB = ArrayList<Double>(32)

        for (r in 0..7) for (c in 0..7) {
            if (!PositionModel.playable(r, c)) continue
            val cx = rect.left + (c + 0.5f) * cell
            val cy = rect.top + (r + 0.5f) * cell
            val result = classifyCell(frame, cx, cy, cell, arrowMasks)
            val idx = r * 8 + c
            cells[idx] = result.piece
            conf[idx] = result.confidence
            if (result.bgValid) {
                bgR[idx] = result.bgR; bgG[idx] = result.bgG; bgB[idx] = result.bgB
                bgSamplesR.add(result.bgR); bgSamplesG.add(result.bgG); bgSamplesB.add(result.bgB)
            }
            crowns[idx] = result.crown
            rings[idx] = result.ring
            if (result.piece == Piece.UNKNOWN) unknown++
            if (result.piece.isPiece) pieceCount++
            confSum += result.confidence
        }

        val medBgR = median(bgSamplesR.toDoubleArray())
        val medBgG = median(bgSamplesG.toDoubleArray())
        val medBgB = median(bgSamplesB.toDoubleArray())
        val warmTheme = medBgR - medBgB > 25.0
        for (r in 0..7) for (c in 0..7) {
            if (!PositionModel.playable(r, c)) continue
            val idx = r * 8 + c
            if (bgR[idx].isNaN()) continue
            val dr = bgR[idx] - medBgR
            val dg = bgG[idx] - medBgG
            val db = bgB[idx] - medBgB
            val dbgL = 0.299 * dr + 0.587 * dg + 0.114 * db
            val bgL = lumOf(bgR[idx], bgG[idx], bgB[idx])
            val bgRb = bgR[idx] - bgB[idx]
            val bgGb = bgG[idx] - bgB[idx]

            // Pink mandatory-capture highlight (draughts.io capture hint).
            val pink = dbgL >= 22.0 && dr - dg >= 24.0 && dr - db >= 24.0 && abs(dg - db) <= 18.0
            // Gold ring around a piece that must capture (Chat Arena). A gold
            // arrow crossing an ordinary cell only puts a thin stripe in the
            // annulus, so a high fraction of gold pixels there is required.
            val goldCandidate = !pink && bgL >= 128.0 && bgRb >= 52.0 && bgGb >= 33.0 && rings[idx] >= 0.25
            // Neutral grey last-move square.
            val grey = dbgL >= 26.0 && abs(dr - dg) <= 16.0 && abs(dg - db) <= 22.0
            if (pink) captureHighlighted[idx] = true
            else if (goldCandidate) goldRingHighlighted[idx] = true
            else if (grey) highlighted[idx] = true
        }

        val cnt = PositionModel.counts(cells)
        val white = cnt.whiteMen + cnt.whiteKings
        val black = cnt.blackMen + cnt.blackKings
        val valid = unknown == 0 && white <= 12 && black <= 12 && (white + black) > 0
        val overall = if (unknown > 0) 0.0 else confSum / 32.0
        return Recognition(
            found = valid, board = rect, detectionScore = 1.0, physicalCells = cells,
            confidence = conf, overallConfidence = overall, unknownCells = unknown,
            valid = valid, pieceCount = pieceCount, highlighted = highlighted,
            captureHighlighted = captureHighlighted, goldRingHighlighted = goldRingHighlighted,
            warmTheme = warmTheme
        )
    }

    private fun classifyCell(
        frame: FrameData,
        cx: Float,
        cy: Float,
        cell: Float,
        arrowMasks: List<ArrowMask>
    ): CellResult {
        val patch = max(1, (cell * 0.055f).toInt())
        val off = (cell * 0.34f).toInt()
        val cxi = kotlin.math.round(cx).toInt()
        val cyi = kotlin.math.round(cy).toInt()
        val cornerR = DoubleArray(4)
        val cornerG = DoubleArray(4)
        val cornerB = DoubleArray(4)
        val cornerL = DoubleArray(4)
        var cornerCount = 0
        for (sx in intArrayOf(-1, 1)) for (sy in intArrayOf(-1, 1)) {
            val bx = cxi + sx * off
            val by = cyi + sy * off
            var cr = 0.0; var cg = 0.0; var cb = 0.0; var cn = 0
            for (dy in -patch..patch) for (dx in -patch..patch) {
                val xx = bx + dx
                val yy = by + dy
                if (masked(arrowMasks, xx, yy)) continue
                val p = px(frame, xx, yy)
                cr += (p shr 16) and 0xff; cg += (p shr 8) and 0xff; cb += p and 0xff; cn++
            }
            if (cn > 0) {
                cornerR[cornerCount] = cr / cn
                cornerG[cornerCount] = cg / cn
                cornerB[cornerCount] = cb / cn
                cornerL[cornerCount] = lumOf(cornerR[cornerCount], cornerG[cornerCount], cornerB[cornerCount])
                cornerCount++
            }
        }
        if (cornerCount == 0) return CellResult(Piece.UNKNOWN, 0.0, 0.0, 0.0, 0.0, false, 0.0, 0.0)
        // Upper median of the four corner samples survives one bad corner/glare.
        val order = (0 until cornerCount).sortedBy { cornerL[it] }
        val mid = order[cornerCount / 2]
        val bgR = cornerR[mid]; val bgG = cornerG[mid]; val bgB = cornerB[mid]

        fun collect(rad: Float, inner: Float, out: IntArray): Int {
            val rr = cell * rad
            val inner2 = (cell * inner) * (cell * inner)
            val half = ceil(rr).toInt()
            var n = 0
            val r2 = rr * rr
            for (dy in -half..half) {
                val yy = cyi + dy
                for (dx in -half..half) {
                    val d2 = (dx * dx + dy * dy).toFloat()
                    if (d2 > r2 || d2 < inner2) continue
                    val xx = cxi + dx
                    if (masked(arrowMasks, xx, yy)) continue
                    if (n < out.size) out[n++] = px(frame, xx, yy)
                }
            }
            return n
        }

        // Central disc: radius 0.30 of a cell, median colour and deviation
        // from the square background among unmasked pixels only.
        val maxPixels = (2 * ceil(cell * 0.30f).toInt() + 1) * (2 * ceil(cell * 0.30f).toInt() + 1)
        val sample = IntArray(max(32, maxPixels))
        val count = collect(0.30f, 0f, sample)
        if (count == 0) {
            return CellResult(Piece.UNKNOWN, 0.0, bgR, bgG, bgB, true, 0.0, 0.0)
        }
        val med = medianRgb(sample, count)
        val medL = lumOf(med[0], med[1], med[2])
        var devCount = 0
        for (i in 0 until count) {
            val p = sample[i]
            val r = ((p shr 16) and 0xff).toDouble()
            val g = ((p shr 8) and 0xff).toDouble()
            val b = (p and 0xff).toDouble()
            val dist = sqrt((r - bgR) * (r - bgR) + (g - bgG) * (g - bgG) + (b - bgB) * (b - bgB))
            if (dist >= 32.0) devCount++
        }
        val dev = devCount.toDouble() / count

        // Crown: saturated gold pixels in the small central radius 0.18.
        val crownMax = (2 * ceil(cell * 0.18f).toInt() + 1) * (2 * ceil(cell * 0.18f).toInt() + 1)
        val crownSample = IntArray(max(16, crownMax))
        val crownCount = collect(0.18f, 0f, crownSample)
        var crownGold = 0
        for (i in 0 until crownCount) {
            val p = crownSample[i]
            if (isCrownGold((p shr 16) and 0xff, (p shr 8) and 0xff, p and 0xff)) crownGold++
        }
        val crown = if (crownCount > 0) crownGold.toDouble() / crownCount else 0.0

        // Gold ring annulus around the piece (0.38..0.49 of a cell).
        val ringBox = 2 * ceil(cell * 0.49f).toInt() + 1
        val ringSample = IntArray(max(32, ringBox * ringBox))
        val ringCount = collect(0.49f, 0.38f, ringSample)
        var ringGold = 0
        for (i in 0 until ringCount) {
            val p = ringSample[i]
            if (isRingGold((p shr 16) and 0xff, (p shr 8) and 0xff, p and 0xff)) ringGold++
        }
        val ring = if (ringCount > 0) ringGold.toDouble() / ringCount else 0.0

        if (dev < 0.35) {
            return CellResult(Piece.EMPTY, (1.0 - dev).coerceIn(0.0, 1.0), bgR, bgG, bgB, true, crown, ring)
        }
        val isWhite = medL >= 132.0
        val isKing = crown >= 0.12
        val piece = when {
            isKing && isWhite -> Piece.WHITE_KING
            isKing -> Piece.BLACK_KING
            isWhite -> Piece.WHITE_MAN
            else -> Piece.BLACK_MAN
        }
        val presence = ((dev - 0.35) / 0.65).coerceIn(0.0, 1.0)
        val colorConf = (abs(medL - 132.0) / 55.0).coerceIn(0.0, 1.0)
        val confidence = (0.55 + 0.45 * presence * (0.65 + 0.35 * colorConf)).coerceIn(0.0, 1.0)
        return CellResult(piece, confidence, bgR, bgG, bgB, true, crown, ring)
    }
}
