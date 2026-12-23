extends "res://dev/winhands.gd"
## Plays the guild hall with a real mouse: wt.sh hall check hallclick --save=user://hallclick.json [--strip] [--window=960x560]
var g: Game; var h: Hall
func page() -> HallPage: var a: Array = main.panels.find_children("*", "HallPage", true, false).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()); return null if a.is_empty() else a[0]
func gang() -> bool: return main.panels.find_children("*", "GangPage", true, false).any(func(c: Control) -> bool: return c.is_visible_in_tree())
func says(t: String) -> bool: return box().find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.is_visible_in_tree() and l.text.contains(t))
func press(at: Vector2, down: bool) -> void: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at * main.K; e.global_position = e.position; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
## Everything is on the screen and in its card, and no words are cut off.
func fits(what: String) -> void:
	await wait(0.4); var p := page(); ok(on_screen(main.panels.get_global_rect()), what + " fits"); ok(main.panels.body.get_combined_minimum_size().y <= main.panels.page.y + 1.0 and main.panels.body.get_combined_minimum_size().x <= main.panels.page.x + 1.0, "%s needs no scrolling: %s in %s" % [what, main.panels.body.get_combined_minimum_size(), main.panels.page])
	for c in p.cards:
		var r := c.get_global_rect(); ok(on_screen(r), "%s: card %d is on screen" % [what, c.k])
		for x: Control in c.find_children("*", "Control", true, false): if x.is_visible_in_tree() and not c.plate.is_ancestor_of(x) and x != c.thumb: ok(r.grow(1.0).encloses(x.get_global_rect()), "%s: %s lies in card %d: %s in %s" % [what, x, c.k, x.get_global_rect(), r])
		ok(Kit.sans(true).get_string_size(Hall.name_(c.k), HORIZONTAL_ALIGNMENT_LEFT, -1, 17 if not c.small else 15).x <= (c.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.text == Hall.name_(c.k))[0] as Label).size.x + 1.0, "%s: the name of card %d is whole" % [what, c.k])
		ok(c.next.get_global_rect().end.y <= c.bar.get_global_rect().position.y + 1.0 or not c.bar.visible, "%s: words and bar apart on card %d" % [what, c.k])
	for r in p.rows: if r.visible: ok(on_screen(r.get_global_rect()) and Kit.sans().get_string_size(r.says.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x <= r.says.size.x + 1.0, "%s: \"%s\" is whole" % [what, r.says.text])
func _ready() -> void:
	for f in ["user://hallclick.json", "user://hallclick.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	(load("res://main.gd") as GDScript).set("inside", true); await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.8)
	g = main.game; h = g.feature("hall"); h.rng.seed = 2; g.made = true; g.me.name = "Rowan"; g.clicks = 40; g.shifts_worked = 3; g.crew = 4; g.crew_at = g.now() + 9e6; main.talk_at = 9e12; g.feature("events").next = 1e9; for k in 4: g.rules.lv[k] = [22, 14, 9, 3][k]
	g.rules.best = 3; g.boosts(); main.world.set_yard(main._owned(), true); main._people(); main._week(); await wait(1.2)
	# before the first raid the members have the page to themselves
	await click(mid(main.icons.company)); await wait(0.3); ok(main.panels.kind == "company" and gang() and page() == null, "no hall before the first raid"); await key(KEY_ESCAPE)
	g.week_n = 1; (g.feature("raid") as Raid).stars.append(1); g.road.append({n = 0, star = 1, cash = 1000.0, bags = 0, at = g.now()}); await wait(0.6); ok(h.opened and main.icons.company.mark, "it opens with the first raid, and the menu says so")
	g.rules.bank = 0.0; await click(mid(main.icons.company)); await wait(0.3); var p := page(); ok(p != null and p.tabs.size() == 2 and p.cards.size() == 6 and not gang(), "two tabs and six buildings"); ok(says("1 more from you") and says("Donated lately") and p.rows[0].visible and not p.rows[4].visible, "it says who gave and what is missing"); await fits("the first day"); ok(not range(6).any(h.ripe) and not h.mark("company"), "seen")
	# donating
	var c := p.cards[0]; g.rules.lv[0] = 22; var bank := g.rules.bank; await click(mid(c.give)); ok(h.mine_all[0] == 0 and g.rules.bank >= bank, "without gold nothing happens")
	g.rules.bank = h.price(0) * 1.5; await wait(0.4); var was := g.rules.rate(); await click(mid(c.give)); ok(h.lv[0] == 1 and h.mine_all[0] == 1 and g.rules.rate() > was * 1.09, "one click and the Treasury stands"); ok(c.plate.visible and c.plate.a.text == "Level 1" and c.plate.c.text == "+10% income" and "cheer" in main.sound.played, "with a sound, and it says what everybody gets"); await wait(0.5); ok(says("You gave 1 to the Treasury") and p.total.text == "1 level" and page() == p, "and it is in the list"); ok(h.fresh.is_empty(), "nothing is told twice")
	await click(mid(c.give)); await wait(3.4); ok(not c.plate.visible and c.level.text == "Level 1", "then the card is back")
	# held down
	h.lv[3] = 5; h.version += 1; g.rules.bank = h.price(3) * 1e4; await wait(0.3); var at := mid(p.cards[3].give); await press(at, true); ok(h.mine_all[3] == 1, "pressed, it gives at once"); await wait(1.5); ok(h.mine_all[3] in range(4, 11), "held, it goes on: %d" % h.mine_all[3]); await press(at, false); var had := h.mine_all[3]; await wait(0.6); ok(h.mine_all[3] == had and h.can_pay(3), "let go, it stops"); ok("coin" in main.sound.played, "with coins"); ok(h.heat[3] > had - 0.1 and p.cards[3].give.cost != p.cards[4].give.cost, "and the price has risen: %s, not %s" % [p.cards[3].give.cost, p.cards[4].give.cost])
	h.mine[3] = h.yours(3) - 2; h.others[3] = h.room(3); h.heat[3] = 0.0; h.version += 1; await wait(0.3); had = h.mine_all[3]; await press(at, true); await wait(2.0); ok(h.lv[3] == 6 and h.mine_all[3] == had + 2, "a held button stops at a new level: %d" % (h.mine_all[3] - had)); await press(at, false)
	await click(Vector2(mid(p.cards[5]).x, p.cards[5].get_global_rect().position.y + 12.0)); ok(h.mine_all[5] == 0, "only the button gives")
	# the members give while you watch
	g.crew = 11; for i in 11: h.due[i] = 1.0
	var gave := Hall.sum(h.others_all); await wait(6.0); ok(Hall.sum(h.others_all) > gave and page() == p, "members give while you watch: %d" % (Hall.sum(h.others_all) - gave)); await fits("later")
	for k in 6: h.lv[k] = 9; h.mine[k] = 150; h.others[k] = 340; h.mine_all[k] = 9999; h.others_all[k] = 88888
	h.version += 1; g.boosts(); await fits("much later"); h.lv.fill(10); h.version += 1; await fits("at the end"); ok(says("Highest level") and not p.cards[2].give.is_visible_in_tree(), "nothing more to buy")
	# the tabs
	await click(mid(p.tabs[1])); await wait(0.4); ok(gang() and page().cards.is_empty() and says("Ada"), "the members are the second tab"); ok(on_screen(main.panels.get_global_rect()), "they fit"); await click(mid(page().tabs[0])); await wait(0.3); ok(page().cards.size() == 6, "and back"); await click(mid(page().tabs[1])); await wait(0.3); await click(mid(main.icons.settings)); await click(mid(main.icons.company)); await wait(0.3); ok(page().cards.size() == 6, "it always opens on the hall")
	# without animation, and coming back
	g.settings.motion = false; h.lv.fill(0); h.mine[1] = 0; h.others[1] = 2; h.heat.fill(0.0); h.version += 1; g.rules.bank = 1e12; await wait(0.3); await click(mid(page().cards[1].give)); ok(page().cards[1].plate.visible and page().cards[1].plate.modulate.a == 1.0, "without animation it is simply there")
	h.gone = {n = 9, up = [1]}; main.panels.open("away", {hours = 9.0, supplies = 5000.0}); await wait(0.3); ok(says("The members donated 9 times to the guild hall. The Training yard is now level 1."), "you are told what they gave"); ok(on_screen(main.over().get_global_rect()), "the message fits"); main.over().shut(); main.panels.open("away", {hours = 9.0, supplies = 5000.0}); await wait(0.2); ok(not says("donated"), "once")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
