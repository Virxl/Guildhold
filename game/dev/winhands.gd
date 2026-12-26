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
## Where the cards of the upgrades are: beside the town, or on the page in the strip.
func shop() -> Shop: return main.side.shop if main.big else main.panels.shop
## A card of the upgrade grid, in view.
func card(id: String) -> Control: shop().point(id); await wait(0.45); return shop().cards[id]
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
	ok(seen_.size() == 3, "three classes to choose from"); var was := JSON.stringify(main.front.looks); for i in 2: await click(mid(find("Shuffle")))
	ok(JSON.stringify(main.front.looks) != was and main.front.who.name == "Wren", "shuffle changes the looks and not the name")
	for c: Control in main.front.find_children("*", "Button", true, false): ok(on_screen(c.get_global_rect()), "%s is on screen" % c)
	await key(KEY_ESCAPE); await wait(0.9); ok(main.front.page == "title", "Escape leads back to the title"); await key(KEY_ENTER); await wait(0.9); ok(main.front.page == "maker", "and Enter makes a character"); main.front.name_edit.text = "Wren"; main.front.name_edit.text_changed.emit("Wren"); await click(mid(main.front.littles[2])); await click(mid(main.front.people[2])); ok(main.front.picked == 2, "a look is chosen")
	await key(KEY_ENTER); await wait(1.5); ok(main.front.page == "opening", "Enter goes on, whatever was clicked last"); if main.front.told == null: print("FAIL page ", main.front.page, " who ", main.front.who, " go ", main.front.go.disabled, main.front.go.get_global_rect(), " over ", get_viewport().gui_get_hovered_control())
	ok(main.front.page == "opening" and main.front.told.text != "" and main.front.told.modulate.a > 0.9, "the opening is told"); var first_line: String = main.front.told.text; await click(Vector2(640, 500)); await wait(1.1); ok(main.front.told.text != first_line, "a click goes on"); ok("dark" in main.sound.played, "the fire goes out with a sound"); await wait(1.6); ok(Sound.loud("Music") < -45.0, "and the music stops (%.0f dB)" % Sound.loud("Music")); await click(mid(find("Skip"))); await wait(2.6)
	ok(main.front == null and g.made and g.me.name == "Wren" and main.hud.visible and main.world.people.size() == 1, "and there you stand, alone"); ok(not main.dock.visible and not main.side.visible and not main.panels.visible and main.icons.settings.visible and not main.shifts.visible and not main.purse.visible or g.rules.bank > 0.0, "with nothing on screen you do not need yet"); ok(main.head.visible and main.head.disabled and main.head.name_.contains("Goblin Chief"), "the raid is named from the start: " + main.head.name_); ok(main.tap.visible and main.tap.big, "and the chest asks to be clicked"); ok(main.plaque.visible and main.plaque.title == g.first.goals[0].title, "and one thing to do")
