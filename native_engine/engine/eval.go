package engine

import "math/bits"

// Evaluation constants. Values are in centi-men (100 = one man).
const (
	PawnValue = 100
	KingValue = 320

	TempoBonus = 6

	WinScore  = 100000
	DrawScore = 0
	Infinity  = 999999
)

// menRowBonus rewards men for advancing toward promotion (white row 0). The
// curve is deliberately non-linear: a man on the penultimate rank is close to
// becoming a king and must be worth much more than a home-row man.
// Indexed by row (0 = promotion row, 7 = white home row).
var menRowBonus = [8]int{0, 90, 60, 40, 26, 15, 6, 0}

// Center squares: d4, e5, d5, e4 (bitboard indices 13,14,17,18).
var centerMask uint32 = (1 << 13) | (1 << 14) | (1 << 17) | (1 << 18)

// Edge columns (a and h files).
var edgeMask uint32 = (1 << 4) | (1 << 12) | (1 << 20) | (1 << 28) |
	(1 << 3) | (1 << 11) | (1 << 19) | (1 << 27)

// Back rank masks: white home rank row 7 (squares 28-31), black home rank
// row 0 (squares 0-3).
var whiteBackRank uint32 = 0xF0000000
var blackBackRank uint32 = 0x0000000F

// Evaluate returns a score for the given board from the perspective of
// `perspective`. Positive = good for perspective, negative = bad. The side to
// move receives a small tempo bonus.
func Evaluate(b Board, perspective Color) int {
	whiteScore := evaluateInternal(b)
	if b.Turn == White {
		whiteScore += TempoBonus
	} else {
		whiteScore -= TempoBonus
	}
	if perspective == Black {
		return -whiteScore
	}
	return whiteScore
}

// evaluateInternal returns the static score from White's perspective (without
// the tempo bonus).
func evaluateInternal(b Board) int {
	wMen := b.White
	bMen := b.Black
	wKings := b.WhiteKing
	bKings := b.BlackKing

	wMenCount := bits.OnesCount32(wMen)
	bMenCount := bits.OnesCount32(bMen)
	wKingCount := bits.OnesCount32(wKings)
	bKingCount := bits.OnesCount32(bKings)

	wTotal := wMenCount + wKingCount
	bTotal := bMenCount + bKingCount
	if wTotal == 0 && bTotal == 0 {
		return 0
	}
	if wTotal == 0 {
		return -WinScore
	}
	if bTotal == 0 {
		return WinScore
	}

	score := (wMenCount-bMenCount)*PawnValue + (wKingCount-bKingCount)*KingValue

	// Men: advancement, central files, edge penalty and home-rank guard.
	for m := wMen; m != 0; {
		sq := popLSB(&m)
		score += manPositionScore(sq, White)
	}
	for m := bMen; m != 0; {
		sq := popLSB(&m)
		score -= manPositionScore(sq, Black)
	}

	// Kings: long-diagonal / center placement plus mobility.
	occupied := b.Occupied()
	for k := wKings; k != 0; {
		sq := popLSB(&k)
		score += kingPositionScore(sq)
		score += kingMobility(sq, occupied) * 2
	}
	for k := bKings; k != 0; {
		sq := popLSB(&k)
		score -= kingPositionScore(sq)
		score -= kingMobility(sq, occupied) * 2
	}

	// Endgame: with few pieces left, active kings and central control matter
	// more; also slightly increase the relative value of a king.
	totalPieces := wTotal + bTotal
	if totalPieces <= 8 {
		score += (wKingCount - bKingCount) * 18
	}

	// A small bonus for men supporting each other on adjacent diagonals is
	// expensive to compute exhaustively; instead reward occupied center and
	// penalize immobile edge men via the position tables above.
	// Extra central control for both men and kings.
	score += (bits.OnesCount32((b.WhiteAll())&centerMask) -
		bits.OnesCount32((b.BlackAll())&centerMask)) * 4

	return score
}

// manPositionScore is orientation-aware: for black the board is rotated 180
// degrees so the same tables apply.
func manPositionScore(sq int, color Color) int {
	row, col := SquareToRowCol(sq)
	if color == Black {
		row = 7 - row
		col = 7 - col
	}
	score := menRowBonus[row]
	switch {
	case col == 0 || col == 7:
		score -= 6
	case col >= 2 && col <= 5:
		score += 5
	}
	// Guarding the home rank is useful early and in endgames.
	if row == 7 {
		score += 6
	}
	return score
}

// kingPositionScore is symmetric under 180-degree rotation.
func kingPositionScore(sq int) int {
	row, col := SquareToRowCol(sq)
	score := 0
	// Long diagonal a1-h8 (row+col == 7) is the "big road".
	if row+col == 7 {
		score += 14
	}
	if row >= 2 && row <= 5 && col >= 2 && col <= 5 {
		score += 8
	}
	if col == 0 || col == 7 {
		score -= 4
	}
	if row == 0 || row == 7 {
		score -= 2
	}
	return score
}

// kingMobility counts empty squares a king can reach along its diagonals
// until blocked by any piece.
func kingMobility(sq int, occupied uint32) int {
	count := 0
	for d := 0; d < 4; d++ {
		for _, next := range diagRays[sq][d] {
			if occupied&(uint32(1)<<next) != 0 {
				break
			}
			count++
		}
	}
	return count
}

// Keep helper names used by older code/tests if any.
func advancedPawnScore(men uint32, color Color) int {
	score := 0
	for m := men; m != 0; {
		sq := popLSB(&m)
		score += manPositionScore(sq, color)
	}
	return score
}
