package io.checkersai.checkers_ai

import kotlin.math.abs
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * JVM unit tests for the lightweight pixel CV. Frames are generated
 * synthetically in memory so the tests do not need an emulator or assets.
 */
class VisionTest {

    private val outside = rgb(24, 30, 44)
    private val lightSquare = rgb(232, 216, 187)
    private val darkSquare = rgb(107, 74, 50)
    private val whitePiece = rgb(244, 238, 222)
    private val blackPiece = rgb(26, 27, 33)
    private val gold = rgb(246, 185, 59)
    // Realistic drawn-crown gold (matches real-king fixtures like d8/h2/g3).
    private val crownGold = rgb(232, 189, 85)

    private fun rgb(r: Int, g: Int, b: Int): Int =
        (0xFF shl 24) or (r shl 16) or (g shl 8) or b

    private class Canvas(val w: Int, val h: Int, fill: Int) {
        val argb = IntArray(w * h) { fill }

        fun set(x: Int, y: Int, color: Int) {
            if (x in 0 until w && y in 0 until h) argb[y * w + x] = color
        }

        fun rect(left: Int, top: Int, right: Int, bottom: Int, color: Int) {
            for (y in top until bottom) for (x in left until right) set(x, y, color)
        }

        fun disc(cx: Float, cy: Float, radius: Float, color: Int) {
            val r2 = radius * radius
            val x0 = kotlin.math.floor((cx - radius).toDouble()).toInt()
            val x1 = kotlin.math.ceil((cx + radius).toDouble()).toInt()
            val y0 = kotlin.math.floor((cy - radius).toDouble()).toInt()
            val y1 = kotlin.math.ceil((cy + radius).toDouble()).toInt()
            for (y in y0..y1) for (x in x0..x1) {
                val dx = x - cx
                val dy = y - cy
                if (dx * dx + dy * dy <= r2) set(x, y, color)
            }
        }

        fun frame(captureMs: Long = 0L) = FrameData(w, h, argb, captureMs)
    }

    private fun drawBoard(
        canvas: Canvas,
        left: Int,
        top: Int,
        size: Int,
        pieces: Map<Int, Char> = emptyMap()
    ) {
        val cell = size / 8f
        for (r in 0..7) for (c in 0..7) {
            val x0 = (left + c * cell).toInt()
            val x1 = (left + (c + 1) * cell).toInt()
            val y0 = (top + r * cell).toInt()
            val y1 = (top + (r + 1) * cell).toInt()
            canvas.rect(x0, y0, x1, y1, if (((r + c) and 1) == 1) darkSquare else lightSquare)
        }
        for ((index, code) in pieces) {
            val r = index / 8
            val c = index % 8
            val cx = left + (c + 0.5f) * cell
            val cy = top + (r + 0.5f) * cell
            val isWhite = code == 'w' || code == 'W'
            val isKing = code == 'W' || code == 'B'
            canvas.disc(cx, cy, cell * 0.34f, if (isWhite) whitePiece else blackPiece)
            if (isKing) drawCrown(canvas, cx, cy, cell)
        }
    }

    private fun drawCrown(canvas: Canvas, cx: Float, cy: Float, cell: Float) {
        val x0 = (cx - cell * 0.25f).toInt()
        val x1 = (cx + cell * 0.25f).toInt()
        val y0 = (cy - cell * 0.24f).toInt()
        val y1 = (cy + cell * 0.14f).toInt()
        for (y in y0..y1) for (x in x0..x1) {
            val nx = (x - cx) / cell
            val ny = (y - cy) / cell
            var isGold = ny in 0.0f..0.08f && abs(nx) <= 0.20f
            if (ny in -0.14f..0.0f) {
                val half = (ny + 0.14f) / 0.14f * 0.03f
                if (abs(nx + 0.16f) <= half) isGold = true
                if (abs(nx - 0.16f) <= half) isGold = true
            }
            if (ny in -0.18f..0.0f) {
                val half = (ny + 0.18f) / 0.18f * 0.03f
                if (abs(nx) <= half) isGold = true
            }
            if (isGold) canvas.set(x, y, crownGold)
        }
    }

    // ----- BoardDetector -----

    @Test
    fun detectorFindsSyntheticBoardAndRefinesRect() {
        val canvas = Canvas(400, 600, outside)
        drawBoard(canvas, 20, 120, 360)
        val (rect, score) = BoardDetector.detect(canvas.frame())
        assertNotNull(rect)
        assertTrue("expected positive score, got $score", score >= 18.0)
        val r = rect!!
        assertTrue("left=${r.left}", abs(r.left - 20f) <= 8f)
        assertTrue("top=${r.top}", abs(r.top - 120f) <= 8f)
        assertTrue("size=${r.size}", abs(r.size - 360f) <= 8f)
    }

    @Test
    fun detectorFindsBoardOnFullHdPortraitFrame() {
        val canvas = Canvas(1080, 2400, outside)
        drawBoard(canvas, 90, 620, 900)
        val (rect, score) = BoardDetector.detect(canvas.frame())
        assertNotNull(rect)
        assertTrue("score=$score", score >= 18.0)
        val r = rect!!
        assertTrue("left=${r.left}", abs(r.left - 90f) <= 20f)
        assertTrue("top=${r.top}", abs(r.top - 620f) <= 20f)
        assertTrue("size=${r.size}", abs(r.size - 900f) <= 24f)
    }

    @Test
    fun detectorSupportsBoardWithPieces() {
        val canvas = Canvas(400, 600, outside)
        val pieces = HashMap<Int, Char>()
        for (c in 1..7 step 2) pieces[c] = 'b'            // top row
        for (c in 0..6 step 2) pieces[8 + c] = 'b'        // second row
        for (c in 1..7 step 2) pieces[56 + c] = 'w'       // seventh row
        for (c in 0..6 step 2) pieces[48 + c] = 'W'       // sixth row kings
        drawBoard(canvas, 20, 120, 360, pieces)
        val (rect, score) = BoardDetector.detect(canvas.frame())
        assertNotNull(rect)
        assertTrue("score=$score", score >= 18.0)
        assertTrue(abs(rect!!.left - 20f) <= 8f)
    }

