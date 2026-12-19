package io.checkersai.checkers_ai

import kotlin.math.abs

enum class Piece(val code: Char) {
    EMPTY('.'), WHITE_MAN('w'), WHITE_KING('W'), BLACK_MAN('b'), BLACK_KING('B'), UNKNOWN('?');

    val isWhite: Boolean get() = this == WHITE_MAN || this == WHITE_KING
    val isBlack: Boolean get() = this == BLACK_MAN || this == BLACK_KING
    val isKing: Boolean get() = this == WHITE_KING || this == BLACK_KING
    val isPiece: Boolean get() = isWhite || isBlack

    companion object {
        fun fromCode(code: Char): Piece = entries.firstOrNull { it.code == code } ?: UNKNOWN
    }
}

/**
 * Canonical engine coordinates: 32 dark squares numbered 0..31, row 0 = rank 8
 * (top), row 7 = rank 1 (bottom). 64-cell arrays always use row*8+col.
 */
object PositionModel {
    fun playable(row: Int, col: Int): Boolean = ((row + col) and 1) == 1

    fun sqToRowCol(sq: Int): Pair<Int, Int> {
        val row = sq / 4
        var col = (sq % 4) * 2
        if (row % 2 == 0) col += 1
        return row to col
    }

    fun rowColToSq(row: Int, col: Int): Int {
        if (row !in 0..7 || col !in 0..7 || !playable(row, col)) return -1
        return row * 4 + col / 2
    }

    fun sqToNotation(sq: Int): String {
        val (r, c) = sqToRowCol(sq)
        return "${('a' + c)}${8 - r}"
    }

    fun emptyBoard(): Array<Piece> = Array(64) { Piece.EMPTY }

    fun initialLogical(turnWhite: Boolean = true): Array<Piece> {
        val b = emptyBoard()
        for (r in 0..2) for (c in 0..7) if (playable(r, c)) b[r * 8 + c] = Piece.BLACK_MAN
        for (r in 5..7) for (c in 0..7) if (playable(r, c)) b[r * 8 + c] = Piece.WHITE_MAN
        return b
    }

    /** Rotates the physical screen grid into canonical orientation if needed. */
    fun physicalToLogical(physical: Array<Piece>, flipped: Boolean): Array<Piece> {
        if (!flipped) return physical.copyOf()
        val out = emptyBoard()
        for (r in 0..7) for (c in 0..7) {
            out[(7 - r) * 8 + (7 - c)] = physical[r * 8 + c]
        }
        return out
    }

    fun logicalToPhysical(logical: Array<Piece>, flipped: Boolean): Array<Piece> {
        if (!flipped) return logical.copyOf()
        val out = emptyBoard()
        for (r in 0..7) for (c in 0..7) {
            out[(7 - r) * 8 + (7 - c)] = logical[r * 8 + c]
        }
        return out
    }

    fun signature(cells: Array<Piece>): String = buildString(64) { cells.forEach { append(it.code) } }

    fun toFen(logical: Array<Piece>, turnWhite: Boolean): String {
        val white = StringBuilder()
        val black = StringBuilder()
        for (sq in 0..31) {
            val (r, c) = sqToRowCol(sq)
            val p = logical[r * 8 + c]
            val target = if (p.isWhite) white else if (p.isBlack) black else null
            if (target == null) continue
            if (target.isNotEmpty()) target.append(',')
            if (p.isKing) target.append('K')
            target.append(sq + 1)
        }
        return "${if (turnWhite) 'W' else 'B'}:W$white:B$black"
    }

    fun applyEngineMove(logical: Array<Piece>, move: EngineMove): Array<Piece> {
        val out = logical.copyOf()
        val (fr, fc) = sqToRowCol(move.from)
        val (tr, tc) = sqToRowCol(move.to)
        val moving = out[fr * 8 + fc]
        out[fr * 8 + fc] = Piece.EMPTY
        for (cap in move.captures) {
            val (cr, cc) = sqToRowCol(cap)
            out[cr * 8 + cc] = Piece.EMPTY
        }
        var placed = moving
        if (move.promoted && (moving == Piece.WHITE_MAN || moving == Piece.BLACK_MAN)) {
            placed = if (moving == Piece.WHITE_MAN) Piece.WHITE_KING else Piece.BLACK_KING
        }
        // Safety: a man ending on the last rank is always a king.
        if (placed == Piece.WHITE_MAN && tr == 0) placed = Piece.WHITE_KING
        if (placed == Piece.BLACK_MAN && tr == 7) placed = Piece.BLACK_KING
        out[tr * 8 + tc] = placed
        return out
    }

    fun same(a: Array<Piece>, b: Array<Piece>): Boolean {
        for (i in 0..63) if (a[i] != b[i]) return false
        return true
    }

    fun applyPath(logical: Array<Piece>, from: Int, to: Int, captures: List<Int>, promoted: Boolean): Array<Piece> =
        applyEngineMove(logical, EngineMove(from, to, "", emptyList(), captures, promoted))

    /** Is there a legal move for [moverWhite] from [from] that produces [to]? */
    fun matchingMoves(bridge: EngineBridge, from: Array<Piece>, moverWhite: Boolean, to: Array<Piece>): List<EngineMove> {
        val fen = toFen(from, moverWhite)
        return bridge.legalMoves(fen).filter { same(applyEngineMove(from, it), to) }
    }

    /** All legal moves for [moverWhite] in [from]. */
    fun legalMovesFor(bridge: EngineBridge, from: Array<Piece>, moverWhite: Boolean): List<EngineMove> =
        bridge.legalMoves(toFen(from, moverWhite))

    data class Counts(val whiteMen: Int, val whiteKings: Int, val blackMen: Int, val blackKings: Int) {
        val total get() = whiteMen + whiteKings + blackMen + blackKings
    }

    fun counts(logical: Array<Piece>): Counts {
        var wm = 0; var wk = 0; var bm = 0; var bk = 0
        for (p in logical) when (p) {
            Piece.WHITE_MAN -> wm++
            Piece.WHITE_KING -> wk++
            Piece.BLACK_MAN -> bm++
            Piece.BLACK_KING -> bk++
            else -> {}
        }
        return Counts(wm, wk, bm, bk)
    }

    /** Structural sanity check for a Russian draughts position. */
    fun structurallyValid(logical: Array<Piece>): Boolean {
        val c = counts(logical)
        if (c.whiteMen + c.whiteKings > 12 || c.blackMen + c.blackKings > 12) return false
        if (c.total == 0) return false
        for (sq in 0..31) {
            val (r, col) = sqToRowCol(sq)
            val p = logical[r * 8 + col]
            if (p == Piece.WHITE_MAN && r == 0) return false
            if (p == Piece.BLACK_MAN && r == 7) return false
        }
        return true
    }

    fun isInitial(logical: Array<Piece>): Boolean {
        val init = initialLogical()
        return same(logical, init)
    }

    fun numbersOnly(fen: String): String {
        // Diagnostic helper: keep output short and deterministic.
        return fen
    }

    fun scoreToPawns(score: Int): Double = score / 100.0

    fun absDiff(a: Int, b: Int): Int = abs(a - b)
}
