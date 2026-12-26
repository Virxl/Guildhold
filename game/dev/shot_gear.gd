extends Control
## The pictures of ui/gear_icon.gd on one sheet: shot_gear.tscn -- --offscreen sheet [z=72] [dark]. Writes user://shot_gear.png
## Or the page Equipment at three moments, for one place after another: shot_gear.tscn -- --offscreen --save=user://shot_gear.json [--strip] --window=1280x720 at=early,mid,late slots=weapon,ring [role=2] [plus=5 [rich]] [melt] [over=7: with the mouse over that card]
## Or what all of it looks like on the three classes, large and as in the town: shot_gear.tscn -- --offscreen worn. Writes worn_large, worn_small and worn_town
## Or where you see it: shot_gear.tscn -- --offscreen where [set=5] [role=2]. Writes where_town, where_raid, where_clan and where_show
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://%s.png" % n); print("SHOT ", ProjectSettings.globalize_path("user://%s.png" % n))
func _ready() -> void:
	var a := {}; for x in OS.get_cmdline_user_args(): a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	if a.has("worn"): await _worn(); print("DONE"); get_tree().quit(); return
	Armory.suit(int(a.get("role", "2")))
	if a.has("where"): await _where(str(a.get("--save", "user://shot_gear.json")), int(a.get("role", "2")), int(a.get("set", "5"))); print("DONE"); get_tree().quit(); return
	if a.has("sheet"): await _sheet(float(a.get("z", "76")), a.has("dark")); get_tree().quit(); return
	for at: String in str(a.get("at", "early,mid,late")).split(","):
		var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = str(a.get("--save", "user://shot_gear.json")); g.reset(); g.made = true; g.me.name = "Wren"; g.me.role = int(a.get("role", "2")); g.met.append("grown"); var r := g.rules; var stage := ["early", "mid", "late"].find(at); g.settings.strip = a.has("--strip")
		for k in [5, 13, 17][stage]: r.lv[k] = 60 - k * 3
		r.best = [4, 12, 16][stage]; r.life = 3e9; g.boosts(); r.bank = r.rate() * [200.0, 1500.0, 5000.0][stage]; g.yard_high = r.best; for q: Dictionary in g.first.goals: g.met.append(q.id)
		(g.feature("guild") as Guild).create("Iron Wolves", 3, 1); var arm: Armory = g.feature("armory"); arm.rng.seed = 5; arm.shifts([9, 150, 700][stage]); g.week_n = [0, 4, 11][stage]
		for n in [0, 3, 11][stage]: for i in [0, 3, 5][stage]: arm.raided({n = n, roll = i * 7 + n})
		for t in range(1, [2, 5, 8][stage]): for x: Dictionary in Armory.all: if x.tier == t and x.boss < 0 and not (t == [1, 4, 7][stage] and x.slot in ["weapon", "boots", "amulet"]) and (x.kind != "town" or t % 2 == 0): arm._gain(x.id)
		if a.has("plus"):        # worn things improved, two bosses beaten; plus=0: nothing improved yet
			for i in 2: g.road.append({n = i, star = 1, cash = 1.0, bags = 5, at = g.now(), first = true, part = 1.0, drops = []})
			var log_: Collection = g.feature("collection"); log_.look(); var j := 0
			for x: String in arm.worn.values(): if x != "" and int(a.plus) > 0: arm.plus[x] = [int(a.plus), 3, 8, 1, 4, 10][j]; j += 1
			for m: String in Armory.mats: if a.has("rich"): arm._add(m, 900)
			arm._add_up(); g.boosts()
		g.save(); (load("res://main.gd") as GDScript).set("inside", true); var main: Node = load("res://main.tscn").instantiate(); add_child(main); await wait(1.2)
		for s: String in str(a.get("slots", "weapon,ring")).split(","):
			GearPage.slot = s
			if a.has("--strip"): main._toggle("gear")
			else: main._go("gear")
			await wait(0.7); if a.has("over"): (main.panels.find_children("*", "GearPage", true, false)[0] as GearPage).cards[int(a.over)].mouse_entered.emit(); await wait(0.4)
			if a.has("melt"): (main.panels.find_children("*", "GearPage", true, false)[0] as GearPage).ask_melt(); await wait(0.4)
			await snap("gear_%s_%s%s" % [at, s, "" if g.me.role == 2 else str(g.me.role)])
			if a.has("--strip"): main._toggle("gear")
			else: main._go("yard")
			await wait(0.3)
		remove_child(main); main.free()
	get_tree().quit()
func _sheet(z: float, dark: bool) -> void:
	get_window().size = Vector2i(int((z + 10) * 16 + 20), int((z + 10) * 7 + 20)); get_window().position = Vector2i(20000, 0); var back := ColorRect.new(); back.color = Pal.CARD; back.size = Vector2(4000, 3000); add_child(back)
	var i := 0
	for x: Dictionary in Armory.all: var t := GearIcon.new(x.id, z, dark); add_child(t); t.position = Vector2(10 + (i % 16) * (z + 10), 10 + i / 16 * (z + 10)); t.size = Vector2(z, z); i += 1
	i = 0
	for m: Dictionary in Armory.data.materials: var k := z * 0.8; var t := GearIcon.new(m.id, k, dark); add_child(t); t.position = Vector2(10 + (i % 16) * (z + 10), 20 + 4 * (z + 10) + i / 16 * (z + 10)); t.size = Vector2(k, k); i += 1
	await wait(0.5); await snap("shot_gear")


