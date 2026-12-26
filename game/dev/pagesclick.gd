extends "res://dev/winhands.gd"
## The gang, the settings and the floating panels with a real mouse, in the window and in the strip: check pagesclick --save=user://pagesclick.json
func page(what: String, on: Node) -> Node: var l: Array = on.find_children("*", what, true, false); return l[0] if not l.is_empty() else null
func press(word: String, on: Node) -> void:        # the card or button with this on it
	for c: Node in on.find_children("*", "", true, false):
		if not (c is Label or c is Button) or not c.is_visible_in_tree() or c.get("text") != word: continue
		await click(mid(c)); return
	ok(false, "nothing says " + word)
## Every word is inside its card, and every card inside the panel.
func tidy(what: String, on: Panels) -> void:
	await wait(0.4); ok(on_screen(on.get_global_rect()), "%s is on screen: %s" % [what, on.get_global_rect()])
	for t: PageBits.Tiles in on.find_children("*", "", true, false).filter(func(c: Node) -> bool: return c is PageBits.Tiles):
		for c in t.order:
			ok(absf(c.size.y - (t.tall if not t is GoalsPanel.Board else t.large if t.order.find(c) < GoalsPanel.FIRST else t.small)) < 1.5, "%s: a card is as tall as the others: %s" % [what, c.size])
			for l: Label in c.find_children("*", "Label", true, false): if l.is_visible_in_tree() and l.text != "": ok(c.get_global_rect().grow(-3.0).encloses(l.get_global_rect()) and l.get_line_count() <= l.get_visible_line_count() and l.get_combined_minimum_size().x <= l.size.x + 0.5, "%s: \"%s\" fits its card" % [what, l.text])
			if c is Button: ok(on.get_global_rect().encloses(c.get_global_rect()), what + ": the whole card is in view")
