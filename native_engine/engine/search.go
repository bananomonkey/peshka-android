package engine

import (
	"context"
	"time"
)

// EngineConfig controls the search. The defaults are deliberately modest for
// mobile devices: a huge transposition table is not useful if Android kills
// the process for using hundreds of megabytes.
type EngineConfig struct {
	MaxDepth     int
	TimeLimit    time.Duration
	TTSize       int
	UseKillers   bool
	UseHistory   bool
	QuiesceDepth int
}

func DefaultConfig() EngineConfig {
	return EngineConfig{
		MaxDepth:     16,
		TimeLimit:    3 * time.Second,
		TTSize:       1 << 19, // compact entries, about 12 MiB
		UseKillers:   true,
		UseHistory:   true,
		QuiesceDepth: 8,
	}
}

// TTFlag follows the usual exact/lower/upper bound convention.
type TTFlag uint8

const (
	TTExact TTFlag = iota
	TTLowerBound
	TTUpperBound
)

// TTEntry is intentionally compact. Go slices in every entry would consume
// hundreds of megabytes on a phone.
type TTEntry struct {
	Key     uint64
	Score   int32
	From    int8
	To      int8
	Depth   int8
	Flag    TTFlag
	HasMove bool
}

type TranspositionTable struct {
	entries []TTEntry
	mask    uint64
}

func NewTranspositionTable(size int) *TranspositionTable {
	if size < 1024 {
		size = 1024
	}
	actual := 1
	for actual < size {
		actual <<= 1
	}
	return &TranspositionTable{entries: make([]TTEntry, actual), mask: uint64(actual - 1)}
}

func (tt *TranspositionTable) Probe(hash uint64) (TTEntry, bool) {
	if tt == nil || len(tt.entries) == 0 {
		return TTEntry{}, false
	}
	e := tt.entries[hash&tt.mask]
	return e, e.Key == hash && e.Depth > 0
}

func (tt *TranspositionTable) Store(hash uint64, depth int, score int, flag TTFlag, move Move, hasMove bool) {
	if tt == nil || len(tt.entries) == 0 {
		return
	}
	idx := hash & tt.mask
	e := tt.entries[idx]
	if e.Key != hash || int(e.Depth) <= depth {
		tt.entries[idx] = TTEntry{
			Key: hash, Score: int32(score), From: int8(move.From), To: int8(move.To),
			Depth: int8(depth), Flag: flag, HasMove: hasMove,
		}
	}
}

func (tt *TranspositionTable) Clear() {
	if tt != nil {
		clear(tt.entries)
	}
}

type killerEntry struct {
	from, to int8
	valid    bool
}

type historyTable [2][32][32]int

func (h *historyTable) add(color Color, m Move, depth int) {
	c := 0
	if color == Black {
		c = 1
	}
	v := h[c][m.From][m.To] + depth*depth
	if v > 1_000_000 {
		v = 1_000_000
	}
	h[c][m.From][m.To] = v
}

func (h *historyTable) score(color Color, m Move) int {
	c := 0
	if color == Black {
		c = 1
	}
	return h[c][m.From][m.To]
}

type SearchResult struct {
	Score     int
	BestMove  Move
	PV        []Move
	Nodes     int64
	Depth     int
	Elapsed   time.Duration
	Completed bool
}

const (
	mateThreshold  = WinScore - 1000
	maxSearchPly   = 62
	stopCheckMask  = 511
	aspirationBase = 40
)

type Searcher struct {
	Config       EngineConfig
	TT           *TranspositionTable
	killers      [64][2]killerEntry
	history      historyTable
	Nodes        int64
	ctx          context.Context
	start        time.Time
	stopped      bool
	checkCounter int64
}

func NewSearcher(cfg EngineConfig) *Searcher {
	if cfg.MaxDepth <= 0 {
		cfg.MaxDepth = 16
	}
	if cfg.TTSize <= 0 {
		cfg.TTSize = 1 << 19
	}
	if cfg.QuiesceDepth <= 0 {
		cfg.QuiesceDepth = 8
	}
	return &Searcher{Config: cfg, TT: NewTranspositionTable(cfg.TTSize)}
}

