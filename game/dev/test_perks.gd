extends SceneTree
## godot --headless --path . --script res://dev/test_perks.gd     Experience, perks, refunds, rebuilding with them, and the save file.
var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func near(a: float, b: float, what: String) -> void: ok(absf(a - b) <= maxf(1e-6, absf(b) * 1e-6), "%s: %s against %s" % [what, a, b])
func fresh(renewals := 0) -> Game:
	for f in ["user://test_perks.json", "user://test_perks.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = "user://test_perks.json"; g.start(); g.rules.renewals = renewals; return g
## All the gold that so many ranks ask for, without earning it.
func gold(g: Game, ranks: int) -> void: g.rules.life = maxf(1.0, Rules.RANK_GOLD[ranks - 1] if ranks > 0 else 1.0)
func again(g: Game) -> Game: var h := Game.new(g.content); h.path = g.path; h.start(); return h
func write(g: Game, d: Dictionary) -> void:
	for p: String in [g.path, g.path + ".bak"]: var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close()
func some(r: Rules, top: int, level: int) -> void:
	for k in top + 1: r.lv[k] = level
	r.rate()
func _spend(g: Game) -> void:
	while true:
		var q := g.rules.best_buy()
		if not g.buy(q.k, q.n): return
func _init() -> void:
	var g := fresh(); var p: Perks = g.feature("perks"); var r := g.rules
	# nothing before the first rebuild
	ok(p.left() == 0 and p.data.perks.all(func(x: Dictionary) -> bool: return not p.can_buy(x) and not p.learn(x.id)) and not p.mark("yard") and p.shift_factor() == 1.0 and range(20).all(func(k: int) -> bool: return p.rate_factor(k) == 1.0), "a new yard has no perks")
	ok(r.shift_room == 6.0 and r.start_hours == 0.0 and r.keep_share == 0.0 and r.start_built == 0 and r.plan2 == 0, "and the ordinary rules")
	# words and prices
	ok(p.data.perks.size() in range(12, 17), "twelve to sixteen perks"); var all := 0
	for x: Dictionary in p.data.perks:
		ok(x.value.size() == x.price.size() + 1 and not p.says(x).contains("%s") and p.data.lines.any(func(l: Dictionary) -> bool: return l.id == x.line), "words and numbers for " + x.id)
		for c: float in x.price: all += int(c)
		for i in x.price.size(): ok(x.value[i + 1] > x.value[i], "%s gets better with every level" % x.id)
	ok(all > int(p.data.points) * 8 and int(p.data.points) * 8 > all * 0.7, "eight ranks buy most perks, but not all: %d of %d" % [int(p.data.points) * 8, all])
	# buying, opening, taking back
	gold(g, 1); ok(g.prestige() and p.left() == int(p.data.points) and p.can_spend(), "a prestige gives points"); ok(p.learn("fresh") and p.learn("first") and p.learn("night") and p.learn("long") and p.learn("keep") and p.learn("wide") and p.left() == 0 and not p.learn("fresh") and not p.learn("nothing"), "they can be spent once"); ok(not p.can_refund() and not p.refund(), "no taking back between rebuilds")
	r.renewals = 8; ok(not p.learn("quick") and p.learn("start"), "spending in a line opens the next perk"); gold(g, 2); ok(g.can_prestige() and p.refund() and p.spent() == 0 and p.left() == p.earned() and r.start_hours == 0.0, "everything back when a prestige is ready")
	r.renewals = 40; ok(not p.learn("second"), "the last ones come later")
	for id_: String in ["keep", "keep", "keep", "wide", "wide"]: p.learn(id_)
	ok(p.learn("second"), "and then they do")
	# every perk to its end, in any order, never lowers income; neither does any purchase of stations
	seed(7)
	for go in 12:
		g = fresh(500); p = g.feature("perks"); r = g.rules; var two: Array = [[1, 2], [2, 1], [2, 3], [3, 2]][go % 4]; r.plan = two[0]; r.plan2 = two[1]
		for k in 12: r.lv[k] = 1 + randi() % 130
		r.bank = 1e200
		for i in 200:
			var was := r.rate(); var start_ := r.start_supplies(); var room := r.shift_room; var sf := p.shift_factor(); var x: Dictionary = p.data.perks[randi() % p.data.perks.size()]
			if p.learn(x.id): ok(r.rate() >= was and r.start_supplies() >= start_ and r.shift_room >= room and p.shift_factor() >= sf, x.id + " never takes anything away")
			was = r.rate(); var k := randi() % mini(20, r.best + 2); g.buy(k, 1 + randi() % 5); ok(r.rate() >= was, "plans %s: buying station %d took income from %s to %s" % [two, k, was, r.rate()]) if r.rate() < was else null
			was = r.rate(); g.buy(k, 1); ok(r.rate() >= was * (1.0 - 1e-12), "nor one level")
		ok(p.data.perks.all(func(x: Dictionary) -> bool: return p.full(x)), "all of them can be had: " + str(p.levels))
	# the quoted gain of a level is the real one, with two plans at once
	for two: Array in [[1, 2], [2, 3], [1, 3]]:
		var a := Rules.new(); a.renewals = 1; a.plan = two[0]; a.plan2 = two[1]; a.bank = 1e200
		for k in 9: a.lv[k] = 1 + randi() % 60
		a.rate()
		for i in 60: var k := randi() % 9; var step := a.to_next_doubling(k) if i % 2 else 1; var gain := (a._output_gain(k, step) if step == 1 or i % 2 else 0.0); var was := a.rate(); a.buy(k, step); near(a.rate(), was + gain, "gain with plans %s" % [two])
	# prestige: what stays, what goes, and what you start with
	g = fresh(40); p = g.feature("perks"); r = g.rules; some(r, 9, 57); r.insight = 100; gold(g, 1); r.tools = 5; g.met.append("grown"); var raid_: Raid = g.feature("raid"); raid_.lv.assign([20, 21, 22]); raid_.paid.assign([3, 4, 5])
	var clicks: Clicks = g.feature("clicks"); clicks.levels.crowbar = 9; clicks.levels.luck = 3
	for id_: String in ["keep", "keep", "keep", "wide", "wide", "wide", "built", "built", "second", "fresh", "fresh", "start", "start"]: p.learn(id_)
	r.lv[8] = 1; r.lv[9] = 2; g.boosts(); var old := r.rate(); var was_lv := r.lv.duplicate(); p.way_back(); ok(was_lv == r.lv and r.rank == 0 and r.rate() == old, "working out the way back changes nothing")
	ok(g.prestige_need() == Rules.RANK_GOLD[0] and g.prestige_share() == 1.0 and g.can_prestige() and g.prestige_gain() == {times = Rules.PRESTIGE_TIMES, points = int(p.data.points), rank = 1, unlock = "chest"}, "what it gives: %s" % g.prestige_gain()); var goals_: Goals = g.feature("goals"); var inc := goals_.income(); var learned := p.levels.duplicate(); var life_ := r.life
	ok(g.prestige(), "prestige"); ok(r.lv[3] == 11 and r.lv[8] == 1 and r.lv[9] == 1 and r.lv[10] == 0 and r.best == 9, "levels kept by perks: %s" % r.lv); near(r.bank, old * 3600.0 * 0.75, "gold to start with"); ok(clicks.levels.crowbar == 0 and clicks.levels.luck == 3, "the lockpick starts again")
	ok(Array(raid_.lv) == [20, 21, 22] and Array(raid_.paid) == [3, 4, 5] and r.tools == 5 and r.renewals == 40 and r.insight == 100.0 and goals_.income() >= inc and p.levels == learned and r.life == life_, "all the rest stays")
	var d_ := r.to_dict(); ok(not g.can_prestige() and not g.prestige() and r.to_dict() == d_ and g.prestige_need() == Rules.RANK_GOLD[1], "not again without more gold in all"); r.bank = 1e200; ok(not g.can_prestige(), "whatever is in the bank"); r.life = Rules.RANK_GOLD[1] * 0.999; ok(not g.prestige(), "almost is not enough"); gold(g, 2); ok(g.prestige() and r.rank == 2 and not g.prestige(), "all of it is, once")
	gold(g, 8); ok(g.prestige_gain().rank == 8 and g.prestige_gain().points == 6 * int(p.data.points) and g.prestige() and r.rank == 8 and g.prestige_need() == -1 and not g.can_prestige() and not g.prestige() and g.prestige_gain().rank == 8, "much gold gives all their ranks at once, and then there are no more"); for i in 4: g.road.append({n = 0, star = 1, cash = 1.0, bags = 0, at = 0.0})
	ok(p.earned() == 80 + 8 * int(p.data.points) + 4, "raids won after the last rank give points")
	for i in 8: var k: Dictionary = p.data.ranks[i]; ok(p.has(k.unlock) and not p.has(k.unlock, i) and p.has(k.unlock, i + 1) and k.name != "" and k.says != "", "rank %d unlocks %s" % [i + 1, k.unlock])
	# what the ranks unlock
	g = fresh(); p = g.feature("perks"); r = g.rules; g.met.append("grown"); some(r, 2, 5); r.charges = 3.0; g.last_seen = g.now(); g.last_touch = g.last_seen; g.advance(g.last_seen + 1.0); ok(floorf(r.charges) == 3.0, "nothing happens by itself before"); r.rank = 1; r.rate(); var made_ := r.life; g.advance(g.last_seen + 10.0); ok(r.life - made_ > r.rate() * 10.0 + g.click_worth() * 29.0, "the chest opens itself")
	r.rank = 2; g.advance(g.last_seen + 1.0); ok(r.charges < 1.0 and g.shifts_worked >= 3, "quests are done"); r.rank = 3; r.bank = 1e9; var some_ := g.levels(); g.advance(g.last_seen + 1.0); ok(g.levels() >= some_ + 3 and r.best == 2, "cheap levels are bought, and nothing is opened")
	var away_ := g.levels(); r.bank = 1e12; g.last_touch -= 1000.0; r.charges = 2.0; g.advance(g.last_seen + 1.0); ok(g.levels() == away_ and r.charges >= 2.0, "none of it while you are away")
	r.rank = 5; p.apply(r); gold(g, 6); g.prestige(); ok(r.rank == 6 and Array(r.lv).slice(0, 7) == [10, 10, 10, 10, 10, 10, 0], "six businesses are open: %s" % r.lv); near(r.counted_away_hours(80.0), 74.0, "three days away"); near(Rules.new().counted_away_hours(80.0), 38.0, "or one")
	r.rank = 7; g.clicks = 0; var luck_ := 0
	for i in 100: g.strike(); luck_ += int(g.lucky)
	ok(luck_ == 10, "every tenth click"); near((g.feature("clicks") as Clicks).average(), 1.9, "and it counts on average")
	# old saves with 0, 3 and 40 moves: nothing is lost by loading, also with a second plan, and a prestige works
	for moves: int in [0, 3, 40]:
		g = fresh(moves); r = g.rules; some(r, 14, 40); r.insight = moves * 1.0e6; r.tools = 20; r.bank = 7e20; r.life = 5e20; r.plan = 1 if moves > 0 else 0; g.met.append("grown")
		if moves == 40: r.plan2 = 3; (g.feature("perks") as Perks).learn("wide")
		(g.feature("improve") as Improve).auto(); g.boosts(); g.last_seen = g.now(); g.last_touch = g.last_seen; g.save(); var f_: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path)); f_.rules.erase("rank"); write(g, f_); var h := again(g); var q_: Perks = h.feature("perks")
		ok(h.loaded and h.rules.rank == 0 and h.rules.lv == r.lv and h.rules.bank == r.bank and h.rules.renewals == moves and h.rules.insight == r.insight and h.rules.plan2 == r.plan2 and q_.levels == g.feature("perks").levels and q_.earned() == 2 * moves, "%d moves: nothing lost" % moves); near(h.rules.rate(), r.rate(), "%d moves: the same income" % moves)
		ok(h.can_prestige() and h.prestige_gain().rank == 4 and h.prestige() and h.rules.renewals == moves and h.rules.insight == r.insight and not h.prestige() and q_.left() == 2 * moves + 4 * int(q_.data.points) - q_.spent(), "%d moves: a prestige" % moves); near(h.rules.mult(), pow(Rules.PRESTIGE_TIMES, 4) * (1.0 + 0.05 * moves * 1.0e6) * pow(1.08, 20), "%d moves: and all of it counts" % moves)
	# the way back is what really happens to somebody who stays and buys, and takes under a fifth of the time it took to get there
	for deep in [false, true]:
		g = fresh(); p = g.feature("perks"); r = g.rules; r.rank = 3 if deep else 0; g.boosts(); var t := 0.0; var long := 200000.0 if deep else 7200.0
		while t < long: _spend(g); r.earn(20.0); t += 20.0
		gold(g, 4 if deep else 1); old = r.rate(); var back := p.way_back(); ok(back >= 0.0 and back < long * 0.2, "back in %d s after %d s" % [back, long]); ok(g.prestige(), "there is a way back"); t = 0.0
		while r.rate() < old and t < 400000.0:
			_spend(g)
			if r.rate() < old: r.earn(5.0); t += 5.0
		ok(absf(t - back) <= maxf(20.0, back * 0.05), "said %d s, took %d s" % [back, t])
	# no overflow
	g = fresh(40); r = g.rules; r.insight = 1e250; r.tools = 4000; some(r, 19, 900); gold(g, 8); g.boosts(); ok(g.prestige() and is_finite(r.rate()) and is_finite(r.bank) and is_finite(r.price(5)) and g.prestige_need() == -1, "nothing runs over"); p = g.feature("perks")
	ok(p.back_words(10) == p.data.words.back_now and p.back_words(1200).contains("20 minutes") and p.back_words(20000).contains("6 hours") and p.back_words(-1.0) == p.data.words.back_far, "in words: " + p.back_words(20000))
	# time: the same however it is sliced
	for gap: float in [1.0, 24.0, 35 * 24.0]:
		var ends := []
		for slice: float in [gap * 3600.0, 1800.0, 45.0 if gap < 30 else 7200.0]:
			g = fresh(20); p = g.feature("perks"); r = g.rules
			for id_: String in ["fresh", "fresh", "first", "start", "start", "quick", "quick"]: p.learn(id_)
			some(r, 4, 30); g.boosts(); var t0 := 1766400000.0; g.started = t0; g.last_seen = t0; g.last_touch = t0; var t := t0; var end := t0 + gap * 3600.0
			while t < end: t = minf(t + slice, end); g.advance(t)
			ends.append([r.life / r.rate(), r.charges, p.worked])
		for e: Array in ends.slice(1): for i in e.size(): ok(absf(e[i] - ends[0][i]) <= maxf(0.01, absf(ends[0][i]) * 1e-4), "%s h away, sliced: %s against %s" % [gap, e, ends[0]])
		ok(ends[0][2] == 300.0, "five minutes count as being there"); ok(ends[0][1] <= 6.0, "small jobs have their limit")
	# small jobs: they pay more, more of them wait, and none is lost by saving or by taking a perk back
	g = fresh(40); p = g.feature("perks"); r = g.rules; for id_: String in ["night", "night", "room", "room", "room", "first", "first"]: p.learn(id_)
	some(r, 3, 20); g.boosts(); r.charges = 99.0; ok(r.charges == 9.0, "nine can wait"); ok(g.save(), "saved"); var o := again(g); ok(absf(o.rules.charges - 9.0) < 0.01 and o.rules.shift_room == 9.0, "nine are still there after loading: %s" % o.rules.charges)
	gold(g, 1); ok(p.refund(), "taken back"); r.charges += 1.0; ok(r.charges == 9.0 and r.shift_room == 6.0, "the nine still wait"); g.save(); o = again(g); ok(o.rules.charges >= 8.99, "also after loading: %s" % o.rules.charges); var got := g.take_shifts(); ok(got.count == 9 and absf(got.supplies - r.rate() * 9 * Rules.JOB_PAYS) < 1.0, "and all of them pay")
	p.learn("first"); p.learn("first"); r.charges = 5.0; got = g.take_shifts(); near(got.supplies, r.rate() * Rules.JOB_PAYS * 5 * (1.0 + p.value("first") / 100.0), "each earns more")
	# the ones for raids and clicks
	var raid: Raid = g.feature("raid"); g.met.append("grown"); raid.lv = [100, 100, 100]; var had := raid.have(0); var pay_ := raid.pay(0); var click_ := g.click_worth(); r.renewals = 60
	for id_: String in ["night", "night", "long", "long", "room", "full", "full"]: ok(p.learn(id_), "learn " + id_)
	near(raid.pay(0), pay_ * (1.0 + p.value("night") / 100.0), "raids pay more"); near(g.click_worth(), click_ * (1.0 + p.value("long") / 100.0), "clicks too"); ok(raid.have(0) >= had + 5, "and the gang is stronger")
	# save and load, older saves, damage, a new character
	g = fresh(40); p = g.feature("perks"); r = g.rules; some(r, 12, 110); r.plan = 1; r.plan2 = 3; for id_: String in ["wide", "wide", "deep", "second", "fresh"]: p.learn(id_)
	(g.feature("improve") as Improve).auto(); p.at_work(100.0); g.boosts(); g.save(); o = again(g); var q: Perks = o.feature("perks"); ok(q.levels == p.levels and q.left() == p.left() and o.rules.plan2 == 3 and absf(q.worked - p.worked) < 1.0, "perks are saved: %s" % q.levels); near(o.rules.rate(), r.rate(), "and make the same")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path)); var good := d.duplicate(true); d.play.erase("perks"); write(g, d); o = again(g); q = o.feature("perks"); ok(o.loaded and q.spent() == 0 and q.left() == 40 * int(q.data.experience), "an older save gets the experience of its rebuilds"); d.erase("play"); write(g, d); o = again(g); ok(o.loaded and o.feature("perks").left() == 80, "also without any play part")
	for junk: Variant in [7, "x", [], {levels = 3}, {levels = {wide = "a", deep = -4, fresh = 1e18, start = null, unknown = 5}, worked = -3, gone = "x", plan2 = 77, looked = 1e12, charges = -1}, {levels = {wide = 99, deep = 99, built = 99, keep = 99, fresh = 99, first = 99, start = 99, quick = 99, night = 99, long = 99, room = 99, full = 99, second = 99}, charges = 1e30}]:
		d = good.duplicate(true); d.play.perks = junk; write(g, d); o = again(g); q = o.feature("perks"); ok(o.loaded and q.left() >= 0 and o.rules.plan2 in range(0, 4) and o.rules.rate() > 0.0 and is_finite(o.rules.rate()) and o.rules.charges <= 9.0 and q.levels.size() == q.data.perks.size() and o.save(), "damaged perks do no harm: %s" % [junk])
	o.begin({name = "Wren", company = "x", role = 0, skin = 0, hair = 0, tint = 0, hat = 0, beard = 0, cloak = 0, flame = 0}); q = o.feature("perks"); ok(q.earned() == 0 and q.spent() == 0 and o.rules.plan2 == 0 and q.worked == 0.0, "somebody new starts without")
	for f in DirAccess.get_files_at("user://"): if f.begins_with("test_perks"): DirAccess.remove_absolute("user://" + f)
	print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
