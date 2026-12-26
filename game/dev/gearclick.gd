extends Node
## Real clicks on the page Equipment: gearclick.tscn -- --offscreen --save=user://gearclick.json --window=1280x720 [--strip]
var bad := 0; var n := 0; var main: Node
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func hover(c: Control) -> void:
	var at := get_viewport().get_final_transform() * (c.get_global_rect().get_center() if c else Vector2(4, 4)); var e := InputEventMouseMotion.new(); e.position = at; e.global_position = at; Input.parse_input_event(e); await wait(0.12)
func click(c: Control) -> void:
	var at := get_viewport().get_final_transform() * c.get_global_rect().get_center()
	for down in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at; e.global_position = at; Input.parse_input_event(e); await wait(0.08)
func _ready() -> void:
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = "user://gearclick.json"; g.reset(); g.made = true; g.me.name = "Wren"; g.met.append("grown"); g.settings.strip = "--strip" in OS.get_cmdline_user_args(); var r := g.rules
	for k in 6: r.lv[k] = 40
	r.best = 5; r.life = 3e9; g.yard_high = 5; for q: Dictionary in g.first.goals: g.met.append(q.id)
	g.boosts(); r.bank = r.rate() * 9000.0; var a: Armory = g.feature("armory"); a.have.merge({leather = 60, iron = 30, gem = 5}, true); for m: String in ["leather", "iron", "gem"]: a.found[m] = true
	g.save(); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(1.2); GearPage.slot = "weapon"
	if g.settings.strip: main._toggle("gear")
	else: main._go("gear")
	await wait(0.6); a = main.game.feature("armory"); var p: GearPage = main.panels.find_children("*", "GearPage", true, false)[0] if not main.panels.find_children("*", "GearPage", true, false).is_empty() else null; ok(p != null, "the page is there")
	if p == null: _end(); return
	var bank: float = main.game.rules.bank; var cost := a.price("weapon1"); await click(p.cards[0]); ok(a.owned("weapon1") and a.worn_id("weapon") == "weapon1" and a.count("leather") == 54 and main.game.rules.bank < bank + main.game.rules.rate() * 5.0 - cost * 0.9, "a click crafts it, and it is worn"); await click(p.cards[0]); ok(a.own.size() == 1, "a second click does nothing")
	await click(p.cards[7]); await wait(0.4); ok(not a.owned("weapon8") and p.cards[7].position.x == roundf(p.cards[7].position.x) and p.cards[7].position.x > 100.0, "what is locked only shakes"); await click(p.cards[1]); ok(a.worn_id("weapon") == "weapon2", "the next one"); await click(p.cards[0]); ok(a.worn_id("weapon") == "weapon1", "the old one again")
	await click(p.doll.raid); ok(a.worn_id("weapon") == "weapon2" and p.doll.raid.disabled, "wear best"); await click(p.tabs[4]); await wait(0.3); ok(GearPage.slot == "ring" and p.cards.size() == 16, "rings"); await click(p.cards[0]); await click(p.cards[1]); ok(a.owned("ring_raid1") and a.owned("ring_town1") and a.worn_id("ring") == "ring_raid1", "both kinds, and the first stays on"); await click(p.doll.gold); ok(a.worn_id("ring") == "ring_town1", "best for gold")
	await click(p.doll.spots.boots); ok(GearPage.slot == "boots", "a place on you opens its list"); for c in p.cards: ok(c._get_tooltip(Vector2.ZERO).length() > 20 and not c._get_tooltip(Vector2.ZERO).contains("%"), "a tooltip")
	var b := main.panels.get_global_rect() as Rect2; for c: Control in p.tabs + p.cells + [p.doll]: ok(b.encloses(c.get_global_rect()), "%s is on the page" % c)
	# you wear it, everywhere and at once
	var town: Person = main.world.people[0]; await click(p.tabs[0]); await click(p.cards[1]); ok(a.worn_id("weapon") == "weapon2" and town.gear().weapon == 2, "the figure in the town wears it at once"); ok(p.doll.pic.who.gear() == a.gear() and p.doll.trying.get("id", "") == "weapon2", "and so do you on the page")
	await hover(p.cards[7]); ok(p.doll.pic.who.gear().weapon == 8 and town.gear().weapon == 2 and a.worn_id("weapon") == "weapon2", "the mouse over an item shows it on you, and only there"); await hover(null); ok(p.doll.pic.who.gear().weapon == 2 and p.doll.trying.is_empty(), "and away again")
	await click(p.tabs[1]); await hover(p.cards[4]); await click(p.tabs[2]); ok(p.doll.trying.is_empty() or p.doll.trying.slot == "armor", "nothing stays from another list"); ok(not p.doll.tick.visible, "no helmet, no choice about it"); a._gain("helmet3"); p.refresh(); await hover(null); ok(p.doll.tick.visible and town.gear().helmet == 3, "a helmet")
	await click(p.doll.tick); ok(not a.helmet and town.gear().helmet == 0 and p.doll.pic.who.gear().helmet == 0 and a.worn_id("helmet") == "helmet3" and a.raid_points(1) >= 6, "it can be hidden, and still counts"); await click(p.tabs[1]); await hover(p.cards[5]); ok(p.doll.pic.who.gear().helmet == 6, "but you can still try one on"); await hover(null); await click(p.doll.tick); ok(a.helmet and town.gear().helmet == 3, "and shown again")
	ok(main.top == null or main.top.who.get_child(0).find_children("*", "", true, false).any(func(q: Node) -> bool: return q is Person and (q as Person).gear().weapon == 2), "the small portrait too")
	for i in 3: main.game.me.role = i; Armory.suit(i); ok(Armory.name_of("weapon2") == ["Iron bow", "Iron staff", "Iron sword"][i], "the weapon of the class")
	# improving and melting, with real clicks
	main.game.me.role = 2; Armory.suit(2); var g_: Game = main.game; ok(not p.says.visible and p.cards.all(func(c: GearPage.Card) -> bool: return c.imp == ""), "no improving before the second boss"); for i in 2: g_.road.append({n = i, star = 1, cash = 1.0, bags = 5, at = g_.now(), first = true, part = 1.0, drops = []})
	for m: String in Armory.mats: a._add(m, 400)
	g_.rules.bank = 1e30; p.look_at_place("weapon"); p.refresh(); await wait(0.5); ok(p.says.visible, "one sentence says what is new"); var worn_: GearPage.Card = p.cards.filter(func(c: GearPage.Card) -> bool: return c.state == "worn")[0]; var id_: String = worn_.item.id; ok(worn_.imp == "go", "what you wear can be improved"); var had := a.raid_points(0); await click(worn_); ok(a.level(id_) == 1 and a.raid_points(0) > had and worn_.plus == 1, "a click improves it"); ok(not p.says.visible, "and the sentence is gone")
	ok(worn_._get_tooltip(Vector2.ZERO).contains("+2") and not worn_._get_tooltip(Vector2.ZERO).contains("%"), "a tooltip"); var next: GearPage.Card = p.cards[int(worn_.item.tier)]; var starts := a.starts(next.item.id); ok(starts > 0 and next.plus == starts and next._get_tooltip(Vector2.ZERO).contains("Starts at +%d" % starts), "the next one says what it starts with"); await click(next); ok(a.level(next.item.id) == starts and a.worn_id("weapon") == next.item.id, "and does")
	(g_.feature("collection") as Collection).look(); p.refresh(); await wait(0.2); var old := a.old_items().size(); ok(old > 0 and p.melt.visible and p.get_global_rect().encloses(p.melt.get_global_rect()) and p.cells.all(func(c: Control) -> bool: return not c.get_global_rect().intersects(p.melt.get_global_rect())), "a button for %d old items" % old)
	await click(p.melt); await wait(0.2); ok(p.ask != null and a.gone.is_empty(), "it asks first"); await click(p.ask.no); await wait(0.1); ok(p.ask == null and a.gone.is_empty(), "no is no"); await click(p.melt); await wait(0.2); await click(p.ask.yes); await wait(0.2); ok(p.ask == null and a.gone.size() == old and not p.melt.visible and a.worn_id("weapon") == next.item.id, "yes melts them all"); ok(p.cards.any(func(c: GearPage.Card) -> bool: return c.state == "gone"), "and the cards say so")
	var from := Time.get_ticks_usec(); for i in 100: p.refresh()
	print("a refresh takes %.2f ms" % ((Time.get_ticks_usec() - from) / 100000.0)); _end()
func _end() -> void: print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit()
