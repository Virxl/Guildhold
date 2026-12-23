extends Node
## Pictures of the guild hall: wt.sh hall check shot_hall --save=user://shothall.json [first] [later] [up] [members] [away] [full] [--strip] [--window=1280x720]
var main: Node; var g: Game; var h: Hall; var tag := ""
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String, t := 0.8) -> void: await wait(t); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/hall_%s%s.png" % [n, tag])
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); for x in a: if x.begins_with("--window="): tag = "_" + x.trim_prefix("--window=")
	for f in ["user://shothall.json", "user://shothall.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	if "--strip" in a: tag = "_strip"
	DirAccess.make_dir_recursive_absolute("res://shots"); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(1.0)
	g = main.game; h = g.feature("hall"); h.rng.seed = 7; g.made = true; g.me.name = "Rowan"; g.me.role = 1; g.clicks = 40; g.shifts_worked = 3; g.crew = 4; g.crew_at = g.now() + 9e6; for k in 5: g.rules.lv[k] = [22, 16, 12, 9, 4][k]
	g.rules.best = 4; g.week_n = 1; (g.feature("raid") as Raid).stars.append(1); g.road.append({n = 0, star = 1, cash = 1000.0, bags = 0, at = g.now()}); g.goal_step(); g.boosts(); main.world.set_yard(main._owned(), true); main._people(); main._week(); main.speech.visible = false; g.rules.bank = g.rules.rate() * 200.0
	if "first" in a: main._toggle("company"); await snap("first"); var p: HallPage = main.panels.find_children("*", "HallPage", true, false)[0]; p.donate(0); await snap("first_up", 1.0); await snap("first_after", 3.2); main._toggle("yard")
	h._open(); g.crew = 11; main._people(); for i in 11: h.given[i] = 14 + i * 5 % 13
	for k in 6: h.lv[k] = [5, 4, 3, 4, 2, 3][k]; h.mine[k] = [18, 12, 13, 6, 7, 3][k]; h.others[k] = [50, 22, 21, 50, 6, 26][k]; h.mine_all[k] = 60 + k * 7; h.others_all[k] = 130 + k * 9
	h.heat[1] = 14.0; h.heat[0] = 3.0; g.boosts(); g.skip += 40000.0; g.advance(g.now()); g.rules.bank = h.price(3) * 14.0
	if "later" in a: main._toggle("company"); await snap("later")
	if "up" in a:
		if main.opener != "company": main._toggle("company")
		h.mine[1] = 24; h.others[1] = 50; h.heat[1] = 0.0; h.version += 1; await wait(0.4); var p: HallPage = main.panels.find_children("*", "HallPage", true, false)[0]; p.donate(2); p.donate(1); await snap("up", 0.55)
	if "members" in a: h.tab = "members"; main.panels.open("company"); await snap("members")
	if "away" in a: h.gone = {n = 17, up = [4]}; main.panels.open("away", {hours = 9.0, supplies = 1e6}); await snap("away", 1.6); main.over().shut()
	if "full" in a: h.lv.fill(10); h.lv[2] = 9; h.mine[2] = 118; h.others[2] = 330; h.tab = "hall"; h.version += 1; main.panels.open("company"); await snap("full")
	print("DONE"); get_tree().quit()
