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
const FROM_OUTSIDE: Array[String] = ["donate", "start", "stop", "supply", "hit", "progress", "take", "say", "unsay", "mute", "unmute", "buy", "title", "chest", "edit", "profile", "leave", "remove", "promote", "demote", "hand_over", "accept", "decline"]
const CAN: Array[String] = ["owed", "mute", "report", "account", "ranking", "skill"]        # what games from before 0.15 do not know of. They get nothing they would not understand
const QUIET_CLAN := 1209600.0              # a clan nobody has played in for two weeks is not offered to anybody
const REASONS: Array[String] = ["hate", "spam", "name", "other"]
const REPORT_LINES := 20
const HAD := 200                           # so many rewards are remembered for each player
const MOST_MOVED := 100000                 # letters in a clan that somebody brings
const FILTER := preload("res://server/word_filter.gd")
const ADMIN := preload("res://server/clan_admin.gd")
const ACCOUNTS := preload("res://server/accounts.gd")

var folder := ""; var tcp := TCPServer.new(); var conns: Array[Conn] = []; var here := {}        # player id: their connection
var players := {}                          # id: {key, name, clan, moved, seen}, and only if there is any: level (of their game), silent (until when), given (a name the owner gave them), mail (what a clan they left still owed them), had (the last rewards their game has said it keeps), told (reports today). For a game from before 0.15 also shown (the rewards sent to it) and again (those it may get once more)
var clans := {}                            # id: Clan
var names := {}                            # name in small letters: {id: true}
var asked := {}; var called := {}          # player id: {clan id: true}, whom they have asked and who has invited them
var banned := {}; var filter := FILTER.new(); var words_are := ""; var admin := ADMIN.new(); var accounts := ACCOUNTS.new(); var asked_at := 0.0; var owing := false; var most := 1000; var fresh_most := 600        # connections, and new players a minute
var players_dirty := false; var saved_at := 0.0; var ticked := 0.0; var sent_at := 0.0; var lists_at := -1e9; var fresh_n := 0; var fresh_at := 0.0; var skew := 0.0        # skew: for the tests


class Conn:
	var ws := WebSocketPeer.new(); var who := ""; var since := 0.0; var heard := 0.0; var room := 60.0; var filled := 0.0; var clan := ""; var sent := 0; var mail := ""; var ack := 0; var owes := false; var finds := 0.0; var level := 1; var said := ""
	var user := ""; var token := ""         # the account, and the hash of the token of this device
class Clan:
	var g: GuildState; var dirty := false; var version := -1; var stamp := 0; var texts := {}; var at := {}        # key: its text when it was last looked at, and the stamp of that
	var last := 0.0; var cut := []         # when somebody was last there, and the last messages that were deleted, for reports
	var had := {}; var by := {}; var lists := ""         # the members when they were last looked at, and who had asked and was invited


func now() -> float: return Time.get_unix_time_from_system() + skew
func start(port: int, folder_: String, host := "127.0.0.1") -> bool:
	folder = folder_.trim_suffix("/"); DirAccess.make_dir_recursive_absolute(folder + "/clans"); var d: Variant = _read(folder + "/players.json"); if d is Dictionary: players = d
	elif FileAccess.file_exists(folder + "/players.json") or FileAccess.file_exists(folder + "/players.json.bak"): push_error("players.json cannot be read. Not starting, so that nothing is lost."); return false
	if not accounts.start(self): return false
	for x: String in players: players[x].clan = ""; _named(x, players[x].name)
	var files := {}; for f in DirAccess.get_files_at(folder + "/clans"): if f.ends_with(".json") or f.ends_with(".json.bak"): files[f.trim_suffix(".bak")] = true        # if only the copy is there, that one
	for f: String in files:
		var g := GuildState.from_dict(_read(folder + "/clans/" + f)); if g == null: push_error("%s cannot be read and is left as it is" % f); continue
		_take_in(g, false); for x: String in g.members: if players.has(x) and players[x].has("had"): g.mail[x] = _not_had(x, g.mail[x])        # the clan may be a few seconds older than the players
	accounts.mend(now()); _lists(); var e := tcp.listen(port, host); admin.start(self); if e != OK: push_error("Port %d: %s" % [port, error_string(e)])
	saved_at = now(); return e == OK
func stop() -> void: save(); for c in conns: c.ws.close(1001, "restart"); c.ws.poll()
func stats() -> Dictionary: return {online = here.size(), players = players.size(), clans = clans.size(), accounts = accounts.all.size()}


# ---- on disk: one file for each clan, one for the players. A file is written beside the old one and then takes its place

static func _read(path: String) -> Variant:
	for p: String in [path, path + ".bak"]:
		if not FileAccess.file_exists(p): continue
		var j := JSON.new(); if j.parse(FileAccess.get_file_as_string(p)) == OK and j.data is Dictionary: return j.data
	return null
