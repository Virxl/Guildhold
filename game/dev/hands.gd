extends Node
## Plays with a real mouse and keyboard: godot --path . res://dev/hands.tscn -- --offscreen --save=user://hands.json
var main: Node; var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func click(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at * main.K; e.global_position = e.position; Input.parse_input_event(e); await get_tree().process_frame
	await get_tree().process_frame
func key(k: Key) -> void:
	for down in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down; Input.parse_input_event(e); await get_tree().process_frame
	await get_tree().process_frame
func mid(c: Control) -> Vector2: return c.get_global_rect().get_center()
func find(t: String) -> Button:
	for b: Node in main.panels.find_children("*", "Button", true, false): if b.is_visible_in_tree() and (b as Button).text.begins_with(t): return b
	return null
func near(word: String, t: String) -> Button:        # the button t on the line that starts with word
	for l: Node in main.panels.find_children("*", "Label", true, false): if (l as Label).text == word: for b: Node in l.get_parent().get_children(): if b is Button and (b as Button).text == t: return b
	return null
func levels(g: Game) -> int: return Array(g.rules.lv).reduce(func(a: int, x: int) -> int: return a + x)
func find_buy() -> Button:
	for b: Node in main.panels.find_children("*", "Button", true, false): if b is Kit.Buy and (b as Kit.Buy).kind != "wait": return b
	return null
func _ready() -> void:
	for f in ["user://hands.json", "user://hands.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	main = load("res://main.tscn").instantiate(); add_child(main); await get_tree().create_timer(0.4).timeout
	var g: Game = main.game; var stone: Vector2 = main.pic.position + main.world.slot(0) - Vector2(0, 12)
	var b := g.rules.bank; for i in 14: await click(stone)
	ok(g.clicks == 14 and g.rules.bank >= b + 14, "14 clicks on the stone gave %f" % (g.rules.bank - b)); g.rules.bank = 40.0; await get_tree().create_timer(0.1).timeout; await click(mid(main.pill)); ok(g.rules.lv[0] == 2, "the amber button buys")
	for p in [["yard", main.icons.yard], ["company", main.icons.company], ["road", main.icons.road], ["settings", main.icons.settings]]:
		await click(mid(p[1])); await get_tree().create_timer(0.2).timeout; ok(main.panels.visible and main.panels.kind == p[0], "%s opens" % p[0])
		var r := Rect2(main.panels.position, main.panels.size); ok(Rect2(0, 0, main.W, main._tall()).encloses(r), "%s fits on screen %s" % [p[0], r])
		var poly: PackedVector2Array = main.get_window().mouse_passthrough_polygon; ok(Geometry2D.is_point_in_polygon(r.get_center() * main.K, poly) and not Geometry2D.is_point_in_polygon(Vector2(100, 100), poly), "%s takes clicks, the desktop above does not" % p[0])
		await click(mid(p[1])); ok(not main.panels.visible, "%s closes on a second click" % p[0])
	g.rules.bank = 1e6; await key(KEY_1); ok(main.panels.kind == "yard", "1 opens the yard"); var had: int = levels(g); var up := find_buy(); await click(mid(up)); ok(levels(g) > had, "a level bought from the list")
	had = levels(g); await key(KEY_SPACE); var now_ := levels(g); print("space bought ", now_ - had); await key(KEY_ESCAPE); ok(not main.panels.visible, "Escape closes")
	await click(Vector2(700, 100)); g.crew = 9; g.rules.lv[0] = maxi(g.rules.lv[0], 60); main._people(); g.crew_at -= 50; await get_tree().create_timer(0.6).timeout; ok(main.world.people.size() == 11 and main.said != "", "somebody arrives"); g.crew_at -= 50; await get_tree().create_timer(0.6).timeout; ok(main.world.people.size() == 12, "the company is complete")
	g.rules.charges = 3.2; await get_tree().create_timer(0.4).timeout; b = g.rules.life; await click(mid(main.shifts)); ok(g.rules.life > b and g.rules.charges < 1.0, "shifts are taken")
	await key(KEY_2); await get_tree().create_timer(0.2).timeout; await click(mid(find("Job"))); await get_tree().create_timer(0.2).timeout; await click(mid(main.panels.find_children("*", "Button", true, false)[3])); ok(g.part in Game.PARTS, "a part is chosen: " + g.part); await key(KEY_ESCAPE)
	g.rules.life = 1e10; await get_tree().create_timer(0.4).timeout; await key(KEY_1); await get_tree().create_timer(0.3).timeout; await click(mid(find("Compare"))); await get_tree().create_timer(0.3).timeout; ok(main.panels.kind == "rebuild", "rebuild opens"); await click(mid(main.panels.find_children("*", "Button", true, false)[2])); ok(g.rules.renewals == 1 and g.rules.plan == 2, "rebuilt with plan %d" % g.rules.plan)
	await get_tree().create_timer(0.4).timeout; ok(main.world.stations.size() == g.rules.best + 1, "the yard starts again")
	await click(mid(main.icons.fold)); await get_tree().create_timer(0.2).timeout; ok(g.settings.folded and not main.pic.visible, "the scene folds away"); await click(mid(main.icons.fold)); ok(main.pic.visible, "and comes back")
	# leave in the middle of the Sunday scene: it must play again next time, and pay only once
	main._do("sunday", null); await get_tree().create_timer(1.0).timeout; ok(not main.watching.is_empty() and g.road.size() == 1, "the lighting starts"); g.save()
	var h := Game.new(g.content); h.path = g.path; h.start(); ok(h.unseen == 0 and h.road.size() == 1 and h.rules.tools == g.rules.tools, "an interrupted lighting is kept for next time")
	# watch it to the end, close the card, then miss three weeks: one scene, one card that adds them up
	main._do("buy", 0); main._do("set", ["size", 0]); ok(not main.watching.is_empty() and g.settings.size == 1, "nothing can be changed during the scene")
	main.world.tw.custom_step(90); await get_tree().create_timer(0.4).timeout; ok(main.panels.kind == "lit" and g.unseen == 0, "the card opens, still unseen until it is closed"); await click(mid(find("On to"))); await get_tree().create_timer(1.6).timeout
	ok(main.watching.is_empty() and g.unseen == -1 and main.bar_row.modulate.a > 0.9, "back to the yard"); var tools := g.rules.tools; var marks := g.rules.marks
	main._do("skip", 21 * 86400.0); await get_tree().create_timer(0.3).timeout; ok(g.road.size() == 4 and g.unseen == 1, "three towers while away: %d" % g.road.size())
	main.world.tw.custom_step(90); await get_tree().create_timer(0.5).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/h_weeks.png")
	await click(mid(find("On to"))); await get_tree().create_timer(1.6).timeout; ok(main.watching.is_empty() and g.unseen == -1 and main.world.people.size() == 12 and g.rules.tools >= tools and g.rules.marks >= 0 and marks >= 0, "all three acknowledged")
	await click(mid(main.icons.road)); await get_tree().create_timer(0.3).timeout; await click(mid(find("Watch it"))); await get_tree().create_timer(0.3).timeout; ok(main.watching.get("again", false), "an old lighting replays"); main.world.tw.custom_step(90); await get_tree().create_timer(2.0).timeout; ok(main.watching.is_empty() and g.unseen == -1 and g.road.size() == 4, "a replay pays nothing")
	await click(mid(main.icons.settings)); await get_tree().create_timer(0.3).timeout; await click(mid(near("Animation", "Off"))); ok(not g.settings.motion and main.panels.kind == "settings", "animation off")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
