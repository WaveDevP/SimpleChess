extends Control

const BOARD_ORIGIN := Vector2(40, 120)
const CELL := 80.0
const LIGHT := Color("f0d9b5")
const DARK := Color("b58863")
const PIECE_WHITE := Color(0.96, 0.95, 0.9)
const PIECE_BLACK := Color(0.14, 0.14, 0.17)
const PROMO_CHOICES := [ChessState.QUEEN, ChessState.ROOK, ChessState.BISHOP, ChessState.KNIGHT]

const SHEET := preload("res://Images/chess_pieces_sheet.png")
const COLS := {6: 0, 5: 1, 3: 2, 2: 3, 4: 4, 1: 5}




const SHAPES := {
	ChessState.PAWN: [
		{"c": [0.5, 0.32, 0.13]},
		{"p": [Vector2(0.42, 0.42), Vector2(0.58, 0.42), Vector2(0.65, 0.7), Vector2(0.35, 0.7)]},
		{"p": [Vector2(0.28, 0.7), Vector2(0.72, 0.7), Vector2(0.72, 0.8), Vector2(0.28, 0.8)]},
	],
	ChessState.ROOK: [
		{"p": [Vector2(0.34, 0.3), Vector2(0.66, 0.3), Vector2(0.62, 0.7), Vector2(0.38, 0.7)]},
		{"p": [Vector2(0.3, 0.16), Vector2(0.3, 0.32), Vector2(0.7, 0.32), Vector2(0.7, 0.16),
			Vector2(0.62, 0.16), Vector2(0.62, 0.23), Vector2(0.56, 0.23), Vector2(0.56, 0.16),
			Vector2(0.44, 0.16), Vector2(0.44, 0.23), Vector2(0.38, 0.23), Vector2(0.38, 0.16)]},
		{"p": [Vector2(0.27, 0.7), Vector2(0.73, 0.7), Vector2(0.73, 0.8), Vector2(0.27, 0.8)]},
	],
	ChessState.KNIGHT: [
		{"p": [Vector2(0.3, 0.8), Vector2(0.36, 0.52), Vector2(0.28, 0.44), Vector2(0.44, 0.2),
			Vector2(0.5, 0.12), Vector2(0.56, 0.2), Vector2(0.7, 0.42), Vector2(0.72, 0.8)]},
	],
	ChessState.BISHOP: [
		{"p": [Vector2(0.5, 0.2), Vector2(0.63, 0.4), Vector2(0.6, 0.52), Vector2(0.66, 0.72),
			Vector2(0.34, 0.72), Vector2(0.4, 0.52), Vector2(0.37, 0.4)]},
		{"c": [0.5, 0.17, 0.06]},
		{"p": [Vector2(0.27, 0.72), Vector2(0.73, 0.72), Vector2(0.73, 0.8), Vector2(0.27, 0.8)]},
	],
	ChessState.QUEEN: [
		{"p": [Vector2(0.27, 0.74), Vector2(0.22, 0.3), Vector2(0.38, 0.5), Vector2(0.5, 0.2),
			Vector2(0.62, 0.5), Vector2(0.78, 0.3), Vector2(0.73, 0.74)]},
		{"c": [0.22, 0.27, 0.05]}, {"c": [0.5, 0.17, 0.05]}, {"c": [0.78, 0.27, 0.05]},
		{"p": [Vector2(0.25, 0.74), Vector2(0.75, 0.74), Vector2(0.75, 0.82), Vector2(0.25, 0.82)]},
	],
	ChessState.KING: [
		{"p": [Vector2(0.32, 0.74), Vector2(0.28, 0.46), Vector2(0.72, 0.46), Vector2(0.68, 0.74)]},
		{"p": [Vector2(0.46, 0.12), Vector2(0.54, 0.12), Vector2(0.54, 0.2), Vector2(0.6, 0.2),
			Vector2(0.6, 0.27), Vector2(0.54, 0.27), Vector2(0.54, 0.46), Vector2(0.46, 0.46),
			Vector2(0.46, 0.27), Vector2(0.4, 0.27), Vector2(0.4, 0.2), Vector2(0.46, 0.2)]},
		{"p": [Vector2(0.25, 0.74), Vector2(0.75, 0.74), Vector2(0.75, 0.82), Vector2(0.25, 0.82)]},
	],
}

var state := ChessState.new()
var selected := -1
var legal: Array = []
var last_move: Array = []
var pending_promo := {}  
var status := ChessState.Status.PLAYING
var font: Font
const MENU := [
	{"label": "Two players (hotseat)", "depth": -1},
	{"label": "Vs bot - Easy", "depth": 0},
	{"label": "Vs bot - Normal", "depth": 2},
	{"label": "Vs bot - Hard", "depth": 3},
	{"label": "Sandbox (move freely)", "depth": -1, "sandbox": true},
	{"label": "Play online", "depth": -1, "online": true},
]
const CLOCKS := [[0, 0, "Off"], [180, 2, "3+2"], [300, 0, "5+0"], [600, 0, "10+0"], [900, 10, "15+10"]]
var clock_idx := 0
var clock_inc := 0
var time_left := {1: 0.0, -1: 0.0}
const SND_MOVE := preload("res://Sounds/move-self.mp3")
const SND_CAPTURE := preload("res://Sounds/capture.mp3")
const SND_CHECK := preload("res://Sounds/move-check.mp3")
const SND_MATE := preload("res://Sounds/mate.mp3")
const SND_CASTLE := preload("res://Sounds/castle.mp3")
const SND_PROMOTE := preload("res://Sounds/promote.mp3")
var sound_on := true
var player: AudioStreamPlayer
var history: Array = []
var start_fen := GameIO.STANDARD
var replaying := false
var tools_open := false
var notice := ""
var notice_until := 0
var reviewing := false
var review_busy := false
var review_cancel := false
var review_progress := 0
var review_pos: Array = []
var review_eval: Array = []
var review_cls: Array = []
var review_sum := {}
var review_idx := 0
var review_live: ChessState
var review_live_status := 0
var review_live_last: Array = []
var invite_copied := false
var online := false  
var my_color := ChessState.WHITE
var flipped := false  
var lobby := "" 
var join_code := ""
var lobby_msg := ""
var net_status := ""
var opponent_left := false
var show_hint := false
var in_menu := true
var bot_depth := -1  
var bot_thinking := false
var inspector := false 
var sandbox := false
var place_piece := 0  
var suggestions: Array = []
const SLIDE_TIME := 0.18
const MARK_COLOR := Color(0.9, 0.2, 0.2, 0.55)
const ARROW_COLOR := Color(1.0, 0.65, 0.1, 0.8)
var marks: Array = []
var arrows: Array = [] 
var ann_from := -1
var ann_to := -1
var drag_from := -1
var drag_active := false
var drag_start := Vector2.ZERO
var drag_pos := Vector2.ZERO
var slide_from := -1
var slide_to := -1
var slide_start := 0
var win_score := 0.0  
var hint_gen := 0  


func _draw_palette() -> void:
	for i in 12:
		var r := _palette_rect(i)
		var p := _palette_piece(i)
		draw_rect(r, Color(0.2, 0.7, 0.3) if p == place_piece else Color(0.35, 0.35, 0.4))
		draw_rect(r, Color(0.8, 0.8, 0.8), false, 1.0)
		_draw_piece(absi(p), signi(p), r)


