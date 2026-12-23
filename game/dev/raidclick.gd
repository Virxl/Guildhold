extends "res://dev/winhands.gd"
## Plays the Raid page with a real mouse: wt.sh raidpage check raidclick --save=user://raidclick.json [--strip] [--window=960x560]
var g: Game; var raid: Raid
## What is in front: the card after a raid while there is one, otherwise the page.
func top() -> Panels: return main.over() if main.over().visible else main.panels
func all(of: Variant) -> Array: return top().find_children("*", "", true, false).filter(func(c: Node) -> bool: return is_instance_of(c, of) and (c as Control).is_visible_in_tree())
func says(t: String) -> bool: return top().find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.is_visible_in_tree() and l.text.contains(t))
func find(t: String) -> Button:
	for b: Node in top().find_children("*", "Button", true, false): if b.is_visible_in_tree() and (b as Button).text.begins_with(t): return b
	return null
func go() -> RaidBits.Go: var x := all(RaidBits.Go); return null if x.is_empty() else x[0]
func named(i: int) -> String: return g.week_info(i).tower
## What the big button should say is missing, in the words of raid.json.
func lacks() -> String:
	var out := []
	for b in Raid.BARS: var x := raid.need(raid.target(), b) - raid.have(b); if x > 0: out.append("%d %s" % [x, raid.words.bars[b].one if x == 1 else raid.words.bars[b].name])
	return raid.words.ui.missing[out.size() - 1] % out
func cards() -> Array: return all(RaidBits.Card)
func raid_open() -> bool: return main.panels.visible and main.panels.kind == "raid" and (not main.big or main.opener == "raid")
func at_home() -> bool: return main.panels.visible and main.panels.kind == "yard" and not main.pop.visible if main.big else not main.panels.visible
## It is on the screen, it leaves the menu free, and the page never needs to scroll.
func fits(what: String) -> void:
	await wait(0.3); var r: Rect2 = top().get_global_rect(); ok(on_screen(r), "%s fits: %s in %s" % [what, r, Vector2(main.W, main._tall())]); if top() != main.panels: return
	if main.big: ok(not r.intersects(main.menu.get_global_rect()), what + " leaves the menu free")
	var b: Control = main.panels.body; ok(not b.get_parent().get_parent() is ScrollContainer and b.get_combined_minimum_size().y <= main.panels.page.y + 1.0 and b.get_combined_minimum_size().x <= main.panels.page.x + 1.0, "%s fits without scrolling: %s in %s" % [what, b.get_combined_minimum_size(), main.panels.page])
	for c: Control in all(Button): ok(on_screen(c.get_global_rect()) or c.get_parent_control() is Container and _scrolls(c), "%s: %s is on screen" % [what, c])
func _scrolls(c: Node) -> bool:
	while c:
		if c is ScrollContainer: return true
		c = c.get_parent()
	return false
## Press each button until its bar is full. What the button promises is what you get.
func fill() -> void:
	for b in Raid.BARS:
		var c: RaidBits.Card = cards()[b]; var tries := 0; var page: Control = main.panels.body
		while not raid.met(b) and tries < 40:
			var had := raid.have(b); var bank := g.rules.bank; await wait(0.05); main.panels.refresh(); var word := c.buy.a; await click(mid(c.buy)); tries += 1
			if raid.have(b) <= had or g.rules.bank >= bank: ok(false, "a press on %s buys (%d, %d, %s)" % [raid.words.bars[b].name, had, raid.have(b), c.buy.can]); break
			ok(word.begins_with("+%d " % (raid.have(b) - had)), "%s and you get %d" % [word, raid.have(b) - had])
		await wait(0.3); ok(raid.met(b) and not c.buy.visible and c.full.visible, raid.words.bars[b].name + " is full and its button is gone"); ok(tries == 0 or raid.have(b) < raid.need(raid.target(), b) + RaidBits.gain(raid, b, 1) + 2, "and hardly a step more than needed: %d of %d" % [raid.have(b), raid.need(raid.target(), b)]); ok(main.panels.body == page, "and the page was not built again")
