class_name ChessState
extends RefCounted

const EMPTY := 0
const PAWN := 1
const KNIGHT := 2
const BISHOP := 3
const ROOK := 4
const QUEEN := 5
const KING := 6

const WHITE := 1
const BLACK := -1

enum Status { PLAYING, CHECK, CHECKMATE, STALEMATE, DRAW_50, DRAW_MATERIAL, TIMEOUT }

const KNIGHT_STEPS := [[-2, -1], [-2, 1], [-1, -2], [-1, 2], [1, -2], [1, 2], [2, -1], [2, 1]]
const KING_STEPS := [[-1, -1], [-1, 0], [-1, 1], [0, -1], [0, 1], [1, -1], [1, 0], [1, 1]]
const DIAG_STEPS := [[-1, -1], [-1, 1], [1, -1], [1, 1]]
const ORTHO_STEPS := [[-1, 0], [1, 0], [0, -1], [0, 1]]

var board: Array = []
var turn: int = WHITE

var castling: Array = [true, true, true, true]
var ep_square: int = -1  
var halfmove_clock: int = 0
var fullmove: int = 1

var black_total_moves: int = 1
var white_total_moves: int = 1
var total_moves = black_total_moves + white_total_moves


func _init() -> void:
	reset()


func reset() -> void:
	board.resize(64)
	board.fill(EMPTY)
	var back := [ROOK, KNIGHT, BISHOP, QUEEN, KING, BISHOP, KNIGHT, ROOK]
	for c in 8:
		board[c] = -back[c]
		board[8 + c] = -PAWN
		board[48 + c] = PAWN
		board[56 + c] = back[c]
	turn = WHITE
	castling = [true, true, true, true]
	ep_square = -1
	halfmove_clock = 0
	fullmove = 1
	black_total_moves = 1
	white_total_moves = 1


func clone() -> ChessState:
	var s := ChessState.new()
	s.board = board.duplicate()
	s.turn = turn
	s.castling = castling.duplicate()
	s.ep_square = ep_square
	s.halfmove_clock = halfmove_clock
	s.fullmove = fullmove
	return s


static func color_of(piece: int) -> int:
	return signi(piece)


func find_king(color: int) -> int:
	return board.find(KING * color)


func is_attacked(sq: int, by_color: int) -> bool:
	var r := sq / 8
	var c := sq % 8
	var pr := r + by_color
	for dc in [-1, 1]:
		var pc: int = c + dc
		if pr >= 0 and pr < 8 and pc >= 0 and pc < 8 and board[pr * 8 + pc] == PAWN * by_color:
			return true
	for st in KNIGHT_STEPS:
		var nr: int = r + st[0]
		var nc: int = c + st[1]
		if nr >= 0 and nr < 8 and nc >= 0 and nc < 8 and board[nr * 8 + nc] == KNIGHT * by_color:
			return true
	for st in KING_STEPS:
		var nr: int = r + st[0]
		var nc: int = c + st[1]
		if nr >= 0 and nr < 8 and nc >= 0 and nc < 8 and board[nr * 8 + nc] == KING * by_color:
			return true
	for st in DIAG_STEPS:
		if _ray_hits(r, c, st, by_color, BISHOP):
			return true
	for st in ORTHO_STEPS:
		if _ray_hits(r, c, st, by_color, ROOK):
			return true
	return false


func _ray_hits(r: int, c: int, st: Array, by_color: int, slider: int) -> bool:
	var nr: int = r + st[0]
	var nc: int = c + st[1]
	while nr >= 0 and nr < 8 and nc >= 0 and nc < 8:
		var p: int = board[nr * 8 + nc]
		if p != EMPTY:
			return p == slider * by_color or p == QUEEN * by_color
		nr += st[0]
		nc += st[1]
	return false


func in_check(color: int) -> bool:
	var k := find_king(color)
	return k >= 0 and is_attacked(k, -color)


func _pseudo_moves(from: int) -> Array:
	var moves: Array = []
	var piece: int = board[from]
	if piece == EMPTY:
		return moves
	var color := color_of(piece)
	var type := absi(piece)
	var r := from / 8
	var c := from % 8
	match type:
		PAWN:
			var dir := -color
			var start_row := 6 if color == WHITE else 1
			var promo_row := 0 if color == WHITE else 7
			var nr := r + dir
			if nr >= 0 and nr < 8:
				if board[nr * 8 + c] == EMPTY:
					_add_pawn_move(moves, from, nr * 8 + c, nr == promo_row, "normal")
					if r == start_row and board[(r + 2 * dir) * 8 + c] == EMPTY:
						moves.append({"from": from, "to": (r + 2 * dir) * 8 + c, "promo": 0, "kind": "double"})
				for dc in [-1, 1]:
					var nc: int = c + dc
					if nc < 0 or nc > 7:
						continue
					var to: int = nr * 8 + nc
					var target: int = board[to]
					if target != EMPTY and color_of(target) == -color:
						_add_pawn_move(moves, from, to, nr == promo_row, "normal")
					elif to == ep_square:
						moves.append({"from": from, "to": to, "promo": 0, "kind": "ep"})
		KNIGHT:
			_step_moves(moves, from, KNIGHT_STEPS, color)
		KING:
			_step_moves(moves, from, KING_STEPS, color)
			_castle_moves(moves, from, color)
		BISHOP:
			_slide_moves(moves, from, DIAG_STEPS, color)
		ROOK:
			_slide_moves(moves, from, ORTHO_STEPS, color)
		QUEEN:
			_slide_moves(moves, from, DIAG_STEPS, color)
			_slide_moves(moves, from, ORTHO_STEPS, color)
	return moves


