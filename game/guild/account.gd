class_name Account extends Node
## Your account: logged in on this device or not, the connection for it, and the characters in it. Nobody needs one; without it the characters stay on this device.
## With one, every character has a copy here, in a folder of its own, and one on the server. The copy here is the one you play, also without a connection. Each state the server has gets a number (rev).
## game.sync says what the copy here goes back to: rev, whether you have done something since (dirty), and the marks of the last save and the last one that was sent.

signal changed                             # logged in or out, connected or not, or other characters on this device
signal called(what: String, with: Dictionary)        # for the game that is running: "hand" and "taken" (another device), "newer" (load again), "choose" (played on two devices), "gone", "old_game", "out"

const FREE: Array[String] = ["signup", "login", "token", "recover"]
const EVERY := 45.0                        # so often what you have done is sent
const IDLE := 600.0                        # and so often what the town has earned by itself
const LATE := 20.0

static var one: Account
static var settings := {}                  # of this device: they do not travel

var plain := ""; var user := ""; var shown := ""; var token := ""        # plain: where the characters without an account are. shown: the name as you wrote it
var ws: WebSocketPeer; var linked := false; var chars: Array = [null, null, null]; var answers := {}; var asked := {}; var number := 0; var asking := 0; var wait := 0.0; var tries := 0; var born := 0.0; var heard := 0.0; var pinged := 0.0; var asked_in := false; var ended := ""
var game: Game; var slot := -1; var holding := false; var opening := false; var fetching := false
var sent: Array = []; var put_at := -1e9; var sent_at := 0.0; var refused := 0        # what the server has not answered yet: {mark, acted, taken}


static func begin(n: Node, path: String) -> void:
	if one or OnlineGuild.address == "": return
	one = Account.new(); one.name = "Account"; one.plain = path; var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(one._file())) if FileAccess.file_exists(one._file()) else null
	if d is Dictionary and Login.name_wrong(str(d.get("name", ""))) == "" and str(d.get("token", "")).length() == 64: one.shown = d.name; one.user = one.shown.to_lower(); one.token = d.token; DirAccess.make_dir_recursive_absolute(one.home().get_base_dir())
	n.get_tree().root.add_child.call_deferred(one)
func _stem() -> String: var f := plain.get_file().trim_suffix(".json"); return plain.get_base_dir().path_join("account" if f == "save" else f + "_account")
func _file() -> String: return _stem() + ".json"
## Where the characters are now.
func home() -> String: return plain if user == "" else "%s_%s/save.json" % [_stem(), user]
func path(i: int) -> String: return Game.slot_path(home(), i)
static func owns(p: String) -> bool: return one != null and one.user != "" and p.begins_with(one.home().get_base_dir() + "/")
static func now() -> float: return Time.get_ticks_msec() / 1000.0


# ---- the connection

func _process(_d: float) -> void: poll()
func poll() -> void:
	var t := now()
	if ws == null:
		if t < wait or user == "" and asking == 0: return
		ws = WebSocketPeer.new(); ws.inbound_buffer_size = 1048576; ws.outbound_buffer_size = 1048576; born = t; heard = t; pinged = t; asked_in = false; ended = ""
		if ws.connect_to_url(OnlineGuild.address, Roots.trust() if OnlineGuild.address.begins_with("wss:") else null) != OK: _lost()
		return
	ws.poll(); var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_CLOSED: ended = ws.get_close_reason(); _lost(); return
	if st != WebSocketPeer.STATE_OPEN:
		if t - born > 12.0: _lost()
		return
	if user != "" and not asked_in and not linked: asked_in = true; _say({op = "token", name = user, token = token})
	while ws and ws.get_available_packet_count() > 0:
		heard = t; var b := ws.get_packet(); var s := b.get_string_from_utf8() if ws.was_string_packet() else b.decompress_dynamic(4194304, FileAccess.COMPRESSION_GZIP).get_string_from_utf8(); var d: Variant = JSON.parse_string(s); if d is Dictionary and d.get("t") == "acc": _hear(d)
	if ws == null: return
	if t - heard > OnlineGuild.PING + OnlineGuild.LATE or not sent.is_empty() and t - sent_at > LATE: _lost(); return
	if linked and t - pinged > OnlineGuild.PING: pinged = t; ws.send_text("{\"t\":\"ping\"}")
	if user == "" and asking == 0: ws.close(); ws = null
func _say(d: Dictionary) -> void:
	d.t = "acc"; var s := JSON.stringify(d, "", true, true); var e := ws.send_text(s) if s.length() < 4000 else ws.send(s.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP), WebSocketPeer.WRITE_MODE_BINARY)
	if e != OK: _lost()