const RUNS := {6: [1, 259], 5: [321, 606], 3: [669, 924], 2: [1002, 1251], 4: [1358, 1569], 1: [1702, 1885]}


func _draw_piece(type: int, color: int, rect: Rect2) -> void:
	var ch := SHEET.get_height() / 2.0
	var row := 0 if color == ChessState.WHITE else 1
	var run: Array = RUNS[type]
	var src := Rect2(run[0] - 1, row * ch, run[1] - run[0] + 2, ch - 1.0)
	src = src.intersection(Rect2(Vector2.ZERO, SHEET.get_size()))
	var s := (rect.size.x - 8.0) / ch
	var dst_size := src.size * s
	var dst := Rect2(Vector2(rect.get_center().x - dst_size.x / 2.0, rect.end.y - 4.0 - dst_size.y), dst_size)
	draw_texture_rect_region(SHEET, dst, src)

func _menu_rect(i: int) -> Rect2:
	return Rect2(Vector2(160, 270 + i * 56), Vector2(400, 48))


func _game_over() -> bool:
	return status not in [ChessState.Status.PLAYING, ChessState.Status.CHECK]


func _clock_on() -> bool:
	return time_left[1] > 0.0 or time_left[-1] > 0.0


func _fmt_time(t: float) -> String:
	var s := int(ceilf(maxf(t, 0.0)))
	return "%d:%02d" % [s / 60, s % 60]


func _bot_turn() -> bool:
	return bot_depth >= 0 and state.turn == ChessState.BLACK


func _maybe_bot_move() -> void:
	if inspector or not _bot_turn() or _game_over():
		return
	bot_thinking = true
	queue_redraw()
	await get_tree().create_timer(0.35).timeout
	if not bot_thinking or in_menu:
		return
	var fen := UciEngine.to_fen(state)
	var m: Dictionary = await ChessAI.choose_move(state, bot_depth)
	if not bot_thinking or in_menu or fen != UciEngine.to_fen(state):
		return
	bot_thinking = false
	if not m.is_empty():
		_finish_move(m["from"], m["to"], m["promo"])
	queue_redraw()


func _exit_tree() -> void:
	UciEngine.shutdown()


func _ready() -> void:
	get_tree().auto_accept_quit = true
	font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	grab_focus()
	var room := Net.url_room()
	if room != "" and Net.available():
		lobby = "join"
		join_code = room
		lobby_msg = "Connecting..."
		Net.join(room)
		set_process(true)


func _square_rect(sq: int) -> Rect2:
	var c := Vector2(sq % 8, sq / 8)
	if flipped:
		c = Vector2(7, 7) - c
	return Rect2(BOARD_ORIGIN + c * CELL, Vector2(CELL, CELL))


func _pos_to_square(pos: Vector2) -> int:
	var rel := (pos - BOARD_ORIGIN) / CELL
	if rel.x < 0 or rel.y < 0 or rel.x >= 8 or rel.y >= 8:
		return -1
	var sq := int(rel.y) * 8 + int(rel.x)
	return 63 - sq if flipped else sq


func _promo_rect(i: int) -> Rect2:
	var total := CELL * 4
	var origin := Vector2(BOARD_ORIGIN.x + (CELL * 8 - total) / 2.0, BOARD_ORIGIN.y + CELL * 3.5)
	return Rect2(origin + Vector2(i * CELL, 0), Vector2(CELL, CELL))


func _gui_input(event: InputEvent) -> void:
	if in_menu and event is InputEventMouseMotion:
		queue_redraw()
		return
	if not in_menu and (tools_open or reviewing or review_busy):
		_overlay_input(event)
		return
	if not in_menu and event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT and _tools_btn_rect().has_point(event.position):
		tools_open = true
		_clear_selection()
		queue_redraw()
		return
	if drag_from >= 0 and not in_menu:
		if event is InputEventMouseMotion:
			drag_pos = event.position
			if not drag_active and drag_pos.distance_to(drag_start) > 6.0:
				drag_active = true
			queue_redraw()
			return
		if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_drop(event.position)
			return
	if not in_menu and event is InputEventMouseMotion and ann_from >= 0:
		ann_to = _pos_to_square(event.position)
		queue_redraw()
		return
	if not in_menu and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			ann_from = _pos_to_square(event.position)
			ann_to = ann_from
			if ann_from < 0 and inspector:
				_inspector_click(event)
		elif ann_from >= 0:
			_finish_annotation(event)
		return
	if not in_menu and event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT and (not marks.is_empty() or not arrows.is_empty()):
		marks.clear()
		arrows.clear()
		queue_redraw()
	if in_menu and lobby != "" and event is InputEventKey and event.pressed:
		_lobby_key(event)
		return
	if event is InputEventKey and event.pressed and not in_menu:
		if event.keycode == KEY_R:
			_restart_command()
		elif event.keycode == KEY_M:
			_go_menu()
		elif event.keycode == KEY_U or event.keycode == KEY_BACKSPACE:
			_undo()
		elif event.keycode == KEY_I and sandbox:
			_set_inspector(not inspector)
		elif event.keycode == KEY_H and sandbox:
			show_hint = not show_hint
			_refresh_hint()
			queue_redraw()
		elif inspector and event.keycode == KEY_T:
			state.turn = -state.turn
			_inspector_changed()
		return
	if sandbox and not in_menu and event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT and _play_button_rect().has_point(event.position):
		_set_inspector(not inspector)
		return
	if inspector and not in_menu and event is InputEventMouseButton and event.pressed:
		_inspector_click(event)
		return
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var pos: Vector2 = event.position
	if in_menu:
		if lobby != "":
			_lobby_click(pos)
			return
		if _menu_rect(MENU.size()).has_point(pos):
			show_hint = not show_hint
			queue_redraw()
		if _menu_rect(MENU.size() + 1).has_point(pos):
			clock_idx = (clock_idx + 1) % CLOCKS.size()
			queue_redraw()
			return
		if _menu_rect(MENU.size() + 2).has_point(pos):
			_load_saved()
			return
		for i in MENU.size():
			if _menu_rect(i).has_point(pos):
				if MENU[i].get("online", false):
					lobby = "choose"
					lobby_msg = "" if Net.available() else "Online unavailable (" + Net.debug() + ")"
					queue_redraw()
					return
				bot_depth = MENU[i]["depth"]
				in_menu = false
				inspector = false
				sandbox = MENU[i].get("sandbox", false)
				_restart()
				if sandbox:
					_set_inspector(true)
		return
	if bot_thinking or _bot_turn() or _waiting_opponent():
		return
	if not pending_promo.is_empty():
		for i in 4:
			if _promo_rect(i).has_point(pos):
				_finish_move(pending_promo["from"], pending_promo["to"], PROMO_CHOICES[i])
				break
		pending_promo = {}
		queue_redraw()
		return
	if _game_over():
		return
	var sq := _pos_to_square(pos)
	if sq < 0:
		_clear_selection()
	elif selected >= 0 and _is_legal_target(sq):
		if state.is_promotion(selected, sq):
			pending_promo = {"from": selected, "to": sq}
		else:
			_finish_move(selected, sq, 0)
	elif state.board[sq] != ChessState.EMPTY and ChessState.color_of(state.board[sq]) == state.turn:
		selected = sq
		legal = state.legal_moves_from(sq)
		_begin_drag(sq, pos)
	else:
		_clear_selection()
	queue_redraw()