func on_screen(r: Rect2) -> bool: return Rect2(0, 0, main.W, main._tall()).grow(1.0).encloses(r)
## Everything that lies on the town, as far as it is shown.
func on_town() -> Array: return [main.plaque, main.head, main.shifts, main.tap, main.tracker, main.side].filter(func(c: Control) -> bool: return c.is_visible_in_tree())
## The town fills the window with the chest, the houses and the boss in its free part; nothing covers anything else, and every page fits.
func shape(tag: String) -> void:
	if main.glide and main.glide.is_running(): await wait(0.5)
	ok(absf(main.pic_w / main.pic_h - main.seen.size.x / main.seen.size.y) < 0.01 and (absf(main.pic_w - main.W) < 1.0 or main.W > main._tall() * 2.4), "%s: nothing is stretched %s of %s" % [tag, Vector2(main.pic_w, main.pic_h), main.W]); ok(main.seen.position.x >= Vista.X0 - 1.0 and main.seen.end.x <= Vista.X1 + 1.0 and main.seen.position.y >= -1760, "%s: the picture covers the window %s" % [tag, main.seen])
	var free: Rect2 = main.free_rect().grow(1.0); for k in main.world.stations.size(): var at: Vector2 = main._to_ui(main.world.slot(k) - Vector2(0, 20)); ok(free.has_point(at), "%s: business %d is in sight %s in %s" % [tag, k, at, free])
	ok(free.has_point(main._to_ui(Vector2(main.world.tower_x - 90, main.world.base))) and free.has_point(main._to_ui(Vector2(main.world.tower_x + 90, main.world.base - main.world.tower.top() * main.world.tower.scale.y))), tag + ": and so is all of the boss")
	var all := on_town(); for c: Control in all: ok(on_screen(c.get_global_rect()), "%s: %s is on screen %s" % [tag, c, c.get_global_rect()]); for q: Control in all: ok(c == q or not c.get_global_rect().grow(-0.5).intersects(q.get_global_rect()), "%s: %s and %s are apart" % [tag, c, q])
	for c: Control in [main.top, main.dock]: ok(on_screen(c.get_global_rect()), tag + ": the bar and the dock are on screen")
	for b: Control in main.dock.items.values(): ok(not b.visible or on_screen(b.get_global_rect()), tag + ": every icon is on screen")
	if main.side.visible: ok(main.side.size.x >= main.W * 0.36 or main.upright() or main.W > 1700.0, "%s: the upgrades have their room %s" % [tag, main.side.size]); ok(main.side.get_global_rect().grow(1.0).encloses(Rect2(shop().global_position, shop().size)), tag + ": the upgrades fit")
	for k: String in main.icons:
		if k == "yard" or not main.icons[k].visible: continue
		main._toggle(k); await wait(0.4); var p: Rect2 = main.panels.get_global_rect(); ok(main.panels.visible and main.panels.kind == k and not main.side.visible, "%s: %s opens alone" % [tag, k])
		ok(on_screen(p) and p.position.x >= Dock.WIDE and p.position.y >= Hud.Bar.TALL and on_screen(main.closer.get_global_rect()), "%s: %s lies between the bar and the dock %s" % [tag, k, p]); if k != "settings": ok(main.panels.page.x >= 800.0 and main.panels.page.y >= 590.0, "%s: %s has room %s" % [tag, k, main.panels.page])
		for b: Control in main.panels.find_children("*", "Button", true, false):
			if not b.is_visible_in_tree(): continue
			var x := b.get_global_rect(); var up: Node = b.get_parent(); while up != main.panels and not up is ScrollContainer: up = up.get_parent()
			ok(x.position.x >= p.position.x - 0.5 and x.end.x <= p.end.x + 0.5 and (up is ScrollContainer or (x.position.y >= p.position.y - 0.5 and x.end.y <= p.end.y + 0.5)), "%s: %s, %s is on the page %s" % [tag, k, b, x])
		main._toggle(k); await get_tree().process_frame; ok(not main.panels.visible and main.side.visible, "%s: %s closes, and the upgrades are back" % [tag, k])
