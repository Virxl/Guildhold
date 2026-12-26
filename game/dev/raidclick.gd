extends "res://dev/winhands.gd"
## Plays the Raid page with a real mouse, from "no guild" to the card after a win: raidclick.tscn -- --offscreen --save=user://raidclick.json [members=20] [--strip] [--window=960x560] [part=fight|win]
var g: Game; var raid: Raid; var gl: Guild; var many := 1; var u: Dictionary = GuildState.data.raid
## What is in front: the card after a raid while there is one, otherwise the page.
func top() -> Panels: return main.over() if main.over().visible else main.panels
func all(of: Variant) -> Array: return top().find_children("*", "", true, false).filter(func(c: Node) -> bool: return is_instance_of(c, of) and (c as Control).is_visible_in_tree())
func one(of: Variant) -> Control: var x := all(of); return null if x.is_empty() else x[0]
func says(t: String) -> bool: return top().find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.is_visible_in_tree() and l.text.contains(t))
func find(t: String) -> Button:
	for b: Node in top().find_children("*", "Button", true, false): if b.is_visible_in_tree() and (b as Button).text.begins_with(t): return b
	return null
func tap(t: String) -> void: var b := find(t); ok(b != null, "there is a button " + t); if b: await click(mid(b)); await wait(0.4)
func open_raid() -> void:
	if main.panels.visible and main.panels.kind == "raid" and (not main.big or main.opener == "raid"): main.panels.open("raid")
	else: await click(mid(main.icons.raid))
	await wait(0.4); ok(main.panels.visible and main.panels.kind == "raid", "the menu opens the Raid page")
func press(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.position = at * main.K; e.global_position = e.position; e.pressed = down; Input.parse_input_event(e); await get_tree().process_frame
func sum() -> int: return gl.state().part(0) + gl.state().part(1) + gl.state().part(2)
func hits() -> int: return raid.hits()
## The page is on the screen, needs no scrolling, no button hangs over an edge, no two buttons lie on each other, and no word is too small or cut off.
func fits(what: String) -> void:
	await wait(0.3); var r: Rect2 = top().get_global_rect(); ok(on_screen(r), "%s is on screen: %s, needs %s, page %s" % [what, r, main.panels.get_combined_minimum_size(), main.panels.page]); var page: Control = one(RaidCard) if top().kind == "lit" else one(RaidPanel)
	if page == null: ok(false, what + " is there"); return
	var z := page.get_combined_minimum_size()
	if page is RaidPanel: ok(z.y <= page.room.y + 1.0 and z.x <= page.room.x + 1.0, "%s fits without scrolling: %s in %s" % [what, z, page.room]); ok(page.size.y > page.room.y * 0.93 or main.panels.fixed == Vector2.ZERO, "%s fills its place: %s of %s" % [what, page.size, page.room])
	var b: Array = all(Button)
	for c: Control in b: ok(r.grow(1.0).encloses(c.get_global_rect()), "%s: %s is on the page" % [what, c]); for q: Control in b: ok(q == c or not q.get_global_rect().grow(-1.0).intersects(c.get_global_rect().grow(-1.0)), "%s: %s and %s are apart" % [what, c, q])
	for l: Label in all(Label): ok(l.get_theme_font_size("font_size") >= 14 and r.grow(1.0).encloses(l.get_global_rect()), "%s: \"%s\" can be read" % [what, l.text]); if l.clip_text and l.text != "": ok(l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x <= l.size.x + 1.0, "%s: \"%s\" is not cut off" % [what, l.text])


func _ready() -> void:
	var path := "user://raidclick.json"; var part := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("members="): many = int(a.trim_prefix("members="))
		if a.begins_with("part="): part = a.trim_prefix("part=")
		if a.begins_with("--save="): path = a.trim_prefix("--save=")
	for e in ["", ".bak"]: if FileAccess.file_exists(path + e): DirAccess.remove_absolute(path + e)
	(load("res://main.gd") as GDScript).set("inside", true); await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.8); g = main.game; raid = g.feature("raid"); gl = g.feature("guild")
	g.made = true; g.me.name = "Rowan"; g.me.role = 1; g.clicks = 40; g.shifts_worked = 3; g.met.append("grown"); for q: Dictionary in g.first.goals: g.met.append(q.id)
	for k in 4: g.rules.lv[k] = [22, 14, 9, 3][k]
	g.rules.best = 3; g.rules.rate(); g.boosts(); main.world.set_yard(main._owned(), true); main._people(); main._week(); await wait(1.5)
	if part != "win": await _no_guild(); await _picking(); await _supplies(); await _fighting()
	if part != "fight":
		if gl.state() == null: _guild(); await open_raid()
		await _winning(); await _long(); await _still_()
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)


