package io.checkersai.checkers_ai

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class AnalysisLogicTest {

    @Test
    fun userSideResolvesFromSettingAndOrientation() {
        assertTrue(AnalysisLogic.userSideWhite("white", orientationFlipped = true))
        assertFalse(AnalysisLogic.userSideWhite("black", orientationFlipped = false))
        assertTrue(AnalysisLogic.userSideWhite("auto", orientationFlipped = false))
        assertFalse(AnalysisLogic.userSideWhite("auto", orientationFlipped = true))
    }

    @Test
    fun hintsAreAlwaysHiddenOnOpponentTurn() {
        // Playing white: shown on white's turn, hidden on black's turn.
        assertFalse(AnalysisLogic.hintHidden("white", false, turnWhite = true))
        assertTrue(AnalysisLogic.hintHidden("white", false, turnWhite = false))
        // Playing black: inverse.
        assertTrue(AnalysisLogic.hintHidden("black", false, turnWhite = true))
        assertFalse(AnalysisLogic.hintHidden("black", false, turnWhite = false))
        // Auto orientation: flipped board means the user is black.
        assertTrue(AnalysisLogic.hintHidden("auto", true, turnWhite = true))
        assertFalse(AnalysisLogic.hintHidden("auto", true, turnWhite = false))
        assertFalse(AnalysisLogic.hintHidden("auto", false, turnWhite = true))
        assertTrue(AnalysisLogic.hintHidden("auto", false, turnWhite = false))
        // Unknown turn: safe default is false; the UI shows the manual-turn card.
        assertFalse(AnalysisLogic.hintHidden("white", false, null))
        assertFalse(AnalysisLogic.hintHidden("auto", true, null))
    }

    @Test
    fun greyHighlightGivesOpponentOfMovedPiece() {
        val physical = PositionModel.emptyBoard()
        val highlighted = BooleanArray(64)
        // White moved into a highlighted square -> black to move.
        physical[3 * 8 + 0] = Piece.WHITE_MAN
        highlighted[2 * 8 + 1] = true // empty origin
        highlighted[3 * 8 + 0] = true // destination with white piece
        assertEquals(false, AnalysisLogic.turnFromGreyHighlight(physical, highlighted))
        assertEquals(false, AnalysisLogic.turnFromHighlight(physical, highlighted))

        // Black moved -> white to move.
        physical[3 * 8 + 0] = Piece.BLACK_MAN
        assertEquals(true, AnalysisLogic.turnFromGreyHighlight(physical, highlighted))

        // Only the empty origin is highlighted: no information.
        physical[3 * 8 + 0] = Piece.EMPTY
        assertNull(AnalysisLogic.turnFromGreyHighlight(physical, highlighted))

        // Conflicting pieces on grey cells: majority decides; equal split unknown.
        physical[1] = Piece.WHITE_MAN
        physical[8] = Piece.BLACK_MAN
        highlighted.fill(false)
        highlighted[1] = true
        highlighted[8] = true
        assertNull(AnalysisLogic.turnFromGreyHighlight(physical, highlighted))
        physical[2] = Piece.WHITE_MAN
        highlighted[2] = true
        assertEquals(false, AnalysisLogic.turnFromGreyHighlight(physical, highlighted))

        // Malformed highlight arrays are ignored.
        assertNull(AnalysisLogic.turnFromGreyHighlight(physical, BooleanArray(10)))
    }

    @Test
    fun pinkCaptureHighlightGivesSideToMove() {
        val physical = PositionModel.emptyBoard()
        val pink = BooleanArray(64)
        physical[5 * 8 + 4] = Piece.WHITE_MAN // e3
        pink[5 * 8 + 4] = true
        assertEquals(true, AnalysisLogic.turnFromCaptureHighlight(physical, pink))
        assertEquals(true, AnalysisLogic.turnFromHighlight(physical, BooleanArray(64), pink))

        physical[2 * 8 + 1] = Piece.BLACK_KING
        pink[2 * 8 + 1] = true
        assertNull(AnalysisLogic.turnFromCaptureHighlight(physical, pink))
        physical[6 * 8 + 4] = Piece.WHITE_MAN
        pink[6 * 8 + 4] = true
        assertEquals(true, AnalysisLogic.turnFromCaptureHighlight(physical, pink))

        pink.fill(false)
        physical[1] = Piece.BLACK_MAN
        pink[1] = true
        assertEquals(false, AnalysisLogic.turnFromCaptureHighlight(physical, pink))

        // Empty pink squares and malformed arrays give no answer.
        pink.fill(false)
        assertNull(AnalysisLogic.turnFromCaptureHighlight(physical, pink))
        assertNull(AnalysisLogic.turnFromCaptureHighlight(physical, BooleanArray(4)))
    }

    @Test
    fun goldRingHighlightGivesSideToMoveAndOverridesGrey() {
        val physical = PositionModel.emptyBoard()
        val gold = BooleanArray(64)
        val grey = BooleanArray(64)

        // 141813: gold ring on white h4/h2 -> white to move even though grey
        // marks black's last move (black king on g3).
        physical[4 * 8 + 7] = Piece.WHITE_MAN // h4
        physical[6 * 8 + 7] = Piece.WHITE_MAN // h2
        gold[4 * 8 + 7] = true
        gold[6 * 8 + 7] = true
        physical[2 * 8 + 6] = Piece.BLACK_KING // g3
        grey[0 * 8 + 4] = true // e1 empty origin
        grey[2 * 8 + 6] = true // g3 destination
        assertEquals(true, AnalysisLogic.turnFromGoldRingHighlight(physical, gold))
        assertEquals(
            true,
            AnalysisLogic.turnFromHighlight(physical, grey, BooleanArray(64), gold)
        )

        // Black ringed pieces mean black to move.
        val blackGold = BooleanArray(64)
        physical[4 * 8 + 1] = Piece.BLACK_MAN // b4
        blackGold[4 * 8 + 1] = true
        assertEquals(false, AnalysisLogic.turnFromGoldRingHighlight(physical, blackGold))
    }

    @Test
    fun warmGreyHighlightGivesCurrentSideAsMover() {
        val physical = PositionModel.emptyBoard()
        val grey = BooleanArray(64)

        // 141525: grey f2 (empty) + d4 (white man) on a warm theme -> white to
        // move (capture preview). The cool-theme interpretation would be black.
        physical[4 * 8 + 3] = Piece.WHITE_MAN // d4
        grey[6 * 8 + 5] = true // f2 empty
        grey[4 * 8 + 3] = true // d4 destination
        assertEquals(true, AnalysisLogic.turnFromWarmGrey(physical, grey))
        assertEquals(false, AnalysisLogic.turnFromGreyHighlight(physical, grey))
        assertEquals(
            true,
            AnalysisLogic.turnFromHighlight(physical, grey, BooleanArray(64), BooleanArray(64), warmTheme = true)
        )
        assertEquals(
            false,
            AnalysisLogic.turnFromHighlight(physical, grey, BooleanArray(64), BooleanArray(64), warmTheme = false)
        )

        // 141813-like warm board with a black piece on grey: black is the mover.
        grey.fill(false)
        physical.fill(Piece.EMPTY)
        physical[2 * 8 + 6] = Piece.BLACK_MAN
        grey[2 * 8 + 6] = true
        assertEquals(false, AnalysisLogic.turnFromWarmGrey(physical, grey))
    }

    @Test
    fun combinedHighlightsPreferGreyLastMoveThenPinkCaptureFallback() {
        val physical = PositionModel.emptyBoard()
        val grey = BooleanArray(64)
        val pink = BooleanArray(64)

        // 221559/221604/221858 pattern: grey marks black's last move (black
        // piece on destination d4/f2) and pink marks white capture e3/e1/g1.
        physical[4 * 8 + 3] = Piece.BLACK_MAN
        grey[2 * 8 + 1] = true
        grey[4 * 8 + 3] = true
        physical[5 * 8 + 4] = Piece.WHITE_MAN
        pink[5 * 8 + 4] = true
        assertEquals(true, AnalysisLogic.turnFromHighlight(physical, grey, pink))
        assertEquals(true, AnalysisLogic.turnFromHighlight(physical, grey))

        // Grey alone with only empty origin -> fall back to pink.
        grey.fill(false)
        grey[2 * 8 + 1] = true
        assertEquals(true, AnalysisLogic.turnFromHighlight(physical, grey, pink))

        // Pink black means black to move even if grey is empty.
        pink.fill(false)
        physical[2 * 8 + 3] = Piece.BLACK_MAN
        pink[2 * 8 + 3] = true
        assertEquals(false, AnalysisLogic.turnFromHighlight(physical, grey, pink))
    }

    @Test
    fun homeRowsFallbackDetectsWhoAlreadyMoved() {
        val initial = PositionModel.initialLogical()
        assertNull(AnalysisLogic.turnFromHomeRows(initial))

        // White advanced one man from row 5 to row 3 -> white just moved, black to move.
        val whiteMoved = initial.copyOf()
        whiteMoved[5 * 8 + 0] = Piece.EMPTY
        whiteMoved[3 * 8 + 0] = Piece.WHITE_MAN
        assertEquals(false, AnalysisLogic.turnFromHomeRows(whiteMoved))

        // Black advanced one man from row 2 to row 4 -> black just moved, white to move.
        val blackMoved = initial.copyOf()
        blackMoved[2 * 8 + 1] = Piece.EMPTY
        blackMoved[4 * 8 + 1] = Piece.BLACK_MAN
        assertEquals(true, AnalysisLogic.turnFromHomeRows(blackMoved))

        // A king that travelled far still counts as progress; side with more
        // advancement is the one that moved, so the other side is to move.
        val both = initial.copyOf()
        both[5 * 8 + 0] = Piece.EMPTY
        both[1 * 8 + 7] = Piece.WHITE_MAN
        both[2 * 8 + 1] = Piece.EMPTY
        both[0 * 8 + 0] = Piece.BLACK_MAN
        assertEquals(false, AnalysisLogic.turnFromHomeRows(both))

        // No pieces at all: unknown, not a crash.
        assertNull(AnalysisLogic.turnFromHomeRows(PositionModel.emptyBoard()))
    }

    @Test
    fun legalTransitionOverridesWarmGreyAndKeepsQueue() {
        // After white's move black is to move (prevTurn=false). Black's reply
        // is a legal 1-ply transition; even if warm grey points at black, the
        // next turn is white.
        assertEquals(
            true,
            AnalysisLogic.resolveTransitionTurn(
                prevTurn = false,
                transitionMover = false,
                matchedTwoPlies = false,
                highlightTurn = false
            )
        )
        // White's move from the same previous turn.
        assertEquals(
            false,
            AnalysisLogic.resolveTransitionTurn(
                prevTurn = false,
                transitionMover = true,
                matchedTwoPlies = false,
                highlightTurn = true
            )
        )
        // A multi-capture continues with the same side.
        assertEquals(
            false,
            AnalysisLogic.resolveTransitionTurn(
                prevTurn = false,
                transitionMover = false,
                matchedTwoPlies = true,
                highlightTurn = null
            )
        )
        // No legal match: highlight first, then opponent of previous turn.
        assertEquals(
            false,
            AnalysisLogic.resolveTransitionTurn(
                prevTurn = true,
                transitionMover = null,
                matchedTwoPlies = false,
                highlightTurn = false
            )
        )
        assertEquals(
            false,
            AnalysisLogic.resolveTransitionTurn(
                prevTurn = true,
                transitionMover = null,
                matchedTwoPlies = false,
                highlightTurn = null
            )
        )
        assertNull(
            AnalysisLogic.resolveTransitionTurn(
                prevTurn = null,
                transitionMover = null,
                matchedTwoPlies = false,
                highlightTurn = null
            )
        )
    }

    private fun canDispatch(
        active: Boolean = true,
        autoPlay: Boolean = true,
        serviceReady: Boolean = true,
        ownAppForeground: Boolean = false,
        stable: Boolean = true,
        stableAgeMs: Long = 300L,
        recommendationMatches: Boolean = true,
        hintHidden: Boolean = false,
        turnWhite: Boolean? = true,
        pathLength: Int = 2,
        key: String = "sig|w|13,20",
        lastKey: String? = "sig|w|older",
        sinceLastDispatchMs: Long? = 2000L
    ): Boolean = AutoPlayLogic.canDispatch(
        active, autoPlay, serviceReady, ownAppForeground,
        stable, stableAgeMs, recommendationMatches, hintHidden, turnWhite,
        pathLength, key, lastKey, sinceLastDispatchMs
    )

    @Test
    fun autoPlayAcceptsFreshStableOwnTurnRecommendation() {
        assertTrue(canDispatch())
        assertTrue(canDispatch(sinceLastDispatchMs = null))
        assertTrue("exactly at cooldown", canDispatch(sinceLastDispatchMs = AutoPlayLogic.COOLDOWN_MS))
        assertTrue("exactly at max age", canDispatch(stableAgeMs = AutoPlayLogic.MAX_STABLE_AGE_MS))
        assertTrue(canDispatch(lastKey = null))
    }

    @Test
    fun autoPlayRefusesUnsafeOrDuplicateDispatches() {
        assertFalse("inactive", canDispatch(active = false))
        assertFalse("disabled", canDispatch(autoPlay = false))
        assertFalse("no accessibility", canDispatch(serviceReady = false))
        assertFalse("own app foreground", canDispatch(ownAppForeground = true))
        assertFalse("not stable", canDispatch(stable = false))
        assertFalse("negative age", canDispatch(stableAgeMs = -5L))
        assertFalse("stale position", canDispatch(stableAgeMs = AutoPlayLogic.MAX_STABLE_AGE_MS + 1))
        assertFalse("stale recommendation", canDispatch(recommendationMatches = false))
        assertFalse("opponent turn", canDispatch(hintHidden = true))
        assertFalse("unknown turn", canDispatch(turnWhite = null))
        assertFalse("short path", canDispatch(pathLength = 1))
        assertFalse("empty key", canDispatch(key = ""))
        assertFalse("same move again", canDispatch(lastKey = "sig|w|13,20"))
        assertFalse("cooldown", canDispatch(sinceLastDispatchMs = AutoPlayLogic.COOLDOWN_MS - 1))
    }

    @Test
    fun autoPlayTapPointsFollowBoardOrientationAndOnlyTapFirstLast() {
        val board = BoardRect(left = 10f, top = 20f, size = 800f) // cell 100
        val normal = AutoPlayLogic.tapPoints(board, listOf(13, 20), flipped = false) // c5 -> a3
        assertEquals(2, normal.size)
        assertEquals(260f, normal[0].first, 0.01f) // c: col 2.5
        assertEquals(370f, normal[0].second, 0.01f) // c5: row 3.5
        assertEquals(60f, normal[1].first, 0.01f) // a: col 0.5
        assertEquals(570f, normal[1].second, 0.01f) // a3: row 5.5

        val rotated = AutoPlayLogic.tapPoints(board, listOf(13, 20), flipped = true)
        assertEquals(560f, rotated[0].first, 0.01f) // rotated row 4, col 5
        assertEquals(470f, rotated[0].second, 0.01f)
        assertEquals(760f, rotated[1].first, 0.01f) // rotated row 2, col 7
        assertEquals(270f, rotated[1].second, 0.01f)

        // Multi-capture path taps only the source and the final landing square.
        val long = AutoPlayLogic.tapPoints(board, listOf(13, 9, 6, 1), flipped = false)
        assertEquals(2, long.size)
        assertEquals(260f, long[0].first, 0.01f)
        assertEquals(370f, long[0].second, 0.01f)
        assertEquals(360f, long[1].first, 0.01f) // sq 1 = d8 (row 0, col 3)
        assertEquals(70f, long[1].second, 0.01f)

        // Four captured pieces: the path has five landing squares, still only
        // the starting piece and the final destination are tapped.
        val fourCaptures = AutoPlayLogic.tapPoints(board, listOf(10, 17, 26, 19, 28), false)
        assertEquals(2, fourCaptures.size)
        assertEquals(AutoPlayLogic.tapPoints(board, listOf(10, 28), false), fourCaptures)

        assertTrue(AutoPlayLogic.tapPoints(board, listOf(13), false).isEmpty())
        assertTrue(AutoPlayLogic.tapPoints(board, listOf(13, 40), false).isEmpty())
    }
}
