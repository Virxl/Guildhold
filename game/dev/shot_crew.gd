extends Node
## Pictures of the crew at their stations: check.sh shot_crew --save=user://shot.json
var main: Node; var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func _find(t: String) -> Button:
	for b: Node in main.panels.find_children("*", "Button", true, false): if b.is_visible_in_tree() and (b as Button).text.begins_with(t): return b
	return null
func _click(c: Control) -> void:
	var at: Vector2 = c.get_global_rect().get_center() * main.K; var v := InputEventMouseMotion.new(); v.position = at; v.global_position = at; Input.parse_input_event(v); await get_tree().process_frame
	for down in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at; e.global_position = at; Input.parse_input_event(e); await get_tree().process_frame
	for i in 3: await get_tree().process_frame
func _ready() -> void:
	for f in ["user://shot.json", "user://shot.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	DirAccess.make_dir_recursive_absolute("res://shots"); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await _wait(1.0); var g: Game = main.game; var c: Variant = g.feature("crew"); var r: Rules = g.rules
	# twenty-one minutes in: five people, three stations
	g.started -= 1250.0; g.crew = 5; g.crew_at = g.now() + 600.0; g.clicks = 10; main.arrived = true; r.lv[0] = 6; r.lv[1] = 5; r.lv[2] = 4; r.bank = 60.0; main._people(); main.world.set_yard(3, true); g.feature("crew").passed(1.0, true); main.panels.tab = 0; await _wait(1.0); await _snap("k1_mark")
	main._toggle("company"); await _wait(0.6); await _snap("k2_first"); ok(not c.begun and c.seen and not c.mark("company"), "opened and looked at")
	var cells: Array = main.panels.find_children("*", "GridContainer", true, false)[0].get_children(); await _click(cells[0]); ok(c._who == -1, "your own row does nothing"); await _click(cells[2]); ok(c._who == 1, "a click opens a person"); await _wait(0.6); await _snap("k3_first_person"); await _click(_find("Back to")); ok(c._who == -1, "and back"); await _click(_find("Put everyone")); ok(c.begun and c.posts().size() == 3, "one button puts them to work"); await _wait(0.6); await _snap("k4_sorted"); main.panels.shut()
	# weeks later
	g.crew = 11; r.renewals = 4; r.insight = 4000; r.tools = 5; r.bank = 1e14; r.life = 4e12; g.week_n = 2; g.week_start = g.now() - 4.6 * 86400.0; g.week_end = g.week_start + 7 * 86400.0
	for i in 200: main._do("buy", -1)
	main._people(); main._week(); c.passed(9 * 86400.0, true); c.choose(7, 0); c.choose(8, 0); await _wait(14.0); await _snap("k5_yard")
	main._toggle("company"); await _wait(1.4); await _snap("k6_company"); await _click(main.panels.find_children("*", "GridContainer", true, false)[0].get_child(8)); ok(c._who == 7, "Ike"); await _wait(0.6);
	await _click(_find("Let Ike")); ok(c.pins[7] == -1, "let go"); var rows: Array = main.panels.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.has_meta("side")); await _click(rows[0]); ok(c.pins[7] == 0 and c.kind_of[c.at[7]] == 0, "a click chooses the work"); await _wait(0.6); await _snap("k7_person"); c._show(0, main.panels); await _wait(0.6); await _snap("k8_mason"); main.panels.shut()
	main._do("skip", 26 * 3600.0); await _wait(0.8); await _snap("k9_away"); main._do("set", ["motion", false]); c.choose(1, 4); await _wait(1.0); await _snap("k10_still"); print("RESULT %d checks, %d failed" % [n, bad]); print("DONE stations ", r.best + 1); get_tree().quit()
func _wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % n)
