extends SceneTree
## The game's own side of a clan, without a server: what waits in the save, what stays when the clan is gone, and whom you have blocked.
var bad := 0; var n := 0
func ok(c: bool, what: String) -> void: n += 1; if not c: bad += 1; print("FAIL ", what)
func fresh(p := "user://test_clan.json") -> Game:
	for f in [p, p + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = p; g.start(); g.made = true; g.me.name = "Rowan"; for k in 4: g.rules.lv[k] = 30
	g.rules.best = 8; g.rules.life = 1e9; g.met.append("grown"); g.boosts(); return g
func _init() -> void: kept(); bonus(); blocked(); key_(); counted(); gone(); late(); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)


## However many rewards wait, all of them are there after a new start.
func kept() -> void:
	var g := fresh(); var gl: Guild = g.feature("guild"); for i in 350: gl.waiting.append({kind = "quest", minutes = 5.0, at = float(i), coins = 1, mats = 0})
	gl.waiting.append({kind = "chest", minutes = 30.0, at = 1.0, coins = 20, mats = 6}); ok(g.save(), "saved"); var h := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); h.path = g.path; h.start(); var hl: Guild = h.feature("guild")
	ok(hl.waiting.size() == 351 and hl.waiting[-1].kind == "chest" and int(hl.waiting[-1].mats) == 6, "351 rewards wait, with the chest at the end: %d" % hl.waiting.size())


## The income and the prices of the clan's hall end with the clan, also if somebody else has removed you.
func bonus() -> void:
	var g := fresh(); var gl: Guild = g.feature("guild"); var alone := g.rules.rate(); var price: float = g.rules.price(0); ok(gl.create("Iron Wolves", 1, 1), "a guild"); for k in GuildState.buildings(): gl.state().lv[k] = 5
	gl.state().renown = GuildState.renown_for(3); gl.state().income_until = gl.now() + 3000.0; gl.passed(1.0, true); ok(g.rules.rate() > alone * 1.2 and g.rules.price(0) < price, "it helps: %.2f, %.2f" % [g.rules.rate() / alone, g.rules.price(0) / price])
	gl.link.kept = [{what = "goal", kind = "quest", minutes = 5.0, at = 1.0, coins = 1, mats = 0, n = 0, roll = 1, late = false}]; gl.link.guild = null; gl.passed(0.1, true); ok(absf(g.rules.rate() / alone - 1.0) < 1e-6 and absf(g.rules.price(0) / price - 1.0) < 1e-6 and gl.waiting.size() == 1, "removed, it is gone at once: %.3f, %.3f" % [g.rules.rate() / alone, g.rules.price(0) / price])


## Whoever is blocked is declined too, and an old invitation has only the name of whoever sent it.
func blocked() -> void:
	var g := fresh(); var gl: Guild = g.feature("guild"); gl.create("Iron Wolves", 1, 1); var s := gl.state(); s.entry = "ask"; s.act("x1", "ask", {name = "Asker"}, gl.now()); s.act("x2", "ask", {name = "Other"}, gl.now()); gl.mute("x1", true, "Asker"); ok(not s.asked.has("x1") and s.asked.has("x2") and gl.muted.x1 == "Asker", "blocked and declined")
	s.act("x1", "ask", {name = "Asker"}, gl.now()); ok(gl.asking().keys() == ["x2"], "asking again is not shown"); g.skip += 2.0; gl.passed(2.0, true); ok(not s.asked.has("x1") and s.asked.has("x2"), "and declined again by itself"); s.members[gl.link.me].rank = "member"; s.act("x3", "ask", {name = "Third"}, gl.now()); gl.mute("x3", true, "Third"); ok(s.asked.has("x3"), "not by somebody who may not decline")
	var l: GuildLink = load("res://dev/shot_guild_link.gd").new(); l.calls = [{id = "a", by = "Asker", by_id = "x9"}, {id = "b", by = "Asker"}, {id = "c", by = "Clara"}, {id = "d", by = "Hugo", by_id = "x1"}]; gl.link = l; ok(gl.invitations().map(func(c: Dictionary) -> String: return c.id) == ["a", "c"], "invitations by id, and by name where there is no id")


