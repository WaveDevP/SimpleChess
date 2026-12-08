class_name ChessAI
extends RefCounted
## Simple alpha-beta bot built on ChessState. depth 0 = random legal move.

const VALUES := {1: 100, 2: 320, 3: 330, 4: 500, 5: 900, 6: 0}
const MATE := 100000


static func choose_move(state: ChessState, depth: int) -> Dictionary:
	# Stockfish skill/time per bot level: Easy 0 (~weak), Normal 8, Hard 18.
	var skills := {0: [0, 50], 2: [8, 300], 3: [18, 800]}
	if skills.has(depth):
		var r: Array = await UciEngine.analyse(state, skills[depth][1], 1, skills[depth][0])
		if not r.is_empty():
			return r[0]["move"]
	var moves := _ordered(state, state.all_legal_moves())
	if moves.is_empty():
		return {}
	if depth <= 0:
		return moves[randi() % moves.size()]
	var best: Array = []
	var best_score := -INF
	for m in moves:
		var c := state.clone()
		c._apply_unchecked(m)
		var score := -_search(c, depth - 1, -INF, INF, 1)
		if score > best_score + 0.5:
			best_score = score
			best = [m]
		elif absf(score - best_score) <= 0.5:
			best.append(m)
	return best[randi() % best.size()]


## Returns up to `count` entries {move, score} sorted best first (score in pawns, side to move's view).
static func rank_moves(state: ChessState, depth: int, count: int) -> Array:
	var eng: Array = await UciEngine.analyse(state, 400, count)
	if not eng.is_empty():
		return eng
	var ranked: Array = []
	for m in _ordered(state, state.all_legal_moves()):
		var c := state.clone()
		c._apply_unchecked(m)
		var score := -_search(c, maxi(depth - 1, 0), -INF, INF, 1)
		ranked.append({"move": m, "score": score / 100.0})
	ranked.sort_custom(func(a, b): return a["score"] > b["score"])
	return ranked.slice(0, count)


static func _search(s: ChessState, depth: int, alpha: float, beta: float, ply: int) -> float:
	var moves := s.all_legal_moves()
	if moves.is_empty():
		return -(MATE - ply) if s.in_check(s.turn) else 0.0
	if depth == 0:
		return _evaluate(s)
	moves = _ordered(s, moves)
	for m in moves:
		var c := s.clone()
		c._apply_unchecked(m)
		var score := -_search(c, depth - 1, -beta, -alpha, ply + 1)
		if score >= beta:
			return beta
		alpha = maxf(alpha, score)
	return alpha


# Score from the point of view of the side to move.
static func _evaluate(s: ChessState) -> float:
	var total := 0.0
	for i in 64:
		var p: int = s.board[i]
		if p == ChessState.EMPTY:
			continue
		var color := signi(p)
		var v: float = VALUES[absi(p)]
		var r := i / 8
		var c := i % 8
		# Small bonus for central squares; pawns for advancement.
		v += (3.5 - absf(c - 3.5)) * 4.0 + (3.5 - absf(r - 3.5)) * 4.0 if absi(p) in [2, 3, 5] else 0.0
		if absi(p) == ChessState.PAWN:
			v += (6 - r if color == ChessState.WHITE else r - 1) * 5.0
		total += color * v
	return total * s.turn


static func _ordered(s: ChessState, moves: Array) -> Array:
	var scored: Array = []
	for m in moves:
		var score := 0
		var target: int = s.board[m["to"]]
		if target != ChessState.EMPTY:
			score += 10 * VALUES[absi(target)] - VALUES[absi(s.board[m["from"]])]
		if m["promo"] != 0:
			score += 800
		scored.append([score, m])
	scored.sort_custom(func(a, b): return a[0] > b[0])
	return scored.map(func(x): return x[1])
