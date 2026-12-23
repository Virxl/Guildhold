extends SceneTree
## godot --headless --path . --script res://dev/test_improve.gd     The improvements: choosing, what they do, rebuilding, time away and the save file.
var bad := 0; var n := 0
var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
const P := "user://test_improve.json"
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func clean() -> void: for f in [P, P + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
func fresh() -> Game: clean(); var g := Game.new(content); g.path = P; g.start(); return g
func load_() -> Game: var g := Game.new(content); g.path = P; g.start(); return g
func of(g: Game) -> Improve: return g.feature("improve") as Improve
func yard(g: Game, lv: Array) -> void: for k in lv.size(): g.rules.lv[k] = lv[k]
func edit(change: Callable) -> Game:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(P)); change.call(d); var f := FileAccess.open(P, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close(); return load_()
func near(a: float, b: float) -> bool: return absf(a / b - 1.0) < 1e-6
func _init() -> void:
	# the words and numbers
	var seen := {}
	for k in 20: for t in Improve.tiers():
		ok(Improve.data.stations[k].size() == 3 and Improve.data.stations[k][t].size() == 2, "two to choose from at %d/%d" % [k, t]); ok(Improve.option(k, t, 0)[1] != Improve.option(k, t, 1)[1] or Improve.option(k, t, 0).slice(2) != Improve.option(k, t, 1).slice(2), "and they differ")
		for i in 2:
			var o := Improve.option(k, t, i); seen[o[0]] = 1; ok(Improve.data.numbers.has(o[1]) and Improve.amount(k, t, i) > 0.0 and not Improve.says(k, t, i).contains("%d"), "%s does something" % o[0]); ok(Kit.sans(true).get_string_size(o[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x < 205 and Kit.sans().get_string_size(Improve.says(k, t, i), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x < 268, "%s fits the card: %s" % [o[0], Improve.says(k, t, i)])
			if o[1] == "feed": ok(o.size() > 2 and o.slice(2).all(func(x: float) -> bool: return int(x) != k and int(x) in range(20)), "%s feeds another station" % o[0])
	ok(seen.size() == 120, "no name is used twice")
	# nothing before the first station reaches its first level
	var g := fresh(); var f := of(g); ok(f != null and f.id() == "improve" and f.count() == 0 and not f.mark("yard"), "nothing at the start"); g.rules.bank = 24.0; var t0 := 0; var plain := Rules.new(); plain.bank = 24.0
	for s in 3600:
		g.rules.tick(1.0); plain.tick(1.0); var q := g.rules.best_buy(); if g.rules.can_afford(q.k, 1): g.buy(q.k, 1)
		q = plain.best_buy(); if plain.can_afford(q.k, 1): plain.buy(q.k, 1)
		if s == 1799: ok(f.count() == 0 and g.rules.lv == plain.lv, "the first half hour is untouched")
		if f.count() > 0: t0 = s; break
	ok(t0 > 900 or f.count() == 0, "the first choice comes after a quarter of an hour (%d s)" % t0); print("first choice after %d minutes" % (t0 / 60))
	# choosing
	g = fresh(); f = of(g); yard(g, [60, 24, 3]); ok(f.waiting(0) == 0 and f.waiting(1) == -1 and f.count() == 2 and f.mark("yard") and not f.mark("company"), "one at a time, lowest first"); ok(not f.choose(0, 1, 0) and not f.choose(1, 0, 0) and not f.choose(0, 0, 2) and not f.choose(-1, 0, 0) and not f.choose(20, 0, 0) and f.count() == 2, "only what waits can be chosen")
	var was := g.rules.station_rate(1); ok(f.choose(0, 0, 1), "chosen"); ok(near(g.rules.station_rate(1) / was, 1.0 + Improve.amount(0, 0, 1)) and f.waiting(0) == 1, "the boxes help the wagon"); ok(not f.choose(0, 0, 0), "and it stays chosen"); was = g.rules.station_rate(0); f.choose(0, 1, 0); ok(near(g.rules.station_rate(0) / was, 1.0 + Improve.amount(0, 1, 0)), "a heavier crowbar helps the crowbar"); ok(f.count() == 0 and not f.mark("yard") and f.names(0) != "" and f.details(1).contains("Carry boxes to the wagon"), "nothing waits")
	yard(g, [60, 25]); was = g.rules.price(1); f.choose(1, 0, 0); ok(near(g.rules.price(1) / was, 1.0 - Improve.amount(1, 0, 0)), "spare wheels make it cheaper"); yard(g, [100]); g.rules.charges = 2.0; f.choose(0, 2, 1); was = g.rules.life; var each := g.rules.rate() * 1800.0; g.take_shifts(); ok(near((g.rules.life - was) / each, 2.0 * (1.0 + Improve.amount(0, 2, 1))), "shifts earn more")
	# no choice and no purchase can lower income or raise a price, whatever the plan
	seed(11)
	for p in 4: for i in 25:
		g = Game.new(content); g.reset(); f = of(g); var top := randi() % 19; g.rules.renewals = p % 2; g.rules.plan = p
		for k in top + 1: g.rules.lv[k] = 1 + randi() % 130
		g.rules.bank = 1e290; g.rules.rate(); var c := f.count(); var ok_ := true
		for step in 60:
			var r0 := g.rules.rate(); var p0 := range(20).map(func(k: int) -> float: return g.rules.price(k)); var k := randi() % (top + 2)
			if f.waiting(k) >= 0 and randf() < 0.7:
				ok_ = ok_ and f.choose(k, f.waiting(k), randi() % 2) and g.rules.rate() >= r0 * 0.999999999; for j in 20: ok_ = ok_ and g.rules.price(j) <= p0[j] * 1.000000001
			else: var own := g.rules.station_rate(k); var said := g.rules.station_rate_after(k); ok_ = ok_ and g.buy(k, 1) and g.rules.rate() >= r0 and g.rules.station_rate(k) > own and near(g.rules.station_rate(k), said)
		ok(ok_, "plan %d, yard %d of %d choices: nothing went down" % [p, i, c])
	# the suggested buy still finds its way to the last station, and takes cheaper prices into account
	g = Game.new(content); g.reset(); g.rules.bank = 1e60
	for i in 3000: var q := g.rules.best_buy(); g.buy(q.k, q.n); of(g).choose_again(true)
	ok(g.rules.best == 19 and of(g).count() == 0, "the suggested buy reaches the last station")
	# rebuilding: all of it goes, and can be had again with one click
	f = of(g); g = fresh(); f = of(g); yard(g, [100, 55, 25]); f.choose(0, 0, 1); f.choose(0, 1, 1); f.choose(1, 0, 1); g.rules.life = 1e12; var picks := JSON.stringify(f.picks); ok(g.renew(3) and f.count() == 0 and f.rate_factor(1) == 1.0 and f.price_factor(1) == 1.0 and f.shift_factor() == 1.0 and g.rules._boost.count(1.0) == 20, "a new yard starts without them")
	yard(g, [100, 55, 25]); ok(f.count() == 6 and f.count(true) == 3, "it remembers what you chose"); f.choose(0, 0, 0); f.choose_again(); ok(f.picks[0][0] == 0 and f.picks[0][1] == 1 and f.picks[1][0] == 1 and f.waiting(0) == 2 and f.waiting(2) == 0, "again as last time, except what you chose now"); f.choose_again(true); ok(f.count() == 0 and f.picks[2][0] == 0, "or all of it"); ok(JSON.stringify(f.last) == picks, "last time stays last time until the next rebuild")
	# save and load
	g.save(); var h := load_(); ok(JSON.stringify(of(h).picks) == JSON.stringify(f.picks) and JSON.stringify(of(h).last) == JSON.stringify(f.last) and near(h.rules.rate(), g.rules.rate()) and near(h.rules.price(1), g.rules.price(1)), "saved and loaded with the same income")
	h = edit(func(d: Dictionary) -> void: d.erase("play")); ok(of(h).count() == 6 and h.rules.lv[0] == 100 and h.rules._boost.count(1.0) == 20 and h.rules.rate() > 0, "an older save has its choices waiting")
	g.save(); h = edit(func(d: Dictionary) -> void: d.play = {improve = {picks = [[0, 7, "x"], "no", [1, 1, 1], null, [0.5]], last = "gone", away_got = "lots"}}); ok(of(h).picks[0] == [0, -1, -1] and of(h).picks[1] == [-1, -1, -1] and of(h).picks[2] == [1, -1, -1] and of(h).last[0] == [-1, -1, -1] and of(h).away_got == 0.0 and h.rules.rate() > 0, "damaged choices are asked again, the rest is kept: %s" % [of(h).picks.slice(0, 5)])
	for junk: Variant in [[], 5, "x", {improve = 3}, {improve = {picks = {a = 1}}}, null]: g.save(); h = edit(func(d: Dictionary) -> void: d.play = junk); ok(of(h).picks.size() == 20 and h.rules.rate() > 0 and of(h).count() == 6, "rubbish does no harm: %s" % [junk])
	h.begin({name = "Wren", company = "x", trade = 1, skin = 1, hair = 1, tint = 1, hat = 0, beard = 0, cloak = 1, flame = 1}); ok(of(h).count() == 0 and of(h).last == Improve._blank() and h.rules._boost.count(1.0) == 20, "a new character starts with none")
	for x in DirAccess.get_files_at("user://"): if x.begins_with("test_improve_before_"): DirAccess.remove_absolute("user://" + x)
	# away: an hour, a day and five weeks, in one go or in slices; the first five minutes do not count
	for gap: float in [240.0, 3600.0, 86400.0, 35 * 86400.0]:
		var ends := []
		for slice: float in [gap, 7777.0, 500.0 if gap < 1e6 else 40000.0]:
			g = fresh(); f = of(g); g.settings.solo = true; yard(g, [50]); f.choose(0, 0, 0); f.choose(0, 1, 1); g.week_end = g.last_seen + 6 * 86400.0; var a := g.last_seen; var had := g.rules.life; var rate := g.rules.rate(); var t := a; var with_ := 0.0
			g.week_end = a + 400 * 86400.0
			while t < a + gap: t = minf(t + slice, a + gap); g.advance(t)
			ends.append(g.rules.life - had); with_ = g.rules.counted_away_hours(gap / 3600.0) * 3600.0; ok(near(ends[-1], rate * (with_ + maxf(0.0, with_ - 300.0) * Improve.amount(0, 1, 1))), "%d s away earns what it says" % int(gap)); ok(gap > 300.0 == (f.away_got > 0.0), "and says so")
		ok(near(ends[0], ends[1]) and near(ends[0], ends[2]), "however the time is sliced: %s" % [ends])
	g = fresh(); yard(g, [60, 60]); of(g).choose_again(true); g.skip += 35 * 86400.0; var rep := g.visit(); ok(rep.weeks.size() >= 4 and of(g).names(0) != "" and g.rules.rate() > 0, "five weeks away lose nothing")
	clean(); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
