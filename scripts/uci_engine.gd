class_name UciEngine
extends RefCounted
## Thin blocking UCI wrapper around an external engine (e.g. Stockfish).

const SEARCH_DIRS := ["D:/Downloads/stockfish", "res://engine"]

static var _pipes := {}
static var _pid := -1
static var _failed := false
static var _skill := -1
static var _web_started := false
static var _web_busy := false


static func find_executable() -> String:
	var env := OS.get_environment("STOCKFISH_PATH")
	if env != "" and FileAccess.file_exists(env):
		return env
	for d in SEARCH_DIRS:
		var dir := DirAccess.open(d)
		if dir == null:
			continue
		for f in dir.get_files():
			if f.to_lower().begins_with("stockfish") and f.to_lower().ends_with(".exe"):
				return ProjectSettings.globalize_path(d + "/" + f)
	return ""


static func is_available() -> bool:
	return _ensure_started()


static func _ensure_started() -> bool:
	if _pid > 0 and OS.is_process_running(_pid):
		return true
	if _failed:
		return false
	var path := find_executable()
	if path == "":
		_failed = true
		return false
	_pipes = OS.execute_with_pipe(path, [], false)
	if _pipes.is_empty():
		_failed = true
		return false
	_pid = _pipes["pid"]
	_skill = -1
	_send("uci")
	if _read_until("uciok", 5000).is_empty():
		shutdown()
		_failed = true
		return false
	return true


static func shutdown() -> void:
	if _pid > 0:
		if not _pipes.is_empty():
			_send("quit")
		OS.kill(_pid)
	_pid = -1
	_pipes = {}


static func _send(cmd: String) -> void:
	(_pipes["stdio"] as FileAccess).store_line(cmd)


# Reads lines until one starts with `token`; returns all lines read (empty on timeout/death).
static func _read_until(token: String, timeout_ms: int) -> Array:
	var lines: Array = []
	var deadline := Time.get_ticks_msec() + timeout_ms
	var io: FileAccess = _pipes["stdio"]
	while Time.get_ticks_msec() < deadline:
		var line := io.get_line()
		if line == "":
			if not OS.is_process_running(_pid):
				return []
			OS.delay_msec(5)
			continue
		line = line.strip_edges()
		lines.append(line)
		if line.begins_with(token):
			return lines
	return []


static func to_fen(s: ChessState) -> String:
	var rows: Array = []
	var letters := " pnbrqk"
	for r in 8:
		var row := ""
		var empty := 0
		for c in 8:
			var p: int = s.board[r * 8 + c]
			if p == 0:
				empty += 1
				continue
			if empty > 0:
				row += str(empty)
				empty = 0
			var ch := letters[absi(p)]
			row += ch.to_upper() if p > 0 else ch
		if empty > 0:
			row += str(empty)
		rows.append(row)
	var cast := ""
	for i in 4:
		if s.castling[i]:
			cast += "KQkq"[i]
	var ep := "-"
	if s.ep_square >= 0:
		ep = "%s%d" % [char(97 + s.ep_square % 8), 8 - s.ep_square / 8]
	return "%s %s %s %s %d %d" % ["/".join(rows), "w" if s.turn == ChessState.WHITE else "b",
		cast if cast != "" else "-", ep, s.halfmove_clock, s.fullmove]


# Sandbox edits can create positions the engine mishandles; only send sane ones.
static func _is_sane(s: ChessState) -> bool:
	var kings := [0, 0]
	for i in 64:
		var p: int = s.board[i]
		if absi(p) == ChessState.KING:
			kings[0 if p > 0 else 1] += 1
		if absi(p) == ChessState.PAWN and (i < 8 or i >= 56):
			return false
	return kings == [1, 1] and not s.in_check(-s.turn)


static func _parse_square(t: String) -> int:
	return (8 - int(t[1])) * 8 + (t.unicode_at(0) - 97)


## Returns up to `count` {move, score} (score in pawns, mover's view), best first.
## Empty array if the engine is unavailable or the position is unsuitable.
static func analyse(s: ChessState, movetime_ms: int, count: int, skill: int = 20) -> Array:
	if not _is_sane(s):
		return []
	var legal := s.all_legal_moves()
	if legal.is_empty():
		return []
	var lines: Array
	if OS.has_feature("web"):
		lines = await _search_web(s, movetime_ms, mini(count, legal.size()), skill)
	else:
		lines = _search_native(s, movetime_ms, mini(count, legal.size()), skill)
	if lines.is_empty():
		return []
	return _parse_lines(lines, legal)


