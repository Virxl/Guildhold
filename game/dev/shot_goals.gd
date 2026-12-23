extends Node
## Pictures of the goals: check.sh shot_goals --save=user://shotgoals.json [early|middle|late] [many] [--strip] [--window=1280x720]     many: an old save with everything still to collect.
var main: Node
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String, after := 0.6) -> void: await wait(after); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/g_%s.png" % n)
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var when := "middle"; for x: String in ["early", "middle", "late"]: if x in a: when = x
	for f in ["user://shotgoals.json", "user://shotgoals.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	DirAccess.make_dir_recursive_absolute("res://shots"); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); var tag := when + ("_many" if "many" in a else "") + ("_strip" if "--strip" in a else ""); for x in a: if x.begins_with("--window="): tag += "_" + x.trim_prefix("--window=")
	await wait(1.0); var g: Game = main.game; var r := g.rules; var raid: Raid = g.feature("raid"); var goals: Goals = g.feature("goals"); g.made = true; g.me.name = "Rowan"; g.me.role = 1; g.settings.sounds = 0
	match when:
		"early": g.crew = 3; raid.lv[0] = 1; g.clicks = 130; r.life = 900.0; for k in 2: r.lv[k] = [9, 3][k]
		"middle": g.crew = 11; g.clicks = 840; g.shifts_worked = 23; r.life = 3.4e7; for k in 7: r.lv[k] = [40, 38, 36, 30, 28, 20, 4][k]
		"late": g.crew = 11; g.clicks = 6100; g.shifts_worked = 77; r.life = 7.2e17; r.renewals = 6; r.insight = 90000; for k in 14: r.lv[k] = [120, 118, 110, 104, 98, 90, 82, 75, 66, 58, 50, 40, 25, 6][k]
	r.rate(); var past: int = {early = 0, middle = 2, late = 8}[when]
	for i in past: raid.stars.append([3, 3, 2, 2, 1, 2, 1, 1][i]); g.road.append({n = i, star = 1, cash = 1000.0, bags = 7, at = g.now() - 90000.0}); r.tools += 1
	g.week_n = past; g.yard_high = r.best; if when != "early": for b in 3: raid.lv[b] = maxi(0, int(raid.need(past, b) * [0.9, 0.6, 0.75][b]) - raid.gang(b))
	(g.feature("crew") as Crew).opened = true; if when != "early": (g.feature("crew") as Crew).settle(1.0)
	g.goal_step(); g.boosts(); r.bank = r.rate() * 100.0; r.charges = 2.4; goals.look(); if not "many" in a: goals.collect_all()
	main.world.set_yard(main._owned(), true); main._people(); main._week(); main.speech.visible = false; if main.big: main.vista.set_road(g.road.size())
	if "many" not in a and main.big: await snap(tag + "_quiet", 1.0); main._speak(1, "I hear you want to beat the Goblin Chief. I know locks and wards. I can start today."); await snap(tag + "_speech"); main.speech.visible = false
	if "many" not in a and when != "early": g.shifts_worked += 2; g.clicks += 260
	await snap(tag + "_lit"); main._toggle("goals"); await snap(tag + "_panel"); var p: GoalsPanel = main.panels.find_children("*", "GoalsPanel", true, false)[0]
	if p.rows[0].button.visible: p.rows[0].button.pressed.emit(); for i in 5: await snap("%s_one%d" % [tag, i], 0.05)
	if p.all.visible: await wait(1.6); p.all.pressed.emit(); for i in 5: await snap("%s_all%d" % [tag, i], 0.05)
	p.bar.scroll_vertical = 9999; await snap(tag + "_panel_end", 1.6)
	if main.big: g.clicks += 5000; g.shifts_worked += 30; main._go("yard"); await wait(0.6); main.tracker._press(); for i in 4: await snap("%s_take%d" % [tag, i], 0.05)
	print("DONE"); get_tree().quit()
