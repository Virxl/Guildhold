extends RefCounted
## Accounts: a name, a password and up to three characters, which are the same on every device somebody logs in on. Nobody needs one to play.
## A character is on one device at a time. open() asks the device that has it to save and let go, and then gives the newest save to the one that asked.
## accounts.json has the accounts, saves/<account>_<slot>.json a character. Of passwords, devices and recovery codes there are only hashes.
## Every message is {t = "acc", op = ...}; the answer has the same op, ok, and why if it did not work. "hand", "taken" and "out" come without being asked for.

const SLOTS := 3
const MOST_SAVE := 300000                  # letters in a saved character. The largest so far has 60,000
const MARKS := 40
const HAND := 4.0                          # so long the other device has to save and let go
const DEVICES := 10
const ROUNDS := 5000
const TRIES := 5                           # wrong passwords, and then one every WAIT seconds
const WAIT := 30.0
const PER_SECOND := 20.0                   # logins, all together: each one takes the server a moment
const COST := {"put": 4.0, "add": 4.0, "get": 2.0, "open": 2.0}        # what has to do with files counts as so many messages more, see ClanServer.Conn.room
const SPACE := 2147483648                  # with less than this left on the disk nobody new comes in
const FREE: Array[String] = ["signup", "login", "token", "recover"]        # before you are logged in

var s: ClanServer; var folder := ""; var all := {}        # name in small letters: {name, salt, hash, spare, made, seen, chars = [id or "", ...], devices = {hash of its token: when}}
var holds := {}; var wants := {}           # player id: the connection that plays it, and {c, slot, have, until} of the one that waits for it
var tries := {}; var dirty := false; var least := SPACE; var room := PER_SECOND; var filled := 0.0


func start(s_: ClanServer) -> bool:
	s = s_; folder = s.folder + "/saves"; DirAccess.make_dir_recursive_absolute(folder); var f := s.folder + "/accounts.json"; var d: Variant = ClanServer._read(f)
	if d is Dictionary: all = d
	elif FileAccess.file_exists(f) or FileAccess.file_exists(f + ".bak"): push_error("accounts.json cannot be read. Not starting, so that nothing is lost."); return false
	for u: String in all: for id: String in all[u].chars:
		if id == "": continue
		if not s.players.has(id): s.players[id] = s.somebody(s.now())
		if s.players[id].get("account", "") != u: s.players[id].account = u; s.players[id].key = ""; s.players_dirty = true        # it stopped between the two files
	return true
func save() -> bool: dirty = dirty and not ClanServer._write(s.folder + "/accounts.json", all); return not dirty
func _now() -> bool: dirty = true; return save()
func _file(u: String, i: int) -> String: return "%s/%s_%d.json" % [folder, u, i]
func _saved(u: String, i: int) -> Dictionary: var d: Variant = ClanServer._read(_file(u, i)); return d if d is Dictionary else {}
## If the file is gone the device that has the character brings it back with its next save. Its number is then higher than any there has been.
func _rev(u: String, i: int) -> int: return int(_saved(u, i).get("rev", all[u].made))
func _full() -> bool: var d := DirAccess.open(folder); return d != null and d.get_space_left() < least
func _list(u: String) -> Array: return range(SLOTS).map(func(i: int) -> Variant: return {id = all[u].chars[i], rev = _rev(u, i)} if all[u].chars[i] != "" else null)
static func _hash(token: String) -> String: return token.sha256_text()


# ---- the messages

func hear(c: ClanServer.Conn, m: Dictionary, t: float) -> void:
	var op := str(m.get("op", "")); var out: Variant = "unknown"
	if op in FREE:
		if c.user != "" or c.who != "": s._drop(c, "unknown"); return
		out = call("do_" + op, c, m, t) if _may(t) else "busy"
	elif c.user == "": s._drop(c, "unknown"); return
	elif COST.has(op) and c.room < COST[op]: s._drop(c, "too_fast"); return
	elif op in ["open", "get", "put", "left", "add", "drop", "logout", "others", "password", "unmake"]: out = call("do_" + op, c, m, t)
	c.room -= COST.get(op, 0.0); if out == null: return        # the answer comes later
	s._say(c, {t = "acc", op = op, ok = true}.merged(out, true) if out is Dictionary else {t = "acc", op = op, ok = false, why = out, slot = m.get("slot", -1)})
