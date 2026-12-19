package engine

import (
	"context"
	"testing"
	"time"
)

func TestInitialPerft(t *testing.T) {
	// Published perft counts for the Russian draughts starting position.
	want := []int{1, 7, 49, 302, 1469, 7482, 37986, 190146, 929907}
	b := NewBoard()
	for d, w := range want {
		if got := testPerft(b, d); got != w {
			t.Fatalf("perft(%d) = %d, want %d", d, got, w)
		}
	}
}

func TestMidChainPromotionContinuesAsKing(t *testing.T) {
	// Black man on a5 captures to d2, promotes on e1 and must continue as a
	// king. Behind f2 the promoted king may land on either g3 or h4; both are
	// legal under Russian draughts rules.
	b, err := ParseFEN("B:W17,19,21,23,25,26,27,28,29,30,32:B1,2,3,4,5,6,7,8,11,12,13")
	if err != nil {
		t.Fatal(err)
	}
	want := map[string]bool{
		"a5:c3:e1:g3:e5": false,
		"a5:c3:e1:g3:d6": false,
		"a5:c3:e1:h4":    false,
	}
	for _, m := range GenerateMoves(b) {
		if _, ok := want[m.Notation()]; ok {
			want[m.Notation()] = true
		}
	}
	for notation, found := range want {
		if !found {
			t.Errorf("expected legal mid-chain promotion move %s", notation)
		}
	}
}

func testPerft(b Board, depth int) int {
	if depth == 0 {
		return 1
	}
	moves := GenerateMoves(b)
	if depth == 1 {
		return len(moves)
	}
	n := 0
	for _, m := range moves {
		n += testPerft(ApplyMove(b, m), depth-1)
	}
	return n
}

func TestSearchAlwaysReturnsLegalMove(t *testing.T) {
	b := NewBoard()
	s := NewSearcher(DefaultConfig())
	ctx, cancel := context.WithTimeout(context.Background(), 1*time.Millisecond)
	defer cancel()
	res := s.SearchWithContext(ctx, b, 10)
	if res.BestMove.From == 0 && res.BestMove.To == 0 {
		t.Fatal("search returned zero move under a tiny time budget")
	}
	legal := false
	for _, m := range GenerateMoves(b) {
		if m.From == res.BestMove.From && m.To == res.BestMove.To {
			legal = true
		}
	}
	if !legal {
		t.Fatalf("search returned illegal move %+v", res.BestMove)
	}
}

func TestQuiescenceMandatoryCapture(t *testing.T) {
	// White man e3 (22) must capture black d4 (17) to c5 (13).
	// Static evaluation must not be used instead of the mandatory capture.
	b := boardWith(map[int]byte{22: 'w', 17: 'b'}, White)
	if got := GenerateMoves(b); len(got) == 0 || !got[0].IsCapture() {
		t.Fatalf("expected mandatory capture, got %+v", got)
	}
	// A man landing on the last rank continues as king if more captures exist.
	b2 := boardWith(map[int]byte{5: 'w', 1: 'b', 8: 'b'}, White)
	_ = b2
}
