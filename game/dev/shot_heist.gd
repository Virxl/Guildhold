extends Node
## Pictures of the Job tab: check.sh shot_heist --save=user://shot.json     (--strip for the desktop strip, --words=<json> for other names: {content, kinds})
var main: Node; var bad := 0; var n := 0; var strip := false
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func _wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _snap(name_: String) -> void:
	await _wait(0.5); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/h%s%s.png" % [name_, "_strip" if strip else ""])
	var p: Panels = main.panels; if p.visible: ok(Rect2(-1, -1, main.W + 2, main._tall() + 2).encloses(Rect2(p.position, p.size)), "%s fits on the screen: %s" % [name_, p.size]); print("DONE %s %s, scrolls: %s" % [name_, p.size, p.body.get_parent().get_parent() is ScrollContainer])
	for l: Label in main.panels.find_children("*", "Label", true, false): if l.is_visible_in_tree(): ok(l.get_minimum_size().x <= l.size.x + 1.0 or l.clip_text, "%s: too long: %s" % [name_, l.text]); if l.clip_text: ok(Kit.serif().get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x <= l.size.x, "%s: cut off: %s" % [name_, l.text])
	for b: Button in main.panels.find_children("*", "Button", true, false):
		for m: Node in b.get_children(): if m is MarginContainer: ok(m.get_combined_minimum_size().y <= b.size.y + 0.5 and m.get_combined_minimum_size().x <= b.size.x + 0.5, "%s: a card is too small: %s in %s, %s" % [name_, m.get_combined_minimum_size(), b.size, m.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)])
## A click on the first card or button that says this.
func _press(says: String) -> void:
	for b: Button in main.panels.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and (b.text.begins_with(says) or b.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.begins_with(says))):
			var at: Vector2 = b.get_global_rect().get_center() * main.K; var v := InputEventMouseMotion.new(); v.position = at; v.global_position = at; Input.parse_input_event(v); await get_tree().process_frame
			for down in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at; e.global_position = at; Input.parse_input_event(e); await get_tree().process_frame
			await _wait(0.1); return
	ok(false, "no button says " + says)
func _show() -> void:
	if main.panels.visible: main.panels.shut()
	main.panels.tab = 1; main._toggle("company"); await _wait(0.4)
func _ready() -> void:
	for f in ["user://shot.json", "user://shot.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	strip = "--strip" in OS.get_cmdline_user_args(); DirAccess.make_dir_recursive_absolute("res://shots"); seed(4); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await _wait(1.0); var g: Game = main.game; var h: Variant = g.feature("heist"); var c: Variant = g.feature("crew"); var r := g.rules
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--words="): var w: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--words="))); g.content.merge(w.content, true); for i in 5: c.words.kinds[i].name = w.kinds[i]
	# before it opens: only how ready the gang is and where to help
	g.clicks = 10; g.crew = 2; g.started -= 1300.0; g.crew_at = g.now() + 1e6; main.arrived = true; r.lv[0] = 9; r.lv[1] = 7; r.lv[2] = 4; r.best = 2; main._people(); main.world.set_yard(3, true); await _show(); await _snap("1_before"); ok(not h.ready() and not h.seen, "nothing about it yet")
	main.panels.shut(); g.crew = 4; g.started -= 300.0; main._people(); await _wait(0.6); ok(h.ready() and h.mark("company") and main.icons.company.mark, "a mark on the button"); main.panels.tab = 0; main._toggle("company"); await _snap("2_people"); await _press("Job"); ok(h.seen and not h.mark("company"), "looked at"); await _snap("3_first")
	await _press(h.ways()[0].name); ok(h.way == 0, "a click chooses the way"); await _snap("4_empty"); await _press(h.ways()[0].jobs[1].name); ok(h.asking == 1, "a click asks who"); await _snap("5_ask"); await _press(g.content.company[0].name); ok(h.teams[0] == [-1, 1, -1] and h.asking < 0, "Ada opens the safe: %s" % [h.teams[0]]); await _snap("6_one")
	await _press(h.ui.best); ok(not -1 in h.teams[0], "a full team"); await _snap("7_team")
	# five weeks on, everybody here
	main.panels.shut(); g.crew = 11; g.started -= 40 * 86400.0; r.renewals = 6; r.insight = 4000; r.tools = 5; for k in 9: r.lv[k] = 60 - k * 4
	r.best = 8; r._dirty = true; r.twist = "gate"; h.done = 5; g.week_n = 5; g.week_start = g.now() - 4.6 * 86400.0; g.week_end = g.week_start + 7 * 86400.0; c.opened = true; c.all_best(); c.passed(30 * 86400.0, true); r.effort_week = 40.0; h._clear(); main._people(); main._week()
	for i in 6:
		g.week_n = [5, 0, 1, 2, 3, 4][i]; h._clear(); h.choose(i % 3); h.put_best(); if i == 0: h.put(2, 2 if h.teams[0][2] != 2 else 3)
		if i == 5: g.part = "beacon"
		if i == 0: await _show(); ok(main.panels.tab == 0 and not g.unread(), "a question comes first"); await _press("Job"); await _wait(0.4)
		else: await _show()
		await _snap("8_%s" % g.week_info().silhouette)
	h.asking = 1; main.panels.open("company"); await _snap("9_ask"); main.panels.shut()
	# Sunday
	h.put(1, -1); g.road.append({n = g.week_n, stage = 7, own = 9, shared = 10, tools = 1, twist = "gate", solo = false}); h.week(g.road[-1]); main.opener = "lit"; main.panels.open("lit", g.road); await _snap("10_lit"); main.panels.shut(); g.week_n += 1
	for i in 2: g.road.append({n = g.week_n, stage = 7, own = 9, shared = 10, tools = 0, twist = "gate", solo = false}); if i == 1: h.choose(2); h.put_best()
	g.unseen = -1; h.week(g.road[-1]); main.opener = "lit"; main.panels.open("lit", g.road.slice(-1)); await _snap("11_lit"); print("RESULT %d checks, %d failed" % [n, bad]); print("DONE"); get_tree().quit()
