// Package mobileengine is the small gomobile-friendly facade around the
// vendored KapaSique engine (MIT). It is intentionally stateless from Java's
// point of view: each request is identified by a caller-provided token.
package mobileengine

import (
	"context"
	"encoding/json"
	"sync"
	"time"

	"checkersai/native/engine"
)

type Engine struct {
	mu      sync.Mutex
	cancels map[string]context.CancelFunc
}

func NewEngine() *Engine {
	return &Engine{cancels: make(map[string]context.CancelFunc)}
}

// Initialize is kept for API symmetry; the engine has no global resources.
func (e *Engine) Initialize() bool { return true }

type searchResponse struct {
	OK        bool   `json:"ok"`
	Error     string `json:"error,omitempty"`
	From      int    `json:"from"`
	To        int    `json:"to"`
	FromName  string `json:"fromName"`
	ToName    string `json:"toName"`
	Notation  string `json:"notation"`
	Path      []int  `json:"path"`
	Captures  []int  `json:"captures"`
	Promoted  bool   `json:"promoted"`
	Score     int    `json:"score"`
	Depth     int    `json:"depth"`
	Nodes     int64  `json:"nodes"`
	ElapsedMs int64  `json:"elapsedMs"`
	Completed bool   `json:"completed"`
	FEN       string `json:"fen"`
}

// BestMove searches a position. timeMs is a hard wall-clock budget; the
// function always returns the best move from the last fully completed
// iteration, or the first legal move if no iteration completed in time.
func (e *Engine) BestMove(fen string, maxDepth int, timeMs int, token string) string {
	b, err := engine.ParseFEN(fen)
	if err != nil {
		return errJSON(err.Error())
	}
	if len(engine.GenerateMoves(b)) == 0 {
		return errJSON("no legal moves")
	}
	if maxDepth < 1 {
		maxDepth = 8
	}
	if maxDepth > 40 {
		maxDepth = 40
	}
	if timeMs < 50 {
		timeMs = 2000
	}
	if timeMs > 30000 {
		timeMs = 30000
	}

	ctx, cancel := context.WithTimeout(context.Background(), time.Duration(timeMs)*time.Millisecond)
	if token != "" {
		e.mu.Lock()
		if old, ok := e.cancels[token]; ok {
			old()
		}
		e.cancels[token] = cancel
		e.mu.Unlock()
		defer func() {
			e.mu.Lock()
			delete(e.cancels, token)
			e.mu.Unlock()
		}()
	}
	defer cancel()

	cfg := engine.DefaultConfig()
	cfg.MaxDepth = maxDepth
	cfg.TimeLimit = time.Duration(timeMs) * time.Millisecond
	s := engine.NewSearcher(cfg)
	res := s.SearchWithContext(ctx, b, maxDepth)
	if res.BestMove.From == 0 && res.BestMove.To == 0 && len(res.PV) == 0 {
		return errJSON("search returned no move")
	}

	m := res.BestMove
	if len(m.Path) == 0 {
		m.Path = []int{m.From, m.To}
	}
	path := append([]int(nil), m.Path...)
	if path[0] != m.From {
		path = append([]int{m.From}, path...)
	}
	if path[len(path)-1] != m.To {
		path = append(path, m.To)
	}
	// If the root result fell back to the PV move, make sure it is a full
	// Move (a TT move may only contain From/To).
	if len(m.Captures) == 0 {
		for _, legal := range engine.GenerateMoves(b) {
			if legal.From == m.From && legal.To == m.To {
				m = legal
				path = append([]int(nil), legal.Path...)
				if len(path) == 0 {
					path = []int{legal.From, legal.To}
				}
				if len(path) < 2 {
					path = []int{legal.From, legal.To}
				}
				break
			}
		}
	}
	if len(m.Path) == 0 {
		m.Path = path
	}

	resp := searchResponse{
		OK: true, From: m.From, To: m.To,
		FromName: engine.SquareToNotation(m.From), ToName: engine.SquareToNotation(m.To),
		Notation: m.Notation(), Path: path, Captures: append([]int(nil), m.Captures...),
		Promoted: m.Promoted, Score: res.Score, Depth: res.Depth, Nodes: res.Nodes,
		ElapsedMs: res.Elapsed.Milliseconds(), Completed: res.Completed, FEN: b.ToFEN(),
	}
	out, _ := json.Marshal(resp)
	return string(out)
}

func (e *Engine) Cancel(token string) {
	if token == "" {
		return
	}
	e.mu.Lock()
	c := e.cancels[token]
	delete(e.cancels, token)
	e.mu.Unlock()
	if c != nil {
		c()
	}
}

func (e *Engine) LegalMoves(fen string) string {
	b, err := engine.ParseFEN(fen)
	if err != nil {
		return errJSON(err.Error())
	}
	moves := engine.GenerateMoves(b)
	type item struct {
		From     int    `json:"from"`
		To       int    `json:"to"`
		Notation string `json:"notation"`
		Path     []int  `json:"path"`
		Captures []int  `json:"captures"`
		Promoted bool   `json:"promoted"`
	}
	items := make([]item, 0, len(moves))
	for _, m := range moves {
		items = append(items, item{From: m.From, To: m.To, Notation: m.Notation(), Path: m.Path, Captures: m.Captures, Promoted: m.Promoted})
	}
	out, _ := json.Marshal(map[string]any{"ok": true, "moves": items, "fen": b.ToFEN()})
	return string(out)
}

func (e *Engine) Perft(fen string, depth int) int {
	b, err := engine.ParseFEN(fen)
	if err != nil || depth < 0 || depth > 10 {
		return -1
	}
	return perft(b, depth)
}

func perft(b engine.Board, depth int) int {
	if depth == 0 {
		return 1
	}
	moves := engine.GenerateMoves(b)
	if depth == 1 {
		return len(moves)
	}
	n := 0
	for _, m := range moves {
		n += perft(engine.ApplyMove(b, m), depth-1)
	}
	return n
}

func errJSON(msg string) string {
	b, _ := json.Marshal(map[string]any{"ok": false, "error": msg})
	return string(b)
}
