class_name ClanServer extends RefCounted
## The server for clans. It holds the one true copy of every clan, lets GuildState decide everything, and sends each member what has changed.
## It speaks JSON over a WebSocket; larger messages are gzipped. See server/README.md for the messages, how to run it and what it keeps on disk.
## Players have no account: a game makes up an id and a secret key, and the first to show an id owns it. Only a hash of the key is kept.

const PROTOCOL := 1
const MOST_IN := 131072                    # bytes in one message from a player
const MOST_TEXT := 1048576                 # and unpacked
const HELLO_WITHIN := 10.0                 # seconds to say who you are
const SILENT := 90.0                       # without a word for so long, a connection is dropped. Games send a ping every 25 seconds
const SAVE_EVERY := 5.0
const TICK_EVERY := 3.0
const SEND_EVERY := 0.5                    # a clan sends its news at most this often
const FROM_OUTSIDE: Array[String] = ["donate", "start", "stop", "supply", "hit", "progress", "take", "say", "unsay", "buy", "title", "chest", "edit", "profile", "leave", "remove", "promote", "demote", "hand_over", "accept", "decline"]

var folder := ""; var tcp := TCPServer.new(); var conns: Array[Conn] = []; var here := {}        # player id: their connection
var players := {}                          # id: {key, name, clan, moved, seen}
var clans := {}                            # id: Clan
var names := {}                            # name in small letters: {id: true}
var asked := {}; var called := {}          # player id: {clan id: true}, whom they have asked and who has invited them
var banned := {}; var words: Array[String] = []; var most := 1000; var fresh_most := 600        # connections, and new players a minute
var players_dirty := false; var saved_at := 0.0; var ticked := 0.0; var sent_at := 0.0; var lists_at := -1e9; var fresh_n := 0; var fresh_at := 0.0; var skew := 0.0        # skew: for the tests


class Conn:
	var ws := WebSocketPeer.new(); var who := ""; var since := 0.0; var heard := 0.0; var room := 60.0; var filled := 0.0; var clan := ""; var sent := 0; var mail := ""; var ack := 0; var owes := false; var finds := 0.0
class Clan:
	var g: GuildState; var dirty := false; var version := -1; var stamp := 0; var texts := {}; var at := {}        # key: its text when it was last looked at, and the stamp of that
	var had := {}; var lists := ""         # the members when they were last looked at, and who had asked and was invited


func now() -> float: return Time.get_unix_time_from_system() + skew
func start(port: int, folder_: String, host := "127.0.0.1") -> bool:
	folder = folder_.trim_suffix("/"); DirAccess.make_dir_recursive_absolute(folder + "/clans"); var d: Variant = _read(folder + "/players.json"); if d is Dictionary: players = d
	elif FileAccess.file_exists(folder + "/players.json"): push_error("players.json cannot be read. Not starting, so that nothing is lost."); return false
	for x: String in players: players[x].clan = ""; _named(x, players[x].name)
	for f in DirAccess.get_files_at(folder + "/clans"):
		if not f.ends_with(".json"): continue
		var g := GuildState.from_dict(_read(folder + "/clans/" + f)); if g == null: push_error("%s cannot be read and is left as it is" % f); continue
		_take_in(g, false)
	_lists(); var e := tcp.listen(port, host); if e != OK: push_error("Port %d: %s" % [port, error_string(e)])
	saved_at = now(); return e == OK
func stop() -> void: save(); for c in conns: c.ws.close(1001, "restart"); c.ws.poll()
func stats() -> Dictionary: return {online = here.size(), players = players.size(), clans = clans.size()}


# ---- on disk: one file for each clan, one for the players. A file is written beside the old one and then takes its place

static func _read(path: String) -> Variant:
	for p: String in [path, path + ".bak"]:
		if not FileAccess.file_exists(p): continue
		var j := JSON.new(); if j.parse(FileAccess.get_file_as_string(p)) == OK and j.data is Dictionary: return j.data
	return null
static func _write(path: String, d: Dictionary) -> bool:
	var text := JSON.stringify(d, "", true, true); var f := FileAccess.open(path + ".tmp", FileAccess.WRITE); if f == null: push_error("Cannot write " + path); return false
	f.store_string(text); f.close(); if FileAccess.get_file_as_string(path + ".tmp") != text: push_error("Incomplete: " + path); return false
	if FileAccess.file_exists(path): DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(path + ".tmp", path) == OK
