extends "res://dev/winhands.gd"
## Plays until the first boss is beaten, with real clicks as somebody would who only does what the screen says. Says when each step was done, and takes a picture of each (user://b00_stone.png and so on):
## check.sh beginner --save=user://beginner.json
var g: Game; var t0 := 0.0; var shot := 0
func snap(s: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://b%02d_%s.png" % [shot, s]); shot += 1
func at() -> String: return Game.span(g.now() - t0)
## Time goes on while somebody looks and thinks.
func pass_(s: float) -> void: g.skip += s; await get_tree().process_frame
## What tells you what to do now, as it stands on the screen.
func told() -> String:
	var a: PackedStringArray = []; if main.plaque.is_visible_in_tree(): a.append("step: %s (%s)" % [main.plaque.title, main.plaque.help])
	if main.tap.visible and main.tap.big: a.append("sign: " + main.tap.worth)
	if main.head.is_visible_in_tree() and main.head.go: a.append("boss: %s, %s" % [main.head.name_, main.head.button.text])
	if main.shifts.is_visible_in_tree() and main.shifts.n > 0: a.append("quest: " + main.shifts.a)
	if main.tracker.is_visible_in_tree(): a.append("goal: %s %s" % [main.tracker.a, main.tracker.b])
	if main.side.visible and main.side.shop.pill.visible and main.side.shop.pill.ready_: a.append("best: " + main.side.shop.pill.a)
	return "; ".join(a)
func _ready() -> void:
	for f in ["user://beginner.json", "user://beginner.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	seed(3); await get_tree().process_frame; main = load("res://main.tscn").instantiate(); main.slot = -1; main.inside = false; get_parent().add_child(main); get_tree().current_scene = main; await wait(1.0)
	await click(mid(find("Create"))); await wait(0.7); await click(mid(main.front.littles[2])); await click(mid(main.front.go)); await wait(1.0); await click(mid(find("Skip"))); await wait(2.6); g = main.game; t0 = g.now()
	var step := ""; var end := t0 + 10800.0; var last := t0; var longest := 0.0; var silent := 0.0; var raid: Raid = g.feature("raid"); var began := Time.get_ticks_msec()
	while g.now() < end and Time.get_ticks_msec() - began < 85000 and g.road.is_empty():
		var id: String = g.goal_now().get("id", "none")
		if id != step: step = id; await wait(3.0 if step != "stone" else 0.7); print(at(), "  ", id, "  gold ", Kit.cash(g.rules.bank), ", +", Kit.cash(g.rules.rate()), " a second", "\n      ", told()); await snap(id); last = g.now()
		var early: bool = g.now() - t0 < 240.0; var by := 2.0 if early else (10.0 if raid.ready() else 300.0) if step == "fight" else 5.0; await pass_(by); if told() == "": silent += minf(by, 5.0)
		var did := g.rules.bank
		if main.tap.visible and (early or randf() < 0.3): for i in 2: await click(mid(main.tap))
		if main.tracker.is_visible_in_tree() and main.tracker.lit: await click(mid(main.tracker))
		if main.shifts.is_visible_in_tree() and main.shifts.n > 0: await click(mid(main.shifts))
		match step:
			"guild", "raid":
				await click(mid(main.plaque)); await wait(0.5); ok(main.panels.visible and main.panels.kind == ("company" if step == "guild" else "raid"), "the step leads to its page: " + step); await snap(step + "_page")
				if step == "guild": main._do("found", ["Red Foxes", 1, 0]) 
				else: main._do("raid_start", 0)
				await wait(0.4); await key(KEY_ESCAPE); await wait(0.4); ok(main.opener == "yard" and not main.panels.visible, "Esc closes the page"); step = "-"; await wait(1.6)
			"supply", "fight":
				if main.head.go: await click(mid(main.head.button)); await wait(0.05)
				else:
					var c: ShopCard = main.side.shop.cards.get(main._wanted())
					if c and c.can and step == "fight": await click(mid(await card(c.id)))
					else: await key(KEY_SPACE)
			_:
				var card_: ShopCard = main.side.shop.cards.get(main._wanted()) if main.side.visible else null
				if card_ and card_.can: await click(mid(await card(card_.id)))
				elif main.side.visible and main.side.shop.pill.visible and main.side.shop.pill.ready_: await key(KEY_SPACE)
		if g.rules.bank < did: longest = maxf(longest, g.now() - last if step != "fight" else 0.0); last = g.now()
	await wait(0.6); ok(not g.road.is_empty(), "the first boss is beaten within three hours, step %s, health %s, strengths %s" % [step, raid.state().raid.get("hp", 0), raid.strengths()]); ok(silent < 20.0, "there is always something to do in sight: %d s without" % int(silent)); ok(longest < 150.0, "never long without something to buy: %d s" % int(longest))
	print(at(), "  end: raids ", g.road.size(), ", longest wait for something to buy ", int(longest), " s"); await snap("end"); print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit()