func _add_pawn_move(moves: Array, from: int, to: int, promotes: bool, kind: String) -> void:
	if promotes:
		for p in [QUEEN, ROOK, BISHOP, KNIGHT]:
			moves.append({"from": from, "to": to, "promo": p, "kind": kind})
	else:
		moves.append({"from": from, "to": to, "promo": 0, "kind": kind})


func _step_moves(moves: Array, from: int, steps: Array, color: int) -> void:
	var r := from / 8
	var c := from % 8
	for st in steps:
		var nr: int = r + st[0]
		var nc: int = c + st[1]
		if nr < 0 or nr > 7 or nc < 0 or nc > 7:
			continue
		var t: int = board[nr * 8 + nc]
		if t == EMPTY or color_of(t) == -color:
			moves.append({"from": from, "to": nr * 8 + nc, "promo": 0, "kind": "normal"})


func _slide_moves(moves: Array, from: int, steps: Array, color: int) -> void:
	var r := from / 8
	var c := from % 8
	for st in steps:
		var nr: int = r + st[0]
		var nc: int = c + st[1]
		while nr >= 0 and nr < 8 and nc >= 0 and nc < 8:
			var t: int = board[nr * 8 + nc]
			if t == EMPTY:
				moves.append({"from": from, "to": nr * 8 + nc, "promo": 0, "kind": "normal"})
			else:
				if color_of(t) == -color:
					moves.append({"from": from, "to": nr * 8 + nc, "promo": 0, "kind": "normal"})
				break
			nr += st[0]
			nc += st[1]


func _castle_moves(moves: Array, from: int, color: int) -> void:
	var home := 60 if color == WHITE else 4
	if from != home or is_attacked(home, -color):
		return
	var base := 0 if color == WHITE else 2
	if castling[base] and board[home + 3] == ROOK * color \
			and board[home + 1] == EMPTY and board[home + 2] == EMPTY \
			and not is_attacked(home + 1, -color) and not is_attacked(home + 2, -color):
		moves.append({"from": from, "to": home + 2, "promo": 0, "kind": "castle_k"})
	if castling[base + 1] and board[home - 4] == ROOK * color \
			and board[home - 1] == EMPTY and board[home - 2] == EMPTY and board[home - 3] == EMPTY \
			and not is_attacked(home - 1, -color) and not is_attacked(home - 2, -color):
		moves.append({"from": from, "to": home - 2, "promo": 0, "kind": "castle_q"})


func legal_moves_from(from: int) -> Array:
	var result: Array = []
	var piece: int = board[from]
	if piece == EMPTY or color_of(piece) != turn:
		return result
	for m in _pseudo_moves(from):
		var s := clone()
		s._apply_unchecked(m)
		if not s.in_check(-s.turn):
			result.append(m)
	return result


func all_legal_moves() -> Array:
	var result: Array = []
	for i in 64:
		if board[i] != EMPTY and color_of(board[i]) == turn:
			result.append_array(legal_moves_from(i))
	return result


func _apply_unchecked(m: Dictionary) -> void:
	var from: int = m["from"]
	var to: int = m["to"]
	var piece: int = board[from]
	var color := color_of(piece)
	var type := absi(piece)
	var captured: int = board[to]

	board[to] = piece
	board[from] = EMPTY

	match m["kind"]:
		"ep":
			board[to + 8 * color] = EMPTY   
			captured = PAWN
		"castle_k":
			board[to - 1] = board[to + 1]
			board[to + 1] = EMPTY
		"castle_q":
			board[to + 1] = board[to - 2]
			board[to - 2] = EMPTY
	if m["promo"] != 0:
		board[to] = m["promo"] * color

	if type == KING:
		if color == WHITE:
			castling[0] = false
			castling[1] = false
		else:
			castling[2] = false
			castling[3] = false
	for sq in [from, to]:
		match sq:
			63: castling[0] = false
			56: castling[1] = false
			7: castling[2] = false
			0: castling[3] = false

	ep_square = -1
	if m["kind"] == "double":
		ep_square = (from + to) / 2

	if type == PAWN or captured != EMPTY:
		halfmove_clock = 0
	else:
		halfmove_clock += 1
	if turn == BLACK:
		fullmove += 1
	turn = -turn



