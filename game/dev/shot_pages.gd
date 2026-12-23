extends Node
## Pictures of every page: check shot_pages --save=user://shotpages.json [start] [pages] [pops] [raid] [strip] [--window=1280x720]
var main: Node; var g: Game; var raid: Raid; var tag := ""
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String, t := 0.7) -> void: await wait(t); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/pg_%s%s.png" % [n, tag])
## A hideout with past targets behind it, and the three strengths at these shares of what the next one asks for.
func stand(past: int, shares: Array, crew := 11) -> void:
	main.over().shut(false); var r := g.rules; r.tools = 0; g.crew = crew; g.road.clear(); raid.reset(); g.patterns.fill("")
	for k in 20: r.lv[k] = maxi(0, 40 - k * 6 + past * 5) if k < 4 + past else 0
	r.lv[0] = maxi(1, r.lv[0]); r.best = 3 + past; r.rate()
	for i in past: raid.stars.append([3, 1, 2, 1, 1, 2, 1, 1, 1, 2, 1, 1][i % 12]); g.road.append({n = i, star = 1, cash = 1000.0, bags = 0, at = g.now() - 90000.0}); r.tools += raid.stars[i]
	g.week_n = past; g.yard_high = r.best; for b in 3: raid.lv[b] = maxi(0, ceili(raid.need(past, b) * shares[b]) - raid.gang(b))
	g.goal_step(); g.boosts(); r.bank = r.rate() * 60.0; r.charges = 2.4; main.world.set_yard(main._owned(), true); main._people(); main._week(); if main.vista: main.vista.set_road(g.road.size()); main.speech.visible = false
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); for x in a: if x.begins_with("--window="): tag = "_" + x.trim_prefix("--window=")
	for f in ["user://shotpages.json", "user://shotpages.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	if "--strip" in a: tag = "_strip"
	DirAccess.make_dir_recursive_absolute("res://shots"); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(1.0)
	g = main.game; raid = g.feature("raid"); g.made = true; g.me.name = "Rowan"; g.me.role = 1; g.clicks = 40; g.shifts_worked = 3; (g.feature("crew") as Crew).opened = true
	if "start" in a: await snap("start"); g.clicks = 12; g.goal_step(); await snap("start2")
	if "pages" in a:
		stand(4, [0.7, 0.9, 0.5])
		await wait(1.5)        # the card pictures of the new levels
		for k: String in ["yard", "raid", "company", "goals", "settings"]: main._toggle(k); await snap(k)
	if "pops" in a:
		stand(4, [0.7, 0.9, 0.5]); g.rules.insight = 40
		main._do("page", "yard"); main.panels.open("class"); await snap("class"); main.panels.open("rebuild"); await snap("rebuild"); main.panels.open("away", {hours = 9.0, supplies = 1e6}); await snap("away"); g.rules.rank = 1; main.panels.open("perks"); await snap("perks")
	if "raid" in a:
		stand(3, [1.1, 1.1, 1.1]); main._do("raid", null); await snap("scene", 3.0); main.world.show_.finish(); await snap("card", 3.0)
	print("DONE"); get_tree().quit()