func _no_guild() -> void:
	await open_raid(); ok(raid.phase() == "none" and says(u.none), "without a guild it says so"); await fits("no guild"); await tap(GuildState.data.ui.make); ok(main.panels.kind == "company", "and leads to the Guild page"); _guild()
func _guild() -> void:
	gl.link = LocalGuild.new(); gl.link.me = "me"; gl.create("Iron Wolves", 3, 1); var s := gl.state()
	for i in range(1, many): s._add("p%d" % i, {name = "Member %d" % i, role = i % 3, look = {skin = i % 6}}, g.now())


func _picking() -> void:
	await open_raid(); ok(says(u.pick) and all(RaidBoard.Poster).size() == 12, "twelve bosses to pick from"); await fits("picking"); ok(all(RaidBoard.Poster).filter(func(c: RaidBoard.Poster) -> bool: return c.best).map(func(c: RaidBoard.Poster) -> int: return c.n) == [0], "the first one is recommended"); ok(find(u.start) != null, "and can be started")
	await click(mid(all(RaidBoard.Poster)[4])); await wait(0.3); ok(find(u.start) == null and says(u.locked_tip % [int(GuildState.boss(4).level), 1]) and says(g.week_info(4).tower), "a locked one says when it opens"); await fits("a locked boss"); await tap(u.to_guild); ok(main.panels.kind == "company", "and how to get there")
	await open_raid(); await click(mid(all(RaidBoard.Poster)[0])); await wait(0.3); var s := gl.state(); s.members.boss = s.members.me.duplicate(true); s.members.me.rank = "member"; main.panels.open("raid"); await wait(0.3); ok(find(u.start) == null and says(u.only_officers), "a plain member cannot start"); s.members.boss.seen = 0.0; s.members.boss.played = 0.0; main.panels.open("raid"); await wait(0.3); ok(find(u.start) != null, "but can when nobody in charge has played for days"); s.members.erase("boss"); s.members.me.rank = "leader"; main.panels.open("raid"); await wait(0.3)
	await tap(u.start); ok(raid.phase() == "prepare" and raid.target() == 0 and says(u.prepare) and one(RaidReady) != null, "one click starts the raid"); ok("raid" in main.sound.played, "with a sound")


func _supplies() -> void:
	await fits("supplies"); ok(all(RaidReady.Supply).size() == 3, "three supplies"); var s := gl.state(); var c: RaidReady.Supply = all(RaidReady.Supply)[1]; g.rules.bank = 0.0; await wait(0.3); ok(not c.buy.can, "no gold, dark button"); await click(mid(c.buy)); ok(sum() == 0, "and nothing happens")
	g.rules.bank = 1e12; await wait(0.3); var page := one(RaidReady); var cost := raid.supply_price(1); var word := c.buy.a; await click(mid(c.buy)); ok(s.part(1) == 2 and word == u.bring % 2, "a Mage brings two potions: %d, \"%s\"" % [s.part(1), word]); ok(absf(1e12 - g.rules.bank - cost) < maxf(1.0, g.rules.rate() * 2.0), "for the price on the button"); ok("coin" in main.sound.played, "with a sound"); await wait(0.3); ok(says("%d / %d" % [2, s.raid.need]), "the number goes up"); ok(raid.supply_price(1) > cost, "the next one costs more")
	if many > 1: s._bring("p1", 0, 5, g.now()); await wait(0.4); ok(says(u.you % 2) and c.from.get_child_count() >= 1 and all(Kit.Face).size() >= 1, "you see what others brought")
	g.rules.charges = 2.4; await wait(0.4); var had := sum(); var jobs := g.shifts_worked; await fits("with quests waiting"); await tap(u.quest_many % 2); ok(g.shifts_worked == jobs + 2 and sum() == had + 2, "two quests bring two supplies: %d, then %d" % [had, sum()]); await wait(0.3); ok(says(u.quest_wait.left(10)), "then it says when the next quest is there")
	ok(one(RaidReady) == page, "all this happens in place"); g.rules.bank = 1e15
	for b in 3: while raid.phase() == "prepare" and s.part(b) < int(s.raid.need) - 1: s._bring("me", b, 1, g.now())
	for b in 3:
		if raid.phase() != "prepare": break
		g.rules.bank = 1e15; await wait(0.3); c = all(RaidReady.Supply)[b]; if raid.supply_full(b): continue
		ok(c.buy.a == u.bring % 1, "the last one is one: " + c.buy.a); await click(mid(c.buy)); await wait(0.3); if raid.phase() == "prepare": ok(c.full.visible and not c.buy.visible, "full")
	ok(raid.phase() == "fight" and says(u.fight) and one(RaidFight) != null, "all three full: the fight begins"); ok(one(RaidPanel.Steps) != null and one(RaidPanel.Steps).at == 1, "the steps on top say so")


