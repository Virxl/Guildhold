extends SceneTree
## godot --headless --path . --script res://dev/test_crew.gd     The crew at the stations: who goes where, how they get better, saving, and that nothing lowers what you make by accident.
const P := "user://test_crew.json"
var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func wipe() -> void: for f in [P, P + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
func fresh() -> Game: wipe(); return open()
func open() -> Game: var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = P; g.start(); return g
## A yard some hours old: this many stations and people.
func yard(stations: int, crew: int) -> Game:
	var g := fresh(); g.started -= 3600.0; g.crew = crew
	for k in stations: g.rules.lv[k] = 5 + (k * 7) % 11; g.rules.best = stations - 1
	g.feature("crew").passed(0.1, true); return g
func edit(change: Callable) -> void: var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(P)); change.call(d); var f := FileAccess.open(P, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close()
func sound(g: Game, what: String) -> void:
	var c: Variant = g.feature("crew"); var used := []
	for i in 11:
		var k: int = c.at[i]; if k < 0: continue
		ok(k < 20 and g.rules.lv[k] > 0 and k not in used and i < g.crew, what + ": one each, at a station that stands"); used.append(k)
	for k in 20: ok(absf(c.rate_factor(k) - (1.0 if k not in used else 1.0 + c.bonus(Array(c.at).find(k), c.kind_of[k]))) < 1e-9, what + ": the rules know who is where")
	ok(is_finite(g.rules.rate()) and g.rules.rate() > 0.0, what + ": still makes supplies")


func _init() -> void:
	seed(5); var g := fresh(); var c: Variant = g.feature("crew")
	ok(c != null and c.kinds == 5 and c.words.people.size() == 11, "loads")
	var seen := []; for q: Dictionary in c.words.kinds: for k: float in q.stations: seen.append(int(k))
	seen.sort(); ok(seen == range(20), "every station is one kind of work"); for i in 11: ok(c.words.people[i].name == g.content.company[i].name and c.words.people[i].trade != c.words.people[i].second, "the same eleven")
	# not before its time
	g.crew = 11; g.rules.lv[2] = 1; g.rules.best = 2; c.passed(60.0, true); ok(not c.opened and not c.mark("company") and c.posts().is_empty(), "not in the first twenty minutes"); g.started -= c.FROM_AGE; g.crew = 2; c.passed(1.0, true); ok(not c.opened, "not with two people"); g.crew = 3; g.rules.lv[2] = 0; g.rules.best = 1; c.passed(1.0, true); ok(not c.opened, "not with two stations"); g.rules.lv[1] = 1; g.rules.lv[2] = 1; g.rules.best = 2; var was := g.rules.rate(); c.passed(1.0, true); ok(c.opened and c.mark("company") and g.rules.rate() == was, "then it opens, and nothing has changed yet")
	# the first decision
	c.all_best(); sound(g, "first"); ok(c.posts().size() == 3 and g.rules.rate() > was and g.rules.rate() <= was * 1.0401, "putting them to work gives up to 4%%, got %.4f" % (g.rules.rate() / was))
	# best places against trying every possibility
	for t in 12:
		g = yard(3 + t % 3, 3 + t % 2); c = g.feature("crew"); g.rules.renewals = 1; g.rules.plan = t % 4; g.rules.lv[2] = 1 + randi() % 60
		for i in 11: for q in 5: c.hours[i][q] = randf() * 400.0
		c.all_best(); var bare: PackedFloat64Array = c._bare(); var most := [0.0]; _try(c, bare, c.at.duplicate(), 0, g.crew, g.rules.best + 1, most); ok(c._income(bare, c.at) >= most[0] * (1.0 - 1e-4) and absf(c._income(bare, c.at) / g.rules.rate() * g.rules.mult() / g.rules.mult() - 1.0) < 1e-9, "the button finds the best places: %f of %f" % [c._income(bare, c.at), most[0]])
	# nothing the player does by accident makes the yard poorer
	for t in 6:
		g = yard(4 + t, 11); c = g.feature("crew"); g.rules.renewals = 1; g.rules.plan = t % 4; c.all_best(); if t > 2: c.choose(t, (t * 3) % 5); c.choose(t + 2, 0)
		for b in 120:
			g.rules.bank = 1e60; var k := randi() % mini(20, g.rules.best + 2); var had := g.rules.rate(); g.buy(k, 1 + randi() % 4); ok(g.rules.rate() >= had * (1.0 - 1e-9), "buying never lowers it")
			had = g.rules.rate(); c.passed(randf() * 40000.0, false); ok(g.rules.rate() >= had * (1.0 - 1e-9), "nor does time")
			if g.crew < 11: g.crew += 1
		sound(g, "after buying"); var had := g.rules.rate(); c.all_best(); ok(g.rules.rate() >= had * (1.0 - 1e-6), "nor does the button")
	# what the list says is what you get, and the choice holds
	g = yard(12, 11); c = g.feature("crew"); c.all_best()
	for i in 11:
		for q: Dictionary in c.choices(i):
			var h: float = g.rules.rate(); var at: PackedInt32Array = c.at.duplicate(); var pins: PackedInt32Array = c.pins.duplicate(); c.choose(i, q.kind); ok(c.kind_of[c.at[i]] == q.kind and (q.here or c.at[i] == q.station), "goes to the work you chose"); if not q.here: ok(absf(g.rules.rate() / h - 1.0 - q.change) < 1e-9, "for the price it said")
			c.pins = pins; c.at = at; c.settle()
	c.choose(4, 0); c.choose(5, 0); ok(c.at[4] != c.at[5] and c.kind_of[c.at[4]] == 0 and c.kind_of[c.at[5]] == 0, "two at stonework")
	# a rebuild takes the stations and never the people
	var skill: Array = c._levels(); g.rules.life = 1e18; ok(g.renew(1) and c.posts().size() <= 1 and c._levels() == skill and c.pins[4] == 0, "a rebuild keeps skill and choices"); sound(g, "rebuilt")
	g.rules.bank = 1e30; for k in 12: g.buy(k, 1)
	ok(c.kind_of[c.at[4]] == 0 and c.posts().size() == 11, "and they go back by themselves"); c.choose(4, -1); ok(c.pins[4] == -1, "let go again")
	# more chosen for one kind than there are stations
	g = yard(3, 11); c = g.feature("crew"); for i in 5: c.choose(i, 1)
	ok(c.at.count(1) == 1 and c.kind_of[1] == 1, "one of them gets the only place"); sound(g, "crowded"); var h0: float = c.hours[1][1] + c.hours[0][1]; c.passed(3600.0, false); ok(c.hours[1][1] + c.hours[0][1] > h0, "and the others practise")
	# time away
	var got := []
	for away: float in [3600.0, 86400.0, 35 * 86400.0]:
		g = yard(9, 11); c = g.feature("crew"); c.all_best(); g.last_seen = g.now(); g.last_touch = g.last_seen; g.visited = g.last_seen; var before: Array = c._levels(); g.skip += away; var had := g.rules.rate(); g.visit(); var after: Array = c._levels(); var up := 0
		for i in 11: for q in 5: ok(after[i][q] >= before[i][q], "nobody forgets"); up += after[i][q] - before[i][q]
		ok(c._before == before, "and what they learned can be told"); ok(g.rules.rate() >= had, "not poorer after being away"); got.append(up); sound(g, "away")
	ok(got[0] >= 0 and got[1] > got[0] and got[2] > got[1], "away counts: %s" % [got])
	g = yard(9, 11); c = g.feature("crew"); c.all_best(); var one: Array = []; for parts: int in [1, 24, 1440]:
		for i in 11: for q in 5: c.hours[i][q] = c.KNOWN[c.ease_of(i, q)]
		c.at = c.best_places(c._bare(), c.pins); for s in parts: c.passed(86400.0 / parts, false)
		var sum := 0.0; for i in 11: for q in 5: sum += c.hours[i][q]
		one.append(sum)
	ok(absf(one[1] / one[0] - 1.0) < 0.15 and absf(one[2] / one[0] - 1.0) < 0.15, "in one go or in pieces, much the same: %s" % [one])
	# slower and slower, never stopping
	g = yard(9, 11); c = g.feature("crew"); c.all_best(); c.choose(0, 0); var levels := []; for d: float in [1.0, 6.0, 23.0, 60.0, 275.0]: c.passed(d * 86400.0, true); levels.append(c.level(0, 0))
	print("  mason at the bench, level after 1, 7, 30, 90, 365 days: ", levels); ok(levels[0] in [6, 7] and c.GAIN * levels[3] < 2.0 and levels[4] > levels[3] + 40, "within the budget and still growing")
	# recruits stand in for the named crew: same places, same skill, same supplies
	var r0 := g.rules.rate(); g.settings.solo = true; g.boosts(); c.settle(); ok(g.rules.rate() == r0 and g.members()[1].trade == "Recruit", "recruits change nothing you earn"); g.settings.solo = false
	# saving
	c.choose(3, 4); c.seen = true; ok(g.save(), "saves"); var h := open(); var d: Variant = h.feature("crew"); ok(d.opened and d.begun and d.seen and d.at == c.at and d.pins == c.pins and d._levels() == c._levels() and absf(h.rules.rate() / g.rules.rate() - 1.0) < 1e-9, "comes back the same")
	edit(func(x: Dictionary) -> void: x.play.erase("crew")); h = open(); d = h.feature("crew"); ok(not d.begun and d.posts().is_empty(), "an older save starts at the beginning"); d.passed(1.0, true); ok(d.opened, "and it opens straight away")
	for trash: Variant in [null, 7, "x", [], {}, {hours = 3, pins = "a", at = {}, opened = 1, begun = "yes"}, {opened = true, begun = true, hours = [[1e400, -5, "x", null], 4, [NAN]], pins = [99, -7, "b", 1.5, null], at = [0, 0, 0, 19, 500, -3, "q", null, 1]}, {opened = true, begun = true, hours = [], pins = [], at = [3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16]}]:
		c.pins.fill(-1); g.save(); edit(func(x: Dictionary) -> void: x.play.crew = trash); h = open(); ok(h.loaded, "a damaged part does not lose the yard"); d = h.feature("crew"); sound(h, "damaged"); d.passed(5.0, true); h.buy(0, 1); d.all_best(); sound(h, "damaged, used")
		for i in 11: for q in 5: ok(is_finite(d.hours[i][q]) and d.hours[i][q] >= 0.0, "hours are numbers")
	h.reset(); d = h.feature("crew"); ok(not d.opened and not d.begun and d.level(0, 0) == 2 and d.level(0, 1) == 1 and d.rate_factor(0) == 1.0, "a new character starts with a new crew")
	# numbers past the end of the world
	g = yard(20, 11); c = g.feature("crew"); g.rules.insight = 9007199254740991; g.rules.tools = 4000; c.all_best(); sound(g, "huge")
	var t0 := Time.get_ticks_usec(); for i in 100: c.settle()
	print("  one settling takes %.2f ms" % ((Time.get_ticks_usec() - t0) / 100000.0)); wipe()
	print("RESULT %d checks, %d failed" % [n, bad]); quit()


func _try(c: Variant, bare: PackedFloat64Array, a: PackedInt32Array, i: int, people: int, stations: int, most: Array) -> void:
	if i == people: most[0] = maxf(most[0], c._income(bare, a)); return
	for k in range(-1, stations):
		if k >= 0 and k in a.slice(0, i): continue
		a[i] = k; _try(c, bare, a, i + 1, people, stations, most)
	a[i] = -1
