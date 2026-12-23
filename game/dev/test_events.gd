extends SceneTree
## godot --headless --path . --script res://dev/test_events.gd     What comes by in the yard: when, what it pays, saving, time away.
var bad := 0; var n := 0
var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
func ok(b: bool, what: String) -> void:
	n += 1
	if not b: bad += 1; print("FAIL ", what)
func near(a: float, b: float) -> bool: return absf(a - b) <= 1e-6 * maxf(1.0, absf(b))
func fresh() -> Game:
	for f in ["user://test_events.json", "user://test_events.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var g := Game.new(c); g.path = "user://test_events.json"; g.start(); return g
func yard() -> Game:
	var g := fresh(); g.crew = 11; g.rules.best = 5; g.rules.bank = 1e9; ev(g).open = 4000.0
	for i in 6: g.rules.lv[i] = 20
	return g
func ev(g: Game) -> Events: return g.feature("events")
func again(g: Game) -> Game: g.save(); var o := Game.new(c); o.path = g.path; o.load_save(); return o
func write(g: Game, play: Variant) -> Game:
	g.save(); var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path))
	if play == null: d.erase("play")
	else: d.play = play
	var f := FileAccess.open(g.path, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close(); var o := Game.new(c); o.path = g.path; ok(o.load_save(), "loads with %s" % str(play).left(60)); return o
func _init() -> void:
	seed(7); var g := fresh(); var e := ev(g); ok(e != null, "it is there")
	# when
	var first := -1.0; var came := []; var kinds := {}; g.crew = 5; var longest := 0.0; var gone := 0.0
	for i in 6 * 3600:
		var s := e.serial; e.passed(1.0, true)
		if e.serial != s: came.append(i + 1); kinds[e.now.kind] = 1; if first < 0: first = i + 1; ok(e.now.kind == "cart", "the first is the cart")
		longest = maxf(longest, 0.0 if e.now.is_empty() else e.num.patience - e.now.left)
	ok(first >= 600.0 and first < 700.0, "first after ten minutes: %d s" % first); ok(longest >= 120.0, "they wait two minutes (%d)" % longest); ok(g.rules.bank == 0.0 and g.rules.life == 0.0, "nobody pays or takes anything if you leave them alone")
	for i in came.size() - 1: ok(came[i + 1] - came[i] >= 400, "minutes between two")
	ok(came.size() > 6 and came[7] - came[6] > 800, "fewer in a long sitting"); ok(kinds.size() == 7 and not kinds.has("loan"), "all kinds come, but nobody borrows from an empty yard: %s" % [kinds.keys()])
	# nobody new during a raid or while the crew speaks
	e.now = {}; e.next = 1.0; e.hold = true; var s0 := e.serial; for i in 100: e.passed(1.0, true)
	ok(e.serial == s0 and e.next == 0.0, "nothing comes during a raid"); e.hold = false; e.passed(1.0, true); ok(e.serial == s0 + 1, "but right after"); e.quiet = true; var left: float = e.now.left; for i in 300: e.passed(1.0, true)
	ok(e.now.left == left, "it waits while somebody of the crew has something to say"); e.quiet = false; for i in 300: e.passed(1.0, false)
	ok(e.now.left == left, "and while nobody is here")
	g.settings.strip = true; e.now = {}; e.next = 0.0; s0 = e.serial; e.passed(5.0, true); ok(e.serial == s0, "none in the strip")
	# every kind, every choice: what is promised is what is paid
	for early in [false, true]:
		for k: String in e.data.kinds:
			for choice in 2:
				g = yard(); e = ev(g); if early: e.open = 700.0
				e._come(k); ok(e.hint().length() > 20 and e.title() != "" and not e.hint().contains("%"[0] + "s"), "%s has its words: %s" % [k, e.hint()])
				if e.asks(): for o: Array in e.options(): ok(o[0] != "" and not str(o[1]).contains("%s") and o[2], "%s" % [o])
				var r := g.rules.rate(); var b := g.rules.bank; var worth := g.rules.earn(0.0); var got := e.take(choice); ok(not got.is_empty() and e.now.is_empty(), k + " is taken"); ok(e.take(choice).is_empty(), k + " only once"); ok(g.rules.rate() == r, k + " leaves the yard's own rate alone")
				var paid := g.rules.bank - b; ok(paid >= -e.cost() - 0.01, "%s never costs more than it says" % k); for i in 700: e.passed(1.0, true); if not e.now.is_empty(): e.now = {}
				var all := g.rules.bank - b + e.kept * r; ok(all >= 14.0 * r and all <= 155.0 * r + worth, "%s, choice %d pays %.0f s of the yard" % [k, choice, all / r])
	# nothing to lend: the choice is closed, the other one stays
	g = yard(); e = ev(g); e._come("loan"); g.rules.bank = 0.0; ok(not e.options()[0][2] and e.take(0).is_empty() and g.rules.bank == 0.0 and not e.now.is_empty(), "you can't lend what you don't have"); ok(not e.take(1).is_empty(), "but you can sell")
	# a boost pays the same however time is cut, and never longer than it lasts
	var sums := []
	for slice: float in [0.5, 7.0, 36000.0]:
		g = yard(); e = ev(g); e.boost = {kind = "soup", k = -1, gain = 0.5, left = 160.0}; var b := g.rules.bank; var t := 0.0; while t < 36000.0 and (slice > 60.0 or t < 200.0): e._pay(slice); t += slice
		sums.append((g.rules.bank - b) / g.rules.rate()); ok(e.boost.is_empty(), "a boost ends")
	for x: float in sums: ok(near(x, 80.0), "a boost is worth %f" % x)
	# saving, and saves that are old or broken
	g = yard(); e = ev(g); e._come("hand"); e.now.left = 77.0; e.boost = {kind = "grinder", k = 3, gain = 1.0, left = 55.0}; e.owed = {amount = 1234.5, seconds = 135.0, left = 99.0}; e.kept = 150.0; e.away = 500.0; var o := again(g); var f := ev(o)
	ok(f.now.kind == "hand" and f.now.who == e.now.who and near(f.now.left, 77.0) and f.boost.k == 3 and near(f.boost.left, 55.0) and near(f.owed.amount, 1234.5) and f.kept == 150.0 and near(f.open, e.open) and f.next == e.next and f.bag == e.bag and f.count == e.count, "all of it is saved"); ok(JSON.stringify(f.to_dict()) == JSON.stringify(ev(again(o)).to_dict()), "and again")
	for play: Variant in [null, {}, 5, {events = 3}, {events = []}, {events = {}}]: f = ev(write(yard(), play)); ok(f.now.is_empty() and f.open == 0.0 and f.next == 600.0, "without a past it begins at the beginning")
	for q: Dictionary in [{now = {kind = "dragon"}}, {now = {kind = "hand", who = 99}}, {now = "x", boost = 4, owed = [], bag = {a = 1}}, {boost = {kind = "soup", gain = 1e30, left = 1e30}}, {boost = {kind = "grinder", k = -8}}, {owed = {amount = -5}}, {open = "a", next = -1e9, away = 1e30, kept = 1e30, count = -4}, {next = 1e30}, {now = {kind = "cart", left = 1e30, back = "yes"}}, {bag = ["cart", "cart", 3, "x"]}]:
		o = write(yard(), {events = q}); f = ev(o); var b := o.rules.bank; f.passed(1.0, true); if not f.now.is_empty(): f.hint(); f.take(0)
		f.running(); f.passed(90000.0, false); f.take(0); ok(is_finite(o.rules.bank) and o.rules.bank >= b and o.rules.bank - b <= 2000.0 * o.rules.rate(), "damaged: %s" % str(q)); ok(f.next <= 1500.0 and f.bag.size() < 9, "it goes on")
	g = yard(); e = ev(g); e.boost = {kind = "soup", k = -1, gain = 0.5, left = 100.0}; e.kept = 90.0; g.begin(g.me); ok(e.boost.is_empty() and e.kept == 0.0 and e.open == 0.0 and e.now.is_empty(), "a new character starts without any")
	for x in DirAccess.get_files_at("user://"): if x.begins_with("test_events_before_"): DirAccess.remove_absolute("user://" + x)
	# time away, through the whole game
	for h: float in [0.5, 1.0, 24.0, 35 * 24.0]:
		g = yard(); e = ev(g); e.next = 300.0; g.touch(); g.skip += h * 3600.0 + 5.0; var rate := g.rules.rate(); g.visit(); e = ev(g); s0 = e.serial
		if h < 1.0: ok(e.now.is_empty(), "half an hour out: nothing special"); continue
		ok(e.now.get("back", false) and e.now.kind == "cart", "%d h out: one cart waits" % h); var want: float = 80.0 + minf(h, 12.0) * 60.0; var b := g.rules.bank; e.take(); var got := (g.rules.bank - b) / g.rules.rate(); ok(absf(got - want) < 2.0, "worth %d s, got %d" % [want, got]); ok(e.away == 0.0 and e.next >= 240.0, "then a pause"); ok(g.rules.rate() >= rate, "nothing is lost"); g.visit(); ok(e.now.is_empty(), "only one")
	g = yard(); e = ev(g); e.kept = 150.0; g.touch(); g.skip += 7200.0; g.visit(); for i in 200: e.passed(1.0, true)
	ok(e.now.is_empty() and e.kept == 150.0 and e.away > 7000.0, "a cart you did not want keeps its load for next time"); g.skip += 7200.0; g.visit(); var b2 := g.rules.bank; e.take(); ok((g.rules.bank - b2) / g.rules.rate() > 80.0 + 150.0 + 230.0, "and brings it all")
	g = fresh(); e = ev(g); g.skip += 86400.0; g.visit(); ok(e.now.is_empty(), "nothing before the first ten minutes, not even after a night")
	g = yard(); e = ev(g); e._come("trader"); g.touch(); g.skip += 90000.0; g.visit(); ok(e.now.kind == "cart" and e.now.back, "the cart takes the place of whoever stood there")
	# open but nobody there
	g = yard(); e = ev(g); s0 = e.serial; for i in 3 * 3600: e.passed(1.0, i < 300)
	ok(e.serial - s0 <= 2 and e.now.get("back", false), "left open for three hours: one cart, not twenty (%d)" % (e.serial - s0))
	# rebuilding
	g = yard(); e = ev(g); g.rules.life = 1e12; e.owed = {amount = 135.0 * g.rules.rate(), seconds = 135.0, left = 100.0}; e.boost = {kind = "grinder", k = 5, gain = 1.0, left = 60.0}; (g.feature("raid") as Raid).stars.assign([3, 1]); g.week_n = 2; ok(g.prestige(), "rebuilt"); ok(e.owed.amount <= 135.0 * g.rules.rate() + 0.01 and g.rules.lv[e.boost.k] > 0, "what is owed shrinks with the yard"); var b3 := g.rules.bank; e.passed(50.0, true); ok(g.rules.bank >= b3, "and still pays")
	# quick and slow hands
	var ends := []
	for wait: float in [0.0, 100.0]:
		seed(3); g = yard(); e = ev(g); g.rules.bank = 1e7; var b := g.rules.bank
		for i in 12 * 3600: e.passed(1.0, true); g.rules.earn(1.0); if not e.now.is_empty() and e.now.left <= e.num.patience - wait: for q in 20: e.take(0)
		ends.append(g.rules.bank - b)
	ok(absf(ends[0] / ends[1] - 1.0) < 0.03, "taking them at once or late: %.3f" % (ends[0] / ends[1])); ok(ends[0] / (12 * 3600.0 * g.rules.rate()) < 1.2, "at most a fifth more: %.3f" % (ends[0] / (12 * 3600.0 * g.rules.rate())))
	for choice in 2:        # the richest it gets: only the first six of a day, one after another
		seed(5); g = yard(); e = ev(g); g.rules.bank = 1e8; var b := g.rules.bank; var cost := 0.0
		for i in 40 * 3600:
			e.count = 0; e.passed(1.0, true)
			if not e.now.is_empty(): cost += e.cost() if e.now.kind == "loan" and choice == 0 else 0.0; e.take(choice); e.kept = minf(e.kept, 150.0)
		var more := (g.rules.bank - b) / (40 * 3600.0 * g.rules.rate()); ok(more < 0.2 and more > 0.1, "at the normal pace, choice %d: %.3f" % [choice, more]); if "--say" in OS.get_cmdline_user_args(): print("normal pace, choice %d: +%.1f%%" % [choice, more * 100])
	print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
