extends Node
## Real clicks on the page Equipment: gearclick.tscn -- --offscreen --save=user://gearclick.json --window=1280x720 [--strip]
var bad := 0; var n := 0; var main: Node
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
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
	var from := Time.get_ticks_usec(); for i in 100: p.refresh()
	print("a refresh takes %.2f ms" % ((Time.get_ticks_usec() - from) / 100000.0)); _end()
func _end() -> void: print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit()