func _gear(t: int) -> Dictionary:
	var g := {}; for s: String in Armory.places: g[s] = t
	return g
func _person(r: int, t: int, k: float, at: Vector2, on: Node) -> Person: var p := Person.new().setup("", Pal.CLOAKS[[7, 6, 3][r]], Pal.EMBER, 0, {skin = [1, 0, 3][r], hair = [1, 6, 4][r], tint = [2, 4, 1][r], hat = 1, beard = 0, role = r, gear = _gear(t)}); p.scale = Vector2.ONE * k; p.position = at; on.add_child(p); return p
## Nine columns: nothing, then tier 1 to 8. Three rows: Knight, Mage, Ranger.
func _worn() -> void:
	for q: Array in [["worn_large", 8.4, Vector2(212, 300), true], ["worn_small", 3.6, Vector2(100, 132), false]]:
		var v := SubViewport.new(); v.size = Vector2i(q[2] * Vector2(9, 3) + Vector2(0, 10)); v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v); var b := ColorRect.new(); b.color = Color("8fb2c9"); b.size = v.size; v.add_child(b)
		for r in 3: for t in 9: var p := _person([2, 1, 0][r], t, q[1], Vector2((t + 0.5) * q[2].x, (r + 0.93) * q[2].y), v); if q[3]: p.armed(); p.fine(); p.lamp.visible = false
		await wait(0.6); await RenderingServer.frame_post_draw; v.get_texture().get_image().save_png("user://%s.png" % q[0]); v.queue_free()
	var town := SubViewport.new(); town.size = Vector2i(9 * 60, 3 * 64); town.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(town); var g := ColorRect.new(); g.color = Color("86b56e"); g.size = town.size; town.add_child(g)
	for r in 3: for t in 9: _person([2, 1, 0][r], t, 1.6, Vector2((t + 0.5) * 60, (r + 0.92) * 64), town)
	await wait(0.6); await RenderingServer.frame_post_draw; var m := town.get_texture().get_image(); m.save_png("user://worn_town.png"); m.resize(m.get_width() * 3, m.get_height() * 3, Image.INTERPOLATE_NEAREST); m.save_png("user://worn_town3.png")


func _where(path: String, role: int, tier: int) -> void:
	for e in ["", ".bak"]: if FileAccess.file_exists(path + e): DirAccess.remove_absolute(path + e)
	(load("res://main.gd") as GDScript).set("inside", true); var main: Node = load("res://main.tscn").instantiate(); add_child(main); await wait(0.8); var g: Game = main.game; g.made = true; g.me.name = "Wren"; g.me.role = role; g.met.append("grown"); for q: Dictionary in g.first.goals: g.met.append(q.id)
	for k in 9: g.rules.lv[k] = 60 - k * 5
	g.rules.best = 8; g.rules.life = 3e9; g.boosts(); g.feature("events").next = 1e9; main._apply(); main._people(); await wait(0.6); var arm: Armory = g.feature("armory")
	for x: Dictionary in Armory.all: if x.tier == tier and x.kind != Armory.TOWN: arm.own[x.id] = true
	arm.wear_best(); (main.world.people[0] as Person).set_job(Person.Job.REST); main.world.people[0].wait = 60.0; if main.panels.visible: main.panels.shut()
	await wait(1.0); await snap("where_town%d" % role)
	var gl: Guild = g.feature("guild"); gl.create("Iron Wolves", 3, 1); var s := gl.state(); for i in range(1, 5): s._add("p%d" % i, {name = ["Rowan", "Clara", "Mateo", "Hanna"][i - 1], role = i % 3, look = {skin = i, hair = i, tint = i, hat = i, beard = 0, cloak = i * 2, flame = 1, gear = {weapon = 8, helmet = 8, armor = 8}}}, g.now())
	s.renown = GuildState.renown_for(5); s._start(gl.link.me, {n = 2}, g.now()); for b in 3: s._bring(gl.link.me, b, 9999, g.now())
	main._toggle("raid"); await wait(1.0); await snap("where_raid%d" % role); main._toggle("raid"); await wait(0.3); main._toggle("company"); await wait(0.4); (main.panels.find_children("*", "GuildPage", true, false)[0] as GuildPage).turn("members"); await wait(0.8); await snap("where_clan%d" % role); main._toggle("company"); await wait(0.4)
	main._people(); main._show_raid({n = 2, star = 1, cash = 45000.0, bags = 0, at = g.now()}, false); var show_: RaidShow = main.world.show_; show_.rush = 0.0; await wait(0.7); while show_.clock < 7.0 and show_.going: show_.held = 0.0; show_.advance(0.02)
	await RenderingServer.frame_post_draw; await snap("where_show%d" % role)
