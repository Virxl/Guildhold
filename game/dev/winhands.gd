extends Node
## Plays the full window with a real mouse and keyboard: godot --path . res://dev/winhands.tscn -- --offscreen --save=user://winhands.json
var main: Node; var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
## The window is built again: wait for that, however busy the PC is.
func settled() -> void:
	await wait(0.4)
	for i in 60:
		var c := get_tree().current_scene; if c != null and is_instance_valid(c) and (not is_instance_valid(main) or c != main) and c.get("icons") != null: break
		await wait(0.1)
	await wait(0.4)
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func click(at: Vector2) -> void:
	var v := InputEventMouseMotion.new(); v.position = at * main.K; v.global_position = v.position; Input.parse_input_event(v); await get_tree().process_frame
	for down in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at * main.K; e.global_position = e.position; Input.parse_input_event(e); await get_tree().process_frame
	await get_tree().process_frame
func key(k: Key) -> void:
	for down in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down; Input.parse_input_event(e); await get_tree().process_frame
	await get_tree().process_frame
func mid(c: Control) -> Vector2: return c.get_global_rect().get_center()
## What is on top: the floating panel, or the page.
func box() -> Panels: return main.over() if main.over().visible else main.panels
## A card of the upgrade grid, in view.
func card(id: String) -> Control: main.panels.shop.point(id); await wait(0.45); return main.panels.shop.cards[id]
func find(t: String) -> Button:
	for b: Node in (main.front if main.front else box()).find_children("*", "Button", true, false): if b.is_visible_in_tree() and (b as Button).text.begins_with(t): return b
	return null
func write(s: String) -> void:
	for c in s: var e := InputEventKey.new(); e.unicode = c.unicode_at(0); e.keycode = OS.find_keycode_from_string(c.to_upper()); e.pressed = true; Input.parse_input_event(e); await get_tree().process_frame
## The title, making somebody, and the first steps, only with the mouse and keyboard.
func beginning(g: Game) -> void:
	await wait(4.5); ok(main.sound.piece == "music_title" and Sound.loud("Music") > -50.0 and Sound.loud("Effects") > -60.0, "the title has music (%.0f, %.0f dB)" % [Sound.loud("Music"), Sound.loud("Effects")])
	ok(main.front != null and not main.hud.visible, "opens on the title"); ok(find("Play") == null and find("Create") != null, "only a new character to choose"); await click(mid(find("Create"))); await wait(0.9); ok(main.front.page == "maker", "then you make somebody")
	var b := g.rules.bank; await wait(0.3); ok(g.rules.bank == b and g.rules.life == 0.0, "the yard waits for you"); await click(mid(main.front.name_edit)); main.front.name_edit.select_all(); await write("Wren"); ok(main.front.who.name == "Wren", "a name is typed: " + str(main.front.who.name))
	main.front.name_edit.text = "  "; main.front.name_edit.text_changed.emit("  "); ok(main.front.go.disabled, "nobody sets out without a name"); main.front.name_edit.text = "Wren"; main.front.name_edit.text_changed.emit("Wren"); ok(not main.front.go.disabled, "now they can")
	var seen_ := {}; for c: Control in main.front.littles: await click(mid(c)); seen_[int(main.front.who.role)] = true; ok(c.on, "a click chooses " + c.label.text)
	ok(seen_.size() == 3, "three classes to choose from"); var was := JSON.stringify(main.front.looks); await click(mid(find("Shuffle"))); ok(JSON.stringify(main.front.looks) != was and main.front.who.name == "Wren", "shuffle changes the looks and not the name")
	for c: Control in main.front.find_children("*", "Button", true, false): ok(on_screen(c.get_global_rect()), "%s is on screen" % c)
	await click(mid(main.front.go)); await wait(1.5); if main.front.told == null: print("FAIL page ", main.front.page, " who ", main.front.who, " go ", main.front.go.disabled, main.front.go.get_global_rect(), " over ", get_viewport().gui_get_hovered_control())
	ok(main.front.page == "opening" and main.front.told.text != "" and main.front.told.modulate.a > 0.9, "the opening is told"); var first_line: String = main.front.told.text; await click(Vector2(640, 500)); await wait(1.1); ok(main.front.told.text != first_line, "a click goes on"); ok("dark" in main.sound.played, "the fire goes out with a sound"); await wait(1.6); ok(Sound.loud("Music") < -45.0, "and the music stops (%.0f dB)" % Sound.loud("Music")); await click(mid(find("Skip"))); await wait(2.6)
	ok(main.front == null and g.made and g.me.name == "Wren" and main.hud.visible and main.world.people.size() == 1, "and there you stand, alone"); ok(main.icons.yard.visible and not main.icons.company.visible and not main.icons.raid.visible and main.icons.settings.visible and not main.shifts.visible and main.panels.visible and main.panels.kind == "yard", "with nothing on screen you do not need yet"); ok(main.head.visible and main.head.disabled and main.head.name_ == "Dry Creek Payroll", "the raid is named from the start"); ok(main.tap.visible and main.tap.big, "and the strongbox asks to be clicked"); ok(main.plaque.visible and main.plaque.title == g.first.goals[0].title, "and one thing to do")