func (s *Searcher) Search(b Board, maxDepth int, timeLimit time.Duration) SearchResult {
	ctx, cancel := context.WithTimeout(context.Background(), timeLimit)
	defer cancel()
	return s.SearchWithContext(ctx, b, maxDepth)
}

// shouldStop checks the context/time budget periodically so the hot search
// loop avoids calling time.Now() at every node.
func (s *Searcher) shouldStop() bool {
	if s.stopped {
		return true
	}
	s.checkCounter++
	if s.checkCounter&stopCheckMask != 0 {
		return false
	}
	if s.ctx.Err() != nil {
		s.stopped = true
		return true
	}
	if deadline, ok := s.ctx.Deadline(); ok && !time.Now().Before(deadline) {
		s.stopped = true
		return true
	}
	return false
}

func absInt(v int) int {
	if v < 0 {
		return -v
	}
	return v
}

func maxInt(a, b int) int {
	if a > b {
		return a
	}
	return b
}

func minInt(a, b int) int {
	if a < b {
		return a
	}
	return b
}

func scoreToTT(score, ply int) int {
	if score > mateThreshold {
		return score + ply
	}
	if score < -mateThreshold {
		return score - ply
	}
	return score
}

func scoreFromTT(score, ply int) int {
	if score > mateThreshold {
		return score - ply
	}
	if score < -mateThreshold {
		return score + ply
	}
	return score
}

func (s *Searcher) SearchWithContext(ctx context.Context, b Board, maxDepth int) SearchResult {
	s.ctx = ctx
	s.start = time.Now()
	s.Nodes = 0
	s.checkCounter = 0
	s.stopped = false
	s.killers = [64][2]killerEntry{}
	s.history = historyTable{}
	s.TT.Clear()

	if maxDepth < 1 {
		maxDepth = 1
	}
	if maxDepth > maxSearchPly {
		maxDepth = maxSearchPly
	}

	start := s.start
	moves := GenerateMoves(b)
	if len(moves) == 0 {
		return SearchResult{Score: -WinScore, Elapsed: time.Since(start), Completed: true}
	}

	best := SearchResult{
		BestMove: moves[0],
		PV:       []Move{moves[0]},
		Score:    Evaluate(b, b.Turn),
	}
	prevBest := Move{}
	ttMove := Move{}

	for depth := 1; depth <= maxDepth; depth++ {
		if ctx.Err() != nil {
			break
		}
		alpha, beta := -Infinity, Infinity
		if depth >= 5 && absInt(best.Score) < mateThreshold {
			delta := aspirationBase + depth*4
			alpha = maxInt(-Infinity, best.Score-delta)
			beta = minInt(Infinity, best.Score+delta)
		}

		var res SearchResult
		for {
			res = s.searchRoot(b, depth, alpha, beta, prevBest, ttMove)
			if s.stopped || !res.Completed {
				break
			}
			// Fail low/high on the aspiration window: widen and retry.
			if res.Score <= alpha && alpha > -Infinity {
				delta := (beta - alpha) * 2
				if delta < 60 {
					delta = 60
				}
				alpha = maxInt(-Infinity, alpha-delta)
				continue
			}
			if res.Score >= beta && beta < Infinity {
				delta := (beta - alpha) * 2
				if delta < 60 {
					delta = 60
				}
				beta = minInt(Infinity, beta+delta)
				continue
			}
			break
		}
		if s.stopped || !res.Completed {
			break
		}
		if res.BestMove.From == 0 && res.BestMove.To == 0 && len(res.PV) == 0 {
			break
		}
		best = res
		best.Depth = depth
		best.Nodes = s.Nodes
		best.Elapsed = time.Since(start)
		best.Completed = true
		prevBest = res.BestMove
		ttMove = res.BestMove
		if absInt(best.Score) >= mateThreshold {
			break
		}
		// Soft time management: don't start an iteration we cannot finish.
		if deadline, ok := ctx.Deadline(); ok {
			elapsed := time.Since(start)
			if elapsed > 0 && time.Until(deadline) < elapsed/2 {
				break
			}
		}
	}

	if best.Depth == 0 && len(best.PV) == 0 {
		best.BestMove = moves[0]
		best.PV = []Move{moves[0]}
	}
	best.Nodes = s.Nodes
	best.Elapsed = time.Since(start)
	return best
}