func save() -> void:
	for id: String in clans: var c: Clan = clans[id]; if c.dirty and _write("%s/clans/%s.json" % [folder, id], c.g.to_dict()): c.dirty = false
	if players_dirty and _write(folder + "/players.json", players): players_dirty = false
	saved_at = now()
## banned.txt: a player id on each line. filter.txt: a word on each line. Read again every ten seconds, so they can be changed at any time.
func _lists() -> void:
	lists_at = now(); banned.clear(); words.clear()
	for l in _lines("banned.txt"): banned[l] = true
	for l in _lines("filter.txt"): words.append(l.to_lower())
	for x: String in banned: if here.has(x): _drop(here[x], "banned")
func _lines(f: String) -> Array: return Array(FileAccess.get_file_as_string("%s/%s" % [folder, f]).split("\n")).map(func(l: String) -> String: return l.strip_edges()).filter(func(l: String) -> bool: return l != "" and not l.begins_with("#")) if FileAccess.file_exists("%s/%s" % [folder, f]) else []
func _clean(s: String) -> String:
	for w in words:
		var i := s.findn(w); while i >= 0: s = s.left(i) + "*".repeat(w.length()) + s.substr(i + w.length()); i = s.findn(w, i + w.length())
	return s


# ---- the loop

func poll() -> void:
	var t := now()
	while tcp.is_connection_available():
		var s := tcp.take_connection(); if conns.size() >= most: s.disconnect_from_host(); continue
		var c := Conn.new(); c.ws.inbound_buffer_size = MOST_IN; c.ws.outbound_buffer_size = MOST_TEXT; c.ws.max_queued_packets = 256; c.since = t; c.heard = t; c.filled = t; s.set_no_delay(true); if c.ws.accept_stream(s) == OK: conns.append(c)
	for c: Conn in conns.duplicate():
		c.ws.poll(); var st := c.ws.get_ready_state()
		if st == WebSocketPeer.STATE_CLOSED or t - c.heard > SILENT or (c.who == "" and t - c.since > HELLO_WITHIN): _bye(c); continue
		var n := 0
		while st == WebSocketPeer.STATE_OPEN and c.ws.get_available_packet_count() > 0 and n < 20: n += 1; _packet(c, t); if c.ws.get_ready_state() != WebSocketPeer.STATE_OPEN: break
	if t - ticked >= TICK_EVERY or t < ticked: ticked = t; _tick(t)
	if t - sent_at >= SEND_EVERY or t < sent_at: sent_at = t; for c in conns: if c.who != "": _news(c)
	if t - saved_at >= SAVE_EVERY or t < saved_at: save()
	if t - lists_at >= 10.0 or t < lists_at: _lists()
## Time passes in the clans that somebody is looking at. The others catch up when somebody comes.
func _tick(t: float) -> void:
	var seen := {}
	for c in conns: if c.clan != "" and not seen.has(c.clan): seen[c.clan] = true; var k: Clan = clans[c.clan]; k.g.tick(t); _touched(k)
func _bye(c: Conn) -> void:
	if here.get(c.who) == c: here.erase(c.who); players[c.who].seen = now(); players_dirty = true
	conns.erase(c); c.ws.close(-1)
## The reason goes with the end of the connection.
func _drop(c: Conn, why: String) -> void: c.ws.close(1000, why); c.heard = now() - SILENT + 3.0; if here.get(c.who) == c: here.erase(c.who)


