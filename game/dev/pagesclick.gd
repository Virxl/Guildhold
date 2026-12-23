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
			ok(absf(c.size.y - t.tall) < 1.5, "%s: a card is as tall as the others: %s" % [what, c.size])
			for l: Label in c.find_children("*", "Label", true, false): if l.is_visible_in_tree() and l.text != "": ok(c.get_global_rect().grow(-3.0).encloses(l.get_global_rect()) and l.get_line_count() <= l.get_visible_line_count() and l.get_combined_minimum_size().x <= l.size.x + 0.5, "%s: \"%s\" fits its card" % [what, l.text])
			if c is GangPage.Card or c is Button: ok(on.get_global_rect().encloses(c.get_global_rect()), what + ": the whole card is in view")
func _ready() -> void:
	for f in ["user://pagesclick.json", "user://pagesclick.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	(load("res://main.gd") as GDScript).set("inside", true); await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.8); var g: Game = main.game; var crew: Crew = g.feature("crew")
	g.made = true; g.me.name = "Wren"; g.crew = 4; g.crew_at = g.now() + 900.0; crew.opened = true; main.talk_at = 9e12; g.feature("events").next = 1e9; g.told.append_array(["midnight", "early", "first_rebuild", "yard_ten", "all_twenty"]); g.rules.lv[0] = 12; g.rules.lv[1] = 6; g.rules.best = 1; g.rules.rate(); g.goal_step(); main._people(); main.icons.company.visible = true
	# the gang
	main._toggle("company"); await tidy("the gang", main.panels); var p: GangPage = page("GangPage", main.panels); ok(p.cards.size() == 12, "twelve cards"); ok(range(12).all(func(i: int) -> bool: return p.cards[i].here == (i <= 4) and p.cards[i].disabled == (i > 4)), "five of them are here"); ok(p.cards[5].wait_.is_visible_in_tree() and p.cards[5].wait_.text.contains(str(Game.ARRIVE[4] - g.upgrades())) and not p.cards[6].wait_.is_visible_in_tree(), "only the next one says when: " + p.cards[5].wait_.text)
	await click(mid(p.cards[1])); await wait(0.4); ok(main.speech.visible and main.speech.get_global_rect().intersects(p.cards[1].get_global_rect()) and not main.speech.get_global_rect().intersects(p.cards[3].get_global_rect()) and main.panels.kind == "company", "a click on somebody makes them speak, on their own card"); await click(mid(p.cards[7])); ok(main.speech.visible, "those still to come say nothing"); await click(mid(main.speech)); ok(not main.speech.visible, "a click puts it away")
	await click(mid(p.cards[2])); await wait(0.2); main._go("yard"); await wait(0.2); ok(main.speech.position.x < main.SIDE or not main.speech.visible, "on another page it is in the menu"); main.speech.visible = false; main._go("company"); await wait(0.3); p = page("GangPage", main.panels)
	var lv := crew.overall(0); crew.hours[0][0] += 9.0; crew.version += 1; await wait(0.5); ok(page("GangPage", main.panels) == p and p.cards[1].level.text == Hud.words.gang_panel.level % crew.overall(0) and crew.overall(0) > lv, "a new level is shown, and nothing is built again"); g.crew = 5; main._people(); await wait(0.5); ok(page("GangPage", main.panels) == p and p.cards[5].here, "somebody who joins turns up on their card")
	var who := g.me.role as int; await click(mid(p.cards[0])); await wait(0.3); ok(main.pop.visible and main.pop.kind == "class", "you lead to the classes"); await tidy("the classes", main.pop); await press("Rider", main.pop); await wait(0.4); ok(g.me.role == 2 and who != 2 and not main.pop.visible and main.panels.kind == "company" and (page("GangPage", main.panels) as GangPage).mine.text.contains("Rider"), "one click changes it")
	# settings
	await click(mid(main.icons.settings)); await wait(0.4); await press("Quiet", main.panels); await wait(0.3); ok(g.settings.music == 1 and main.panels.kind == "settings" and main.panels.body.modulate.a == 1.0, "a setting changes without a blink"); await press("More settings", main.panels); await wait(0.3); ok(find("+1 hour") != null, "the rest is there"); main.panels.more = false
	# the floating panels
	main.panels.open("away", {hours = 9.0, supplies = 1.0e6}); await tidy("welcome back", main.pop); await wait(1.4); ok(main.pop.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "+" + Kit.cash(1.0e6)), "it counts up to what you got"); await press("Continue", main.pop); ok(not main.pop.visible, "Continue closes it")
	g.rules.life = 1e12; g.rules.rate(); main.panels.open("rebuild"); await wait(0.6); await tidy("the move", main.pop); await press(g.content.plans[2].title, main.pop); await wait(0.5); ok(g.rules.renewals == 1 and g.rules.plan == 3 and main.pop.visible and main.pop.kind == "perks", "one click moves it, and the perks are offered")
	g.rules.renewals = 30; main.panels.open("perks"); await tidy("the perks", main.pop); var q: PerksPanel = page("PerksPanel", main.pop); var perks: Perks = g.feature("perks"); var many := q.cards.size(); var first := q.cards[0]; for i in 3: await click(mid(first.buy)); await wait(0.1)
	ok(perks.full(first.p) and page("PerksPanel", main.pop) == q and q.cards[0] == first and first.done.visible and not first.buy.visible, "bought to the end, and the card stays where it is"); await click(mid(q.cards[1].buy)); await wait(0.4); ok(q.cards.size() > many, "new ones are added: %d" % q.cards.size()); await tidy("more perks", main.pop); for i in 2: for x: Dictionary in perks.data.perks: perks.learn(x.id)
	await wait(0.5); await tidy("all the perks", main.pop); q.bar.scroll_vertical = 90; var at: int = q.bar.scroll_vertical; q.cards[-1].buy.pressed.emit(); await wait(0.5); ok(at > 0 and q.bar.scroll_vertical == at, "and the list stays where you scrolled to"); main.pop.shut()
	# the smallest and a wide window
	for z: Vector2i in [Vector2i(960, 560), Vector2i(1700, 720)]: get_window().size = z; await wait(0.5); for k: String in ["company", "settings"]: main._go(k); await tidy("%s at %s" % [k, z], main.panels)
	# the strip
	g.crew = 11; main._do("set", ["strip", true]); await settled(); main = get_tree().current_scene; g = main.game; main._toggle("company"); await tidy("the gang in the strip", main.panels); p = page("GangPage", main.panels); await click(mid(p.cards[6])); await wait(0.3); ok(main.speech.visible and main.speech.get_global_rect().intersects(p.cards[6].get_global_rect()), "they speak there too"); await click(mid(main.speech)); await press("Change class", main.panels); await tidy("the classes in the strip", main.panels); await press("Gunslinger", main.panels); await wait(0.3); ok(g.me.role == 0 and main.panels.kind == "company", "and back to the gang")
	main._toggle("settings"); await wait(0.3); await press("Animation", main.panels); ok(main.panels.kind == "settings", "settings"); await key(KEY_ESCAPE); ok(not main.panels.visible and not main.speech.visible, "all put away")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