func (s *Searcher) searchRoot(b Board, depth, alpha, beta int, prevBest, ttMove Move) SearchResult {
	moves := GenerateMoves(b)
	if len(moves) == 0 {
		return SearchResult{Score: -WinScore, Completed: true}
	}
	rootOrder := prevBest
	if rootOrder.From == 0 && rootOrder.To == 0 && len(rootOrder.Path) == 0 {
		rootOrder = ttMove
	}
	s.orderMoves(b, moves, 0, rootOrder)

	var best Move
	var bestPV []Move
	bestScore := -Infinity
	completed := true

	for i, m := range moves {
		if s.shouldStop() {
			completed = false
			break
		}
		nb := ApplyMove(b, m)
		s.Nodes++
		var childPV []Move
		var score int
		if i == 0 {
			score = -s.negamax(nb, depth-1, -beta, -alpha, 1, &childPV)
		} else {
			// PVS: null-window probe first, then full re-search only on improvement.
			score = -s.negamax(nb, depth-1, -alpha-1, -alpha, 1, nil)
			if score > alpha {
				score = -s.negamax(nb, depth-1, -beta, -alpha, 1, &childPV)
			}
		}
		if s.stopped {
			completed = false
			break
		}
		if score > bestScore {
			bestScore = score
			best = m
			bestPV = append([]Move{m}, childPV...)
			if bestPV == nil {
				bestPV = []Move{m}
			}
		}
		if score > alpha {
			alpha = score
		}
	}

	if bestScore == -Infinity {
		best = moves[0]
		bestPV = []Move{moves[0]}
		bestScore = Evaluate(b, b.Turn)
		completed = false
	}
	return SearchResult{Score: bestScore, BestMove: best, PV: bestPV, Completed: completed}
}

func (s *Searcher) negamax(b Board, depth, alpha, beta, ply int, pv *[]Move) int {
	s.Nodes++
	if s.shouldStop() {
		return 0
	}
	if ply >= maxSearchPly {
		return Evaluate(b, b.Turn)
	}
	if depth <= 0 {
		return s.quiescence(b, alpha, beta, s.Config.QuiesceDepth, ply)
	}

	moves := GenerateMoves(b)
	if len(moves) == 0 {
		return -WinScore + ply
	}

	origAlpha, origBeta := alpha, beta
	hash := b.Hash()
	ttMove := Move{}
	if e, ok := s.TT.Probe(hash); ok {
		if e.HasMove {
			ttMove = Move{From: int(e.From), To: int(e.To)}
		}
		if int(e.Depth) >= depth {
			val := scoreFromTT(int(e.Score), ply)
			switch e.Flag {
			case TTExact:
				if pv != nil {
					*pv = nil
				}
				return val
			case TTLowerBound:
				if val >= beta {
					if pv != nil {
						*pv = nil
					}
					return val
				}
			case TTUpperBound:
				if val <= alpha {
					if pv != nil {
						*pv = nil
					}
					return val
				}
			}
		}
	}

	s.orderMoves(b, moves, ply, ttMove)

	bestScore := -Infinity
	bestMove := Move{}
	hasBest := false
	var bestPV []Move
	staticEval := 0
	staticEvalSet := false
	_ = staticEvalSet

	for i, m := range moves {
		quiet := !m.IsCapture()

		// Futility pruning: near the leaves, a quiet move that cannot raise
		// alpha even with a generous margin is skipped. Captures and
		// promotions are never pruned (mandatory capture / promotion tactical).
		if quiet && !m.Promoted && i > 0 && ply > 0 && depth <= 2 &&
			alpha > -mateThreshold {
			if !staticEvalSet {
				staticEval = Evaluate(b, b.Turn)
				staticEvalSet = true
			}
			margin := 80 + 110*depth
			if staticEval+margin <= alpha {
				continue
			}
		}

		nb := ApplyMove(b, m)
		var childPV []Move
		var childPVPtr *[]Move
		if pv != nil {
			childPVPtr = &childPV
		}

		var score int
		if i == 0 {
			score = -s.negamax(nb, depth-1, -beta, -alpha, ply+1, childPVPtr)
		} else {
			reduction := 0
			if quiet && !m.Promoted && depth >= 3 && i >= 3 && alpha > -mateThreshold && beta < mateThreshold {
				reduction = 1
				if i >= 8 && depth >= 5 {
					reduction = 2
				}
			}
			score = -s.negamax(nb, depth-1-reduction, -alpha-1, -alpha, ply+1, nil)
			if score > alpha && reduction > 0 {
				// Re-search without reduction.
				score = -s.negamax(nb, depth-1, -alpha-1, -alpha, ply+1, nil)
			}
			if score > alpha {
				score = -s.negamax(nb, depth-1, -beta, -alpha, ply+1, childPVPtr)
			}
		}
		if s.stopped {
			return 0
		}

		if score > bestScore {
			bestScore = score
			bestMove = m
			hasBest = true
			if pv != nil {
				bestPV = append([]Move{m}, childPV...)
			}
		}
		if score > alpha {
			alpha = score
			if pv != nil {
				bestPV = append([]Move{m}, childPV...)
			}
		}
		if alpha >= beta {
			if quiet {
				if s.Config.UseKillers && ply < len(s.killers) {
					k := killerEntry{from: int8(m.From), to: int8(m.To), valid: true}
					if s.killers[ply][0] != k {
						s.killers[ply][1] = s.killers[ply][0]
						s.killers[ply][0] = k
					}
				}
				if s.Config.UseHistory {
					s.history.add(b.Turn, m, depth)
				}
			}
			break
		}
	}

	if !hasBest {
		// All moves were pruned (should be rare); fall back to static eval.
		if pv != nil {
			*pv = nil
		}
		return Evaluate(b, b.Turn)
	}

	flag := TTExact
	if bestScore <= origAlpha {
		flag = TTUpperBound
	} else if bestScore >= origBeta {
		flag = TTLowerBound
	}
	s.TT.Store(hash, depth, scoreToTT(bestScore, ply), flag, bestMove, true)
	if pv != nil {
		*pv = bestPV
	}
	return bestScore
}

