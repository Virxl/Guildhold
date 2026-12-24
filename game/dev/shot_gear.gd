extends Control
## The pictures of ui/gear_icon.gd on one sheet: shot_gear.tscn -- --offscreen sheet [z=72] [dark]. Writes user://shot_gear.png
## Or the page Equipment at three moments, for one place after another: shot_gear.tscn -- --offscreen --save=user://shot_gear.json [--strip] --window=1280x720 at=early,mid,late slots=weapon,ring
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://%s.png" % n); print("SHOT ", ProjectSettings.globalize_path("user://%s.png" % n))
func _ready() -> void:
	var a := {}; for x in OS.get_cmdline_user_args(): a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	if a.has("sheet"): await _sheet(float(a.get("z", "76")), a.has("dark")); get_tree().quit(); return
	for at: String in str(a.get("at", "early,mid,late")).split(","):
		var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = "user://shot_gear.json"; g.reset(); g.made = true; g.me.name = "Wren"; g.me.role = 2; g.met.append("grown"); var r := g.rules; var stage := ["early", "mid", "late"].find(at); g.settings.strip = a.has("--strip")
		for k in [5, 13, 17][stage]: r.lv[k] = 60 - k * 3
		r.best = [4, 12, 16][stage]; r.life = 3e9; g.boosts(); r.bank = r.rate() * [200.0, 1500.0, 5000.0][stage]; g.yard_high = r.best; for q: Dictionary in g.first.goals: g.met.append(q.id)
		(g.feature("guild") as Guild).create("Iron Wolves", 3, 1); var arm: Armory = g.feature("armory"); arm.rng.seed = 5; arm.shifts([9, 150, 700][stage]); g.week_n = [0, 4, 11][stage]
		for n in [0, 3, 11][stage]: for i in [0, 3, 5][stage]: arm.raided({n = n, roll = i * 7 + n})
		for t in range(1, [2, 5, 8][stage]): for x: Dictionary in Armory.all: if x.tier == t and x.boss < 0 and not (t == [1, 4, 7][stage] and x.slot in ["weapon", "boots", "amulet"]) and (x.kind != "town" or t % 2 == 0): arm._gain(x.id)
		g.save(); (load("res://main.gd") as GDScript).set("inside", true); var main: Node = load("res://main.tscn").instantiate(); add_child(main); await wait(1.2)
		for s: String in str(a.get("slots", "weapon,ring")).split(","):
			GearPage.slot = s
			if a.has("--strip"): main._toggle("gear")
			else: main._go("gear")
			await wait(0.7); await snap("gear_%s_%s" % [at, s])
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
