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
func yard(g: Game, lv: Array) -> void:
	for k in lv.size(): g.rules.lv[k] = lv[k]
	g.yard_high = maxi(g.yard_high, lv.size() - 1)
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
	# they fit themselves, one for every level reached, and never the kind that only works while you are gone
	var g := fresh(); var f := of(g); ok(f != null and f.id() == "improve" and f.names(0) == "", "nothing at the start"); yard(g, [60, 24, 3]); var was := g.rules.station_rate(1); g.rules.bank = 1e9; g.buy(1, 1)
	ok(f.picks[0][0] >= 0 and f.picks[0][1] >= 0 and f.picks[0][2] == Improve.NONE and f.picks[1][0] >= 0 and f.picks[2][0] == Improve.NONE, "one for each mark that is passed: %s" % [f.picks.slice(0, 3)]); ok(g.rules.station_rate(1) > was * 1.04, "and it helps")
	for k in 20: g.rules.lv[k] = 100
	f.auto(); for k in 20: for t in Improve.tiers(): ok(f.picks[k][t] in [0, 1] and Improve.option(k, t, f.picks[k][t])[1] != "away", "%d/%d is fitted" % [k, t])
	var all := JSON.stringify(f.picks); f.auto(); ok(JSON.stringify(f.picks) == all, "once and for all")
	# what each kind does
	g = fresh(); f = of(g); yard(g, [60, 25]); f.picks[0][0] = 1; f._work(); var r0 := g.rules.station_rate(1); g.boosts(); ok(near(g.rules.station_rate(1) / r0, 1.0 + Improve.amount(0, 0, 1)), "the boxes help the wagon")
	r0 = g.rules.station_rate(0); f.picks[0][1] = 0; f._work(); g.boosts(); ok(near(g.rules.station_rate(0) / r0, 1.0 + Improve.amount(0, 1, 0)), "a heavier crowbar helps the crowbar")
	r0 = g.rules.price(1); f.picks[1][0] = 0; f._work(); g.boosts(); ok(near(g.rules.price(1) / r0, 1.0 - Improve.amount(1, 0, 0)), "spare wheels make it cheaper")
	yard(g, [100]); f.picks[0][2] = 1; f._work(); g.boosts(); g.rules.charges = 2.0; var life := g.rules.life; var each := g.rules.rate() * Rules.JOB_PAYS; g.take_shifts(); ok(near((g.rules.life - life) / each, 2.0 * (1.0 + Improve.amount(0, 2, 1))), "small jobs earn more")
	# no purchase can lower income or raise the price of anything else, whatever the plan
	seed(11)
	for p in 4: for i in 25:
		g = Game.new(content); g.reset(); f = of(g); var top := randi() % 19; g.rules.renewals = p % 2; g.rules.plan = p
		for k in top + 1: g.rules.lv[k] = 1 + randi() % 130
		g.rules.bank = 1e290; g.rules.rate(); f.auto(); var ok_ := true
		for step in 60:
			var before := g.rules.rate(); var p0 := range(20).map(func(k: int) -> float: return g.rules.price(k)); var k := randi() % (top + 2); var own := g.rules.station_rate(k)
			ok_ = ok_ and g.buy(k, 1) and g.rules.rate() >= before and g.rules.station_rate(k) > own; for j in 20: if j != k: ok_ = ok_ and g.rules.price(j) <= p0[j] * 1.000000001
		ok(ok_, "plan %d, hideout %d: nothing went down" % [p, i])
	# the suggested buy still finds its way to the last business
	g = Game.new(content); g.reset(); g.rules.bank = 1e60
	for i in 3000: var q := g.rules.best_buy(); g.buy(q.k, q.n)
	ok(g.rules.best == 19, "the suggested buy reaches the last business")
	# moving: they go with the businesses
	g = fresh(); f = of(g); yard(g, [100, 55, 25]); f.auto(); g.rules.life = maxf(g.rules.life, Rules.RANK_GOLD[0]); ok(g.prestige() and f.rate_factor(1) == 1.0 and f.price_factor(1) == 1.0 and f.shift_factor() == 1.0 and g.rules._boost.count(1.0) == 20, "a new hideout starts without them")
	# save and load
	yard(g, [100, 55, 25]); f.auto(); g.save(); var h := load_(); ok(JSON.stringify(of(h).picks) == JSON.stringify(f.picks) and near(h.rules.rate(), g.rules.rate()) and near(h.rules.price(1), g.rules.price(1)), "saved and loaded with the same income")
	h = edit(func(d: Dictionary) -> void: d.erase("play")); ok(of(h).picks[0][2] >= 0 and h.rules.lv[0] == 100 and h.rules.rate() > 0, "an older save gets them at once")
	for junk: Variant in [[], 5, "x", {improve = 3}, {improve = {picks = {a = 1}}}, null, {improve = {picks = [[0, 7, "x"], "no", [1, 1, 1], null, [0.5]], last = "gone", away_got = "lots"}}]: g.save(); h = edit(func(d: Dictionary) -> void: d.play = junk); ok(of(h).picks.size() == 20 and h.rules.rate() > 0 and of(h).picks[0][2] >= 0 and of(h).picks[3][0] == Improve.NONE, "rubbish does no harm: %s" % [junk])
	h.begin(h.me); ok(of(h).picks == Improve._blank() and h.rules._boost.count(1.0) == 20, "a new character starts with none")
	for x in DirAccess.get_files_at("user://"): if x.begins_with("test_improve_before_"): DirAccess.remove_absolute("user://" + x)
	# an old save may still have the kind that works while you are gone: it pays what it says, however the time is sliced
	for gap: float in [240.0, 3600.0, 86400.0, 35 * 86400.0]:
		var ends := []
		for slice: float in [gap, 7777.0, 500.0 if gap < 1e6 else 40000.0]:
			g = fresh(); f = of(g); yard(g, [50]); f.picks[0][0] = 0; f.picks[0][1] = 1; f._work(); g.boosts(); var a := g.last_seen; var had := g.rules.life; var rate := g.rules.rate(); var t := a
			while t < a + gap: t = minf(t + slice, a + gap); g.advance(t)
			ends.append(g.rules.life - had); var with_ := g.rules.counted_away_hours(gap / 3600.0) * 3600.0; ok(near(ends[-1], rate * (with_ + maxf(0.0, with_ - 300.0) * Improve.amount(0, 1, 1))), "%d s away earns what it says" % int(gap))
		ok(near(ends[0], ends[1]) and near(ends[0], ends[2]), "however the time is sliced: %s" % [ends])
	_mastery(); clean(); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)