static func _write(path: String, d: Dictionary) -> bool:
	var text := JSON.stringify(d, "", true, true); var f := FileAccess.open(path + ".tmp", FileAccess.WRITE); if f == null: push_error("Cannot write " + path); return false
	f.store_string(text); f.close(); if FileAccess.get_file_as_string(path + ".tmp") != text: push_error("Incomplete: " + path); return false
	if FileAccess.file_exists(path): DirAccess.copy_absolute(path, path + ".bak")        # a copy: there is never a moment without the file
	return DirAccess.rename_absolute(path + ".tmp", path) == OK
## The players first: what a clan owed somebody who has left is there before it is gone from the clan. If that goes wrong in between it stands in both, and _mail() counts it once.
func save() -> void:
	saved_at = now(); accounts.save(); if not _save_players(): return
	for id: String in clans: var c: Clan = clans[id]; if c.dirty and _write("%s/clans/%s.json" % [folder, id], c.g.to_dict()): c.dirty = false
func _save_players() -> bool:
	if players_dirty: players_dirty = not _write(folder + "/players.json", players)
	owing = owing and players_dirty; return not players_dirty
## banned.txt: a player id on each line. filter.txt: a word on each line, besides those in words.txt. Read again every ten seconds, so they can be changed at any time.
func _lists() -> void:
	lists_at = now(); banned.clear(); for l: String in _lines("banned.txt"): banned[l.get_slice(" ", 0)] = true
	var w := FileAccess.get_file_as_string("res://server/words.txt") + "\n" + (FileAccess.get_file_as_string(folder + "/filter.txt") if FileAccess.file_exists(folder + "/filter.txt") else ""); if w != words_are: words_are = w; filter.read(Array(w.split("\n")))
	for x: String in banned: if here.has(x): _drop(here[x], "banned")
func _lines(f: String) -> Array: return Array(FileAccess.get_file_as_string("%s/%s" % [folder, f]).split("\n")).map(func(l: String) -> String: return l.strip_edges()).filter(func(l: String) -> bool: return l != "" and not l.begins_with("#")) if FileAccess.file_exists("%s/%s" % [folder, f]) else []
func _clean(s: String) -> String: return filter.clean(s)


# ---- the loop

func poll() -> void:
	var t := now(); _close_week(t)        # first of all: the next request may begin the new week in a guild
	while tcp.is_connection_available():
		var s := tcp.take_connection(); if conns.size() >= most: s.disconnect_from_host(); continue
		var c := Conn.new(); c.ws.inbound_buffer_size = MOST_IN; c.ws.outbound_buffer_size = MOST_TEXT; c.ws.max_queued_packets = 256; c.since = t; c.heard = t; c.filled = t; s.set_no_delay(true); if c.ws.accept_stream(s) == OK: conns.append(c)
	for c: Conn in conns.duplicate():
		c.ws.poll(); var st := c.ws.get_ready_state()
		if st == WebSocketPeer.STATE_CLOSED or t - c.heard > SILENT or (c.who == "" and c.user == "" and t - c.since > HELLO_WITHIN): _bye(c); continue
		var n := 0
		while st == WebSocketPeer.STATE_OPEN and c.ws.get_available_packet_count() > 0 and n < 20: n += 1; _packet(c, t); if c.ws.get_ready_state() != WebSocketPeer.STATE_OPEN: break
	if t - ticked >= TICK_EVERY or t < ticked: ticked = t; _tick(t)
	accounts.tick(t)
	if t - sent_at >= SEND_EVERY or t < sent_at: sent_at = t; for c in conns: if c.who != "": _news(c)
	if t - saved_at >= SAVE_EVERY or t < saved_at: save()
	if t - lists_at >= 10.0 or t < lists_at: _lists()
	if t - asked_at >= 1.0 or t < asked_at: asked_at = t; admin.poll(self)
## Time passes in the clans that somebody is looking at. The others catch up when somebody comes.
func _tick(t: float) -> void:
	var seen := {}; _reward(t)
	for c in conns: if clans.has(c.clan) and not seen.has(c.clan): seen[c.clan] = true; var k: Clan = clans[c.clan]; k.g.tick(t); _touched(k)
func _bye(c: Conn) -> void:
	accounts.gone(c)
	if here.get(c.who) == c: here.erase(c.who); players[c.who].seen = now(); players_dirty = true
	conns.erase(c); c.ws.close(-1)
## The reason goes with the end of the connection.
func _drop(c: Conn, why: String) -> void: c.clan = ""; c.ws.close(1000, why); c.heard = now() - SILENT + 3.0; if here.get(c.who) == c: here.erase(c.who)