func _packet(c: Conn, t: float) -> void:
	var raw := c.ws.get_packet(); c.heard = t; c.room = minf(60.0, c.room + (t - c.filled) * 10.0) - 1.0; c.filled = t
	if c.room < 0.0: _drop(c, "too_fast"); return
	var plain_ := c.ws.was_string_packet(); if not plain_ and (raw.size() < 18 or raw[0] != 31 or raw[1] != 139): _drop(c, "unknown"); return
	var text := raw.get_string_from_utf8() if plain_ else raw.decompress_dynamic(MOST_TEXT, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
	var j := JSON.new(); if text == "" or j.parse(text) != OK or not j.data is Dictionary: _drop(c, "unknown"); return
	var m: Dictionary = j.data; var what := str(m.get("t", ""))
	if what == "hello": _hello(c, m, t); return
	if c.who == "": _drop(c, "unknown"); return
	match what:
		"ping":
			_say(c, {t = "pong", now = now()})
			if c.clan != "": var k: Clan = clans[c.clan]; if t - float(k.g.members[c.who].seen) > 60.0: k.g.members[c.who].seen = t; k.g.version += 1; _touched(k)        # the others see who is there
		"find": if t - c.finds >= 0.3: c.finds = t; _find(c, GuildState.clean(str(m.get("text", ""))))
		"act": _act(c, m, t)
		"create", "join", "ask", "cancel", "refuse", "invite": c.ack = maxi(c.ack, int(GuildState._n(m.get("q")))); c.owes = true; var why: String = call("_" + what, c, m, t); _say(c, {t = "told", what = what, ok = why == "", why = why}); _news(c); _mine(c.who)
func _say(c: Conn, d: Dictionary) -> void:
	if c.ws.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	var s := JSON.stringify(d, "", true, true)
	if s.length() < 900: c.ws.send_text(s)
	else: c.ws.send(s.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP), WebSocketPeer.WRITE_MODE_BINARY)


# ---- who is there

func _hello(c: Conn, m: Dictionary, t: float) -> void:
	var id := str(m.get("id", "")); var key := str(m.get("key", ""))
	if c.who != "": return
	if int(GuildState._n(m.get("v"))) != PROTOCOL: _drop(c, "version"); return
	if id.length() < 8 or id.length() > 64 or not id.is_valid_filename() or id == GuildState.CLAN or key.length() < 32 or key.length() > 128: _drop(c, "unknown"); return
	if banned.has(id): _drop(c, "banned"); return
	if not players.has(id):
		if t - fresh_at > 60.0 or t < fresh_at: fresh_at = t; fresh_n = 0
		fresh_n += 1; if fresh_n > fresh_most: _drop(c, "busy"); return
		players[id] = {key = key.sha256_text(), name = "", clan = "", moved = 0.0, seen = t}; players_dirty = true
	elif players[id].key != key.sha256_text(): _drop(c, "key"); return
	if here.has(id): _drop(here[id], "elsewhere")        # the same character on another PC
	here[id] = c; c.who = id; players[id].seen = t; _name(id, m.get("profile")); c.clan = players[id].clan
	if c.clan != "": var k: Clan = clans[c.clan]; k.g.tick(t); k.g.members[id].seen = t; k.g.version += 1; _touched(k)
	_say(c, {t = "hi", now = now(), clan = c.clan}); _news(c, true); _mine(id)
func _name(id: String, p: Variant) -> void:
	if not p is Dictionary: return
	var n := _clean(GuildState.clean(str(p.get("name", "")))); if n == "" or n == players[id].name: return
	if names.has(players[id].name.to_lower()): names[players[id].name.to_lower()].erase(id)
	players[id].name = n; _named(id, n); players_dirty = true
func _named(id: String, n: String) -> void:
	if n == "": return
	if not names.has(n.to_lower()): names[n.to_lower()] = {}
	names[n.to_lower()][id] = true
## A profile as the others may see it: the name without words from the filter, and never empty.
func _who(id: String, p: Variant) -> Dictionary: _name(id, p); var out: Dictionary = p.duplicate() if p is Dictionary else {}; out.name = players[id].name if players[id].name != "" else "Player"; return out


# ---- clans

func _take_in(g: GuildState, new_ := true) -> Clan: var k := Clan.new(); k.g = g; clans[g.id] = k; k.dirty = new_; _touched(k); return k
## After every change: who belongs to it now, who has asked and who is invited, and that it has to be saved.
func _touched(k: Clan) -> void:
	if k.version == k.g.version: return
	k.version = k.g.version; k.dirty = true; var id := k.g.id; var m := k.g.members
	for x: String in k.had: if not m.has(x) and players.has(x) and players[x].clan == id: players[x].clan = ""; _move(x, "")
	for x: String in m: if not k.had.has(x) and players.has(x): players[x].clan = id; _move(x, id); _forget(x, id)
	k.had = {}; for x: String in m: k.had[x] = true
	var l := str([k.g.asked.keys(), k.g.invited.keys()]); if l != k.lists: k.lists = l; _match(asked, k.g.asked, id); _match(called, k.g.invited, id)
