class_name OnlineGuild extends LocalGuild
## A clan on the server. What you do happens here at once and is sent on; then the server's copy takes over, and whatever it has not answered yet is done again on top of it.
## Each request has a number of its own, so that one that is sent twice counts once. Without a connection you see the last copy, and what you do in your town is kept for the clan.
## A clan from before it was online stays on this PC until you move it: move().

signal told(what: String, why: String)     # an answer that came later: to join, ask, cancel, refuse, invite and create. why is "" if it worked
signal refused(op: String, cost: float)    # the server did not take something you had paid for

const PING := 25.0
const SLOW := 20.0                         # the server answers every request. One that takes longer than this was lost on the way
const LATE := 8.0                          # so long an answer may take before a connection is taken for dead
const KEEP := 40                           # so many requests may wait. The server remembers as many answers

static var address := _address()
var key := ""; var remote := false         # whether the clan is the server's
var ws: WebSocketPeer; var there := false; var wait := 0.0; var tries := 0; var last := 0.0; var pinged := 0.0; var heard := 0.0; var offset := 0.0; var why := ""        # why: the server does not want us: "version", "banned", "key", "elsewhere"
var raw := {}; var waiting: Array = []     # what the server has said, and what it has not answered: {q, op, a, cost, sent}
var q := 0; var taken := {}                # the mail that is in your save already, by its roll
var done: Array = []                       # the last of it that the server has let go of: if it ever comes again, because the server lost a few seconds, it counts for nothing
var knows: Array = []                      # what this server can do, see can()
const LEVEL := 3                           # what this game understands: 2 is "owed" and "you", 3 the letter "rank"
const DONE := 100
const MANY := 600                          # so much of a task the server counts at once
var pass_ := ""        # in an account: what this device is logged in with. It takes the place of the key
var broken := false; var joined_by := ""; var joined_at := 0.0        # broken: something could not be sent
var kept_ := true; var keep: Callable      # whether the key is in the save, and what saves it
var profile := {}; var found := []; var found_for := "?"; var found_at := -1e9; var asked := []; var called := []; var joining := false


static func _address() -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--clan-server="): return a.trim_prefix("--clan-server=")
	for a in OS.get_cmdline_args(): if a.begins_with("res://dev/"): return ""        # tests and pictures never touch the real server
	return str(GuildState.data.get("server", ""))
func online() -> bool: return there
func can(what: String) -> bool: return what in knows if remote or what == "report" else super(what)
func now(t: float) -> float: return t + offset if remote else t
func can_move() -> bool: return there and has() and not remote
## Not without the server, or tasks would change here and not there.
func tick(t: float) -> void: if not remote: super(t)


# ---- in the save

func extra() -> Dictionary: return {key = key, remote = remote, waiting = waiting.map(func(w: Dictionary) -> Dictionary: return {q = w.q, op = w.op, a = w.a, cost = w.cost}), taken = taken.keys(), done = done, q = q}
func from_extra(d: Variant) -> void:
	if not d is Dictionary: return
	if d.get("key") is String: key = d.key
	remote = is_same(d.get("remote"), true); q = GuildState._whole(d.get("q")); if d.get("taken") is Array: for r: Variant in d.taken: taken[int(GuildState._n(r))] = true
	if d.get("done") is Array: done = d.done.slice(-DONE).map(func(r: Variant) -> int: return int(GuildState._n(r)))
	if d.get("waiting") is Array: for w: Variant in d.waiting: if w is Dictionary and w.get("a") is Dictionary and str(w.get("op")) in GuildState.OPS and waiting.size() < KEEP: waiting.append({q = GuildState._whole(w.get("q")), op = str(w.op), a = w.a, cost = maxf(0.0, GuildState._n(w.get("cost"))), sent = false, tried = true})
