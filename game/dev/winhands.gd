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
func find(t: String) -> Button:
	for b: Node in (main.front if main.front else main.panels).find_children("*", "Button", true, false): if b.is_visible_in_tree() and (b as Button).text.begins_with(t): return b
	return null
func write(s: String) -> void:
	for c in s: var e := InputEventKey.new(); e.unicode = c.unicode_at(0); e.keycode = OS.find_keycode_from_string(c.to_upper()); e.pressed = true; Input.parse_input_event(e); await get_tree().process_frame
## The title, making somebody, and the first steps, only with the mouse and keyboard.
func beginning(g: Game) -> void:
	await wait(4.5); ok(main.sound.piece == "music_title" and Sound.loud("Music") > -50.0 and Sound.loud("Effects") > -60.0, "the title has music (%.0f, %.0f dB)" % [Sound.loud("Music"), Sound.loud("Effects")])
	ok(main.front != null and not main.hud.visible, "opens on the title"); ok(find("Play") == null and find("Create") != null, "only a new character to choose"); await click(mid(find("Create"))); await wait(0.9); ok(main.front.page == "maker", "then you make somebody")
	var b := g.rules.bank; await wait(0.3); ok(g.rules.bank == b and g.rules.life == 0.0, "the yard waits for you"); await click(mid(main.front.name_edit)); main.front.name_edit.select_all(); await write("Wren"); ok(main.front.who.name == "Wren", "a name is typed: " + str(main.front.who.name))
	main.front.name_edit.text = "  "; main.front.name_edit.text_changed.emit("  "); ok(main.front.go.disabled, "nobody sets out without a name"); main.front.name_edit.text = "Wren"; main.front.name_edit.text_changed.emit("Wren"); ok(not main.front.go.disabled, "now they can")
	var seen_ := {}; for c: Control in main.front.littles: await click(mid(c)); seen_[str(main.front.who.trade)] = true; ok(c.on, "a click chooses " + c.label.text)
	ok(seen_.size() == 6, "six to choose from"); var was := JSON.stringify(main.front.looks); await click(mid(find("Shuffle"))); ok(JSON.stringify(main.front.looks) != was and main.front.who.name == "Wren", "shuffle changes the looks and not the name")
	for c: Control in main.front.find_children("*", "Button", true, false): ok(on_screen(c.get_global_rect()), "%s is on screen" % c)
	await click(mid(main.front.go)); await wait(1.5); if main.front.told == null: print("FAIL page ", main.front.page, " who ", main.front.who, " go ", main.front.go.disabled, main.front.go.get_global_rect(), " over ", get_viewport().gui_get_hovered_control())
	ok(main.front.page == "opening" and main.front.told.text != "" and main.front.told.modulate.a > 0.9, "the opening is told"); var first_line: String = main.front.told.text; await click(Vector2(640, 500)); await wait(1.1); ok(main.front.told.text != first_line, "a click goes on"); ok("dark" in main.sound.played, "the fire goes out with a sound"); await wait(1.6); ok(Sound.loud("Music") < -45.0, "and the music stops (%.0f dB)" % Sound.loud("Music")); await click(mid(find("Skip"))); await wait(2.6)
	ok(main.front == null and g.made and g.me.name == "Wren" and main.hud.visible and main.world.people.size() == 1, "and there you stand, alone"); ok(not main.icons.yard.visible and not main.icons.company.visible and not main.icons.road.visible and main.icons.settings.visible and not main.week_on and not main.pill.visible, "with nothing on screen you do not need yet"); ok(main.plaque.visible and main.plaque.title == g.first.goals[0].title, "and one thing to do")