func _may(t: float) -> bool: room = minf(PER_SECOND, room + maxf(0.0, t - filled) * PER_SECOND) - 1.0; filled = t; return room >= 0.0 or _back()
func _back() -> bool: room += 1.0; return false
func _slot(c: ClanServer.Conn, m: Dictionary, full := true) -> int:
	var i := int(GuildState._n(m.get("slot"), -1.0)); return i if i >= 0 and i < SLOTS and (all[c.user].chars[i] != "") == full else -1


# ---- who you are

func _text(m: Dictionary, k: String) -> String: return str(m.get(k, "")) if m.get(k) is String else ""
func _seal(pass_: String, salt: String) -> String: return Login.stretch(pass_.to_utf8_buffer(), salt.to_utf8_buffer(), ROUNDS)
func _sealed_ok(p: String) -> bool: return p.length() == 64 and p.is_valid_hex_number()
func _set_pass(a: Dictionary, p: String) -> void: a.salt = Crypto.new().generate_random_bytes(16).hex_encode(); a.hash = _seal(p, a.salt)
func _same(a: String, b: String) -> bool: return Crypto.new().constant_time_compare(a.to_utf8_buffer(), b.to_utf8_buffer())
## "" if it is right. Somebody who guesses has to wait, also for a name that does not exist: nobody finds out that way which names there are.
func _check(u: String, right: Callable, t: float) -> String:
	var had: Array = tries.get(u, [0, 0.0]); if t < had[1]: return "wait"
	if right.call(): tries.erase(u); return ""
	tries[u] = [had[0] + 1, t + (WAIT if had[0] + 1 >= TRIES else 0.0), t]; return "wrong"
func _pass_ok(u: String, p: String) -> bool: var a: Dictionary = all.get(u, {}); return _same(_seal(p, a.get("salt", "nobody")), a.get("hash", "0".repeat(64)))
## This connection belongs to the account now, and the device can come back with its token.
func _enter(c: ClanServer.Conn, u: String, t: float) -> Dictionary:
	var token := Crypto.new().generate_random_bytes(32).hex_encode(); var a: Dictionary = all[u]; a.devices[_hash(token)] = t; a.seen = t
	while a.devices.size() > DEVICES: var old: String = a.devices.keys().reduce(func(x: String, y: String) -> String: return x if a.devices[x] <= a.devices[y] else y); a.devices.erase(old); _out(u, old)
	c.user = u; c.token = _hash(token); return {name = a.name, token = token, chars = _list(u)}
func do_signup(c: ClanServer.Conn, m: Dictionary, t: float) -> Variant:
	var n := _text(m, "name"); var u := n.to_lower(); var p := _text(m, "word"); if Login.name_wrong(n) != "": return Login.name_wrong(n)
	if not _sealed_ok(p): return "unknown"
	if all.has(u): return "name_taken"
	if _full() or not s.fresh(t): return "busy"
	var spare := Login.code(); var a := {name = n, salt = "", hash = "", spare = _hash(Login.plain(spare)), made = t, seen = t, chars = ["", "", ""], devices = {}}; _set_pass(a, p); all[u] = a
	var out := _enter(c, u, t); if _now(): return out.merged({spare = spare})
	all.erase(u); c.user = ""; return "busy"
func do_login(c: ClanServer.Conn, m: Dictionary, t: float) -> Variant:
	var u := _text(m, "name").to_lower(); var p := _text(m, "word"); if Login.name_wrong(u) != "" or not _sealed_ok(p): return "wrong"
	var no := _check(u, _pass_ok.bind(u, p), t); if no != "": return no
	var out := _enter(c, u, t); _now(); return out
func do_token(c: ClanServer.Conn, m: Dictionary, t: float) -> Variant:
	var u := _text(m, "name").to_lower(); var h := _hash(_text(m, "token")); if not all.has(u) or not all[u].devices.has(h): return "out"
	c.user = u; c.token = h; all[u].devices[h] = t; all[u].seen = t; dirty = true; return {name = all[u].name, chars = _list(u)}
func do_recover(c: ClanServer.Conn, m: Dictionary, t: float) -> Variant:
	var u := _text(m, "name").to_lower(); var p := _text(m, "word"); if Login.name_wrong(u) != "" or not _sealed_ok(p): return "wrong_code"
	var no := _check(u, func() -> bool: return _same(_hash(Login.plain(_text(m, "code"))), all.get(u, {}).get("spare", "0".repeat(64))), t); if no != "": return "wrong_code" if no == "wrong" else no
	var a: Dictionary = all[u]; for d: String in a.devices.keys(): a.devices.erase(d); _out(u, d)
	var spare := Login.code(); a.spare = _hash(Login.plain(spare)); _set_pass(a, p); var out := _enter(c, u, t); _now(); return out.merged({spare = spare})
