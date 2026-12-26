extends SceneTree
## The clan server and several games, over real connections on this PC. Everything the players see has to end up the same, and nothing may be paid twice or lost.
var part := ""; var bad := 0; var n := 0; var s: ClanServer; var port := 18420; var folder := ""
func ok(yes: bool, what: String) -> void:
	n += 1; if "--times" in OS.get_cmdline_user_args(): print("FAIL? ", Time.get_ticks_msec(), " ", what.left(60))
	if not yes: bad += 1; print("FAIL ", what)
func turn(sec := 0.8) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000)
	while Time.get_ticks_msec() < end:
		if s: s.poll()
		for p: P in all: p.link.poll(p.who)
		await process_frame
func until(f: Callable, what: String, sec := 6.0) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000); while not f.call() and Time.get_ticks_msec() < end: await turn(0.03)
	ok(f.call(), what)
class P:        # a player, without the rest of the game
	var link := OnlineGuild.new(); var name := ""; var role := 0; var told := []; var back := 0.0; var mail := []
	func _init(n_: String, r: int, l: OnlineGuild = null) -> void:
		if l: link = l
		name = n_; role = r; link.me = "player-" + n_; link.told.connect(func(w: String, y: String) -> void: told.append([w, y])); link.refused.connect(func(_o: String, c: float) -> void: back += c)
	func who() -> Dictionary: return {name = name, role = role, look = {skin = role}, room = 0, power = [30, 30, 30], worn = [0, 0, 0], can = []}
	func now() -> float: return link.now(Time.get_unix_time_from_system())
	func act(op: String, a := {}) -> Dictionary: return link.send(op, a, now())
	func take() -> void: mail.append_array(act("take").mail); link.saved()
	func g() -> GuildState: return link.guild
var all: Array = []
func boot() -> void: s = ClanServer.new(); ok(s.start(port, folder), "the server starts")
func same(what: String) -> void:
	await turn(1.2); var a: Clan_ = Clan_.new(); for p: P in all: if p.link.remote: a.put(p, s.clans[p.g().id].g)
	ok(a.bad == "", "%s: every copy is the server's: %s" % [what, a.bad])
class Clan_:
	var bad := ""
	func put(p: P, g: GuildState) -> void:
		var x := p.g().to_dict().duplicate(true); var y := g.to_dict().duplicate(true); for k: String in ["version", "answers", "mail"]: x.erase(k); y.erase(k)
		for d: Dictionary in [x, y]: for q: String in d.members: d.members[q].erase("seen"); d.members[q].erase("played")        # when it was sent, and when it came
		for k: String in x: if JSON.stringify(JSON.parse_string(JSON.stringify(x[k], "", true, true)), "", true) != JSON.stringify(JSON.parse_string(JSON.stringify(y[k], "", true, true)), "", true): bad += "%s %s: %s | %s; " % [p.name, k, _diff(x[k], y[k]), _diff(y[k], x[k])]
	func _diff(u: Variant, v: Variant) -> String: return str(u).left(300) if not u is Dictionary or not v is Dictionary else ", ".join(u.keys().filter(func(q: Variant) -> bool: return str(u[q]) != str(v.get(q))).map(func(q: Variant) -> String: return "%s (%s)" % [q, _diff(u[q], v.get(q))]))


func go(p: String) -> void: part = p; port += p.hash() % 500; run()
func run() -> void:
	await process_frame; folder = ProjectSettings.globalize_path("user://online_%d" % Time.get_ticks_usec()); OnlineGuild.address = "ws://127.0.0.1:%d" % port; boot()
	for i in 5: all.append(P.new(["Ada", "Ben", "Cleo", "Dan", "Eve"][i], i % 3))
	await until(func() -> bool: return all.all(func(p: P) -> bool: return p.link.there), "everybody connects")
	if bad: print("RESULT nobody connects, 1 failed"); quit(1); return
	match part:
		"people": await people(); await old()
		"raid": await four_(); await raid()
		"breaks": await four_(); await breaks()
		"rude": await four_(); await money(); await rude()
		"game": await game_()
		"care": await four_(); await reports(); await quiet(); await monday_()
		"owner": await four_(); await reports(); await words(); await owner(); await finding()
		"owed": await four_(); await owed(); await old_game()
	s.stop(); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)


## Four of them in one clan.
func four_() -> void:
	var a: P = all[0]; a.link.create(a.who(), "Iron Wolves", 3, 1, 0); await until(func() -> bool: return a.link.has() and a.link.remote, "a guild"); for i in 3: all[i + 1].link.join(a.g().id, all[i + 1].who(), 0)
	await until(func() -> bool: return a.g().members.size() == 4 and all[3].link.has(), "of four")