// quiescence only searches captures. In Russian draughts captures are
// mandatory, so a static "stand pat" score is illegal whenever a capture
// exists; when no captures exist the position is quiet and static eval is used.
func (s *Searcher) quiescence(b Board, alpha, beta, depth, ply int) int {
	s.Nodes++
	if s.shouldStop() {
		return 0
	}
	if ply >= maxSearchPly {
		return Evaluate(b, b.Turn)
	}
	captures := GenerateCaptures(b)
	if len(captures) == 0 || depth <= 0 {
		return Evaluate(b, b.Turn)
	}
	s.orderMoves(b, captures, ply, Move{})
	best := -Infinity
	for _, m := range captures {
		nb := ApplyMove(b, m)
		score := -s.quiescence(nb, -beta, -alpha, depth-1, ply+1)
		if s.stopped {
			return 0
		}
		if score > best {
			best = score
		}
		if score > alpha {
			alpha = score
		}
		if alpha >= beta {
			break
		}
	}
	if best == -Infinity {
		return Evaluate(b, b.Turn)
	}
	return best
}

func (s *Searcher) orderMoves(b Board, moves []Move, ply int, tt Move) {
	scores := make([]int, len(moves))
	ttValid := tt.From != 0 || tt.To != 0 || len(tt.Path) > 0 || tt.IsCapture()
	for i, m := range moves {
		score := 0
		if ttValid && tt.From == m.From && tt.To == m.To {
			score += 20_000_000
		}
		if m.IsCapture() {
			score += 1_000_000 + len(m.Captures)*100_000
		}
		if m.Promoted {
			score += 80_000
		}
		if s.Config.UseKillers && ply < len(s.killers) {
			if k := s.killers[ply][0]; k.valid && int(k.from) == m.From && int(k.to) == m.To {
				score += 50_000
			}
			if k := s.killers[ply][1]; k.valid && int(k.from) == m.From && int(k.to) == m.To {
				score += 40_000
			}
		}
		if s.Config.UseHistory && !m.IsCapture() {
			score += s.history.score(b.Turn, m)
		}
		scores[i] = score
	}
	// Move lists are small; insertion sort avoids extra allocations.
	for i := 1; i < len(moves); i++ {
		m, sc := moves[i], scores[i]
		j := i - 1
		for j >= 0 && scores[j] < sc {
			moves[j+1], scores[j+1] = moves[j], scores[j]
			j--
		}
		moves[j+1], scores[j+1] = m, sc
	}
}
