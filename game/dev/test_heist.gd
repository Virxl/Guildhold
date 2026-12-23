extends SceneTree
## godot --headless --path . --script res://dev/test_heist.gd     The plan for the week's job: what it is worth, that it is paid once, that nothing in a save can spoil it, and that every text fits.
var bad := 0; var n := 0
const KINDS := ["train", "bank", "coach", "bridge", "boat", "mine"]
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func near(a: float, b: float) -> bool: return absf(a - b) <= maxf(absf(a), absf(b)) * 1e-9 + 1e-9
func fresh(p := "user://test_heist.json") -> Game:
	for f in [p, p + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = p; g.start(); return g
func again(g: Game) -> Game: var h := Game.new(g.content); h.path = g.path; h.skip = g.skip; h.start(); return h
func same(a: Variant, b: Variant) -> bool: return JSON.stringify(a, "", true, true) == JSON.stringify(b, "", true, true)
func write(g: Game, d: Dictionary) -> void: for p: String in [g.path, g.path + ".bak"]: var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(JSON.stringify(d, "", true, true)); f.close()
## A hideout some way in, everybody here and at work.
func grown(done := 0, days := 7.0) -> Game:
	var g := fresh(); g.crew = 11; g.started -= 20 * 86400.0; g.rules.renewals = 2
	for k in 8: g.rules.lv[k] = 40
	g.rules.best = 7; g.rules._dirty = true; var c: Variant = g.feature("crew"); c.opened = true; c.all_best(); c.passed(days * 86400.0, true); var h: Heist = g.feature("heist"); h.passed(1.0, true); h.done = done; return g
func wide(s: String, size: int, kind := "sans") -> float: return (Kit.serif() if kind == "serif" else Kit.sans(kind == "bold")).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
func lines(s: String, size: int, room: float, kind := "sans") -> int: return roundi((Kit.serif() if kind == "serif" else Kit.sans(kind == "bold")).get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, room, size).y / (Kit.serif() if kind == "serif" else Kit.sans(kind == "bold")).get_height(size))
func away(g: Game, days: float) -> Dictionary: g.skip += days * 86400.0; return g.visit()