## Mastery: from the fifth prestige on, one business at a time, by itself, for good.
func _mastery() -> void:
	_mastery_later()
	var g := fresh(); var f := of(g); var m: Dictionary = Improve.mastery; var one := float(m.minutes[0]); ok(not f.mastery_open() and not f.teach(0) and f.rate_factor(3) == 1.0, "nothing before the fifth prestige"); f.learn(1e6); ok(f.stars() == 0 and f.training == Improve.NONE, "and nothing is gained")
	yard(g, [5, 5, 5, 5]); g.rules.rate(); g.rules.rank = int(m.rank); g.boosts(); g.touch(); g.advance(g.last_seen + 60.0); ok(f.mastery_open() and f.training == 3 and not f.can_learn(4), "it begins with the furthest business there is: %d" % f.training)
	g.skip += one * 60.0 + 120.0; g.advance(g.now()); ok(f.star(3) == 1 and f.news and f.mark("goals"), "a level after its time, also while you are away"); ok(f.rate_factor(3) == 1.0, "it does not count for the time that is gone"); g.touch(); g.advance(g.last_seen + 1.0); var had_ := g.rules._boost[3]; ok(near(f.rate_factor(3), 1.0 + m.gain / 100.0) and near(g.rules.station_rate(3), g.rules._multiplier * g.rules._unit[3] * Rules.strength(g.rules.lv[3]) * had_), "and from now on it does")
	var left := f.star_left(3); g.rules.charges = 2.0; g.take_shifts(); ok(near(left - f.star_left(3), 2.0 * m.quest), "quests make it faster"); ok(f.details(3).contains("Mastery 1"), "the tip of the business says so")
	ok(f.teach(1) and f.training == 1 and not f.teach(1) and not f.teach(7) and near(f.points[3], one + (f.points[3] - one)), "another one can be chosen"); var had := f.points[3]; f.learn(Improve.most() + 100.0); ok(f.star(1) == Improve.top() and f.star_share(1) == 1.0 and f.star_left(1) == 0.0 and f.training == 3 and near(f.points[3], had + 100.0), "when it is finished the next one follows, and no time is lost")
	f.learn(1e9); ok(f.finished() == 4 and f.training == Improve.NONE, "until all of them are finished"); f._star(); ok(near(f.rate_factor(0), (1.0 + Improve.top() * m.gain / 100.0) * (1.0 + 4.0 * m.all / 100.0)), "a finished one helps them all")
	g.rules.life = 1e30; g.yard_high = 3; g.boosts(); ok(g.prestige() and f.stars() == 4 * Improve.top(), "it stays after a prestige"); g.save(); var h := load_(); ok(of(h).stars() == f.stars() and near(h.rules.rate(), g.rules.rate()), "and is saved")
	h = edit(func(d: Dictionary) -> void: d.play.improve.erase("mastery"); d.play.improve.erase("training")); ok(of(h).stars() == 0 and h.rules.rate() > 0.0, "a save from before begins with none"); for junk: Variant in ["x", [-5, "a", 1e99, null], {}, 3]: g.save(); h = edit(func(d: Dictionary) -> void: d.play.improve.mastery = junk; d.play.improve.training = 99); ok(of(h).stars() <= Improve.top() and is_finite(h.rules.rate()) and h.rules.rate() > 0.0, "damaged: %s" % [junk]); h.advance(h.now() + 100.0)
	# time away: the levels come, but count only once you are back, so that it pays the same however it is sliced. (From rank 1 on the game also buys by itself, so the gold is not compared here.)
	for gap: float in [one * 60.0 + 7200.0, 6.0 * 86400.0]:
		var ends := []; var still := true
		for slice: float in [gap, 7777.0, 301.0]:
			g = fresh(); f = of(g); yard(g, [9, 9]); g.rules.rate(); g.rules.rank = 5; g.boosts(); var a := g.last_seen; var t := a
			while t < a + gap: t = minf(t + slice, a + gap); g.advance(t); still = still and f.rate_factor(0) == 1.0 and f.rate_factor(1) == 1.0
			ends.append(snappedf(f.points[0] + f.points[1], 0.01))
		ok(still and ends[0] == ends[1] and ends[0] == ends[2] and ends[0] == snappedf(gap / 60.0, 0.01), "time away counts the same however it is sliced: %s" % [ends])


## A level reached while away begins to count when you are here again, whether the game stayed open or was closed in between.
func _mastery_later() -> void:
	var g := fresh(); var f := of(g); yard(g, [5, 5, 5, 5]); g.rules.rank = int(Improve.mastery.rank); g.boosts(); g.touch(); var before := f.rate_factor(3); f.teach(3); f.passed(float(Improve.mastery.minutes[0]) * 60.0 + 1.0, false)
	ok(f.star(3) == 1 and f.rate_factor(3) == before, "reached, and does not count yet"); var d: Dictionary = JSON.parse_string(JSON.stringify(f.to_dict())); f.from_dict(d); ok(f.rate_factor(3) == before, "nor after loading"); f.passed(1.0, true); ok(near(f.rate_factor(3), before * (1.0 + Improve.mastery.gain / 100.0)), "it counts from now on")
	d.stars = [1e9, "x", -4, 5]; f.from_dict(d); ok(f.on[3] == 1 and f.on[0] == 0, "never more than was reached"); d.erase("stars"); f.from_dict(d); ok(f.on[3] == 1, "without the list all of it counts")