func _packet(c: Conn, t: float) -> void:
	var raw := c.ws.get_packet(); c.heard = t; c.room = minf(60.0, c.room + (t - c.filled) * 10.0) - 1.0; c.filled = t
	if c.room < 0.0: _drop(c, "too_fast"); return
	var plain_ := c.ws.was_string_packet(); if not plain_ and (raw.size() < 18 or raw[0] != 31 or raw[1] != 139): _drop(c, "unknown"); return
	var text := raw.get_string_from_utf8() if plain_ else raw.decompress_dynamic(MOST_TEXT, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
	var j := JSON.new(); if text == "" or j.parse(text) != OK or not j.data is Dictionary: _drop(c, "unknown"); return
	var m: Dictionary = j.data; var what := str(m.get("t", ""))
	if what == "hello": _hello(c, m, t); return
	if what == "acc": accounts.hear(c, m, t); return
	if what == "ping" and c.user != "": _say(c, {t = "pong", now = now()}); return
	if c.who == "": _drop(c, "unknown"); return
	match what:
		"ping":
			_say(c, {t = "pong", now = now()})
			if c.clan != "": var k: Clan = clans[c.clan]; if t - float(k.g.members[c.who].seen) > 60.0: k.g.there_(c.who, t); k.g.version += 1; _touched(k)        # the others see who is there
		"find": if t - c.finds >= 0.3: c.finds = t; _find(c, GuildState.clean(str(m.get("text", ""))), t)
		"ranking": if t - c.finds >= 0.3: c.finds = t; _ranking(c, t)
		"act": _act(c, m, t)
		"took": _took(c.who, m.get("rolls")); c.owes = true; _news(c)
		"create", "join", "ask", "cancel", "refuse", "invite", "report": c.ack = maxi(c.ack, int(GuildState._n(m.get("q")))); c.owes = true; var why: String = call("_" + what, c, m, t); _say(c, {t = "told", what = what, ok = why == "", why = _known(c, why)}); _news(c); _mine(c.who)
func _say(c: Conn, d: Dictionary) -> void:
	if c.ws.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	var s := JSON.stringify(d, "", true, true)
	if s.length() < 900: c.ws.send_text(s)
	else: c.ws.send(s.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP), WebSocketPeer.WRITE_MODE_BINARY)


# ---- who is there

func _hello(c: Conn, m: Dictionary, t: float) -> void:
	var id := str(m.get("id", "")); var key := str(m.get("key", ""))
	if c.who != "" or c.user != "": return
	if int(GuildState._n(m.get("v"))) != PROTOCOL: _drop(c, "version"); return
	if not id_ok(id) or key.length() < 32 or key.length() > 128: _drop(c, "unknown"); return
	if banned.has(id): _drop(c, "banned"); return
	if not players.has(id):
		if not fresh(t): _drop(c, "busy"); return
		players[id] = somebody(t, key); players_dirty = true
	elif players[id].get("account", "") != "":
		var no: String = accounts.may(id, key)
		if no != "": _drop(c, no); return
	elif players[id].key != key.sha256_text(): _drop(c, "key"); return
	if here.has(id): _drop(here[id], "elsewhere")        # the same character on another PC
	c.token = key.sha256_text(); c.level = clampi(int(GuildState._n(m.get("level"), 1.0)), 1, 99); if int(players[id].get("level", 1)) != c.level: players[id].level = c.level; players_dirty = true
	if c.level > 1: players[id].erase("shown")
	here[id] = c; c.who = id; players[id].seen = t; _name(id, m.get("profile")); c.clan = players[id].clan
	if c.clan != "": var k: Clan = clans[c.clan]; k.g.tick(t); k.g.there_(id, t); k.g.version += 1; _touched(k)
	_say(c, {t = "hi", now = now(), clan = c.clan, can = CAN}); _you(id); _news(c, true); _mine(id)
func somebody(t: float, key := "") -> Dictionary: return {key = key.sha256_text(), name = "", clan = "", moved = 0.0, seen = t}
## Whether one more new player or account fits into this minute.
func fresh(t: float) -> bool:
	if t - fresh_at > 60.0 or t < fresh_at: fresh_at = t; fresh_n = 0
	fresh_n += 1; return fresh_n <= fresh_most
## Letters, digits, _ and -. Every game so far has made 16 letters and digits.
static func id_ok(id: String) -> bool:
	if id.length() < 8 or id.length() > 64: return false
	for c in id: if not (c >= "a" and c <= "z" or c >= "A" and c <= "Z" or c >= "0" and c <= "9" or c == "_" or c == "-"): return false
	return true
## The name others see: the one the game sends, or the one the owner of the server gave them, or a number if theirs has a word from the filter in it.
func _name(id: String, p: Variant) -> void:
	if not p is Dictionary: return
	var said := GuildState.clean(str(p.get("name", ""))); if said == "": return
	var n: String = str(players[id].get("given", "")); if n == "": n = stand_in(id) if filter.has(said) else said
	var new_: bool = here.has(id) and here[id].said != said; if new_: here[id].said = said
	if n != players[id].name: _call(id, n)
	elif new_ and n != said: _you(id)
static func stand_in(id: String) -> String: return "Player %04d" % (id.hash() % 10000)
func _call(id: String, n: String) -> void:
	var was: String = players[id].name.to_lower(); if names.has(was): names[was].erase(id); if names[was].is_empty(): names.erase(was)
	players[id].name = n; _named(id, n); players_dirty = true; _you(id)