func _fighting() -> void:
	ok(says(u.begins), "and the page says so"); await wait(2.4); ok(not says(u.begins), "for a moment"); await fits("the fight"); var s := gl.state(); s.raid.hp = 1e6; s.raid.most = 1e6; await wait(0.4); var f: RaidFight = one(RaidFight); ok(hits() == 10 and f.hit.can, "ten attacks"); await click(mid(f.hit)); ok(hits() == 9 and s.raid.hp < 1e6, "a click attacks: %.0f damage" % (1e6 - s.raid.hp)); await wait(0.4); ok(says(u.hits % [9, 10]), "and says how many are left")
	var hp: float = s.raid.hp; await click(mid(f.hero)); ok(hits() == 8 and s.raid.hp < hp, "so does a click on the boss"); await wait(0.4); await press(mid(f.hit), true); await wait(1.5); await press(mid(f.hit), false); var left := hits(); ok(left <= 6 and left >= 2, "held down it goes on: %d left" % left); await wait(0.7); ok(hits() == left, "until you let go")
	if many > 1: ok(f.ranks[0][0].visible and says("1. Rowan"), "who did how much")
	await _skills(f)
	hp = 1e6 * 0.75 + 0.5; s.raid.hp = hp; s.members.me.hits = 5.0; s.members.me.hits_at = g.now(); await wait(0.4); var bank := g.rules.life; await click(mid(f.hit)); await wait(0.8); ok(int(s.raid.quarters) == 1 and g.rules.life - bank >= raid.pay(0) * 0.24, "gold at 75 percent: %s" % Kit.cash(g.rules.life - bank)); ok(f.health.done == 1, "and its mark is ticked")
	s.members.me.hits = 0.5; s.members.me.hits_at = g.now(); await wait(0.5); ok(not f.hit.can and says(u.hits % [0, 10]) and f.hit.line.begins_with(u.hits_none.left(10)), "no attacks left: " + f.hit.line); hp = s.raid.hp; await click(mid(f.hit)); await click(mid(f.hero)); ok(s.raid.hp == hp, "then a click does nothing"); ok(one(RaidFight) == f, "all this happens in place"); await fits("out of attacks")
	await tap(u.train); await wait(0.5); var tr: Control = shop().cards[RaidBits.ICONS[int(GuildState.boss(raid.target()).weak)]]; ok(main.opener == "yard" and on_screen(tr.get_global_rect()) and shop().is_visible_in_tree(), "Train leads to the upgrades, and to what the boss is weak to"); await open_raid(); ok(one(RaidFight) != null and not says(u.begins), "and back in the fight, without the start again")
	await tap(u.stop); ok(says(u.stop_sure) and raid.phase() == "fight", "it asks before calling off"); await fits("the question"); await tap(u.stop_keep); ok(raid.phase() == "fight" and not says(u.stop_sure), "keep going"); await tap(u.stop); await tap(u.stop); ok(raid.phase() == "pick" and says(u.pick), "or call it off")
	await wait(0.4); ok(raid.next_start() > 0.0 and find(u.start) == null and main.panels.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text.begins_with(u.next_in.left(12))) and find(u.tasks) != null, "one raid a week: it says when the next is"); await fits("waiting for the next week"); await tap(u.tasks); ok(main.panels.kind == "company", "and leads to the guild tasks"); gl.state().raid_week = -1; await open_raid()


## The special attack beside the big button, and the weak spot on the boss.
func _skills(f: RaidFight) -> void:
	var s := gl.state(); var me: Dictionary = s.members.me; s.raid.hp = 9.9e5; me.hits = 9.0; me.hits_at = g.now(); me.charge = 3; s.raid.spot = {}; await wait(0.4); ok(f.skill.is_visible_in_tree() and not f.skill.can and f.skill.n == 3, "the special attack shows its charge"); var hp: float = s.raid.hp; await click(mid(f.skill)); ok(s.raid.hp == hp and hits() == 9, "and does nothing yet")
	me.charge = 5; await wait(0.4); ok(f.skill.can and f.skill.tooltip_text.contains("5"), "ready"); var off := InputEventMouseMotion.new(); off.position = Vector2(4, 4); off.global_position = off.position; Input.parse_input_event(off); await wait(0.4); await fits("a special attack ready"); await press(mid(f.skill), true); await wait(0.7); ok(says(u.skills[1].name), "its name with the damage"); await wait(0.4); await press(mid(f.skill), false); ok(s.raid.hp < hp and hits() == 8 and raid.last.how == "skill" and int(me.charge) == 0, "one press, one attack: %s" % raid.last); await wait(0.5); ok(not f.skill.can, "then it charges again")
	s.raid.spot = {me = 1}; f._mark(); await wait(0.3); var m := f.mark; ok(m != null and on_screen(m.get_global_rect()) and f.hero.get_global_rect().encloses(m.get_global_rect()) and m.size.x >= 48.0, "a weak spot on the boss"); hp = s.raid.hp; await click(mid(m)); await wait(0.3); ok(raid.last.how == "spot" and hits() == 7 and s.raid.hp < hp and (not is_instance_valid(m) or f.mark != m), "a click on it is a stronger attack: %s" % raid.last)
	s.raid.spot = {me = 1}; f._mark(); m = f.mark; m.left = 0.2; await wait(0.6); ok(not is_instance_valid(m), "it goes by itself"); s.raid.open = 4; await wait(0.4); ok(says(u.open % [4, 20]), "what a Knight has done for the next attacks"); await fits("more damage for the next attacks"); s.raid.open = 0; s.raid.spot = {}; await wait(0.3); ok(not says(u.open % [4, 20]), "and gone")
	g.settings.motion = false; s.raid.spot = {me = 1}; f._mark(); m = f.mark; await wait(0.6); ok(is_instance_valid(m) and m.left == RaidBits.Spot.LONG, "without animations it stays"); await click(mid(m)); await wait(0.2); ok(raid.last.how == "spot", "until it is used"); g.settings.motion = true; s.raid.spot = {}; me.hits = 5.0; await wait(0.3)


