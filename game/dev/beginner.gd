extends "res://dev/winhands.gd"
## Plays the first half hour with real clicks as somebody would who only does what the screen says. Says when each step was done, and takes a picture of each:
## check.sh beginner --save=user://beginner.json [until the raid]
var g: Game; var t0 := 0.0; var shot := 0
func snap(s: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/b%02d_%s.png" % [shot, s]); shot += 1
func at() -> String: return Game.span(g.now() - t0)
## Time goes on while somebody looks and thinks.
func pass_(s: float) -> void: g.skip += s; await get_tree().process_frame
func _ready() -> void:
	for f in ["user://beginner.json", "user://beginner.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	seed(3); await get_tree().process_frame; main = load("res://main.tscn").instantiate(); main.slot = -1; main.inside = false; get_parent().add_child(main); get_tree().current_scene = main; await wait(1.0)
	await click(mid(find("Create"))); await wait(0.7); await click(mid(main.front.littles[2])); await click(mid(main.front.go)); await wait(1.0); await click(mid(find("Skip"))); await wait(2.6); g = main.game; t0 = g.now(); g.told.append_array(["midnight", "early"])
	var step := ""; var end := t0 + 2400.0; var raids := 0; var clicked := 0; var last := t0; var longest := 0.0; var raid: Raid = g.feature("raid"); var began := Time.get_ticks_msec(); var opened := false
	while g.now() < end and Time.get_ticks_msec() - began < 62000:
		var id: String = g.goal_now().get("id", "none")
		if id != step: print(at(), "  step ", id, "  cash ", Kit.cash(g.rules.bank), ", +", Kit.cash(g.rules.rate()), " a second, gang ", g.crew); step = id; await wait(0.35); await snap(id); clicked = 0; last = g.now()
		await pass_(1.0 if g.now() - t0 < 240.0 else (2.5 if step != "none" else 4.0)); var did := g.rules.bank
		if main.tap.visible and (g.now() - t0 < 200.0 or randf() < 0.3): for i in 2: await click(mid(main.tap))
		if main.speech.visible and randf() < 0.1: await click(mid(main.speech))
		if raid.ready():
			print(at(), "  ready for the raid"); main._go("yard"); await wait(0.6); await snap("ready"); await click(mid(main.head)); await wait(0.4); ok(main.panels.kind == "raid", "the header opens the raid"); await snap("raid"); await click(mid(main.panels.find_children("*", "", true, false).filter(func(c: Node) -> bool: return c is RaidBits.Go)[0])); await wait(0.5); ok(not main.watching.is_empty(), "the raid goes on"); break
		if main.tracker.visible and main.tracker.lit: await click(mid(main.tracker))
		if main.shifts.visible and main.shifts.n > 0: await click(mid(main.shifts))
		match step:
			"stone": pass
			"prep": if main.panels.kind != "raid": await click(mid(main.icons.raid)); await wait(0.3); await snap("prep_panel")
			"none":
				if not opened: opened = true; main._go("yard"); await wait(0.4); await snap("after_steps")
				if range(3).any(func(b: int) -> bool: return not raid.met(b) and raid.can_train(b) and (raid.cost(b) <= maxf(g.rules.rate() * 150.0, g.rules.bank * 0.2) or raid.share() > 0.85)):
					if main.panels.kind != "raid": await click(mid(main.icons.raid))
				else:
					main._go("yard"); var q := g.rules.best_buy(); var ups: Clicks = g.feature("clicks")
					if ups.can_buy("crowbar", 1) and ups.price("crowbar", 1) < g.rules.bank * 0.5: await click(mid(await card("crowbar")))
					elif int(q.k) >= 0 and g.rules.can_afford(int(q.k), 1): await click(mid(await card("s%d" % int(q.k))))
			_:
				var id_: String = main._wanted(); main._go("yard")
				if id_ == "crowbar" and (g.feature("clicks") as Clicks).can_buy(id_, 1) or id_.begins_with("s") and id_ != "shift" and g.rules.can_afford(int(id_.trim_prefix("s")), 1): await click(mid(await card(id_)))
		if main.panels.kind == "raid": 
			for b: Node in main.panels.find_children("*", "", true, false):
				if b is RaidBits.Card and not raid.met(b.b) and raid.can_train(b.b): await click(mid(b.buy)); break
		if g.rules.bank < did: longest = maxf(longest, g.now() - last); last = g.now()
	print(at(), "  end: raids ", g.road.size(), ", ready ", int(raid.share(0) * 100), "%, longest wait for something to buy ", int(longest), " s"); await snap("end"); print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit()