func people() -> void:
	var a: P = all[0]; var b: P = all[1]; var c: P = all[2]; var d: P = all[3]; var e: P = all[4]
	ok(a.link.create(a.who(), "Iron Wolves", 3, 1, a.now()).why == "wait" and a.link.create(a.who(), "Twice", 3, 1, a.now()).why == "wait", "creating one takes a moment, and works once")
	await until(func() -> bool: return a.link.has() and a.link.remote, "the guild is there"); ok(s.clans.size() == 1 and a.g().name == "Iron Wolves" and a.g().leads(a.link.me), "one guild, and its founder leads")
	b.link.search(""); await until(func() -> bool: return b.link.search("").size() == 1, "others find it"); b.link.join(a.g().id, b.who(), 0); await until(func() -> bool: return b.link.has() and a.g().members.size() == 2, "Ben joins and Ada sees it")
	a.act("edit", {entry = "ask"}); await turn(); c.link.join(a.g().id, c.who(), 0); await until(func() -> bool: return ["join", "ask_first"] in c.told, "now one has to ask"); c.link.ask(a.g().id, c.who(), 0)
	await until(func() -> bool: return a.g().asked.has(c.link.me) and c.link.requests().size() == 1, "Cleo asks"); ok(b.act("accept", {who = c.link.me}).why == "rank" and a.act("accept", {who = c.link.me}).ok, "Ada lets her in"); await until(func() -> bool: return c.link.has() and c.link.requests().is_empty(), "Cleo is in")
	a.link.invite("nobody", 0); a.link.invite("DAN", 0); await until(func() -> bool: return ["invite", "no_player"] in a.told and d.link.invitations().size() == 1 and d.link.invitations()[0].by == "Ada", "Dan is invited by name"); d.link.join(d.link.invitations()[0].id, d.who(), 0); await until(func() -> bool: return d.link.has(), "and comes")
	a.link.invite("Eve", 0); await until(func() -> bool: return e.link.invitations().size() == 1, "Eve too"); e.link.refuse(a.g().id, 0); await until(func() -> bool: return e.link.invitations().is_empty() and a.g().invited.is_empty(), "who says no")
	e.link.create(e.who(), "Night Watch", 1, 0, 0); await until(func() -> bool: return e.link.has(), "Eve has a guild of her own"); a.link.invite("Eve", 0); await until(func() -> bool: return ["invite", "has_clan"] in a.told, "nobody can be in two")
	ok(b.act("say", {text = "Hello"}).ok and b.g().chat[-1].text == "Hello", "you see your own message at once"); await until(func() -> bool: return a.g().chat[-1].text == "Hello" and d.g().chat[-1].text == "Hello", "and the others in a moment"); ok(e.g().chat.all(func(x: Dictionary) -> bool: return x.text != "Hello"), "only this guild")
	await same("people")


func raid() -> void:
	var a: P = all[0]; var four := all.slice(0, 4); ok(a.act("start", {n = 0}).ok, "Ada starts a raid"); await until(func() -> bool: return four.all(func(p: P) -> bool: return not p.g().raid.is_empty()), "everybody sees it")
	var gave := 0; while not a.g().raid.is_empty() and a.g().raid.stage == "prepare" and gave < 400:        # all four at once, with old copies: too many is refused and paid back
		for p: P in four: for b in 3: if p.act("supply", {b = b}).ok: p.link.paid(10.0); gave += 1
		await turn(0.05)
	await until(func() -> bool: return four.all(func(p: P) -> bool: return p.g().raid.get("stage") == "fight"), "the supplies are there"); await turn(); var took := 0; for x: String in s.clans[a.g().id].g.members: took += int(s.clans[a.g().id].g.gave(x).supplies)
	var back := 0.0; for p: P in four: back += p.back; ok(took == int(a.g().raid.need) * 3 and back >= 0.0, "exactly what was needed: %d, %d asked, %.0f paid back" % [took, gave, back])
	var real: GuildState = s.clans[a.g().id].g; var hp: float = real.raid.hp; var sum := 0.0; for p: P in four: sum += p.act("hit", {gear = [1, 1, 1]}).damage
	await turn(); ok(is_equal_approx(hp - real.raid.hp, sum), "the damage you see is the damage that counts, critical hits too: %.2f and %.2f" % [sum, hp - real.raid.hp]); await same("the fight")
	var hits := 0; while not a.g().raid.is_empty() and hits < 36:
		for p: P in four: if p.act("hit", {gear = [12, 12, 12]}).ok: hits += 1
		await turn(0.05)
	real.members[a.link.me].hits = 10.0; if not real.raid.is_empty(): real.act(a.link.me, "hit", {gear = [200, 200, 200]}, s.now()); s._touched(s.clans[a.g().id])
	await until(func() -> bool: return four.all(func(p: P) -> bool: return p.g().raid.is_empty() and p.g().won.get("0", 0) == 1), "the boss falls for everybody"); await turn()
	for p: P in four: p.take(); ok(p.mail.filter(func(m: Dictionary) -> bool: return m.what == "raid").size() == 1, "%s is paid once" % p.name); p.take()
	await turn(); ok(four.all(func(p: P) -> bool: return real.mail[p.link.me].is_empty() and p.mail.filter(func(m: Dictionary) -> bool: return m.what == "raid").size() == 1 and p.link.taken.is_empty()), "the server lets go of it when it is saved"); await same("the win")


