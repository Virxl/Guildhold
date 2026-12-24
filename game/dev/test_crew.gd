extends SceneTree
## What the people of 0.6 and before had learned stays: income of each business and points for raids. Compared with how 0.6 worked it out.
var n := 0; var bad := 0
var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
func ok(b: bool, what: String) -> void:
	n += 1
	if not b: bad += 1; print("FAIL ", what)
func near(a: float, b: float) -> bool: return absf(a - b) <= 1e-9 * maxf(1.0, absf(b))
func fresh() -> Game:
	for f in ["user://test_crew.json", "user://test_crew.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var g := Game.new(c); g.path = "user://test_crew.json"; g.reset(); g.made = true; for k in 12: g.rules.lv[k] = 40 - k
	g.rules.best = 11; g.boosts(); return g
func with(g: Game, change: Callable) -> Game:
	g.save(); var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path)); change.call(d); var f := FileAccess.open(g.path, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close()
	var o := Game.new(c); o.path = g.path; ok(o.load_save(), "loads"); return o
func _init() -> void:
	var g := fresh(); var crew: Crew = g.feature("crew"); ok(not crew.any() and crew.to_dict().is_empty() and range(20).all(func(k: int) -> bool: return crew.rate_factor(k) == 1.0) and range(3).all(func(b: int) -> bool: return crew.points[b] == 0), "a new game has nothing of it")
	seed(5); var hours := []; for i in 11: hours.append(range(5).map(func(_k: int) -> float: return randf_range(0.0, 400.0)))
	var at := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10]; var plain := g.rules.rate()
	var o := with(g, func(d: Dictionary) -> void: d.crew = 7; d.play.crew = {hours = hours, at = at, opened = true}); var q: Crew = o.feature("crew")
	for k in 20:
		var want := 1.0 + 0.02 * (1 + int(floorf(1.2 * sqrt(float(hours[k][Crew.KIND[k]]))))) if k < 7 else 1.0; ok(near(q.rate_factor(k), want), "business %d keeps its bonus: %f, %f" % [k, q.rate_factor(k), want])
	var sums := [0, 0, 0]
	for i in 7: sums[Crew.ROLES[i]] += 1 + int(int(1 + floorf(1.2 * sqrt(hours[i].reduce(func(a: float, x: float) -> float: return a + x)))) / 4)
	ok(q.points == Array(sums, TYPE_INT, "", null) and (o.feature("raid") as Raid).past(0) == sums[0], "raids keep the points %s" % [sums]); ok(o.rules.rate() > plain * 1.1, "the income is still there"); ok("grown" in o.met and o.quests_open() and o.feature("guild").open(), "nothing that was open closes")
	o.save(); var p := Game.new(c); p.path = o.path; p.load_save(); ok((p.feature("crew") as Crew).points == q.points and near(p.rules.rate(), o.rules.rate()), "and it stays from then on")
	for x: Variant in [{}, 5, {hours = 3}, {hours = [[1e99, "a", null, INF], 4], at = "x", opened = true}, {factor = [1e99, -5, "a"], points = ["x", -9, 1e30]}]:
		o = with(fresh(), func(d: Dictionary) -> void: d.crew = 99; d.play.crew = x); ok(is_finite(o.rules.rate()) and o.rules.rate() > 0.0 and range(3).all(func(b: int) -> bool: return (o.feature("raid") as Raid).past(b) >= 0), "damaged: %s" % str(x))
	print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