## The save is on the disk: what you were given is in it, and the server need not keep it.
func unsaid() -> Array: return taken.keys()
func saved(only: Variant = null) -> void:
	var all := taken.keys().filter(func(r: int) -> bool: return only == null or r in only); if all.is_empty(): return
	if there and not remote and "owed" in knows: _say({t = "took", rolls = all}); return        # from a clan you are no longer in
	if not remote or guild == null or waiting.any(func(w: Dictionary) -> bool: return w.op == "take"): return
	_put("take", {rolls = all}); flush(flushed)


# ---- the connection. Called every frame while you play

func poll(p: Callable) -> void:
	if address == "": return
	var t := Time.get_ticks_msec() / 1000.0
	if ws == null:
		if t < wait or why in ["version", "banned", "key", "elsewhere"]: return
		if key == "" and pass_ == "": key = Crypto.new().generate_random_bytes(24).hex_encode(); kept_ = false
		if not kept_ and keep.is_valid():        # the server learns this key now and will never take another one for you: first it has to be in the save
			if not keep.call(): wait = t + 10.0; return
		kept_ = true
		ws = WebSocketPeer.new(); ws.inbound_buffer_size = 1048576; ws.outbound_buffer_size = 524288; ws.max_queued_packets = 256; last = t; heard = t; profile = p.call(); if ws.connect_to_url(address, Roots.trust() if address.begins_with("wss:") else null) != OK: _lost(t); return
	ws.poll(); var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_CLOSED: _closed(ws.get_close_reason(), t); return
	if st != WebSocketPeer.STATE_OPEN:
		if t - last > 12.0: _lost(t)
		return
	if last > 0.0: last = 0.0; _say({t = "hello", v = 1, id = me, key = pass_ if pass_ != "" else key, profile = profile, level = LEVEL})
	while ws and ws.get_available_packet_count() > 0:
		heard = t; var b := ws.get_packet(); var s := b.get_string_from_utf8() if ws.was_string_packet() else b.decompress_dynamic(4194304, FileAccess.COMPRESSION_GZIP).get_string_from_utf8(); var d: Variant = JSON.parse_string(s); if d is Dictionary: _hear(d, t)
	if ws == null: return
	if t - heard > PING + LATE: _lost(t); return
	if t - pinged > PING: pinged = t; _say({t = "ping"})
	if there and t - flushed > 2.0: flush(t)
	if broken or waiting.any(func(w: Dictionary) -> bool: return w.sent and t - float(w.get("at", t)) > SLOW): _lost(t); return
	if joining and t - joined_at > SLOW: joining = false; told.emit(joined_by, "no_connection")
var flushed := 0.0
func _lost(t: float) -> void:
	if ws: ws.close(-1)
	ws = null; tries += 1; wait = t + minf(60.0, 2.0 * pow(1.8, mini(tries, 8))) * randf_range(0.7, 1.3); broken = false; for w: Dictionary in waiting: w.sent = false
	if joining: joining = false; told.emit(joined_by, "no_connection")
	if there: there = false; changed.emit()
## The server says why it ends a connection.
func _closed(reason: String, t: float) -> void:
	_lost(t); if not GuildState.data.why.has(reason): return
	if reason == "elsewhere" and pass_ != "": wait = t + 3.0; return        # the account decides which device plays, see Account
	why = reason; told.emit("bye", why); if why == "busy" or why == "too_fast": wait = t + 60.0
func close() -> void: if ws: flush(0.0); ws.poll(); ws.close(); ws.poll(); ws = null; there = false
func _say(d: Dictionary) -> void:
	var s := JSON.stringify(d, "", true, true)
	if s.length() < 4000: broken = ws.send_text(s) != OK or broken
	else: broken = ws.send(s.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP), WebSocketPeer.WRITE_MODE_BINARY) != OK or broken
func flush(t: float) -> void:
	flushed = t; if not there: return
	for w: Dictionary in waiting: if not w.sent: w.sent = true; w.tried = true; w.at = Time.get_ticks_msec() / 1000.0; _say({t = "act", q = w.q, op = w.op, a = w.a})