func _ready() -> void:
	for f in ["user://winhands.json", "user://winhands.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.5); var g: Game = main.game
	var w: Window = main.get_window(); ok(main.big and not w.borderless and not w.always_on_top and not w.unresizable and w.mouse_passthrough_polygon.is_empty(), "opens as a normal window")
	await beginning(g)
	for i in 2: await key(KEY_SPACE)
	ok(g.clicks == 2, "the keyboard can click the chest too: %d" % g.clicks); await wait(0.3); ok(main.plaque.help.contains("2 of 10"), "it says how many clicks: " + main.plaque.help)
	var most: float = main.plaque.size.x - 80.0; for q: Dictionary in g.first.goals: ok(Kit.sans().get_string_size(g.goal_help(q), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x < most and Kit.serif().get_string_size(q.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x < most, "the words for %s fit" % q.id)
	ok(Kit.sans().get_string_size(Hud.words.goals.train % ["59m 59s", "Defense"], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x < most, "and so do those about training")
	await click(mid(main.tap)); await click(main._to_ui(main.world.slot(0) + Vector2(-16, -14))); ok(g.clicks == 4, "the sign and the chest itself both count (%d)" % g.clicks); for i in 6: await click(mid(main.tap))
	await wait(0.9); ok("pick" == g.goal_now().id and main.plaque.done and not main.tap.big and main.dock.visible and main.side.visible and main.icons.yard.visible and not main.icons.raid.visible, "ten clicks, the step is done, and the upgrades come"); await wait(2.4)
	var clicks: Clicks = g.feature("clicks"); var worth := g.click_worth(); g.rules.bank = 40.0; await wait(0.4); await click(mid(main.plaque)); await wait(0.5); ok(shop().cards.crowbar.asked and on_screen(shop().cards.crowbar.get_global_rect()), "the step leads to the lockpick"); await click(mid(await card("crowbar"))); ok(clicks.level("crowbar") >= 1 and g.click_worth() > worth, "a better lockpick, and a click pays more: %s, then %s" % [worth, g.click_worth()])
	await wait(2.8); ok(g.goal_now().id == "pick5", "then the chest"); g.rules.bank = 24.0; ok(not main.vista.plot.visible, "no plot yet"); await click(mid(main.plaque)); await wait(0.5); await click(mid(await card("s0"))); ok(g.rules.lv[0] >= 2, "a business upgraded from its card"); var l := g.rules.lv[0]; g.rules.bank = g.rules.price(0) * 1.1; await wait(0.3); await key(KEY_SPACE); ok(g.rules.lv[0] > l, "Space buys what the step asks for, whatever was clicked last")
	for i in 5: if g.rules.lv[0] < 5: g.rules.bank = g.rules.price(0) * 1.1; await click(mid(await card("s0")))
	ok(g.rules.lv[0] >= 5, "level 5 (%d)" % g.rules.lv[0]); g.rules.bank = 300.0; await wait(3.2); ok(main.vista.plot.visible and main.vista.plot_k == 1, "a plot is marked"); await click(main._to_ui(main.world.slot(1) - Vector2(0, 16))); await wait(0.5); ok(on_screen(shop().cards.s1.get_global_rect()) and shop().cards.s1.called > 0.0 and g.rules.lv[1] == 0, "the plot leads to its card"); await click(mid(shop().pill)); ok(g.rules.lv[1] >= 1 and main.world.stations.size() == 2, "the button at the foot opens the farm")
	await wait(0.5); ok(not main.shifts.visible, "nobody for quests yet"); for i in Game.QUESTS_FROM: g.rules.bank = 4000.0; if not g.quests_open(): main._do("buy", [1, 1])
	var wagon := g.rules.lv[1]
	await wait(0.6); ok(main.world.people.size() == 1 and main.shifts.visible, "quests come once the town has grown, and nobody else moves in: %d, %s, %d, %s" % [main.world.people.size(), main.shifts.visible, g.upgrades(), g.goal_now().get("id")])
	g.rules.charges = 0.5; await wait(0.4); var had_: float = g.rules.life; ok(main.shifts.n == 0 and main.shifts.b.contains("4") and main.shifts.v > 0.4, "the next quest is on its way, the first ones twice as fast: " + main.shifts.b); g.rules.charges = 2.1; await wait(0.4); ok(main.shifts.n == 2 and main.shifts.a.contains("2") and main.shifts.b.contains(Kit.cash(g.rules.rate() * Rules.JOB_PAYS * g.rules.shift_factor)), "two wait, and it says what one pays: " + main.shifts.b); await click(mid(main.shifts)); ok(g.rules.life > had_ and g.shifts_worked == 2 and not main.coins.all.is_empty(), "both done with one click, and coins fly: %d, %s" % [g.shifts_worked, main.coins.all.size()])
	g.met.append("grown"); main._people(); await wait(2.8); ok(main.icons.raid.visible and not main.head.disabled and main.head.go and main.head.what == "page", "then there is a guild to join"); await click(mid(main.head.button)); await wait(0.3); ok(main.panels.kind == "company" and not main.side.visible, "the sign over the boss leads there"); await click(mid(main.icons.yard)); await wait(0.3); ok(not main.panels.visible and main.side.visible and main.head.visible, "and the dock leads back")
	var c0 := g.clicks; var down := InputEventMouseButton.new(); down.button_index = MOUSE_BUTTON_LEFT; down.pressed = true; down.position = main._to_ui(main.world.slot(0) + Vector2(-16, -14)) * main.K; down.global_position = down.position; Input.parse_input_event(down); await wait(1.6); down = down.duplicate(); down.pressed = false; Input.parse_input_event(down); await wait(0.1); var c1 := g.clicks; ok(c1 - c0 >= 4 and c1 - c0 <= 9, "holding the button goes on clicking: %d" % (c1 - c0)); await wait(0.6); ok(g.clicks == c1, "until you let go"); await click(main._to_ui(main.world.slot(0) + Vector2(-8, -16))); ok(g.clicks == c1 + 1, "and a click is a click again")
	await click(mid(shop().get_node("Close"))); await wait(0.6); ok(not main.side.visible and not main.icons.yard.on, "the upgrades can be put away"); await click(main._to_ui(main.world.slot(0) + Vector2(-8, -16))); ok(g.clicks == c1 + 2, "the town is larger then, and the chest still where you click"); ok(not g.settings.shop, "and that is remembered")
	var had := JSON.stringify(g.me); g.save(); main.inside = false; get_tree().reload_current_scene(); await wait(1.2); main = get_tree().current_scene; g = main.game; ok(main.front != null and find("Play") != null and JSON.stringify(g.me) == had, "next time your character is there"); await click(mid(find("Play"))); await wait(1.4); ok(main.front == null and g.rules.lv[1] == wagon, "as you left it: farm %d" % g.rules.lv[1]); ok(not main.side.visible and main.toasts.all.is_empty(), "with the upgrades put away, and no old news"); await key(KEY_1); await wait(0.5); ok(main.side.visible, "1 brings them back")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
