extends SceneTree
## godot --headless --path . --script res://dev/test_clicks.gd     The crowbar and lucky clicks: prices, counts, jumps, luck, saving, moving, old saves and the first steps.
var bad := 0; var n := 0
var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
const P := "user://test_clicks.json"
const OLD_UNIT: Array[float] = [0.5, 0.75, 1.25, 2.5, 5.0, 30.0, 1500.0]        # version 0.3, before the first move
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func clean() -> void: for f in [P, P + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
func fresh() -> Game: clean(); var g := Game.new(content); g.path = P; g.start(); return g
func load_() -> Game: var g := Game.new(content); g.path = P; g.start(); return g
func of(g: Game) -> Clicks: return g.feature("clicks") as Clicks
func edit(change: Callable) -> Game:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(P)); change.call(d); var f := FileAccess.open(P, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close(); return load_()
func near(a: float, b: float, by := 1e-6) -> bool: return a == b or absf(a / b - 1.0) < by
## What a yard of version 0.3 made, worked out from its own rules.
func old_rate(lv: Array, moved: bool) -> float:
	var sum := 0.0
	for k in lv.size(): sum += (0.5 * pow(9.0, k) if moved or k >= OLD_UNIT.size() else OLD_UNIT[k]) * lv[k] * pow(2.0, int(lv[k]) / 25)
	return sum
func _init() -> void:
	prices(); worth(); luck(); limit(); saving(); older(); moving(); steps(); goals(); clean()
	print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)


func prices() -> void:
	var g := fresh(); var c := of(g)
	ok(c.list() == (["crowbar", "luck"] as Array[String]) and c.name_("crowbar") == "Lockpick" and c.name_("luck") == "Lucky clicks" and c.line("luck") != "", "two upgrades")
	ok(c.level("crowbar") == 0 and c.level("luck") == 0 and c.hold_rate() == 5.0, "both start at nothing"); ok(c.open("crowbar") and not c.open("luck"), "luck comes later")
	ok(c.price("crowbar") >= 10.0 and c.price("crowbar") <= 15.0, "ten to fifteen clicks for the first level: %f" % c.price("crowbar")); ok(c.price("crowbar", 0) == 0.0 and c.price("crowbar", -3) == 0.0, "nothing costs nothing")
	# many at once cost what they cost one by one, wherever you are
	for id_: String in c.list():
		for from: int in [0, 1, 4, 7, 23, 60]:
			c.levels[id_] = from
			for many: int in [1, 2, 3, 5, 9]:
				var sum := 0.0
				for i in many: c.levels[id_] = from + i; sum += c.price(id_)
				c.levels[id_] = from; ok(near(c.price(id_, many), sum), "%s from %d, %d at once: %f and %f" % [id_, from, many, c.price(id_, many), sum])
	# the button: as many as you can pay for, up to the next jump
	for from: int in [0, 1, 3, 5, 8, 14]:
		c.levels.crowbar = from; var most := c.next_jump("crowbar") - from; ok(most in range(1, 6) and (from + most) % 5 == 0, "the next jump from %d" % from)
		for many in range(1, most + 1):
			for part: float in [1.0, 0.999999]:
				g.rules.bank = c.price("crowbar", many) * part; var want := many if part == 1.0 else maxi(1, many - 1); ok(c.count("crowbar") == want, "from %d with cash for %d: %d" % [from, want, c.count("crowbar")])
		g.rules.bank = 0.0; ok(c.count("crowbar") == 1 and not c.can_buy("crowbar"), "without cash there is still a price"); g.rules.bank = 1e200; ok(c.count("crowbar") == most and c.can_buy("crowbar", most), "never past the jump")
	c.levels.crowbar = 0; c.levels.luck = 0; g.rules.bank = 1e6; ok(not c.can_buy("luck") and not c.buy("luck") and g.rules.bank == 1e6, "not before it opens"); ok(not c.buy("horse") and not c.buy("crowbar", 0) and not c.buy("crowbar", -2), "nothing else can be bought")
	var cost := c.price("crowbar", 3); ok(c.buy("crowbar", 3) and c.level("crowbar") == 3 and near(g.rules.bank, 1e6 - cost), "it costs what it says"); g.rules.bank = 0.0; ok(not c.buy("crowbar") and c.level("crowbar") == 3 and g.rules.bank == 0.0, "no credit")
	c.levels.crowbar = 5; ok(c.open("luck") and c.next_jump("luck") == 5, "luck opens with crowbar level 5"); g.rules.bank = 1e300; c.levels.luck = 10; ok(c.full("luck") and not c.can_buy("luck") and c.next_jump("luck") == 0 and c.bonus_("luck") == "", "luck has a last level"); ok(not c.full("crowbar"), "the crowbar has not")
	for l: int in [500, 3000, 9999, 10000]:
		c.levels.crowbar = l; ok(is_finite(c.price("crowbar")) and is_finite(c.price("crowbar", 7)) and is_finite(g.click_worth()) and c.count("crowbar") >= 1 and c.next_jump("crowbar") > l, "numbers at level %d" % l)


