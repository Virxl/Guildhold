extends SceneTree
## godot --headless --path . --script res://dev/pace.gd -- [who] [days]     The whole game as somebody would play it: when each raid is ready, and how fast the cash grows.
## Add nogoals to leave the goals alone, clicks to go on clicking the strongbox, or goals to list when each one was done. The last lines say how often one is done, and how much of the cash comes from them.
## who: first (the first four hours, played through), two (visits a day), five, ten (an evening at the PC as well).
const VISITS := {two = [10.0, 14.0], five = [3.0, 3.0, 3.0, 5.0, 10.0], ten = [1.0, 1.0, 1.0, 1.0, 2.0, 2.0, 3.0, 3.0, 2.0, 8.0]}
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
var a_ := OS.get_cmdline_user_args(); var t := 0.0; var raids := ""; var count := 0; var worst := 0.0; var last := 0.0; var hoard := 0.1
var at := PackedFloat64Array(); var log_ := ""; var goal_cash := 0.0; var visits_ := []
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var who := a[0] if a.size() > 0 else "first"; var days := int(a[1]) if a.size() > 1 else 14; var r := int(a[2]) if a.size() > 2 else 0
	seed(5); var g := Game.new(data)
	for x in a: if x.contains("="): g.feature("goals").num[x.get_slice("=", 0)] = float(x.get_slice("=", 1))        # try another number from goals.json: least=80
	g.path = "user://pace.json"; g.reset(); g.made = true; g.me.role = r
	if who == "first": play(g, 4 * 3600.0, 2.0, true); print("in one go:", raids); goals_say(g); print("  after four hours: ", say(g), ", longest wait for something to buy %d s" % worst); quit(); return
	play(g, 2400.0, 2.0, false); var h := t / 3600.0; var i := 0; var line := ""; var next := 1
	while h < days * 24.0:
		var gap: float = VISITS[who][i % VISITS[who].size()]; i += 1; pass_(g, gap * 3600.0); g.visit(); play(g, 720.0, 6.0, false); h = t / 3600.0
		if h >= next * 24.0: line += "\n  day %d: %s" % [next, say(g)]; next = int(h / 24.0) + (1 if next < 7 else 7)
	print(who, " visits a day:", raids, line); goals_say(g); quit()
func pass_(g: Game, dt: float) -> void: t += dt; g.skip += dt; g.advance(g.now())
func say(g: Game) -> String: var raid: Raid = g.feature("raid"); return "all cash 10^%.1f, a second %s, businesses %d, moves %d, raid %d, stars %d, strengths %s" % [log(maxf(1.0, g.rules.life)) / log(10.0), Game.fmt(g.rules.rate()), g.rules.best + 1, g.rules.renewals, g.week_n + 1, raid.all_stars(), range(3).map(func(b: int) -> int: return raid.have(b))]
## Somebody who collects every goal as soon as it is done.
func goals(g: Game) -> void:
	var f: Goals = g.feature("goals"); if "nogoals" in a_: return
	for x: Dictionary in f.ready():
		var got := f.collect(x.id); if got.steps == 0: continue
		for i in got.steps: at.append(t)
		goal_cash += got.cash / maxf(1e-9, g.rules.rate()); if "goals" in a_: log_ += "\n    %s  %s: %s" % [Game.span(t), x.says, f.reward_text(got)]