## The server takes one key for each player, for good. So it has to be in the save before the server hears of it.
func key_() -> void:
	var was := OnlineGuild.address; OnlineGuild.address = "ws://127.0.0.1:9"; var g := fresh(); var l: OnlineGuild = g.feature("guild").link; var full := func() -> bool: return false
	var real := l.keep; l.keep = full; l.poll(func() -> Dictionary: return {}); ok(l.key.length() == 48 and l.ws == null, "a full disk: no connection yet"); l.wait = 0.0; l.poll(func() -> Dictionary: return {}); ok(l.ws == null, "nor at the next try")
	l.keep = real; l.wait = 0.0; l.poll(func() -> Dictionary: return {}); ok(l.ws != null, "now it connects"); var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path)); ok(d.play.guild.link.key == l.key and d.play.guild.me == l.me, "and the save has the key"); l.close()
	var h := Game.new(g.content); h.path = g.path; h.start(); var k: OnlineGuild = h.feature("guild").link; ok(k.key == l.key and k.kept_, "the same after a new start"); OnlineGuild.address = was


## What you do for a clan task is counted together, but never added to something that may have reached the server already: it knows the number of that, and would count nothing more.
func counted() -> void:
	var l := OnlineGuild.new(); l.me = "me"; l.remote = true; l.guild = GuildState.found("me", {name = "Rowan"}, "Iron Wolves", 1, 1, 1e9); var go := func(x: int) -> void: l.send("progress", {kind = "click", n = x}, 1e9 + 5.0)
	var all := func() -> Array: return l.waiting.map(func(w: Dictionary) -> int: return int(w.a.n))
	go.call(60); go.call(40); ok(all.call() == [100], "counted together: %s" % [all.call()]); l.waiting[0].sent = true; l.waiting[0].tried = true; l._lost(0.0); go.call(20); ok(all.call() == [100, 20] and l.waiting[0].a.rid != l.waiting[1].a.rid, "after a lost connection what is new is by itself: %s" % [all.call()])
	var m := OnlineGuild.new(); m.me = "me"; m.from_extra(JSON.parse_string(JSON.stringify(l.extra()))); m.guild = l.guild; l = m; go = func(x: int) -> void: m.send("progress", {kind = "click", n = x}, 1e9 + 5.0)
	all = func() -> Array: return m.waiting.map(func(w: Dictionary) -> int: return int(w.a.n))
	go.call(5); ok(all.call() == [100, 20, 5], "also after a new start: %s" % [all.call()]); go.call(590); go.call(10); ok(all.call() == [100, 20, 595, 10], "never more at once than the server counts: %s" % [all.call()])
	for i in 100: go.call(600)
	ok(m.waiting.size() <= OnlineGuild.KEEP, "and never endlessly many: %d" % m.waiting.size())


## A character that is put away leaves the memory, with its clan connection.
func gone() -> void:
	var was := OnlineGuild.address; OnlineGuild.address = "ws://127.0.0.1:9"; var g := fresh("user://test_gone.json"); g.save(); var l: OnlineGuild = g.feature("guild").link; l.poll(func() -> Dictionary: return {}); var w: WeakRef = weakref(g); var wl: WeakRef = weakref(l); l = null
	g.let_go(); g = null; ok(w.get_ref() == null and wl.get_ref() == null, "nothing holds it any more"); var all := Game.characters("user://test_gone.json", JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); ok(all[0] != null and all[1] == null and all[2] == null, "one character"); w = weakref(all[0]); all[0].let_go(); all.clear(); ok(w.get_ref() == null, "the title lets go too"); OnlineGuild.address = was


## A request without an answer, and one that could not even be sent, are sent again after a new connection. Joining does not wait for ever.
func late() -> void:
	var l := OnlineGuild.new(); l.me = "me"; l.remote = true; l.there = true; var said := []; l.told.connect(func(a: String, b: String) -> void: said.append([a, b])); l._put("say", {text = "x"}); l.joining = true; l.joined_by = "join"
	l.waiting[0].sent = true; l._lost(1.0); ok(not l.there and not l.waiting[0].sent and l.waiting.size() == 1, "it goes out once more"); ok(said == [["join", "no_connection"]] and not l.joining, "and joining says what happened: %s" % [said]); l._lost(2.0); ok(said.size() == 1, "once")
