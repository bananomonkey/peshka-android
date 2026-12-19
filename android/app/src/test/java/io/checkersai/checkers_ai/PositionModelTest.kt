package io.checkersai.checkers_ai

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class PositionModelTest {

    @Test
    fun playableParityHas32DarkSquares() {
        var playable = 0
        for (r in 0..7) for (c in 0..7) {
            if (PositionModel.playable(r, c)) playable++
            assertEquals(((r + c) and 1) == 1, PositionModel.playable(r, c))
        }
        assertEquals(32, playable)
        assertFalse(PositionModel.playable(0, 0))
        assertTrue(PositionModel.playable(0, 1))
        assertTrue(PositionModel.playable(7, 0))
    }

    @Test
    fun squareRowColRoundTrip() {
        val seen = HashSet<Int>()
        for (sq in 0..31) {
            val (r, c) = PositionModel.sqToRowCol(sq)
            assertTrue(r in 0..7 && c in 0..7)
            assertTrue(PositionModel.playable(r, c))
            assertEquals(sq, PositionModel.rowColToSq(r, c))
            seen.add(r * 8 + c)
        }
        assertEquals(32, seen.size)
        assertEquals(-1, PositionModel.rowColToSq(0, 0))
        assertEquals(-1, PositionModel.rowColToSq(-1, 1))
        assertEquals(-1, PositionModel.rowColToSq(8, 1))
    }

    @Test
    fun numberingMatchesEngineAndNotation() {
        assertEquals(Pair(0, 1), PositionModel.sqToRowCol(0))
        assertEquals(Pair(0, 7), PositionModel.sqToRowCol(3))
        assertEquals(Pair(1, 0), PositionModel.sqToRowCol(4))
        assertEquals(Pair(7, 6), PositionModel.sqToRowCol(31))
        assertEquals("b8", PositionModel.sqToNotation(0))
        assertEquals("a7", PositionModel.sqToNotation(4))
        assertEquals("a1", PositionModel.sqToNotation(28))
        assertEquals("g1", PositionModel.sqToNotation(31))
    }

    @Test
    fun initialBoardHas24MenAndValidStructure() {
        val b = PositionModel.initialLogical()
        val c = PositionModel.counts(b)
        assertEquals(12, c.whiteMen)
        assertEquals(0, c.whiteKings)
        assertEquals(12, c.blackMen)
        assertEquals(0, c.blackKings)
        assertEquals(24, c.total)
        assertTrue(PositionModel.structurallyValid(b))
        assertTrue(PositionModel.isInitial(b))
        for (i in 0..63) {
            val r = i / 8
            val col = i % 8
            if (b[i].isPiece) assertTrue(PositionModel.playable(r, col))
        }
    }

    @Test
    fun initialFenMatchesExpectedPdnFormat() {
        val b = PositionModel.initialLogical()
        assertEquals(
            "W:W21,22,23,24,25,26,27,28,29,30,31,32:B1,2,3,4,5,6,7,8,9,10,11,12",
            PositionModel.toFen(b, true)
        )
        assertEquals(
            "B:W21,22,23,24,25,26,27,28,29,30,31,32:B1,2,3,4,5,6,7,8,9,10,11,12",
            PositionModel.toFen(b, false)
        )
    }

    @Test
    fun kingsAreEncodedWithKPrefix() {
        val b = PositionModel.emptyBoard()
        b[1] = Piece.WHITE_KING   // b8
        b[62] = Piece.BLACK_KING  // g1
        assertEquals("B:WK1:BK32", PositionModel.toFen(b, false))
    }

    @Test
    fun flipIsInvolutionAndPreservesCounts() {
        val b = PositionModel.initialLogical()
        b[1] = Piece.WHITE_KING   // logical b8 -> physical g1 (index 62) when flipped
        b[3] = Piece.BLACK_KING   // logical d8 -> physical e1 (index 60)
        val physical = PositionModel.logicalToPhysical(b, true)
        assertEquals(Piece.WHITE_KING, physical[62])
        assertEquals(Piece.BLACK_KING, physical[60])
        assertEquals(PositionModel.counts(b), PositionModel.counts(physical))
        val restored = PositionModel.physicalToLogical(physical, true)
        assertTrue(PositionModel.same(b, restored))
        assertEquals(PositionModel.toFen(b, true), PositionModel.toFen(restored, true))
        assertEquals(physical.toList(), PositionModel.physicalToLogical(physical, false).toList())
    }

    @Test
    fun flipMapsCoordinatesBy180Degrees() {
        val b = PositionModel.emptyBoard()
        val (r, c) = PositionModel.sqToRowCol(0) // b8
        b[r * 8 + c] = Piece.WHITE_KING
        val physical = PositionModel.logicalToPhysical(b, true)
        assertEquals(Piece.WHITE_KING, physical[(7 - r) * 8 + (7 - c)])
        var pieces = 0
        for (p in physical) if (p.isPiece) pieces++
        assertEquals(1, pieces)
        val back = PositionModel.physicalToLogical(physical, true)
        assertEquals(Piece.WHITE_KING, back[r * 8 + c])
        assertTrue(PositionModel.same(b, back))
    }

    @Test
    fun logicalToPhysicalReturnsCopyWhenNotFlipped() {
        val b = PositionModel.initialLogical()
        val copy = PositionModel.logicalToPhysical(b, false)
        assertNotEquals(b, copy)
        copy[1] = Piece.EMPTY
        assertEquals(Piece.BLACK_MAN, b[1])
        val back = PositionModel.physicalToLogical(b, false)
        back[1] = Piece.EMPTY
        assertEquals(Piece.BLACK_MAN, b[1])
    }

    @Test
    fun signatureIs64CharactersAndChangesWithBoard() {
        val b = PositionModel.initialLogical()
        val sig = PositionModel.signature(b)
        assertEquals(64, sig.length)
        assertEquals(b.joinToString("") { it.code.toString() }, sig)
        b[1] = Piece.WHITE_KING
        assertNotEquals(sig, PositionModel.signature(b))
    }

    @Test
    fun structuralValidationRejectsInvalidBoards() {
        assertFalse(PositionModel.structurallyValid(PositionModel.emptyBoard()))

        val tooMany = PositionModel.emptyBoard()
        for (sq in 20..31) {
            val (r, c) = PositionModel.sqToRowCol(sq)
            tooMany[r * 8 + c] = Piece.WHITE_MAN
        }
        assertTrue(PositionModel.structurallyValid(tooMany))
        val (r13, c13) = PositionModel.sqToRowCol(16)
        tooMany[r13 * 8 + c13] = Piece.WHITE_MAN
        assertFalse(PositionModel.structurallyValid(tooMany))
        tooMany[r13 * 8 + c13] = Piece.BLACK_MAN
        assertTrue(PositionModel.structurallyValid(tooMany))

        val whiteOnTop = PositionModel.emptyBoard()
        whiteOnTop[1] = Piece.WHITE_MAN
        assertFalse(PositionModel.structurallyValid(whiteOnTop))
        whiteOnTop[1] = Piece.WHITE_KING
        assertTrue(PositionModel.structurallyValid(whiteOnTop))

        val blackOnBottom = PositionModel.emptyBoard()
        blackOnBottom[62] = Piece.BLACK_MAN
        assertFalse(PositionModel.structurallyValid(blackOnBottom))
        blackOnBottom[62] = Piece.BLACK_KING
        assertTrue(PositionModel.structurallyValid(blackOnBottom))
    }

    @Test
    fun applyEngineMoveMovesManBetweenSquares() {
        val b = PositionModel.emptyBoard()
        val (fr, fc) = PositionModel.sqToRowCol(20) // a3
        b[fr * 8 + fc] = Piece.WHITE_MAN
        val move = EngineMove(from = 20, to = 16, notation = "a3-b4", path = listOf(20, 16), captures = emptyList(), promoted = false)
        val after = PositionModel.applyEngineMove(b, move)
        assertEquals(Piece.EMPTY, after[fr * 8 + fc])
        val (tr, tc) = PositionModel.sqToRowCol(16)
        assertEquals(Piece.WHITE_MAN, after[tr * 8 + tc])
        assertEquals(1, PositionModel.counts(after).whiteMen)
    }

    @Test
    fun applyEngineMoveRemovesCaptures() {
        val b = PositionModel.emptyBoard()
        val whiteIdx = PositionModel.sqToRowCol(20).let { it.first * 8 + it.second }
        val blackIdx = PositionModel.sqToRowCol(16).let { it.first * 8 + it.second }
        b[whiteIdx] = Piece.WHITE_MAN
        b[blackIdx] = Piece.BLACK_MAN
        val move = EngineMove(from = 20, to = 12, notation = "a3-c5", path = listOf(20, 12), captures = listOf(16), promoted = false)
        val after = PositionModel.applyEngineMove(b, move)
        assertEquals(Piece.EMPTY, after[whiteIdx])
        assertEquals(Piece.EMPTY, after[blackIdx])
        val (tr, tc) = PositionModel.sqToRowCol(12)
        assertEquals(Piece.WHITE_MAN, after[tr * 8 + tc])
        assertEquals(0, PositionModel.counts(after).blackMen)
    }

    @Test
    fun applyEngineMovePromotesManReachingLastRank() {
        val b = PositionModel.emptyBoard()
        val startIdx = PositionModel.sqToRowCol(4).let { it.first * 8 + it.second } // a7, row 1
        b[startIdx] = Piece.WHITE_MAN
        val move = EngineMove(from = 4, to = 0, notation = "a7-b8", path = listOf(4, 0), captures = emptyList(), promoted = true)
        val after = PositionModel.applyEngineMove(b, move)
        assertEquals(Piece.EMPTY, after[startIdx])
        val (r, c) = PositionModel.sqToRowCol(0)
        assertEquals(Piece.WHITE_KING, after[r * 8 + c])

        val b2 = PositionModel.emptyBoard()
        val blackStart = PositionModel.sqToRowCol(27).let { it.first * 8 + it.second } // h2, row 6
        b2[blackStart] = Piece.BLACK_MAN
        val blackMove = EngineMove(from = 27, to = 31, notation = "h2-g1", path = listOf(27, 31), captures = emptyList(), promoted = true)
        val afterBlack = PositionModel.applyEngineMove(b2, blackMove)
        val (br, bc) = PositionModel.sqToRowCol(31)
        assertEquals(Piece.BLACK_KING, afterBlack[br * 8 + bc])
    }

    @Test
    fun applyEngineMoveAutoPromotesEvenWithoutFlag() {
        val (r4, c4) = PositionModel.sqToRowCol(4)
        val (r0, c0) = PositionModel.sqToRowCol(0)
        val board = PositionModel.emptyBoard()
        board[r4 * 8 + c4] = Piece.WHITE_MAN
        val move = EngineMove(from = 4, to = 0, notation = "", path = listOf(4, 0), captures = emptyList(), promoted = false)
        val after = PositionModel.applyEngineMove(board, move)
        assertEquals(Piece.WHITE_KING, after[r0 * 8 + c0])
    }

    @Test
    fun countsAndScoreHelpers() {
        val c = PositionModel.Counts(whiteMen = 2, whiteKings = 1, blackMen = 3, blackKings = 0)
        assertEquals(6, c.total)
        assertEquals(0.25, PositionModel.scoreToPawns(25), 1e-9)
        assertEquals(-0.35, PositionModel.scoreToPawns(-35), 1e-9)
        assertEquals(5, PositionModel.absDiff(3, -2))
    }

    @Test
    fun pieceCodesAndFlags() {
        assertEquals(Piece.EMPTY, Piece.fromCode('.'))
        assertEquals(Piece.WHITE_MAN, Piece.fromCode('w'))
        assertEquals(Piece.WHITE_KING, Piece.fromCode('W'))
        assertEquals(Piece.BLACK_MAN, Piece.fromCode('b'))
        assertEquals(Piece.BLACK_KING, Piece.fromCode('B'))
        assertEquals(Piece.UNKNOWN, Piece.fromCode('?'))
        assertEquals(Piece.UNKNOWN, Piece.fromCode('x'))
        assertTrue(Piece.WHITE_KING.isWhite)
        assertTrue(Piece.WHITE_KING.isKing)
        assertFalse(Piece.WHITE_KING.isBlack)
        assertTrue(Piece.BLACK_MAN.isBlack)
        assertFalse(Piece.BLACK_MAN.isKing)
        assertTrue(Piece.BLACK_KING.isPiece)
        assertFalse(Piece.EMPTY.isPiece)
        assertFalse(Piece.UNKNOWN.isPiece)
    }
}