func _winning() -> void:
	await tap(u.start); var s := gl.state(); for b in 3: s._bring("me", b, 9999, g.now())
	await wait(2.6); s.raid.hp = 1.0; s.raid.quarters = 3; var f: RaidFight = one(RaidFight); await click(mid(f.hit)); await wait(0.8); ok(not main.watching.is_empty() and not main.over().visible and (not main.big or not main.panels.visible), "the last hit starts the scene"); ok(g.road.size() == 1 and s.raid.is_empty() and s.won.get("0") == 1, "the raid is won"); main.world.show_.finish()
	for i in 30: if main.over().kind != "lit" or not main.over().visible: await wait(0.1)
	await wait(3.4); ok(says(u.won) and says(u.trophy_won % 8) and says(u.renown_won % int(GuildState.boss(0).renown)) and says(g.week_info(0).tower), "the card says what you won"); ok(says(Kit.cash(g.road[0].cash)), "and how much: " + Kit.cash(g.road[0].cash)); ok(says(u.found) == (not g.road[0].drops.is_empty()), "and what was found"); await fits("the card"); await tap(u.next); await wait(2.4); ok(main.watching.is_empty() and not main.over().visible and main.bar_row.visible, "then the guild is back")


## The second boss: a longer list to fill, by holding the button.
func _long() -> void:
	gl.state().renown = GuildState.renown_for(4); await open_raid(); ok(raid.target() == 1 and all(RaidBoard.Poster)[1].best and all(RaidBoard.Poster)[4].open == false, "the next boss is recommended"); await click(mid(all(RaidBoard.Poster)[0])); await wait(0.3); ok(says(u.beaten_one) and find(u.watch) != null, "a beaten one says so, and can be watched"); await fits("a beaten boss"); await tap(u.watch); await wait(0.6); ok(main.watching.get("again", false), "watch it again"); main.world.show_.finish(); await wait(3.0); ok(main.watching.is_empty() and g.road.size() == 1, "for nothing")
	await open_raid(); await click(mid(all(RaidBoard.Poster)[3])); await wait(0.3); await tap(u.start); ok(raid.target() == 3, "you can pick another than the recommended one"); g.rules.bank = 1e15; await wait(0.4); var c: RaidReady.Supply = all(RaidReady.Supply)[0]; await press(mid(c.buy), true); await wait(1.1); await press(mid(c.buy), false); var had := gl.state().part(0); ok(had >= 4, "held down it goes on bringing: %d" % had); await wait(0.5); ok(gl.state().part(0) == had, "until you let go")
	await key(KEY_ESCAPE); await wait(0.3); await key(KEY_3); await wait(0.3); ok(main.panels.kind == "raid" and one(RaidReady) != null, "the key 3 opens it as you left it")


## Without moving pictures everything is there at once.
func _still_() -> void:
	g.settings.motion = false; main.panels.open("raid"); await wait(0.3); await fits("still"); var s := gl.state(); for b in 3: s._bring("me", b, 9999, g.now())
	await wait(0.6); ok(one(RaidFight) != null and not says(u.begins), "the fight is there without a show"); var f: RaidFight = one(RaidFight); var hp: float = s.raid.hp; await click(mid(f.hit)); ok(s.raid.hp < hp and f.health.late == f.health.v or many > 1, "and the health bar is right at once")
	main.panels.open("lit", {n = 0, star = 1, cash = 5000.0, bags = 2, at = 0.0}); await get_tree().process_frame; await get_tree().process_frame; ok(says("+" + Kit.cash(5500.0)) and says(u.bags % [2, Kit.cash(500.0)]), "and the card is whole"); main.over().shut()