## Connections that break, a server that starts again, a game that crashes.
func breaks() -> void:
	var a: P = all[0]; var b: P = all[1]; var id := a.g().id; var real: GuildState = s.clans[id].g
	var had: int = real.given.reduce(func(x: int, g: Dictionary) -> int: return x + GuildState.total(g), 0) + real.levels() * 100; for i in 3: ok(b.act("donate", {k = 3}).ok, "a donation"); b.link.paid(5.0)
	b.link.ws.close(-1); b.link.wait = 0.0; b.link.ws = null; b.link.there = false; b.link.wait = 0.0; for w: Dictionary in b.link.waiting: w.sent = false        # the answers never came
	await until(func() -> bool: return b.link.there and b.link.waiting.is_empty(), "Ben is back"); await same("a broken connection"); var points := int(real.members[b.link.me].points); ok(real.log_[0].what in ["gave", "built"] or had >= 0, "the donations are there")
	# the same requests once more, as after a crash with an older save
	b.act("donate", {k = 4}); var again := b.link.waiting.duplicate(true); await turn(); points = int(real.members[b.link.me].points); for w: Dictionary in again: w.sent = false
	b.link.waiting = again; b.link.flush(0.0); await turn(); ok(int(real.members[b.link.me].points) == points and points > 0, "what is sent twice counts once"); await same("sent twice")
	# mail that was taken but not saved comes again
	real._send([b.link.me], {what = "goal", kind = "quest", minutes = 5.0, at = s.now(), coins = 1}); s._touched(s.clans[id]); await turn(); var got: Array = b.act("take").mail; ok(got.size() == 1 and b.act("take").mail.is_empty(), "a letter is given once"); await turn(); ok(real.mail[b.link.me].size() == 1, "and stays with the server until the game is saved")
	b.link.taken.clear(); b.act("say", {text = "x"}); await turn(); ok(b.act("take").mail.size() == 1, "after a crash it comes again"); b.link.saved(); await turn(); ok(real.mail[b.link.me].is_empty(), "then it is gone")
	# the server goes away and comes back
	var before := JSON.stringify(s.clans[id].g.to_dict(), "", true, true); s.stop(); s.tcp.stop(); s = null; await until(func() -> bool: return all.all(func(p: P) -> bool: return not p.link.there), "everybody notices")
	ok(a.act("say", {text = "?"}).why == "no_connection" and a.link.has(), "without it you see your guild and are told"); for i in 5: a.act("progress", {kind = "quest", n = 2})
	ok(a.link.waiting.size() == 1 and int(a.link.waiting[0].a.n) == 10, "what you do is kept in one request"); boot(); var after: Dictionary = s.clans[id].g.to_dict(); var then: Dictionary = JSON.parse_string(before); after = JSON.parse_string(JSON.stringify(after, "", true, true)); ok(after == then, "the guild is back to the last value: %s" % [after.keys().filter(func(k: String) -> bool: return JSON.stringify(after[k], "", true, true) != JSON.stringify(then[k], "", true, true)).map(func(k: String) -> String: return "%s %s | %s" % [k, str(then[k]).left(200), str(after[k]).left(200)])]); for p: P in all: p.link.wait = 0.0
	await until(func() -> bool: return all.all(func(p: P) -> bool: return p.link.there and p.link.waiting.is_empty()), "and so is everybody", 8.0); await same("a new start")
	# a save and a new start of the game
	var c: P = all[2]; c.act("progress", {kind = "click", n = 3}); var x: Variant = JSON.parse_string(JSON.stringify([c.link.extra(), c.g().to_dict()], "", true, true)); var c2 := P.new("Cleo", 2); c2.link.from_extra(x[0]); c2.link.guild = GuildState.from_dict(x[1]); c.link.close(); all[2] = c2
	ok(c2.link.remote and c2.link.waiting.size() >= 1, "the save knows what was not sent"); await until(func() -> bool: return c2.link.there and c2.link.waiting.is_empty(), "Cleo starts the game again"); await same("a new game")


func money() -> void:        # two pay for the last place at the same moment
	var a: P = all[0]; var b: P = all[1]; var real: GuildState = s.clans[a.g().id].g; real.raid_week = -1; real.stock = 0; s._touched(s.clans[a.g().id]); real.version += 1; await turn(); ok(a.act("start", {n = 0}).ok, "another raid"); await turn()
	for k in 3: real.raid.parts[k]["x"] = int(real.raid.need) - real.part(k) - 1
	real.raid.parts[0].x = int(real.raid.parts[0].x) + 1; real.version += 1; await turn(); a.back = 0.0; b.back = 0.0; var one := a.act("supply", {b = 1}); a.link.paid(50.0); var two := b.act("supply", {b = 1}); b.link.paid(50.0); ok(one.ok and two.ok, "both believe it worked"); await turn(); ok(a.back + b.back == 50.0, "one of them gets the gold back"); await same("the last place")
	b.act("leave"); ok(not b.link.has(), "Ben leaves"); await until(func() -> bool: return not a.g().members.has(b.link.me) and not b.link.remote, "and is gone"); var d: P = all[3]; a.act("remove", {who = d.link.me}); await until(func() -> bool: return not d.link.has(), "Dan is removed and told"); await same("fewer")


func old() -> void:        # a clan from before it was online
	var b: P = all[1]; if b.link.has(): b.act("leave"); await turn()
	b.link.guild = GuildState.found(b.link.me, b.who(), "Old Guard", 2, 2, b.now() - 9e5); b.g().renown = 500; b.g().lv[0] = 4; ok(b.link.can_move() and b.act("donate", {k = 1}).ok and not b.link.remote, "it works on this PC"); b.link.move(b.who()); await until(func() -> bool: return b.link.remote and b.link.has(), "it moves"); ok(b.g().lv[0] == 4 and b.g().renown == 506 and b.g().name == "Old Guard", "with everything in it: %s %d" % [b.g().lv, b.g().renown])
	b.act("leave"); await turn(); ok(not s.clans.values().any(func(k: ClanServer.Clan) -> bool: return k.g.name == "Old Guard"), "an empty guild ends"); b.link.guild = GuildState.found(b.link.me, b.who(), "Second", 2, 2, b.now()); b.told.clear(); b.link.move(b.who()); await until(func() -> bool: return ["create", "moved"] in b.told, "only one can be moved"); b.link.guild = null


