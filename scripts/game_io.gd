class_name GameIO

const STANDARD := "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
const SAVE_PATH := "user://save.json"


static func result_text(status: int, turn: int) -> String:
	match status:
		ChessState.Status.CHECKMATE, ChessState.Status.TIMEOUT:
			return "0-1" if turn == ChessState.WHITE else "1-0"
		ChessState.Status.STALEMATE, ChessState.Status.DRAW_50, ChessState.Status.DRAW_MATERIAL:
			return "1/2-1/2"
	return "*"


static func to_pgn(start_fen: String, sans: Array, result: String, white: String, black: String) -> String:
	var out := "[Event \"SimpleChess game\"]\n[Site \"SimpleChess\"]\n"
	out += "[Date \"%s\"]\n" % Time.get_date_string_from_system().replace("-", ".")
	out += "[White \"%s\"]\n[Black \"%s\"]\n[Result \"%s\"]\n" % [white, black, result]
	if start_fen != STANDARD:
		out += "[SetUp \"1\"]\n[FEN \"%s\"]\n" % start_fen
	var s := ChessState.from_fen(start_fen)
	var ply := 0 if s == null or s.turn == ChessState.WHITE else 1
	var number := 1 if s == null else s.fullmove
	var parts := PackedStringArray()
	for i in sans.size():
		if ply % 2 == 0:
			parts.append("%d. %s" % [number + ply / 2, sans[i]])
		elif i == 0:
			parts.append("%d... %s" % [number + ply / 2, sans[i]])
		else:
			parts.append(sans[i])
		ply += 1
	parts.append(result)
	return out + "\n" + " ".join(parts) + "\n"


static func parse(text: String) -> Dictionary:
	var t := text.strip_edges()
	if t == "":
		return {"error": "Nothing to import"}
	if t.count("/") == 7 and not t.contains("["):
		if ChessState.from_fen(t) == null:
			return {"error": "Invalid FEN"}
		return {"fen": t, "moves": []}
	var start := STANDARD
	var fen_re := RegEx.create_from_string("\\[FEN\\s+\"([^\"]+)\"\\]")
	var found := fen_re.search(t)
	if found:
		start = found.get_string(1)
	var s := ChessState.from_fen(start)
	if s == null:
		return {"error": "Invalid FEN in PGN"}
	for pattern in ["\\[[^\\]]*\\]", "\\{[^}]*\\}", ";[^\\n]*", "\\$\\d+", "\\d+\\.+"]:
		t = RegEx.create_from_string(pattern).sub(t, " ", true)
	var paren := RegEx.create_from_string("\\([^()]*\\)")
	while paren.search(t):
		t = paren.sub(t, " ", true)
	var moves: Array = []
	for tok in t.split(" ", false):
		var token := tok.strip_edges()
		if token in ["1-0", "0-1", "1/2-1/2", "*", ""]:
			continue
		var m := s.move_from_san(token)
		if m.is_empty():
			return {"error": "Unreadable move: " + token}
		moves.append({"from": m["from"], "to": m["to"], "promo": m["promo"]})
		s.make_move(m["from"], m["to"], m["promo"])
	if moves.is_empty() and not found:
		return {"error": "No FEN or PGN found"}
	return {"fen": start, "moves": moves}


static func write_save(data: Dictionary) -> bool:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	return true


static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


static func read_save() -> Dictionary:
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var data = JSON.parse_string(f.get_as_text())
	return data if data is Dictionary else {}