func _lost() -> void:
	if ws: ws.close(-1)
	ws = null; tries += 1; wait = now() + minf(60.0, 2.0 * pow(1.8, mini(tries, 8))) * randf_range(0.7, 1.3); sent.clear(); holding = false; opening = false; if linked: linked = false; changed.emit()
## At once, after the phone was asleep: the old connection may be dead without knowing it.
func fresh() -> void: if user != "": _lost(); wait = 0.0; tries = 0
func _ready_for(op: String) -> bool: return ws != null and ws.get_ready_state() == WebSocketPeer.STATE_OPEN and (linked or op in FREE)
## Sends a request and waits for the answer, with ok, and why if it is no.
func ask(op: String, d := {}, seconds := 12.0) -> Dictionary:
	var end := now() + seconds; asking += 1; number += 1; var q := number; answers.erase(op); asked[op] = {q = q, slot = d.get("slot", -1)}; if ws == null: wait = 0.0
	while not _ready_for(op) and now() < end and not (ws == null and tries > 1 and wait > now() + 1.0): await get_tree().process_frame
	if _ready_for(op):
		_say(d.merged({op = op, q = q})); while not answers.has(op) and ws and now() < end: await get_tree().process_frame
	asking -= 1; var out: Dictionary = answers.get(op, {ok = false, why = "old_server" if ended == "unknown" else "no_connection"}); answers.erase(op); return out


func _hear(d: Dictionary) -> void:
	var ok: bool = d.get("ok") == true
	match str(d.get("op", "")):
		"token":
			if ok: linked = true; tries = 0; _know(d); changed.emit(); _linked()
			elif d.get("why") == "out": _forget()
			else: _lost()
		"out": _forget()
		"hand": if holding: called.emit("hand", {})
		"taken": holding = false; sent.clear(); if game: called.emit("taken", {})
		"put": _put_done(d, ok)
		"": pass
		_:        # only what was asked last: an answer that comes too late belongs to another question, and maybe to another character. A server before 0.18 says no number
			var w: Dictionary = asked.get(d.op, {}); if not w.is_empty() and int(GuildState._n(d.get("q"), w.q)) == w.q and (not d.has("slot") or int(GuildState._n(d.slot, -1.0)) == int(GuildState._n(w.slot, -1.0))): answers[d.op] = d
func _know(d: Dictionary) -> void: if d.get("chars") is Array: chars = d.chars.slice(0, 3).map(func(c: Variant) -> Variant: return {id = str(c.get("id", "")), rev = int(GuildState._n(c.get("rev")))} if c is Dictionary else null); chars.resize(3)
func _linked() -> void:
	if game: _again()
	else: fetch()


# ---- in and out

## op: signup, login or recover. The answer has ok; after signup and recover also spare, the code for a forgotten password.
func enter(op: String, name_: String, pass_: String, code := "") -> Dictionary:
	name_ = name_.strip_edges(); var th := Thread.new(); th.start(Login.sealed.bind(name_, pass_)); while th.is_alive(): await get_tree().process_frame
	tries = 0; var r := await ask(op, {name = name_, word = th.wait_to_finish(), code = code}); if not r.ok: return r
	shown = str(r.name); user = shown.to_lower(); token = str(r.token); linked = true; tries = 0; _know(r); DirAccess.make_dir_recursive_absolute(home().get_base_dir())
	if not _put_file(_file(), JSON.stringify({name = shown, token = token})): r.why = "disk"        # it works until the game is closed
	changed.emit(); return r
func new_pass(old: String, pass_: String) -> Dictionary:
	var th := Thread.new(); th.start(func() -> Array: return [Login.sealed(user, old), Login.sealed(user, pass_)]); while th.is_alive(): await get_tree().process_frame
	var p: Array = th.wait_to_finish(); return await ask("password", {old = p[0], word = p[1]})
func unmake(pass_: String) -> Dictionary:
	var th := Thread.new(); th.start(Login.sealed.bind(user, pass_)); while th.is_alive(): await get_tree().process_frame
	var r := await ask("unmake", {word = th.wait_to_finish()}); if r.ok: _forget(true)
	return r
func logout() -> void:
	if linked: await ask("logout", {}, 5.0)
	_forget()
## What the server has as well is taken off this device. What it does not have yet stays, for the next time you log in here.
func _forget(all := false) -> void:
	if user == "": return
	for i in 3: var l := local(i); if not l.is_empty() and (all or not l.dirty and l.rev > 0): _clear(i)
	if FileAccess.file_exists(_file()): DirAccess.remove_absolute(_file())
	user = ""; shown = ""; token = ""; linked = false; holding = false; sent.clear(); chars = [null, null, null]; if ws: ws.close(); ws = null
	changed.emit(); if game: called.emit("out", {})


# ---- the copies on this device