func do_password(c: ClanServer.Conn, m: Dictionary, t: float) -> Variant:
	var p := _text(m, "word"); if not _sealed_ok(p): return "unknown"
	var no := _check(c.user, _pass_ok.bind(c.user, _text(m, "old")), t); if no != "": return no
	_set_pass(all[c.user], p); do_others(c, m, t); return {}
func do_logout(c: ClanServer.Conn, _m: Dictionary, _t: float) -> Variant: all[c.user].devices.erase(c.token); _now(); gone(c); c.user = ""; return {}
func do_others(c: ClanServer.Conn, _m: Dictionary, _t: float) -> Variant:
	for d: String in all[c.user].devices.keys(): if d != c.token: all[c.user].devices.erase(d); _out(c.user, d)
	_now(); return {}
## The account and everything in it. The characters leave their clans.
func do_unmake(c: ClanServer.Conn, m: Dictionary, t: float) -> Variant:
	var u := c.user; var no := _check(u, _pass_ok.bind(u, _text(m, "word")), t); if no != "": return no
	for i in SLOTS:
		if all[u].chars[i] != "": _end(u, i, t)
		for e in ["", ".bak", ".gone"]: if FileAccess.file_exists(_file(u, i) + e): DirAccess.remove_absolute(_file(u, i) + e)
	var was: Array = all[u].devices.keys(); all.erase(u); _now(); c.user = ""; for d: String in was: _out(u, d)
	return {}
## A device that is no longer logged in.
func _out(u: String, h: String) -> void:
	for c: ClanServer.Conn in s.conns.duplicate(): if c.user == u and c.token == h: s._say(c, {t = "acc", op = "out"}); gone(c); c.user = ""
	for id: String in (all[u].chars if all.has(u) else []): if id != "" and s.here.has(id) and s.here[id].token == h: s._drop(s.here[id], "elsewhere")
## Whether this key, the token of a device, may play this character in its clan. Not while it is played on another device.
func may(id: String, key: String) -> String:
	var u: String = s.players[id].account; if not all.has(u) or not all[u].devices.has(_hash(key)): return "key"
	return "elsewhere" if holds.has(id) and holds[id].token != _hash(key) else ""


# ---- the characters

func do_get(c: ClanServer.Conn, m: Dictionary, _t: float) -> Variant:
	var i := _slot(c, m); if i < 0: return "no_character"
	var d := _saved(c.user, i); return {slot = i, id = all[c.user].chars[i], rev = _rev(c.user, i), data = d.get("data", ""), ver = d.get("ver", ""), marks = d.get("marks", [])}
func do_open(c: ClanServer.Conn, m: Dictionary, t: float) -> Variant:
	var i := _slot(c, m); if i < 0: return "no_character"
	var id: String = all[c.user].chars[i]; var by: ClanServer.Conn = holds.get(id); var have := int(GuildState._n(m.get("have"), -1.0))
	if by == null or by == c: return _give(c, i, have)
	wants[id] = {c = c, slot = i, have = have, until = t + HAND}; s._say(by, {t = "acc", op = "hand", slot = i}); return null
func _give(c: ClanServer.Conn, i: int, have: int) -> Dictionary:
	var id: String = all[c.user].chars[i]; holds[id] = c; var d := _saved(c.user, i); var out := {slot = i, id = id, rev = _rev(c.user, i), ver = d.get("ver", ""), marks = d.get("marks", [])}; if out.rev != have: out.data = d.get("data", "")
	if s.here.has(id) and s.here[id].token != c.token: s._drop(s.here[id], "elsewhere")
	return out
## The newest state of a character. Only from the device that plays it, and only on top of what it has seen: nothing is ever written over what another device has done.
func do_put(c: ClanServer.Conn, m: Dictionary, t: float) -> Variant:
	var i := _slot(c, m); if i < 0: return "no_character"
	if holds.get(all[c.user].chars[i]) != c: return "elsewhere"
	var no := _save_wrong(m); if no != "": return no
	var rev := _rev(c.user, i); if int(GuildState._n(m.get("base"), -1.0)) != rev: return "behind"
	return {slot = i, rev = rev + 1, n = m.get("n", 0)} if _keep(c.user, i, rev + 1, m, t) else "busy"