func _hear(d: Dictionary, t: float) -> void:
	match str(d.get("t", "")):
		"hi": there = true; tries = 0; why = ""; _clock(d); pinged = t; found_for = "?"; raw = {}; knows = d.can if d.get("can") is Array else []; if remote or str(d.get("clan", "")) != "": flush(t)
		"pong": _clock(d)
		"found": found_for = str(d.get("text", "")); found = d.all if d.get("all") is Array else []; found_at = t; changed.emit()
		"ranking": ranks = d if d.get("all") is Array else {}; changed.emit()
		"mine": asked = d.asked if d.get("asked") is Array else []; called = d.called if d.get("called") is Array else []; changed.emit()
		"told": joining = false; told.emit(str(d.get("what", "")), "" if d.get("ok") == true else str(d.get("why", "unknown")))
		"re": 
			if d.get("ok") != true and str(d.get("op")) in ["say", "edit"]: told.emit(str(d.op), str(d.get("why", "unknown")))        # here it looked as if it had worked
			_answered(int(GuildState._n(d.get("q"))), d.get("ok") == true)
		"you": silent = GuildState._n(d.get("silent")); seen_as = GuildState.clean(str(d.get("name", ""))); changed.emit()
		"owed": var all: Array = GuildState.letters_(d.get("mail")); _known(all); kept = all.filter(_new); changed.emit()
		"clan": _clock(d); _copy(d)
		"none":
			if not remote: return        # a clan on this PC is not the server's business
			for w: Dictionary in waiting: if w.cost > 0.0: refused.emit(w.op, w.cost)
			remote = false; found_at = -1e9; raw = {}; guild = null; waiting.clear(); changed.emit()        # taken stays: what waited for you there comes with "owed"
func _clock(d: Dictionary) -> void: offset = GuildState._n(d.get("now"), Time.get_unix_time_from_system() + offset) - Time.get_unix_time_from_system()
func _answered(n: int, ok: bool) -> void:
	for w: Dictionary in waiting: if int(w.q) == n: if not ok and w.cost > 0.0: refused.emit(w.op, w.cost)
	waiting = waiting.filter(func(w: Dictionary) -> bool: return int(w.q) != n)


## A newer copy, or the parts of it that have changed. Requests are answered in order, and each answer comes before the copy that contains it.
func _copy(d: Dictionary) -> void:
	if not d.get("d") is Dictionary or waiting.any(func(w: Dictionary) -> bool: return w.op == "leave"): return
	if d.get("whole") == true: raw = {}
	raw.merge(d.d, true); var g := GuildState.from_dict(raw); if g == null or not g.members.has(me): return
	var mail: Array = g.mail.get(me, []).duplicate(); _known(mail); kept = []
	g.version = maxi(g.version, guild.version if guild else 0) + 1; guild = g; remote = true; joining = false; var t := now(Time.get_unix_time_from_system())
	for w: Dictionary in waiting: if w.op != "take": g.act(me, w.op, w.a, t)
	_letters(mail); changed.emit()
## Only the server gives something away. What this copy believes to have won is not in your mail yet.
func _letters(mail: Array) -> void: if guild and guild.members.has(me): guild.mail[me] = mail.filter(_new)
func _new(m: Dictionary) -> bool: return not taken.has(int(m.roll)) and int(m.roll) not in done
## What the server still has. The rest of what you have taken is settled.
func _known(mail: Array) -> void:
	var known := {}; for m: Dictionary in mail: known[int(m.roll)] = true; if int(m.roll) in done: taken[int(m.roll)] = true        # say again that you have it
	for r: int in taken.keys(): if not known.has(r): taken.erase(r); done.append(r); if done.size() > DONE: done.pop_front()
func letters() -> Array:
	for m: Dictionary in kept: taken[int(m.roll)] = true
	return super()


# ---- what you ask