static func _put_file(p: String, text: String) -> bool:
	var f := FileAccess.open(p + ".tmp", FileAccess.WRITE); if f == null: return false
	f.store_string(text); f.close(); return FileAccess.get_file_as_string(p + ".tmp") == text and DirAccess.rename_absolute(p + ".tmp", p) == OK
static func _read(p: String) -> Dictionary: var f := Game._files(p); return Game._read_file(f[0]) if not f.is_empty() else {}
func _clear(i: int) -> void: for e in ["", ".bak"]: if FileAccess.file_exists(path(i) + e): DirAccess.remove_absolute(path(i) + e)
static func _id(d: Dictionary) -> String: var g: Variant = d.play.get("guild") if d.get("play") is Dictionary else null; return str(g.get("me", "")) if g is Dictionary else ""
## {} if there is nothing.
func local(i: int) -> Dictionary: var d := _read(path(i)); return {} if d.is_empty() else {id = _id(d)}.merged(Game.sync_of(d.get("sync")))
## What came from the server, with the settings of this device.
func _write(i: int, r: Dictionary) -> bool:
	var d: Variant = JSON.parse_string(str(r.get("data", ""))); if not d is Dictionary or not d.get("rules") is Dictionary: return false
	if not settings.is_empty(): d.settings = settings
	d.sync = {rev = int(r.rev), dirty = false, mark = "", sent = ""}; var bak := path(i) + ".bak"; if not _put_file(path(i), JSON.stringify(d, "", true, true)): return false
	if FileAccess.file_exists(bak): DirAccess.remove_absolute(bak)        # it may be somebody else
	return true
func _set_rev(i: int, rev: int) -> void:
	if game and slot == i: game.sync.rev = rev; return
	var d := _read(path(i)); if not d.is_empty(): d.sync = Game.sync_of(d.get("sync")).merged({rev = rev}, true); _put_file(path(i), JSON.stringify(d, "", true, true))
## Brings the copies here up to date, except those you have played on without a connection: that is settled when you open them.
func fetch() -> void:
	if not linked or fetching or game: return
	fetching = true; changed.emit()
	for i in 3:
		var l := local(i); var c: Variant = chars[i]
		if c == null:
			if l.is_empty(): continue
			if l.rev > 0 and l.dirty and not _aside(i): continue
			if l.rev > 0: _clear(i)        # deleted on another device. What was done here since then is kept as a file
			else: await add(i, path(i))
			continue
		if not l.is_empty() and l.id == c.id and l.rev >= c.rev: continue
		if not l.is_empty() and l.id != c.id and (l.dirty or l.rev == 0) and not _aside(i): continue        # one made or played here without a connection, while another took its place
		var r := await ask("get", {slot = i}); if not r.ok or game or r.get("id") != c.id: continue
		if not l.is_empty() and l.id == c.id and (_newer(r) or _undone(r, l)): continue        # settled when you open it
		if l.is_empty() or l.id != c.id or not l.dirty or r.get("marks") is Array and l.mark in r.marks: _write(i, r)        # what you have done here without a connection stays
	fetching = false; changed.emit()
## Kept beside the others, never thrown away.
func _aside(i: int, text := "") -> bool:
	var from := Game._files(path(i)); if text == "" and from.is_empty(): return true
	var at := int(Time.get_unix_time_from_system()); while FileAccess.file_exists("%s/other_%d.json" % [home().get_base_dir(), at]): at += 1
	var to := "%s/other_%d.json" % [home().get_base_dir(), at]
	return _put_file(to, text if text != "" else FileAccess.get_file_as_string(from[0]))
static func _newer(r: Dictionary) -> bool: return Updater.newer(str(r.get("ver", "")), Updater.now_())
## The server had to go back to an older save, and what this device has is one of those it lost.
static func _undone(r: Dictionary, l: Dictionary) -> bool: var g: Variant = r.get("gap"); return g is Array and g.size() == 2 and l.rev > GuildState._n(g[0]) and l.rev < GuildState._n(g[1])


## A character of this device goes into the account, at place i.
func add(i: int, from: String) -> Dictionary:
	var d := _read(from); if d.is_empty(): return {ok = false, why = "unknown"}
	var g: Dictionary = d.play.guild if d.get("play") is Dictionary and d.play.get("guild") is Dictionary else {}; var key := str(g.link.get("key", "")) if g.get("link") is Dictionary else ""
	var data := JSON.stringify(Game.travels(d), "", true, true); var r := await ask("add", {slot = i, id = _id(d), key = key, data = data, ver = Updater.now_()}); if not r.ok: return r
	chars[i] = {id = r.id, rev = int(r.rev)}; if not _write(i, {data = data, rev = r.rev}): return {ok = false, why = "disk"}
	if from != path(i): for e in ["", ".bak"]: if FileAccess.file_exists(from + e): DirAccess.rename_absolute(from + e, from + e + ".moved")
	return r