func _save_wrong(m: Dictionary) -> String:
	var d := _text(m, "data"); if d.length() > MOST_SAVE: return "too_large"
	var j := JSON.new(); return "" if j.parse(d) == OK and j.data is Dictionary and j.data.get("rules") is Dictionary else "unknown"
## marks: which saves have arrived, so that a device knows its own again.
func _keep(u: String, i: int, rev: int, m: Dictionary, t: float) -> bool:
	var marks: Array = _saved(u, i).get("marks", []) if rev > 1 else []; if _text(m, "mark") != "": marks.append(_text(m, "mark").left(40))
	return ClanServer._write(_file(u, i), {rev = rev, at = t, ver = _text(m, "ver").left(20), marks = marks.slice(-MARKS), data = m.data})
func do_left(c: ClanServer.Conn, m: Dictionary, _t: float) -> Variant:
	var i := _slot(c, m); if i < 0: return "no_character"
	var id: String = all[c.user].chars[i]; if holds.get(id) == c: _let_go(id)
	return {slot = i}
func _let_go(id: String) -> void:
	holds.erase(id); if not wants.has(id): return
	var w: Dictionary = wants[id]; wants.erase(id); if s.conns.has(w.c) and w.c.user != "": s._say(w.c, {t = "acc", op = "open", ok = true}.merged(_give(w.c, w.slot, w.have)))
## A character comes into the account. If the server knows it, whoever brings it has to have its key. From then on the account is the key.
func do_add(c: ClanServer.Conn, m: Dictionary, t: float) -> Variant:
	var i := _slot(c, m, false); if i < 0: return "slot"
	var id := _text(m, "id"); var key := _text(m, "key"); if not ClanServer.id_ok(id): return "unknown"
	var no := _save_wrong(m); if no != "": return no
	if s.players.has(id):
		if s.players[id].get("account", "") != "" or s.players[id].key != key.sha256_text(): return "not_yours"
	else:
		if not s.fresh(t): return "busy"
		s.players[id] = s.somebody(t)
	if _full() or not _keep(c.user, i, 1, m, t): return "busy"
	if s.here.has(id): s._drop(s.here[id], "elsewhere")
	all[c.user].chars[i] = id; if not _now(): all[c.user].chars[i] = ""; return "busy"
	s.players[id].account = c.user; s.players[id].key = ""; s.players_dirty = true; s._save_players(); return {slot = i, rev = 1, id = id}
func do_drop(c: ClanServer.Conn, m: Dictionary, t: float) -> Variant:
	var i := _slot(c, m); if i < 0: return "no_character"
	_end(c.user, i, t); _now(); return {slot = i}
func _end(u: String, i: int, t: float) -> void:
	var id: String = all[u].chars[i]; var by: ClanServer.Conn = holds.get(id); if by: s._say(by, {t = "acc", op = "taken", slot = i})
	holds.erase(id); wants.erase(id); all[u].chars[i] = ""; if s.here.has(id): s._drop(s.here[id], "key")
	if FileAccess.file_exists(_file(u, i)): DirAccess.rename_absolute(_file(u, i), _file(u, i) + ".gone")        # set aside until the next one is deleted, in case it was a mistake
	if FileAccess.file_exists(_file(u, i) + ".bak"): DirAccess.remove_absolute(_file(u, i) + ".bak")
	if not s.players.has(id): return
	if s.clans.has(s.players[id].clan): var k: ClanServer.Clan = s.clans[s.players[id].clan]; k.g.act(id, "leave", {}, t); s._touched(k); if k.g.members.is_empty(): s._end(k)
	s.players[id].erase("account"); s.players[id].key = "-"; s.players_dirty = true        # no key has this hash: nobody is this player again


# ---- time

func gone(c: ClanServer.Conn) -> void:
	for id: String in wants.keys(): if wants[id].c == c: wants.erase(id)
	for id: String in holds.keys(): if holds[id] == c: _let_go(id)
func tick(t: float) -> void:
	for id: String in wants.keys():
		if t < wants[id].until: continue
		var by: ClanServer.Conn = holds.get(id); if by: s._say(by, {t = "acc", op = "taken", slot = wants[id].slot})
		_let_go(id)        # it did not answer: a phone that sleeps, or a computer that hangs
	for u: String in tries.keys(): if t - float(tries[u][2]) > 900.0 or t < float(tries[u][2]): tries.erase(u)