## What a player has to know about themselves: until when the server takes no messages from them, and their name if it is not the one they chose.
func _you(id: String) -> void:
	if not here.has(id) or here[id].level < 2: return
	var c: Conn = here[id]; _say(c, {t = "you", silent = float(players[id].get("silent", 0.0)), name = players[id].name if c.said != "" and c.said != players[id].name else ""})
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
	for x: String in k.g.owed: _owe(x, k.g.owed[x])
	k.g.owed.clear(); if k.version == k.g.version: return
	k.last = k.g.members.values().reduce(func(a: float, m: Dictionary) -> float: return maxf(a, float(m.seen)), 0.0); k.version = k.g.version; k.dirty = true; var id := k.g.id; var m := k.g.members
	for x: String in k.had: if not m.has(x) and players.has(x) and players[x].clan == id: _chests_of(k, x); players[x].clan = ""; _gone(x); _move(x, "")
	for x: String in m: if not k.had.has(x) and players.has(x): _chests_for(k, x); players[x].clan = id; _move(x, id); _forget(x, id)
	k.had = {}; for x: String in m: k.had[x] = true
	var l := str([k.g.asked.keys(), k.g.invited.keys()]); if l != k.lists: k.lists = l; _match(asked, k.g.asked, id); _match(called, k.g.invited, id)
	var by := {}; for x: String in k.g.invited: by[x] = str([k.g.invited[x].by_id, k.g.invited[x].by])
	for x: String in by: if k.by.get(x, by[x]) != by[x]: _mine(x)        # somebody else has invited them again
	k.by = by
## Every member may open the weekly chests, also somebody new. Each of them once a week, in whatever guild: so how many somebody has had goes with them.
func _chests_of(k: Clan, x: String) -> void:
	var n := int(k.g.chest.took.get(x, 0)); if n > 0: players[x].chests = {week = k.g.week, n = n}; players_dirty = true
func _chests_for(k: Clan, x: String) -> void:
	var h: Variant = players[x].get("chests"); if h is Dictionary and int(h.week) == k.g.week and int(h.n) > int(k.g.chest.took.get(x, 0)): k.g.chest.took[x] = int(h.n); k.dirty = true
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
	clans.erase(k.g.id); if owing and not _save_players(): return        # the file goes when what it owed is safe
	var f := "%s/clans/%s.json" % [folder, k.g.id]; for e in [".bak", ""]: if FileAccess.file_exists(f + e): DirAccess.remove_absolute(f + e)


# ---- rewards of a clan somebody has left, or was removed from. They stay with the player until their game says that it has them, in whatever clan they are then

func _owe(x: String, letters: Array) -> void:
	if not players.has(x): return
	var p: Dictionary = players[x]; var all: Array = p.get("mail", []); var there := {}; for m: Dictionary in all: there[int(m.roll)] = true
	all = all + _not_had(x, letters).filter(func(m: Dictionary) -> bool: return not there.has(int(m.roll)))
	p.mail = all.slice(-200); if all.is_empty(): p.erase("mail")
	players_dirty = true; owing = true
func _took(x: String, rolls: Variant) -> void:
	if not rolls is Array or rolls.is_empty(): return
	var got := {}; for r: Variant in rolls: got[int(GuildState._n(r, -1.0))] = true
	var p: Dictionary = players[x]; var k: Clan = clans.get(p.clan); var new_: Array = (p.get("mail", []) + (k.g.mail.get(x, []) if k else [])).map(func(m: Dictionary) -> int: return int(m.roll)).filter(func(r: int) -> bool: return got.has(r))
	if not new_.is_empty(): p.had = (p.get("had", []) + new_).slice(-HAD); players_dirty = true
	if not p.has("mail"): return
	players[x].mail = players[x].mail.filter(func(m: Dictionary) -> bool: return not got.has(int(m.roll))); players_dirty = true; if players[x].mail.is_empty(): players[x].erase("mail")
## Those of the letters that their game has not said yet it keeps.
func _not_had(x: String, letters: Array) -> Array:
	if letters.is_empty() or not players[x].has("had"): return letters
	var had := {}; for r: Variant in players[x].had: had[int(r)] = true
	return letters.filter(func(m: Dictionary) -> bool: return not had.has(int(m.roll)))
## Somebody has left a clan. A game from before 0.15 now forgets what it has taken and not yet said, and nobody knows whether that has reached it and was saved.
## So what was sent to it comes once more with its next clan, and after that never again. See README.md.
func _gone(x: String) -> void:
	var p: Dictionary = players[x]; var shown := {}; for r: Variant in p.get("shown", []): shown[int(r)] = true
	p.erase("shown"); if int(p.get("level", 1)) > 1 or not p.has("mail"): p.erase("again"); return
	var again := {}; for r: Variant in p.get("again", []): again[int(r)] = true
	var over: Array = p.mail.map(func(m: Dictionary) -> int: return int(m.roll)).filter(func(r: int) -> bool: return shown.has(r) and again.has(r)); if not over.is_empty(): p.had = (p.get("had", []) + over).slice(-HAD)
	p.mail = p.mail.filter(func(m: Dictionary) -> bool: return int(m.roll) not in over); p.again = p.mail.map(func(m: Dictionary) -> int: return int(m.roll)).filter(func(r: int) -> bool: return shown.has(r) or again.has(r))
	if p.mail.is_empty(): p.erase("mail")
	if p.again.is_empty(): p.erase("again")
	players_dirty = true; owing = true