func _ready() -> void:
	for f in ["user://pagesclick.json", "user://pagesclick.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	(load("res://main.gd") as GDScript).set("inside", true); await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.8); var g: Game = main.game; var crew: Crew = g.feature("crew")
	g.made = true; g.me.name = "Wren"; g.met.append("grown"); g.feature("events").next = 1e9; g.rules.lv[0] = 12; g.rules.lv[1] = 6; g.rules.best = 1; g.rules.rate(); g.goal_step(); main._people(); main._icons()
	# your class, from your face in the bar
	var who := g.me.role as int; await click(mid(main.top.who)); await wait(0.3); ok(main.pop.visible and main.pop.kind == "class", "your face leads to the classes"); await tidy("the classes", main.pop); await press("Knight", main.pop); await wait(0.4); ok(g.me.role == 2 and who != 2 and not main.pop.visible, "one click changes it")
	# the small movements stop when Animations is off
	var c := Control.new(); main.add_child(c); main.world.set_motion(false); Kit.arrive(c); ok(not Kit.motion and c.modulate.a == 1.0 and not c.offset_transform_enabled, "without animations a page is simply there"); main.world.set_motion(true); Kit.arrive(c); ok(Kit.motion and c.modulate.a == 0.0, "with them it comes in"); await wait(0.25); ok(c.modulate.a == 1.0 and not c.offset_transform_enabled, "and stands still a moment later"); c.queue_free()
	# settings
	await click(mid(main.icons.settings)); await wait(0.4); await press("Off", main.panels); await wait(0.3); ok(not g.settings.mute and main.panels.kind == "settings" and main.panels.body.modulate.a == 1.0, "a setting changes without a blink"); await press("Game", main.panels); await wait(0.3); ok(find("+1 hour") != null, "the rest is there"); main.panels.part = "sound"
	# the floating panels
	g.boosts(); g.rules.charges = 2.0; var paid := g.rules.life; main.panels.open("away", {hours = 9.0, supplies = 1.0e6}); await tidy("welcome back", main.pop); await wait(1.4); ok(main.pop.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "+" + Kit.cash(1.0e6)), "it counts up to what you got"); ok(find("Collect all") == null, "one gold button"); await click(mid(find("Continue"))); await wait(0.3); ok(not main.pop.visible and g.rules.life > paid and g.rules.charges < 1.0, "one button takes everything that waited")
	main.panels.open("away", {hours = 9.0, supplies = 1.0e6}); await wait(0.5); await click(mid(find("Continue"))); ok(not main.pop.visible, "with nothing to take it says Continue")
	# straight to what is ready, the key C, and a save that fails
	g.rules.bank = 1e7; main.panels.open("away", {hours = 30.0, supplies = 1.0e6}); await tidy("welcome back, a day later", main.pop); var ways: Array = main.pop.find_children("Way_*", "Button", true, false); ok(ways.size() >= 1 and ways.size() <= 3, "up to three ways to go on: %d" % ways.size()); var way: Button = ways.filter(func(b: Button) -> bool: return b.name.begins_with("Way_s"))[0]; await click(mid(way)); await wait(0.4); ok(not main.pop.visible and (main.opener == "yard" or not main.big), "a click leads to the upgrade")
	g.rules.charges = 2.0; await key(KEY_C); await wait(0.2); ok(g.rules.charges < 1.0, "C collects what waits")
	if main.big:
		var file := g.path; g.path = "user://no_such_folder/x.json"; main._quit(); await wait(0.3); ok(main.lose_ != null, "it asks before it loses anything"); var say := func(t: String) -> Button: return main.lose_.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == t)[0]
		await click(mid(say.call(g.first.ui.quit_keep))); await wait(0.2); ok(main.lose_ == null and not main.asked, "Keep playing goes on"); main._quit(); await wait(0.2); g.path = file; ok(on_screen((say.call(g.first.ui.quit_lose) as Button).get_global_rect()), "and can still quit"); main.lose_.queue_free(); main.lose_ = null; main.asked = false
	main._go("yard"); g.rules.life = Rules.RANK_GOLD[0] * 0.5; main.panels.open("rebuild"); await tidy("prestige, not yet", main.pop); ok(main.pop.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == PrestigePage.more(g)), "it says how much gold is missing"); main.pop.shut(false); g.rules.life = Rules.RANK_GOLD[1] * 1.1; main.panels.open("rebuild"); await tidy("prestige, two ranks at once", main.pop); main.pop.shut(false)
	g.rules.life = Rules.RANK_GOLD[0] * 1.1; main.panels.open("rebuild"); await tidy("prestige", main.pop); await click(mid(find(Hud.words.prestige.go))); await tidy("prestige, are you sure", main.pop); await press(Hud.words.prestige.yes, main.pop); await wait(1.2); ok(g.rules.rank == 1 and main.crown != null, "a new rank"); while main.crown and main.crown.t < 0.9: await get_tree().process_frame
	await click(mid(main.crown)); await wait(1.2); ok(main.pop.visible and main.pop.kind == "perks", "and the perks are offered")
	g.rules.rank = 8; main.pop.shut(false); main.panels.open("rebuild"); await tidy("the highest rank", main.pop); main.pop.shut(false); g.rules.rank = 1
	g.rules.renewals = 30; main.panels.open("perks"); await tidy("the perks", main.pop); var q: PerksPanel = page("PerksPanel", main.pop); var perks: Perks = g.feature("perks"); var many := q.cards.size(); var first := q.cards[0]; for i in 3: await click(mid(first.buy)); await wait(0.1)
	ok(perks.full(first.p) and page("PerksPanel", main.pop) == q and q.cards[0] == first and first.done.visible and not first.buy.visible, "bought to the end, and the card stays where it is"); await click(mid(q.cards[1].buy)); await wait(0.4); ok(q.cards.size() > many, "new ones are added: %d" % q.cards.size()); await tidy("more perks", main.pop); for i in 2: for x: Dictionary in perks.data.perks: perks.learn(x.id)
	await wait(0.5); await tidy("all the perks", main.pop); q.bar.scroll_vertical = 90; var at: int = q.bar.scroll_vertical; q.cards[-1].buy.pressed.emit(); await wait(0.5); ok(at > 0 and q.bar.scroll_vertical == at, "and the list stays where you scrolled to"); main.pop.shut()
	# the smallest and a wide window
	for z: Vector2i in [Vector2i(960, 560), Vector2i(1700, 720)]: get_window().size = z; await wait(0.5); for k: String in ["goals", "settings"]: main._go(k); await tidy("%s at %s" % [k, z], main.panels)
	# the strip
	g.met.append("grown"); main._do("set", ["strip", true]); await settled(); main = get_tree().current_scene; g = main.game; main._toggle("settings"); await wait(0.3); await press("Game", main.panels); await wait(0.3); await press("Change class", main.panels); await tidy("the classes in the strip", main.panels); await press("Ranger", main.panels); await wait(0.3); ok(g.me.role == 0 and not main.panels.visible, "the class in the strip")
	main._toggle("settings"); await wait(0.3); await press("Display", main.panels); await wait(0.3); await press("Animations", main.panels); ok(main.panels.kind == "settings", "settings"); await key(KEY_ESCAPE); ok(not main.panels.visible, "all put away")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