static func _search_native(s: ChessState, movetime_ms: int, count: int, skill: int) -> Array:
	if not _ensure_started():
		return []
	if skill != _skill:
		_send("setoption name Skill Level value %d" % skill)
		_skill = skill
	_send("setoption name MultiPV value %d" % count)
	_send("position fen " + to_fen(s))
	_send("go movetime %d" % movetime_ms)
	var lines := _read_until("bestmove", movetime_ms + 5000)
	if lines.is_empty():
		shutdown()
	return lines


# Browser engine: Stockfish.js runs in a Web Worker and is polled each frame so the page never blocks.
static func _search_web(s: ChessState, movetime_ms: int, count: int, skill: int) -> Array:
	while _web_busy:
		await _frame()
	_web_busy = true
	var lines := await _search_web_locked(s, movetime_ms, count, skill)
	_web_busy = false
	return lines


static func _search_web_locked(s: ChessState, movetime_ms: int, count: int, skill: int) -> Array:
	if _failed:
		return []
	if not _web_started:
		_web_started = true
		JavaScriptBridge.eval("""
			window._sf = {lines: [], w: null};
			try {
				window._sf.w = new Worker('stockfish-19-lite-single.js');
				window._sf.w.onmessage = function (e) { window._sf.lines.push(String(e.data)); };
				window._sf.w.onerror = function () { window._sf.lines.push('error'); };
			} catch (err) { window._sf.lines.push('error'); }
		""")
		_web_send("uci")
		if (await _web_read_until("uciok", 20000)).is_empty():
			_failed = true
			return []
		_skill = -1
	if skill != _skill:
		_web_send("setoption name Skill Level value %d" % skill)
		_skill = skill
	_web_send("setoption name MultiPV value %d" % count)
	_web_send("position fen " + to_fen(s))
	_web_send("go movetime %d" % movetime_ms)
	var lines := await _web_read_until("bestmove", movetime_ms + 8000)
	if lines.is_empty():
		_web_send("stop")
	return lines


static func _web_send(cmd: String) -> void:
	JavaScriptBridge.eval("window._sf.w && window._sf.w.postMessage(%s)" % JSON.stringify(cmd))


static func _web_read_until(token: String, timeout_ms: int) -> Array:
	var lines: Array = []
	var deadline := Time.get_ticks_msec() + timeout_ms
	while Time.get_ticks_msec() < deadline:
		var chunk = JavaScriptBridge.eval("window._sf.lines.splice(0).join('\\n')")
		if chunk is String and chunk != "":
			for l in chunk.split("\n"):
				var line: String = l.strip_edges()
				if line == "error":
					return []
				lines.append(line)
				if line.begins_with(token):
					return lines
		await _frame()
	return []


static func _frame() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame


static func _parse_lines(lines: Array, legal: Array) -> Array:
	var best_by_pv := {}
	for l in lines:
		if not l.begins_with("info") or not " pv " in l or not " score " in l:
			continue
		var t: PackedStringArray = l.split(" ", false)
		var pv_idx := t.find("multipv")
		var pv_n := int(t[pv_idx + 1]) if pv_idx >= 0 else 1
		var si := t.find("score")
		var score := float(t[si + 2]) / 100.0
		if t[si + 1] == "mate":
			var n := int(t[si + 2])
			score = signf(n) * (100.0 - minf(absf(n), 50.0) * 0.1)
		var mv: String = t[t.find("pv") + 1]
		best_by_pv[pv_n] = {"uci": mv, "score": score}
	var out: Array = []
	var keys := best_by_pv.keys()
	keys.sort()
	for k in keys:
		var e: Dictionary = best_by_pv[k]
		var mv: String = e["uci"]
		var from := _parse_square(mv.substr(0, 2))
		var to := _parse_square(mv.substr(2, 2))
		var promo := 0
		if mv.length() > 4:
			promo = " pnbrqk".find(mv[4])
		for m in legal:
			if m["from"] == from and m["to"] == to and m["promo"] == promo:
				out.append({"move": m, "score": e["score"]})
				break
	return out