func _init() -> void:
	seed(3); var g := fresh(); var h: Heist = g.feature("heist"); ok(h != null and g.features[-1] == h, "the feature is there, after those it uses")
	# the words: all 18 ways, short enough for their boxes, and nobody named
	var names := {}; var traits := {}; var kinds := [0, 0, 0, 0, 0]; var longest := ""
	for i in 11: var a: String = g.content.company[i].name; if a.length() > longest.length(): longest = a
	ok(h.data.ways.keys().all(func(k: String) -> bool: return k in KINDS) and h.data.ways.size() == 6, "six targets"); ok(g.content.weeks.all(func(w: Dictionary) -> bool: return h.data.ways.has(w.silhouette)), "every week has a plan")
	for t: String in KINDS:
		ok(h.data.ways[t].size() == 3, "three ways: " + t); var here := {}
		for w: Dictionary in h.data.ways[t]:
			ok(not names.has(w.name), "a name of its own: " + w.name); names[w.name] = 1; here[w.trait] = 1; traits[w.trait] = 1; ok(h.data.traits.has(w.trait) and w.jobs.size() == 3, "a trait and three jobs: " + w.name); var used := {}
			ok(lines(w.name, 14, 114, "bold") <= 2 and lines(w.line, 12, 134) <= 2 and wide(h.trait_line(w), 12) <= 134, "the card has room for it: %s, %s, %s" % [w.name, w.line, h.trait_line(w)]); ok(w.line.ends_with("."), "a sentence: " + w.line)
			for j: Dictionary in w.jobs:
				used[int(j.kind)] = 1; ok(int(j.kind) in range(5), "a kind of work"); kinds[int(j.kind)] += 1; ok(wide(j.name, 14, "bold") <= 300 and wide("now: " + j.name, 12) <= 180, "short: " + j.name)
				ok(wide("“%s”  %s" % [j.says, longest.split(" ")[0]], 14, "serif") <= 480, "fits on one line: " + j.says)
				for s: String in [j.good, j.rough]: ok(s.ends_with(".") and s.left(1) == s.left(1).to_lower() and lines("%s %s" % [longest, s], 14, 360) <= 2, "goes after a name, in two lines: " + s)
				for s: String in [j.says, j.good, j.rough]: ok(not g.content.company.any(func(c: Dictionary) -> bool: return s.contains(str(c.name).split(" ")[0])) and not s.contains("%"), "names nobody: " + s)
			ok(used.size() == 3, "three kinds of work: " + w.name)
		ok(here.size() == 3, "three different traits: " + t)
	ok(names.size() == 18 and traits.size() == 5, "all five traits are used"); ok(kinds.min() >= 8, "every kind of work is asked for: %s" % [kinds]); ok(h.data.weak.size() == 5 and h.data.weak.all(func(s: String) -> bool: return wide("“%s”  %s" % [s, longest.split(" ")[0]], 14, "serif") <= 480), "a line for each kind they don't know")
	var text := FileAccess.get_file_as_string("res://play/heist.json").to_lower(); for old: String in ["beacon ", "mason", "yard", "supplies", "station", "company", "marks", "goodwill", "shift ", "the tower"]: ok(not text.contains(old), "no word of the old setting: " + old)
	# when it opens
	g.crew = 2; g.started -= 86400.0; h.passed(1.0, true); ok(not h.ready() and not h.mark("company"), "not with two"); g = fresh(); h = g.feature("heist"); g.crew = 11; h.passed(1.0, true); ok(not h.ready(), "not in the first minutes"); g.started -= 24 * 60; h.passed(1.0, true); ok(not h.ready(), "not at 24"); g.started -= 70; h.passed(1.0, true); ok(h.ready() and h.mark("company") and not h.mark("yard"), "at 25, with a mark"); ok(h.way == -1 and h.teams == [[-1, -1, -1], [-1, -1, -1], [-1, -1, -1]], "nothing chosen yet")
	g = fresh(); h = g.feature("heist"); g.crew = 2; h.opened = true; var cash := g.rules.bank; g.crew = 2; h.week({n = 0, stage = 9}); ok(g.rules.bank == cash and h.log_.is_empty() and h.done == 0, "two people do no job"); for w in 3: h.choose(w); h.put_best(); ok(h.teams[w].size() == 3 and not -1 in h.teams[w] and h.teams[w].all(func(x: int) -> bool: return x <= 2), "even two and you can stand in"); 
	g.crew = 1; ok(h.best_team(h.ways()[0]) == [-1, -1, -1], "too few for a team"); g.crew = 0; h.best_team(h.ways()[0])
	# choosing people
	g = grown(3); h = g.feature("heist"); h.put(0, 4); ok(h.teams[0] == [-1, -1, -1], "nobody without a way"); h.choose(1); h.put(0, 4); h.put(1, 7); ok(h.teams[1] == [4, 7, -1], "two placed"); h.put(1, 4); ok(h.teams[1] == [7, 4, -1], "one job each: they change places"); h.put(2, 7); ok(h.teams[1] == [-1, 4, 7], "or leave the old one"); h.put(2, -1); ok(h.teams[1] == [-1, 4, -1], "or nobody"); g.crew = 5; h.put(0, 9); ok(h.teams[1][0] == -1, "nobody who has not joined"); g.crew = 11
	g.feature("crew").settle(0.0); var at: Array = Array(g.feature("crew").at); h.put_best(); g.feature("crew").settle(0.0); ok(Array(g.feature("crew").at) == at, "a job does not take them from their business"); h.choose(0); ok(h.teams[0] == [-1, -1, -1] and not -1 in h.teams[1], "each way keeps its own team"); h.choose(1); ok(not -1 in h.teams[1], "so you can compare")
	# the best team is the best
	for r in 40:
		g = grown(r % 9, r * 3.0); h = g.feature("heist"); g.crew = randi_range(3, 11); g.week_n = r % 12; for i in 11: for c in 5: if randf() < 0.3: g.feature("crew").hours[i][c] = randf() * 900.0
		var w: Dictionary = h.ways()[r % 3]; var best := h.hours(w, h.best_team(w), 6); ok(h.best_team(w).all(func(x: int) -> bool: return x >= 0 and x <= g.crew), "all of them are here")
		for i in 60: var t := range(g.crew + 1); t.shuffle(); ok(h.hours(w, t.slice(0, 3), 6) <= best + 1e-9, "no team beats the best")
	# what it is worth
	for done in [0, 1, 3, 8, 25]:
		g = grown(done, 7.0 * done + 5.0); h = g.feature("heist")
		for week_ in 6:
			g.week_n = week_; for stage in [5, 7, 9]:
				var most := 0.0; for w: Dictionary in h.ways(): most = maxf(most, h.hours(w, h.best_team(w), stage))
				var alone := h.hours_alone(stage); ok(most >= 2.0 and most <= 6.3, "a good plan after %d jobs, %d ready: %.2f hours" % [done, stage, most]); ok(alone > 0.7 and alone < most * 0.55, "the gang alone: %.2f of %.2f" % [alone, most])
	g = grown(4, 40.0); h = g.feature("heist"); var w0: Dictionary = h.ways()[2]; var full := h.best_team(w0); ok(h.hours(w0, full, 8) > h.hours(w0, full, 5), "more ready is more"); ok(h.hours(w0, full, 5) > h.hours(w0, [full[0], full[1], -1], 5), "an empty place costs"); ok(h.hours(w0, [-1, -1, -1], 1) == h.hours_alone(1) and h.hours_alone(1) > 0.8, "it never fails, and never pays less than doing nothing"); var was := h.hours(w0, full, 5); h.done = 0; ok(h.hours(w0, full, 5) != was, "and jobs done count")
	var easy: Dictionary = h.ways().filter(func(x: Dictionary) -> bool: return x.trait == "easy")[0]; var big: Dictionary = h.ways().filter(func(x: Dictionary) -> bool: return x.trait == "big")[0]; h.done = 6; ok(h.need(easy) < h.need(w0) and h.need(w0) < h.need(big), "easy, plain and hard"); ok(h.hours(big, h.best_team(big), 7) > h.hours(easy, h.best_team(easy), 7), "a strong gang takes the hard one"); g.feature("crew").reset(); ok(h.hours(big, [3, 5, 9], 7) < h.hours(easy, h.best_team(easy), 7), "a weak one does not")
	var mine := h.skill(0, 2); h.done += 5; ok(h.skill(0, 2) > mine, "you get better too"); ok(h.skill(-1, 0) == 0, "nobody knows nothing"); for x in 5: ok(h.skill(0, x) == h.skill(0, 0), "you know a bit of everything")
	# the forecast of how ready the gang will be: close, and never silly on the first day
	g = fresh(); h = g.feature("heist"); g.crew = 11; ok(h.grade() >= 3, "a new week is not hopeless: %d" % h.grade()); var guess := 0; for d in 14: g.skip += 43200.0; if g.now() > g.week_end: break
	g = fresh(); h = g.feature("heist"); g.crew = 11; while g.week_n < 5:
		g.skip += 43200.0; g.visit()
		if g.week_done() > 0.4 and g.week_done() < 0.6: guess = h.grade()
		if g.road.size() > 1 and g.week_done() < 0.1 and guess > 0: ok(absi(g.road[-1].stage - guess) <= 1, "guessed %d, was %d" % [guess, g.road[-1].stage]); guess = 0
	# Sunday: paid once
	g = grown(2, 20.0); h = g.feature("heist"); h.choose(0); h.put_best(); var team: Array = h.teams[0].duplicate(); var bank := g.rules.bank; var e := {n = g.week_n, stage = 7}; var due := h.hours(h.ways()[0], team, 7) * 3600.0 * g.rules.rate(); h.week(e); ok(near(g.rules.bank - bank, due), "paid what was promised"); ok(h.log_.size() == 1 and h.log_[0].planned and h.log_[0].who == team and near(h.log_[0].cash, due) and h.done == 3, "and written down"); ok(h.way == -1 and h.teams[0] == [-1, -1, -1] and not h.seen and h.mark("company"), "a new week, a new plan"); bank = g.rules.bank; h.week(e); ok(g.rules.bank == bank and h.log_.size() == 1, "not twice")
	# through the game's own clock, and saved between
	g = grown(1, 20.0); h = g.feature("heist"); g.save(); g = again(g); h = g.feature("heist"); h.choose(1); h.put_best(); ok(g.save(), "saved"); var before := g.rules.life; away(g, (g.week_end - g.now()) / 86400.0 + 0.01); ok(g.road.size() == 1 and h.log_.size() == 1 and h.log_[0].planned and h.paid == 0, "Sunday came once"); ok(g.save(), "saved after"); var g2 := again(g); var h2: Heist = g2.feature("heist"); g2.visit(); ok(h2.log_.size() == 1 and h2.paid == 0 and str(h2.to_dict()) == str(h.to_dict()) and h2.way == -1, "opening it again pays nothing more"); ok(g.rules.life > before, "life grows")
	# several Sundays away, closed: the plan counts for the first, the gang picks for the rest, each paid once; in one piece or in many
	for cut in [1, 9]:
		g = grown(1, 20.0); h = g.feature("heist"); h.choose(2); h.put_best(); g.save(); g = again(g); h = g.feature("heist"); ok(h.way == 2 and not -1 in h.teams[2], "the plan is there after loading"); for i in cut: away(g, 35.0 / cut)
		ok(g.road.size() == 5 and h.log_.size() == 5 and h.done == 6, "five Sundays, five jobs: %d, %d" % [g.road.size(), h.log_.size()]); ok(h.log_[0].planned and h.log_.slice(1).all(func(x: Dictionary) -> bool: return not x.planned), "one planned"); ok(range(5).all(func(i: int) -> bool: return int(h.log_[i].n) == i and h.log_[i].hours > 0.7 and h.log_[i].hours <= 6.3 and h.log_[i].cash > 0.0), "all paid"); ok(h.log_.slice(1).all(func(x: Dictionary) -> bool: return x.hours < h.log_[0].hours * 0.6 and x.who.all(func(y: int) -> bool: return y > 0)), "less without a plan, and you had no part in it")
		var sum := 0.0; for x: Dictionary in h.log_: sum += x.cash
		ok(sum < g.rules.life * 0.2, "never the main income: %.3f" % (sum / g.rules.life))
	# moving the hideout on Sunday costs nothing
	g = grown(1, 20.0); h = g.feature("heist"); h.choose(0); h.put_best(); g.rules.life = 1e12; h.passed(1.0, true); was = g.rules.rate(); ok(g.renew(1), "moved"); ok(near(h.held, was) and g.rules.rate() < was, "remembers what it made"); h.week({n = g.week_n, stage = 6}); ok(h.log_[0].cash >= was * 3600.0, "and pays by that"); ok(h.held == 0.0, "for this week only")
	# a way without people is no plan, but the gang takes your way
	g = grown(1, 20.0); h = g.feature("heist"); h.choose(1); h.week({n = 0, stage = 6}); ok(not h.log_[0].planned and h.log_[0].way == 1 and near(h.log_[0].hours, h.hours_alone(6) * 1.03 / 1.06), "your way, their people")
	# trust and practice
	for x: String in ["trust", "learn"]:
		g = grown(1, 20.0); h = g.feature("heist"); var o: Variant = g.feature("orders"); var c: Variant = g.feature("crew"); while not h.ways().any(func(y: Dictionary) -> bool: return y.trait == x): g.week_n += 1
		for i in 3: if h.ways()[i].trait == x: h.choose(i)
		h.put_best(); if h.teams[h.way][0] == 0: h.put(0, 11)
		var who: int = h.teams[h.way][0] - 1; var kind := int(h.ways()[h.way].jobs[0].kind); var had: float = c.hours[who][kind]; var trust: int = o.goodwill[g.week_n]; h.week({n = g.week_n, stage = 6}); ok((o.goodwill[g.week_n] == trust + 2) if x == "trust" else near(c.hours[who][kind], had + 12.0), "it gives what it says: " + x)
	# results are told, for you, for the gang and for nobody
	var m := g.members(); g = grown(1, 20.0); h = g.feature("heist")
	for t in 12:
		g.week_n = t; for way_ in 3: h.paid = -1; h.choose(way_); h.teams[way_] = [0, 3, -1]; h.week({n = t, stage = 6}); for j in 3: var s := h.went(h.log_[-1], j, m); ok(s.length() > 12 and not s.contains("%") and s.begins_with(["You ", str(m[3].name) + " ", ""][j]), "told: " + s)
	ok(h.line_of(h.ways()[0], [0, -1, -1], m).is_empty() and h.line_of(h.ways()[0], [0, 4, -1], m)[0] == m[4].name, "the one with a job speaks, never you"); for i in 100: h.week({n = 100 + i, stage = 6})
	ok(h.log_.size() == Heist.KEEP, "the notes do not grow for ever")
	# other weeks, other targets, strange ones
	g.week_n = 40; ok(h.ways().size() == 3, "the second journey"); g.content.weeks[4].silhouette = "castle"; ok(h.ways(4) == h.data.ways.train, "an unknown target is a train")
	# without the other features
	g = grown(1, 20.0); g.features = g.features.filter(func(f: Feature) -> bool: return f.id() == "heist"); h = g.feature("heist"); for w in 3: h.choose(w); h.put_best(); h.paid = -1; h.week({n = 0, stage = 5})
	ok(h.log_.size() == 3, "works alone")
	# saves: as it was, old ones, another week's plan, nonsense
	g = grown(4, 20.0); h = g.feature("heist"); h.week({n = 0, stage = 6}); g.week_n = 1; h.choose(1); h.put(0, 0); h.put(2, 8); h.seen = true; h.held = 12.5; g.save(); g2 = again(g); h2 = g2.feature("heist"); ok(same(h2.to_dict(), h.to_dict()), "comes back as it was"); ok(h2.teams[1] == [0, -1, 8] and typeof(h2.teams[1][0]) == TYPE_INT and not h2.mark("company"), "also the people")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path)); var old := d.duplicate(true); old.play.erase("heist"); write(g, old); g2 = again(g); h2 = g2.feature("heist"); h2.passed(1.0, true); ok(h2.ready() and h2.mark("company") and h2.done == 0 and h2.way == -1, "a save from before starts at the beginning"); old = d.duplicate(true); old.erase("play"); write(g, old); g2 = again(g); g2.visit(); ok(g2.feature("heist").ready(), "an older one too")
	old = d.duplicate(true); old.play.heist.week = 0; write(g, old); h2 = again(g).feature("heist"); ok(h2.way == -1 and h2.done == h.done and h2.log_.size() == 1, "another week's plan is not used")
	old = d.duplicate(true); old.play.heist.paid = 1e9; write(g, old); g2 = again(g); h2 = g2.feature("heist"); ok(h2.paid == 0, "a wrong note about pay does not stop it"); h2.week({n = 1, stage = 5}); ok(h2.log_.size() == 2, "it still pays")
	for junk: Variant in [7, "x", [], null, {way = "a", teams = 3, log = {}, done = [], paid = "no", held = {}, opened = 3, seen = "yes", week = []}, {opened = true, week = 1, way = 99, teams = [[1, 1, 1], [99, -4, 2.5], "x", [1], [2]], done = -5, held = -1e300, paid = -99}, {opened = true, week = 1, way = 1, teams = [[], [0, 0, "0"], [null, {}, []]], done = 1e300, held = 1e308, log = [1, {}, {n = "x", fit = [9, -1, "z"], way = 7, who = [44, 1, 1], hours = 1e9, cash = -4}, {fit = [1]}]}, {opened = true, week = 1, way = 1e300, teams = [[1e300, -1e300, 3]], log = [{n = 1e300, fit = [1e300, 0, 0], who = 5, hours = "a", cash = "b"}]}]:
		var x := d.duplicate(true); x.play.heist = junk; write(g, x); g2 = again(g); h2 = g2.feature("heist"); h2.passed(1.0, true); ok(h2.teams.size() == 3 and h2.way >= -1 and h2.way < 3 and h2.done >= 0 and h2.held >= 0.0 and h2.ready(), "damaged plans do no harm: %s" % [junk])
		for t: Array in h2.teams: ok(t.size() == 3 and t.all(func(y: Variant) -> bool: return y is int and y >= -1 and y <= 11 and (y < 0 or t.count(y) == 1)), "three places, one job each: %s" % [t])
		for q: Dictionary in h2.log_: for j in 3: ok(h2.went(q, j, m).length() > 5, "told")
		h2.grade(); h2.put_best(); away(g2, 15.0); ok(h2.log_.size() >= 2 and is_finite(g2.rules.life) and h2.log_[-1].cash >= 0.0, "and the weeks go on"); g2.save(); var h3: Heist = again(g2).feature("heist"); ok(str(h3.to_dict()) == str(h2.to_dict()), "and it can be saved")
	old = d.duplicate(true); old.crew = 2; write(g, old); g2 = again(g); h2 = g2.feature("heist"); ok(not h2.ready() and h2.teams[1] == [0, -1, -1], "people who are not here are taken off"); away(g2, 15.0); ok(g2.road.size() >= 2, "and nothing breaks"); g2.reset(); ok(h2.done == 0 and h2.log_.is_empty() and not h2.opened and h2.paid == -1, "a new character starts clean")
	for f in [g.path, g.path + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