## All that waits for a member: from this clan, and from one before.
func _mail(x: String, k: Clan) -> Array:
	var theirs: Array = _not_had(x, k.g.mail.get(x, [])); var own: Array = players[x].get("mail", []); if own.is_empty(): return theirs
	var had := {}; for m: Dictionary in theirs: had[int(m.roll)] = true
	return theirs + own.filter(func(m: Dictionary) -> bool: return not had.has(int(m.roll)))


## A game from before 0.15 does not know some of the reasons. It gets the nearest one it has words for.
func _known(c: Conn, why: String) -> String:
	if c.level > 1: return why
	return "closed" if why == "barred" else why if why not in ["muted", "silenced"] else "rank" if clans.has(c.clan) and not clans[c.clan].g.officer(c.who) else "busy"
## Why the server does not take this, whatever the clan would say.
func _not_now(c: Conn, op: String, a: Dictionary, t: float) -> String:
	var g: GuildState = clans[c.clan].g; if op == "edit" and c.level > 1 and a.has("name") and GuildState.clean(str(a.name)) != g.name and filter.has(GuildState.clean(str(a.name))): return "bad_name"
	if float(players[c.who].get("silent", 0.0)) <= t: return ""
	return "silenced" if op == "say" or (op == "edit" and ((a.has("name") and str(a.name) != g.name) or (a.has("about") and str(a.about) != g.about) or (a.has("notice") and str(a.notice) != str(g.notice.get("text", ""))))) else ""
func _act(c: Conn, m: Dictionary, t: float) -> void:
	var q := int(GuildState._n(m.get("q"))); var op := str(m.get("op", "")); var a: Dictionary = m.get("a") if m.get("a") is Dictionary else {}; var out := GuildState._no("not_member"); c.ack = maxi(c.ack, q); c.owes = true
	var no := _not_now(c, op, a, t) if c.clan != "" else ""; if op == "take": _took(c.who, a.get("rolls"))
	if op not in FROM_OUTSIDE: out = GuildState._no("unknown")
	elif no != "": out = GuildState._no(no)
	elif c.clan == "" and op == "take": out = {ok = true}
	elif c.clan != "":
		var k: Clan = clans[c.clan]; var line := _line(k, a.get("id")) if op == "unsay" else {}
		if op == "profile": var s := str(a.get("rid", "")); a = _who(c.who, a); a.rid = s
		# first cut to size, then the filter, and not for what will be refused anyway
		if op == "say" and a.get("text") is String: a.text = GuildState.plain(a.text, int(GuildState.num.text)); if k.g.not_say(c.who, t) == "": a.text = _clean(a.text)
		if op == "edit" and k.g.officer(c.who): for x: String in ["name", "about", "notice"]: if a.has(x): a[x] = _clean(GuildState.plain(str(a[x]), int(GuildState.num["name_length" if x == "name" else x])))
		if op == "progress" and int(GuildState._n(a.get("n"))) > 600: a.n = 600        # more than anybody does between two messages
		if op == "take" and not a.get("rolls") is Array: a.rolls = []
		if op == "accept" and players.get(str(a.get("who", "")), {}).get("clan", "") != "": k.g.asked.erase(str(a.who)); k.g.version += 1; out = GuildState._no("has_clan")
		else: out = k.g.act(c.who, op, a, t)
		if out.ok and not line.is_empty(): k.cut.append(line.merged({deleted = true})); if k.cut.size() > REPORT_LINES: k.cut.pop_front()
		_touched(k); if k.g.members.is_empty(): _end(k)
	_say(c, {t = "re", q = q, op = op, ok = out.ok, why = _known(c, out.get("why", ""))}); if c.level < 2 and out.get("why", "") in ["muted", "silenced"]: _say(c, {t = "told", what = op, ok = false, why = _known(c, out.why)})        # an older game shows only this
	_news(c)