func _finish_annotation(event: InputEventMouseButton) -> void:
	var from := ann_from
	var to := _pos_to_square(event.position)
	ann_from = -1
	if to < 0:
		queue_redraw()
		return
	if to == from:
		if inspector and not event.shift_pressed:
			_inspector_click(event)
			return
		if from in marks:
			marks.erase(from)
		else:
			marks.append(from)
	else:
		var a := [from, to]
		if a in arrows:
			arrows.erase(a)
		elif _is_plannable(from, to):
			arrows.append(a)
	queue_redraw()


func _planned_state(upto: int) -> ChessState:
	var s := state.clone()
	for i in upto:
		var m := _plan_move(s, arrows[i][0], arrows[i][1])
		if m.is_empty():
			break
		s._apply_unchecked(m)
	return s


func _plan_move(s: ChessState, from: int, to: int) -> Dictionary:
	var p: int = s.board[from]
	if p == ChessState.EMPTY:
		return {}
	s.turn = ChessState.color_of(p)
	for m in s.legal_moves_from(from):
		if m["to"] == to:
			return m
	return {}


func _is_plannable(from: int, to: int) -> bool:
	return not _plan_move(_planned_state(arrows.size()), from, to).is_empty()


func _draw_annotation_arrow(from: int, to: int, color: Color) -> void:
	var a := _square_rect(from).get_center()
	var b := _square_rect(to).get_center()
	var d := Vector2(to % 8 - from % 8, to / 8 - from / 8) * (-1.0 if flipped else 1.0)
	var points: Array[Vector2] = [a]
	if absf(d.x * d.y) == 2.0:
		points.append(a + (Vector2(d.x, 0) if absf(d.x) > absf(d.y) else Vector2(0, d.y)) * CELL)
	points.append(b)
	var head := CELL * 0.35
	var dir := (b - points[-2]).normalized()
	var side := Vector2(-dir.y, dir.x)
	points[-1] = b - dir * head * 0.8
	points[0] = a + (points[1] - a).normalized() * CELL * 0.2
	for i in points.size() - 1:
		draw_line(points[i], points[i + 1], color, 12.0)
	if points.size() == 3:
		draw_circle(points[1], 6.0, color)
	draw_colored_polygon(PackedVector2Array([b, b - dir * head + side * head * 0.55, b - dir * head - side * head * 0.55]), color)


func _clear_annotations() -> void:
	marks.clear()
	arrows.clear()
	ann_from = -1


func _begin_drag(sq: int, pos: Vector2) -> void:
	drag_from = sq
	drag_start = pos
	drag_pos = pos
	drag_active = false


func _drop(pos: Vector2) -> void:
	var from := drag_from
	var was_drag := drag_active
	drag_from = -1
	drag_active = false
	if was_drag:
		var sq := _pos_to_square(pos)
		if sq >= 0 and sq != from:
			if inspector:
				_inspector_move(from, sq, false)
			elif selected == from and _is_legal_target(sq):
				if state.is_promotion(from, sq):
					pending_promo = {"from": from, "to": sq}
				else:
					_finish_move(from, sq, 0, false)
	queue_redraw()


func _inspector_move(from: int, to: int, slide: bool) -> void:
	var p: int = state.board[from]
	state.board[from] = ChessState.EMPTY
	state.board[to] = p
	last_move = [from, to]
	_clear_annotations()
	_clear_selection()
	_inspector_changed()
	if slide:
		_start_slide(from, to)


func _start_slide(from: int, to: int) -> void:
	slide_from = from
	slide_to = to
	slide_start = Time.get_ticks_msec()
	set_process(true)


func _process(delta: float) -> void:
	if online or lobby == "host" or lobby == "join":
		_poll_net()
	if not in_menu and not inspector and _clock_on() and not history.is_empty() and not _game_over() \
			and not reviewing and not review_busy:
		time_left[state.turn] -= delta
		if time_left[state.turn] <= 0.0:
			time_left[state.turn] = 0.0
			status = ChessState.Status.TIMEOUT
			bot_thinking = false
			pending_promo = {}
			_clear_selection()
		queue_redraw()
	if notice != "" and Time.get_ticks_msec() > notice_until:
		notice = ""
		queue_redraw()
	if slide_to < 0:
		if not online and lobby == "" and not _clock_on() and notice == "":
			set_process(false)
		return
	if (Time.get_ticks_msec() - slide_start) / 1000.0 >= SLIDE_TIME:
		slide_to = -1
	queue_redraw()


func _set_inspector(on: bool) -> void:
	inspector = on
	place_piece = 0
	bot_thinking = false
	pending_promo = {}
	_clear_selection()
	if on:
		history = []
		_inspector_changed()
	else:
		start_fen = UciEngine.to_fen(state)
		status = state.get_status()
		_refresh_hint()
		_maybe_bot_move()
	queue_redraw()


func _play_button_rect() -> Rect2:
	return Rect2(Vector2(540, 80), Vector2(140, 34))


func _palette_rect(i: int) -> Rect2:
	return Rect2(Vector2(40 + i * 36, 80), Vector2(34, 34))


func _palette_piece(i: int) -> int:
	return (i % 6 + 1) * (1 if i < 6 else -1)