func _move(x: String, to: String) -> void: if here.has(x): var c: Conn = here[x]; c.clan = to; c.sent = 0; c.mail = ""; c.owes = true
## Whoever has a clan now no longer asks others.
func _forget(x: String, but: String) -> void:
	for id: String in asked.get(x, {}).keys(): if id != but and clans.has(id): clans[id].g.act(x, "cancel", {}, now()); _touched(clans[id])
func _match(list: Dictionary, now_: Dictionary, id: String) -> void:
	for x: String in now_: if not list.has(x): list[x] = {}
	for x: String in list.keys():
		var had: bool = list[x].has(id); if had == now_.has(x): continue
		if had:
			list[x].erase(id); if list[x].is_empty(): list.erase(x)
		else: list[x][id] = true
		_mine(x)
func _end(k: Clan) -> void:        # the last one has left
	for x: String in k.g.asked.keys() + k.g.invited.keys(): for list: Dictionary in [asked, called]: if list.has(x): list[x].erase(k.g.id); _mine(x)
	clans.erase(k.g.id); var f := "%s/clans/%s.json" % [folder, k.g.id]; for e in ["", ".bak"]: if FileAccess.file_exists(f + e): DirAccess.remove_absolute(f + e)


func _act(c: Conn, m: Dictionary, t: float) -> void:
	var q := int(GuildState._n(m.get("q"))); var op := str(m.get("op", "")); var a: Dictionary = m.get("a") if m.get("a") is Dictionary else {}; var out := GuildState._no("not_member"); c.ack = maxi(c.ack, q); c.owes = true
	if op not in FROM_OUTSIDE: out = GuildState._no("unknown")
	elif c.clan != "":
		var k: Clan = clans[c.clan]
		if op == "profile": var s := str(a.get("rid", "")); a = _who(c.who, a); a.rid = s
		if op == "say" and a.get("text") is String: a.text = _clean(a.text)
		if op == "edit": for x in ["name", "about", "notice"]: if a.has(x): a[x] = _clean(str(a[x]))
		if op == "progress" and int(GuildState._n(a.get("n"))) > 600: a.n = 600        # more than anybody does between two messages
		if op == "take" and not a.get("rolls") is Array: a.rolls = []
		if op == "accept" and players.get(str(a.get("who", "")), {}).get("clan", "") != "": k.g.asked.erase(str(a.who)); k.g.version += 1; out = GuildState._no("has_clan")
		else: out = k.g.act(c.who, op, a, t)
		_touched(k); if k.g.members.is_empty(): _end(k)
	_say(c, {t = "re", q = q, op = op, ok = out.ok, why = out.get("why", "")}); _news(c)


## Each of these says "" or why not.
func _create(c: Conn, m: Dictionary, t: float) -> String:
	if c.clan != "": return "already"
	if clans.size() >= 100000: return "busy"
	var p: Dictionary = players[c.who]; var g: GuildState
	if m.get("clan") is Dictionary:        # a clan from before it was online. It has one member, and a player can bring one
		if float(p.moved) > 0.0: return "moved"
		g = GuildState.from_dict(m.clan); if g == null or g.members.size() != 1 or not g.members.has(c.who): return "unknown"
		g.id = "%x%08x" % [int(t), g.rng.randi()]; g.asked.clear(); g.invited.clear(); g.answers.clear(); g.name = _clean(g.name); g.about = _clean(g.about); p.moved = t; g.act(c.who, "profile", _who(c.who, m.get("profile")), t)
	else:
		if t - float(p.get("made", 0.0)) < 60.0: return "slow"
		g = GuildState.found(c.who, _who(c.who, m.get("profile")), _clean(str(m.get("name", ""))), int(GuildState._n(m.get("colour"))), int(GuildState._n(m.get("crest"))), t); p.made = t
	while clans.has(g.id): g.id += "x"
	players_dirty = true; _take_in(g); return ""