## Each of these says "" or why not.
func _create(c: Conn, m: Dictionary, t: float) -> String:
	if c.clan != "": return "already"
	if float(players[c.who].get("silent", 0.0)) > t: return "silenced"
	if clans.size() >= 100000: return "busy"
	var p: Dictionary = players[c.who]; var g: GuildState
	if m.get("clan") is Dictionary:        # a clan from before it was online. It has one member, and a player can bring one
		if float(p.moved) > 0.0: return "moved"
		if JSON.stringify(m.clan).length() > MOST_MOVED: return "unknown"
		g = GuildState.from_dict(m.clan); if g == null or g.members.size() != 1 or not g.members.has(c.who): return "unknown"
		g.id = "%x%08x" % [int(t), g.rng.randi()]; g.asked.clear(); g.invited.clear(); g.answers.clear(); g.quiet.clear(); g.barred.clear(); if c.level > 1 and filter.has(g.name): return "bad_name"
		g.medals = [0, 0, 0]; g.best = 0; g.ranked_for = -1; g.chest.n = mini(int(g.chest.n), int(GuildState.num.chest[-1].need))        # its weekly chests stay, but nobody comes first with points the server has not seen
		var own := func(e: Dictionary) -> bool: return e.who == c.who or (e.who in ["", GuildState.CLAN] and e.what != GuildState.SAY)        # nobody can bring words of others
		g.chat = g.chat.filter(own); g.log_ = g.log_.filter(own)
		g.name = _clean(g.name); g.about = _clean(g.about); if not g.notice.is_empty(): g.notice.text = _clean(g.notice.text)
		for e: Dictionary in g.chat: e.text = _clean(e.text)
		p.moved = t; g.act(c.who, "profile", _who(c.who, m.get("profile")), t)
		for e: Dictionary in g.chat + g.log_: e.name = p.name if e.who == c.who else ""
		if not g.notice.is_empty(): g.notice.name = p.name
	else:
		if t - float(p.get("made", 0.0)) < 60.0: return "slow"
		if c.level > 1 and filter.has(GuildState.clean(str(m.get("name", "")))): return "bad_name"
		g = GuildState.found(c.who, _who(c.who, m.get("profile")), _clean(GuildState.clean(str(m.get("name", "")))), int(GuildState._n(m.get("colour"))), int(GuildState._n(m.get("crest"))), t); p.made = t
	while clans.has(g.id): g.id += "x"
	players_dirty = true; _take_in(g); return ""
func _outside(c: Conn, m: Dictionary, op: String, t: float) -> String:
	var id := str(m.get("id", "")); if not clans.has(id): return "not_there"
	if c.clan != "": return "already"
	if op == "ask" and asked.get(c.who, {}).size() >= 5: for x: String in asked[c.who].keys(): clans[x].g.tick(t); _touched(clans[x])        # old ones end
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


## Clans whose name contains the text, or without one those that take somebody and where somebody plays. Those that can be joined at once and were played in lately stand first.
func _find(c: Conn, text: String, t: float) -> void:
	var all := []; var ids := clans.keys(); var n := ids.size(); var from := randi() % maxi(1, n)
	for i in n:
		var k: Clan = clans[ids[(from + i) % n]]; if text != "" and not k.g.name.containsn(text): continue
		if text == "" and (k.g.entry == "closed" or k.g.members.size() >= k.g.room() or _ago(k, t) > QUIET_CLAN): continue
		all.append([_worth(k, t), k]); if all.size() >= 400: break
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0]); _say(c, {t = "found", text = text, all = all.slice(0, 30).map(func(q: Array) -> Dictionary: return _card(q[1], t, c.who))})
## The guilds of this week. The points are what fills the weekly chest: one for a finished task, three for a won raid. Tasks are as large as the guild that plays, so a small one can win.
var ranked := []; var ranked_at := -INF
static func _first(a: Dictionary, b: Dictionary) -> bool: return a.points > b.points if a.points != b.points else a.renown > b.renown if a.renown != b.renown else a.id < b.id
func _ranking(c: Conn, t: float) -> void:
	var w := GuildState.week_of(t)
	if t - ranked_at > 20.0 or t < ranked_at or GuildState.week_of(ranked_at) != w:
		ranked_at = t; ranked = clans.values().filter(func(k: Clan) -> bool: return k.g.week == w and int(k.g.chest.n) > 0).map(func(k: Clan) -> Dictionary: return {id = k.g.id, name = k.g.name, colour = k.g.colour, crest = k.g.crest, pattern = k.g.pattern, level = k.g.level(), members = k.g.members.size(), points = int(k.g.chest.n), renown = k.g.renown, medals = k.g.medals.duplicate()})
		ranked.sort_custom(_first)
		for i in ranked.size(): ranked[i].place = i + 1; ranked[i].erase("renown")
	var mine := ranked.filter(func(x: Dictionary) -> bool: return x.id == c.clan); _say(c, {t = "ranking", week = w, all = ranked.slice(0, 20), mine = mine[0] if not mine.is_empty() else {}, count = ranked.size(), last = _last(c.clan)})


# ---- the end of a week. league.json holds the final list of the last one, with who was in each guild that gets something. Only when it is on the disk are the rewards given.
# Each guild remembers for which week it had them, in the same file as the coins: so after a crash nobody gets them twice, and nobody goes without.

var league := {}                          # {week: up to which week it is settled, of: the week of the list, all: [{id, name, place, points, renown, who}]}
var league_at := -INF; var due := []      # when it may be tried again after a full disk, and the guilds that still get their reward
func _league() -> void:
	var d: Variant = _read(folder + "/league.json"); league = {week = GuildState.week_of(now()) - 1, of = -1, all = []}        # without the file it begins with this week
	if d is Dictionary and d.get("all") is Array and (d.get("week") is float or d.get("week") is int): league.week = int(d.week); league.of = int(GuildState._n(d.get("of"), -1.0)); league.all = d.all.filter(func(x: Variant) -> bool: return x is Dictionary and x.get("id") is String and x.get("who") is Array)
	else: _write(folder + "/league.json", league)
	due = league.all.duplicate(); _close_week(now()); _reward(now())
