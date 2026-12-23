extends Node
## Pictures of the rebuild panel and the perks, and a click on every kind of button: check.sh shot_perks --save=user://shot.json
var main: Node
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void: await wait(0.9); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/p%s.png" % n)
func press(t: String) -> void:
	for b: Node in main.panels.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with(t) or (b is Kit.Buy and b.a.begins_with(t)) or b.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.begins_with(t)): b.pressed.emit(); await get_tree().process_frame; return
	print("FAIL no button ", t)
func ok(c: bool, what: String) -> void: if not c: print("FAIL ", what)
func _ready() -> void:
	for f in ["user://shot.json", "user://shot.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	DirAccess.make_dir_recursive_absolute("res://shots"); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(1.5); var g: Game = main.game; var r := g.rules; var p: Perks = g.feature("perks")
	g.crew = 11; g.made = true; r.life = 9e9; for k in 7: r.lv[k] = [40, 40, 38, 36, 30, 20, 4][k]
	r.bank = 1e6; await wait(0.5); main._toggle("yard"); await snap("1_first_ready"); main.panels.open("rebuild"); await snap("2_first_rebuild"); main._do("rebuild", 3); await wait(0.5); main._toggle("yard"); await snap("3_yard_after"); main.panels.open("perks"); await snap("4_perks_first")
	r.renewals = 23; r.insight = 5000000; r.life = 1e25; for k in 14: r.lv[k] = [190, 180, 170, 160, 150, 140, 130, 120, 110, 90, 70, 60, 30, 8][k]
	r.bank = 1e14; for id_: String in ["fresh", "fresh", "first", "start", "keep", "keep", "wide", "wide", "deep"]: p.learn(id_)
	p.tab = 0; main.panels.open("perks"); await snap("5_perks_yard"); p.tab = 1; main.panels.open("perks"); await snap("6_perks_away"); p.tab = 2; main.panels.open("perks"); await snap("7_perks_stations"); main.panels.open("rebuild"); await wait(1.0); await snap("8_rebuild_later"); p.learn("second"); p.second = 1; main.panels.open("rebuild"); await snap("9_two_plans"); main.panels.open("yard"); await snap("10_yard_ready")
	main.panels.open("yard"); await press("Perks"); ok(main.panels.kind == "perks", "the yard leads to the perks"); await press("Time away"); var had := p.left(); await press("Get it"); ok(p.left() == had - 2 and int(p.levels.night) == 1 and main.panels.kind == "perks", "a click gets a perk"); await press("Take all"); ok(p.spent() == 0 and p.left() == 46, "and gives them back");
	p.learn("second"); await press("Back to the move"); ok(main.panels.kind == "rebuild", "back"); await press("Cheaper"); ok(p.second == 3 and r.renewals == 23, "the first plan is only marked"); await press("Cheaper"); ok(p.second == 0, "and can be unmarked"); await press("Focus"); await press("Better"); ok(r.renewals == 24 and r.plan == 1 and r.plan2 == 2 and not main.panels.visible, "the second one rebuilds"); print("DONE"); get_tree().quit()