func goals_say(g: Game) -> void:
	var f: Goals = g.feature("goals"); if "nogoals" in a_: return
	var by := []; for x in int(t / 600.0): by.append(Array(at).filter(func(y: float) -> bool: return int(y / 600.0) == x).size())        # every ten minutes
	print("goals: %d done, +%d%% income for good, cash worth %.0f minutes of income, in %.0f minutes of time" % [at.size(), f.income(), goal_cash / 60.0, t / 60.0], log_); print("  a visit: " if a_[0] != "first" else "  every ten minutes: ", visits_ if a_[0] != "first" else by)
	if a_[0] == "first":
		for q: Array in [[0.0, 3600.0], [3600.0, 14400.0]]:
			var gap := 0.0; var w: float = q[0] + 60.0
			for x: float in Array(at) + [q[1]]: if x > q[0] and x <= q[1]: gap = maxf(gap, x - w); w = x
			print("  from %s to %s: %d goals, the longest wait for one %s" % [Game.span(q[0]), Game.span(q[1]), Array(at).filter(func(y: float) -> bool: return y > q[0] and y <= q[1]).size(), Game.span(gap)])
	print("  next: ", f.list().slice(0, 5).map(func(x: Dictionary) -> String: return "%s (%s, %s) %s" % [x.says, f.progress(x), Game.span(x.eta), f.reward_text(f.reward(x.t))]))
func play(g: Game, long: float, step: float, first: bool) -> void:
	var had_ := at.size(); _play(g, long, step, first); visits_.append(at.size() - had_)
func _play(g: Game, long: float, step: float, first: bool) -> void:
	var stop := t + long; var raid: Raid = g.feature("raid"); var r := g.rules
	while t < stop:
		if "trace" in a_ and t < 7200.0 and int(t) % 120 == 0: print("    %s  life %s, %s a second, businesses %d, crew %d, upgrades %d, strengths %s, goals %d" % [Game.span(t), Game.fmt(r.life), Game.fmt(r.rate()), r.best + 1, g.crew, g.upgrades(), range(3).map(func(b: int) -> int: return raid.have(b)), at.size()])
		pass_(g, step); g.touch(); goals(g)
		for i in int(step * (3.0 if t < 180.0 else 0.4)): r._credit(g.click_worth()); g.clicks += 1
		if "clicks" in a_ and t >= 180.0 and int(t) % 4 < step: r._credit(g.click_worth()); g.clicks += 1        # and a click now and then after that
		if g.crew_due(): g.crew += 1; g.crew_at = g.now()
		if r.charges >= 1.0 and g.crew > 0 and not "nojob" in a_: g.take_shifts()
		if r.can_renew(): g.renew(3); if not "noperk" in a_: perks(g)
		for i in 60:
			var b := r.bank; var q := r.best_buy()
			if raid.open() and not "noraid" in a_:
				for bar in Raid.BARS: if not raid.met(bar) and raid.can_train(bar) and raid.cost(bar) <= maxf(r.rate() * 120.0, r.bank * hoard): raid.train(bar)
			if int(q.k) >= 0 and r.can_afford(q.k, 1): g.buy(q.k, Panels.buy_count(r, q.k))
			if r.bank >= b:        # nothing better: some cheap levels, as anybody would
				for k in r.best + 1: if r.price(k) < r.bank * 0.25: g.buy(k, 1); break
			if r.bank >= b: break
			worst = maxf(worst, t - last); last = t
		if raid.ready() and not "noraid" in a_:
			var e := raid.start(); count += 1; raids += "%s %d%s at %s" % ["\n " if count % 8 == 1 else " ·", int(e.n) + 1, ["", "*", "**"][e.star - 1], Game.span(t)]
			if not first or true: for i in 6: raid.grab(e)
			# back for a star when that takes less than the next target
			var best := -1; var least := INF
			for n in [-1] + range(g.week_n): if n < 0 or raid.star(n) <= 3: var c := need(raid, g.week_n if n < 0 else n); if c < least: least = c; best = n
			raid.choose(best)
func need(raid: Raid, n: int) -> float:
	var sum := 0.0
	for b in 3: sum += pow(Raid.COST_GROWTH, maxf(0, raid.need(n, b) - raid.have(b)) + raid.lv[b])
	return sum
func perks(g: Game) -> void:
	var p: Perks = g.feature("perks")
	while true:
		var can: Array = p.data.perks.filter(p.can_buy); if can.is_empty(): return
		can.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return p.price(a) < p.price(b)); p.learn(can[0].id)