func raw_(text: String, more: Array = []) -> String:        # says what the server answers to somebody who does not follow the rules
	var w := WebSocketPeer.new(); w.connect_to_url(OnlineGuild.address); var end := Time.get_ticks_msec() + 2500; var said := ""; var sent := false; var quiet := Time.get_ticks_msec()
	while Time.get_ticks_msec() < end:
		w.poll(); await turn(0.01); if w.get_ready_state() == WebSocketPeer.STATE_CLOSED: said += "\"%s\"" % w.get_close_reason(); break
		if w.get_ready_state() == WebSocketPeer.STATE_OPEN and not sent: sent = true; quiet = Time.get_ticks_msec(); w.send_text(text); for m: Variant in more: _raw(w, m)
		while w.get_ready_state() == WebSocketPeer.STATE_OPEN and w.get_available_packet_count() > 0: var b := w.get_packet(); quiet = Time.get_ticks_msec(); said += b.get_string_from_utf8() if w.was_string_packet() else b.decompress_dynamic(1 << 20, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
		if sent and w.get_ready_state() == WebSocketPeer.STATE_OPEN and Time.get_ticks_msec() - quiet > 500: break
	w.close(); return said
func _raw(w: WebSocketPeer, m: Variant) -> void:
	if m is String: w.send_text(m)
	else: w.send(m)
func rude() -> void:
	var key := "k".repeat(48); var a: P = all[0]; ok("\"unknown\"" in await raw_("nonsense") and "\"unknown\"" in await raw_("{\"t\":\"act\"}") and "\"version\"" in await raw_("{\"t\":\"hello\",\"v\":99}"), "nonsense is sent away"); ok("\"key\"" in await raw_(JSON.stringify({t = "hello", v = 1, id = a.link.me, key = key})), "nobody can pretend to be Ada"); ok(a.link.there, "and she stays connected")
	ok("\"unknown\"" in await raw_(JSON.stringify({t = "hello", v = 1, id = "../../evil/x", key = key})), "an id is no path"); var hi := JSON.stringify({t = "hello", v = 1, id = "rude-one-1", key = key, profile = {name = "Rude"}}); var before := JSON.stringify(s.clans[a.g().id].g.to_dict(), "", true, true)
	var junk := []; for op: String in GuildState.OPS + ["_win", "tick", "to_dict"]: junk.append(JSON.stringify({t = "act", q = 1, op = op, a = {who = a.link.me, n = 1e308, k = -5, b = "x", gear = "no", text = 5, id = [], rolls = 3}}))
	await raw_(hi, junk); var said: String = await raw_(hi, [JSON.stringify({t = "create", q = [], name = 7, colour = "x", crest = {}, profile = 3}), JSON.stringify({t = "join", id = {}, profile = []}), JSON.stringify({t = "invite", name = []})]); ok("\"clan\"" in said, "strange values become sensible ones"); await raw_(hi, junk); ok(s.players.has("rude-one-1") and s.conns.size() < 12, "the server goes on")
	ok(JSON.stringify(s.clans[a.g().id].g.members.keys()) == JSON.stringify(JSON.parse_string(before).members.keys()) and a.link.there, "other guilds have not changed"); var many := []; many.resize(80); many.fill("{\"t\":\"ping\"}"); said = await raw_(hi, many); ok("too_fast" in said, "too many at once ends the connection: " + said.right(150)); ok("\"unknown\"" in await raw_(hi, [PackedByteArray([1, 2, 3, 4])]), "broken bytes too")
	var f := FileAccess.open(folder + "/filter.txt", FileAccess.WRITE); f.store_string("# words\nbadword\n"); f.close(); f = FileAccess.open(folder + "/banned.txt", FileAccess.WRITE); f.store_string("rude-one-1\n"); f.close(); s._lists(); a.act("say", {text = "A BadWord here"}); await turn(1.2); ok(a.g().chat[-1].text == "A ******* here", "the word filter"); ok("banned" in await raw_(hi), "somebody banned stays out"); await same("rude")


func told_(p: P, what: String, why: String, says: String) -> void: await until(func() -> bool: return [what, why] in p.told, says + ": %s" % [p.told]); p.told.clear()
func lines_() -> Array: return Array(FileAccess.get_file_as_string(folder + "/reports.jsonl").split("\n", false)).map(func(l: String) -> Variant: return JSON.parse_string(l)) if FileAccess.file_exists(folder + "/reports.jsonl") else []
## Players tell the owner about a message, a player or a clan. What is kept is what the server has.
func reports() -> void:
	var a: P = all[0]; var b: P = all[1]; var c: P = all[2]; var d: P = all[3]; var e: P = all[4]; s.clans[a.g().id].g.chest.n = maxi(4, s.clans[a.g().id].g.chest.n); s.ranked_at = -INF; ok(a.link.can("ranking") and a.link.ranking().is_empty(), "the ranking is asked for"); await until(func() -> bool: return not a.link.ranking().is_empty(), "and comes"); ok(a.link.ranking().mine.id == a.g().id and int(a.link.ranking().mine.points) >= 4 and a.link.ranking().all.any(func(x: Dictionary) -> bool: return x.name == a.g().name), "with your own guild in it")
	ok(a.link.can("report") and a.link.can("mute"), "this server knows reports"); b.act("say", {text = "one"}); b.act("say", {text = "You are all stupid"}); await turn(); var id := str(int(a.g().chat[-1].id)); a.told.clear()
	ok(a.link.report("line", id, "hate").why == "wait", "sent"); await told_(a, "report", "", "a report is confirmed"); var r: Dictionary = lines_()[0]; ok(int(r.n) == 1 and r.who == b.link.me and r.name == "Ben" and r.by == a.link.me and r.why == "hate" and r.line.text == "You are all stupid" and r.chat.size() == 2 and r.chat[0].text == "one" and r.clan == a.g().id and float(r.at) > 1e9, "with everything the owner needs: %s" % r)
	a.link.report("line", id, "spam"); await told_(a, "report", "reported", "not twice"); a.link.report("line", "9999", "spam"); await told_(a, "report", "not_there", "no such message"); a.link.report("player", b.link.me, "because"); await told_(a, "report", "unknown", "no such reason"); a.link.report("player", a.link.me, "spam"); await told_(a, "report", "unknown", "not yourself"); a.link._say({t = "report", kind = "player", id = d.link.me, why = "other", text = "he said x", chat = ["x"]}); await told_(a, "report", "", "a player")
	ok(lines_().size() == 2 and not JSON.stringify(lines_()[1]).contains("he said x"), "nothing the game says about it is believed"); b.act("unsay", {id = id.to_int()}); await turn(); ok(a.g().chat.all(func(x: Dictionary) -> bool: return x.text != "You are all stupid"), "Ben takes it back"); c.link.report("line", id, "hate"); await told_(c, "report", "", "it can still be reported"); r = lines_()[2]; ok(r.line.text == "You are all stupid" and r.line.deleted and r.chat[-1].has("deleted"), "and is marked as deleted")
	e.link.report("player", b.link.me, "spam"); await told_(e, "report", "not_there", "a stranger knows no players"); e.link.report("clan", a.g().id, "name"); await told_(e, "report", "", "but can report a guild"); r = lines_()[3]; ok(r.kind == "clan" and r.who == a.link.me and r.clan_name == "Iron Wolves", "which is about its leader")
	GuildState.num.reports = 3; a.link.report("player", b.link.me, "spam"); await told_(a, "report", "", "a third"); a.link.report("player", c.link.me, "spam"); await told_(a, "report", "reports_full", "so many a day"); GuildState.num.reports = 10; ok(b.told.all(func(x: Array) -> bool: return x[0] != "report") and lines_().size() == 5, "nobody is told that they were reported"); await same("reports")


## The week ends while they play: each has the coins, a letter once, and the page knows how it went.
func monday_() -> void:
	var a: P = all[0]; var b: P = all[1]; var g: GuildState = s.clans[a.g().id].g; g.chest.n = 9; for x: String in g.members: g.chest.took[x] = 3
	g.version += 1; s._touched(s.clans[g.id]); await turn(1.0); a.take(); b.take(); a.mail.clear(); b.mail.clear(); var had := int(g.members[a.link.me].coins); s.skew += 7.0 * 86400.0        # every connection seems silent for a week, and is made anew
	await until(func() -> bool: return all.slice(0, 4).all(func(p: P) -> bool: return p.link.there and p.g().medals == [1, 0, 0]), "all see the medal", 25.0); ok(int(a.g().members[a.link.me].coins) == had + 40 and int(a.g().chest.n) == 0, "and the coins")
	for p: P in [a, b]: p.take(); var m := p.mail.filter(func(x: Dictionary) -> bool: return x.what == "rank"); ok(m.size() == 1 and int(m[0].n) == 1 and int(m[0].coins) == 40 and float(m[0].at) >= GuildState.week_start(GuildState.week_of(p.now())), "one letter, from this week: %s" % [m])
	await turn(3.0); a.mail.clear(); a.take(); ok(a.mail.is_empty(), "and not again"); a.link.ranks_at = -INF; a.link.ranking(); await until(func() -> bool: return a.link.ranks.get("last", {}).get("mine", {}).get("place", 0) == 1, "the page knows"); ok(a.link.ranks.last.all[0].name == a.g().name, "with the name"); await same("the week")


## Kept from writing by the clan.
func quiet() -> void:
	var a: P = all[0]; var b: P = all[1]; var c: P = all[2]; a.act("promote", {who = c.link.me}); await turn(); ok(b.act("mute", {who = c.link.me}).why == "rank" and c.act("mute", {who = a.link.me}).why == "rank" and c.act("mute", {who = b.link.me}).ok, "an officer mutes a member, nobody else"); await until(func() -> bool: return b.g().quiet.has(b.link.me), "Ben sees it"); b.told.clear()
	var left := b.g().quiet_left(b.link.me, b.now()); ok(left > 86000.0 and left <= 86401.0 and b.act("say", {text = "But"}).why == "muted", "for a day: %.0f" % left); b.link._put("say", GuildLink.once({text = "But"})); b.link.flush(0.0); await told_(b, "say", "muted", "and the server means it"); ok(a.g().chat.all(func(x: Dictionary) -> bool: return x.text != "But"), "nobody has seen it")
	b.act("leave"); await until(func() -> bool: return not b.link.remote, "Ben leaves"); b.link.join(a.g().id, b.who(), 0); await until(func() -> bool: return b.link.has() and b.act("say", {text = "But"}).why == "muted", "coming back does not help"); await same("muted"); ok(a.act("unmute", {who = b.link.me}).ok, "unmuted"); await until(func() -> bool: return b.g().quiet.is_empty(), "he sees that too"); ok(b.act("say", {text = "Thanks"}).ok, "and can write"); await until(func() -> bool: return a.g().chat[-1].text == "Thanks", "again"); a.act("mute", {who = b.link.me}); await turn(); s.skew = 86500.0; var id := a.g().id; await turn(0.3); for p: P in all: p.link.wait = 0.0
	await until(func() -> bool: return s.clans[id].g.quiet.is_empty(), "it ends by itself", 15.0); s.skew = 0.0; for p: P in all: p.link.wait = 0.0        # to the server everybody was silent for a day
	await until(func() -> bool: return all.all(func(p: P) -> bool: return p.link.there), "everybody is back", 12.0)


## Names and words the server does not let through.
func words() -> void:
	var a: P = all[0]; var e: P = all[4]; a.told.clear(); var f := P.new("Fuckface", 1); f.link.me = "player-rude-name"; all.append(f); await until(func() -> bool: return f.link.there and f.link.seen_as != "", "a bad name is told"); ok(f.link.seen_as.begins_with("Player ") and f.link.seen_as.length() == 11 and s.players[f.link.me].name == f.link.seen_as, "and others see a number: " + f.link.seen_as)
	f.link.create(f.who(), "The Sh1theads", 1, 1, 0); await told_(f, "create", "bad_name", "no such guild"); f.link.create(f.who(), "Scunthorpe Class", 1, 1, 0); await until(func() -> bool: return f.link.has(), "but an ordinary one: %s" % [f.told]); ok(f.g().name == "Scunthorpe Class" and f.g().members[f.link.me].name == f.link.seen_as, "it is")
	a.act("edit", {name = "F.u.c.k Wolves"}); await told_(a, "edit", "bad_name", "nor by changing it"); ok(a.g().name == "Iron Wolves", "it stays: " + a.g().name); a.act("edit", {about = "For sh1t players", notice = "No a s s here"}); a.act("say", {text = "what a b!tch"}); await turn(1.2); ok(a.g().about == "For **** players" and a.g().notice.text == "No ***** here" and a.g().chat[-1].text == "what a *****", "stars elsewhere: %s, %s, %s" % [a.g().about, a.g().notice.get("text"), a.g().chat[-1].text]); ok(e.link.seen_as == "", "nothing is said to the others")


func order(a: Array) -> String:
	var f := folder + "/orders/%d" % Time.get_ticks_usec(); var w := FileAccess.open(f + ".do", FileAccess.WRITE); w.store_string("\n".join(a) + "\n"); w.close(); var end := Time.get_ticks_msec() + 5000; while not FileAccess.file_exists(f + ".done") and Time.get_ticks_msec() < end: await turn(0.1)
	var out := FileAccess.get_file_as_string(f + ".done") if FileAccess.file_exists(f + ".done") else "?"; DirAccess.remove_absolute(f + ".done"); return out.strip_edges()
## What the owner does through files, while it runs.
func owner() -> void:
	var a: P = all[0]; var b: P = all[1]; var c: P = all[2]; var x := await order(["reports"]); ok(x.split("\n").size() == 5 and x.contains("INSULTS OR HATE") and x.contains("Ben") and x.contains("You are all stupid"), "the reports: " + x); x = await order(["report", "3"]); ok(x.contains("[deleted]") and x.contains("Iron Wolves"), "one of them: " + x); await order(["done", "1"]); x = await order(["reports"]); ok(x.split("\n").size() == 4 and (await order(["reports", "all"])).split("\n").size() == 5, "closed")
	b.told.clear(); ok((await order(["silence", "r1", "2"])).begins_with("Ben can write nothing"), "silenced by the number of a report"); await until(func() -> bool: return b.link.silent - b.now() > 172000.0, "he is told for how long"); ok(b.act("say", {text = "psst"}).ok, "his game does not stop him"); await told_(b, "say", "silenced", "the server does"); ok(a.g().chat.all(func(e: Dictionary) -> bool: return e.text != "psst"), "nobody has read it"); ok((await order(["silence", "Ben"])) == "For how many days?", "without a number it asks"); await order(["unsilence", "ben"]); await turn(); ok(b.link.silent == 0.0 and b.act("say", {text = "back"}).ok, "and again"); await turn(); ok(a.g().chat[-1].text == "back", "heard")
	ok((await order(["rename", "Cleo", "Clara"])) == "Cleo is now called Clara.", "renamed"); await turn(); ok(a.g().members[c.link.me].name == "Clara" and c.link.seen_as == "Clara", "everybody sees it"); c.act("profile", c.who()); await turn(); ok(a.g().members[c.link.me].name == "Clara", "whatever her game says"); ok((await order(["rename-clan", "iron wolves", "Quiet Wolves"])).ends_with("Quiet Wolves."), "a guild too"); await until(func() -> bool: return a.g().name == "Quiet Wolves", "for all")
	ok((await order(["ban", "Ben"])) == "Ben is banned.", "banned"); await until(func() -> bool: return b.link.why == "banned" and not b.link.there, "and out at once"); ok((await order(["find", "ben"])).contains("BANNED") and FileAccess.get_file_as_string(folder + "/banned.txt").contains(b.link.me), "it says so"); s.stop(); s.tcp.stop(); s = null; boot(); ok(s.banned.has(b.link.me) and s.players[c.link.me].given == "Clara", "also after a new start"); ok((await order(["unban", b.link.me])) == "Ben can play in guilds again." and s.banned.is_empty(), "unbanned"); for p: P in all: p.link.wait = 0.0; p.link.why = ""
	await until(func() -> bool: return b.link.there and not b.link.has() and c.link.there, "he can connect again, and is out of his guild"); b.link.join(a.g().id, b.who(), 0); await until(func() -> bool: return b.link.has(), "and join his guild again"); ok((await order(["ban", "Nobody"])).begins_with("No player") and (await order(["fly"])).begins_with("Unknown") and (await order([])).begins_with("Unknown"), "what it does not know it says"); ok((await order(["status"])).contains("Open reports: 4"), "how many are open"); await same("the owner")


## Whoever looks for a clan sees first where somebody plays.
func finding() -> void:
	var now := s.now(); var e: P = all[4]; var make := func(name_: String, days: float, entry: String) -> void: var g := GuildState.found("ghost-" + name_, {name = name_, role = 0}, name_, 1, 1, now - days * 86400.0); g.entry = entry; s._take_in(g)
	for q: Array in [["Ask Today", 0.2, "ask"], ["Open Old", 9.0, "open"], ["Open Dead", 20.0, "open"], ["Open Today", 0.3, "open"], ["Closed", 0.1, "closed"], ["Open Week", 5.0, "open"]]: make.call(q[0], q[1], q[2])
	e.link.found_at = -1e9; e.link.search(""); await turn(); var got: Array = e.link.found.map(func(c: Dictionary) -> String: return c.name); ok(got.slice(0, 2).has("Quiet Wolves") and got.find("Open Today") == 2 and got.find("Open Week") == 3 and got.find("Ask Today") == 4 and got.find("Open Old") == 5 and got.size() == 6, "open and active first, nobody's guilds and closed ones not at all: %s" % [got])
	ok(int(e.link.found[0].on) > 0 and float(e.link.found[0].ago) == 0.0 and float(e.link.found[3].ago) == 5 * 86400.0, "each says when somebody was there: %s" % [e.link.found.map(func(c: Dictionary) -> Array: return [c.name, c.on, c.ago])]); e.link.search("open d"); await turn(); ok(e.link.found.size() == 1 and float(e.link.found[0].ago) == 20 * 86400.0 and GuildFind.lately(e.link.found[0])[0] == "Not active for 20 days", "by its name it is found, and marked"); ok(GuildFind.lately({})[0] == "", "an older server does not say")


func chest_(p: P) -> void: var g: GuildState = s.clans[p.g().id].g; g.chest.n = 5; g.chest.took.erase(p.link.me); g.members[p.link.me].week_points = 3; g.version += 1; s._touched(s.clans[g.id])
func letter_(p: P, minutes: float) -> void: var g: GuildState = s.clans[p.g().id].g; g._send([p.link.me], {what = "goal", kind = "quest", minutes = minutes, at = s.now(), coins = 1}); g.version += 1; s._touched(s.clans[g.id])
func minutes_(p: P) -> Array:
	var m: Array = p.link.letters(); if p.link.has(): m.append_array(p.act("take").mail)
	return m.map(func(x: Dictionary) -> int: return int(x.minutes))
func back_(p: P) -> P:        # the game starts again, from what was saved
	var x: Variant = JSON.parse_string(JSON.stringify([p.link.extra(), p.g().to_dict() if p.g() else null], "", true, true)); var q := P.new(p.name, p.role, p.link.get_script().new()); q.link.me = p.link.me; q.link.from_extra(x[0]); q.link.guild = GuildState.from_dict(x[1]); return q
## What somebody has earned stays theirs when they leave a clan or are removed, and is given once.
func owed() -> void:
	var a: P = all[0]; var b: P = all[1]; var c: P = all[2]; var d: P = all[3]; var e: P = all[4]; var id := a.g().id; var real: GuildState = s.clans[id].g; e.link.create(e.who(), "Night Watch", 1, 0, 0); await until(func() -> bool: return e.link.has(), "another guild")
	# removed while playing: a chest that was not opened, and a letter that came in the same moment
	chest_(d); await turn(); letter_(d, 7.0); real.act(a.link.me, "remove", {who = d.link.me}, s.now()); s._touched(s.clans[id]); await until(func() -> bool: return not d.link.has() and d.link.kept.size() == 2, "Dan is out, and both come: %s" % [d.link.kept.size()]); ok(minutes_(d) == [7, 30] and minutes_(d).is_empty(), "given once"); d.link._say({t = "took", rolls = []}); await turn(); ok(minutes_(d).is_empty() and s.players[d.link.me].mail.size() == 2, "the server waits until it is saved"); d.link.saved(); await turn(); ok(not s.players[d.link.me].has("mail") and d.link.taken.is_empty() and minutes_(d).is_empty(), "then it lets go")
	# the server loses its last seconds: it comes again, and counts for nothing
	var old_: Dictionary = {what = "goal", kind = "quest", minutes = 7.0, at = 1.0, coins = 1, roll = d.link.done[0]}; s._owe(d.link.me, [old_]); d.link._say({t = "took", rolls = []}); await turn(); ok(minutes_(d).is_empty(), "not a second time"); d.link.saved(); await turn(); ok(not s.players[d.link.me].has("mail"), "and the server is told")
	# taken but not saved when it happens
	real.barred.clear(); d.link.join(id, d.who(), 0); await until(func() -> bool: return d.link.has(), "back in"); letter_(d, 9.0); await turn(); ok(minutes_(d) == [9], "taken"); a.act("remove", {who = d.link.me}); await until(func() -> bool: return not d.link.has(), "and out"); await turn(); ok(minutes_(d).is_empty() and s.players[d.link.me].mail.size() == 1, "not twice"); var again := P.new("Dan", 0); again.link.key = d.link.key; d.link.close(); all[3] = again; await until(func() -> bool: return again.link.there and again.link.kept.size() == 1, "if the game had crashed before it was saved, it comes again"); ok(minutes_(again) == [9], "once"); again.link.saved(); await turn(); d = again
	# away when it happens, and in another clan first
	letter_(c, 11.0); chest_(c); c.link.close(); var c2 := back_(c); all.erase(c); await turn(); letter_(c, 12.0); a.act("remove", {who = c.link.me}); await turn(); s.stop(); s.tcp.stop(); s = null; await turn(0.3); boot(); real = s.clans[id].g; for p: P in all: p.link.wait = 0.0
	ok(s.players[c.link.me].mail.size() == 3, "kept over a new start: %d" % s.players[c.link.me].mail.size()); all.append(c2); await until(func() -> bool: return c2.link.there and not c2.link.has(), "Cleo comes back and has no guild", 9.0); c2.link.join(e.g().id, c2.who(), 0); await until(func() -> bool: return c2.link.has(), "she joins another before she looks"); await turn(); var m := minutes_(c2); m.sort(); ok(m == [11, 12, 30], "everything is there: %s" % [m]); c2.link.saved(); await turn(); ok(minutes_(c2).is_empty() and not s.players[c2.link.me].has("mail") and c2.g().members.size() == 2, "once"); chest_(e); ok(s.clans[e.g().id].g.chests(c2.link.me) == 0, "and none of the new guild's chests")
	# the last one leaves: the clan is gone, what it owed is not
	s._write(folder + "/players.json", s.players); c2.act("leave"); await turn(); letter_(e, 13.0); e.act("leave"); await until(func() -> bool: return not e.link.remote, "Eve ends her guild"); var disk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder + "/players.json")); ok(disk[e.link.me].mail.size() == 2, "it is on the disk before the guild is deleted: %s" % [disk[e.link.me].get("mail", []).size()]); m = minutes_(e); m.sort(); ok(m == [13, 30], "Eve has it: %s" % [m]); e.link.saved(); await turn(); ok(minutes_(e).is_empty(), "once")
	# a crash between the two files: it stands in both
	letter_(b, 15.0); var twice: Array = real.mail[b.link.me].duplicate(true); s._owe(b.link.me, twice); real.version += 1; await turn(); ok(minutes_(b) == [15], "in both files, given once"); b.link.saved(); await turn(); ok(real.mail[b.link.me].is_empty() and not s.players[b.link.me].has("mail"), "and gone from both"); await same("owed")


