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
	var a := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); a.path = "user://winlater.json"; a.start(); a.begin({name = "Wren", company = "", role = 1, skin = 6, hair = 2, tint = 0, hat = 4, beard = 0, cloak = 4, flame = 7}); a.met.append("grown"); a.clicks = 20
	for q: Dictionary in a.first.goals: a.met.append(q.id)
	for i in 8: a.rules.lv[i] = 30
	a.rules.best = 7; a.rules.bank = 1e4; a.yard_high = 19; (a.feature("guild") as Guild).create("Iron Wolves", 1, 1); a.road.append({n = 0, star = 1, cash = 100.0, bags = 0, at = a.now(), first = true, part = 1.0, drops = [], roll = 5}); a.week_n = 1; ok(a.save(), "ready")
	await get_tree().process_frame; main = load("res://main.tscn").instantiate(); main.slot = -1; main.inside = true; get_parent().add_child(main); get_tree().current_scene = main; await wait(1.2); var g: Game = main.game; var w: Window = main.get_window(); var raid: Raid = g.feature("raid"); g.feature("events").next = 1e9
	ok(main.plaque.visible and g.goal_now().id in ["aim", "buy"] and main.side.visible and not main.panels.visible, "after the first steps there are the upgrades and what to buy next"); g.rules.bank = 1e9; await wait(0.3); var lv := g.levels(); await key(KEY_SPACE); ok(g.levels() > lv, "Space buys the best one")
	var o: Dictionary = main.icons; var all: Array = o.keys().filter(func(k: String) -> bool: return o[k].visible and k != "yard"); ok(all.size() == 5, "every page has its icon: %s" % [all])
	for k: String in all: await click(mid(o[k])); await wait(0.3); ok(main.panels.visible and main.panels.kind == k and o[k].on and main.opener == k and not main.side.visible and main.dim.visible, k + " opens over the town, straight from the last one")
	await click(mid(o.settings)); await wait(0.3); ok(not main.panels.visible and main.side.visible and not o.settings.on, "the same icon closes it")
	await click(mid(o.goals)); await wait(0.3); await click(mid(main.closer)); await wait(0.3); ok(not main.panels.visible, "so does the X"); await click(mid(o.goals)); await wait(0.3); await click(Vector2(main.panels.get_global_rect().end.x + (main.W - main.panels.get_global_rect().end.x) * 0.6, main._tall() * 0.5)); await wait(0.3); ok(not main.panels.visible, "and a click beside it"); ok(g.levels() == lv + 1 or main.side.visible, "with the upgrades back")
	for q: Array in [[KEY_2, "company"], [KEY_3, "raid"], [KEY_4, "gear"], [KEY_5, "goals"], [KEY_6, "settings"]]: await key(q[0]); await wait(0.1); ok(main.panels.visible and main.panels.kind == q[1], "a key opens " + q[1])
	await key(KEY_ESCAPE); await wait(0.3); ok(not main.panels.visible and main.side.visible, "Escape leads back to the town")
	await click(main._to_ui(Vector2(main.world.tower_x, main.world.base - 60))); await wait(0.2); ok(main.panels.kind == "raid" and main.panels.visible, "a click on the boss opens the raid"); await key(KEY_1); await wait(0.3); ok(not main.panels.visible, "1 leads back too")
	lv = g.levels(); await click(main._to_ui(main.world.slot(2) - Vector2(0, 20))); await wait(0.6); ok(not main.panels.visible and g.levels() == lv and on_screen(shop().cards.s2.get_global_rect()), "a business leads to its card")
	shop().roll.go(400.0, false); await wait(0.2); var far: int = shop().roll.scroll_vertical; await key(KEY_5); await wait(0.2); await key(KEY_5); await wait(0.3); ok(far > 0 and shop().roll.scroll_vertical == far, "the list is where you left it: %d" % far)
	# your class
	await click(mid(main.top.who)); await wait(0.3); ok(main.pop.visible and main.pop.kind == "class", "three classes to choose from"); await click(mid(holding("Knight"))); await wait(0.3); ok(g.me.role == 2 and not main.pop.visible, "and now you are a knight"); await key(KEY_ESCAPE)
	await click(main._to_ui(main.vista.banner.position + Vector2(20, -60))); await wait(0.3); ok(main.panels.visible and main.panels.kind == "company", "the banner in the town opens the guild"); await key(KEY_ESCAPE); await wait(0.3)
	# prestige
	await wait(0.3); var up: Control = await card("s1"); g.rules.bank = 1e12; await wait(0.3); lv = g.levels(); await click(mid(up)); ok(g.levels() > lv, "bought from its card"); g.rules.life = Rules.RANK_GOLD[0] * 0.2; await wait(1.6); ok(shop().move != null and not shop().move.ready_ and main.top.badge.visible, "the next rank is there to work towards"); g.rules.life = Rules.RANK_GOLD[0] * 1.1; await wait(1.8); ok(shop().move.ready_, "enough gold and it is ready"); await click(mid(main.top.badge)); await wait(0.3); ok(main.pop.visible and main.pop.kind == "rebuild", "the badge explains prestige"); await key(KEY_ESCAPE); await wait(0.2); shop().roll.go(0.0, false); await wait(0.4); await click(mid(shop().move)); await wait(0.3); ok(main.pop.visible and main.pop.kind == "rebuild", "so does the card on top of the upgrades"); await click(mid(find(Hud.words.prestige.go))); await wait(0.2); ok(g.rules.rank == 0 and find(Hud.words.prestige.no) != null, "it asks once more"); await click(mid(find(Hud.words.prestige.no))); await wait(0.2); ok(g.rules.rank == 0 and find(Hud.words.prestige.no) == null, "and lets you go back"); await click(mid(find(Hud.words.prestige.go))); await wait(0.2); await click(mid(find(Hud.words.prestige.yes))); await wait(1.2); ok(g.rules.rank == 1 and g.rules.best == 0 and main.crown != null and not main.pop.visible, "the new rank has a moment to itself"); for i in 60:
		if main.crown.t > 0.85: break        # it takes no click before it has been seen, and on a busy PC that takes longer
		await wait(0.1)
	await click(mid(main.crown)); await wait(0.9); ok(main.crown == null and main.pop.visible and main.pop.kind == "perks", "and then come the perks")
	var p: Perks = g.feature("perks"); up = null
	for b: Node in main.pop.find_children("*", "Button", true, false): if b is Kit.Buy: up = b; break
	await click(mid(up)); await wait(0.2); ok(p.spent() > 0, "a perk is taken"); await key(KEY_ESCAPE); ok(not main.pop.visible and not main.panels.visible and main.side.visible, "Escape closes the perks")
	# a raid, all of it from the town
	await wait(0.4); ok(main.head.go and main.head.what == "page", "a boss to choose"); raid.start(0); await wait(0.5); ok(main.head.name_ == g.content.weeks[0].tower and main.head.button.visible, "the raid is over its boss: " + main.head.line); g.rules.bank = 1e12; await wait(0.4)
	var had := raid.state().part(0) + raid.state().part(1) + raid.state().part(2); await click(mid(main.head.button)); await wait(0.3); ok(raid.phase() == "fight" or raid.state().part(0) + raid.state().part(1) + raid.state().part(2) > had, "a supply brought from the town"); for b in 3: if raid.phase() == "prepare": raid.state()._bring(raid.guild().link.me, b, 9999, g.now())
	await wait(0.5); ok(raid.phase() == "fight" and main.head.go and main.head.what == "attack", "and then the attack"); var hp: float = raid.state().raid.hp; await click(mid(main.head.button)); await wait(0.3); ok(raid.state().raid.hp < hp and not main.panels.visible, "an attack from the town"); await wait(0.6); raid.state().raid.hp = 1.0; await wait(0.3); await click(mid(main.head.button)); await wait(0.9); ok(not main.watching.is_empty() and main.hud.modulate.a < 0.1 and g.road.size() == 2, "the win has the screen to itself"); main._do("buy", [0, 1]); w.size = Vector2i(1400, 800); await wait(0.3); ok(not main.watching.is_empty(), "resizing does not stop it")
	for i in 80:
		if main.pop.visible: break
		if main.world.show_: main.world.show_.finish()
		await wait(0.1)
	ok(main.pop.visible and main.pop.kind == "lit" and on_screen(main.pop.get_global_rect()), "the card opens"); await wait(2.5); var on_: Array = main.pop.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and b.text != ""); await click(mid(on_[-1])); await wait(1.9); ok(main.watching.is_empty() and main.hud.modulate.a > 0.9 and g.unseen == -1, "back to the town")
	# settings, the strip and back
	await click(mid(main.icons.settings)); await wait(0.3); ok(find("+1 hour") == null, "the tools are out of the way"); await click(mid(find("Game"))); await wait(0.3); ok(find("+1 hour") != null and on_screen(main.panels.get_global_rect()), "but still there: %s %s, page %s, over it %s %s" % [main.opener, main.panels.visible, main.panels.kind, main.pop.visible, main.pop.kind]); await key(KEY_ESCAPE)
	var done := g.road.size(); g.save(); main._do("set", ["strip", true]); await settled(); main = get_tree().current_scene; g = main.game; ok(not main.big and (w.borderless or DisplayServer.get_name() == "headless") and not w.mouse_passthrough_polygon.is_empty() and w.size.x > w.size.y * 2, "the strip is one setting away: big %s, border %s, polygon %d, window %s" % [main.big, not w.borderless, w.mouse_passthrough_polygon.size(), w.size]); ok(g.road.size() == done, "with the same hideout")
	await click(mid(main.icons.settings)); await wait(0.3); await click(mid(find("Display"))); await wait(0.3); await click(mid(find("Window"))); await settled(); main = get_tree().current_scene; ok(main.big and not w.borderless and not w.always_on_top and w.mouse_passthrough_polygon.is_empty(), "and back to the window"); ok(main.game.road.size() == done, "nothing lost")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
