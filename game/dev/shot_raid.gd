extends Node
## Pictures of a game at three moments (early, middle, late) with every panel open, and of a whole raid: pic.sh shot_raid --save=user://shotraid.json [early|middle|late] [raid]
var main: Node
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void: await wait(0.7); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/r_%s.png" % n)
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var when: String = "middle"; for x: String in ["early", "middle", "late"]: if x in a: when = x
	for f in ["user://shotraid.json", "user://shotraid.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	DirAccess.make_dir_recursive_absolute("res://shots"); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(1.0)
	var g: Game = main.game; var r := g.rules; var raid: Raid = g.feature("raid"); g.made = true; g.me.name = "Rowan"; g.me.role = 1; g.clicks = 40; g.shifts_worked = 3
	match when:
		"early": g.crew = 4; for k in 4: r.lv[k] = [22, 14, 9, 3][k]
		"middle": g.crew = 11; for k in 7: r.lv[k] = [40, 38, 36, 30, 28, 20, 4][k]
		"late": g.crew = 11; r.renewals = 6; r.insight = 90000; for k in 14: r.lv[k] = [120, 118, 110, 104, 98, 90, 82, 75, 66, 58, 50, 40, 25, 6][k]
	r.rate(); var past: int = {early = 0, middle = 2, late = 8}[when]
	for i in past: raid.stars.append([3, 3, 2, 2, 1, 2, 1, 1][i]); g.road.append({n = i, star = 1, cash = 1000.0, bags = 0, at = g.now() - 90000.0}); r.tools += 1
	g.week_n = past; g.yard_high = r.best; for b in 3: raid.lv[b] = maxi(0, int(raid.need(past, b) * [0.9, 0.6, 0.75][b]) - raid.gang(b))
	(g.feature("crew") as Crew).opened = true; (g.feature("crew") as Crew).settle(1.0); g.goal_step(); g.boosts(); r.bank = r.rate() * 400.0; r.charges = 2.4; main.world.set_yard(main._owned(), true); main._people(); main._week(); main.vista.set_road(g.road.size()); await wait(0.6)
	if "raid" in a:
		main._do("ready", null); main._do("raid", null); for i in 16: await wait(1.3); await snap("%s_raid_%02d" % [when, i])
	else:
		await snap(when + "_none")
		for k: String in main.icons: if main.icons[k].visible: main._toggle(k); await snap("%s_%s" % [when, k])
		main._toggle("company"); main.panels.open("class"); await snap(when + "_class"); main.panels.shut(); main._do("ready", null); await snap(when + "_ready")
	print("DONE"); get_tree().quit()
