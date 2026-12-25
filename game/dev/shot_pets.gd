extends Node
## Pictures of the pets: w7.sh pets pics shot_pets [sheet] [town] [page] [--window=1280x720]
## sheet: every pet large, walking, resting and as small as it is in the town. town: beside you, in the window and walking. page: the tab Pets with nothing, with some and with all.
var main: Node
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String, after := 0.6) -> void: await wait(after); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/p_%s.png" % n)
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); DirAccess.make_dir_recursive_absolute("res://shots"); if "sheet" in a: await _sheet()
	if "town" in a or "page" in a: await _game(a)
	print("DONE"); get_tree().quit()


func _sheet() -> void:
	var v := SubViewport.new(); v.size = Vector2i(1500, 1260); v.msaa_2d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v); var bg := ColorRect.new(); bg.color = Color("8fbf6a"); bg.size = Vector2(1500, 1260); v.add_child(bg); var i := 0
	for k: String in Pet.RIGS:
		var at := Vector2(20 + (i % 3) * 495, 210 + int(i / 3) * 310); i += 1
		for q: Array in [[60, 5.6, 0, 0.0], [225, 5.6, 1, 0.0], [385, 5.6, 2, 0.0], [130, 1.9, 0, 80.0], [225, 1.9, 1, 80.0], [310, 1.9, 2, 80.0]]:
			var p := Pet.new().setup(k); p.scale = Vector2.ONE * q[1]; p.position = at + Vector2(q[0], q[3]); v.add_child(p)
			for j in 60: p.step(0.05, 14.0 if q[2] == 1 else 0.0)
			if q[2] == 0: p.low = 0.0; p.still = 0.0; p.t = 0.6; p.step(0.0, 0.0)
	await wait(0.6); await RenderingServer.frame_post_draw; v.get_texture().get_image().save_png("res://shots/p_sheet.png"); v.queue_free()


func _game(a: PackedStringArray) -> void:
	var tag := ""; for x in a: if x.begins_with("--window="): tag = "_" + x.trim_prefix("--window=")
	for f in ["user://w_shot_pets.json", "user://w_shot_pets.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(1.0); var g: Game = main.game; var r := g.rules; var pets: Pets = g.feature("pets")
	g.made = true; g.me.name = "Rowan"; g.me.role = 0; g.settings.sound_vol = 0; g.met.append("grown"); (g.feature("guild") as Guild).create("Iron Wolves", 1, 1); g.clicks = 1300; g.shifts_worked = 23; r.life = 3.4e7; for k in 5: r.lv[k] = [40, 38, 36, 30, 28][k]
	r.rate(); g.yard_high = r.best; g.goal_step(); main.world.set_yard(main._owned(), true); main._people(); main._week(); (g.feature("goals") as Goals).look(); (g.feature("goals") as Goals).collect_all(); await wait(1.0)
	r.lv[5] = 3; r.rate(); main.world.set_yard(6, true); await snap("first" + tag, 1.6)
	if "town" in a:
		for k: String in Pet.RIGS:
			pets.have[k] = 0.0; pets.take(k); var you: Person = main.world.people[0]; you.position.x = 300; you.set_job(Person.Job.WALK); you.goal = 420.0; you.speed = 32.0; await wait(1.5); await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); var m: Vector2 = main._to_ui(you.position) * main.K; im.get_region(Rect2i(int(m.x) - 150, int(m.y) - 110, 300, 150)).save_png("res://shots/p_town_%s.png" % k)
			you.set_job(Person.Job.REST); you.wait = 30.0; you.goal = you.position.x; await wait(3.8); im = get_viewport().get_texture().get_image(); m = main._to_ui(you.position) * main.K; im.get_region(Rect2i(int(m.x) - 150, int(m.y) - 110, 300, 150)).save_png("res://shots/p_rest_%s.png" % k)
		await snap("town" + tag)
	if "page" in a:
		GoalsPanel.tab = 2; main._go("goals"); await snap("page_one" + tag, 1.0); for k: String in ["dog", "cat", "hen", "fox", "spider"]: pets.have[k] = {dog = 1400.0, cat = 200.0, hen = 0.0, fox = 10700.0, spider = 4000.0}[k]
		pets.fresh = {spider = true}; pets._add_up(); pets.serial += 1; main._go("yard"); main._go("goals"); await snap("page_some" + tag, 1.0); for p: Dictionary in Pets.all: pets.have[p.id] = Pets.most()
		pets._add_up(); pets.serial += 1; await snap("page_all" + tag, 1.0)