func see_it_through() -> void:
	await wait(0.6); ok(not main.watching.is_empty() and not main.over().visible and (not main.big or not main.panels.visible), "the raid is on"); main.world.show_.finish()
	for i in 30: if main.over().kind != "lit": await wait(0.1)
	await wait(3.2)
## The button held down goes on buying as long as there is cash, and stops when it is let go.
func held() -> void:
	var c: RaidBits.Card = cards()[1]; g.rules.bank = raid.cost(1) * 1.01; raid.lv[1] = 0; await wait(0.3); var had: int = raid.lv[1]; var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.position = mid(c.buy) * main.K; e.global_position = e.position; e.pressed = true; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame; ok(raid.lv[1] > had, "pressed, it buys at once: %d" % (raid.lv[1] - had))
	had = raid.lv[1]; for i in 40: if raid.lv[1] == had: g.rules.bank = maxf(g.rules.bank, raid.cost(1) * 1.01); await wait(0.05)
	ok(raid.lv[1] > had and not raid.met(1), "and held, it goes on: %d" % (raid.lv[1] - had)); e = e.duplicate(); e.pressed = false; Input.parse_input_event(e); await wait(0.1); had = raid.lv[1]; g.rules.bank = 1e6; await wait(0.7); ok(raid.lv[1] == had and raid.can_train(1), "let go, it stops: %d" % (raid.lv[1] - had))