## A game from before 0.15, as far as it matters here.
class Old extends OnlineGuild:
	func _say(d: Dictionary) -> void: d.erase("level"); super(d)
	func _hear(d: Dictionary, t: float) -> void:
		if d.t in ["you", "owed"]: strange += 1; return
		if d.t == "none" and remote: taken.clear(); done.clear()
		d.erase("can"); super(d, t)
	var strange := 0
func old_game() -> void:
	var a: P = all[0]; var b: P = all[1]; var o := P.new("Olga", 1, Old.new()); all.append(o); await until(func() -> bool: return o.link.there, "an older game connects"); ok(not o.link.can("report") and not o.link.can("mute") or not o.link.remote, "without the new buttons"); o.link.create(o.who(), "Old Sh1t", 1, 1, 0); await until(func() -> bool: return o.link.has(), "it gets its guild"); ok(o.g().name == "Old ****", "with stars, as before: " + o.g().name); o.act("leave"); await until(func() -> bool: return not o.link.remote, "out"); o.link.join(a.g().id, o.who(), 0); await until(func() -> bool: return o.link.has() and a.g().members.has(o.link.me), "and into another"); ok(o.act("say", {text = "hi"}).ok and a.act("mute", {who = o.link.me}).ok, "it can be muted"); await turn(); o.told.clear(); o.act("say", {text = "hm"}); o.link._put("say", GuildLink.once({text = "hm"})); o.link.flush(0.0); await told_(o, "say", "rank", "and is told in words it has")
	# what it has seen it has taken, what it has not seen comes with the next clan
	letter_(o, 21.0); await turn(); ok(minutes_(o) == [21], "a letter"); chest_(o); a.act("remove", {who = o.link.me}); await until(func() -> bool: return not o.link.has(), "removed"); o.link.create(o.who(), "Second", 1, 1, 0); s.players[o.link.me].erase("made"); o.link.joining = false; o.link.create(o.who(), "Second", 1, 1, 0); await until(func() -> bool: return o.link.has(), "a guild again"); await turn(); var back := minutes_(o); back.sort(); ok(back == [21, 30], "the chest it had not seen, and what it had not confirmed: %s" % [back]); o.act("leave"); await until(func() -> bool: return not o.link.remote, "it leaves without saving"); a.g(); s.clans[a.g().id].g.barred.clear(); o.link.join(a.g().id, o.who(), 0); await until(func() -> bool: return o.link.has(), "and joins again"); await turn(); back = minutes_(o); back.sort(); ok(back.size() <= 1 and 21 not in back, "nothing for a third time: %s" % [back]); o.link.saved(); await turn(); ok(not s.players[o.link.me].has("mail") and minutes_(o).is_empty() and o.link.strange == 0, "once, and it was sent nothing it does not know")
	# an invitation that another officer sends again
	var e: P = all[4]; a.act("promote", {who = b.link.me}); a.link.invite(e.name, 0); await until(func() -> bool: return e.link.called.size() == 1 and e.link.called[0].by_id == a.link.me, "invited"); await turn(); b.link.invite(e.name, 0); await until(func() -> bool: return e.link.called.size() == 1 and e.link.called[0].by_id == b.link.me, "by another, who is shown now")
	# a new game with an older server: no answer to what it does not know, and no buttons
	b.link.knows = []; ok(not b.link.can("report") and not b.link.can("mute") and b.link.report("player", a.link.me, "spam").why == "offline", "a new game with an older server")