func _inspector_click(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_LEFT:
		for i in 12:
			if _palette_rect(i).has_point(event.position):
				var p := _palette_piece(i)
				place_piece = 0 if place_piece == p else p
				_clear_selection()
				queue_redraw()
				return
	var sq := _pos_to_square(event.position)
	if sq < 0:
		_clear_selection()
		place_piece = 0
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		if place_piece != 0:
			place_piece = 0
		else:
			state.board[sq] = ChessState.EMPTY
			_clear_selection()
			_inspector_changed()
	elif event.button_index == MOUSE_BUTTON_LEFT:
		if place_piece != 0:
			state.board[sq] = place_piece
			last_move = [sq]
			_inspector_changed()
		elif selected >= 0 and sq != selected:
			_inspector_move(selected, sq, true)
		elif state.board[sq] != ChessState.EMPTY:
			selected = sq
			_begin_drag(sq, event.position)
		else:
			_clear_selection()
	queue_redraw()


func _inspector_changed() -> void:
	state.ep_square = -1
	var white_ok: bool = state.board[60] == ChessState.KING
	var black_ok: bool = state.board[4] == -ChessState.KING
	state.castling[0] = state.castling[0] and white_ok and state.board[63] == ChessState.ROOK
	state.castling[1] = state.castling[1] and white_ok and state.board[56] == ChessState.ROOK
	state.castling[2] = state.castling[2] and black_ok and state.board[7] == -ChessState.ROOK
	state.castling[3] = state.castling[3] and black_ok and state.board[0] == -ChessState.ROOK
	status = state.get_status()
	_refresh_hint()
	queue_redraw()


func _refresh_hint() -> void:
	suggestions = []
	win_score = 0.0
	hint_gen += 1
	var gen := hint_gen
	if in_menu:
		return
	var ranked: Array = []
	var can_analyse := not state.all_legal_moves().is_empty() and state.find_king(ChessState.WHITE) >= 0 \
			and state.find_king(-ChessState.WHITE) >= 0
	if sandbox:
		if status == ChessState.Status.CHECKMATE:
			win_score = -99.0 * state.turn
		elif can_analyse:
			ranked = await ChessAI.rank_moves(state, 2, 1)
			if gen != hint_gen:
				return
			if not ranked.is_empty():
				win_score = ranked[0]["score"] * state.turn
			queue_redraw()
	if not sandbox or not show_hint or inspector or _bot_turn() or not can_analyse:
		return
	if ranked.is_empty():
		ranked = await ChessAI.rank_moves(state, 2, 1)
		if gen != hint_gen:
			return
	suggestions = ranked
	queue_redraw()


func _draw_win_bar() -> void:
	var r := Rect2(BOARD_ORIGIN + Vector2(-32, 0), Vector2(20, CELL * 8))
	var white_share := 1.0 / (1.0 + exp(-win_score * 0.6))
	var split := r.size.y * (1.0 - white_share)
	draw_rect(Rect2(r.position, Vector2(r.size.x, split)), PIECE_BLACK)
	draw_rect(Rect2(r.position + Vector2(0, split), Vector2(r.size.x, r.size.y - split)), PIECE_WHITE)
	draw_rect(r, Color(0.5, 0.5, 0.5), false, 2.0)
	var label := "%d%%" % roundi(white_share * 100.0)
	draw_string(font, Vector2(r.position.x - 6, r.end.y + 16), label, HORIZONTAL_ALIGNMENT_CENTER, 32, 12, Color.WHITE)


func _sq_name(sq: int) -> String:
	return "%s%d" % [char(97 + sq % 8), 8 - sq / 8]


func _draw_suggestions() -> void:
	var colors := [Color(0.2, 0.8, 0.3, 0.85), Color(0.9, 0.8, 0.2, 0.8), Color(0.9, 0.5, 0.2, 0.8)]
	var parts := PackedStringArray()
	for i in suggestions.size():
		var m: Dictionary = suggestions[i]["move"]
		var a := _square_rect(m["from"]).get_center()
		var b := _square_rect(m["to"]).get_center()
		var dir := (b - a).normalized()
		var w := 9.0 - i * 2.0
		draw_line(a, b - dir * 18, colors[i], w)
		var n := dir.orthogonal()
		draw_colored_polygon(PackedVector2Array([b, b - dir * 28 + n * 14, b - dir * 28 - n * 14]), colors[i])
		parts.append("%d. %s-%s %+.1f" % [i + 1, _sq_name(m["from"]), _sq_name(m["to"]), suggestions[i]["score"]])
	var line := "HINT  " + "   ".join(parts)
	draw_string(font, Vector2(40, 785), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.6, 1, 0.6))


func _is_legal_target(sq: int) -> bool:
	for m in legal:
		if m["to"] == sq:
			return true
	return false


func _clear_selection() -> void:
	selected = -1
	legal = []
	drag_from = -1
	drag_active = false


func _finish_move(from: int, to: int, promo: int, slide: bool = true, remote: bool = false) -> void:
	if status == ChessState.Status.TIMEOUT:
		return
	var mover := state.turn
	var before := state.clone()
	var was_capture: bool = state.board[to] != ChessState.EMPTY \
			or (absi(state.board[from]) == ChessState.PAWN and from % 8 != to % 8)
	var was_castle: bool = absi(state.board[from]) == ChessState.KING and absi(from % 8 - to % 8) == 2
	var was_promo: bool = absi(state.board[from]) == ChessState.PAWN and (to < 8 or to >= 56)
	var san_text := state.san(from, to, promo)
	var moved := state.make_move(from, to, promo)
	if moved:
		if online and not remote:
			Net.send({"t": "move", "from": from, "to": to, "promo": promo})
		_clear_annotations()
		status = state.get_status()
		if status == ChessState.Status.CHECKMATE:
			san_text += "#"
		elif status == ChessState.Status.CHECK:
			san_text += "+"
		history.append({"state": before, "last": last_move.duplicate(), "san": san_text, "time": time_left.duplicate(),
			"from": from, "to": to, "promo": promo})
		if _clock_on():
			time_left[mover] += clock_inc
		last_move = [from, to]
		if not replaying:
			var snd := SND_MOVE
			if status == ChessState.Status.CHECKMATE:
				snd = SND_MATE
			elif status == ChessState.Status.CHECK:
				snd = SND_CHECK
			elif was_promo:
				snd = SND_PROMOTE
			elif was_castle:
				snd = SND_CASTLE
			elif was_capture:
				snd = SND_CAPTURE
			_play_sound(snd)
	_clear_selection()
	if replaying:
		return
	_refresh_hint()
	if moved and slide:
		_start_slide(from, to)
	if not bot_thinking:
		_maybe_bot_move()


func _undo() -> void:
	if online or inspector or bot_thinking or history.is_empty():
		return
	var entry: Dictionary = history.pop_back()
	if bot_depth >= 0 and entry["state"].turn == ChessState.BLACK and not history.is_empty():
		entry = history.pop_back()
	state = entry["state"]
	last_move = entry["last"]
	time_left = entry["time"]
	status = state.get_status()
	slide_to = -1
	pending_promo = {}
	_clear_annotations()
	_clear_selection()
	_refresh_hint()
	queue_redraw()


func _move_list_text() -> String:
	var tokens: Array = []
	var total := 0
	var i := history.size() - 1
	while i >= 0 and total < 80:
		var tok: String = history[i]["san"]
		if i % 2 == 0:
			tok = "%d. %s" % [i / 2 + 1, tok]
		tokens.push_front(tok)
		total += tok.length() + 1
		i -= 1
	var first := i + 1
	if first % 2 == 1 and not tokens.is_empty():
		tokens[0] = "%d... %s" % [first / 2 + 1, tokens[0]]
	return ("... " if i >= 0 else "") + " ".join(tokens)


func _restart() -> void:
	bot_thinking = false
	state.reset()
	start_fen = GameIO.STANDARD
	status = ChessState.Status.PLAYING
	last_move = []
	history = []
	var c: Array = CLOCKS[0] if sandbox else CLOCKS[clock_idx]
	time_left = {1: float(c[0]), -1: float(c[0])}
	clock_inc = c[1]
	slide_to = -1
	_clear_annotations()
	pending_promo = {}
	_clear_selection()
	_refresh_hint()
	if _clock_on():
		set_process(true)
	queue_redraw()


func _waiting_opponent() -> bool:
	return online and state.turn != my_color


func _leave_online() -> void:
	if online or lobby != "":
		Net.close()
	online = false
	flipped = false
	opponent_left = false
	lobby = ""
	join_code = ""
	net_status = ""


func _start_online(as_host: bool) -> void:
	lobby = ""
	online = true
	opponent_left = false
	bot_depth = -1
	sandbox = false
	inspector = false
	my_color = ChessState.WHITE if as_host else ChessState.BLACK
	flipped = not as_host
	in_menu = false
	_restart()