func worth() -> void:
	var g := fresh(); var c := of(g); g.rules.lv[0] = 12; g.rules.lv[1] = 9; g.rules.lv[2] = 4; var was := g.click_worth(); var jumps := 0
	for l in range(1, 80):
		c.levels.crowbar = l; var x := g.click_worth(); ok(x >= was * 1.249, "level %d is felt: x%.2f" % [l, x / was])
		if l % 5 == 0: jumps += 1; ok(x >= was * 1.8, "level %d is a jump: x%.2f" % [l, x / was])
		ok(near(x, c.base() * Clicks.strength(l)), "what level %d pays" % l); was = x
	ok(jumps == 15, "a jump every five levels"); c.levels.crowbar = 1; ok(near(g.click_worth(), c.base() * 2.0), "the first level doubles a click")
	# the words say what is so
	c.levels.crowbar = 2; ok(c.now_("crowbar") == "%s a click" % Kit.cash(g.click_worth()), "now: " + c.now_("crowbar")); var then := c.then_("crowbar", 3); g.rules.bank = 1e9; c.buy("crowbar", 3); ok(then == c.now_("crowbar"), "then: %s, and it is %s" % [then, c.now_("crowbar")])
	c.levels.crowbar = 3; ok(c.bonus_("crowbar") == "×1.5 at level 5" and c.bonus_("luck") == "Opens at Lockpick level 5", "what comes next: %s, %s" % [c.bonus_("crowbar"), c.bonus_("luck")])
	c.levels.crowbar = 5; c.levels.luck = 2; ok(c.now_("luck") == "4% chance of 10x" and c.then_("luck") == "6% chance of 10x" and c.then_("luck", 3) == "10% chance of 15x" and c.bonus_("luck") == "Pays 15x at level 5", "luck in words: %s, %s, %s" % [c.now_("luck"), c.then_("luck", 3), c.bonus_("luck")])
	# a richer hideout pays more for a click, but never as fast as it grows itself
	c.levels.crowbar = 10; var a := g.click_worth(); var ra := g.rules.rate(); g.rules.lv[2] = 60; ok(g.click_worth() > a and g.click_worth() / a < g.rules.rate() / ra, "clicks follow the income")


func luck() -> void:
	var g := fresh(); var c := of(g); c.rng.seed = 77; var none := true
	for i in 500: g.strike(); none = none and not g.lucky
	ok(none, "no luck without the upgrade"); c.levels.crowbar = 5
	for l: int in [1, 5, 10]:
		c.levels.luck = l; ok(near(c.chance(), 0.02 * l) and c.chance() <= 0.2 + 1e-9, "the chance at level %d" % l); var hits := 0; var got := 0.0; var each := g.click_worth(); var right := true; var tries := 20000
		for i in tries:
			var x := g.strike(); got += x; hits += int(g.lucky); right = right and near(x, each * (c.pays() if g.lucky else 1.0))
		var p := c.chance(); var off := absf(hits - tries * p) / sqrt(tries * p * (1.0 - p)); ok(off < 4.0, "level %d: %d lucky of %d" % [l, hits, tries]); ok(right, "a lucky click pays %d times, any other once" % int(c.pays())); ok(near(got, tries * each * c.average(), 0.1), "and on average what is said")
	ok(c.pays() == 25.0, "the last level pays 25 times"); var runs := []
	for i in 2:
		c.rng.seed = 5; var s := ""
		for j in 60: g.strike(); s += "x" if g.lucky else "."
		runs.append(s)
	ok(runs[0] == runs[1] and runs[0].contains("x") and runs[0].contains("."), "the same seed, the same luck")