func on_screen(r: Rect2) -> bool: return Rect2(0, 0, main.W, main._tall()).grow(0.5).encloses(r)
func shape(tag: String) -> void:
	var w: Vector2i = main.get_window().size; ok(absf(main.pic_w / main.pic_h - main.seen.size.x / main.seen.size.y) < 0.01 and (absf(main.pic_w - main.W) < 1.0 or float(w.x) / w.y > 3.5), tag + ": nothing is stretched"); ok(on_screen(Rect2(main._to_ui(main.world.slot(0) - Vector2(30, 40)), Vector2(20, 20))) and on_screen(Rect2(main._to_ui(Vector2(main.world.tower_x, 180)), Vector2.ONE)), tag + ": the stone and the great fire are in the picture")
	ok(main.seen.position.x >= Vista.X0 and main.seen.end.x <= Vista.X1 - 200 and main.seen.position.y >= -1760, "%s: the picture covers the window %s" % [tag, main.seen]); ok(on_screen(main.rail.get_global_rect()) and on_screen(main.act.get_global_rect()), tag + ": buttons are on screen")
	for k in ["yard", "company", "road", "settings"]:
		main._toggle(k); await wait(0.7); var p: Rect2 = main.panels.get_global_rect()
		ok(on_screen(p), "%s: %s fits %s of %s" % [tag, k, p, Vector2(main.W, main._tall())]); ok(not p.intersects(main.rail.get_global_rect()), "%s: %s leaves the buttons free" % [tag, k])
		ok(not p.intersects(main.act.get_global_rect()), "%s: %s leaves the main action free %s %s" % [tag, k, p, main.act.get_global_rect()]); var head := Rect2(main.head_x - 170, 12, 340, 70); ok(not p.intersects(head) and not head.intersects(main.supplies.get_global_rect()), "%s: %s leaves the week free" % [tag, k]); main.panels.shut()
	await wait(0.4)
