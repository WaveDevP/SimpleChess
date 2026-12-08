class_name Net
extends RefCounted

const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const PREFIX := "gdchess-"


static func available() -> bool:
	return OS.has_feature("web") and str(JavaScriptBridge.eval("typeof Peer")) == "function"


static func debug() -> String:
	if not OS.has_feature("web"):
		return "not the web version"
	return "Peer is " + str(JavaScriptBridge.eval("typeof Peer"))


static func in_frame() -> bool:
	return OS.has_feature("web") and str(JavaScriptBridge.eval("window.self !== window.top")) == "true"


static func url_room() -> String:
	if not OS.has_feature("web"):
		return ""
	var r := str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('room') || ''")).to_upper()
	return r if r.length() == 5 else ""


static func ask(message: String) -> String:
	if not OS.has_feature("web"):
		return DisplayServer.clipboard_get()
	return str(JavaScriptBridge.eval("window.prompt(%s, '') || ''" % JSON.stringify(message)))


static func copy_text(text: String) -> void:
	if not OS.has_feature("web"):
		DisplayServer.clipboard_set(text)
		return
	JavaScriptBridge.eval("""
		(function (t) {
			function fallback() { window.prompt('Copy this text:', t); }
			if (navigator.clipboard && navigator.clipboard.writeText) {
				navigator.clipboard.writeText(t).catch(fallback);
			} else { fallback(); }
		})(%s)
	""" % JSON.stringify(text))


static func copy_invite(code: String) -> void:
	if not OS.has_feature("web"):
		return
	var text := code
	if not in_frame():
		text = str(JavaScriptBridge.eval("location.origin + location.pathname")) + "?room=" + code
	copy_text(text)


static func make_code() -> String:
	var code := ""
	for i in 5:
		code += CODE_CHARS[randi() % CODE_CHARS.length()]
	return code


const _SETUP := """
	(function (hostId, joinId) {
		if (window._net) { try { window._net.peer.destroy(); } catch (e) {} }
		var n = window._net = {peer: null, conn: null, msgs: [], st: 'waiting', err: ''};
		function wire(c) {
			n.conn = c;
			if (c.open) { n.st = 'connected'; }
			c.on('open', function () { n.st = 'connected'; });
			c.on('data', function (d) { n.msgs.push(String(d)); });
			c.on('close', function () { n.st = 'closed'; });
			c.on('error', function (e) { n.st = 'error'; n.err = String(e); });
		}
		function fail(e) { n.st = 'error'; n.err = String(e && e.type ? e.type : e); }
		try {
			if (hostId) {
				n.peer = new Peer(hostId);
				n.peer.on('connection', function (c) { if (n.conn) { c.close(); } else { wire(c); } });
			} else {
				n.peer = new Peer();
				n.st = 'connecting';
				n.peer.on('open', function () { wire(n.peer.connect(joinId, {reliable: true})); });
			}
			n.peer.on('error', fail);
		} catch (e) { fail(e); }
	})(%s, %s)
"""


static func host(code: String) -> void:
	JavaScriptBridge.eval(_SETUP % [JSON.stringify(PREFIX + code), "null"])


static func join(code: String) -> void:
	JavaScriptBridge.eval(_SETUP % ["null", JSON.stringify(PREFIX + code)])


static func status() -> String:
	if not OS.has_feature("web"):
		return "idle"
	var s = JavaScriptBridge.eval("window._net ? window._net.st : 'idle'")
	return str(s)


static func error_text() -> String:
	if not OS.has_feature("web"):
		return ""
	return str(JavaScriptBridge.eval("window._net ? window._net.err : ''"))


static func send(msg: Dictionary) -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("window._net && window._net.conn && window._net.conn.open && window._net.conn.send(%s)"
		% JSON.stringify(JSON.stringify(msg)))


static func poll() -> Array:
	var out: Array = []
	if not OS.has_feature("web"):
		return out
	var raw = JavaScriptBridge.eval("window._net ? window._net.msgs.splice(0).join('\\n') : ''")
	for line in str(raw).split("\n", false):
		var d = JSON.parse_string(line)
		if d is Dictionary:
			out.append(d)
	return out


static func close() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("if (window._net) { try { window._net.peer.destroy(); } catch (e) {} window._net = null; }")
