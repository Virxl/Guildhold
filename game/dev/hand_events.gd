extends Node
## What comes by, with a real mouse and keyboard: check.sh hand_events --save=user://hand_events.json
var main: Node; var g: Game; var e: Events; var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func move(at: Vector2) -> void: var v := InputEventMouseMotion.new(); v.position = at * main.K; v.global_position = v.position; Input.parse_input_event(v); await get_tree().process_frame; await get_tree().process_frame
func click(at: Vector2) -> void:
	await move(at)
	for down in [true, false]: var c := InputEventMouseButton.new(); c.button_index = MOUSE_BUTTON_LEFT; c.pressed = down; c.position = at * main.K; c.global_position = c.position; Input.parse_input_event(c); await get_tree().process_frame
	await get_tree().process_frame; await get_tree().process_frame
func key(k: Key) -> void:
	for down in [true, false]: var c := InputEventKey.new(); c.keycode = k; c.physical_keycode = k; c.pressed = down; Input.parse_input_event(c); await get_tree().process_frame
	await get_tree().process_frame; await get_tree().process_frame
func spot() -> Vector2: return main._to_ui(main.visits.visitor.position - Vector2(6, 14))
func come(k: String) -> void:
	main.speech.visible = false; main.talker = -1; main.vista.set_talker(null); e.boost = {}; e._come(k); if k == "hand": e.now.who = 5
	await get_tree().process_frame; await get_tree().process_frame; main.visits.visitor.position.x = Visitor.STOP.x - 1.0; await wait(0.3)
func _ready() -> void:
	for f in ["user://hand_events.json", "user://hand_events.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var a := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); a.path = "user://hand_events.json"; a.start(); a.begin({name = "Rowan", company = "The Long Watch", role = 2, skin = 3, hair = 4, tint = 5, hat = 0, beard = 0, cloak = 7, flame = 1}); a.crew = 7; a.rules.best = 6; for i in 7: a.rules.lv[i] = 12
	for q: Dictionary in a.first.goals: a.met.append(q.id)
	a.rules.bank = 3e5; a.clicks = 20; a.yard_high = 8; a.crew_at = a.now(); a.told.append_array(["midnight", "early", "first_night"]); a.save()
	main = load("res://main.tscn").instantiate(); main.slot = -1; main.inside = true; add_child(main); await wait(0.6); main.talk_at = 9e12; g = main.game; e = g.feature("events"); e.open = 5000.0; e.next = 400.0; ok(not main.visits.showing() and not main.visits.visitor.visible, "an empty road")
	e._come("cart"); await wait(0.4); ok(main.visits.visitor.state == "in" and not main.visits.sign_.visible, "a cart rolls in"); await click(spot()); ok(not e.now.is_empty(), "not to be had on the way"); main.pop.shut(); main._go("yard"); await come("cart")
	ok(main.visits.sign_.visible and not main.vista.nudge.visible, "one sign at a time"); var u: Dictionary = main._under(main._to_world(spot()), true); ok(u.get("what", "") == "visit" and u.say == e.hint() and u.at.y < main.visits.sign_.position.y - 10, "the pointer says what it is: %s" % u); var b := g.rules.bank; await click(spot()); ok(e.now.is_empty() and g.rules.bank > b + 70.0 * g.rules.rate(), "one click unloads it"); b = g.rules.bank; await click(spot()); ok(g.rules.bank - b < 3.0 * g.rules.rate(), "more clicks do nothing"); await wait(0.2)
	await come("soup"); await key(KEY_E); ok(e.now.is_empty() and main.visits.line.text.contains("50%"), "the keyboard takes it, and a line says so: " + main.visits.line.text); ok(not main.visits.line.get_global_rect().intersects(main.head.get_global_rect()) and main.visits.line.get_global_rect().end.y < main.scene_tall(), "the line has its place on the picture")
	await come("trader"); main.vista.bubble.visible = true; main.talker = 3; await wait(0.2); ok(not main.visits.sign_.visible, "the crew's sign comes first"); main.talker = -1; await wait(0.4); ok(main.visits.sign_.visible, "then this one")
	await click(spot()); var o: Control = main.visits.offer; ok(o.visible and not e.now.is_empty(), "a trader asks"); await wait(0.3); var r := o.get_global_rect(); ok([main.head, main.shifts, main.rail].all(func(c: Control) -> bool: return not c.visible or not r.intersects(c.get_global_rect())) and r.end.y < main._tall(), "the offer covers no buttons %s" % r)
	for q: Button in o.both: ok(Kit.sans().get_string_size(q.b, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x <= q.size.x - 28, "fits: " + q.b)
	await key(KEY_ESCAPE); ok(not o.visible and not e.now.is_empty(), "Escape puts it off"); await click(spot()); await click(o.both[1].get_global_rect().get_center()); ok(not o.visible and e.boost.get("kind", "") == "trader", "the second choice is what you get")
	await come("hand"); await key(KEY_E); ok(o.visible and get_viewport().gui_get_focus_owner() == o.both[0], "the keyboard is on the first choice"); var lv := g.levels(); await key(KEY_DOWN); await key(KEY_SPACE); ok(e.kept > 0.0 and g.levels() == lv, "down and Space take the second, and buy nothing (%s)" % e.kept)
	await come("loan"); await key(KEY_E); g.rules.bank = 0.0; for i in 7: g.rules.lv[i] = 1
	await wait(0.1); ok(not o.both[0].disabled or o.visible, "poor"); await key(KEY_3); ok(not o.visible and main.panels.kind == "company", "a page takes its place"); await key(KEY_1)
	main.visits.press(); ok(o.visible, "it asks again"); main._speak(2, "Hello."); await wait(0.1); ok(main.speech.visible and not main.speech.get_global_rect().intersects(o.get_global_rect()), "the crew speaks beside it"); o.shut(); main.speech.visible = false; e._leave(); await wait(0.4); ok(main.visits.visitor.state != "here" and not main.visits.sign_.visible, "who is not wanted leaves")
	e.away = 40000.0; g.skip += 40000.0; main._returned(g.visit()); await wait(0.3); ok(main.pop.kind == "away" and e.now.back and main.pop.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == e.data.away), "coming back: the card tells of the cart"); main.pop.shut(); main.speech.visible = false; await wait(0.2)
	main._do("set", ["motion", false]); await wait(0.3); await come("planks"); await key(KEY_E); await wait(0.1); ok(not main.visits.visitor.visible, "without motion it is simply gone"); await come("wheel"); ok(main.visits.sign_.visible, "or simply there")
	g.unseen = -1; main._do("ready", null); main._do("raid", null); await wait(0.6); ok(not main.watching.is_empty() and not main.visits.visitor.visible and not main.visits.sign_.visible and e.hold, "a raid has the road to itself"); b = g.rules.life; await key(KEY_E); ok(not main.visits.offer.visible, "no keys either")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