func _outside(c: Conn, m: Dictionary, op: String, t: float) -> String:
	var id := str(m.get("id", "")); if not clans.has(id): return "not_there"
	if c.clan != "": return "already"
	if op == "ask" and asked.get(c.who, {}).size() >= 5: return "asked_many"
	var k: Clan = clans[id]; var out := k.g.act(c.who, op, _who(c.who, m.get("profile")), t); _touched(k); return "" if out.ok else str(out.why)
func _join(c: Conn, m: Dictionary, t: float) -> String: return _outside(c, m, "join", t)
func _ask(c: Conn, m: Dictionary, t: float) -> String: return _outside(c, m, "ask", t)
func _cancel(c: Conn, m: Dictionary, t: float) -> String: return _outside(c, m, "cancel", t)
func _refuse(c: Conn, m: Dictionary, t: float) -> String: return _outside(c, m, "refuse", t)
func _invite(c: Conn, m: Dictionary, t: float) -> String:
	if c.clan == "": return "not_member"
	var n := GuildState.clean(str(m.get("name", ""))); var who: Array = names.get(n.to_lower(), {}).keys(); var k: Clan = clans[c.clan]; who.erase(c.who); if who.is_empty(): return "no_player"
	if who.size() > 1: return "many_players"
	if players[who[0]].clan != "" and players[who[0]].clan != c.clan: return "has_clan"
	var out := k.g.act(c.who, "invite", {who = who[0], name = players[who[0]].name}, t); _touched(k); return "" if out.ok else str(out.why)


## Clans whose name contains the text, those with room first. Without a text a different few each time.
func _find(c: Conn, text: String) -> void:
	var all := []; for id: String in clans:
		var g: GuildState = clans[id].g; if text != "" and not g.name.containsn(text): continue
		if text == "" and (g.entry == "closed" or g.members.size() >= g.room()): continue
		all.append(g); if all.size() >= 400: break
	all.shuffle(); all = all.slice(0, 200); all.sort_custom(func(a: GuildState, b: GuildState) -> bool: return _worth(a) > _worth(b)); _say(c, {t = "found", text = text, all = all.slice(0, 30).map(GuildLink.card)})
func _worth(g: GuildState) -> int: return (0 if g.members.size() >= g.room() or g.entry == "closed" else 1000) + (500 if g.members.keys().any(func(x: String) -> bool: return here.has(x)) else 0) + g.members.size()
func _mine(x: String) -> void:
	if not here.has(x): return
	var a := []; var b := []; for id: String in asked.get(x, {}): if clans.has(id): a.append(GuildLink.card(clans[id].g))
	for id: String in called.get(x, {}): if clans.has(id): var g: GuildState = clans[id].g; b.append(GuildLink.card(g).merged({by = g.invited[x].by}))
	_say(here[x], {t = "mine", asked = a, called = b})


# ---- what a member gets: the parts of the clan that have changed since the last time, and their own mail. Nobody gets the mail or the answers of others

func _look(k: Clan) -> void:
	if k.stamp > 0 and k.at.get("version_") == k.g.version: return
	k.stamp += 1; k.at.version_ = k.g.version; var d := k.g.to_dict(); d.erase("mail"); d.erase("answers"); d.erase("version")
	for x: String in d: var s := JSON.stringify(d[x], "", true, true); if k.texts.get(x) != s: k.texts[x] = s; k.at[x] = k.stamp
func _news(c: Conn, all := false) -> void:
	if c.clan == "":
		if c.owes or all: c.owes = false; _say(c, {t = "none", ack = c.ack})
		return
	var k: Clan = clans.get(c.clan); if k == null: return
	_look(k); if all: c.sent = 0
	var mail := JSON.stringify(k.g.mail.get(c.who, []), "", true, true); if c.sent == k.stamp and mail == c.mail and not c.owes: return
	var d := {}; var whole := c.sent == 0; var full := k.g.to_dict(); for x: String in k.texts: if int(k.at[x]) > c.sent: d[x] = full[x]
	if mail != c.mail or whole: d.mail = {c.who: k.g.mail.get(c.who, [])}
	c.sent = k.stamp; c.mail = mail; c.owes = false; _say(c, {t = "clan", whole = whole, ack = c.ack, now = now(), d = d})
