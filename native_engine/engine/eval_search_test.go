package engine

import (
	"context"
	"testing"
	"time"
)

func mustFEN(t *testing.T, fen string) Board {
	t.Helper()
	b, err := ParseFEN(fen)
	if err != nil {
		t.Fatalf("ParseFEN(%q): %v", fen, err)
	}
	return b
}

func TestEvaluateIsZeroSumAndSymmetric(t *testing.T) {
	b := mustFEN(t, "B:W19,22,23,24,25,26,27,29,30:B1,3,4,5,8,9,10,11,13")
	if w, bl := Evaluate(b, White), Evaluate(b, Black); w != -bl {
		t.Fatalf("Evaluate not zero-sum: white=%d black=%d", w, bl)
	}
	// Starting position is materially and positionally symmetric; only tempo
	// differs, so the static score must be tiny.
	start := NewBoard()
	if got := Evaluate(start, start.Turn); got < -15 || got > 15 {
		t.Fatalf("initial position static eval should be near zero, got %d", got)
	}
}

func TestEvaluateMaterialAndAdvancement(t *testing.T) {
	// Extra white man should be clearly positive for White.
	moreMen := mustFEN(t, "W:W21,22,23:B2")
	if got := Evaluate(moreMen, White); got < 80 {
		t.Fatalf("extra men should be worth at least ~80, got %d", got)
	}
	// A man one step from promotion (a7, internal sq 4) is worth much more
	// than a home-row man (a1, internal sq 28). FEN numbers are 1-based.
	nearPromo := mustFEN(t, "W:W5:B27")
	homeRow := mustFEN(t, "W:W29:B27")
	if Evaluate(nearPromo, White) <= Evaluate(homeRow, White)+50 {
		t.Fatalf("advancement should be rewarded: near=%d home=%d",
			Evaluate(nearPromo, White), Evaluate(homeRow, White))
	}
	// A king is clearly stronger than a man.
	king := mustFEN(t, "W:WK14:B27")
	man := mustFEN(t, "W:W14:B27")
	if Evaluate(king, White) <= Evaluate(man, White)+150 {
		t.Fatalf("king should beat man by a wide margin: king=%d man=%d",
			Evaluate(king, White), Evaluate(man, White))
	}
}

func TestEvaluateMobilityAndCenter(t *testing.T) {
	// A king in the centre (d4, sq 17) has more mobility than one in a corner
	// (h8, sq 3) with the same black man present.
	centre := mustFEN(t, "W:WK18:B1")
	corner := mustFEN(t, "W:WK4:B1")
	if Evaluate(centre, White) <= Evaluate(corner, White) {
		t.Fatalf("central mobile king should score higher: centre=%d corner=%d",
			Evaluate(centre, White), Evaluate(corner, White))
	}
}

func TestSearchPrefersMultiCapture(t *testing.T) {
	// White king on a1 (sq 28) can take both black men c3 (sq 21) and e3 (sq 22).
	b := mustFEN(t, "W:WK29:B22,23")
	legal := GenerateMoves(b)
	maxCaps := 0
	for _, m := range legal {
		if len(m.Captures) > maxCaps {
			maxCaps = len(m.Captures)
		}
	}
	if maxCaps != 2 {
		t.Fatalf("test setup should offer a 2-piece capture, legal moves: %v", legal)
	}
	s := NewSearcher(DefaultConfig())
	res := s.Search(b, 6, 2*time.Second)
	if len(res.BestMove.Captures) != 2 {
		t.Fatalf("search should choose the 2-piece capture, got %s (captures=%d)",
			res.BestMove.Notation(), len(res.BestMove.Captures))
	}
}

func TestSearchPrefersPromotion(t *testing.T) {
	// White man a7 (sq 4) can promote on b8; the alternative a1-b2 is quiet.
	b := mustFEN(t, "W:W5,29:B4")
	s := NewSearcher(DefaultConfig())
	res := s.Search(b, 6, 2*time.Second)
	if res.BestMove.From != 4 || SquareToNotation(res.BestMove.To) != "b8" || !res.BestMove.Promoted {
		t.Fatalf("search should promote with a7-b8, got %+v (%s)",
			res.BestMove, res.BestMove.Notation())
	}
}

func TestSearchRespectsTimeLimitAndCancellation(t *testing.T) {
	b := NewBoard()
	s := NewSearcher(DefaultConfig())
	started := time.Now()
	res := s.Search(b, 30, 150*time.Millisecond)
	elapsed := time.Since(started)
	if elapsed > 1500*time.Millisecond {
		t.Fatalf("search overran 150 ms budget: %v", elapsed)
	}
	if res.BestMove.From == 0 && res.BestMove.To == 0 && len(res.PV) == 0 {
		t.Fatal("search returned no move")
	}
	legal := false
	for _, m := range GenerateMoves(b) {
		if m.From == res.BestMove.From && m.To == res.BestMove.To {
			legal = true
			break
		}
	}
	if !legal {
		t.Fatalf("returned illegal move %+v", res.BestMove)
	}

	// Cancellation should stop a deep search promptly.
	ctx, cancel := context.WithCancel(context.Background())
	s2 := NewSearcher(DefaultConfig())
	done := make(chan SearchResult, 1)
	go func() { done <- s2.SearchWithContext(ctx, b, 30) }()
	time.Sleep(40 * time.Millisecond)
	cancel()
	select {
	case out := <-done:
		if out.BestMove.From == 0 && out.BestMove.To == 0 && len(out.PV) == 0 {
			t.Fatal("cancelled search returned no fallback move")
		}
	case <-time.After(1 * time.Second):
		t.Fatal("search did not stop after context cancellation")
	}
}

func TestSearchFindsDepthInReasonableTime(t *testing.T) {
	b := NewBoard()
	s := NewSearcher(DefaultConfig())
	res := s.Search(b, 30, 500*time.Millisecond)
	if res.Depth < 6 {
		t.Fatalf("expected at least depth 6 in 500 ms, got %d (nodes=%d)", res.Depth, res.Nodes)
	}
	if res.Nodes < 1000 {
		t.Fatalf("suspiciously few nodes searched: %d", res.Nodes)
	}
}