func _poll_net() -> void:
	var st := Net.status()
	if st != net_status:
		net_status = st
		queue_redraw()
	if lobby == "host" or lobby == "join":
		if st == "connected":
			var as_host := lobby == "host"
			_start_online(as_host)
			if as_host:
				Net.send({"t": "start", "clock": clock_idx})
		elif st == "error":
			var e := Net.error_text()
			lobby_msg = "Room not found." if e == "peer-unavailable" else "Connection failed: " + e
		return
	if st == "closed" or st == "error":
		opponent_left = true
	for m in Net.poll():
		_on_net_message(m)


func _on_net_message(m: Dictionary) -> void:
	match m.get("t", ""):
		"move":
			if state.turn == my_color or _game_over():
				return
			var from := int(m.get("from", -1))
			var to := int(m.get("to", -1))
			if from < 0 or from > 63 or to < 0 or to > 63:
				return
			for lm in state.legal_moves_from(from):
				if lm["to"] == to:
					_finish_move(from, to, int(m.get("promo", 0)), true, true)
					break
		"start":
			clock_idx = clampi(int(m.get("clock", 0)), 0, CLOCKS.size() - 1)
			_restart()
		"restart":
			_restart()


func _copy_rect() -> Rect2:
	return Rect2(Vector2(160, 570), Vector2(400, 48))


func _back_rect() -> Rect2:
	return Rect2(Vector2(160, 640), Vector2(400, 56))


func _lobby_click(pos: Vector2) -> void:
	if _back_rect().has_point(pos):
		_leave_online()
		queue_redraw()
		return
	if lobby == "host" and _copy_rect().has_point(pos):
		Net.copy_invite(join_code)
		invite_copied = true
		queue_redraw()
		return
	if lobby == "join" and Net.available() and OS.has_feature("web") and Rect2(160, 330, 400, 110).has_point(pos):
		var typed := Net.ask("Enter the 5-character room code").strip_edges().to_upper()
		var clean := ""
		for ch in typed:
			if Net.CODE_CHARS.contains(ch):
				clean += ch
		join_code = clean.left(5)
		if join_code.length() == 5:
			lobby_msg = "Connecting..."
			Net.join(join_code)
			set_process(true)
		queue_redraw()
		return
	if lobby != "choose" or not Net.available():
		return
	if _menu_rect(0).has_point(pos):
		lobby = "host"
		lobby_msg = ""
		invite_copied = false
		join_code = Net.make_code()
		Net.host(join_code)
		set_process(true)
	elif _menu_rect(1).has_point(pos):
		lobby = "join"
		lobby_msg = ""
		join_code = ""
	queue_redraw()


func _lobby_key(event: InputEventKey) -> void:
	if event.keycode == KEY_ESCAPE:
		_leave_online()
	elif lobby == "join":
		if event.keycode == KEY_BACKSPACE:
			join_code = join_code.left(-1)
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			if join_code.length() == 5:
				lobby_msg = "Connecting..."
				Net.join(join_code)
				set_process(true)
		elif event.unicode > 0 and join_code.length() < 5:
			var ch := char(event.unicode).to_upper()
			if Net.CODE_CHARS.contains(ch):
				join_code += ch
	queue_redraw()


func _draw_button(r: Rect2, text: String, base: Color, hover_col: Color, font_size: int = 26) -> void:
	draw_rect(r, hover_col if r.has_point(get_local_mouse_position()) else base)
	draw_rect(r, Color.WHITE, false, 2.0)
	draw_string(font, r.position + Vector2(0, r.size.y / 2.0 + font_size * 0.35), text,
		HORIZONTAL_ALIGNMENT_CENTER, r.size.x, font_size, Color.WHITE)


func _draw_lobby() -> void:
	var grey := Color(0.75, 0.75, 0.75)
	draw_string(font, Vector2(0, 250), "Play online", HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Color.WHITE)
	match lobby:
		"choose":
			_draw_button(_menu_rect(0), "Create room (White)", Color("46662d"), Color("5b7f3a"))
			_draw_button(_menu_rect(1), "Join room (Black)", Color("46662d"), Color("5b7f3a"))
		"host":
			draw_string(font, Vector2(0, 340), "Room code", HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, grey)
			draw_string(font, Vector2(0, 420), join_code, HORIZONTAL_ALIGNMENT_CENTER, size.x, 72, Color(1, 0.85, 0.3))
			draw_string(font, Vector2(0, 470), "Give this code to your opponent.", HORIZONTAL_ALIGNMENT_CENTER,
				size.x, 20, grey)
			if lobby_msg == "":
				draw_string(font, Vector2(0, 510), "Waiting for opponent...", HORIZONTAL_ALIGNMENT_CENTER,
					size.x, 20, Color.WHITE)
			draw_string(font, Vector2(0, 548), "Clock: " + CLOCKS[clock_idx][2], HORIZONTAL_ALIGNMENT_CENTER,
				size.x, 18, grey)
			_draw_button(_copy_rect(), "Copied!" if invite_copied else ("Copy room code" if Net.in_frame()
				else "Copy invite link"), Color("2d4a66"), Color("3a5f7f"), 22)
		"join":
			draw_string(font, Vector2(0, 340), "Enter the room code", HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, grey)
			var shown := join_code + ("_" if join_code.length() < 5 else "")
			draw_string(font, Vector2(0, 420), shown, HORIZONTAL_ALIGNMENT_CENTER, size.x, 72, Color(1, 0.85, 0.3))
			draw_string(font, Vector2(0, 470), "Tap the code to type it, or press Enter.", HORIZONTAL_ALIGNMENT_CENTER,
				size.x, 20, grey)
	if lobby_msg != "":
		draw_string(font, Vector2(0, 560 if lobby != "choose" else 450), lobby_msg, HORIZONTAL_ALIGNMENT_CENTER,
			size.x, 20, Color(1, 0.6, 0.5))
	_draw_button(_back_rect(), "Back", Color("5a3a3a"), Color("7a4a4a"))


