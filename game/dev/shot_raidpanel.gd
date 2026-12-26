extends Node
## Pictures of the Raid page as it is played: shot_raidpanel.tscn -- --offscreen --save=user://srp.json [members=20] [member] what=none,pick,locked,prepare,full,begin,fight,hit,skill,empty,card [role=0..2] [--strip] [--window=1280x720]. PNGs go to res://shots.
var main: Node; var g: Game; var raid: Raid; var gl: Guild; var tag := ""; var many := 1
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String, t := 0.7) -> void: await wait(t); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/p_%s%s.png" % [n, tag]); print("SHOT ", n)
func val(k: String, or_: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with(k + "="): return a.trim_prefix(k + "=")
	return or_
func fresh(level: int) -> void:
	gl.link = LocalGuild.new(); gl.link.me = "me"; gl.create("Iron Wolves", 3, 1); var s := gl.state(); s.renown = GuildState.renown_for(level)
	for i in range(1, many): s._add("p%d" % i, {name = ["Rowan", "Clara", "Mateo", "Hanna", "Luis", "Cora"][i % 6] + str(i), role = i % 3, look = {skin = i % 6, hair = i % 6, tint = i % 5, hat = i % 4, beard = 0, cloak = i % 11, flame = 1}}, g.now()); s.members["p%d" % i].rank = "officer" if i < 3 else "member"
	if "member" in OS.get_cmdline_user_args(): s.members.me.rank = "member"; s.members.p1.rank = "leader"
	main.panels.open("raid")
func bring(share: float) -> void:
	var s := gl.state(); for b in 3: for i in mini(many, 7): s._bring("me" if i == 0 else "p%d" % i, b, maxi(1, int(s.raid.need * share * [0.5, 0.8, 1.0][b] / mini(many, 7) * (1.4 - i * 0.12))), g.now())
func fill() -> void: for b in 3: gl.state()._bring("me", b, 9999, g.now())
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); many = int(val("members", "1")); tag = ("_m%d" % many if many > 1 else "") + ("_strip" if "--strip" in a else "_" + val("--window", "") if val("--window", "") != "" else "")
	DirAccess.make_dir_recursive_absolute("res://shots"); g = Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = val("--save", "user://srp.json"); g.reset(); g.made = true; g.me.name = "Wren"; g.me.role = int(val("role", "1")); g.met.append("grown"); g.settings.strip = "--strip" in a; for k in 5: g.rules.lv[k] = 40 - k * 5
	g.rules.best = 4; g.rules.life = 3e9; g.yard_high = 8; for q: Dictionary in g.first.goals: g.met.append(q.id)
	g.save(); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(1.0); g = main.game; raid = g.feature("raid"); gl = g.feature("guild"); raid.lv.assign([24, 30, 21]); g.boosts(); g.rules.charges = 2.4; g.rules.bank = g.rules.rate() * 400.0; g.settings.motion = "still" not in a
	main._toggle("raid"); await wait(0.4)
	for what: String in val("what", "none,pick,locked,prepare,full,begin,fight,hit,empty,card").split(","):
		match what:
			"none": gl.link = LocalGuild.new(); gl.link.me = "me"; main.panels.open("raid"); await snap(what)
			"pick", "locked":
				g.road.clear(); for i in 3: g.road.append({n = i, star = 1, cash = 1e7, bags = 4, at = g.now(), first = true, part = 1.0, drops = [], roll = 5})
				fresh(5); for i in 3: gl.state().won[str(i)] = 4 - i
				RaidBoard.picked = -1 if what == "pick" else 7; RaidBoard.picked_for = 3; main.panels.open("raid"); await snap(what)
				if what == "pick": RaidBoard.picked = 1; main.panels.open("raid"); await snap("pick_old")
			"prepare": fresh(5); gl.state()._start("me" if gl.state().officer("me") else "p1", {n = int(val("n", "3"))}, g.now()); bring(0.5); main.panels.open("raid"); await snap(what)
			"full": gl.state()._bring("me", 2, 9999, g.now()); main.panels.refresh(); await snap(what, 0.35); var c: RaidReady.Supply = main.panels.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is RaidReady.Supply)[1]; c.buy.act.emit(); await snap("bring", 0.14)
			"begin": fill(); main.panels.refresh(); await snap(what, 0.5); await snap("begin_b", 0.5)
			"fight":
				if raid.phase() != "fight": fresh(5); gl.state()._start("me" if gl.state().officer("me") else "p1", {n = int(val("n", "3"))}, g.now()); fill()
				for i in many - 1: for q in 1 + i % 4: gl.state().act("p%d" % (i + 1), "hit", {gear = [20 + i, 30, 20]}, g.now())
				for i in 3: gl.state().act("me", "hit", {gear = raid.strengths()}, g.now())
				main.panels.open("raid"); await snap(what)
			"hit": var f: RaidFight = main.panels.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is RaidFight)[0]; f._strike(); await snap("hit", 0.24); await snap("hit_b", 0.12); f.hero.pic.strike(true, f._shown.bind(raid.damage() * 2.0, true)); await snap("crit", 0.32)
			"skill":        # charged, then used, with a weak spot on the boss
				gl.state().members.me.charge = 5; gl.state().raid.open = 3 if raid.role() == 2 else 0; main.panels.refresh(); var f: RaidFight = main.panels.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is RaidFight)[0]; f._mark(); await snap("ready%d" % raid.role(), 0.5); f._strike("skill"); await snap("skill%d" % raid.role(), 0.52); await snap("skill%d_b" % raid.role(), 0.12)
			"empty": gl.state().members.me.hits = 0.4; gl.state().members.me.hits_at = g.now(); gl.state().raid.hp = gl.state().raid.most * 0.42; gl.state().raid.quarters = 2; await snap(what)
			"card":
				var e := {n = 3, star = 1, cash = 1.23e9, bags = 7, at = g.now(), first = true, part = 0.23 if many > 1 else 1.0, drops = [{id = "troll_hide", n = 3}, {id = "stone_heart", n = 1}, {id = "iron_ore", n = 12}, {id = "ring_of_stone", n = 1}], roll = 5}; main.panels.open("lit", e); await snap("card_a", 0.8); await snap(what, 3.0); e.first = false; e.drops = []; e.bags = 0; main.over().shut(); main.panels.open("lit", e); await snap("card_plain", 3.0); main.over().shut()
	print("DONE"); get_tree().quit()