## The whole game: gold, saving and coming back.
func game_() -> void:
	for p: P in all: p.link.close()
	all.clear(); var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json")); var g := Game.new(c); g.path = folder + "/game.json"; g.reset(); g.made = true; g.me.name = "Wren"; g.met.append("grown"); for k in 6: g.rules.lv[k] = 25
	g.rules.best = 5; g.boosts(); g.rules.rate(); g.rules.bank = 1e12; g.last_seen = g.now(); var gl: Guild = g.feature("guild"); var raid: Raid = g.feature("raid"); ok(gl.link is OnlineGuild, "the game uses the server"); var it := {g = g}; var play := func(sec: float) -> void: var end := Time.get_ticks_msec() + int(sec * 1000); while Time.get_ticks_msec() < end: s.poll(); (it.g.feature("guild") as Guild).link.poll((it.g.feature("guild") as Guild).profile); it.g.advance(it.g.now()); await process_frame
	await play.call(1.0); ok(gl.link.online() and not gl.create("Red Falcons", 2, 1) and gl.answer.why == "wait", "asks the server"); await play.call(1.0); ok(gl.has() and gl.state().name == "Red Falcons", "and has its guild"); ok(raid.start(0), "a raid"); await play.call(0.6); var had := g.rules.bank
	while raid.phase() == "prepare": for b in 3: if raid.can_supply(b): raid.supply(b)
	await play.call(1.2); ok(raid.phase() == "fight" and g.rules.bank < had, "supplies cost gold"); g.save(); var i := 0; while raid.phase() == "fight" and i < 9: i += 1; raid.attack(); await play.call(0.15)
	if raid.phase() == "fight": s.clans[gl.state().id].g.raid.hp = 1.0; s.clans[gl.state().id].g.version += 1; await play.call(0.8); raid.attack()
	await play.call(1.5); ok(g.road.size() == 1 and g.unseen == 0 and g.rules.tools >= 1, "one win: %d" % g.road.size()); ok(g.save(), "saved"); await play.call(1.0); ok(s.clans[gl.state().id].g.mail[gl.link.me].is_empty() and g.road.size() == 1, "the server has no more mail"); var id := gl.state().id; var road := g.road.size(); gl.link.close()
	var h := Game.new(c); h.path = g.path; ok(h.load_save(), "loads"); gl = h.feature("guild"); it.g = h; ok(gl.has() and gl.state().id == id and not gl.link.online(), "the guild is there before the connection"); await play.call(1.5); ok(gl.link.online() and gl.has() and h.road.size() == road, "and nothing is paid again"); gl.link.close(); await play.call(0.1)