func _draw_menu() -> void:
	draw_string(font, Vector2(0, 200), "Chess", HORIZONTAL_ALIGNMENT_CENTER, size.x, 64, Color.WHITE)
	if lobby != "":
		_draw_lobby()
		return
	draw_string(font, Vector2(0, 250), "Choose a game mode", HORIZONTAL_ALIGNMENT_CENTER, size.x, 24,
		Color(0.75, 0.75, 0.75))
	for i in MENU.size():
		_draw_button(_menu_rect(i), MENU[i]["label"], Color("46662d"), Color("5b7f3a"), 26)
	_draw_button(_menu_rect(MENU.size()), "Sandbox best move: " + ("ON" if show_hint else "OFF"),
		Color("2d4a66"), Color("3a5f7f"), 24)
	_draw_button(_menu_rect(MENU.size() + 1), "Clock: " + CLOCKS[clock_idx][2], Color("2d4a66"),
		Color("3a5f7f"), 24)
	_draw_button(_menu_rect(MENU.size() + 2), "Load saved game", Color("2d4a66") if GameIO.has_save() else Color("3a3a40"),
		Color("3a5f7f") if GameIO.has_save() else Color("3a3a40"), 24)
	draw_string(font, Vector2(0, 790), "Against the bot you play White. Clock is not used in sandbox.",
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color(0.7, 0.7, 0.7))
	_draw_notice()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("2b2b30"))
	if in_menu:
		_draw_menu()
		return
	_draw_header()
	var check_sq := -1
	if status == ChessState.Status.CHECK or status == ChessState.Status.CHECKMATE:
		check_sq = state.find_king(state.turn)
	for sq in 64:
		var rect := _square_rect(sq)
		var light := ((sq / 8) + (sq % 8)) % 2 == 0
		draw_rect(rect, LIGHT if light else DARK)
		if sq in last_move:
			draw_rect(rect, Color(0.9, 0.9, 0.2, 0.35))
		if sq == check_sq:
			draw_rect(rect, Color(0.9, 0.15, 0.15, 0.6))
		if sq == selected:
			draw_rect(rect, Color(0.2, 0.7, 0.3, 0.55))
		if sq in marks:
			draw_rect(rect, MARK_COLOR)
	_draw_coordinates()
	for sq in 64:
		var p: int = state.board[sq]
		if p == ChessState.EMPTY or sq == slide_to or (drag_active and sq == drag_from):
			continue
		_draw_piece(absi(p), ChessState.color_of(p), _square_rect(sq))
	if slide_to >= 0:
		var t := clampf((Time.get_ticks_msec() - slide_start) / 1000.0 / SLIDE_TIME, 0.0, 1.0)
		t = 1.0 - pow(1.0 - t, 3.0)
		var sp: int = state.board[slide_to]
		if sp != ChessState.EMPTY:
			var r := _square_rect(slide_to)
			r.position = _square_rect(slide_from).position.lerp(r.position, t)
			_draw_piece(absi(sp), ChessState.color_of(sp), r)
	if drag_active and drag_from >= 0 and state.board[drag_from] != ChessState.EMPTY:
		var dp: int = state.board[drag_from]
		_draw_piece(absi(dp), ChessState.color_of(dp), Rect2(drag_pos - Vector2(CELL, CELL) / 2.0, Vector2(CELL, CELL)))
	for m in legal:
		var rect := _square_rect(m["to"])
		var center := rect.get_center()
		if state.board[m["to"]] != ChessState.EMPTY or m["kind"] == "ep":
			draw_arc(center, CELL * 0.45, 0, TAU, 32, Color(0.8, 0.1, 0.1, 0.8), 5.0)
		else:
			draw_circle(center, CELL * 0.13, Color(0.1, 0.5, 0.2, 0.7))
	if not suggestions.is_empty():
		_draw_suggestions()
	if reviewing and review_idx < review_pos.size() - 1:
		var bm: Dictionary = review_eval[review_idx]["move"]
		if not bm.is_empty():
			_draw_annotation_arrow(bm["from"], bm["to"], Color(0.2, 0.8, 0.3, 0.8))
	for a in arrows:
		_draw_annotation_arrow(a[0], a[1], ARROW_COLOR)
	if ann_from >= 0 and ann_to >= 0 and ann_to != ann_from and _is_plannable(ann_from, ann_to):
		_draw_annotation_arrow(ann_from, ann_to, ARROW_COLOR)
	if inspector:
		_draw_palette()
	if sandbox:
		_draw_win_bar()
		var pb := _play_button_rect()
		draw_rect(pb, Color("46662d") if inspector else Color("8a4a2d"))
		draw_rect(pb, Color.WHITE, false, 2.0)
		draw_string(font, pb.position + Vector2(0, 24), "Play" if inspector else "Pause (edit)",
			HORIZONTAL_ALIGNMENT_CENTER, pb.size.x, 18, Color.WHITE)
		draw_string(font, Vector2(0, 124), "EDITING" if inspector else "PLAYING",
			HORIZONTAL_ALIGNMENT_RIGHT, size.x - 40, 11, Color(0.6, 1, 0.6))
	if not pending_promo.is_empty():
		_draw_promotion()
	_draw_game_over()
	_draw_captured()
	if reviewing:
		_draw_review_controls()
	elif not review_busy:
		_draw_button(_tools_btn_rect(), "Tools", Color("2d4a66"), Color("3a5f7f"), 18)
	_draw_notice()
	if tools_open:
		_draw_tools()
	if review_busy:
		_draw_review_progress()


func _draw_header() -> void:
	var text := ""
	var color := Color.WHITE
	var t := "White" if state.turn == ChessState.WHITE else "Black"
	match status:
		ChessState.Status.PLAYING:
			text = "%s to move" % t
		ChessState.Status.CHECK:
			text = "%s to move - CHECK!" % t
			color = Color(1, 0.5, 0.45)
		ChessState.Status.CHECKMATE:
			text = "Checkmate! %s wins" % ("Black" if state.turn == ChessState.WHITE else "White")
			color = Color(1, 0.85, 0.3)
		ChessState.Status.STALEMATE:
			text = "Stalemate - draw"
		ChessState.Status.DRAW_50:
			text = "Draw (50-move rule)"
		ChessState.Status.DRAW_MATERIAL:
			text = "Draw (insufficient material)"
		ChessState.Status.TIMEOUT:
			text = "Time out! %s wins" % ("Black" if state.turn == ChessState.WHITE else "White")
			color = Color(1, 0.85, 0.3)
	if reviewing:
		text = _review_title()
		color = Color(0.6, 0.85, 1.0)
	var disc := PIECE_WHITE if state.turn == ChessState.WHITE else PIECE_BLACK
	draw_circle(Vector2(64, 62), 16, disc)
	draw_arc(Vector2(64, 62), 16, 0, TAU, 32, Color(0.7, 0.7, 0.7), 2.0)
	draw_string(font, Vector2(94, 72), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24 if reviewing else 28, color)
	if online:
		var info := "You are %s" % ("White" if my_color == ChessState.WHITE else "Black")
		if opponent_left:
			info = "Opponent disconnected"
		elif _waiting_opponent() and status in [ChessState.Status.PLAYING, ChessState.Status.CHECK]:
			info += " - waiting for opponent"
		draw_string(font, Vector2(0, 72), info, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 40, 16, Color(0.8, 0.8, 0.8))
	if bot_thinking:
		draw_string(font, Vector2(0, 72), "Bot thinking...", HORIZONTAL_ALIGNMENT_RIGHT, size.x - 40, 20,
			Color(0.8, 0.8, 0.8))
	if _clock_on():
		for c in [ChessState.WHITE, ChessState.BLACK]:
			var active: bool = state.turn == c and not _game_over() and not history.is_empty()
			var col := Color(1, 0.85, 0.3) if active else Color(0.7, 0.7, 0.7)
			if time_left[c] < 20.0 and active:
				col = Color(1, 0.45, 0.4)
			var label := ("White " if c == ChessState.WHITE else "Black ") + _fmt_time(time_left[c])
			var align := HORIZONTAL_ALIGNMENT_LEFT if c == ChessState.WHITE else HORIZONTAL_ALIGNMENT_RIGHT
			draw_string(font, Vector2(40, 108), label, align, 640, 20, col)
	if reviewing:
		draw_string(font, Vector2(40, 806), _review_summary(), HORIZONTAL_ALIGNMENT_LEFT, 640, 14, Color(0.85, 0.85, 0.85))
		draw_string(font, Vector2(40, 820), "Left/Right arrows or buttons: step.  Green arrow = best move.  Esc: exit review.",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.7, 0.7, 0.7))
		return
	draw_string(font, Vector2(40, 806), _move_list_text(), HORIZONTAL_ALIGNMENT_LEFT, 640, 15, Color(0.85, 0.85, 0.85))
	draw_string(font, Vector2(40, 820), "Click or drag to move.  Tools button: undo, save, FEN/PGN, review.  R restart, M menu.",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.7, 0.7, 0.7))