## The week is over, or was while the server was off: then the guilds still have the points they had when it stopped.
func _close_week(t: float) -> void:
	if league.is_empty(): _league(); return        # the first time round, right after the start
	var w := GuildState.week_of(t); if int(league.week) > w: league.week = w - 1        # the clock was far ahead and has been put right
	if int(league.week) >= w - 1 or absf(t - league_at) < 60.0: return
	var of := -1; for k: Clan in clans.values(): for q: Dictionary in _weeks(k): if int(q.week) < w and int(q.week) > int(league.week): of = maxi(of, int(q.week))
	var all := []; var in_ := {}
	for k: Clan in clans.values():
		for q: Dictionary in _weeks(k):
			if int(q.week) != of or of < 0: continue
			var who: Array = q.who.filter(func(x: String) -> bool: return not in_.has(x) and players.get(x, {}).get("clan", k.g.id) == k.g.id) if GuildState.rank_coins(1, int(q.n)) > 0 else []; for x: String in who: in_[x] = true        # nobody in two guilds
			all.append({id = k.g.id, name = k.g.name, points = int(q.n), renown = k.g.renown, who = who}); break
	all.sort_custom(_first); for i in all.size(): all[i].place = i + 1
	var d := {week = w - 1, of = of, all = all}; league_at = t; if not _write(folder + "/league.json", d): return        # tried again in a minute. Until then the guilds remember how their week ended
	league = d; league_at = -INF; due = all.duplicate(); ranked_at = -INF
## The points of a guild that have not been counted yet: of the week it is in, and of the one before if it is already in the next.
func _weeks(k: Clan) -> Array: return [{week = k.g.week, n = int(k.g.chest.n), who = k.g.members.keys()}, k.g.ended].filter(func(q: Dictionary) -> bool: return int(q.get("n", 0)) > 0)
## A hundred at a time, so that not all files are written in the same moment.
func _reward(t: float) -> void:
	for x: Dictionary in due.slice(0, 100): if clans.has(x.id): var k: Clan = clans[x.id]; if k.g.ranked_for != int(league.of): k.g.tick(t); k.g.ranked(int(league.of), int(x.place), int(x.points), x.who, t); _touched(k)
	due = due.slice(100)
## How the last week ended, for the page: the first three, and the guild of whoever asks. A guild that has another name now is shown with that.
func _last(id: String) -> Dictionary:
	if league.get("all", []).is_empty(): return {}
	var mine: Array = league.all.filter(func(x: Dictionary) -> bool: return x.id == id)
	return {week = league.of, all = league.all.slice(0, 3).map(func(x: Dictionary) -> Dictionary: var g: GuildState = clans[x.id].g if clans.has(x.id) else null; return {id = x.id, name = g.name if g else str(x.name), place = int(x.place), points = int(x.points), colour = g.colour if g else 0, crest = g.crest if g else 0, pattern = g.pattern if g else ""}), mine = {place = int(mine[0].place), points = int(mine[0].points), coins = GuildState.rank_coins(int(mine[0].place), int(mine[0].points))} if not mine.is_empty() else {}}
func _on(k: Clan) -> int: return k.g.members.keys().filter(func(x: String) -> bool: return here.has(x)).size()
## Seconds since somebody of the clan was there.
func _ago(k: Clan, t: float) -> float: return 0.0 if _on(k) > 0 else maxf(0.0, t - k.last)
func _worth(k: Clan, t: float) -> float:
	var ago := _ago(k, t); var g := k.g; return (-10000.0 if g.members.size() >= g.room() or g.entry == "closed" else 0.0) + (1500.0 if g.entry == "open" else 0.0) + (2600.0 if ago < 1.0 else 2000.0 if ago < 259200.0 else 1200.0 if ago < 604800.0 else 300.0 if ago < QUIET_CLAN else -3000.0) + g.members.size() * 10.0 + randf()
## For those who look for a clan. ago is rounded, so that it does not change all the time.
func _card(k: Clan, t: float, x := "") -> Dictionary:
	var ago := _ago(k, t); var out := {} if x == "" or not k.g.barred_(x, t) else {barred = ceilf((float(k.g.barred[x]) - t) / 600.0) * 600.0}        # so long they cannot come back
	return out.merged(GuildLink.card(k.g).merged({on = _on(k), ago = floorf(ago / 86400.0) * 86400.0 if ago >= 86400.0 else floorf(ago / 3600.0) * 3600.0}))
## Somebody who was banned leaves the clan, with what it owes them, and somebody else leads it. A clan of their own stays, but nobody can join it.
func put_out(x: String) -> void:
	for id: String in asked.get(x, {}).keys(): if clans.has(id): clans[id].g.act(x, "cancel", {}, now()); _touched(clans[id])
	var k: Clan = clans.get(players[x].clan); if k == null: return
	if k.g.members.size() > 1: k.g.act(x, "leave", {}, now())
	else: k.g.entry = "closed"; k.g.asked.clear(); k.g.invited.clear(); k.g.version += 1
	_touched(k)