func limit() -> void:
	var g := fresh(); var c := of(g); c.levels.crowbar = 5; c.levels.luck = 10; var bank := g.rules.bank; var paid := 0; var sum := 0.0
	for i in 300: var x := g.click(); sum += x; paid += int(x > 0.0)
	ok(paid >= Game.CLICKS - 2 and paid <= Game.CLICKS * 3, "no more than 12 a second: %d of 300" % paid); ok(near(g.rules.bank - bank, sum) and g.clicks == paid, "what is refused pays nothing and is not counted")
	ok(near(g.rules.life, sum), "a click counts to all cash made")


func saving() -> void:
	var g := fresh(); var c := of(g); c.levels.crowbar = 17; c.levels.luck = 4; g.rules.lv[1] = 9; g.save(); var x := g.click_worth(); var o := load_()
	ok(of(o).level("crowbar") == 17 and of(o).level("luck") == 4 and near(o.click_worth(), x) and near(of(o).price("crowbar"), c.price("crowbar")), "levels are saved"); o.save(); var again := load_(); ok(near(again.click_worth(), x) and of(again).ahead == 1.0, "and again")
	for junk: Variant in [null, 5, "x", [], {levels = {crowbar = "x", luck = -4}}, {levels = {crowbar = 1e99, luck = 1e99}}, {levels = {crowbar = 3.7, luck = [1]}, ahead = "y"}, {levels = {}, ahead = -5}, {levels = {dragon = 4}, ahead = 1e299}, {levels = {crowbar = {}, luck = null}, ahead = null}]:
		o = edit(func(d: Dictionary) -> void: d.play.clicks = junk); c = of(o); var l := c.level("crowbar"); var k := c.level("luck")
		ok(o.loaded and l >= 0 and l <= 10000 and k >= 0 and k <= 10 and is_finite(o.click_worth()) and o.click_worth() >= 1.0 and is_finite(c.price("crowbar")) and c.price("crowbar") >= 13.0 and c.count("crowbar") >= 1 and c.ahead >= 1.0 and is_finite(c.ahead) and not c.levels.has("dragon"), "a damaged save: %s" % [junk])
		ok(o.click() > 0.0 and o.save(), "and the game goes on")


## Saves from before there were these upgrades: nobody may lose cash, levels, income or what a click pays.
func older() -> void:
	for q: Array in [[[1], false], [[7, 2], false], [[30, 26, 18, 9, 4], false], [[75, 60, 51, 50, 26], false], [[60, 50, 40, 30, 22, 14, 6], true], [[130, 120, 110, 100, 90, 80, 70, 60, 50, 40, 30, 20, 10, 5], true]]:
		var g := fresh(); g.made = true; g.me.role = 1; g.crew = 11; g.save(); var rate := old_rate(q[0], q[1]); var what := "%d businesses%s" % [q[0].size(), ", moved" if q[1] else ""]
		var o := edit(func(d: Dictionary) -> void:
			d.play.erase("clicks"); d.play.erase("goals"); d.rules.erase("curve"); d.rules.erase("scale"); d.rules.bank = 3.38e8; d.rules.life = 1e10; d.rules.renewals = int(q[1]); d.rules.insight = 0
			for k in q[0].size(): d.rules.lv[k] = q[0][k])
		var c := of(o); ok(o.loaded and o.crew == 11 and Array(o.rules.lv).slice(0, q[0].size()) == Array(q[0]).map(func(v: Variant) -> int: return int(v)), what + ": levels and people stay"); ok(o.rules.bank >= 3.38e8, what + ": the cash stays")
		ok(o.rules.rate() >= rate * (1.0 - 1e-6), "%s: income %f, it was %f" % [what, o.rules.rate(), rate]); ok(o.click_worth() >= maxf(1.0, rate * 0.1) * (1.0 - 1e-6), "%s: a click pays %f, it was %f" % [what, o.click_worth(), maxf(1.0, rate * 0.1)])
		ok(c.level("crowbar") == 0 and c.level("luck") == 0, what + ": the new upgrades start at level 0"); var x := o.click_worth(); var r := o.rules.rate(); var p := c.price("crowbar"); var b := o.rules.price(0); o.save(); var o2 := load_()
		ok(near(o2.click_worth(), x) and near(o2.rules.rate(), r) and near(of(o2).price("crowbar"), p) and near(o2.rules.price(0), b), what + ": done once, not at every start")
		o.rules.bank = 1e200; for id_: String in ["crowbar"]: ok(c.buy(id_) and o.click_worth() >= x * 1.99, what + ": the first level doubles a click here too")
		for k in q[0].size(): var had := o.rules.station_rate(k); ok(o.buy(k, 1) and o.rules.station_rate(k) >= had * 1.249, "%s: a level of business %d is felt" % [what, k])
		ok(is_finite(o.rules.price(q[0].size())) and o.rules.price(q[0].size()) > 0.0, what + ": the next one has a price")


