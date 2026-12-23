extends "res://dev/winhands.gd"
## Plays the Raid panel with a real mouse: wt.sh raidpanel check raidclick --save=user://raidclick.json [--strip]
var g: Game; var raid: Raid
func all(of: Variant) -> Array: return main.panels.find_children("*", "", true, false).filter(func(c: Node) -> bool: return is_instance_of(c, of) and (c as Control).is_visible_in_tree())
func says(t: String) -> bool: return main.panels.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.is_visible_in_tree() and l.text.contains(t))
func go() -> RaidBits.Go: var x := all(RaidBits.Go); return null if x.is_empty() else x[0]
func bars() -> Array: return all(RaidBits.Bar)
func fits(what: String) -> void: await wait(0.3); ok(on_screen(main.panels.get_global_rect()), "%s fits: %s in %s" % [what, main.panels.get_global_rect(), Vector2(main.W, main._tall())]); if main.big and main.panels.kind == "raid": ok(not main.panels.get_global_rect().intersects(main.act.get_global_rect()), what + " leaves the main action free")
## Press each button until its bar is full.
func fill() -> void:
	for b in Raid.BARS:
		var bar: RaidBits.Bar = bars()[b]; var tries := 0
		while not raid.met(b) and tries < 40:
			var had := raid.have(b); var bank := g.rules.bank; await click(mid(bar.buy)); tries += 1
			if raid.have(b) <= had or g.rules.bank >= bank: ok(false, "a press on %s buys (%d, %d, %s)" % [raid.words.bars[b].name, had, raid.have(b), bar.buy.can]); break
		await wait(0.3); ok(raid.met(b) and not bar.buy.visible and bar.full.visible, raid.words.bars[b].name + " is full and its button is gone"); ok(raid.have(b) <= raid.need(raid.target(), b) * 1.1 + 1, "and hardly a step more than needed: %d of %d" % [raid.have(b), raid.need(raid.target(), b)])
func see_it_through() -> void:
	await wait(0.6); ok(not main.watching.is_empty() and not main.panels.visible, "the raid is on"); main.world.show_.finish()
	for i in 30: if main.panels.kind != "lit": await wait(0.1)
	await wait(3.2)
