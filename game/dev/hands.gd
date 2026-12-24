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
func wait(t: float) -> void: await get_tree().create_timer(t).timeout
func snap(k: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://h_%s.png" % k)
func mid(c: Control) -> Vector2: return c.get_global_rect().get_center()
func find(t: String) -> Button:
	for b: Node in main.panels.find_children("*", "Button", true, false): if b.is_visible_in_tree() and (b as Button).text.begins_with(t): return b
	return null
func levels(g: Game) -> int: return Array(g.rules.lv).reduce(func(a: int, x: int) -> int: return a + x)
func _ready() -> void:
	for f in ["user://hands.json", "user://hands.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await get_tree().create_timer(0.4).timeout
	var g: Game = main.game; var stone: Vector2 = main.pic.position + main.world.slot(0) - Vector2(0, 12)
	var b := g.rules.bank; for i in 14: await click(stone)
	ok(g.clicks == 14 and g.rules.bank >= b + 14, "14 clicks on the strongbox gave %f" % (g.rules.bank - b)); g.rules.bank = 40.0; await wait(0.1); await click(mid(main.pill)); ok(g.rules.lv[0] == 2, "the amber button buys"); ok(not main.clock.visible, "no raid yet")
	g.met.append("grown"); g.made = true; g.road.append({n = 0, star = 1, cash = 100.0, bags = 0, at = g.now()}); g.week_n = 1; var raid: Raid = g.feature("raid"); (g.feature("guild") as Guild).create("Iron Wolves", 1, 1); g.boosts(); main._people(); g.rules.lv[0] = 60; g.rules.life = 100.0; await wait(0.5); ok(main.clock.visible and main.clock.text != "", "the bar says what the raid needs: " + main.clock.text)
	for k: String in main.icons:
		if k == "fold": continue
		await click(mid(main.icons[k])); await wait(0.2); ok(main.panels.visible and main.panels.kind == k, "%s opens" % k)
		var r := Rect2(main.panels.position, main.panels.size); ok(Rect2(0, 0, main.W, main._tall()).encloses(r), "%s fits on screen %s" % [k, r]); ok(Rect2(0, 0, main.W, main._tall()).encloses(main.icons[k].get_global_rect()), "its button too")
		var poly: PackedVector2Array = main.get_window().mouse_passthrough_polygon; ok(Geometry2D.is_point_in_polygon(r.get_center() * main.K, poly) and not Geometry2D.is_point_in_polygon(Vector2(100, 100), poly), "%s takes clicks, the desktop above does not" % k); await snap(k)
		await click(mid(main.icons[k])); ok(not main.panels.visible, "%s closes on a second click" % k)
	await click(mid(main.clock)); ok(main.panels.kind == "raid", "the raid opens from the bar"); await key(KEY_ESCAPE)
	g.rules.bank = 1e30; await key(KEY_1); ok(main.panels.kind == "yard", "1 opens the upgrades"); await wait(0.3); var had: int = levels(g); main.panels.shop.point("s0"); await wait(0.4); await click(mid(main.panels.shop.cards.s0)); ok(levels(g) > had, "a level bought from its card"); await key(KEY_ESCAPE); ok(not main.panels.visible, "Escape closes")
	g.rules.charges = 3.2; await wait(0.4); b = g.rules.life; await click(mid(main.shifts)); ok(g.rules.life > b and g.rules.charges < 1.0, "small jobs are done"); await wait(0.4); ok(main.shifts.visible and main.shifts.n == 0, "and the next one is on its way")
	g.rules.life = Rules.RANK_GOLD[0] * 1.1; await wait(0.4); await key(KEY_1); await wait(0.3); main.panels.shop.roll.go(0.0, false); await wait(0.4); await click(mid(main.panels.shop.move)); await wait(0.3); ok(main.panels.kind == "rebuild", "the move opens"); main.panels.wants.emit("rebuild", null); await wait(0.3); ok(g.rules.rank == 1 and main.panels.kind == "perks", "moved, and there are perks to choose"); await snap("perks"); await key(KEY_ESCAPE)
	await click(mid(main.icons.fold)); await wait(0.2); ok(g.settings.folded and not main.pic.visible, "the scene folds away"); await click(mid(main.icons.fold)); ok(main.pic.visible, "and comes back")
	# a raid: its cash is yours at once, and the scene plays again next time if you leave in the middle
	raid.start(0); await wait(0.4); await snap("supplies"); for part in 3: raid.state()._bring(raid.guild().link.me, part, 9999, g.now())
	raid.state().raid.hp = 1.0; await wait(0.4); ok(main.clock.text.begins_with("Attack"), "the bar says you can attack: " + main.clock.text); await snap("ready"); main._do("attack", null); await wait(1.0); ok(not main.watching.is_empty() and g.road.size() == 2, "the raid goes on"); g.save()
	var h := Game.new(g.content); h.path = g.path; h.start(); ok(h.unseen == 1 and h.road.size() == 2, "an interrupted raid is kept for next time"); main._do("buy", [0, 1]); main._do("set", ["size", 0]); ok(not main.watching.is_empty() and g.settings.size == 1, "nothing can be changed during the scene")
	for i in 80:
		if main.panels.visible: break
		if main.world.show_: main.world.show_.finish()
		await wait(0.1)
	ok(main.panels.kind == "lit" and g.unseen == 1, "the card opens, still unseen until it is closed"); main.panels.shut(); await wait(1.8); ok(main.watching.is_empty() and g.unseen == -1 and main.bar_row.modulate.a > 0.9, "back to the hideout")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