func _draw_coordinates() -> void:
	for i in 8:
		var light := (i + 7) % 2 == 0
		var rank_col := DARK if i % 2 == 0 else LIGHT
		draw_string(font, BOARD_ORIGIN + Vector2(3, i * CELL + 15), str(i + 1 if flipped else 8 - i),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13, rank_col)
		var file_col := DARK if (i + 7) % 2 == 0 else LIGHT
		draw_string(font, BOARD_ORIGIN + Vector2(i * CELL + CELL - 12, 8 * CELL - 5),
			char(104 - i if flipped else 97 + i), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, file_col)




func _draw_promotion() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
	var color: int = state.turn
	for i in 4:
		var r := _promo_rect(i)
		draw_rect(r, LIGHT if i % 2 == 0 else DARK)
		draw_rect(r, Color.BLACK, false, 2.0)
		_draw_piece(PROMO_CHOICES[i], color, r)
	draw_string(font, Vector2(0, _promo_rect(0).position.y - 14), "Promote to:",
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, Color.WHITE)


func _draw_game_over() -> void:
	if reviewing or status in [ChessState.Status.PLAYING, ChessState.Status.CHECK]:
		return
	var banner := Rect2(BOARD_ORIGIN + Vector2(0, CELL * 3.3), Vector2(CELL * 8, CELL * 1.4))
	draw_rect(banner, Color(0, 0, 0, 0.7))
	var text := "Draw"
	if status == ChessState.Status.CHECKMATE:
		text = "Checkmate!"
	elif status == ChessState.Status.TIMEOUT:
		text = "Time out!"
	draw_string(font, banner.position + Vector2(0, 52), text,
		HORIZONTAL_ALIGNMENT_CENTER, banner.size.x, 40, Color(1, 0.85, 0.3))
	draw_string(font, banner.position + Vector2(0, 92), "Press R for a new game",
		HORIZONTAL_ALIGNMENT_CENTER, banner.size.x, 20, Color.WHITE)


func _play_sound(stream: AudioStream) -> void:
	if not sound_on:
		return
	if player == null:
		player = AudioStreamPlayer.new()
		add_child(player)
	player.stream = stream
	player.play()


func _notify(text: String) -> void:
	notice = text
	notice_until = Time.get_ticks_msec() + 3500
	set_process(true)
	queue_redraw()


func _draw_notice() -> void:
	if notice == "":
		return
	var r := Rect2(Vector2(40, 8), Vector2(540, 32))
	draw_rect(r, Color(0.1, 0.1, 0.12, 0.92))
	draw_rect(r, Color(1, 0.85, 0.3), false, 2.0)
	draw_string(font, r.position + Vector2(0, 22), notice, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 17, Color.WHITE)


func _tools_btn_rect() -> Rect2:
	return Rect2(Vector2(600, 8), Vector2(80, 34))


func _tool_rect(i: int) -> Rect2:
	return Rect2(Vector2(160, 130 + i * 56), Vector2(400, 46))


func _tool_items() -> Array:
	var plain := not online and not inspector
	var has_moves := not history.is_empty()
	return [
		{"id": "undo", "label": "Undo move", "on": plain and has_moves and not bot_thinking},
		{"id": "restart", "label": "Restart game", "on": not inspector},
		{"id": "menu", "label": "Main menu", "on": true},
		{"id": "save", "label": "Save game", "on": plain},
		{"id": "fen", "label": "Copy FEN", "on": true},
		{"id": "pgn", "label": "Copy PGN", "on": has_moves and not inspector},
		{"id": "import", "label": "Import FEN / PGN", "on": plain},
		{"id": "review", "label": "Review game", "on": plain and has_moves and not bot_thinking},
		{"id": "sound", "label": "Sound: " + ("On" if sound_on else "Off"), "on": true},
		{"id": "close", "label": "Close", "on": true},
	]


func _draw_tools() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.7))
	draw_string(font, Vector2(0, 100), "Tools", HORIZONTAL_ALIGNMENT_CENTER, size.x, 32, Color.WHITE)
	var items := _tool_items()
	for i in items.size():
		var on: bool = items[i]["on"]
		_draw_button(_tool_rect(i), items[i]["label"], Color("2d4a66") if on else Color("3a3a40"),
			Color("3a5f7f") if on else Color("3a3a40"), 22)


func _overlay_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		queue_redraw()
		return
	if review_busy:
		if (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE) \
				or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
			review_cancel = true
		return
	if reviewing:
		if event is InputEventKey and event.pressed:
			if event.keycode == KEY_LEFT:
				_review_show(review_idx - 1)
			elif event.keycode == KEY_RIGHT:
				_review_show(review_idx + 1)
			elif event.keycode == KEY_ESCAPE:
				_review_exit()
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var pos: Vector2 = event.position
			if _review_rect(0).has_point(pos):
				_review_show(review_idx - 1)
			elif _review_rect(1).has_point(pos):
				_review_show(review_idx + 1)
			elif _review_rect(2).has_point(pos):
				_review_exit()
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		tools_open = false
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var items := _tool_items()
		for i in items.size():
			if _tool_rect(i).has_point(event.position):
				if items[i]["on"]:
					tools_open = false
					_tool_do(items[i]["id"])
				return
		tools_open = false
		queue_redraw()


func _restart_command() -> void:
	if online:
		Net.send({"t": "restart"})
	_restart()


func _go_menu() -> void:
	_leave_online()
	bot_thinking = false
	inspector = false
	tools_open = false
	in_menu = true
	queue_redraw()


func _tool_do(id: String) -> void:
	match id:
		"undo":
			_undo()
		"restart":
			_restart_command()
		"menu":
			_go_menu()
		"save":
			_save_game()
		"fen":
			Net.copy_text(UciEngine.to_fen(state))
			_notify("FEN copied")
		"pgn":
			Net.copy_text(_current_pgn())
			_notify("PGN copied")
		"import":
			_import_text(Net.ask("Paste a FEN or PGN"))
		"review":
			_start_review()
		"sound":
			sound_on = not sound_on
	queue_redraw()


func _current_pgn() -> String:
	var sans: Array = []
	for h in history:
		sans.append(h["san"])
	var black := "Bot" if bot_depth >= 0 else "Black"
	return GameIO.to_pgn(start_fen, sans, GameIO.result_text(status, state.turn), "White", black)


func _history_moves() -> Array:
	var moves: Array = []
	for h in history:
		moves.append([h["from"], h["to"], h["promo"]])
	return moves


func _save_game() -> void:
	var ok := GameIO.write_save({"fen": start_fen, "moves": _history_moves(), "bot": bot_depth})
	_notify("Game saved" if ok else "Could not save")


