extends SceneTree
## godot --headless --path . --script res://dev/test_game.gd     Time, weeks, the company and the save file.
var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func fresh(p := "user://test_game.json") -> Game:
	for f in [p, p + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = p; g.start(); return g
func _init() -> void:
	var g := fresh(); var bias: int = int(Time.get_time_zone_from_system().bias) * 60
	for i in 60:
		var t := 1766000000.0 + i * 31234.0; var s := Game.next_sunday(t); var d := Time.get_datetime_dict_from_unix_time(int(s) + bias)
		ok(s > t and s - t <= 7 * 86400 + 1 and d.weekday == 0 and d.hour == 20 and d.minute == 0, "week ends Sunday 20:00")
	# visits: the same when asked in one go or in pieces
	for i in 11:
		var a := g.visits(i, g.week_start, g.week_start + 6 * 86400.0); var b: Array[float] = []; var t := g.week_start
		while t < g.week_start + 6 * 86400.0 - 1: b.append_array(g.visits(i, t, minf(t + 7001.0, g.week_start + 6 * 86400.0))); t += 7001.0
		ok(a == b, "visits do not depend on how often they are asked for")
	# one long absence pays the same as the rules say, across a week's end
	g = fresh(); g.settings.solo = true; g.rules.lv[2] = 10; g.rules.best = 2; g.last_seen = g.now(); var before := g.rules.life; var rate := g.rules.rate(); g.skip += 40 * 3600.0; g.week_end = g.now() - 12 * 3600.0; g.week_start = g.week_end - 7 * 86400.0
	var r := g.visit(); var gifts := (g.rules.life - before) / rate / 3600.0 - 28.0
	ok(gifts >= 0 and gifts <= 3.01, "40 hours away counts as 28 plus helpers' shifts, got %f" % (gifts + 28)); ok(r.weeks.size() == 1 and g.road.size() == 1 and g.week_n == 1, "one week settled")
	ok(g.road[0].stage == 2, "twelve helpers' floor reaches grade 2, got %d" % g.road[0].stage)
	# the same time in different slices must give exactly the same game
	for solo in [false, true]:
		for gap: float in [23.0, 50.0, 30 * 24.0]:
			var ends := []
			for slice: float in [gap * 3600.0, 3 * 3600.0, 45.0 if gap < 60 else 1800.0]:
				g = fresh(); g.settings.solo = solo; g.rules.lv[2] = 10; g.rules.best = 2; var t0 := 1766400000.0; g.started = t0; g.last_seen = t0; g.last_touch = t0; g.visited = t0; g.week_start = t0 - 86400.0; g.week_end = t0 + 20 * 3600.0
				var t := t0; var end := t0 + gap * 3600.0
				while t < end: t = minf(t + slice, end); g.advance(t)
				g._company_visits(end, {shifts = {}, count = 0}); ends.append([g.rules.life, g.rules.effort_week, g.rules.charges, g.rules.gifts, g.rules.tools, g.rules.marks, g.road.map(func(w: Dictionary) -> int: return w.stage), g.week_n])
			for e: Array in ends.slice(1): ok(absf(e[0] / ends[0][0] - 1) < 1e-6 and absf(e[1] - ends[0][1]) < 1e-3 and absf(e[2] - ends[0][2]) < 1e-3 and absf(e[3] - ends[0][3]) < 1e-3 and e.slice(4) == ends[0].slice(4), "%s h, solo %s, sliced: %s against %s" % [gap, solo, e, ends[0]])
			ok(ends[0][3] <= 3.0, "waiting shifts stay under three hours")
	# left open and untouched for two days: 30 hours' supplies, 24 hours' effort
	g = fresh(); g.rules.lv[2] = 10; g.rules.best = 2; var q0 := g.last_seen; g.week_end = q0 + 6 * 86400.0; before = g.rules.life
	for i in 48 * 60: g.advance(q0 + (i + 1) * 60.0)
	ok(absf((g.rules.life - before) / g.rules.rate() / 3600.0 - 30.0) < 0.01 and absf(g.rules.effort_week - 24.0) < 0.01, "open but untouched counts like being away")
	# the story: pages come on time, wait for a choice, survive a save, and nothing is ever missed
	g = fresh(); ok(g.page_of(0, 0.2).is_empty() and g.page_of(0, 0.3).options.size() == 2 and g.page_of(0, 0.9).reply == "", "asked after two days, no report without a choice"); g.patterns[0] = "b"; ok(g.page_of(0, 0.3).options.size() == 2 and g.page_of(0, 0.9).reply == g.story.towns[0].b[1] and g.page_of(0, 0.9).options.is_empty(), "the report is about what you chose")
	ok(g.week_info(12).homecoming == g.story.towns[0].b[2] and g.week_info(13).homecoming == g.story.towns[1].a[2] and g.week_info(24).homecoming == g.story.towns[0].watch and g.week_info(24).clue == "" and g.week_info(3) == g.content.weeks[3], "the second journey shows it")
	ok(g.page_of(12, 0.9).reply == g.story.towns[0].back[1] and g.page_of(24, 0.9).is_empty() and g.week_info(500).tower == g.content.weeks[8].tower, "and the road goes on")
	ok(g.discover(0) != "" and g.discover(0) == "" and g.discover(2) == g.story.yard[2] and g.discover(1) == "", "each discovery is told once"); g.page_seen = 1; g.save(); var h2 := Game.new(g.content); h2.path = g.path; h2.start(); ok(h2.patterns[0] == "b" and h2.page_seen == 1 and h2.yard_high == 2, "the story is saved")
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path)); for k in ["patterns", "page_seen", "page_shown", "yard_high"]: old.erase(k)
	old.rules.best = 4; for i in 5: old.rules.lv[i] = 3
	var of := FileAccess.open(g.path, FileAccess.WRITE); of.store_string(JSON.stringify(old)); of.close(); h2 = Game.new(g.content); h2.path = g.path; h2.start(); ok(h2.yard_high == 4 and h2.patterns.size() == 12 and h2.patterns[0] == "", "a save from before the story still loads")
	g = fresh(); ok(g.save(), "a save says it worked"); g.path = "user://no_such_folder/x.json"; ok(not g.save(), "and says when it did not")
	# somebody new, and an older yard
	g = fresh(); g.start(); ok(not g.made and g.crew == 0 and g.goal_now().id == "stone", "a new game starts with one step"); g.rules.bank = 500.0; g.road.append({n = 0, stage = 3, own = 1, shared = 1, tools = 0, twist = "", solo = false}); g.save(); var kept := DirAccess.get_files_at("user://").size()
	var who := {name = "Wren", company = "The Long Watch", trade = 3, skin = 6, hair = 2, tint = 0, hat = 4, beard = 0, cloak = 4, flame = 7}; g.begin(who); ok(g.made and g.road.is_empty() and g.rules.bank == 0.0 and g.week_n == 0 and g.week_end > g.now(), "a new journey starts clean"); ok(DirAccess.get_files_at("user://").size() == kept + 1, "and the old one is kept beside it")
	for f in DirAccess.get_files_at("user://"): if f.contains("_before_") and f.begins_with(g.path.get_file().trim_suffix(".json")): DirAccess.remove_absolute("user://" + f)
	var m := g.members(); ok(m[0].name == "Wren" and m.size() == 12, "you are one of the twelve"); var flames := {}; var cloaks := {}
	for x: Dictionary in m: flames[x.flame] = 1; cloaks[x.cloak] = 1
	ok(flames.size() == 12 and cloaks.size() == 12, "and nobody else wears your colours"); g.clicks = 10; ok(g.goal_step().id == "stone" and g.goal_now().id == "pick", "steps follow one another"); g.rules.lv[0] = 5; g.goal_step(); ok(g.goal_now().id == "cart", "done early counts")
	g.rules.lv[0] = 7; ok(not g.crew_due(), "nobody comes at once"); g.crew_at -= 50; ok(g.crew_due(), "then somebody does"); g.crew = 1; g.crew_at = g.now(); ok(not g.crew_due(), "one at a time"); g.crew_at -= 21 * 3600.0; ok(g.crew_due(), "and one a day even in a quiet yard")
	ok(g.save(), "saved"); var o := Game.new(g.content); o.path = g.path; o.start(); ok(o.made and JSON.stringify(o.me) == JSON.stringify(g.me) and o.crew == 1 and o.met == g.met and not o.rules._legacy, "you are still you after loading")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path)); for k in ["made", "me", "crew", "crew_at", "met", "shifts_worked"]: d.erase(k)
	d.rules.erase("legacy_economy"); d.started = g.now() - 4000.0; var f2 := FileAccess.open(g.path, FileAccess.WRITE); f2.store_string(JSON.stringify(d)); f2.close(); o = Game.new(g.content); o.path = g.path; o.start(); ok(not o.made and o.crew == 11 and o.rules._legacy and absf(o.rules.price(1) - 160.0) < 0.01, "a yard from before keeps its prices and its people")
	o.rules.life = 1e10; ok(o.rules.renew(1) and absf(o.rules.price(1) - 160.0) < 0.01, "and rebuilding is the same for everyone"); var bad_ := {name = "x".repeat(99), skin = 99, flame = -4, trade = "no"}; d.me = bad_; d.made = true; f2 = FileAccess.open(g.path, FileAccess.WRITE); f2.store_string(JSON.stringify(d)); f2.close(); o = Game.new(g.content); o.path = g.path; o.start(); ok(o.members().size() == 12 and o.me.name.length() <= 24 and o.me.skin < 7, "a damaged face does no harm")
	g = fresh(); g.start(); var plain: String = g.week_info(0).homecoming; g.patterns[0] = "a"; var one_way: String = g.week_info(0).homecoming; g.patterns[0] = "b"; ok(plain != one_way and one_way != g.week_info(0).homecoming and g.week_info(0).has("tower") and g.week_info(0).clue == g.content.weeks[0].clue, "the homecoming shows what you chose")
	for i in 12: for q in ["a", "b"]: ok(str(g.story.towns[i].home[q]).length() in range(20, 121), "home %d%s" % [i, q])
	# starting over never loses the only good copy
	g = fresh(); g.start(); g.rules.bank = 777.0; g.save(); g.save(); var bf := FileAccess.open(g.path, FileAccess.WRITE); bf.store_string("{broken"); bf.close(); var o2 := Game.new(g.content); o2.path = g.path; o2.start(); ok(o2.loaded and o2.rules.bank >= 777.0 and o2.begin(who), "a new journey over a damaged file"); o2.save(); o2.save(); var found := false
	for file in DirAccess.get_files_at("user://"): if file.begins_with(g.path.get_file().trim_suffix(".json") + "_before_") and FileAccess.get_file_as_string("user://" + file).contains("\"bank\":777"): found = true
	ok(found, "the good copy is kept")
	# the words follow what you do
	g = fresh(); g.start(); g.begin(who); g.clicks = 3; ok(g.goal_help(g.goal_now()).contains("3 of 10"), "it counts the blows"); g.clicks = 10; g.goal_step(); ok(g.goal_now().id == "pick" and g.goal_help(g.goal_now()).contains("30"), "it says what to save"); g.rules.bank = 40.0; ok(g.goal_help(g.goal_now()) == g.goal_now().help, "then what to do")
	for x: Dictionary in g.first.goals: ok(not g.goal_help(x).contains("%"), "words for " + x.id)
	g.rules.tools = 50; g.rules.lv[1] = 0; ok(absf(g.rules.station_rate_after(0) - g.rules.station_rate(0) * 2.0) < 0.001, "one more level of the pick doubles it at level 1")
	# nobody promises a lighting that is eight days off
	g.crew = 11; g.week_end = g.now() + 8 * 86400.0; for x: Dictionary in g.members().slice(1): ok(not str(g.news(x.name).get("id", "")).begins_with("eve"), "no eve yet")
	# the eleven, and what they say
	g = fresh(); g.start(); g.begin(who); g.crew = 11; var sum := 0; var nobody := true
	for i in 3: g.road.append({n = i, stage = 3, own = 1, shared = 1, tools = 0, twist = "", solo = false})
	for day in 90:
		for x: Dictionary in g.members().slice(1): var w := g.news(x.name); if not w.is_empty(): sum += 1; var said_ := g.listen(x.name); ok(said_ == w.says, "they say it") if said_ != w.says else null; if not g.news(x.name).is_empty(): nobody = false
		g.skip += 86400.0
	ok(nobody, "one thing a day each"); ok(sum >= 11 * 15 + 3, "in the end you hear it all (%d)" % sum); ok(g.heard.values().all(func(n: int) -> bool: return n == 15), "every story to its end"); ok(g.listen("Otis Brandt") in g.talk.talk["Otis Brandt"].idle + g.talk.weather.map(func(w: Dictionary) -> String: return w.says), "and then small talk")
	for month in range(1, 13): ok(g.talk.weather.any(func(w: Dictionary) -> bool: return w.month.any(func(m: Variant) -> bool: return int(m) == month)), "weather in month %d" % month)
	g.crew = 1; g.heard.clear(); g.heard["Ada Crane"] = 4; ok(not g._all_here(g.talk.talk["Ada Crane"].lines[4]), "nobody speaks of somebody who is not here"); g.told.clear(); ok(g.moment("company_complete").is_empty() and not g.moment("first_night").is_empty() and g.moment("first_night").is_empty(), "moments are said once, by somebody who is here")
	for name_: String in g.talk.talk: ok(g.content.company.any(func(c: Dictionary) -> bool: return c.name == name_) and g.first.arrivals.has(name_) and g.talk.talk[name_].lines.size() == 15, name_ + " has a voice")
	# the clocks going back an hour must not make a second Sunday
	g = fresh(); var due := g.week_end; g.sunday_bias += 60; g._check_timezone(); ok(absf(g.week_end - due - 3600.0) < 1, "the deadline follows the clock change"); g.week_end = due - 3600.0; g.advance(due + 60.0); ok(g.road.size() == 1, "one tower, not two")
	# five weeks away: five towers, no more than 60 hours' supplies
	g = fresh(); g.rules.lv[2] = 10; g.rules.best = 2; before = g.rules.life; rate = g.rules.rate(); g.skip += 35 * 86400.0; r = g.visit()
	ok(r.weeks.size() in [5, 6], "weeks settle while away"); ok(g.now() < g.week_end and g.now() >= g.week_start, "the current week holds now")
	print("company grades ", g.road.map(func(w: Dictionary) -> int: return w.stage), "  own ", g.road.map(func(w: Dictionary) -> int: return w.own), "  tools ", g.rules.tools)
	ok(g.road.all(func(w: Dictionary) -> bool: return w.stage >= 5 and w.stage <= 9), "a practice company lands in the middle grades")
	# shifts received per day should be near the model's six at most
	g = fresh(); var got := 0
	for i in 60: g.skip += 86400.0; got += g.visit().count
	print("shifts received a day %.1f" % (got / 60.0)); ok(got / 60.0 > 2.0 and got / 60.0 <= 6.0, "shifts a day match the model")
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
	g = fresh(); g.rules.lv[3] = 7; g.rules.bank = 1234.5; g.part = "gate"; g.settings.fps = 60; g.save(); g.save()
	var h := Game.new(g.content); h.path = g.path; ok(h.load_save() and h.rules.lv[3] == 7 and h.part == "gate" and h.settings.fps == 60 and absf(h.week_end - g.week_end) < 1, "save and load")
	var f := FileAccess.open(g.path, FileAccess.WRITE); f.store_string("{\"rules\": {\"bank\": 12"); f.close(); h = Game.new(g.content); h.path = g.path; ok(h.load_save() and h.rules.lv[3] == 7, "a cut-off save falls back to the backup")
	h.save(); var k2 := Game.new(g.content); k2.path = g.path + ".bak"; ok(k2.load_save() and k2.rules.lv[3] == 7, "a damaged save never overwrites the good backup")
	# a main save that parses but has a broken number must fall back too
	g = fresh(); g.rules.lv[3] = 7; g.rules.life = 5e6; g.save(); g.save(); var txt := FileAccess.get_file_as_string(g.path); f = FileAccess.open(g.path, FileAccess.WRITE); f.store_string(txt.replace("\"life\":5", "\"life\":\"x\",\"was\":5")); f.close()
	h = Game.new(g.content); h.path = g.path; ok(txt.contains("\"life\":5") and h.load_save() and absf(h.rules.life - 5e6) < 1, "a broken number falls back to the backup")
	# 23 hours idle, asleep, 23 more hours idle: still one absence
	g = fresh(); q0 = g.last_seen; g.week_end = q0 + 6 * 86400.0; g.advance(q0 + 23 * 3600.0); g.advance(q0 + 25 * 3600.0); g.advance(q0 + 48 * 3600.0); ok(absf(g.rules.effort_week - 24.0) < 0.001, "sleep does not start a new allowance")
	for junk in ["", "[]", "{\"rules\":{\"bank\":\"x\",\"lv\":\"no\"},\"week_end\":\"soon\",\"road\":[1,{\"stage\":99}],\"settings\":{\"fps\":\"a\",\"size\":null},\"unseen\":7}"]:
		for p: String in [g.path, g.path + ".bak"]: f = FileAccess.open(p, FileAccess.WRITE); f.store_string(junk); f.close()
		h = Game.new(g.content); h.path = g.path; h.start(); h.visit(); ok(h.rules.rate() > 0 and h.week_end > h.now() and h.settings.fps == 30, "rubbish save starts cleanly")
	for p in [["%s" % Game.fmt(0), "0"], [Game.fmt(999.4), "999"], [Game.fmt(1000), "1.00 K"], [Game.fmt(1e6), "1.00 M"], [Game.fmt(999999), "1000 K"], [Game.fmt(1e40), "1.00e40"]]: ok(p[0] == p[1], "number %s should be %s" % p)
	for p: String in [g.path, g.path + ".bak"]: DirAccess.remove_absolute(p)
	print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