func _ready() -> void:
	for f in ["user://raidclick.json", "user://raidclick.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	(load("res://main.gd") as GDScript).set("inside", true); await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.8); g = main.game; raid = g.feature("raid")
	g.made = true; g.me.name = "Rowan"; g.clicks = 40; g.shifts_worked = 3; g.crew = 4; g.crew_at = g.now() + 9e6; for k in 4: g.rules.lv[k] = [22, 14, 9, 3][k]
	g.rules.best = 3; g.rules.rate(); g.boosts(); g.rules.bank = 60.0; main.world.set_yard(main._owned(), true); main._people(); main._week(); await wait(1.5)
	# the first raid
	await click(mid(main.icons.raid)); ok(main.panels.kind == "raid", "Raid opens"); await fits("the first raid"); ok(all(RaidBits.Tab).is_empty() and says("Your first raid"), "nothing but the first raid"); ok(go().disabled and go().why == "Guns, Tools and Horses are not ready", "it says what is missing: " + go().why)
	g.rules.bank = 0.0; await wait(0.3); var had := raid.lv.duplicate(); await click(mid(bars()[0].buy)); ok(raid.lv == had or g.rules.bank > 0.0, "no cash, no Guns"); await click(mid(go())); ok(g.road.is_empty(), "and no raid yet")
	g.rules.bank = 1e6; await wait(0.3); await click(mid(bars()[0].buy)); ok(raid.met(0) and "coin" in main.sound.played, "one press fills a bar you can pay for, with a sound"); await wait(0.3); ok(go().why == "Tools and Horses are not ready", "then it says: " + go().why)
	await fill(); ok(not go().disabled, "everything is ready"); await fits("with the question"); var a: Button = find(g.story.towns[0].a[0]); ok(a != null, "somebody asks a question"); if a: await click(mid(a)); await wait(0.3); ok(g.patterns[0] == "a" and raid.view == Raid.NEXT and main.panels.kind == "raid", "you answer it"); ok(not g.unread(), "and it counts as read")
	var pay := raid.pay(0); await click(mid(go())); ok(g.road.size() == 1 and raid.stars_of(0) == 1, "the raid starts"); await see_it_through(); ok(main.panels.kind == "lit" and says("Raid complete") and says("First star won") and says("+8% income") and says("Bank of Larkin"), "the card says what you won"); ok(pay > 0 and says(Kit.cash(g.road[0].cash * (1 + g.road[0].bags * Raid.BAG))), "and how much"); await fits("the card")
	await click(mid(find("Continue"))); await wait(1.9); ok(main.watching.is_empty() and not main.panels.visible, "back at the hideout")
	# all targets
	for i in 2: raid.lv[0] += 30; raid.lv[1] += 30; raid.lv[2] += 30; raid.start(); g.unseen = -1
	raid.lv = [12, 12, 12]; if main.big: main.vista.set_road(g.road.size())
	await wait(0.4); await click(mid(main.icons.raid)); await wait(0.3); ok(all(RaidBits.Tab).size() == 2, "now there is a list"); await click(mid(all(RaidBits.Tab)[1])); await fits("the list"); var cells := all(RaidBits.Cell); ok(cells.size() == 12 and says("3 of 36 stars"), "twelve targets"); ok(cells.filter(func(c: Button) -> bool: return c.disabled).size() == 8, "eight you have not reached")
	await click(mid(cells[7])); ok(raid.view == Raid.ALL, "a dark one does nothing"); await click(mid(cells[1])); await wait(0.2); ok(raid.view == 1 and says("Bank of Larkin") and says("For the second star") and says(g.week_info(1).homecoming), "an old one opens"); await fits("an old one")
	await click(mid(all(RaidBits.Tab)[1])); await wait(0.2); ok(raid.view == Raid.ALL, "and back to the list"); await click(mid(all(RaidBits.Cell)[1])); await wait(0.2); await click(mid(find("Get ready for this one"))); await wait(0.3); ok(raid.aim == 1 and raid.view == Raid.NEXT and says("Bank of Larkin"), "you get ready for it"); await fits("going back")
	await click(mid(find("Get ready for Cold River Bridge"))); await wait(0.3); ok(raid.aim == -1 and says("Cold River Bridge"), "or for the new one after all"); raid.choose(1); g.rules.bank = 1e12; await wait(0.5); await fill(); await click(mid(go())); await see_it_through(); ok(says("Second star won") and raid.stars_of(1) == 2 and raid.aim == -1, "the second star"); await click(mid(find("Continue"))); await wait(1.9)
	# again, from the window
	await click(mid(main.icons.raid)); await wait(0.2); await click(mid(all(RaidBits.Tab)[1])); await wait(0.2); await click(mid(all(RaidBits.Cell)[0])); await wait(0.2); await click(mid(find("Watch it again"))); await wait(0.5); ok(main.watching.get("again", false) and int(main.watching.entry.n) == 0, "you can watch it again"); main.world.show_.finish(); await wait(2.4); ok(main.watching.is_empty() and g.road.size() == 4, "for nothing")
	if main.big: await click(main._to_ui(main.vista.marks[3] - Vector2(0, 8))); await wait(0.3); ok(main.panels.kind == "raid" and raid.view == int(g.road[0].n), "a place on the horizon opens that target: %d" % raid.view); await key(KEY_ESCAPE)
	else: await click(mid(main.icons.raid)); await key(KEY_ESCAPE)
	await key(KEY_1); ok(main.panels.kind == "raid" and raid.view == Raid.NEXT, "it always opens on the next raid"); await key(KEY_5); ok(main.panels.kind == "settings", "5 is Settings"); await key(KEY_ESCAPE)
	# without animation everything is simply there
	g.settings.motion = false; g.rules.bank = 1e9; await click(mid(main.icons.raid)); await wait(0.2); var one: RaidBits.Bar = bars()[0]; ok(one.tooltip_text.contains("From the gang"), "the strength says where it comes from"); await click(mid(one.buy)); ok(one.share == one.to and one.to == 1.0, "the bar is full at once"); main.panels.shut(); var e := {n = 0, star = 1, cash = 5000.0, bags = 2, at = 0.0}; main.panels.open("lit", e); await get_tree().process_frame; ok(says("+$5.50 K") and says("2 money bags: +$500"), "and the card is whole"); main.panels.shut()
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
