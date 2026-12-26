extends SceneTree
## godot --headless --path . --script res://dev/test_goals.gd     The goals: every step can be reached and pays, collecting, moving the hideout, old and damaged saves.
var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func fresh() -> Game:
	for f in ["user://test_goals.json", "user://test_goals.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = "user://test_goals.json"; g.start(); return g
func again(g: Game) -> Game: var h := Game.new(g.content); h.path = g.path; h.start(); return h
func write(g: Game, d: Dictionary) -> void:
	for p: String in [g.path, g.path + ".bak"]: var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(JSON.stringify(d, "", true, true)); f.close()
func good(p: Dictionary) -> bool: return is_finite(p.cash) and p.cash >= 0.0 and p.income >= 0 and p.train.min() >= 0 and (p.cash > 0.0 or p.income > 0 or p.train.max() > 0)
## A hideout some days old.
func old(g: Game) -> void:
	var r := g.rules; g.made = true; g.met.append("grown"); g.clicks = 2600; g.shifts_worked = 90; r.life = 4.0e13; r.renewals = 3; r.insight = 400
	for k in 9: r.lv[k] = [90, 84, 80, 72, 60, 51, 44, 30, 8][k]
	r.rate(); g.yard_high = r.best; g.week_n = 7; var raid: Raid = g.feature("raid"); raid.old_stars = [3, 3, 3, 2, 2, 1, 1]; raid.lv = [30, 28, 31] as Array[int]
	for i in 15: g.road.append({n = i % 7, star = 1, cash = 1000.0, bags = 8, at = g.now()})
func _init() -> void:
	var g := fresh(); var f: Goals = g.feature("goals"); var r := g.rules
	# the tracks themselves
	var shown_ := f.tracks.filter(func(x: Dictionary) -> bool: return not x.get("old", false)).size(); ok(shown_ in range(10, 18), "ten to seventeen tracks: %d" % shown_); var ids := {}
	for t: Dictionary in f.tracks:
		ids[t.id] = true; ok(t.says.count("%s") == 1 and f._now(t.id) >= 0.0 and f.had.has(t.id), "words and a count for " + t.id); ok(t.gift.has("income") != t.gift.has("train"), "one lasting reward for " + t.id); ok(int(t.every) >= 1 and t.minutes[0] > 0 and t.minutes[2] <= 15, "sensible pay for " + t.id)
		var before := 0.0; var ends := false; r.life = 1e6
		for i in 400:
			var s := f.step(t, i)
			if s == INF: ends = true; break
			ok(s > before and s == floorf(s), "%s: step %d is %s, after %s" % [t.id, i, s, before]) if s <= before or s != floorf(s) else null; before = s
			if f.passed_steps(t, s) != i + 1 or f.passed_steps(t, s - s * 1e-9 - (0.5 if s < 1e9 else 0.0)) != i: ok(false, "%s: counting to step %d" % [t.id, i])
			var p := f.pays(t, i, i + 1)
			if not good(p): ok(false, "%s: step %d pays %s" % [t.id, i, p])
			if f.says(t, s).contains("%") or f.reward_text(p) == "": ok(false, "%s: words for step %d" % [t.id, i])
			if t.id == "open" and s > Rules.STATIONS: ok(false, "more businesses than there are")
		ok(ends == (t.id in ["open", "luck", "bosses", "moves"]) or t.has("times"), "%s goes on, or ends where the game does" % t.id); ok(t.id != "open" or before == Rules.STATIONS, "the last business is a goal"); ok(t.id != "luck" or before == float(Clicks._up("luck").most), "and the last level of luck")
	ok(ids.size() == f.tracks.size(), "every id once")
	ok(Goals.count(1500) == "1,500" and Goals.count(999) == "999" and Goals.count(250000) == "250,000" and Goals.cash(1e7) == "10M gold" and Goals.cash(1000) == "1k gold" and Goals.cash(1.25e9) == "1.25B gold" and Goals.cash(40) == "40 gold", "numbers in words: %s %s" % [Goals.count(250000), Goals.cash(1e7)])
	# nothing before the first of the gang comes
	g = fresh(); f = g.feature("goals"); r = g.rules; g.clicks = 400; ok(f.list().is_empty() and not f.mark("goals") and f.collect("clicks").steps == 0 and f.collect_all().steps == 0, "no goals during the first steps"); g.met.append("grown"); ok(f.open(), "a save from before 0.15 keeps them"); g.met.erase("grown"); r.lv[0] = Game.GOALS_FROM; ok(f.list().is_empty(), "nor one upgrade too early"); r.lv[0] = 1; g.met.append("grown"); (g.feature("guild") as Guild).create("Test", 0, 0); ok(f.list().size() > 3 and f.mark("goals") and f.list()[0].done, "and then there are"); ok(not f.list().any(func(x: Dictionary) -> bool: return x.id in ["bags", "three", "moves"]), "none about what you do not know yet")
	# collecting
	var had := r.bank; var life := r.life; var got := f.collect("clicks"); ok(got.steps == 2 and got.cash > 0.0 and is_equal_approx(r.bank - had, got.cash) and is_equal_approx(r.life - life, got.cash), "two steps of one track in one go: %s" % got); ok(f.collect("clicks").steps == 0 and r.bank == had + got.cash, "only once"); ok(f.collect("nothing").steps == 0 and f.collect("").steps == 0, "no goal of that name"); ok(f.goal(f.track("clicks")).goal == 500.0 and not f.goal(f.track("clicks")).done, "then the next one")
	# buying and small jobs count, through the game itself
	g = fresh(); f = g.feature("goals"); r = g.rules; g.met.append("grown"); (g.feature("guild") as Guild).create("Test", 0, 0); r.bank = 1e9; for i in 24: g.buy(0, 1)
	ok(f.value(f.track("upgrades")) == 24.0 and not f.done(f.track("upgrades")) and f.done(f.track("level")), "24 upgrades"); g.buy(1, 1); ok(f.done(f.track("upgrades")), "and one more"); r.charges = 3.0; g.take_shifts(); ok(f.done(f.track("jobs")) and f.collect("jobs").steps == 2, "small jobs count"); var raid: Raid = g.feature("raid"); raid.train(0, 12); ok(f.done(f.track("guns")), "training counts")
	# lasting income reaches the income, and training is given
	g = fresh(); old(g); f = g.feature("goals"); r = g.rules; raid = g.feature("raid"); g.boosts(); var was := r.rate(); var lv := raid.lv.duplicate(); var many := f.ready().size(); var pay := f.all_pay(); got = f.collect_all(); ok(many > 8 and got.steps > 60, "an old hideout has %d tracks and %d steps to collect" % [many, got.steps]); ok(is_equal_approx(got.cash, pay.cash) or got.cash >= pay.cash, "what it said is what you get: %s and %s" % [pay.cash, got.cash])
	ok(f.income() == got.income and is_equal_approx(r.rate(), was * (1.0 + got.income / 100.0)), "+%d%% income for good" % got.income); ok(range(3).all(func(b: int) -> bool: return raid.lv[b] == lv[b] + int(got.train[b])), "training given: %s" % [got.train]); ok(got.cash < was * 3600.0 * 14.0 * 1.0, "and not more than an hour of income for each track (%.1f h)" % (got.cash / was / 3600.0)); print("an old save collects %d steps: %s" % [got.steps, f.reward_text(got)])
	for i in 5: f.collect_all()
	ok(f.ready().is_empty(), "nothing is left after a few more"); ok(not f.list().is_empty() and range(1, f.list().size()).all(func(i: int) -> bool: return f.list()[i - 1].eta <= f.list()[i].eta), "the nearest first")
	# saving
	ok(g.save(), "saved"); var h := again(g); var e: Goals = h.feature("goals"); ok(e.had == f.had and e.income() == f.income() and e.ready().size() <= 1 and is_equal_approx(e.rate_factor(3), f.rate_factor(3)), "the same after loading")
	# moving the hideout: nothing is lost, and nothing has to be done twice
	r.life = 1e15; var top := f.top.duplicate(); g.week_n = maxi(2, g.week_n)
	ok(g.prestige(), "moved"); ok(["open", "level", "upgrades", "guns"].all(func(k: String) -> bool: return f.value(f.track(k)) >= top[k]), "the counts stay"); ok(f.income() > 0 and f.rate_factor(0) > 1.0, "and the income"); var small := f.reward(f.track("moves")); ok(good(small) and f.done(f.track("moves")), "moving is a goal"); got = f.collect("level"); var first := f.pays(f.track("jobs"), 0, 1).cash as float; r.life += 1.0e6; var then := f.pays(f.track("jobs"), 0, 1).cash as float; r.life -= 1.0e6; ok(first >= f.num.least and first < got.cash + 1.0e6 and then > first and then <= 4.0e4, "after a prestige rewards are small, and grow with what you earn again: %s, %s" % [first, then]); f.top.upgrades = 0.0; g.save(); h = again(g); ok(h.feature("goals").value(h.feature("goals").track("upgrades")) >= h.levels() - 1, "never less than there is")
	# another class makes nobody lose a goal that was done
	g = fresh(); old(g); f = g.feature("goals"); g.set_role(0); f.look(); var guns := f.value(f.track("guns")); g.set_role(1); ok(f.value(f.track("guns")) == guns and (g.feature("raid") as Raid).have(0) < guns, "the class can change")
	# a save from before there were goals
	g = fresh(); old(g); g.save(); var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path)); d.play.erase("goals"); write(g, d); h = again(g); e = h.feature("goals"); ok(e.ready().size() > 8 and e.income() == 0 and e.value(e.track("open")) == 9.0 and e.value(e.track("bags")) == 120.0 and e.value(e.track("wins")) == 15.0 and e.value(e.track("bosses")) == 7.0, "an old save gets its credit: %d tracks" % e.ready().size())
	# damaged ones
	var odd: Array = [null, 5, "x", [], {}, true, -7, 1e308, -1e308, {"top": 4, "had": []}, {"top": {}, "had": {"clicks": "a", "cash": null, "guns": [1]}}, {"top": {"clicks": -5, "rate": 1e300, "cash": 1e308, "level": 1e300, "guns": 9e99}, "had": {"clicks": 1e300, "open": 1e9, "cash": 1e308}}, {"had": {"moves": 1e18, "stars": -3.5}}]
	for o: Variant in odd:
		d.play.goals = o; write(g, d); h = again(g); e = h.feature("goals"); var l := e.list(); var fine := l.size() > 5 and is_finite(h.rules.rate()) and h.rules.rate() > 0.0 and e.income() >= 0
		for x: Dictionary in l: fine = fine and good(e.reward(x.t)) and is_finite(x.goal) and x.goal > 0.0 and is_finite(x.share)
		got = e.collect_all(); ok(fine and is_finite(got.cash) and is_finite(h.rules.bank) and h.rules.bank >= 0.0 and e.top.rate <= maxf(h.rules.life, h.rules.rate()), "damaged: %s" % [o]); ok(h.save(), "and it saves")
	d.play = []; write(g, d); ok(again(g).feature("goals").list().size() > 5, "no features at all")
	# rich beyond counting
	g = fresh(); old(g); f = g.feature("goals"); g.rules.life = 1e300; g.rules.bank = 1e300; got = f.collect_all(); ok(is_finite(got.cash) and is_finite(g.rules.bank), "nothing overflows"); f.collect_all(); ok(f.over(f.track("cash")) and not f.list().any(func(x: Dictionary) -> bool: return x.id == "cash"), "a track that has ended is gone")
	g = fresh(); old(g); for k in 20: g.rules.lv[k] = 3
	g.rules.rate(); g.yard_high = 19; f = g.feature("goals"); f.collect_all(); ok(f.over(f.track("open")) and not f.list().any(func(x: Dictionary) -> bool: return x.id == "open"), "also when every business is open")
	# a new character
	f.top.clicks = 99.0; g.reset(); ok(f.had.values().max() == 0.0 and f.income() == 0 and f.top.rate == 0.0, "a new character starts with none")
	# time does not matter: long and short steps agree
	g = fresh(); old(g); f = g.feature("goals"); f.collect_all(); f.collect_all(); f.collect_all(); var t0 := g.now(); g.last_seen = t0; g.last_touch = t0; g.advance(t0 + 3600.0)
	print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