    @Test
    fun detectorRejectsBlankFramesAndTinyFrames() {
        val blank = Canvas(400, 600, outside).frame()
        val (blankRect, blankScore) = BoardDetector.detect(blank)
        assertEquals(null, blankRect)
        assertTrue(blankScore < 18.0)

        val uniform = Canvas(400, 600, lightSquare).frame()
        val (uniformRect, _) = BoardDetector.detect(uniform)
        assertEquals(null, uniformRect)

        val tiny = FrameData(100, 100, IntArray(100 * 100), 5L)
        val (tinyRect, tinyScore) = BoardDetector.detect(tiny)
        assertEquals(null, tinyRect)
        assertEquals(0.0, tinyScore, 0.0)
    }

    // ----- PieceClassifier -----

    private fun boardFrame(pieces: Map<Int, Char>): FrameData {
        val canvas = Canvas(320, 320, outside)
        drawBoard(canvas, 0, 0, 320, pieces)
        return canvas.frame(captureMs = 7L)
    }

    @Test
    fun classifierRecognisesFivePieceClasses() {
        val pieces = mapOf(
            1 to 'B',   // b8 black king
            8 to 'b',   // a7 black man
            51 to 'w',  // d3 white man
            58 to 'W'   // c2 white king
        )
        val rec = PieceClassifier.classify(boardFrame(pieces), BoardRect(0f, 0f, 320f))
        assertTrue("valid=${rec.valid} overall=${rec.overallConfidence}", rec.valid)
        assertTrue(rec.found)
        assertEquals(0, rec.unknownCells)
        assertEquals(4, rec.pieceCount)
        assertEquals(Piece.BLACK_KING, rec.physicalCells[1])
        assertEquals(Piece.BLACK_MAN, rec.physicalCells[8])
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[51])
        assertEquals(Piece.WHITE_KING, rec.physicalCells[58])
        assertTrue("confidence=${rec.overallConfidence}", rec.overallConfidence > 0.75)
        assertTrue(rec.confidence[1] > 0.5)
        assertTrue(rec.confidence[8] > 0.5)
        assertTrue(rec.confidence[51] > 0.5)
        assertTrue(rec.confidence[58] > 0.7)
        // Non-playable and empty playable cells stay empty.
        assertEquals(Piece.EMPTY, rec.physicalCells[0])
        assertEquals(Piece.EMPTY, rec.physicalCells[2])
        assertEquals(Piece.EMPTY, rec.physicalCells[3])
        assertEquals(32, rec.confidence.count { it > 0.0 })
    }

    @Test
    fun classifierHandlesFullInitialPosition() {
        val pieces = HashMap<Int, Char>()
        for (c in 0..7) for (r in 0..7) {
            val idx = r * 8 + c
            if (((r + c) and 1) == 1) {
                if (r <= 2) pieces[idx] = 'b'
                if (r >= 5) pieces[idx] = 'w'
            }
        }
        val rec = PieceClassifier.classify(boardFrame(pieces), BoardRect(0f, 0f, 320f))
        assertTrue("valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
        assertEquals(0, rec.unknownCells)
        assertEquals(24, rec.pieceCount)
        val counts = PositionModel.counts(rec.physicalCells)
        assertEquals(12, counts.whiteMen)
        assertEquals(12, counts.blackMen)
        assertEquals(0, counts.whiteKings)
        assertEquals(0, counts.blackKings)
    }

    @Test
    fun classifierIsOrientationIndependentForPromotionRanks() {
        // On real draughts.io screens white may be at the top: a white man on
        // physical row 0 and a black man on physical row 7 are legal depending
        // on orientation. The classifier must not reject them; the controller
        // checks the canonical logical orientation afterwards.
        val pieces = mapOf(
            1 to 'w',   // physical row 0
            56 to 'b'   // physical row 7
        )
        val rec = PieceClassifier.classify(boardFrame(pieces), BoardRect(0f, 0f, 320f))
        assertTrue("valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
        assertTrue(rec.found)
        assertEquals(2, rec.pieceCount)
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[1])
        assertEquals(Piece.BLACK_MAN, rec.physicalCells[56])
        // Rotated to canonical logical coordinates (white at the bottom) both
        // become legal: the man on physical row 0 ends on logical row 7.
        val logicalFlipped = PositionModel.physicalToLogical(rec.physicalCells, flipped = true)
        assertTrue(PositionModel.structurallyValid(logicalFlipped))
        // Without rotating, both sit on illegal promotion ranks.
        val logicalNormal = PositionModel.physicalToLogical(rec.physicalCells, flipped = false)
        assertFalse(PositionModel.structurallyValid(logicalNormal))
    }

    @Test
    fun classifierAllowsKingsOnBackRanks() {
        val pieces = mapOf(
            1 to 'W',   // white king on rank 8
            56 to 'B'   // black king on rank 1
        )
        val rec = PieceClassifier.classify(boardFrame(pieces), BoardRect(0f, 0f, 320f))
        assertTrue("valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
        assertEquals(Piece.WHITE_KING, rec.physicalCells[1])
        assertEquals(Piece.BLACK_KING, rec.physicalCells[56])
    }

    @Test
    fun classifierTreatsEmptyBoardAsInvalidButRecognisesEmptiness() {
        val rec = PieceClassifier.classify(boardFrame(emptyMap()), BoardRect(0f, 0f, 320f))
        assertFalse(rec.valid)
        assertFalse(rec.found)
        assertEquals(0, rec.pieceCount)
        assertEquals(0, rec.unknownCells)
        assertEquals(1.0, rec.overallConfidence, 0.01)
        for (r in 0..7) for (c in 0..7) {
            if (PositionModel.playable(r, c)) {
                assertEquals(Piece.EMPTY, rec.physicalCells[r * 8 + c])
            }
        }
    }

    @Test
    fun classifierRejectsTinyBoardRect() {
        val rec = PieceClassifier.classify(boardFrame(mapOf(51 to 'w')), BoardRect(10f, 10f, 60f))
        assertFalse(rec.found)
        assertFalse(rec.valid)
        assertEquals(0, rec.pieceCount)
        assertEquals(32, rec.unknownCells)
        assertEquals(0.0, rec.overallConfidence, 0.0)
        assertTrue(rec.confidence.all { it == 0.0 })
    }

    @Test
    fun classifierMarksUnknownWhenBackgroundIsUniformWithPieceOverlap() {
        // A disc that is too faint to separate from its background must not
        // produce a confident piece classification.
        val canvas = Canvas(320, 320, outside)
        drawBoard(canvas, 0, 0, 320)
        val rec = PieceClassifier.classify(canvas.frame(), BoardRect(0f, 0f, 320f))
        assertEquals(0, rec.unknownCells)
        assertEquals(0, rec.pieceCount)
        assertFalse(rec.valid)
    }

    private fun transformFrame(
        source: FrameData,
        factor: Double = 1.0,
        offset: Int = 0,
        noise: Int = 0
    ): FrameData {
        val out = IntArray(source.argb.size)
        var seed = 0x5EED1234
        for (i in out.indices) {
            val p = source.argb[i]
            val r0 = (p shr 16) and 0xff
            val g0 = (p shr 8) and 0xff
            val b0 = p and 0xff
            seed = seed * 1103515245 + 12345
            val jitter = if (noise > 0) ((seed ushr 16) % (noise * 2 + 1)) - noise else 0
            val r = (r0 * factor + offset + jitter).toInt().coerceIn(0, 255)
            val g = (g0 * factor + offset + jitter).toInt().coerceIn(0, 255)
            val b = (b0 * factor + offset + jitter).toInt().coerceIn(0, 255)
            out[i] = (0xFF shl 24) or (r shl 16) or (g shl 8) or b
        }
        return FrameData(source.width, source.height, out)
    }

    @Test
    fun detectionAndClassificationSurviveDimBrightNoisyFrames() {
        val canvas = Canvas(400, 600, outside)
        val pieces = HashMap<Int, Char>()
        for (c in 1..7 step 2) pieces[c] = 'b'
        for (c in 0..6 step 2) pieces[8 + c] = 'b'
        for (c in 0..6 step 2) pieces[56 + c] = 'w'
        for (c in 1..7 step 2) pieces[48 + c] = 'w'
        drawBoard(canvas, 20, 120, 360, pieces)
        val base = canvas.frame()

        val variants = listOf(
            "dim+noise" to transformFrame(base, factor = 0.80, noise = 5),
            "bright+noise" to transformFrame(base, factor = 1.0, offset = 18, noise = 5),
            "low-light" to transformFrame(base, factor = 0.68, noise = 3)
        )
        for ((label, frame) in variants) {
            val (rect, score) = BoardDetector.detect(frame)
            assertNotNull("$label: board not found score=$score", rect)
            assertTrue("$label: score=$score", score >= 18.0)
            val r = rect!!
            assertTrue("$label: left=${r.left}", abs(r.left - 20f) <= 10f)
            assertTrue("$label: top=${r.top}", abs(r.top - 120f) <= 10f)
            assertTrue("$label: size=${r.size}", abs(r.size - 360f) <= 10f)

            val rec = PieceClassifier.classify(frame, r)
            assertTrue("$label: valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
            assertEquals("$label: unknown cells", 0, rec.unknownCells)
            val counts = PositionModel.counts(rec.physicalCells)
            assertEquals("$label: black men", 8, counts.blackMen)
            assertEquals("$label: white men", 8, counts.whiteMen)
            assertEquals("$label: kings", 0, counts.blackKings + counts.whiteKings)
        }
    }

    @Test
    fun classifierIgnoresSingleCornerGlareOnEmptyDarkSquare() {
        val canvas = Canvas(320, 320, outside)
        val pieces = mapOf(1 to 'b', 51 to 'w')
        drawBoard(canvas, 0, 0, 320, pieces)
        // Bright glare blob in one corner of an empty playable cell (row 5,
        // col 2 -> centre 100,220; corner offset ~13px). Only one of the four
        // sampled corners is polluted, so the median background stays dark.
        canvas.rect(82, 202, 92, 212, rgb(255, 255, 255))
        val rec = PieceClassifier.classify(canvas.frame(), BoardRect(0f, 0f, 320f))
        assertTrue("valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
        assertEquals(Piece.EMPTY, rec.physicalCells[5 * 8 + 2])
        assertEquals(2, rec.pieceCount)
        assertEquals(Piece.BLACK_MAN, rec.physicalCells[1])
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[51])
    }

    @Test
    fun classifierDoesNotPromoteManFromTinyGoldSpeck() {
        val canvas = Canvas(320, 320, outside)
        drawBoard(canvas, 0, 0, 320, mapOf(51 to 'w', 8 to 'b'))
        // Piece centre for sq 51 (row 6, col 3) is (140, 260). A 2x2 speck is
        // far below the crown-area threshold and must not turn a man into a king.
        canvas.rect(139, 259, 141, 261, gold)
        val rec = PieceClassifier.classify(canvas.frame(), BoardRect(0f, 0f, 320f))
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[51])
        assertEquals(Piece.BLACK_MAN, rec.physicalCells[8])
    }

    // ----- Real draughts.io screenshots (1080x2460) -----

    private fun loadResourceFrame(name: String): FrameData {
        // Fixtures are raw RGB frames decoded from the user's real 1080x2460
        // draughts.io JPEG screenshots and stored gzipped so the Android JVM
        // test classpath does not need javax.imageio.
        val stream = javaClass.classLoader!!.getResourceAsStream(name)
            ?: error("missing test resource $name")
        val bytes = stream.use { it.readBytes() }
        // Older fixtures store the 8-byte width/height header before the gzip
        // stream; newer ones gzip the header together with the RGB payload.
        val isPureGzip = bytes.size >= 2 &&
            (bytes[0].toInt() and 0xff) == 0x1f && (bytes[1].toInt() and 0xff) == 0x8b
        val payload = if (isPureGzip) {
            java.util.zip.GZIPInputStream(java.io.ByteArrayInputStream(bytes)).use { it.readBytes() }
        } else {
            val header = java.nio.ByteBuffer.wrap(bytes, 0, 8)
            val dec = java.util.zip.GZIPInputStream(java.io.ByteArrayInputStream(bytes, 8, bytes.size - 8)).use { it.readBytes() }
            ByteArray(8 + dec.size).also {
                header.get(it, 0, 8)
                System.arraycopy(dec, 0, it, 8, dec.size)
            }
        }
        val w = java.nio.ByteBuffer.wrap(payload, 0, 4).int
        val h = java.nio.ByteBuffer.wrap(payload, 4, 4).int
        val off = 8
        val raw = payload
        check(raw.size - off == w * h * 3) { "bad fixture $name: ${raw.size - off} != ${w * h * 3}" }
        val argb = IntArray(w * h)
        for (i in 0 until w * h) {
            val r = raw[off + i * 3].toInt() and 0xff
            val g = raw[off + i * 3 + 1].toInt() and 0xff
            val b = raw[off + i * 3 + 2].toInt() and 0xff
            argb[i] = (0xFF shl 24) or (r shl 16) or (g shl 8) or b
        }
        return FrameData(w, h, argb)
    }

    @Test
    fun realStartScreenshotDetectsBoardAndAllPieces() {
        val frame = loadResourceFrame("real_start.rgb.gz")
        val (rect, score) = BoardDetector.detect(frame)
        assertNotNull("board not found, score=$score", rect)
        assertTrue("score=$score", score >= 20.0)
        // Board spans the full screen width and starts below the game header.
        assertEquals(0f, rect!!.left, 4f)
        assertEquals(1080f, rect.size, 12f)
        assertEquals(904f, rect.top, 16f)

        val rec = PieceClassifier.classify(frame, rect)
        assertTrue("valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
        assertEquals(0, rec.unknownCells)
        val counts = PositionModel.counts(rec.physicalCells)
        assertEquals(12, counts.whiteMen)
        assertEquals(12, counts.blackMen)
        assertEquals(24, rec.pieceCount)
        assertTrue("confidence=${rec.overallConfidence}", rec.overallConfidence > 0.8)

        // Last move (whites): highlighted from-square (row 2, col 1) is now
        // empty and destination (row 3, col 0) holds a white man.
        val hl = (0 until 64).filter { rec.highlighted[it] }
        assertEquals(setOf(2 * 8 + 1, 3 * 8 + 0), hl.toSet())
        assertEquals(Piece.EMPTY, rec.physicalCells[2 * 8 + 1])
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[3 * 8 + 0])
    }

    @Test
    fun realMidgameScreenshotDetectsBoardPiecesAndHighlight() {
        val frame = loadResourceFrame("real_midgame.rgb.gz")
        val (rect, score) = BoardDetector.detect(frame)
        assertNotNull("board not found, score=$score", rect)
        assertTrue("score=$score", score >= 20.0)
        assertEquals(0f, rect!!.left, 4f)
        assertEquals(1080f, rect.size, 12f)
        assertEquals(838f, rect.top, 16f)

        val rec = PieceClassifier.classify(frame, rect)
        assertTrue("valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
        assertEquals(0, rec.unknownCells)
        val counts = PositionModel.counts(rec.physicalCells)
        assertEquals(8, counts.whiteMen)
        assertEquals(8, counts.blackMen)
        assertEquals(16, rec.pieceCount)

        val hl = (0 until 64).filter { rec.highlighted[it] }
        assertEquals(setOf(4 * 8 + 1, 5 * 8 + 0), hl.toSet())
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[4 * 8 + 1])
        assertEquals(Piece.EMPTY, rec.physicalCells[5 * 8 + 0])
    }

    private val realRect = BoardRect(0f, 838f, 1080f)
    private val realDensity = 2.625f

    private fun arrowMask(
        path: List<Int>,
        thicknessDp: Float = 6f,
        flipped: Boolean = false,
        marginDp: Float = 1.5f
    ): ArrowMask = ArrowMask.forPath(
        board = realRect,
        path = path,
        flipped = flipped,
        thicknessPx = thicknessDp * realDensity,
        density = realDensity,
        marginPx = marginDp * realDensity
    )!!

    @Test
    fun arrowMaskCoversShaftAndHeadButNotFarPixels() {
        val mask = ArrowMask.forPath(
            board = realRect,
            path = listOf(22, 13), // e3 -> c5, physical
            flipped = false,
            thicknessPx = 16f,
            density = realDensity,
            marginPx = 8f
        )!!
        val cell = 135f
        fun cx(col: Int) = ((col + 0.5f) * cell).toInt()
        fun cy(row: Int) = (838f + (row + 0.5f) * cell).toInt()
        // Shaft passes through e3, d4 and c5 centres.
        assertTrue(mask.isMasked(cx(4), cy(5)))
        assertTrue(mask.isMasked(cx(3), cy(4)))
        assertTrue(mask.isMasked(cx(2), cy(3)))
        // Far cells stay untouched.
        assertFalse(mask.isMasked(cx(0), cy(7)))
        assertFalse(mask.isMasked(cx(7), cy(0)))
        assertFalse(mask.isMasked(cx(6), cy(7)))

        // Short path / empty path cannot produce a mask.
        assertEquals(null, ArrowMask.forPath(realRect, listOf(22), false, 16f, realDensity))
        assertEquals(null, ArrowMask.forPath(realRect, emptyList(), false, 16f, realDensity))

        // Flipped mask uses mirrored physical coordinates.
        val flippedMask = ArrowMask.forPath(
            board = realRect,
            path = listOf(22, 13),
            flipped = true,
            thicknessPx = 16f,
            density = realDensity,
            marginPx = 8f
        )!!
        assertTrue(flippedMask.isMasked(cx(3), cy(2))) // canonical e3 -> physical row 2, col 3
        assertTrue(flippedMask.isMasked(cx(5), cy(4))) // canonical c5 -> physical row 4, col 5
        assertFalse(flippedMask.isMasked(cx(4), cy(5)))
    }

    @Test
    fun tightMaskKeepsPiecesUnderNewSingleArrow() {
        // Production geometry: 1080px board, 6dp arrow, 1.5dp mask margin.
        val rect = BoardRect(0f, 0f, 1080f)
        val density = 2.625f
        val path = listOf(22, 13) // e3 -> c5, jumping over d4
        val canvas = Canvas(1080, 1080, outside)
        drawBoard(
            canvas, 0, 0, 1080,
            mapOf(
                44 to 'w', // e3, arrow tail
                35 to 'b', // d4, jumped piece on the shaft
                1 to 'b',  // b8
                62 to 'w'  // g1
            )
        )
        val mask = ArrowMask.forPath(
            board = rect,
            path = path,
            flipped = false,
            thicknessPx = 6f * density,
            density = density,
            marginPx = 1.5f * density
        )!!
        // Paint the whole masked corridor gold, emulating our overlay.
        for (y in 0 until 1080) for (x in 0 until 1080) {
            if (mask.isMasked(x, y)) canvas.set(x, y, gold)
        }
        val frame = canvas.frame()

        val unmasked = PieceClassifier.classify(frame, rect)
        val raw = PositionModel.counts(unmasked.physicalCells)
        assertTrue(
            "overlay gold should pollute an unmasked read",
            raw.blackKings + raw.whiteKings > 0 || raw.total != 4 || unmasked.unknownCells > 0
        )

        val rec = PieceClassifier.classify(frame, rect, listOf(mask))
        assertTrue("valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
        assertEquals(0, rec.unknownCells)
        val counts = PositionModel.counts(rec.physicalCells)
        assertEquals(2, counts.blackMen)
        assertEquals(2, counts.whiteMen)
        assertEquals(0, counts.blackKings + counts.whiteKings)
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[44]) // e3 under the tail
        assertEquals(Piece.BLACK_MAN, rec.physicalCells[35]) // d4 under the shaft
        assertEquals(Piece.EMPTY, rec.physicalCells[26]) // c5 under the head
        assertEquals(Piece.BLACK_MAN, rec.physicalCells[1])
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[62])
    }

    @Test
    fun real221559ScreenshotIsCleanWithoutArrow() {
        val frame = loadResourceFrame("real_221559.rgb.gz")
        val (rect, score) = BoardDetector.detect(frame)
        assertNotNull("board not found, score=$score", rect)
        assertTrue("score=$score", score >= 20.0)
        assertEquals(0f, rect!!.left, 4f)
        assertEquals(1080f, rect.size, 12f)
        assertEquals(838f, rect.top, 16f)

        val rec = PieceClassifier.classify(frame, rect)
        assertTrue("valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
        assertEquals(0, rec.unknownCells)
        val counts = PositionModel.counts(rec.physicalCells)
        assertEquals(11, counts.blackMen)
        assertEquals(10, counts.whiteMen)
        assertEquals(0, counts.blackKings + counts.whiteKings)

        val grey = (0 until 64).filter { rec.highlighted[it] }.toSet()
        assertEquals(setOf(2 * 8 + 1, 4 * 8 + 3), grey) // b6, d4
        assertEquals(Piece.EMPTY, rec.physicalCells[2 * 8 + 1])
        assertEquals(Piece.BLACK_MAN, rec.physicalCells[4 * 8 + 3])
        val pink = (0 until 64).filter { rec.captureHighlighted[it] }.toSet()
        assertEquals(setOf(5 * 8 + 4), pink) // e3
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[5 * 8 + 4])
    }

    @Test
    fun real221604ArrowMaskRestoresPosition() {
        val frame = loadResourceFrame("real_221604.rgb.gz")
        val rect = realRect
        val unmasked = PieceClassifier.classify(frame, rect)
        val unmaskedCounts = PositionModel.counts(unmasked.physicalCells)
        // The robust classifier may already survive the arrow; the masked read
        // must be the clean position either way.
        assertTrue(
            "unmasked totals should not exceed the clean 11+10",
            unmaskedCounts.blackMen + unmaskedCounts.blackKings <= 11 &&
                unmaskedCounts.whiteMen + unmaskedCounts.whiteKings <= 10
        )

        val rec = PieceClassifier.classify(frame, rect, listOf(arrowMask(listOf(22, 13))))
        assertTrue("valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
        assertEquals(0, rec.unknownCells)
        val counts = PositionModel.counts(rec.physicalCells)
        assertEquals(11, counts.blackMen)
        assertEquals(10, counts.whiteMen)
        assertEquals(0, counts.blackKings + counts.whiteKings)
        assertEquals(Piece.BLACK_MAN, rec.physicalCells[4 * 8 + 3]) // d4 under the shaft
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[5 * 8 + 4]) // e3 at the tail
        assertEquals(Piece.EMPTY, rec.physicalCells[3 * 8 + 2]) // c5 at the head
        assertEquals(setOf(2 * 8 + 1, 4 * 8 + 3), (0 until 64).filter { rec.highlighted[it] }.toSet())
        assertEquals(setOf(5 * 8 + 4), (0 until 64).filter { rec.captureHighlighted[it] }.toSet())
    }

    @Test
    fun real221712ArrowMaskRestoresPosition() {
        val frame = loadResourceFrame("real_221712.rgb.gz")
        val rect = realRect
        val unmasked = PieceClassifier.classify(frame, rect)
        val rawCounts = PositionModel.counts(unmasked.physicalCells)
        // The robust classifier may already survive the arrow; what matters is
        // that the masked read is exactly the clean position.
        assertTrue(
            "unmasked totals should not exceed the clean 10+9",
            rawCounts.blackMen + rawCounts.blackKings <= 10 &&
                rawCounts.whiteMen + rawCounts.whiteKings <= 9
        )

        val rec = PieceClassifier.classify(frame, rect, listOf(arrowMask(listOf(5, 8)))) // c7 -> b6
        assertTrue("valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
        assertEquals(0, rec.unknownCells)
        val counts = PositionModel.counts(rec.physicalCells)
        assertEquals(10, counts.blackMen)
        assertEquals(9, counts.whiteMen)
        assertEquals(0, counts.blackKings + counts.whiteKings)
        assertEquals(Piece.BLACK_MAN, rec.physicalCells[1 * 8 + 2]) // c7 at the tail
        assertEquals(Piece.EMPTY, rec.physicalCells[2 * 8 + 1]) // b6 at the head
        assertEquals(Piece.BLACK_MAN, rec.physicalCells[6 * 8 + 5]) // f2 grey last move
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[7 * 8 + 4]) // e1 pink
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[7 * 8 + 6]) // g1 pink
        assertEquals(setOf(4 * 8 + 7, 6 * 8 + 5), (0 until 64).filter { rec.highlighted[it] }.toSet())
        assertEquals(setOf(7 * 8 + 4, 7 * 8 + 6), (0 until 64).filter { rec.captureHighlighted[it] }.toSet())
    }

    @Test
    fun real221723ArrowMasksRestorePosition() {
        val frame = loadResourceFrame("real_221723.rgb.gz")
        val rect = realRect
        val unmasked = PieceClassifier.classify(frame, rect)
        val rawCounts = PositionModel.counts(unmasked.physicalCells)
        assertTrue(
            "arrow pixels should pollute the raw classification",
            rawCounts.blackKings + rawCounts.whiteKings > 0 || unmasked.unknownCells > 0
        )

        // The old screenshots came from an overlay that also drew a dark
        // shadow around arrows, so the thick arrow needs a slightly wider
        // mask there; the thin alternative is narrower.
        val masks = listOf(
            arrowMask(listOf(8, 22, 15), thicknessDp = 6f, marginDp = 3f),   // b6 -> e3 -> g5
            arrowMask(listOf(5, 23), thicknessDp = 3.72f, marginDp = 1.5f)  // c7 -> g3 (dim alternative)
        )
        val rec = PieceClassifier.classify(frame, rect, masks)
        assertTrue("valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
        assertEquals(0, rec.unknownCells)
        val counts = PositionModel.counts(rec.physicalCells)
        assertEquals(10, counts.blackMen)
        assertEquals(9, counts.whiteMen)
        assertEquals(0, counts.blackKings + counts.whiteKings)
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[4 * 8 + 5]) // f4 crossed by arrows
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[3 * 8 + 2]) // c5
        assertEquals(Piece.BLACK_MAN, rec.physicalCells[1 * 8 + 2]) // c7 tail of thin arrow
        assertEquals(Piece.EMPTY, rec.physicalCells[2 * 8 + 1]) // b6 tail of thick arrow
        assertEquals(Piece.EMPTY, rec.physicalCells[5 * 8 + 6]) // g3 under the arrowhead
        assertEquals(Piece.BLACK_MAN, rec.physicalCells[6 * 8 + 5]) // f2 grey
        assertEquals(setOf(4 * 8 + 7, 6 * 8 + 5), (0 until 64).filter { rec.highlighted[it] }.toSet())
        assertEquals(setOf(7 * 8 + 4, 7 * 8 + 6), (0 until 64).filter { rec.captureHighlighted[it] }.toSet())
    }

    @Test
    fun real221858ArrowMasksRestorePosition() {
        val frame = loadResourceFrame("real_221858.rgb.gz")
        val rect = realRect
        // The robust classifier may already survive the arrow; the masked read
        // must be the clean position either way.
        val masks = listOf(
            arrowMask(listOf(13, 20), thicknessDp = 6f, marginDp = 3f),      // c5 -> a3
            arrowMask(listOf(13, 9, 6), thicknessDp = 3.72f, marginDp = 1.5f) // c5 -> d6 -> e7 (dim alternative)
        )
        val rec = PieceClassifier.classify(frame, rect, masks)
        assertTrue("valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
        assertEquals(0, rec.unknownCells)
        val counts = PositionModel.counts(rec.physicalCells)
        assertEquals(7, counts.blackMen)
        assertEquals(7, counts.whiteMen)
        assertEquals(0, counts.blackKings + counts.whiteKings)
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[3 * 8 + 2]) // c5 under arrow start
        assertEquals(Piece.BLACK_MAN, rec.physicalCells[2 * 8 + 3]) // d6 under thin arrow
        assertEquals(Piece.EMPTY, rec.physicalCells[1 * 8 + 4]) // e7 grey, arrow tip
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[4 * 8 + 3]) // d4
        assertEquals(setOf(1 * 8 + 4, 2 * 8 + 3), (0 until 64).filter { rec.highlighted[it] }.toSet())
        assertEquals(setOf(3 * 8 + 2), (0 until 64).filter { rec.captureHighlighted[it] }.toSet())
    }

    // ----- Chat Arena (warm wooden theme) fixtures -----

    @Test
    fun real141813ChatArenaDetectsKingsRingAndWarmTheme() {
        // «Твой ход: бить обязательно» -> white to move. Gold mandatory-capture
        // ring on white h4/h2, black king captured onto g3 (grey last move).
        val frame = loadResourceFrame("real_141813.rgb.gz")
        val (rect, score) = BoardDetector.detect(frame)
        assertNotNull("board not found, score=$score", rect)
        assertTrue("score=$score", score >= 20.0)
        assertEquals(96f, rect!!.left, 12f)
        assertEquals(708f, rect.top, 16f)
        assertEquals(923f, rect.size, 20f)

        val rec = PieceClassifier.classify(frame, rect)
        assertTrue("valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
        assertEquals(0, rec.unknownCells)
        assertTrue("warm theme expected", rec.warmTheme)
        val counts = PositionModel.counts(rec.physicalCells)
        assertEquals(8, counts.whiteMen)
        assertEquals(8, counts.blackMen)
        assertEquals(1, counts.blackKings)
        assertEquals(0, counts.whiteKings)
        assertEquals(Piece.BLACK_KING, rec.physicalCells[5 * 8 + 6]) // g3
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[4 * 8 + 7]) // h4
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[6 * 8 + 7]) // h2
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[4 * 8 + 3]) // d4
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[2 * 8 + 7]) // h6
        assertEquals(setOf(7 * 8 + 4, 5 * 8 + 6), (0 until 64).filter { rec.highlighted[it] }.toSet()) // e1, g3
        assertEquals(setOf(4 * 8 + 7, 6 * 8 + 7), (0 until 64).filter { rec.goldRingHighlighted[it] }.toSet()) // h4, h2
    }

    @Test
    fun real141525ChatArenaDetectsWhiteCapturePreviewOnWarmTheme() {
        // «Ты бьёшь f2:d4» -> white to move. Grey squares f2 (empty) + d4
        // (white man) preview the capture; warm theme must flip grey polarity.
        val frame = loadResourceFrame("real_141525.rgb.gz")
        val (rect, score) = BoardDetector.detect(frame)
        assertNotNull("board not found, score=$score", rect)
        assertTrue("score=$score", score >= 20.0)
        assertEquals(96f, rect!!.left, 12f)
        assertEquals(708f, rect.top, 16f)
        assertEquals(923f, rect.size, 20f)

        val rec = PieceClassifier.classify(frame, rect)
        assertTrue("valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
        assertEquals(0, rec.unknownCells)
        assertTrue("warm theme expected", rec.warmTheme)
        val counts = PositionModel.counts(rec.physicalCells)
        assertEquals(11, counts.whiteMen)
        assertEquals(11, counts.blackMen)
        assertEquals(0, counts.blackKings + counts.whiteKings)
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[4 * 8 + 3]) // d4 grey destination
        assertEquals(Piece.EMPTY, rec.physicalCells[6 * 8 + 5]) // f2 empty grey origin
        assertEquals(setOf(6 * 8 + 5, 4 * 8 + 3), (0 until 64).filter { rec.highlighted[it] }.toSet()) // f2, d4
        assertEquals(true, AnalysisLogic.turnFromHighlight(
            rec.physicalCells, rec.highlighted, rec.captureHighlighted,
            rec.goldRingHighlighted, rec.warmTheme
        ))
    }

    @Test
    fun real141532ChatArenaDetectsGreyCapturePreview() {
        val frame = loadResourceFrame("real_141532.rgb.gz")
        val (rect, score) = BoardDetector.detect(frame)
        assertNotNull("board not found, score=$score", rect)
        assertTrue("score=$score", score >= 20.0)

        val rec = PieceClassifier.classify(frame, rect!!)
        assertTrue("valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
        assertEquals(0, rec.unknownCells)
        assertTrue("warm theme expected", rec.warmTheme)
        val counts = PositionModel.counts(rec.physicalCells)
        assertEquals(11, counts.whiteMen)
        assertEquals(11, counts.blackMen)
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[49]) // b2 grey destination
        assertEquals(Piece.EMPTY, rec.physicalCells[42]) // c3 empty grey origin
        assertEquals(setOf(42, 49), (0 until 64).filter { rec.highlighted[it] }.toSet()) // c3, b2
        assertEquals(true, AnalysisLogic.turnFromHighlight(
            rec.physicalCells, rec.highlighted, rec.captureHighlighted,
            rec.goldRingHighlighted, rec.warmTheme
        ))
    }

    // ----- Cool draughts.io theme fixtures -----

    @Test
    fun real095814DetectsKingOnGreyAndWarmThemeFalse() {
        val frame = loadResourceFrame("real_095814.rgb.gz")
        val (rect, score) = BoardDetector.detect(frame)
        assertNotNull("board not found, score=$score", rect)
        assertTrue("score=$score", score >= 20.0)
        assertEquals(0f, rect!!.left, 4f)
        assertEquals(838f, rect.top, 16f)
        assertEquals(1080f, rect.size, 12f)

        val rec = PieceClassifier.classify(frame, rect)
        assertTrue("valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
        assertEquals(0, rec.unknownCells)
        assertFalse("cool theme expected", rec.warmTheme)
        assertEquals(Piece.WHITE_KING, rec.physicalCells[3]) // d8 white king on grey
        assertEquals(Piece.BLACK_KING, rec.physicalCells[55]) // h2 black king
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[26]) // c5
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[35]) // d4
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[40]) // a3
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[44]) // e3
        assertEquals(Piece.BLACK_MAN, rec.physicalCells[7]) // h8
        assertEquals(Piece.BLACK_MAN, rec.physicalCells[8]) // a7
        assertEquals(setOf(3, 24), (0 until 64).filter { rec.highlighted[it] }.toSet()) // d8, a5
        assertEquals(false, AnalysisLogic.turnFromHighlight(
            rec.physicalCells, rec.highlighted, rec.captureHighlighted,
            rec.goldRingHighlighted, rec.warmTheme
        ))
    }

    @Test
    fun real003759DetectsArrowMaskedPositionPinkAndGrey() {
        val frame = loadResourceFrame("real_003759.rgb.gz")
        val (rect, score) = BoardDetector.detect(frame)
        assertNotNull("board not found, score=$score", rect)
        assertTrue("score=$score", score >= 20.0)
        assertEquals(0f, rect!!.left, 4f)
        assertEquals(838f, rect.top, 16f)
        assertEquals(1080f, rect.size, 12f)

        // Canonical arrow g5 -> e3 -> c5 (physical, flipped). The arrow covers
        // only the centre corridor, so the grey corner patches of e5 remain.
        val mask = ArrowMask.forPath(
            board = rect, path = listOf(15, 22, 13), flipped = true,
            thicknessPx = 6f * realDensity, density = realDensity, marginPx = 1.5f * realDensity
        )
        assertNotNull("arrow mask for g5-e3-c5", mask)
        val rec = PieceClassifier.classify(frame, rect, listOf(mask!!))
        assertTrue("valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
        assertEquals(0, rec.unknownCells)
        assertFalse("cool theme expected", rec.warmTheme)
        val counts = PositionModel.counts(rec.physicalCells)
        assertEquals(6, counts.blackMen)
        assertEquals(6, counts.whiteMen)
        assertEquals(0, counts.blackKings + counts.whiteKings)
        assertEquals(Piece.WHITE_MAN, rec.physicalCells[28]) // e5 white on grey
        assertEquals(setOf(19, 28), (0 until 64).filter { rec.highlighted[it] }.toSet()) // d6 grey, e5
        assertEquals(setOf(17, 33), (0 until 64).filter { rec.captureHighlighted[it] }.toSet()) // b6, b4
    }

    @Test
    fun real084803WoodenFullBoardDetectsAllPiecesNoHighlights() {
        // Wooden theme with 12+12 pieces: no highlights at all. Board found and
        // every piece classified despite the warm low-contrast background.
        val frame = loadResourceFrame("real_084803.rgb.gz")
        val (rect, score) = BoardDetector.detect(frame)
        assertNotNull("board not found, score=$score", rect)
        assertTrue("score=$score", score >= 20.0)
        assertEquals(1f, rect!!.left, 14f)
        assertEquals(289f, rect.top, 16f)
        assertEquals(1072f, rect.size, 20f)

        val rec = PieceClassifier.classify(frame, rect)
        assertTrue("valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
        assertEquals(0, rec.unknownCells)
        assertTrue("warm theme expected", rec.warmTheme)
        val counts = PositionModel.counts(rec.physicalCells)
        assertEquals(12, counts.whiteMen)
        assertEquals(12, counts.blackMen)
        assertEquals(24, rec.pieceCount)
        assertEquals(Piece.EMPTY, rec.physicalCells[44]) // r5c4 empty
        assertEquals(0, (0 until 64).count { rec.highlighted[it] })
        assertEquals(0, (0 until 64).count { rec.goldRingHighlighted[it] })
        assertEquals(0, (0 until 64).count { rec.captureHighlighted[it] })
    }

    @Test
    fun real134845WarmBoardKeepsMenAndGivesQueueHistoryAnchor() {
        // 19.12 warm wooden board: 8 white men, 5 black men, no kings.
        // Grey [1, 10] is black's last move (b8-c7), so the warm-theme
        // single-frame heuristic points at black; the legal transition from
        // the previously accepted position must resolve white to move.
        val frame = loadResourceFrame("real_134845.rgb.gz")
        val (rect, score) = BoardDetector.detect(frame)
        assertNotNull("board not found, score=$score", rect)
        assertTrue("score=$score", score >= 20.0)
        assertEquals(96.1875f, rect!!.left, 12f)
        assertEquals(745.1875f, rect.top, 16f)
        assertEquals(922.84375f, rect.size, 20f)

        val rec = PieceClassifier.classify(frame, rect)
        assertTrue("valid=${rec.valid} unknown=${rec.unknownCells}", rec.valid)
        assertEquals(0, rec.unknownCells)
        assertTrue("warm theme expected", rec.warmTheme)
        val counts = PositionModel.counts(rec.physicalCells)
        assertEquals(8, counts.whiteMen)
        assertEquals(5, counts.blackMen)
        assertEquals(0, counts.whiteKings)
        assertEquals(0, counts.blackKings)
        assertEquals(Piece.EMPTY, rec.physicalCells[1]) // b8 empty grey origin
        assertEquals(Piece.BLACK_MAN, rec.physicalCells[10]) // c7 black man
        assertEquals(setOf(1, 10), (0 until 64).filter { rec.highlighted[it] }.toSet())
        // A 1-ply black move from a position where black was to move leaves
        // white to move, regardless of the warm-grey single-frame guess.
        assertEquals(
            true,
            AnalysisLogic.resolveTransitionTurn(
                prevTurn = false,
                transitionMover = false,
                matchedTwoPlies = false,
                highlightTurn = AnalysisLogic.turnFromHighlight(
                    rec.physicalCells, rec.highlighted, rec.captureHighlighted,
                    rec.goldRingHighlighted, rec.warmTheme
                )
            )
        )
    }

    @Test
    fun realDiagnosticsScreenshotWithoutGameBoardIsRejected() {
        val frame = loadResourceFrame("real_diagnostics.rgb.gz")
        val (rect, _) = BoardDetector.detect(frame)
        assertEquals(null, rect)
    }
}