func _load_saved() -> void:
	var data := GameIO.read_save()
	if data.is_empty():
		_notify("No saved game found")
		return
	var moves: Array = []
	for m in data.get("moves", []):
		moves.append({"from": int(m[0]), "to": int(m[1]), "promo": int(m[2])})
	if not _load_game(str(data.get("fen", GameIO.STANDARD)), moves, int(data.get("bot", -1))):
		_notify("Saved game is damaged")


func _import_text(text: String) -> void:
	if text.strip_edges() == "":
		return
	var parsed := GameIO.parse(text)
	if parsed.has("error"):
		_notify(parsed["error"])
		return
	if _load_game(parsed["fen"], parsed["moves"], -1):
		_notify("Imported %d moves" % parsed["moves"].size())


func _load_game(fen: String, moves: Array, depth: int) -> bool:
	var s := ChessState.from_fen(fen)
	if s == null:
		return false
	_leave_online()
	sandbox = false
	inspector = false
	bot_depth = depth
	in_menu = false
	_restart()
	state = s
	start_fen = fen
	status = state.get_status()
	time_left = {1: 0.0, -1: 0.0}
	clock_inc = 0
	replaying = true
	for m in moves:
		_finish_move(m["from"], m["to"], m["promo"], false)
	replaying = false
	_refresh_hint()
	_maybe_bot_move()
	queue_redraw()
	return true


func _draw_captured() -> void:
	var counts := {1: 8, 2: 2, 3: 2, 4: 2, 5: 1}
	var values := {1: 1, 2: 3, 3: 3, 4: 5, 5: 9}
	var have := {1: {1: 0, 2: 0, 3: 0, 4: 0, 5: 0}, -1: {1: 0, 2: 0, 3: 0, 4: 0, 5: 0}}
	var material := 0
	for p in state.board:
		var t := absi(p)
		if t != 0 and t != ChessState.KING:
			have[signi(p)][t] += 1
			material += values[t] * signi(p)
	for side in [1, -1]:
		var x := 40.0 if side == 1 else 380.0
		for t in [5, 4, 3, 2, 1]:
			var missing: int = maxi(counts[t] - have[-side][t], 0)
			for k in missing:
				_draw_piece(t, -side, Rect2(Vector2(x, 762), Vector2(28, 28)))
				x += 14.0
			if missing > 0:
				x += 6.0
		if material * side > 0:
			draw_string(font, Vector2(x + 4, 782), "+%d" % absi(material), HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
				Color(0.85, 0.85, 0.85))


func _review_rect(i: int) -> Rect2:
	var xs := [40.0, 100.0, 160.0]
	return Rect2(Vector2(xs[i], 8), Vector2(52 if i < 2 else 80, 34))


func _draw_review_controls() -> void:
	_draw_button(_review_rect(0), "<", Color("2d4a66"), Color("3a5f7f"), 20)
	_draw_button(_review_rect(1), ">", Color("2d4a66"), Color("3a5f7f"), 20)
	_draw_button(_review_rect(2), "Exit", Color("5a3a3a"), Color("7a4a4a"), 18)


func _draw_review_progress() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.7))
	draw_string(font, Vector2(0, 380), "Analysing game...", HORIZONTAL_ALIGNMENT_CENTER, size.x, 32, Color.WHITE)
	draw_string(font, Vector2(0, 430), "Position %d of %d" % [review_progress + 1, history.size() + 1],
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Color(0.8, 0.8, 0.8))
	draw_string(font, Vector2(0, 480), "Tap or press Esc to cancel", HORIZONTAL_ALIGNMENT_CENTER, size.x, 18,
		Color(0.7, 0.7, 0.7))


func _review_eval_position(s: ChessState) -> Dictionary:
	if s.all_legal_moves().is_empty():
		return {"score": -20.0 if s.in_check(s.turn) else 0.0, "move": {}, "best": ""}
	var r: Array = await UciEngine.analyse(s, 150, 1)
	if r.is_empty():
		r = await ChessAI.rank_moves(s, 2, 1)
	if r.is_empty():
		return {"score": 0.0, "move": {}, "best": ""}
	var m: Dictionary = r[0]["move"]
	return {"score": clampf(float(r[0]["score"]), -20.0, 20.0), "move": m, "best": s.san(m["from"], m["to"], m["promo"])}


static func _win_prob(score: float) -> float:
	return 1.0 / (1.0 + exp(-score * 0.6))


func _classify(loss: float) -> String:
	if loss >= 0.3:
		return "Blunder"
	if loss >= 0.18:
		return "Mistake"
	if loss >= 0.08:
		return "Inaccuracy"
	return ""


func _start_review() -> void:
	if history.is_empty() or review_busy or bot_thinking:
		return
	review_busy = true
	review_cancel = false
	var pos: Array = []
	for h in history:
		pos.append(h["state"])
	pos.append(state.clone())
	var evals: Array = []
	for i in pos.size():
		review_progress = i
		queue_redraw()
		var e: Dictionary = await _review_eval_position(pos[i])
		if review_cancel or in_menu:
			review_busy = false
			queue_redraw()
			return
		evals.append(e)
	review_cls = []
	review_sum = {1: [0, 0, 0], -1: [0, 0, 0]}
	for i in pos.size() - 1:
		var mover: int = pos[i].turn
		var loss: float = _win_prob(evals[i]["score"]) - _win_prob(-evals[i + 1]["score"])
		var cls := _classify(loss)
		review_cls.append(cls)
		if cls != "":
			review_sum[mover][["Inaccuracy", "Mistake", "Blunder"].find(cls)] += 1
	review_pos = pos
	review_eval = evals
	review_live = state
	review_live_status = status
	review_live_last = last_move.duplicate()
	review_busy = false
	reviewing = true
	pending_promo = {}
	_clear_selection()
	_review_show(0)


func _review_show(i: int) -> void:
	review_idx = clampi(i, 0, review_pos.size() - 1)
	state = review_pos[review_idx].clone()
	if review_idx == 0:
		last_move = []
	else:
		last_move = [history[review_idx - 1]["from"], history[review_idx - 1]["to"]]
	status = state.get_status()
	slide_to = -1
	queue_redraw()


func _review_exit() -> void:
	reviewing = false
	state = review_live
	status = review_live_status
	last_move = review_live_last
	review_pos = []
	review_eval = []
	queue_redraw()
	_maybe_bot_move()


func _review_title() -> String:
	if review_idx == 0:
		return "Review - start position"
	var h: Dictionary = history[review_idx - 1]
	var n := (review_idx - 1) / 2 + 1
	var label := "%d%s %s" % [n, "." if review_idx % 2 == 1 else "...", h["san"]]
	var cls: String = review_cls[review_idx - 1]
	if cls != "":
		label += " - " + cls
	if cls != "" and not review_eval[review_idx - 1]["best"].is_empty():
		label += " (best " + review_eval[review_idx - 1]["best"] + ")"
	return label


func _review_summary() -> String:
	var w: Array = review_sum[1]
	var b: Array = review_sum[-1]
	return "White: %d inaccuracies, %d mistakes, %d blunders   Black: %d, %d, %d" % [w[0], w[1], w[2], b[0], b[1], b[2]]