func moving() -> void:
	var g := fresh(); var c := of(g); c.levels.crowbar = 21; c.levels.luck = 6; g.rules.lv[0] = 40; g.rules.lv[1] = 30; g.rules.life = 1e13; (g.feature("raid") as Raid).stars.assign([3, 1]); g.week_n = 2; c.ahead = 50.0; ok(g.prestige(), "a prestige")
	ok(g.rules.rank == 1 and c.level("crowbar") == 0 and c.level("luck") == 6 and c.factor() == 1.0 and c.price("crowbar") == 13.0, "the lockpick starts again, lucky clicks stay")


## The first things a new player is asked to do, in the order they come.
func steps() -> void:
	var g := fresh(); g.made = true; g.me.role = 1; var c := of(g); ok(g.goal_now().id == "stone", "first the strongbox"); var pressed := 0
	while g.goal_now().id == "stone" and pressed < 50: g.strike(); pressed += 1; g.goal_step()
	ok(pressed == 10 and g.goal_now().id == "pick", "ten clicks, then the crowbar"); ok(g.goal_help(g.goal_now()).contains("13"), "it says what is missing: " + g.goal_help(g.goal_now()))
	while not c.can_buy("crowbar") and pressed < 50: g.strike(); pressed += 1
	ok(pressed in range(10, 16), "the first level after %d clicks" % pressed); ok(g.goal_help(g.goal_now()) == g.goal_now().help and near(g.goal_share("pick"), 1.0, 0.2), "then what to do"); ok(c.buy("crowbar") and g.goal_done("pick"), "bought"); g.goal_step(); ok(g.goal_now().id == "pick5", "then the business"); g.rules.lv[0] = 5; g.goal_step(); ok(g.goal_now().id == "cart", "then the next one")
	ok(g.upgrades() == 4, "only businesses count for the crew: %d" % g.upgrades())
	# a save from the middle of the old steps
	g = fresh(); g.made = true; g.rules.lv[0] = 3; g.clicks = 4; g.goal_step(); ok(g.goal_now().id == "pick", "an old save with a few levels goes on with the crowbar"); g = fresh(); g.made = true; g.rules.lv[0] = 6; g.rules.lv[1] = 2; g.rules._refresh(); g.goal_step(); ok(g.goal_now().id not in ["stone", "pick", "pick5", "cart"], "one with two businesses is past it: " + str(g.goal_now().get("id", "")))
	for s: Dictionary in g.first.goals: ok(not str(s.help).contains("plot") and not str(s.title).contains("plot"), "no plots any more: " + s.id)
	ok(content.stations[0].name == "Treasure chest", "the first business is the strongbox")


func goals() -> void:
	var g := fresh(); g.made = true; g.crew = 11; var c := of(g); var f: Goals = g.feature("goals"); f.look(); ok(f.top.crowbar == 0.0 and f.top.luck == 0.0, "nothing yet"); c.levels.crowbar = 11; c.levels.luck = 3; f.look(); ok(f.top.crowbar == 11.0 and f.top.luck == 3.0, "levels count as goals")
	for t: Dictionary in f.tracks: if t.id in ["crowbar", "luck"]: ok(f.passed_steps(t, f.top[t.id]) == 2, "%s: two steps reached, not %d" % [t.id, f.passed_steps(t, f.top[t.id])])