func _put(op: String, a: Dictionary) -> Dictionary: q += 1; var w := {q = q, op = op, a = a if a.has("rid") else once(a), cost = 0.0, sent = false}; waiting.append(w); return w
func send(op: String, a: Dictionary, t: float) -> Dictionary:
	if not remote: return super(op, a, t)
	if guild == null: return GuildState._no("not_member")
	var mail: Array = guild.mail.get(me, []).duplicate()        # a copy: what happens here must not add to it
	if op == "take": for m: Dictionary in mail: taken[int(m.roll)] = true
	if op == "take": guild.mail[me] = []; return {ok = true, mail = mail}
	if op == "progress":        # counted together, and sent every two seconds
		var old := waiting.filter(func(w: Dictionary) -> bool: return w.op == op and not w.get("tried", false) and w.a.kind == a.kind and int(w.a.n) + int(a.n) <= MANY); var out := guild.act(me, op, a, t); _letters(mail)        # one that may have reached the server stays as it was, or what is added would be lost
		if not out.ok: return out
		if old.is_empty() and waiting.size() >= KEEP: pass        # after hours without a connection: no task asks for more
		elif old.is_empty(): _put(op, a)
		else: old[0].a.n = int(old[0].a.n) + int(a.n)
		return out
	if op == "profile": waiting = waiting.filter(func(w: Dictionary) -> bool: return w.op != op or w.sent); guild.act(me, op, a, t); _letters(mail); _put(op, a); return {ok = true}
	if not there: return GuildState._no("no_connection")
	if waiting.size() >= KEEP: return GuildState._no("wait")
	a = once(a); if op == "leave": _put(op, a); flush(flushed); guild = null; changed.emit(); return {ok = true}
	var out := guild.act(me, op, a, t); _letters(mail); if out.ok: _put(op, a); flush(flushed); changed.emit()
	return out
## What the last request has cost you. You get it back if the server says no.
func paid(cost: float) -> void: if remote and not waiting.is_empty(): waiting[-1].cost = cost


func create(p: Dictionary, name_: String, colour: int, crest: int, t: float) -> Dictionary:
	if has(): return GuildState._no("already")
	if not there: return super(p, name_, colour, crest, t)
	return _later({t = "create", name = name_, colour = colour, crest = crest, profile = p})
## Take the clan that is on this PC to the server.
func move(p: Dictionary) -> Dictionary: return _later({t = "create", clan = guild.to_dict(), profile = p}) if can_move() else GuildState._no("no_connection")
## Asks the server, and says "wait": the answer comes with told, and a clan with changed.
func _later(d: Dictionary) -> Dictionary:
	if not there: return GuildState._no("no_connection")
	if joining: return GuildState._no("wait")
	joining = d.t in ["create", "join"]; if joining: joined_by = d.t; joined_at = Time.get_ticks_msec() / 1000.0
	q += 1; d.q = q; _say(d); return GuildState._no("wait")
func join(id: String, p: Dictionary, _t: float) -> Dictionary: return _later({t = "join", id = id, profile = p})
func ask(id: String, p: Dictionary, _t: float) -> Dictionary: return _later({t = "ask", id = id, profile = p})
func cancel(id: String, _t: float) -> Dictionary: return _later({t = "cancel", id = id})
func refuse(id: String, _t: float) -> Dictionary: return _later({t = "refuse", id = id})
func invite(name_: String, _t: float) -> Dictionary: return _later({t = "invite", name = name_}) if remote else GuildState._no("no_connection")
func report(kind: String, id: String, why_: String) -> Dictionary: return _later({t = "report", kind = kind, id = id, why = why_}) if can("report") else GuildState._no("offline")
var ranks := {}; var ranks_at := -INF
func ranking() -> Dictionary:
	var t := Time.get_ticks_msec() / 1000.0; if there and t - ranks_at > 30.0: ranks_at = t; _say({t = "ranking"})
	return ranks
func search(text: String) -> Array:
	var t := Time.get_ticks_msec() / 1000.0; if there and (text != found_for or t - found_at > 15.0): found_for = text; found_at = t; _say({t = "find", text = text})
	return found
func requests() -> Array: return asked
func invitations() -> Array: return called