func _mine(x: String) -> void:
	if not here.has(x): return
	var a := []; var b := []; for id: String in asked.get(x, {}): if clans.has(id): a.append(_card(clans[id], now()))
	for id: String in called.get(x, {}): if clans.has(id): var g: GuildState = clans[id].g; b.append(_card(clans[id], now()).merged({by = g.invited[x].by, by_id = g.invited[x].get("by_id", "")}))
	_say(here[x], {t = "mine", asked = a, called = b})


# ---- what a member gets: the parts of the clan that have changed since the last time, and their own mail. Nobody gets the mail or the answers of others

func _look(k: Clan) -> void:
	if k.stamp > 0 and k.at.get("version_") == k.g.version: return
	k.stamp += 1; k.at.version_ = k.g.version; var d := k.g.to_dict(); d.erase("mail"); d.erase("answers"); d.erase("version")
	for x: String in d: var s := JSON.stringify(d[x], "", true, true); if k.texts.get(x) != s: k.texts[x] = s; k.at[x] = k.stamp
func _news(c: Conn, all := false) -> void:
	if c.clan == "":
		if c.owes or all: c.owes = false; _say(c, {t = "none", ack = c.ack}); if c.level > 1: _say(c, {t = "owed", mail = players[c.who].get("mail", [])})
		return
	var k: Clan = clans.get(c.clan); if k == null: return
	_look(k); if all: c.sent = 0
	var letters := _mail(c.who, k); if c.level < 3: letters = letters.filter(func(m: Dictionary) -> bool: return m.what != "rank")        # a game from before 0.18 does not know it. The coins are there all the same
	var mail := JSON.stringify(letters, "", true, true); if c.sent == k.stamp and mail == c.mail and not c.owes: return
	var d := {}; var whole := c.sent == 0; var full := k.g.to_dict(); for x: String in k.texts: if int(k.at[x]) > c.sent: d[x] = full[x]
	if mail != c.mail or whole:
		d.mail = {c.who: letters}; if c.level < 2: players[c.who].shown = letters.map(func(m: Dictionary) -> int: return int(m.roll)); players_dirty = true
	c.sent = k.stamp; c.mail = mail; c.owes = false; _say(c, {t = "clan", whole = whole, ack = c.ack, now = now(), d = d})


# ---- reports. What stands in one comes from the server's own copy, never from the game that sends it

## One message, with an id from the game.
func _line(k: Clan, id: Variant) -> Dictionary:
	for e: Dictionary in k.g.chat + k.cut: if e.what == GuildState.SAY and int(e.id) == int(GuildState._n(id, -1.0)): return e
	return {}
static func _short(e: Dictionary) -> Dictionary: var out := {at = e.at, who = e.who, name = e.name, text = e.text}; return out.merged({deleted = true}) if e.get("deleted", false) else out
## kind is "line" (id is the number of a message in your clan), "player" (id is theirs) or "clan" (id is its own, or empty for yours).
func _report(c: Conn, m: Dictionary, t: float) -> String:
	var kind := str(m.get("kind", "")); var id := str(m.get("id", "")).left(64); var why := str(m.get("why", "")); if why not in REASONS or kind not in ["line", "player", "clan"]: return "unknown"
	var k: Clan = clans.get(c.clan); var line := {}; var who := ""
	match kind:
		"line": if k: line = _line(k, id.to_int() if id.is_valid_int() else -1); who = str(line.get("who", ""))
		"player":        # somebody you can know of: in your clan, in its chat, or who has invited you
			if k and (k.g.members.has(id) or k.g.asked.has(id) or (k.g.chat + k.cut).any(func(e: Dictionary) -> bool: return e.who == id)): who = id
			if who == "": for x: String in called.get(c.who, {}): if clans.has(x) and str(clans[x].g.invited.get(c.who, {}).get("by_id", "")) == id: who = id; k = clans[x]
		"clan": k = clans.get(id if id != "" else c.clan); if k: for x: String in k.g.members: if k.g.leads(x): who = x
	if k == null or who == "" or not players.has(who): return "not_there"
	if who == c.who: return "unknown"
	var key := "%s %s" % [kind, k.g.id + " " + str(int(line.id)) if kind == "line" else who if kind == "player" else k.g.id]; var p: Dictionary = players[c.who]; var day := floori(t / 86400.0); var told: Dictionary = p.get("told", {}); if int(told.get("day", -1)) != day: told = {day = day, all = []}
	if key in told.all: return "reported"
	if told.all.size() >= int(GuildState.num.reports): return "reports_full"
	var talk: Array = (k.g.chat + k.cut).filter(func(e: Dictionary) -> bool: return e.what == GuildState.SAY); talk.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.id) < int(b.id))
	var out := {at = floorf(t), kind = kind, why = why, by = c.who, by_name = p.name, who = who, name = players[who].name, clan = k.g.id, clan_name = k.g.name, about = k.g.about, notice = str(k.g.notice.get("text", "")), notice_by = str(k.g.notice.get("name", "")), chat = talk.slice(-REPORT_LINES).map(_short)}; if not line.is_empty(): out.line = _short(line)
	if not admin.keep(self, out): return "busy"
	told.all.append(key); p.told = told; players_dirty = true; return ""