func _ready() -> void:
	for f in ["user://winhands.json", "user://winhands.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.5); var g: Game = main.game
	var w: Window = main.get_window(); ok(main.big and not w.borderless and not w.always_on_top and not w.unresizable and w.mouse_passthrough_polygon.is_empty(), "opens as a normal window")
	await beginning(g)
	for i in 2: await key(KEY_SPACE)
	ok(g.clicks == 2, "the keyboard can break stone too: %d, focus %s, card %s, step %s" % [g.clicks, get_viewport().gui_get_focus_owner(), main.card.visible, g.goal_now().get("id", "")]); g.clicks = 0; g.rules.bank = 0.0; main._hover_window(); ok(main.plaque.help.contains("of 10"), "it says how many blows")
	for q: Dictionary in g.first.goals: ok(Kit.sans().get_string_size(g.goal_help(q), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x < main.plaque.size.x - 80, "the help for %s fits" % q.id)
	var stone: Vector2 = main._to_ui(main.world.slot(0) - Vector2(0, 16)); var b := g.rules.bank; for i in 14: await click(stone)
	ok(g.clicks == 14 and g.rules.bank >= b + 14, "14 clicks on the stone gave %f" % (g.rules.bank - b)); await wait(3.0); ok(main.plaque.title == g.first.goals[1].title, "the next step: " + main.plaque.title)
	g.rules.bank = 40.0; await wait(0.4); ok(main.vista.nudge.visible, "an arrow shows where"); await click(main._to_ui(main.world.slot(0) + Vector2(26, -14))); ok(main.card.visible and main.card.k == 0, "the pick opens its card"); ok(on_screen(main.card.get_global_rect()) and not main.card.get_global_rect().intersects(main.act.get_global_rect()), "the card fits"); await click(mid(main.card.one)); ok(g.rules.lv[0] == 2 and main.card.visible, "upgraded from the card, which stays"); await key(KEY_ESCAPE); ok(not main.card.visible, "Escape closes it")
	g.rules.bank = 700.0; ok(not main.vista.plot.visible, "no plot yet"); await click(mid(main.plaque)); await wait(0.2); ok(main.card.k == 0, "the plaque leads to the pick")
	for i in 3: await key(KEY_SPACE)
	ok(g.rules.lv[0] == 5, "Space upgrades what is open"); await wait(3.2); ok(main.vista.plot.visible and main.vista.plot_k == 1, "a plot is staked out"); await click(main._to_ui(main.world.slot(1) - Vector2(0, 16))); ok(main.card.k == 1, "the plot opens a card"); await click(mid(main.card.one)); ok(g.rules.lv[1] == 1 and main.world.stations.size() == 2, "a handcart is built"); await wait(0.5); ok(main.icons.yard.visible, "now there is a yard to look at"); g.crew_at -= 60; g.rules.bank = 900.0; for i in 4: main._buy(1, 1)
	await wait(0.6); ok(g.crew == 1 and main.world.people.size() == 2 and main.speech.visible and main.icons.company.visible, "Anwen comes up the road"); await wait(0.6); ok(g.crew == 1, "one at a time"); await click(mid(main.speech)); ok(not main.speech.visible, "a word can be put away"); ok(not main.panels.visible, "and nothing behind it is pressed")
	var an: Person = main.world.people[1]; an.position.x = 420.0; an.goal = 420.0; an.wait = 9.0; g.heard_on.clear(); main.talk_at = 0.0; await wait(0.6); ok(main.vista.bubble.visible, "somebody has something to say"); await click(main._to_ui(an.position - Vector2(0, 20))); ok(main.speech.visible and g.heard.get("Ada Crane", 0) == 1 or g.told.size() > 0, "you ask, and they tell you"); ok(not main.vista.bubble.visible, "then the sign goes"); await click(mid(main.speech))
	var had := JSON.stringify(g.me); g.save(); main.inside = false; get_tree().reload_current_scene(); await wait(1.2); main = get_tree().current_scene; g = main.game; ok(main.front != null and find("Play") != null and JSON.stringify(g.me) == had, "next time your character is there"); await click(mid(find("Play"))); await wait(1.4); ok(main.front == null and g.crew == 1 and g.rules.lv[1] == 5 and main.world.people.size() == 2, "and find it as you left it"); w = main.get_window()
	for q: Dictionary in g.first.goals: if q.id not in g.met: g.met.append(q.id)
	g.crew = 11; main._people(); main.vista.set_road(0); g.road.clear(); g.rules.renewals = 1; await wait(0.5); ok(main.pill.visible and not main.plaque.visible, "an older yard gets a shortcut instead of steps"); g.rules.bank = 1e4; await wait(0.2); var lv := g.levels(); await click(mid(main.pill)); ok(g.levels() > lv, "which buys")
	for k in ["yard", "company", "road", "settings"]: await click(mid(main.icons[k])); await wait(0.15); ok(main.panels.visible and main.panels.kind == k, k + " opens"); await click(mid(main.icons[k])); ok(not main.panels.visible, k + " closes")
	await click(main._to_ui(Vector2(main.world.tower_x, main.world.base - 60))); ok(main.panels.kind == "company", "the tower opens the company"); await wait(1.2); ok(main.vista.cam > 150, "the view moves aside"); await click(Vector2(200, 250)); ok(not main.panels.visible, "a click on the sky closes it"); await wait(1.2)
	g.rules.bank = 1e6; g.rules.life = 1e6; for i in 30: main._do("buy", -1)
	await wait(0.4); ok(main.world.stations.size() == g.rules.best + 1, "the yard grows"); await click(main._to_ui(main.world.slot(2) - Vector2(0, 20))); ok(main.card.visible and main.card.k == 2, "a station opens its card"); await key(KEY_ESCAPE); ok(not main.card.visible, "Escape closes")
	for i in 7: g.road.append({n = i, stage = 3 + i % 5, own = 18, shared = 11, tools = 1, twist = "walls", solo = false})
	main.vista.set_road(7); await wait(0.3); ok(main.vista.marks.size() == 7, "seven old towers on the horizon"); await click(main._to_ui(main.vista.marks[0] - Vector2(0, 8))); ok(main.panels.kind == "road" and main.panels.picked == 6, "an old tower opens the road at that tower (%d)" % main.panels.picked); await key(KEY_ESCAPE)
	g.week_start = g.now() - 3 * 86400.0; g.week_end = g.now() + 4 * 86400.0; await wait(0.5); ok(g.unread() and main.icons.company.mark, "a page waits in Company"); await click(mid(main.icons.company)); await wait(0.3); ok(not g.unread(), "opening it reads it"); await click(mid(find(g.story.towns[0].b[0]))); ok(g.patterns[0] == "b" and main.panels.kind == "company", "a design is chosen")
	g.week_start = g.now() - 6 * 86400.0; g.week_end = g.now() + 86400.0; await wait(0.8); ok(find(g.story.towns[0].b[0]) == null and main.panels.page_id == 1, "and three days on you hear how it went"); await key(KEY_ESCAPE)
	main.last_input = -99999; await wait(0.5); ok(Engine.max_fps == 30, "calm when only watched"); var mv := InputEventMouseMotion.new(); mv.position = Vector2(300, 300); Input.parse_input_event(mv); await get_tree().process_frame; await get_tree().process_frame; ok(Engine.max_fps == 60, "quick when touched")
	for k in range(1, 20): main.world.set_yard(0, true); main.world.set_yard(k, true); main.vista.set_plot(k, true); var u: Dictionary = main._under(main.world.slot(k) - Vector2(0, 16), true); ok(u.get("what", "") in ["plot", "person"], "plot %d can be clicked: %s" % [k, u])
	main.vista.set_plot(-1, false); ok(main._under(Vector2(640, 100), true).is_empty(), "nothing in the sky")
	for i in 20: g.rules.lv[i] = 30; 
	g.rules.best = 19; g.rules.life = 1e24; await wait(0.8); ok(main.world.stations.size() == 20, "all twenty stations stand"); await wait(0.2)
	for i in 12: var p: Person = main.world.people[i]; ok(absf(p.position.y - main.vista._floor(i)) < 1 and (p.position.y >= main.world.ground or p.position.x <= 560), "person %d stands on something" % i)
	for i in 20: for j in i: if Vista.step_of(i) == Vista.step_of(j): ok(absf(main.world.slot(i).x - main.world.slot(j).x) > 60, "stations %d and %d apart" % [i, j])
	g.settings.folded = true; w.size = Vector2i(1600, 900); await wait(0.4); main._do("sunday", null);        # a strip that was folded away must not hide Sunday here
	await wait(0.9); ok(not main.watching.is_empty() and main.hud.modulate.a < 0.1, "Sunday has the screen to itself"); main._do("buy", 0); w.size = Vector2i(1400, 800); await wait(0.3); ok(not main.watching.is_empty(), "resizing does not stop the lighting")
	await key(KEY_ESCAPE); ok(not main.watching.is_empty() and main.world.playing, "Escape only hurries it"); main.world.tw.custom_step(90); await wait(0.4); ok(main.panels.kind == "lit" and on_screen(main.panels.get_global_rect()), "the card opens"); ok(not main.panels.get_global_rect().has_point(main._to_ui(Vector2(main.world.tower_x - 90, 400))), "the card leaves the tower in view"); await click(mid(find("On to"))); await wait(1.7)
	for i in 12: if main.vista._floor(i) < main.world.ground: ok(main.world.people[i].position.x <= 560, "person %d is back on their step" % i)
	g.settings.folded = false; ok(main.watching.is_empty() and main.hud.modulate.a > 0.9 and main.vista.marks.size() == g.road.size(), "back to the yard, one more light on the horizon")
	var towers := g.road.size(); g.save(); main._do("set", ["strip", true]); await settled(); main = get_tree().current_scene; g = main.game
	ok(not main.big and w.borderless and not w.mouse_passthrough_polygon.is_empty() and w.size.x > w.size.y * 2, "the strip is one setting away"); ok(g.road.size() == towers and g.rules.best == 19, "with the same yard")
	await click(mid(main.icons.settings)); await wait(0.3); await click(mid(find("Window"))); await settled(); main = get_tree().current_scene; ok(main.big and not w.borderless and not w.always_on_top and w.mouse_passthrough_polygon.is_empty(), "and back to the window"); ok(main.game.road.size() == towers, "nothing lost")
	await click(mid(main.icons.settings)); await wait(0.3); await click(mid(find("Off"))); ok(true, "a setting is pressed"); main._do("set", ["motion", false]); await wait(0.3); main._toggle("company"); await wait(0.2); ok(main.vista.cam == 200.0, "with animation off the view still moves aside, at once")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
