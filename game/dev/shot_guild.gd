extends Node
## Pictures of the Clan page: shot_guild.tscn -- --offscreen --save=user://shotguild.json [--window=1280x720] [--strip] [members=20] [stage=pick|prepare|fight|wait] [only=find,clan]. Writes user://shot_guild_<what>.png and says each file.
var main: Node; var a := {}
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func page() -> GuildPage: return main.panels.find_children("*", "GuildPage", true, false).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())[0]
func snap(n: String, t := 0.7) -> void:
	await wait(t); await RenderingServer.frame_post_draw; var f := "user://shot_guild_%s%s.png" % [n, a.get("tag", "")]; get_viewport().get_texture().get_image().save_png(f); print("SHOT ", ProjectSettings.globalize_path(f))
func _ready() -> void:
	for x in OS.get_cmdline_user_args(): if x.contains("=") and not x.begins_with("--"): a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	var many := int(a.get("members", "1")); var only: Array = Array(str(a.get("only", "offline,find,create,first,clan,hall,up,members,person,invite,chat,shop,edit")).split(",")); for f in ["user://shotguild.json", "user://shotguild.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(1.0); if a.has("ui"): main._do("set", ["ui", int(a.ui)]); await wait(0.3)
	var g: Game = main.game; g.made = true; g.me.name = "Wren" if many < 2 else "Wren of the Long Meadow"; g.me.role = 1; g.met.append("grown"); for k in 9: g.rules.lv[k] = 60 - k * 5
	g.rules.best = 8; g.rules.life = 3e9; g.rules.bank = 4e7; g.clicks = 900; g.shifts_worked = 30; for q: Dictionary in g.first.goals: g.met.append(q.id)
	g.feature("events").next = 1e9; g.boosts(); main._people(); var gl: Guild = g.feature("guild"); var own := gl.link.me; main._toggle("company"); if "offline" in only: await snap("offline")
	if "find" in only: gl.link = load("res://dev/shot_guild_link.gd").new(); gl.link.me = own; page().turn("create"); gl.muted.x9 = "Loud Larry"; gl.waiting.append({what = "chest", n = 0, minutes = 30.0, at = 1.0}); page().turn("find"); await snap("find"); gl.muted.clear(); gl.waiting.clear(); gl.link = LocalGuild.new(); gl.link.me = own
	if "create" in only: page().turn("create"); await snap("create")
	main.panels.wants.emit("found", ["Iron Wolves" if many < 2 else "Order of the Silver Oak", 5, 1]); if "first" in only: await snap("first")
	var s := gl.state(); s.renown = 150; var names := ["Rowan", "Clara", "Maximilian of Hohenbergen", "Hanna", "Luis", "Cora"]
	for i in range(1, many): s._add("p%d" % i, {name = names[i % 6] if i < 6 else names[i % 6].left(12) + str(i), role = i % 3, look = {skin = i % 6, hair = i % 6, tint = i % 5, hat = i % 4, beard = 0, cloak = i % 11, flame = 1}}, g.now() - 5000.0 * i); s.members["p%d" % i].points = 90000 / i; s.members["p%d" % i].rank = "officer" if i < 3 else "member"
	for k in 6: s.lv[k] = 2 + k % 3
	s.lv[5] = 10; s.lv[4] = 0
	for k in 5: for i in range(0, mini(many, 9)): for x in 1 + (i * 7 + k * 3) % 5: s.act(gl.link.me if i == 0 else "p%d" % i, "donate", {k = k}, g.now() - 4000.0 + i * 400)
	for x: String in s.members: var m: Dictionary = s.members[x]; m.week_points = m.points / 40 + 3; if x != own: m.power = [120 + m.points % 90, 80, 60]; m.worn = [60, 30, 20]; m.seen = g.now() - (20.0 if x in ["p1", "p2", "p4", "p7"] else 4000.0 * float(x.trim_prefix("p")))
	var stage: String = a.get("stage", "fight"); var now := g.now(); s.last_raid = {n = 1, at = now - 5e5, gave = {}}; for x: String in s.members: s.last_raid.gave[x] = {supplies = 5, attacks = 12, damage = 4000.0 + s.members[x].points}
	s.raid_week = -1; s.won["1"] = 1
	if stage != "pick":
		s.act(own, "start", {n = 2}, now - 3000.0); for x: String in s.members: for b in 3: s._bring(x, b, 2, now)
		if stage != "prepare": for b in 3: s._bring(own, b, 999, now)
		if stage != "prepare": for x: String in s.members: for q in 3: s.act(x, "hit", {gear = [30, 30, 30]}, now)
		if stage == "wait": s.raid = {}; s.last_raid = {n = 2, at = now, gave = {own: {supplies = 14, attacks = 22, damage = 9000.0}}}; s.raid_week = GuildState.week_of(now)
	s.members[own].coins = 640; s.renown = GuildState.renown_for(5) + 40; s.act(own, "edit", {notice = "Please bring supplies first. We attack from Wednesday on.", about = "We raid every week."}, now); s.chest.n = 7
	s._count(s.goals[0].kind, own, 2, now); if many > 1: for i in range(1, 7): s._count(s.goals[0].kind, "p%d" % i, 1, now); s._count(s.goals[1].kind, "p%d" % i, 2, now)
	s._count(s.goals[2].kind, own, 99999, now)
	if many > 1:
		var t := now - 9000.0; for q: Array in [["p1", "Good raid last week, everybody."], ["p1", "Who still has supplies for the shields?"], ["p2", "I can bring six more tonight."], [own, "I have four, giving them now."], ["p4", "[b]Hello[/b], I am new here. What should I do first? I have built all the houses up to level twenty and my equipment is mostly from the first two raids."], ["p1", "Donate to the hall and bring supplies, that helps the most."]]: s.act(q[0], "say", {text = q[1]}, t); t += 400.0
		gl.mute("p5", true)
	for k in 6: g.rules.bank = 9e9; (g.feature("hall") as Hall).known[k] = s.lv[k]
	g.rules.bank = (g.feature("hall") as Hall).price(0) * 1.3; gl.log_seen = s.level(); s.version += 1; gl.settle(); gl._look(false)
	main._go("yard"); await wait(0.3); main._go("company"); await wait(0.3)
	for k: String in ["clan", "hall", "chat", "shop"]: if k in only: page().turn(k); await snap(k)
	if "options" in only: page().turn("chat"); await wait(0.5); var r: GuildChat.Row = (page().body as GuildChat).rows.values().filter(func(x: GuildChat.Row) -> bool: return x.does != null and x.who == "p2")[0]; r._more(); await snap("options"); r._below(GuildReport.new(page(), "line", "1")); await snap("report"); s.quiet[own] = now + 60000.0; s.version += 1; await snap("muted"); s.quiet.clear(); s.version += 1
	if "up" in only: page().turn("hall"); g.rules.bank = 9e15; s.given[0] = {own: s.need(0) - 1}; s.renown = GuildState.renown_for(s.level() + 1) - 3; s.version += 1; await wait(0.5); (page().body as GuildHall).donate(0); await snap("up", 0.6)
	if "members" in only: if many > 1: s.act("q1", "ask", {name = "Beatrice", role = 2, look = {}}, now); s.entry = "ask"
	if "members" in only: page().turn("members"); await snap("members")
	if "person" in only and many > 1: page().turn("members"); (page().body as GuildMembers).open_("p2"); await snap("person", 0.4)
	if "invite" in only: page().turn("members"); (page().body as GuildMembers)._invite(true); await snap("invite", 0.4)
	if "ranking" in only: var l_: GuildLink = load("res://dev/shot_guild_link.gd").new(); l_.me = own; l_.guild = s; l_.own_place = int(a.get("place", "4")); gl.link = l_; page().refresh(); await wait(0.2); page().turn("ranking"); await snap("ranking")
	if "edit" in only: s.patterns = ["split", "stripes", "checks"]; page().editing = true; page()._build(); await snap("edit")
	get_tree().quit()
