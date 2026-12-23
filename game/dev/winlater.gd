extends "res://dev/winhands.gd"
## Plays a hideout with everything in it with a real mouse and keyboard: panels, classes, a raid, moving, the strip and back. check.sh winlater --save=user://winlater.json
func label(t: String) -> bool: return box().find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains(t))
func holding(t: String) -> Button:        # the button that is a whole card with this name on it
	for l: Label in box().find_children("*", "Label", true, false):
		if l.text != t: continue
		var c: Node = l; while c and not c is Button: c = c.get_parent()
		if c: return c
	return null
func _ready() -> void:
	for f in ["user://winlater.json", "user://winlater.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var a := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); a.path = "user://winlater.json"; a.start(); a.begin({name = "Wren", company = "", role = 1, skin = 6, hair = 2, tint = 0, hat = 4, beard = 0, cloak = 4, flame = 7}); a.crew = 11; a.told.append_array(["midnight", "early", "company_complete", "yard_ten", "all_twenty", "first_rebuild"]); a.clicks = 20
	for q: Dictionary in a.first.goals: a.met.append(q.id)
	for i in 8: a.rules.lv[i] = 30
	a.rules.best = 7; a.rules.bank = 1e4; a.yard_high = 19; ok(a.save(), "ready")
	await get_tree().process_frame; main = load("res://main.tscn").instantiate(); main.slot = -1; main.inside = true; get_parent().add_child(main); get_tree().current_scene = main; await wait(1.2); var g: Game = main.game; var w: Window = main.get_window(); var raid: Raid = g.feature("raid"); main.talk_at = 9e12; g.feature("events").next = 1e9
	ok(not main.plaque.visible and main.panels.kind == "yard", "after the first steps there are only the cards"); g.rules.bank = 1e9; await wait(0.3); var lv := g.levels(); await key(KEY_SPACE); ok(g.levels() > lv, "Space buys the best one")
	for k: String in main.icons: if main.icons[k].visible: await click(mid(main.icons[k])); await wait(0.25); ok(main.panels.visible and main.panels.kind == k and main.icons[k].on, k + " opens")
	for q: Array in [[KEY_1, "yard"], [KEY_2, "raid"], [KEY_3, "company"], [KEY_5, "settings"]]: await key(q[0]); ok(main.panels.kind == q[1], "a key opens " + q[1])
	await key(KEY_ESCAPE); await wait(0.3); ok(main.panels.kind == "yard", "Escape leads back to the upgrades")
	await click(main._to_ui(Vector2(main.world.tower_x, main.world.base - 60))); ok(main.panels.kind == "raid", "a click on the target opens the raid"); await key(KEY_1); await wait(0.3)
	lv = g.levels(); await click(main._to_ui(main.world.slot(2) - Vector2(0, 20))); await wait(0.5); ok(main.panels.kind == "yard" and g.levels() == lv and on_screen(main.panels.shop.cards.s2.get_global_rect()), "a business leads to its card")
	# the gang and your class
	await click(mid(main.icons.company)); await wait(0.3); await click(mid(holding("Walt"))); await wait(0.2); ok(main.speech.visible and main.panels.kind == "company" and not main.pop.visible, "a click on somebody makes them speak, nothing else"); await click(mid(find("Change class"))); await wait(0.2); ok(main.pop.visible and main.pop.kind == "class", "three classes to choose from")
	await click(mid(holding("Knight"))); await wait(0.3); ok(g.me.role == 2 and not main.pop.visible and main.panels.kind == "company" and label("Your class: Knight") and main.vista.banner.mark == "shield", "and now you are a knight"); await key(KEY_ESCAPE); main.speech.visible = false
	# the hideout, and moving it
	await click(mid(main.icons.yard)); await wait(0.3); var up: Control = await card("s1")
	g.rules.bank = 1e12; await wait(0.3); lv = g.levels(); await click(mid(up)); ok(g.levels() > lv, "bought from its card"); (g.feature("raid") as Raid).stars.assign([1, 1, 1]); await wait(0.8); ok(main.panels.shop.move != null and not main.panels.shop.move.ready_ and main.menu.badge.visible, "the next rank is there to work towards"); (g.feature("raid") as Raid).stars.assign([2, 1, 1]); await wait(1.6); ok(main.panels.shop.move.ready_, "four stars and it is ready"); main.panels.shop.roll.go(0.0, false); await wait(0.4); await click(mid(main.panels.shop.move)); await wait(0.3); ok(main.pop.visible and main.pop.kind == "rebuild", "prestige is explained"); await click(mid(find(Hud.words.prestige.go))); await wait(0.2); ok(g.rules.rank == 0 and find(Hud.words.prestige.no) != null, "it asks once more"); await click(mid(find(Hud.words.prestige.no))); await wait(0.2); ok(g.rules.rank == 0 and find(Hud.words.prestige.no) == null, "and lets you go back"); await click(mid(find(Hud.words.prestige.go))); await wait(0.2); await click(mid(find(Hud.words.prestige.yes))); await wait(1.2); ok(g.rules.rank == 1 and g.rules.best == 0 and main.crown != null and not main.pop.visible, "the new rank has a moment to itself"); await click(mid(main.crown)); await wait(0.9); ok(main.crown == null and main.pop.visible and main.pop.kind == "perks", "and then come the perks"); (g.feature("raid") as Raid).stars.clear()
	var p: Perks = g.feature("perks"); up = null
	for b: Node in main.pop.find_children("*", "Button", true, false): if b is Kit.Buy: up = b; break
	await click(mid(up)); await wait(0.2); ok(p.spent() == 2, "a perk is taken"); await key(KEY_ESCAPE); ok(not main.pop.visible and main.panels.kind == "yard", "Escape closes the perks")
	# a raid
	for b in 3: raid.lv[b] = raid.need(0, b)
	await wait(0.4); ok(main.head.go, "the header says it can start"); await click(mid(main.head)); await wait(0.4); ok(main.panels.kind == "raid", "and opens the raid"); await click(mid(main.panels.find_children("*", "", true, false).filter(func(c: Node) -> bool: return c is RaidBits.Go)[0])); await wait(0.8); ok(not main.watching.is_empty() and main.hud.modulate.a < 0.1 and g.road.size() == 1 and raid.all_stars() == 1, "the raid has the screen to itself"); main._do("buy", 0); w.size = Vector2i(1400, 800); await wait(0.3); ok(not main.watching.is_empty(), "resizing does not stop it")
	for i in 80:
		if main.pop.visible: break
		if main.world.show_: main.world.show_.finish()
		await wait(0.1)
	ok(main.pop.visible and main.pop.kind == "lit" and on_screen(main.pop.get_global_rect()), "the card opens"); var on_: Array = main.pop.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and b.text != ""); await click(mid(on_[-1])); await wait(1.9); ok(main.watching.is_empty() and main.hud.modulate.a > 0.9 and g.unseen == -1, "back to the hideout"); ok(main.head.name_ == g.content.weeks[1].tower and not main.head.go, "the next raid is on top: " + main.head.name_)
	# settings, the strip and back
	await click(mid(main.icons.settings)); await wait(0.3); ok(find("+1 hour") == null, "the tools are out of the way"); await click(mid(find("More settings"))); await wait(0.3); ok(find("+1 hour") != null and on_screen(main.panels.get_global_rect()), "but still there"); await key(KEY_ESCAPE)
	var done := g.road.size(); g.save(); main._do("set", ["strip", true]); await settled(); main = get_tree().current_scene; g = main.game; ok(not main.big and w.borderless and not w.mouse_passthrough_polygon.is_empty() and w.size.x > w.size.y * 2, "the strip is one setting away"); ok(g.road.size() == done, "with the same hideout")
	await click(mid(main.icons.settings)); await wait(0.3); await click(mid(find("Window"))); await settled(); main = get_tree().current_scene; ok(main.big and not w.borderless and not w.always_on_top and w.mouse_passthrough_polygon.is_empty(), "and back to the window"); ok(main.game.road.size() == done, "nothing lost")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