func on_screen(r: Rect2) -> bool: return Rect2(0, 0, main.W, main._tall()).grow(1.0).encloses(r)
func shape(tag: String) -> void:
	ok(absf(main.pic_w / main.pic_h - main.seen.size.x / main.seen.size.y) < 0.01 and (absf(main.pic_w - main.W + main.SIDE) < 1.0 or main.W > main._tall() * 3.5) and absf(main.pic_h - main.scene_tall()) < 1.0, "%s: nothing is stretched %s" % [tag, Vector2(main.pic_w, main.pic_h)]); ok(on_screen(Rect2(main._to_ui(main.world.slot(0) - Vector2(30, 40)), Vector2(20, 20))) and on_screen(Rect2(main._to_ui(Vector2(main.world.tower_x, 420)), Vector2.ONE)), tag + ": the stone and the great fire are in the picture")
	ok(main.seen.position.x >= Vista.X0 and main.seen.end.x <= Vista.X1 - 200 and main.seen.position.y >= -1760, "%s: the picture covers the window %s" % [tag, main.seen]); ok(on_screen(main.rail.get_global_rect()), tag + ": the menu is on screen")
	var on_: Array = [main.head, main.shifts, main.tap].filter(func(c: Control) -> bool: return c.is_visible_in_tree()); var scene := Rect2(main.SIDE, 0, main.W - main.SIDE, main.scene_tall())
	for c: Control in on_: ok(scene.grow(0.5).encloses(c.get_global_rect()), "%s: %s lies on the picture %s" % [tag, c, c.get_global_rect()]); for q: Control in on_: ok(c == q or not c.get_global_rect().intersects(q.get_global_rect()), "%s: %s and %s are apart" % [tag, c, q])
	if main.tracker.visible: ok(not main.tracker.get_global_rect().intersects(main.rail.get_global_rect()) and main.tracker.get_global_rect().end.x < main.SIDE, tag + ": the goal has its place in the menu")
	for k: String in main.icons:
		if not main.icons[k].visible: continue
		main._toggle(k); await wait(0.5); var p: Rect2 = main.panels.get_global_rect(); var want_ := Rect2(main.SIDE, main.scene_tall() if k == "yard" else 0.0, main.W - main.SIDE, main._tall() - (main.scene_tall() if k == "yard" else 0.0))
		ok(main.panels.visible and main.panels.kind == k and p.position.distance_to(want_.position) < 1.0 and p.size.distance_to(want_.size) < 1.5, "%s: %s fills its place %s, not %s" % [tag, k, want_, p]); ok(on_screen(p), "%s: %s fits" % [tag, k])
		for b: Control in main.panels.find_children("*", "Button", true, false):
			if not b.is_visible_in_tree(): continue
			var x := b.get_global_rect(); var up: Node = b.get_parent(); while up != main.panels and not up is ScrollContainer: up = up.get_parent()
			ok(x.position.x >= p.position.x - 0.5 and x.end.x <= p.end.x + 0.5 and (up is ScrollContainer or (x.position.y >= p.position.y - 0.5 and x.end.y <= p.end.y + 0.5)), "%s: %s, %s is on the page %s" % [tag, k, b, x])
	main._toggle("yard"); await wait(0.3)