## id: the character you see there. If it is another one by now, nothing is deleted.
func drop(i: int, id := "") -> Dictionary:
	var r := await ask("drop", {slot = i, id = id}); if r.ok: chars[i] = null
	elif r.why in ["changed", "no_character"]: fresh()        # and get the list again
	return r


# ---- playing

## Asks for a character before you play it. how: "ok", "newer" (there is a newer copy on this device now), "choose" (played here and elsewhere), "offline", or what went wrong.
func open(i: int) -> Dictionary:
	opening = true; var l := local(i); if game and slot == i: l = {id = l.get("id", "")}.merged(game.sync)
	var r := await ask("open", {slot = i, have = l.get("rev", -1)}); opening = false
	if not r.ok: return {how = "offline" if r.why == "no_connection" else r.why}
	if _newer(r): _say({op = "left", slot = i}); return {how = "old_game"}
	var marks: Array = r.marks if r.get("marks") is Array else []; holding = true; slot = i; put_at = now() if not game else put_at; var out := {how = "ok", r = r}
	if l.is_empty() or l.get("id") != r.id: out.how = "newer" if _write(i, r) else "disk"
	elif int(r.rev) == l.rev: pass
	elif str(r.get("data", "")) == "": _set_rev(i, int(r.rev))        # the server has lost it: this is the only one
	elif not marks.is_empty() and (marks[-1] == l.mark or marks[-1] in (l.sent as String).split(",")): _set_rev(i, int(r.rev))        # it came from here, and only the answer was lost
	elif _undone(r, l): out.how = "choose"
	elif not l.dirty or l.mark in marks: out.how = "newer" if _write(i, r) else "disk"
	else: out.how = "choose"
	return out
## You have chosen which of the two goes on. The other one is kept as a file.
func choose(i: int, r: Dictionary, here: bool) -> bool:
	if not (_aside(i, str(r.data)) if here else _aside(i)): return false        # nothing is replaced that could not be kept
	if here: _set_rev(i, int(r.rev)); return true
	return _write(i, r)
func play(g: Game, i: int) -> void:
	game = g; sent.clear(); if slot != i: holding = false
	slot = i; _arm(); if linked and not holding: _again()
## Its clan knows this character by the account now.
func _arm() -> void:
	var l := (game.feature("guild") as Guild).link; if l is OnlineGuild and game.sync.rev > 0 and l.pass_ != token: l.pass_ = token; l.why = ""; l.wait = 0.0
func _again() -> void:
	if opening or game == null: return
	var g := game
	if g.sync.rev == 0:        # made without a connection
		opening = true; g.save(); var a := await add(slot, path(slot)); opening = false; if game != g: return
		if not a.ok:
			if a.why not in ["no_connection", "busy"]: called.emit(a.why, {})
			return
		g.sync.rev = int(a.rev); _arm()
	var r := await open(slot); if game != g: return
	if r.how == "ok": _arm()
	if r.how in ["ok", "offline"]: return
	called.emit("gone" if r.how == "no_character" else r.how, r.get("r", {}))
## After every save.
func push(at_once := false) -> void:
	if game == null or not linked or not holding: return
	var t := now(); var s := game.sync; var l: GuildLink = (game.feature("guild") as Guild).link; var got: Array = l.unsaid(); if not at_once and got.is_empty() and t - put_at < (EVERY if s.dirty else IDLE): return
	put_at = t; sent_at = t; s.sent = ",".join((s.sent as String).split(",", false).slice(-3) + PackedStringArray([s.mark])); var base: int = s.rev + sent.size(); sent.append({acted = game.acted, taken = got}); _say({op = "put", slot = slot, base = base, data = JSON.stringify(Game.travels(game.state()), "", true, true), ver = Updater.now_(), mark = s.mark})
func _put_done(d: Dictionary, ok: bool) -> void:
	if sent.is_empty(): return
	var w: Dictionary = sent.pop_front(); sent_at = now(); if game == null: return        # put away meanwhile: its marks say that this has arrived
	if ok:
		refused = 0; game.sync.rev = int(d.rev); if w.acted == game.acted: game.sync.dirty = false
		(game.feature("guild") as Guild).link.saved(w.taken); return
	sent.clear(); if d.get("why") in ["behind", "elsewhere", "no_character"]: holding = false; _again(); return
	refused += 1; if refused == 3: called.emit("unsent", {})        # it is safe here, but the other devices do not get it
## Send the last state and let go: the game is closed, or another device wants to go on.
func leave(seconds := 1.5) -> void:
	if game and linked and holding: push(true); if ws: _say({op = "left", slot = slot})
	holding = false; var end := now() + seconds
	while ws and now() < end and (not sent.is_empty() or ws.get_current_outbound_buffered_amount() > 0): poll(); OS.delay_msec(5)
