extends SceneTree
## The town events: godot --headless --path . --script res://dev/test_festival.gd
var n := 0; var bad := 0
func ok(c: bool, what: String) -> void:
	n += 1; if not c: bad += 1; print("FAIL ", what)
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
## A town whose clock stands `into` seconds after the start of half week s.
func town(s: int, into := 3600.0, old := true) -> Game:
	var g := Game.new(data); g.path = "user://test_festival.json"; g.reset(); g.made = true; g.skip = 0.0; g.skip = Festival.start_of(s) + into - g.now(); g.last_seen = g.now(); g.last_touch = g.last_seen; g.started = g.now()
	for k in 14: g.rules.lv[k] = 20
	g.rules.best = 13; if old: g.road.append({n = 0, star = 1, cash = 1.0, bags = 0, at = g.now(), first = true, part = 1.0, drops = []})
	(g.feature("festival") as Festival).passed(0.0, true); g.boosts(); return g
func f(g: Game) -> Festival: return g.feature("festival")
func go(g: Game, s: float) -> void: g.skip += s; g.visit()
func slot(id: String) -> int:
	for s in range(5800, 5808): if Festival.event_of(s).id == id: return s
	return -1

func _init() -> void:
	# the calendar
	var monday := Time.get_unix_time_from_datetime_string("2026-12-28T00:00:00"); var s := Festival.slot_of(monday)
	ok(Festival.slot_of(monday - 1.0) == s - 1 and Festival.start_of(s) == monday, "an event starts on Monday, 0:00 UTC"); ok(Festival.start_of(s + 1) == Time.get_unix_time_from_datetime_string("2027-01-01T00:00:00") and Festival.slot_of(Festival.start_of(s + 1) - 1.0) == s, "and the next on Friday"); ok(Festival.start_of(s + 2) == monday + 7 * 86400.0, "two a week")
	for a in range(s, s + 40, 8): var ids := range(a, a + 8).map(func(x: int) -> String: return Festival.event_of(x).id); ok(Festival.data.events.all(func(e: Dictionary) -> bool: return e.id in ids), "all eight in four weeks: %s" % [ids])
	for a in range(s, s + 40): ok(Festival.event_of(a).id != Festival.event_of(a + 1).id, "never the same twice in a row")
	ok(range(s, s + 8).all(func(x: int) -> bool: return (Festival.start_of(x) < Festival.start_of(x + 1))) and Festival.slot_of(-1.0e9) < 0 and not Festival.event_of(Festival.slot_of(-1.0e9)).is_empty(), "any date has one")
	# the events: clear, only ever better, and every business has its turn
	var had := {}; var names := {}
	for e: Dictionary in Festival.data.events:
		names[e.id] = 1; ok(e.goals.size() == 3 and e.has("keep") and e.colours.size() == 3, e.id + " is complete"); for k: float in e.stations: had[int(k)] = 1
		ok(["rate", "clicks", "quests", "materials"].all(func(x: String) -> bool: return float(e.get(x, 1.0)) >= 1.0) and ["price", "training"].all(func(x: String) -> bool: return float(e.get(x, 1.0)) <= 1.0), e.id + " makes nothing worse"); ok(["rate", "clicks", "quests", "materials", "price", "training"].filter(func(x: String) -> bool: return e.has(x)).size() == 1, e.id + " has one rule")
		for w: String in ["price", "training"]: if e.has(w): var off := "%d%%" % roundi((1.0 - float(e[w])) * 100.0); ok(str(e.short).contains(off) and str(e.says).contains(off) and e.badge == "-" + off, e.id + " says what it does: " + off)
		var g := town(slot(e.id)); var x := f(g); ok(x.on.id == e.id, e.id + " is on"); for i in 3: ok(x.says(i) != "" and not x.says(i).contains("%"), "a goal in words: " + x.says(i))
		ok(LogArt.new().has_method("_fest_" + str(e.id)), "its keepsake has a picture"); g.let_go()
	ok(names.size() == 8 and had.size() >= 15, "most businesses have their event: %d" % had.size())
	# what each does
	var plain := town(slot("hunt")); var g := town(slot("harvest"))
	for k in 14: ok(is_equal_approx(g.rules.station_rate(k), plain.rules.station_rate(k) * (2.0 if k in [1, 2, 3, 8, 11] else 1.0)), "harvest: business %d" % k)
	ok(f(g).badge("business", "s1") == "×2" and f(g).badge("business", "s4") == "" and f(g).badge("gear", "guns") == "", "and those are marked")
	g = town(slot("build")); ok(is_equal_approx(g.rules.price(5), plain.rules.price(5) * 0.8) and is_equal_approx(g.rules.price(10), plain.rules.price(10)) and f(g).badge("business", "s4") == "-20%", "builders: the first ten cost less"); g = town(slot("fair")); ok(is_equal_approx(g.rules.shift_factor, plain.rules.shift_factor * 1.5), "quests pay half as much again"); g = town(slot("training")); var raid: Raid = g.feature("raid"); var other: Raid = plain.feature("raid")
	ok(is_equal_approx(raid.cost(0), other.cost(0) * 0.7) and is_equal_approx(raid.cost(1, 15), other.cost(1, 15) * 0.7) and f(g).badge("gear", "guns") != "", "training costs less"); g = town(slot("treasure")); ok(is_equal_approx(g.click_worth(), plain.click_worth() * 2.0), "clicks pay double"); ok(f(plain).material_factor() == 2.0 and f(g).material_factor() == 1.0, "quests bring twice the materials")
	# only for whoever knows the town
	g = town(slot("harvest"), 3600.0, false); ok(f(g).on.is_empty() and f(g).rate_factor(1) == 1.0 and f(g).left() > 0.0, "nothing before the first raid"); var was := g.rules.rate(); g.road.append({n = 0, star = 1, cash = 1.0, bags = 0, at = g.now(), first = true, part = 1.0, drops = []}); var said := [0]; f(g).began.connect(func() -> void: said[0] += 1); go(g, 1.0); ok(not f(g).on.is_empty() and g.rules.rate() > was and said[0] == 1, "then it begins by itself, and says so once"); go(g, 5.0); ok(said[0] == 1, "only once")
	# time away: each hour as its own event says, also over the change
	var h := town(slot("harvest"), 4 * 86400.0 - 7200.0 if slot("harvest") % 2 == 0 else 3 * 86400.0 - 7200.0); h.rules.bank = 0.0; var fast := h.rules.rate(); var id_: String = f(h).next().id; go(h, 3 * 3600.0); var slow := h.rules.rate(); ok(f(h).on.id == id_ and slow < fast, "the event changes while you are away"); ok(absf(h.rules.bank / (fast * 7200.0 + slow * 3600.0) - 1.0) < 0.02, "and each hour counts as it was: %f" % (h.rules.bank / (fast * 7200.0 + slow * 3600.0)))
	# the goals
	g = town(slot("harvest")); var x := f(g); g.rules.bank = 1e30; ok(x.collect(0) == 0.0, "nothing to collect yet"); g.buy(4, 1); ok(x.done[0] == 0, "another business does not count"); g.buy(1, 3); g.buy(2, 9); ok(x.done[0] == 5 and x.ready(0), "levels of its businesses do"); var b := g.rules.life; var gold := x.gold(); ok(is_equal_approx(gold, g.rules.rate() * 600.0) and is_equal_approx(x.collect(0), gold) and g.rules.life > b and x.collect(0) == 0.0, "ten minutes of income, once")
	g.clicks += 200; x.passed(0.0, true); ok(x.ready(2), "clicks count"); x.shifts(10); ok(x.waiting() == 2, "and quests"); x.collect_all(); ok(x.kept.has("harvest") and x.waiting() == 0, "all three give the keepsake")
	var log_: Collection = g.feature("collection"); log_.look(); ok(log_.have.has("fest:harvest") and log_.count(log_.page("festival")) == 1, "and it is in the log")
	for q: Dictionary in Festival.data.events: x.kept[q.id] = true
	log_.look(); was = log_.shift_factor(); ok(log_.ready("festival") and log_.collect("festival") and is_equal_approx(log_.shift_factor(), was + 0.05), "the whole set makes quests pay 5% more")
	# not collected in time: paid all the same
	g = town(slot("mining")); x = f(g); x.shifts(10); var got := [0.0]; x.paid.connect(func(y: float) -> void: got[0] += y); go(g, 5 * 86400.0); ok(got[0] > 0.0 and x.done == [0, 0, 0] and x.took == [false, false, false], "what was done is paid when it ends")
	# the clock put back and forward again
	g = town(slot("fair"), 7200.0); x = f(g); for i in 3: x._count(x.on.goals[i][0], 999)
	x.collect_all(); go(g, -5400.0); ok(x.took == [true, true, true] and x.waiting() == 0, "a little back: still collected"); go(g, -4 * 86400.0); ok(x.took == [true, true, true] and x.collect_all() == 0.0, "days back: still collected"); go(g, 4 * 86400.0 + 5400.0); var life := g.rules.life; x.collect_all(); ok(g.rules.life == life, "and forward again pays nothing by itself")
	var bare := town(slot("fair")); bare.features.erase(f(bare)); var ms := Time.get_ticks_msec(); go(bare, 9.0e9); var without := Time.get_ticks_msec() - ms; ms = Time.get_ticks_msec(); go(g, 9.0e9); ms = Time.get_ticks_msec() - ms; ok(ms < without * 2 + 1000 and not x.on.is_empty(), "a clock wrong by centuries does not hang: %d ms, without events %d" % [ms, without]); print("centuries: %d ms, without events %d" % [ms, without])
	# saves
	g = town(slot("trade")); x = f(g); x.shifts(4); x.kept.hunt = true; ok(g.save(), "saved"); var again := Game.new(data); again.path = g.path; ok(again.load_save() and f(again).done == x.done and f(again).kept.has("hunt") and f(again).on.id == "trade" and is_equal_approx(again.rules.rate(), g.rules.rate()), "and loaded the same")
	for d: Variant in [{}, {slot = "x", done = 5, took = {}, kept = 3}, {slot = -9e99, done = [NAN, "a", -5, 4, 5], took = [1, 2], kept = [1, "no", "fair"]}, {slot = 1e300, done = [1e300]}]: var y := f(town(slot("fair"))); y.from_dict(d); y.passed(1.0, true); ok(y.done.size() == 3 and y.took.size() == 3 and not y.on.is_empty() and y.done.all(func(v: int) -> bool: return v >= 0) and y.kept.size() <= 1, "damaged: %s" % [d])
	print("RESULT %d checks, %d failed" % [n, bad]); quit(mini(bad, 1))