func _ready() -> void:
	for f in ["user://winhands.json", "user://winhands.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.5); var g: Game = main.game
	var w: Window = main.get_window(); ok(main.big and not w.borderless and not w.always_on_top and not w.unresizable and w.mouse_passthrough_polygon.is_empty(), "opens as a normal window")
	await beginning(g)
	for i in 2: await key(KEY_SPACE)
	ok(g.clicks == 2, "the keyboard can click the strongbox too: %d" % g.clicks); await wait(0.3); ok(main.plaque.help.contains("2 of 10"), "it says how many clicks: " + main.plaque.help)
	for q: Dictionary in g.first.goals: ok(Kit.sans().get_string_size(g.goal_help(q), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x < 320 and Kit.serif().get_string_size(q.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x < 320, "the words for %s fit" % q.id)
	await click(mid(main.tap)); await click(main._to_ui(main.world.slot(0) + Vector2(-16, -14))); ok(g.clicks == 4, "the sign and the strongbox itself both count (%d)" % g.clicks); for i in 6: await click(mid(main.tap))
	await wait(0.7); ok("pick" == g.goal_now().id and main.plaque.done and not main.tap.big, "ten clicks and the step is done"); await wait(2.4)
	var clicks: Clicks = g.feature("clicks"); var worth := g.click_worth(); g.rules.bank = 40.0; await wait(0.4); await click(mid(main.plaque)); await wait(0.5); ok(main.panels.shop.cards.crowbar.get_global_rect().end.y < main._tall(), "the step leads to the crowbar"); await click(mid(await card("crowbar"))); ok(clicks.level("crowbar") >= 1 and g.click_worth() > worth, "a better crowbar, and a click pays more: %s, then %s" % [worth, g.click_worth()])
	await wait(2.8); ok(g.goal_now().id == "pick5", "then the strongbox"); g.rules.bank = 260.0; ok(not main.vista.plot.visible, "no plot yet"); await click(mid(main.plaque)); await wait(0.5); await click(mid(await card("s0"))); ok(g.rules.lv[0] >= 2, "a business upgraded from its card"); await key(KEY_SPACE); g.rules.bank = 400.0
	for i in 5: if g.rules.lv[0] < 5: await click(mid(await card("s0")))
	ok(g.rules.lv[0] >= 5, "level 5 (%d)" % g.rules.lv[0]); g.rules.bank = 300.0; await wait(3.2); ok(main.vista.plot.visible and main.vista.plot_k == 1, "a plot is marked"); await click(main._to_ui(main.world.slot(1) - Vector2(0, 16))); await wait(0.5); ok(main.panels.shop.cards.s1.get_global_rect().end.y < main._tall() and g.rules.lv[1] == 0, "the plot leads to its card"); await click(mid(await card("s1"))); ok(g.rules.lv[1] >= 1 and main.world.stations.size() == 2, "a wagon is opened")
	await wait(0.5); ok(not main.shifts.visible, "nobody for small jobs yet"); g.crew_at -= 60; g.rules.bank = 900.0; for i in 6: main._do("buy", [1, 1])
	var wagon := g.rules.lv[1]
	await wait(0.6); ok(g.crew == 1 and main.world.people.size() == 2 and main.speech.visible and main.icons.company.visible and main.shifts.visible, "the first one comes up the road, and small jobs with them"); await wait(0.6); ok(g.crew == 1, "one at a time"); await click(mid(main.speech)); ok(not main.speech.visible, "a word can be put away"); ok(main.opener == "yard", "and nothing behind it is pressed")
	var an: Person = main.world.people[1]; an.position.x = 420.0; an.goal = 420.0; an.wait = 9.0; g.heard_on.clear(); main.talk_at = 0.0; await wait(0.6); ok(main.vista.bubble.visible, "somebody has something to say"); await click(main._to_ui(an.position - Vector2(0, 20))); ok(main.speech.visible and g.heard.get("Ada Crane", 0) == 1 or g.told.size() > 0, "you ask, and they tell you"); ok(not main.vista.bubble.visible, "then the sign goes"); await click(mid(main.speech))
	g.rules.charges = 0.5; await wait(0.4); var had_: float = g.rules.life; ok(main.shifts.n == 0 and main.shifts.b.contains("1m 3") and main.shifts.v > 0.4, "the next small job is on its way: " + main.shifts.b); g.rules.charges = 2.1; await wait(0.4); ok(main.shifts.n == 2 and main.shifts.a.contains("2") and main.shifts.b.contains(Kit.cash(g.rules.rate() * Rules.JOB_PAYS * g.rules.shift_factor)), "two wait, and it says what one pays: " + main.shifts.b); await click(mid(main.shifts)); ok(g.rules.life > had_ and g.shifts_worked == 2 and not main.coins.all.is_empty(), "both done with one click, and coins fly")
	g.crew = 3; main._people(); await wait(2.8); ok(main.icons.raid.visible and not main.head.disabled, "with three people the raid opens"); await click(mid(main.head)); await wait(0.3); ok(main.panels.kind == "raid", "the header leads to it"); await click(mid(main.icons.yard)); await wait(0.3); ok(main.panels.kind == "yard" and main.head.visible, "and the menu leads back")
	var c0 := g.clicks; var down := InputEventMouseButton.new(); down.button_index = MOUSE_BUTTON_LEFT; down.pressed = true; down.position = main._to_ui(main.world.slot(0) + Vector2(-16, -14)) * main.K; down.global_position = down.position; Input.parse_input_event(down); await wait(1.6); down = down.duplicate(); down.pressed = false; Input.parse_input_event(down); await wait(0.1); var c1 := g.clicks; ok(c1 - c0 >= 4 and c1 - c0 <= 9, "holding the button goes on clicking: %d" % (c1 - c0)); await wait(0.6); ok(g.clicks == c1, "until you let go"); var by: Person = main.world.people[1]; by.position.x = main.world.slot(0).x; by.goal = by.position.x; by.wait = 9.0; main.talker = 1; await click(main._to_ui(main.world.slot(0) + Vector2(-8, -16))); ok(g.clicks == c1 + 1, "somebody in front of the strongbox does not take the click"); main.talker = -1
	var had := JSON.stringify(g.me); g.save(); main.inside = false; get_tree().reload_current_scene(); await wait(1.2); main = get_tree().current_scene; g = main.game; ok(main.front != null and find("Play") != null and JSON.stringify(g.me) == had, "next time your character is there"); await click(mid(find("Play"))); await wait(1.4); ok(main.front == null and g.crew == 3 and g.rules.lv[1] == wagon, "as you left it: gang %d, wagon %d" % [g.crew, g.rules.lv[1]])
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
