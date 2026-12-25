extends "res://dev/winhands.gd"
## The raid with a real mouse on the bags of gold: godot --path . res://dev/bagclick.tscn -- --offscreen --save=user://bagclick.json [--strip] part=bags|again|still|hurry|length
## The show stands still between clicks, and is stepped by hand, so a slow PC gives the same result.
var show_: RaidShow; var g: Game; var entry := {}
func at(b: Stuff.MoneyBag) -> Vector2: return main._to_ui(b.position - Vector2(0, 13) * b.m)
## To this moment; gives the real seconds it takes to get there.
func run(to: float) -> float:
	var s := 0.0; while show_.going and show_.clock < to: s += 0.02; show_.advance(0.02)
	return s
func raid(n: int, again := false) -> void:
	entry = {n = n, star = 1, cash = 1e6, bags = 0, at = g.now()}; g.road.append(entry); main._show_raid(entry, again); show_ = main.world.show_; show_.rush = 0.0; await wait(0.8)
func ended() -> void:
	show_.rush = 0.0; show_.finish(); await wait(0.6)
	if main.over().visible: main.over().shut()
	for i in 60: if not main.watching.is_empty(): await wait(0.1)
	await wait(0.9); ok(main.watching.is_empty() and main.world.show_ == null and main.world.folk.visible and main.bar_row.visible, "the town is back"); g.road.clear()
func _ready() -> void:
	var part := "bags"; var path := "user://bagclick.json"
	for a in OS.get_cmdline_user_args(): if a.begins_with("part="): part = a.trim_prefix("part=")
	for a in OS.get_cmdline_user_args(): if a.begins_with("--save="): path = a.trim_prefix("--save=")
	for e in ["", ".bak"]: if FileAccess.file_exists(path + e): DirAccess.remove_absolute(path + e)
	(load("res://main.gd") as GDScript).set("inside", true); await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.8)
	g = main.game; g.made = true; g.me.name = "Rowan"; g.met.append("grown"); for k in 5: g.rules.lv[k] = 20
	g.rules.rate(); (g.feature("guild") as Guild).create("Iron Wolves", 1, 1); g.settings.motion = part != "still"; main._apply(); main._people(); main._week(); await wait(0.3); await call(part); print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)

## Every bag that comes, clicked once, up to ten.
func bags() -> void:
	await raid(0); var got := 0; await click(Vector2(main.W * 0.5, main._tall() * 0.5)); ok(int(entry.bags) == 0 and main.watching.size() > 0, "a click on nothing gives nothing")
	run(15.6); await wait(0.1); ok(show_.bags.size() == 5, "five bags from the big blow: %d" % show_.bags.size()); ok(main.tag.visible and main.tag_text.text == show_.words.bags, "a hint says what to do: " + main.tag_text.text)
	var b: Stuff.MoneyBag = show_.bags[0]; var c := at(b); var px: float = 2.0 * Stuff.MoneyBag.EASY * main._to_ui(Vector2(1, 0)).distance_to(main._to_ui(Vector2.ZERO)) * main.K; ok(px >= 44.0, "a bag is easy to hit: %.0f pixels across" % px); print("  %.0f pixels" % px)
	for i in 40:
		while show_.going and show_.bags.is_empty(): show_.advance(0.02)
		if not show_.going or got == 10: break
		b = show_.bags[0]; if b.age < 0.5: run(show_.clock + 0.5); if not is_instance_valid(b) or b.taken: continue
		await get_tree().process_frame; var cash := g.rules.bank; var many := int(entry.bags); c = at(b); ok(on_screen(Rect2(c - Vector2(16, 16), Vector2(32, 32))), "bag %d is on screen: %s" % [got, c]); await click(c); await get_tree().process_frame
		ok(int(entry.bags) == many + 1, "a click takes bag %d at %s, %.1f s" % [got, c, show_.clock]); var x := g.rules.bank - cash; ok(x >= 50000.0 - 0.01, "and pays 5%% of the raid: %.1f" % x); ok("bag" in main.sound.played, "with a sound"); got += 1
		if got == 1: main._hover(); ok(not main.tag.visible, "the hint is gone after the first bag")
		many = int(entry.bags); await click(c); ok(int(entry.bags) - many <= 1, "one click, one bag")
		got = int(entry.bags)
	ok(got == 10, "ten bags in a raid: %d" % got); show_._bag(show_.door, Vector2(main.world.middle().x, main.world.ground), 0.0, 99.0); await get_tree().process_frame; b = show_.bags[-1]; var full := g.rules.bank; await click(at(b)); ok(int(entry.bags) == 10 and g.rules.bank - full < 50000.0 + g.rules.rate() * 4.0 and (g.feature("raid") as Raid).grab(entry) == 0.0, "an eleventh pays nothing: %s bags, %s gold, %s a second" % [entry.bags, g.rules.bank - full, g.rules.rate()])
	show_.finish(); await wait(0.8); ok(main.over().visible and main.over().kind == "lit", "then the card with the result"); await ended()

func again() -> void:
	await raid(0, true); run(16.0); await get_tree().process_frame; ok(show_.bags.is_empty(), "no bags when you watch it again"); main._hover(); ok(not main.tag.visible, "and no hint"); var b := g.rules.bank; var since := Time.get_ticks_usec()
	for x in range(100, int(main.W), 90): await click(main._to_ui(Vector2(main._to_world(Vector2(x, 0)).x, main.world.ground)))
	var paid := g.rules.bank - b - g.rules.rate() * (Time.get_ticks_usec() - since) / 1e6        # the guild earns all the while; what is left would be the clicks
	print("  beyond the income: %.0f" % paid); ok(paid < 50000.0 and int(entry.bags) == 0, "clicks pay nothing: %.0f" % paid); show_.finish(); await wait(0.5); ok(main.over().kind != "lit" or not main.over().visible, "and no card"); await ended()

func still() -> void:
	await raid(0); var s := run(3.0); await wait(0.1); ok(show_.bags.size() == 10, "all ten bags lie there: %d" % show_.bags.size())
	for i in 10: if not show_.bags.is_empty(): await click(at(show_.bags[0]))
	ok(int(entry.bags) == 10, "and can be clicked: %d" % int(entry.bags)); s += run(99.0); ok(s < 13.0, "it is short: %.1f s" % s); await ended()

func hurry() -> void:
	await raid(1); show_.rush = 1.0; await wait(0.5); await key(KEY_ESCAPE); ok(show_.rush > 1.0, "Escape speeds it up"); var t := Time.get_ticks_msec(); while show_.going and Time.get_ticks_msec() - t < 15000: await get_tree().process_frame
	ok(not show_.going, "and it ends soon: %.1f s" % ((Time.get_ticks_msec() - t) / 1000.0)); await ended()

## Every target, with few and many people.
func length() -> void:
	for i in 6:
		var clan: GuildState = (g.feature("guild") as Guild).state(); for x: String in clan.members.keys(): if x.begins_with("p"): clan.members.erase(x)
		var many: int = [0, 11, 5, 3, 19, 7][i]; for x in many: clan._add("p%d" % x, {name = "P%d" % x, role = x % 3, look = {skin = x % 6, hair = x % 6, tint = x % 5, hat = x % 4, beard = 0, cloak = x % 11, flame = 1}}, g.now())
		main._people(); await wait(0.1); await raid(i); var s := run(99.0); ok(s > 24.5 and s < 30.5, "target %d lasts %.1f s" % [i, s]); print("  target %d, %d people: %.1f s" % [i, main.world.gang.size(), s]); await ended()
