extends SceneTree
## The six features in one game: godot --headless --path . --script res://dev/test_together.gd
var n := 0; var bad := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func near(a: float, b: float) -> bool: return absf(a - b) <= maxf(absf(a), absf(b)) * 1e-9 + 1e-9
func _init() -> void:
	seed(2); var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json")); var g := Game.new(data); g.path = "user://together_test.json"; g.reset(); ok(g.features.size() == 6, "all six are here")
	g.crew = 11; g.skip += 7200; g.touch(); g.rules.renewals = 70; g.rules.insight = 100000
	for k in 16: g.rules.lv[k] = 130 - k * 5
	g.rules.best = 15; g.rules._dirty = true; g.rules.bank = 1e30; g.rules.life = 1e34; var cr: Crew_ = Crew_.new(g); var im: Improve = g.feature("improve"); var p: Perks = g.feature("perks"); var ev: Events = g.feature("events"); var od: Feature = g.feature("orders")
	g.touch(); cr.f.all_best()
	# no choice may lower what the yard makes
	for k in Rules.STATIONS:
		while im.waiting(k) >= 0: var was := g.rules.rate(); var t := im.waiting(k); im.choose(k, t, (k + t) % 2); ok(g.rules.rate() >= was * (1 - 1e-9), "an improvement lowers the yard, station %d" % k)
	for q: Dictionary in p.data.perks:
		while p.can_buy(q): var was := g.rules.rate(); p.learn(q.id); ok(g.rules.rate() >= was * (1 - 1e-9), "a perk lowers the yard: " + q.id)
	# two plans at once
	p.levels.second = 1; ok(g.rules.can_renew(), "ready"); p.second = 2; ok(g.renew(3) and g.rules.plan == 3 and g.rules.plan2 == 2, "two plans"); ok(g.rules.lv[0] >= 1 and im.count() >= 0, "rebuilt")
	for i in 60: g.rules.bank += g.rules.rate() * 900; var q := g.rules.best_buy(); g.buy(q.k, q.n)
	cr.f.settle(0.0); var bare: PackedFloat64Array = cr.f._bare(); ok(near(cr.f._income(bare, cr.f.at), g.rules.rate()), "the crew know what two plans make"); var plan: Dictionary = od._plan(1.0); ok(plan.rate >= g.rules.rate() * 0.999, "orders know what two plans make")
	# everything survives saving
	ev._come("trader"); ev.take(1); g.skip += 5; g.touch(); ok(g.save(), "saved"); var rate := g.rules.rate(); var h := Game.new(data); h.path = g.path; ok(h.load_save(), "loaded"); h.skip = g.skip
	ok(near(h.rules.rate(), rate), "the same yard after loading: %f %f" % [h.rules.rate(), rate]); ok(h.rules.plan2 == 2, "the second plan is kept"); ok(str(h.feature("improve").picks) == str(im.picks), "the improvements are kept"); ok(h.feature("crew").at == cr.f.at, "the crew stay at their work"); ok(str(h.feature("perks").levels) == str(p.levels), "the perks are kept: %s %s" % [h.feature("perks").levels, p.levels]); ok(not h.feature("events").boost.is_empty(), "the trader's whetstones are kept: %s" % ev.boost)
	# a long time away, in one piece or in two, whatever is on
	for hours: float in [1.0, 24.0, 24.0 * 35]:
		var life := h.rules.life; h.skip += hours * 3600; h.touch(); ok(is_finite(h.rules.life) and h.rules.life > life, "%d hours away" % int(hours))
	# another yard starts clean
	h.reset(); ok(h.rules.plan2 == 0 and near(h.rules.shift_factor, 1.0) and h.rules.full_hours == Rules.FULL_HOURS, "a new character has nothing of the old one"); for k in Rules.STATIONS: ok(near(h.rules._boost[k], 1.0) and near(h.rules._cheaper[k], 1.0), "station %d starts plain" % k)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.path)); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
class Crew_:
	var f: Variant
	func _init(g: Game) -> void: f = g.feature("crew")
