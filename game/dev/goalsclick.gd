extends "res://dev/winhands.gd"
## Collects goals with a real mouse: godot --path . res://dev/goalsclick.tscn -- --offscreen --save=user://goalsclick.json
## The tracker under the cash, the panel, Collect, Collect all, the button and its mark, a raid, a card in the way, and the strip.
func f() -> Goals: return main.game.feature("goals")
func panel() -> GoalsPanel: var l: Array = main.panels.find_children("*", "GoalsPanel", true, false); return l[0] if not l.is_empty() else null
func words(s: String, z: int, bold := true) -> float: return Kit.sans(bold).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
## The goal on one line; what it pays on one, or on two beside the button.
func fits(w: GoalsPanel.Row) -> bool:
	return w.fits()
func marked() -> bool: return main.icons.goals.mark or (main.big and main.icons.goals.status != "")
func on_town_clear() -> bool: return on_town().all(func(c: Control) -> bool: return c == main.tracker or not c.get_global_rect().intersects(main.tracker.get_global_rect()))
func _ready() -> void:
	for e in ["", ".bak"]: if FileAccess.file_exists("user://goalsclick.json" + e): DirAccess.remove_absolute("user://goalsclick.json" + e)
	await get_tree().process_frame; (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.3); var g: Game = main.game; g.reset(); await wait(0.7); var r := g.rules; g.made = true; g.me.name = "Wren"; var tr: GoalsTracker = main.tracker
	ok(not tr.visible and not main.icons.goals.visible, "no goals while you are alone"); await key(KEY_5); ok(not main.panels.visible, "nor by the key")
	g.met.append("grown"); (g.feature("guild") as Guild).create("Iron Wolves", 1, 1); (g.feature("raid") as Raid).lv[0] = 1; g.clicks = 140; r.lv[0] = 6; r.lv[1] = 2; r.life = 800.0; r.bank = 100.0; r.rate(); main._people(); await wait(0.6)
	ok(not tr.visible and main.plaque.visible and main.icons.goals.visible and not marked(), "in the first hour the step above says what to do, and nothing else does"); g.rules.renewals = 1; for q: Dictionary in g.first.goals: g.met.append(q.id)
	f().had.moves = 1.0; await wait(2.8); ok(tr.visible and not main.plaque.visible and not tr.lit and not marked(), "later the nearest goal is there, and quiet"); ok(on_screen(tr.get_global_rect()) and on_screen(main.dock.get_global_rect()), "on screen"); ok(on_town_clear(), "and on nothing else")
	# one is done: click after click on the strongbox, with a real mouse
	var box: Vector2 = main._to_ui(main.world.slot(0) - Vector2(8, 16)); for i in 10: await click(box); await wait(0.09)
	ok(g.clicks == 150, "ten clicks: %d" % g.clicks); await wait(0.5); ok(tr.lit and tr.on.id == "clicks" and marked(), "a finished goal lights up: %s" % [tr.on.get("says", "")]); ok("goal" in main.sound.played, "with a sound")
	var bank := r.bank; var pay := f().reward(f().track("clicks")); main.sound.played.clear(); await click(mid(tr)); ok(f().had.clicks == 150.0 and r.bank >= bank + pay.cash - 0.01, "one click collects it: %s of %s" % [r.bank - bank, pay.cash]); ok("coin" in main.sound.played, "you hear it"); ok(not main.panels.visible and not main.pop.visible, "no page opens"); await wait(0.3); ok(main.find_children("*", "GoalsCoins", false, false).size() == 1, "coins fly"); ok(not tr.lit and tr.on.id != "clicks" or not tr.on.done, "then the next one: " + tr.a)
	await click(mid(tr)); await wait(0.2); ok(f().had.clicks == 150.0, "nothing is collected twice"); ok(main.panels.visible and main.panels.kind == "goals" and main.icons.goals.on, "a click on a goal that is not done opens the list"); await click(mid(main.icons.yard)); ok(not main.panels.visible and main.side.visible and not main.icons.goals.on, "Upgrades leads back"); await wait(2.0); ok(main.find_children("*", "GoalsCoins", false, false).is_empty(), "the coins are gone")
	# the panel
	g.met.append("grown"); g.clicks = 1300; g.shifts_worked = 12; for k in 7: r.lv[k] = [32, 30, 28, 22, 20, 14, 3][k]
	r.life = 3e7; r.bank = 1e6; r.rate(); g.goal_step(); main._people(); main.world.set_yard(7, true); await wait(0.6); ok(tr.many >= 4 and tr.b == f().ui.collect_all, "many at once are one click: " + tr.a)
	await key(KEY_5); await wait(0.3); ok(main.panels.kind == "goals", "the key opens the list"); var p := panel(); ok(on_screen(main.panels.get_global_rect()) and not main.panels.get_global_rect().intersects(main.dock.get_global_rect()) and not main.panels.get_global_rect().intersects(main.top.get_global_rect()), "it fits, and covers nothing: %s" % main.panels.get_global_rect())
	ok(p.rows.size() >= 8 and p.rows[0].g.done and p.all.is_visible_in_tree(), "finished ones first, and a button for all"); ok(p.rows[0].big and p.rows[2].big and not p.rows[3].big and p.rows[0].size.y > p.rows[3].size.y * 2.0, "the first three are large, the rest are short lines"); ok(p.rows.all(func(w: GoalsPanel.Row) -> bool: return p.bar.get_global_rect().grow(1.0).encloses(w.get_global_rect())), "all of them fit on the page"); for w: GoalsPanel.Row in p.rows: ok(fits(w), "the words fit: %s, %s" % [w.g.says, w.pay])
	var first: Dictionary = p.rows[0].t; var had: float = f().had[first.id]; await click(mid(p.rows[0].button)); ok(f().had[first.id] > had and not f().done(first), "Collect takes that one: " + str(first.id)); ok(main.panels.visible and p.rows[0].t.id != first.id, "and it is no longer first"); await wait(0.2)
	await click(mid(p.all)); ok(f().ready().size() <= 1, "Collect all takes the rest"); ok(main.panels.visible and main.panels.kind == "goals", "the list stays open"); while not f().ready().is_empty(): f().collect_all()
	await wait(0.4); ok(not p.all.is_visible_in_tree() and p.rows.all(func(w: GoalsPanel.Row) -> bool: return not w.button.visible), "nothing to press when nothing is done"); ok(not tr.lit and not marked(), "all quiet"); ok(p.rows.all(func(w: GoalsPanel.Row) -> bool: return p.bar.get_global_rect().grow(1.0).encloses(w.get_global_rect())) or p.bar.get_v_scroll_bar().visible, "every goal can be seen, or scrolled to"); await key(KEY_ESCAPE); ok(not main.panels.visible, "Escape leads back")
	# the longest words there will be
	for t: Dictionary in f().tracks:
		for i in 60:
			var s := f().step(t, i); if s == INF: break
			ok(words(f().says(t, s), 14) <= 222.0, "too long: " + f().says(t, s)) if words(f().says(t, s), 14) > 222.0 else null; var short := tr.says({t = t, goal = s}); ok(words(short, 14, false) <= GoalsTracker.WIDE - 26.0, "too long for the menu: " + short) if words(short, 14, false) > GoalsTracker.WIDE - 26.0 else null
	# during a raid
	g.clicks += 900; await wait(0.4); ok(tr.lit, "lit again"); var raid: Raid = g.feature("raid"); raid.start(0); for b in 3: raid.state()._bring(raid.guild().link.me, b, 9999, g.now())
	raid.state().raid.hp = 1.0; await wait(0.3); ok(main.head.button.visible, "the button over the boss"); await click(mid(main.head.button)); await wait(1.4); ok(not main.watching.is_empty() and (main.hud.modulate.a < 0.05 or not main.hud.visible), "a raid has the screen to itself"); had = f().had.clicks; await click(tr.global_position + tr.size / 2); await key(KEY_5); ok(f().had.clicks == had and main.opener != "goals", "a click there collects nothing"); main.world.hurry(); main.world.show_.finish(); await wait(0.6); main.pop.shut(); await wait(1.8); ok(main.watching.is_empty() and main.hud.modulate.a > 0.9, "and after it everything is back"); ok(f().done(f().track("wins")), "with a goal reached")
	# nothing moves when animation is off, and the smallest window
	g.settings.motion = false; var before := r.bank; await click(mid(tr)); ok(r.bank > before and main.find_children("*", "GoalsCoins", false, false).is_empty(), "without animation no coins fly"); g.settings.motion = true
	get_window().size = Vector2i(960, 560); await wait(0.6); main._measure(); main._apply(); await wait(0.3); main._toggle("goals"); await wait(0.5); ok(on_screen(main.panels.get_global_rect()) and on_screen(main.dock.get_global_rect()), "the smallest window: %s, icons %s, of %s" % [main.panels.get_global_rect(), main.dock.get_global_rect(), Vector2(main.W, main._tall())]); main._go("yard"); await wait(0.2)
	# saved, and in the strip
	var kept := f().had.duplicate(); g.clicks += 3000; main._do("set", ["strip", true]); await settled(); main = get_tree().current_scene; ok(not main.big and main.tracker == null and f().had == kept, "the strip knows the same goals"); await wait(0.5); ok(marked(), "and marks its button"); await click(mid(main.icons.goals)); await wait(0.3); ok(main.panels.kind == "goals" and on_screen(main.panels.get_global_rect()), "the list opens there"); before = main.game.rules.bank; p = panel(); await click(mid(p.all if p.all.is_visible_in_tree() else p.rows[0].button)); ok(main.game.rules.bank > before and f().had != kept, "and pays there")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
