extends "res://dev/winhands.gd"
## The expeditions with a real mouse: w11.sh trips click tripsclick, and as pictures: w11.sh trips pics tripsclick [--window=1280x720] [--phone]
## The note, the second part of the tab, choosing a place, pets and time, sending, collecting, the same again, and the pet that is away.
func f() -> Trips: return main.game.feature("trips")
func pets() -> Pets: return main.game.feature("pets")
func one(kind: String) -> Node: var l: Array = main.panels.find_children("*", kind, true, false).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()); return l[0] if not l.is_empty() else null
func page() -> TripsPage: return one("TripsPage")
func awake() -> void: await wait(0.4); main.view.process_mode = Node.PROCESS_MODE_INHERIT; await wait(0.2)
func snap(as_: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await wait(1.2); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://trips_%s%s.png" % [as_, "_phone" if Phone.on else ""]); print("DONE ", as_)
func fits(tag: String) -> void:
	var p := page(); await get_tree().process_frame; var r: Rect2 = main.panels.get_global_rect().grow(1.0)
	for s in p.slots: ok(s.line == Kit.cut(s.line, s.room(), 14) or p.got.has(s.i), "%s: the words of expedition %d fit in %.0f: %s" % [tag, s.i, s.room(), s.line]); ok(TripsPage.wide(s.title, 16, true) <= s.room() - s.pics.size() * 30.0, "%s: and its title %s" % [tag, s.title]); ok(not s.button.visible or TripsPage.wide(s.button.text, 15, true) <= s.button.size.x - 8.0, "%s: and its button %s" % [tag, s.button.text])
	for t in p.tiles:
		if t.open: ok(40.0 + TripsPage.wide(t.pay, 15, true) <= t.size.x - 96.0 and TripsPage.wide(t.p.name, 17, true) + TripsPage.wide(t.clock, 14) + 26.0 <= t.size.x, "%s: %s fits in %.0f" % [tag, t.p.id, t.size.x])
		else: ok(TripsPage.wide(t.need[2], 14) + TripsPage.wide(Trips.ui.of % [t.need[0], t.need[1]], 14) + 26.0 <= t.size.x, "%s: %s says what it asks for in %.0f" % [tag, t.p.id, t.size.x])
	ok(r.encloses(Rect2(p.global_position, p.size)), "%s: all of it is on the page %s in %s" % [tag, Rect2(p.global_position, p.size), r])
	if p.large: for l: Label in [p.large.hint, p.large.luck]: ok(l.autowrap_mode != TextServer.AUTOWRAP_OFF or TripsPage.wide(l.text, 14) <= l.size.x, "%s: the words fit in %.0f: %s" % [tag, l.size.x, l.text])
	if p.large: ok(r.encloses(p.large.get_global_rect()) and r.encloses(p.large.go.get_global_rect()), "%s: the large one too %s, button %s, page %s" % [tag, p.large.get_global_rect(), p.large.go.get_global_rect(), r])
func pass_(s: float) -> void: main.game.skip += s; main.game.touch(); await wait(0.6)
func _ready() -> void:
	for e in ["", ".bak"]: if FileAccess.file_exists("user://tripsclick.json" + e): DirAccess.remove_absolute("user://tripsclick.json" + e)
	await get_tree().process_frame; (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.3); var g: Game = main.game; g.reset(); await wait(0.5); await awake(); g.made = true; g.me.name = "Wren"; var r := g.rules
	g.met.append("grown"); (g.feature("guild") as Guild).create("Iron Wolves", 1, 1); for k in 12: r.lv[k] = 30
	for q: Dictionary in g.first.goals: g.met.append(q.id)
	r.best = 11; g.yard_high = 11; r.life = 1e11; g.boosts(); r.rate(); await wait(1.3); PetsPage.part = 0; GoalsPanel.tab = 2; main._go("goals"); await wait(0.4); ok(one("PetsPage") != null and one("PetsPage").both.is_empty(), "no expeditions before the first raid"); main._go("yard"); await wait(0.2)
	pets().have.cat = 0.0; pets().have.owl = 0.0; pets().have.boar = 0.0; pets().serial += 1; GoalsPanel.tab = 0; g.road.append({n = 0, star = 1, cash = 1e3, bags = 0, at = g.now(), first = true, part = 1.0, drops = [], roll = 1}); g.week_n = 1; await wait(2.6)
	var notes: Array = main.toasts.all.filter(func(t: Toasts.Toast) -> bool: return t.title == Trips.ui.opened); ok(notes.size() == 1, "one note says that pets can go"); if notes.is_empty(): print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1); return
	for o: Toasts.Toast in main.toasts.all.duplicate(): if o != notes[0]: main.toasts.all.erase(o); o.queue_free()        # on a phone only the newest is seen
	await wait(0.2); await click(mid(notes[0])); await wait(0.9); ok(main.panels.kind == "goals" and GoalsPanel.tab == 2 and page() != null and page().is_visible_in_tree(), "a click on it leads to the expeditions"); await fits("new"); await snap("new")
	ok(page().slots.size() == 3 and page().slots[0].state == "free" and page().slots[1].state == "shut", "one expedition, and two for later"); ok(page().tiles[0].open and page().tiles[1].open and not page().tiles[3].open, "some places are open")
	await click(mid(page().tiles[3])); ok(page().large == null, "a closed place does not open"); await click(mid(page().tiles[0])); await wait(0.4); var l := page().large; ok(l != null and pets().with not in l.who and "boar" in l.who, "a place, with the pets that are good there and without your own: %s" % [l.who]); await fits("large"); await snap("large")
	var a: String = l.pay.text; await click(mid(l.clocks[3])); await wait(0.2); ok(f().time == 3 and l.pay.text != a, "8 hours bring more: %s, %s" % [a, l.pay.text]); var chip: TripsPage.Chip = l.chips.filter(func(c: TripsPage.Chip) -> bool: return c.id == pets().with)[0]; if l.who.size() == 3: l.turn(l.who[2])
	await click(mid(chip)); ok(pets().with in l.who and l.hint.text == Trips.ui.with % Pets.pet(pets().with).name, "your own can go, and it says what that means: %s" % l.hint.text); await fits("with your own")
	await click(mid(l.go)); await wait(0.5); ok(f().free_slot() == -1 and page().large == null and page().slots[0].state == "way", "they are on their way"); await wait(1.0); ok(not main.world.folk.get_node("Pet").visible, "and yours does not walk in the town"); await fits("on the way"); await snap("way")
	await click(mid(one("PetsPage").both[0])); await wait(0.3); var cards: Array = one("PetsPage").cards.filter(func(c: PetsPage.Card) -> bool: return c.gone); ok(cards.size() == f().out[0].pets.size() and cards.all(func(c: PetsPage.Card) -> bool: return not c.button.visible), "the cards of the pets say it too"); await snap("pets")
	main._go("yard"); await pass_(8.1 * 3600.0); await wait(1.4); ok(main.toasts.all.any(func(t: Toasts.Toast) -> bool: return t.title == Trips.ui.done % "Goblin camp"), "a note when they are back"); ok(f().mark("goals"), "and a mark"); await wait(1.0); ok(main.world.folk.get_node("Pet").visible, "your pet is with you again even before you collect")
	main._go("goals"); await wait(0.6); ok(one("PetsPage").both[1].mark, "the mark leads to it"); await click(mid(one("PetsPage").both[1])); await wait(0.4); var s: TripsPage.Slot = page().slots[0]; ok(s.state == "back", "it is back"); await fits("back"); await snap("back"); var had: int = (g.feature("armory") as Armory).count("leather")
	await click(mid(s.button)); await wait(0.4); ok(s.state == "again" and (g.feature("armory") as Armory).count("leather") > had and page().got.has(0), "one press collects: %s" % s.line); await fits("collected"); await snap("collected"); await click(mid(s.button)); await wait(0.4); ok(s.state == "way" and f().out[0].place == "camp" and f().out[0].time == 3, "one press sends the same again")
	for k in range(1, 9): g.road.append({n = k, star = 1, cash = 1e3, bags = 0, at = g.now(), first = true, part = 1.0, drops = [], roll = 1})
	g.week_n = 9; g.yard_high = 19; for q: Dictionary in Pets.all: pets().have[q.id] = 0.0
	f().maps.cave = true; f().send(1, "cavern", 2, ["owl", "spider", "dragon"]) if "owl" not in f().out[0].pets else f().send(1, "cavern", 2, ["spider", "dragon"]); f().send(2, "river", 0, ["raven", "serpent"]); await pass_(1900.0); await fits("everything"); await snap("all"); await click(mid(page().tiles[1])); await wait(0.4); await fits("large with everything"); await snap("large_all"); ok(page().large.go.disabled, "nobody can be sent while all are out"); await click(mid(page().large.back)); ok(page().large == null, "and back")
	page().choose(Trips.places[1]); main.panels.refresh(); g.settings.motion = false; await wait(0.3); main._go("yard"); await wait(0.3); print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