func make_move(from: int, to: int, promo: int = 0) -> bool:
	for m in legal_moves_from(from):
		if m["to"] == to and m["promo"] == promo:
			_apply_unchecked(m)
			return true
	return false


func san(from: int, to: int, promo: int = 0) -> String:
	var piece: int = board[from]
	var type := absi(piece)
	var kind := ""
	for m in legal_moves_from(from):
		if m["to"] == to and m["promo"] == promo:
			kind = m["kind"]
	if kind == "castle_k":
		return "O-O"
	if kind == "castle_q":
		return "O-O-O"
	var capture: bool = board[to] != EMPTY or kind == "ep"
	var files := "abcdefgh"
	var letters := {KNIGHT: "N", BISHOP: "B", ROOK: "R", QUEEN: "Q", KING: "K"}
	var s := ""
	if type == PAWN:
		if capture:
			s += files[from % 8]
	else:
		s += letters[type]
		var same_file := false
		var same_rank := false
		var ambiguous := false
		for i in 64:
			if i == from or board[i] != piece:
				continue
			for m in legal_moves_from(i):
				if m["to"] == to:
					ambiguous = true
					same_file = same_file or i % 8 == from % 8
					same_rank = same_rank or i / 8 == from / 8
		if ambiguous:
			if not same_file:
				s += files[from % 8]
			elif not same_rank:
				s += str(8 - from / 8)
			else:
				s += files[from % 8] + str(8 - from / 8)
	if capture:
		s += "x"
	s += files[to % 8] + str(8 - to / 8)
	if promo != 0:
		s += "=" + letters[promo]
	return s


func move_from_san(token: String) -> Dictionary:
	var t := token.replace("+", "").replace("#", "").replace("!", "").replace("?", "").replace("0", "O").replace("=", "")
	for m in all_legal_moves():
		if san(m["from"], m["to"], m["promo"]).replace("=", "") == t:
			return m
	return {}


static func from_fen(fen: String) -> ChessState:
	var parts := fen.strip_edges().split(" ", false)
	if parts.size() < 2:
		return null
	var rows := parts[0].split("/")
	if rows.size() != 8:
		return null
	var types := {"p": PAWN, "n": KNIGHT, "b": BISHOP, "r": ROOK, "q": QUEEN, "k": KING}
	var s := ChessState.new()
	s.board.fill(EMPTY)
	var kings := [0, 0]
	for r in 8:
		var c := 0
		for ch in rows[r]:
			if ch.is_valid_int():
				c += int(ch)
				continue
			var t: int = types.get(ch.to_lower(), 0)
			if t == 0 or c > 7:
				return null
			if t == PAWN and (r == 0 or r == 7):
				return null
			var color := WHITE if ch == ch.to_upper() else BLACK
			if t == KING:
				kings[0 if color == WHITE else 1] += 1
			s.board[r * 8 + c] = t * color
			c += 1
		if c != 8:
			return null
	if kings != [1, 1] or parts[1] not in ["w", "b"]:
		return null
	s.turn = WHITE if parts[1] == "w" else BLACK
	var cast: String = parts[2] if parts.size() > 2 else "-"
	s.castling = [cast.contains("K") and s.board[60] == KING and s.board[63] == ROOK,
		cast.contains("Q") and s.board[60] == KING and s.board[56] == ROOK,
		cast.contains("k") and s.board[4] == -KING and s.board[7] == -ROOK,
		cast.contains("q") and s.board[4] == -KING and s.board[0] == -ROOK]
	s.ep_square = -1
	if parts.size() > 3 and parts[3].length() == 2:
		var col: int = parts[3].unicode_at(0) - 97
		var row: int = 8 - int(parts[3][1])
		if col >= 0 and col < 8 and row >= 0 and row < 8:
			s.ep_square = row * 8 + col
	s.halfmove_clock = int(parts[4]) if parts.size() > 4 else 0
	s.fullmove = maxi(int(parts[5]), 1) if parts.size() > 5 else 1
	if s.in_check(-s.turn):
		return null
	return s


func is_promotion(from: int, to: int) -> bool:
	for m in legal_moves_from(from):
		if m["to"] == to and m["promo"] != 0:
			return true
	return false


func _insufficient_material() -> bool:
	var minors := 0
	for p in board:
		var t := absi(p)
		if t == PAWN or t == ROOK or t == QUEEN:
			return false
		if t == KNIGHT or t == BISHOP:
			minors += 1
	return minors <= 1


func get_status() -> int:
	var has_moves := not all_legal_moves().is_empty()
	var check := in_check(turn)
	if not has_moves:
		return Status.CHECKMATE if check else Status.STALEMATE
	if _insufficient_material():
		return Status.DRAW_MATERIAL
	if halfmove_clock >= 100:
		return Status.DRAW_50
	return Status.CHECK if check else Status.PLAYING
