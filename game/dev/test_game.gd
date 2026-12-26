extends SceneTree
## godot --headless --path . --script res://dev/test_game.gd     Time, the gang, the story, the first steps and the save file.
var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func fresh(p := "user://test_game.json") -> Game:
	for f in [p, p + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = p; g.start(); return g
func _init() -> void:
	# time away pays what the rules say, and the same however it is sliced
	var g := fresh(); g.rules.lv[2] = 10; g.rules.best = 2; var before := g.rules.life; var rate := g.rules.rate(); g.skip += 40 * 3600.0; var r := g.visit(); ok(absf((g.rules.life - before) / rate / 3600.0 - 28.0) < 0.01 and absf(r.hours - 40.0) < 0.01 and g.road.is_empty(), "40 hours count as 28, and no raid happens by itself")
	for role in 3: for gap: float in [0.2, 23.0, 50.0, 30 * 24.0]:
		var ends := []
		for slice: float in [gap * 3600.0, 3 * 3600.0, 45.0 if gap < 60 else 1800.0]:
			g = fresh(); g.made = true; g.me.role = role; g.rules.lv[2] = 10; g.rules.best = 2; var t0 := 1766400000.0; g.started = t0; g.last_seen = t0; g.last_touch = t0; var t := t0; var end := t0 + gap * 3600.0
			while t < end: t = minf(t + slice, end); g.advance(t)
			ends.append([g.rules.life, g.rules.charges])
		for e: Array in ends.slice(1): ok(absf(e[0] / ends[0][0] - 1) < 1e-6 and absf(e[1] - ends[0][1]) < 1e-3, "%s h, class %d, sliced: %s against %s" % [gap, role, e, ends[0]])
	# small jobs: one in four minutes while you play, a quarter sooner for a rider, slower when you are gone
	for q: Array in [[0, 1.0], [2, 1.25], [0, 2.0]]:        # the first few come twice as fast
		g = fresh(); g.made = true; g.shifts_worked = Game.FIRST_JOBS if q[1] < 2.0 else 0; g.me.role = q[0]; for i in 48: g.skip += 5.0; g.touch()
		ok(absf(g.rules.charges - q[1]) < 0.02, "four minutes of play bring %s jobs, got %f" % [q[1], g.rules.charges])
	g = fresh(); g.shifts_worked = Game.FIRST_JOBS; g.skip += 600.0; g.advance(g.now()); ok(g.rules.charges < 300.0 / 240.0 + 300.0 / 1440.0 + 0.01, "and few when nobody is there"); g.rules.charges = 2.5; var took := g.take_shifts(); ok(took.count == 2 and g.shifts_worked == Game.FIRST_JOBS + 2 and absf(took.supplies - 2 * 180.0 * g.rules.rate()) < 1e-6, "all that wait are done at once")
	# clicks
	g = fresh(); var first := g.click(); ok(absf(first - 1.0) < 0.01 and g.clicks == 1 and g.rules.bank == first and g.rules.life == first, "a click is a dollar"); g.made = true; g.me.role = 0; ok(absf(g.click_worth() - 2.0) < 0.02, "two for a gunslinger"); g.me.role = 1; g.rules.lv[2] = 40; ok(absf(g.click_worth() / pow(1.0 + g.rules.rate() * 0.006, 0.76) - 1.0) < 1e-6 and g.click_worth() > 100.0, "and more later"); var paid := 0
	for i in 200: if g.click() > 0.0: paid += 1
	ok(paid <= 3 * Game.CLICKS and paid >= Game.CLICKS - 2, "a machine that clicks gets nowhere: %d of 200" % paid)
	g = fresh(); ok(g.week_info(3) == g.content.weeks[3] and g.week_info(500).tower == g.content.weeks[8].tower, "the bosses come round again")
	g = fresh(); ok(g.save(), "a save says it worked"); g.path = "user://no_such_folder/x.json"; ok(not g.save(), "and says when it did not")
	# somebody new, and an older yard
	g = fresh(); g.start(); ok(not g.made and g.goal_now().id == "stone", "a new game starts with one step"); g.rules.bank = 500.0; g.road.append({n = 0, star = 1, cash = 5.0, bags = 0, at = 0.0}); g.save(); var kept := DirAccess.get_files_at("user://").size()
	var who := {name = "Wren", company = "The Long Watch", role = 2, skin = 6, hair = 2, tint = 0, hat = 4, beard = 0, cloak = 4, flame = 7}; g.begin(who); ok(g.made and g.road.is_empty() and g.rules.bank == 0.0 and g.week_n == 0, "a new journey starts clean"); ok(DirAccess.get_files_at("user://").size() == kept + 1, "and the old one is kept beside it")
	for f in DirAccess.get_files_at("user://"): if f.contains("_before_") and f.begins_with(g.path.get_file().trim_suffix(".json")): DirAccess.remove_absolute("user://" + f)
	var m := g.members(); ok(m[0].name == "Wren" and m.size() == 1, "you are on your own until others join your guild"); g.clicks = 10; ok(g.goal_step().id == "stone" and g.goal_now().id == "pick", "steps follow one another"); g.rules.lv[0] = 5; g.goal_step(); ok(g.goal_now().id == "pick", "business levels are not a crowbar"); (g.feature("clicks") as Clicks).levels.crowbar = 1; g.goal_step(); ok(g.goal_now().id == "cart", "done early counts")
	g.rules.lv[0] = 5; ok(not g.quests_open() and not g.feature("guild").open(), "not at once"); (g.feature("clicks") as Clicks).levels.crowbar = 0; g.rules.lv[0] = 1 + Game.QUESTS_FROM; ok(g.quests_open() and not g.feature("goals").open() and not g.feature("guild").open(), "quests first"); g.rules.lv[0] = 1 + Game.GOALS_FROM; ok(g.feature("goals").open() and not g.feature("guild").open(), "then goals"); g.rules.lv[0] = 1 + Game.CLAN_FROM; ok(g.feature("guild").open() and not g.page_open("raid") and not g.page_open("gear"), "then guilds")
	ok(g.save(), "saved"); var o := Game.new(g.content); o.path = g.path; o.start(); ok(o.made and JSON.stringify(o.me) == JSON.stringify(g.me) and o.met == g.met and not o.rules._legacy, "you are still you after loading")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path)); for k in ["made", "me", "crew", "crew_at", "met", "shifts_worked"]: d.erase(k)
	d.rules.erase("legacy_economy"); d.started = g.now() - 4000.0; var f2 := FileAccess.open(g.path, FileAccess.WRITE); f2.store_string(JSON.stringify(d)); f2.close(); o = Game.new(g.content); o.path = g.path; o.start(); ok(not o.made and o.rules._legacy and o.rules.price(1) <= 160.0, "a yard from before never pays more")
	ok(o.rules.prestige(1) and absf(o.rules.price(1) - Rules.new().price(1)) < 0.01, "and rebuilding is the same for everyone"); var bad_ := {name = "x".repeat(99), skin = 99, flame = -4, role = "no"}; d.me = bad_; d.made = true; f2 = FileAccess.open(g.path, FileAccess.WRITE); f2.store_string(JSON.stringify(d)); f2.close(); o = Game.new(g.content); o.path = g.path; o.start(); ok(o.members().size() == 1 and o.me.name.length() <= 24 and o.me.skin < 7, "a damaged face does no harm")
	# starting over never loses the only good copy
	g = fresh(); g.start(); g.rules.bank = 777.0; g.save(); g.save(); var bf := FileAccess.open(g.path, FileAccess.WRITE); bf.store_string("{broken"); bf.close(); var o2 := Game.new(g.content); o2.path = g.path; o2.start(); ok(o2.loaded and o2.rules.bank >= 777.0 and o2.begin(who), "a new journey over a damaged file"); o2.save(); o2.save(); var found := false
	for file in DirAccess.get_files_at("user://"): if file.begins_with(g.path.get_file().trim_suffix(".json") + "_before_") and FileAccess.get_file_as_string("user://" + file).contains("\"bank\":777"): found = true
	ok(found, "the good copy is kept")
	# the words follow what you do
	g = fresh(); g.start(); g.begin(who); g.clicks = 3; ok(g.goal_help(g.goal_now()).contains("3 of 10"), "it counts the blows"); g.clicks = 10; g.goal_step(); ok(g.goal_now().id == "pick" and g.goal_help(g.goal_now()).contains("13"), "it says what to save"); g.rules.bank = 40.0; ok(g.goal_help(g.goal_now()) == g.goal_now().help, "then what to do")
	for x: Dictionary in g.first.goals: ok(not g.goal_help(x).contains("%"), "words for " + x.id)
	g.rules.tools = 50; g.rules.lv[1] = 0; ok(absf(g.rules.station_rate_after(0) - g.rules.station_rate(0) * 2.25) < 0.001, "one more level of the strongbox more than doubles it at level 1")
	# five weeks away: no more than 60 hours of income, and everything still there
	g = fresh(); g.rules.lv[2] = 10; g.rules.best = 2; before = g.rules.life; rate = g.rules.rate(); g.skip += 35 * 86400.0; r = g.visit(); ok(absf((g.rules.life - before) / rate / 3600.0 - 60.0) < 0.1 and g.week_n == 0, "five weeks away")
	# no purchase may ever lower income, whatever the plan (this once froze a plan for good)
	seed(5)
	for p in 4:
		for i in 60:
			var x := Rules.new(); x.plan = p; var top := randi() % 19
			for k in top + 1: x.lv[k] = 1 + randi() % 120
			x.best = top; x.bank = 1e290; var was := x.rate(); var k := randi() % (top + 2); var own := x.station_rate(k); x.buy(k, 1); ok(x.rate() >= was and x.station_rate(k) > own, "plan %d: buying station %d took income from %s to %s" % [p, k, was, x.rate()])
		var y := Rules.new(); y.plan = p; y.bank = 1e60
		for i in 4000: var q := y.best_buy(); y.buy(q.k, q.n)
		ok(y.best == 19, "plan %d: the suggested buy reaches the last station" % p)
	# clock set back
	g = fresh(); var life := g.rules.life; g.skip -= 5000; g.visit(); ok(g.rules.life == life and g.last_seen <= g.now(), "clock going back is harmless")
	# save: round trip, damaged file, backup, rubbish
	g = fresh(); g.rules.lv[3] = 7; g.rules.bank = 1234.5; g.settings.fps = 60; g.save(); g.save()
	var h := Game.new(g.content); h.path = g.path; ok(h.load_save() and h.rules.lv[3] == 7 and h.settings.fps == 60, "save and load")
	var f := FileAccess.open(g.path, FileAccess.WRITE); f.store_string("{\"rules\": {\"bank\": 12"); f.close(); h = Game.new(g.content); h.path = g.path; ok(h.load_save() and h.rules.lv[3] == 7, "a cut-off save falls back to the backup")
	h.save(); var k2 := Game.new(g.content); k2.path = g.path + ".bak"; ok(k2.load_save() and k2.rules.lv[3] == 7, "a damaged save never overwrites the good backup")
	# a main save that parses but has a broken number must fall back too
	g = fresh(); g.rules.lv[3] = 7; g.rules.life = 5e6; g.save(); g.save(); var txt := FileAccess.get_file_as_string(g.path); f = FileAccess.open(g.path, FileAccess.WRITE); f.store_string(txt.replace("\"life\":5", "\"life\":\"x\",\"was\":5")); f.close()
	h = Game.new(g.content); h.path = g.path; ok(txt.contains("\"life\":5") and h.load_save() and absf(h.rules.life - 5e6) < 1, "a broken number falls back to the backup")
	# a save from version 0.2: the weeks behind you are raids with a star, the old trade is a class, and nothing else changes
	g = fresh(); g.rules.lv[3] = 7; g.rules.tools = 2; g.save(); var past: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path)); past.week_n = 2; past.week_end = g.now() + 9e4; past.part = "gate"; past.settings.solo = true; past.rules.twist = "gate"; past.rules.effort_week = 40.0; past.road = [{n = 0, stage = 3, own = 1, shared = 1, tools = 0, twist = "", solo = false}, {n = 1, stage = 6, own = 1, shared = 1, tools = 1, twist = "walls", solo = false}]; past.made = true; past.me = {name = "Rowan", trade = 4}; past.play.erase("raid"); past.play.erase("guild"); past.play.heist = {way = 2}
	var pf := FileAccess.open(g.path, FileAccess.WRITE); pf.store_string(JSON.stringify(past)); pf.close(); h = Game.new(g.content); h.path = g.path; h.start(); var raid: Raid = h.feature("raid"); ok(h.loaded and h.week_n == 2 and raid.old_stars == [1, 1] and raid.target() == 2 and h.road.size() == 2 and h.road[1].star == 1 and h.me.role == Game.RIDER and h.me.name == "Rowan" and h.rules.tools == 2 and h.rules.lv[3] == 7, "an old save keeps everything")
	ok(h.save() and JSON.parse_string(FileAccess.get_file_as_string(h.path)).has_all(["week_end", "week_n"]), "and is saved so that 0.2 does not take it for a broken one")
	for junk in ["", "[]", "{\"rules\":{\"bank\":\"x\",\"lv\":\"no\"},\"week_end\":\"soon\",\"road\":[1,{\"stage\":99}],\"settings\":{\"fps\":\"a\",\"size\":null},\"unseen\":7}"]:
		for p: String in [g.path, g.path + ".bak"]: f = FileAccess.open(p, FileAccess.WRITE); f.store_string(junk); f.close()
		h = Game.new(g.content); h.path = g.path; h.start(); h.visit(); ok(h.rules.rate() > 0 and h.settings.fps == 30, "rubbish save starts cleanly")
	for p in [["%s" % Game.fmt(0), "0"], [Game.fmt(999.4), "999"], [Game.fmt(1000), "1.00 K"], [Game.fmt(1e6), "1.00 M"], [Game.fmt(999999), "1.00 M"], [Game.fmt(999.6e12), "1.00 Qa"], [Game.fmt(1e40), "10.0 DDc"], [Game.fmt(1e33), "1.00 Dc"], [Game.fmt(1e80), "1.00e80"]]: ok(p[0] == p[1], "number %s should be %s" % p)
	for p: String in [g.path, g.path + ".bak"]: DirAccess.remove_absolute(p)
	var old_ := ProjectSettings.globalize_path("user://old_dir"); var new_ := "user://new_dir"
	for q: String in [old_, ProjectSettings.globalize_path(new_)]:
		DirAccess.make_dir_recursive_absolute(q); for x_ in DirAccess.get_files_at(q): DirAccess.remove_absolute(q.path_join(x_))
	var put := func(p_: String, x: String) -> void: var h_ := FileAccess.open(p_, FileAccess.WRITE); h_.store_string(x); h_.close()
	for x_: String in ["save.json", "save_2.json.bak", "other.json"]: put.call(old_.path_join(x_), x_)
	ok(Game.bring_saves(old_, new_) == 2 and FileAccess.get_file_as_string(new_ + "/save.json") == "save.json" and FileAccess.file_exists(old_.path_join("save.json")), "saves of the old name are copied, and stay where they were")
	put.call(new_ + "/save.json", "mine"); ok(Game.bring_saves(old_, new_) == 0 and FileAccess.get_file_as_string(new_ + "/save.json") == "mine", "never over newer ones")
	print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