func _ready() -> void:
	for f in ["user://raidclick.json", "user://raidclick.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	(load("res://main.gd") as GDScript).set("inside", true); await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.8); g = main.game; raid = g.feature("raid"); raid.rest_time = 0.0
	g.made = true; g.me.name = "Rowan"; g.clicks = 40; g.shifts_worked = 3; g.crew = 4; g.crew_at = g.now() + 9e6; for k in 4: g.rules.lv[k] = [22, 14, 9, 3][k]
	g.rules.best = 3; g.rules.rate(); g.boosts(); g.rules.bank = 60.0; main.world.set_yard(main._owned(), true); main._people(); main._week(); await wait(1.5)
	# the first raid
	await click(mid(main.icons.raid)); ok(raid_open(), "Raid opens"); await fits("the first raid"); ok(all(RaidBits.Tab).is_empty() and says(raid.words.ui.first), "nothing but the first raid"); ok(go().disabled and go().why == lacks(), "it says what is missing: " + go().why)
	g.rules.bank = 0.0; await wait(0.3); var had := raid.lv.duplicate(); await click(mid(cards()[0].buy)); ok(raid.lv == had or g.rules.bank > 0.0, "no gold, no Weapons"); await click(mid(go())); ok(g.road.is_empty(), "and no raid yet")
	g.rules.bank = 1e6; await wait(0.3); await click(mid(cards()[0].buy)); ok(raid.met(0) and "coin" in main.sound.played, "one press fills a bar you can pay for, with a sound"); await wait(0.3); ok(go().why == lacks() and go().why.begins_with("You still need %d " % (raid.need(0, 1) - raid.have(1))), "then it says: " + go().why)
	await held(); await fill(); ok(not go().disabled, "everything is ready"); await fits("with the question"); var a: Button = find(g.story.towns[0].a[0]); ok(a != null, "somebody asks a question"); if a: await click(mid(a)); await wait(0.3); ok(g.patterns[0] == "a" and raid.view == Raid.NEXT and raid_open(), "you answer it"); ok(not g.unread(), "and it counts as read")
	var pay := raid.pay(0); await click(mid(go())); ok(g.road.size() == 1 and raid.stars_of(0) == 1, "the raid starts"); await see_it_through(); ok(main.over().visible and main.over().kind == "lit" and says(raid.words.card.title) and says(raid.words.card.star[0]) and says("+8% income") and says(named(0)) and says(named(1)), "the card says what you won"); ok(pay > 0 and says(Kit.cash(g.road[0].cash * (1 + g.road[0].bags * Raid.BAG))), "and how much"); await fits("the card")
	await click(mid(find(raid.words.card.go))); await wait(1.9); ok(main.watching.is_empty() and at_home(), "back in town")
	# all targets
	for i in 2: raid.lv[0] += 30; raid.lv[1] += 30; raid.lv[2] += 30; raid.start(); g.unseen = -1
	for b in 3: raid.lv[b] = 0; raid.lv[b] = 12 / RaidBits.gain(raid, b, 1)
	if main.big: main.vista.set_road(g.road.size())
	await wait(0.4); await click(mid(main.icons.raid)); await wait(0.3); ok(all(RaidBits.Tab).size() == 2, "now there is a list"); await click(mid(all(RaidBits.Tab)[1])); await fits("the list"); var cells := all(RaidBits.Cell); ok(cells.size() == 12 and says(raid.words.ui.won % [3, 36]), "twelve bosses"); ok(cells.filter(func(c: Button) -> bool: return c.disabled).size() == 8, "eight you have not reached")
	await click(mid(cells[7])); ok(raid.view == Raid.ALL, "a dark one does nothing"); await click(mid(cells[1])); await wait(0.2); ok(raid.view == 1 and says(named(1)) and says(raid.words.ui.for_star[1]) and says(g.week_info(1).homecoming), "an old one opens"); await fits("an old one")
	await click(mid(all(RaidBits.Tab)[1])); await wait(0.2); ok(raid.view == Raid.ALL, "and back to the list"); await click(mid(all(RaidBits.Cell)[1])); await wait(0.2); await click(mid(find(raid.words.ui.choose_star % raid.words.ui.star_name[1]))); await wait(0.3); ok(raid.aim == 1 and raid.view == Raid.NEXT and says(named(1)), "you get ready for it"); await fits("going back")
	await click(mid(find(raid.words.ui.instead % RaidPanel._lower(named(3))))); await wait(0.3); ok(raid.aim == -1 and says(named(3)), "or for the new one after all"); raid.choose(1); g.rules.bank = 1e12; print("RESULT prices ", range(3).map(func(b: int) -> String: return "%d of %d for %s" % [raid.have(b), raid.need(raid.target(), b), raid.cost(b)])); g.rules.bank = 1e18; await wait(0.5); await fill(); await click(mid(go())); await see_it_through(); ok(says(raid.words.card.star[1]) and raid.stars_of(1) == 2 and raid.aim == -1, "the second star"); await click(mid(find(raid.words.card.go))); await wait(1.9)
	# again, from the window
	await click(mid(main.icons.raid)); await wait(0.2); await click(mid(all(RaidBits.Tab)[1])); await wait(0.2); await click(mid(all(RaidBits.Cell)[0])); await wait(0.2); await click(mid(find(raid.words.ui.watch))); await wait(0.5); ok(main.watching.get("again", false) and int(main.watching.entry.n) == 0, "you can watch it again"); main.world.show_.finish(); await wait(2.4); ok(main.watching.is_empty() and g.road.size() == 4, "for nothing")
	if main.big: await click(main._to_ui(main.vista.marks[3] - Vector2(0, 8))); await wait(0.3); ok(raid_open() and raid.view == int(g.road[0].n), "a place on the horizon opens that target: %d" % raid.view); await key(KEY_ESCAPE)
	else: await click(mid(main.icons.raid)); await key(KEY_ESCAPE)
	await key(KEY_2); ok(raid_open() and raid.view == Raid.NEXT, "it always opens on the next raid"); await key(KEY_5); ok(main.panels.kind == "settings", "5 is Settings"); await key(KEY_ESCAPE)
	# without animation everything is simply there
	g.settings.motion = false; g.rules.bank = 1e9; await click(mid(main.icons.raid)); await wait(0.2); var one: RaidBits.Card = cards()[0]; ok(one.tooltip_text.contains(raid.words.ui.from_gang % raid.gang(0)), "the strength says where it comes from"); await click(mid(one.buy)); ok(one.track.v == 1.0 and one.have == float(raid.have(0)), "the bar is full at once"); await key(KEY_ESCAPE); var e := {n = 0, star = 1, cash = 5000.0, bags = 2, at = 0.0}; main.panels.open("lit", e); await get_tree().process_frame; ok(says("+" + Kit.cash(5500.0)) and says(raid.words.card.bags % [2, Kit.cash(500.0)]), "and the card is whole"); main.over().shut()
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
