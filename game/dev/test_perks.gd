extends SceneTree
## godot --headless --path . --script res://dev/test_perks.gd     Experience, perks, refunds, rebuilding with them, and the save file.
var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func near(a: float, b: float, what: String) -> void: ok(absf(a - b) <= maxf(1e-6, absf(b) * 1e-6), "%s: %s against %s" % [what, a, b])
func fresh(renewals := 0) -> Game:
	for f in ["user://test_perks.json", "user://test_perks.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = "user://test_perks.json"; g.start(); g.settings.solo = true; g.rules.renewals = renewals; return g
func again(g: Game) -> Game: var h := Game.new(g.content); h.path = g.path; h.start(); return h
func write(g: Game, d: Dictionary) -> void:
	for p: String in [g.path, g.path + ".bak"]: var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close()
func some(r: Rules, top: int, level: int) -> void:
	for k in top + 1: r.lv[k] = level
	r.rate()
func _init() -> void:
	var g := fresh(); var p: Perks = g.feature("perks"); var r := g.rules
	# nothing before the first rebuild
	ok(p.left() == 0 and p.data.perks.all(func(x: Dictionary) -> bool: return not p.can_buy(x) and not p.learn(x.id)) and not p.mark("yard") and p.shift_factor() == 1.0 and range(20).all(func(k: int) -> bool: return p.rate_factor(k) == 1.0), "a new yard has no perks")
	ok(r.full_hours == 24.0 and r.shift_room == 6.0 and r.start_hours == 2.0 and r.keep_share == 0.0 and r.start_built == 0 and r.plan2 == 0, "and the ordinary rules")
	# words and prices
	ok(p.data.perks.size() in range(12, 17), "twelve to sixteen perks"); var all := 0
	for x: Dictionary in p.data.perks:
		ok(x.value.size() == x.price.size() + 1 and not p.says(x).contains("%s") and p.data.lines.any(func(l: Dictionary) -> bool: return l.id == x.line), "words and numbers for " + x.id)
		for c: float in x.price: all += int(c)
		for i in x.price.size(): ok(x.value[i + 1] > x.value[i], "%s gets better with every level" % x.id)
	print("everything costs %d experience, %d rebuilds" % [all, ceili(all / p.data.experience)])
	# buying, opening, taking back
	r.life = 9e9; ok(g.renew(1) and p.left() == int(p.data.experience) and p.mark("yard"), "a rebuild earns experience"); ok(p.learn("fresh") and p.left() == 0 and not p.learn("first") and not p.learn("nothing"), "it can be spent once"); ok(not p.can_refund() and not p.refund(), "no taking back between rebuilds")
	r.renewals = 8; ok(not p.learn("quick") and p.learn("first") and p.learn("start"), "spending in a line opens the next perk"); r.life = 1e16; ok(r.can_renew() and p.refund() and p.spent() == 0 and p.left() == p.earned() and r.start_hours == 2.0, "everything back when a rebuild is ready")
	ok(not p.learn("second"), "two plans come later"); r.renewals = 40; ok(p.learn("second"), "and then they do")
	# every perk to its end, in any order, never lowers income; neither does any purchase of stations
	seed(7)
	for go in 12:
		g = fresh(500); p = g.feature("perks"); r = g.rules; var two: Array = [[1, 2], [2, 1], [2, 3], [3, 2]][go % 4]; r.plan = two[0]; r.plan2 = two[1]
		for k in 12: r.lv[k] = 1 + randi() % 130
		r.bank = 1e200
		for i in 200:
			var was := r.rate(); var away_ := r.counted_away_hours(60.0); var start_ := r.start_supplies(); var room := r.shift_room; var sf := p.shift_factor(); var x: Dictionary = p.data.perks[randi() % p.data.perks.size()]
			if p.learn(x.id): ok(r.rate() >= was and r.counted_away_hours(60.0) >= away_ and r.start_supplies() >= start_ and r.shift_room >= room and p.shift_factor() >= sf, x.id + " never takes anything away")
			was = r.rate(); var k := randi() % mini(20, r.best + 2); g.buy(k, 1 + randi() % 5); ok(r.rate() >= was, "plans %s: buying station %d took income from %s to %s" % [two, k, was, r.rate()]) if r.rate() < was else null
			was = r.rate(); g.buy(k, 1); ok(r.rate() >= was * (1.0 - 1e-12), "nor one level")
		ok(p.data.perks.all(func(x: Dictionary) -> bool: return p.full(x)), "all of them can be had: " + str(p.levels))
	# the quoted gain of a level is the real one, with two plans at once
	for two: Array in [[1, 2], [2, 3], [1, 3]]:
		var a := Rules.new(); a.renewals = 1; a.plan = two[0]; a.plan2 = two[1]; a.bank = 1e200
		for k in 9: a.lv[k] = 1 + randi() % 60
		a.rate()
		for i in 60: var k := randi() % 9; var step := a.to_next_doubling(k) if i % 2 else 1; var gain := (a._output_gain(k, step) if step == 1 or i % 2 else 0.0); var was := a.rate(); a.buy(k, step); near(a.rate(), was + gain, "gain with plans %s" % [two])
	# rebuilding: what stays, what you start with, and the second plan
	g = fresh(40); p = g.feature("perks"); r = g.rules; some(r, 9, 57); r.insight = 100; r.life = 1e16
	for id_: String in ["keep", "keep", "keep", "wide", "wide", "wide", "built", "built", "second", "start", "fresh", "fresh", "start", "start"]: p.learn(id_)
	r.lv[8] = 1; r.lv[9] = 2; var old := r.rate(); p.second = 2; var back := p.way_back(3, 2); var was_lv := r.lv.duplicate(); ok(g.renew(3), "rebuilds"); ok(r.lv[3] == 11 and r.lv[8] == 1 and r.lv[9] == 1 and r.lv[10] == 0 and r.best == 9, "levels kept: %s" % r.lv); near(r.bank, old * 3600.0 * 3.5, "supplies to start with"); ok(r.plan == 3 and r.plan2 == 2 and p.second == 0, "two plans at once"); ok(was_lv == PackedInt32Array([57, 57, 57, 57, 57, 57, 57, 57, 1, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]), "working out the way back changes nothing")
	# the way back is what really happens to somebody who stays and buys
	for deep in [false, true]:
		g = fresh(30 if deep else 1); p = g.feature("perks"); r = g.rules; some(r, 13 if deep else 6, 60 if deep else 30); r.insight = 1000000000000 if deep else 10; r.life = 1e36 if deep else 1e13; if deep: for id_: String in ["fresh", "fresh", "wide", "deep"]: p.learn(id_)
		r.renewals = 30; g.boosts(); old = r.rate(); back = p.way_back(3); ok(back >= 0.0 and g.renew(3), "there is a way back"); var t := 0.0
		while r.rate() < old and t < 400000.0:
			while true:
				var q := r.best_buy()
				if not g.buy(q.k, q.n): break
			if r.rate() < old: r.earn(5.0); p.at_work(5.0); t += 5.0
		ok(absf(t - back) <= maxf(20.0, back * 0.03), "said %d s, took %d s" % [back, t])
	ok(p.back_words(0, 10) == p.data.words.back_now and p.back_words(1200, 1200).contains("20 minutes") and p.back_words(7200, 20000).contains("2 to 6 hours") and p.back_words(600, 7200).contains("10 minutes to 2 hours"), "in words: " + p.back_words(7200, 20000) + " / " + p.back_words(600, 7200))
	# time at the yard and away: the same however it is sliced
	for gap: float in [1.0, 24.0, 35 * 24.0]:
		var ends := []
		for slice: float in [gap * 3600.0, 1800.0, 45.0 if gap < 30 else 7200.0]:
			g = fresh(20); p = g.feature("perks"); r = g.rules
			for id_: String in ["fresh", "fresh", "first", "start", "night", "night", "long", "room", "full", "wide"]: p.learn(id_)
			some(r, 4, 30); g.boosts(); var t0 := 1766400000.0; g.started = t0; g.last_seen = t0; g.last_touch = t0; g.visited = t0; g.week_start = t0 - 86400.0; g.week_end = t0 + 6 * 86400.0; var t := t0; var end := t0 + gap * 3600.0
			while t < end: t = minf(t + slice, end); g.advance(t)
			ends.append([r.life / r.rate(), r.charges, p.worked, p.gone, p.waiting])
		for e: Array in ends.slice(1): for i in e.size(): ok(absf(e[i] - ends[0][i]) <= maxf(0.01, absf(ends[0][i]) * 1e-4), "%s h away, sliced: %s against %s" % [gap, e, ends[0]])
		ok(ends[0][2] == 300.0, "five minutes count as being there"); ok(ends[0][1] <= 9.0, "shifts have their limit"); var plain := gap if gap <= 24.0 else (24.0 + 0.25 * 144.0); ok(ends[0][0] >= plain * 3600.0 and ends[0][0] < plain * 3600.0 * 1.35 + 7200.0, "%s h away pays %.1f h" % [gap, ends[0][0] / 3600.0])
	# shifts: the first few earn more, more of them wait, and none is lost by saving or by taking a perk back
	g = fresh(40); p = g.feature("perks"); r = g.rules; for id_: String in ["night", "long", "room", "room", "room", "first", "first"]: p.learn(id_)
	some(r, 3, 20); g.boosts(); g.last_touch = g.now(); g.last_seen = g.now(); r.charges = 99.0; ok(r.charges == 9.0, "nine can wait"); p.passed(0.0, true); ok(p.waiting == 9, "it knows how many"); ok(g.save(), "saved"); var o := again(g); ok(absf(o.rules.charges - 9.0) < 0.01 and o.rules.shift_room == 9.0, "nine are still there after loading: %s" % o.rules.charges)
	r.life = 1e18; ok(p.refund(), "taken back"); r.charges += 1.0; ok(r.charges == 9.0 and r.shift_room == 6.0, "the nine still wait"); g.save(); o = again(g); ok(o.rules.charges >= 8.99, "also after loading: %s" % o.rules.charges); var got := g.take_shifts(); ok(got.count == 9 and absf(got.supplies - r.rate() * 9 * 1800.0) < 1.0, "and all of them pay")
	p.learn("first"); p.learn("first"); r.charges = 5.0; p.passed(0.0, true); got = g.take_shifts(); near(got.supplies, r.rate() * 1800.0 * (3 * (1.0 + p.value("first") / 100.0) + 2), "the first three earn more")
	# save and load, older saves, damage, a new character
	g = fresh(40); p = g.feature("perks"); r = g.rules; some(r, 12, 110); r.plan = 1; r.plan2 = 3; for id_: String in ["wide", "wide", "deep", "second", "fresh"]: p.learn(id_)
	p.at_work(100.0); p.away(500.0); p.looked = 40; g.boosts(); g.save(); o = again(g); var q: Perks = o.feature("perks"); ok(q.levels == p.levels and q.left() == p.left() and o.rules.plan2 == 3 and q.looked == 40 and absf(q.worked - p.worked) < 1.0 and q.gone >= 500.0, "perks are saved: %s" % q.levels); near(o.rules.rate(), r.rate(), "and make the same")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path)); var good := d.duplicate(true); d.play.erase("perks"); write(g, d); o = again(g); q = o.feature("perks"); ok(o.loaded and q.spent() == 0 and q.left() == 40 * int(q.data.experience), "an older save gets the experience of its rebuilds"); d.erase("play"); write(g, d); o = again(g); ok(o.loaded and o.feature("perks").left() == 80, "also without any play part")
	for junk: Variant in [7, "x", [], {levels = 3}, {levels = {wide = "a", deep = -4, fresh = 1e18, start = null, unknown = 5}, worked = -3, gone = "x", plan2 = 77, looked = 1e12, charges = -1}, {levels = {wide = 99, deep = 99, built = 99, keep = 99, fresh = 99, first = 99, start = 99, quick = 99, night = 99, long = 99, room = 99, full = 99, second = 99}, charges = 1e30}]:
		d = good.duplicate(true); d.play.perks = junk; write(g, d); o = again(g); q = o.feature("perks"); ok(o.loaded and q.left() >= 0 and o.rules.plan2 in range(0, 4) and o.rules.rate() > 0.0 and is_finite(o.rules.rate()) and o.rules.charges <= 9.0 and q.levels.size() == q.data.perks.size() and o.save(), "damaged perks do no harm: %s" % [junk])
	o.begin({name = "Wren", company = "x", trade = 0, skin = 0, hair = 0, tint = 0, hat = 0, beard = 0, cloak = 0, flame = 0}); q = o.feature("perks"); ok(q.earned() == 0 and q.spent() == 0 and o.rules.full_hours == 24.0 and o.rules.plan2 == 0 and q.worked == 0.0, "somebody new starts without")
	for f in DirAccess.get_files_at("user://"): if f.begins_with("test_perks"): DirAccess.remove_absolute("user://" + f)
	print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
