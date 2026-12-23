extends SceneTree
## godot --headless --path . --script res://dev/pace_orders.gd     What the orders add: the first half hour, and two months at two visits a day, by how the pay is chosen.
func fresh() -> Game:
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = "user://pace_orders.json"; g.start(); return g
func spend(g: Game) -> void:
	for i in 3000:
		var q := g.rules.best_buy()
		if int(q.k) < 0 or not g.rules.can_afford(q.k, q.n): return
		g.buy(q.k, q.n)
## Finish what is asked for if it can be had now, hand in what is done, swap what is far from done now and then.
func orders(g: Game, how: String, tally: Dictionary) -> void:
	var o: Feature = g.feature("orders"); if how == "none": o.board = [{}, {}, {}]; return
	o.passed(0.0, true); o.passed(0.0, true); o.passed(0.0, true)
	for b: Dictionary in o.board: if not b.is_empty() and not b.has("came"): b.came = g.now(); b.g0 = tally.n
	for i in 3:
		var b: Dictionary = o.board[i]; if b.is_empty(): continue
		if b.kind == "level" and not b.done: while g.rules.lv[b.k] < b.need and g.rules.can_afford(b.k, 1): g.buy(b.k, 1)
		if b.done: var h: float = o.pay(i) / g.rules.rate() / 3600.0; var good: bool = how == "goodwill" or how == "mixed" and tally.n % 2 == 0; tally.n += 1; if not good: tally.hours += h
		if b.done: (tally.took[i] as Array).append((g.now() - b.get("came", g.now())) / 3600.0); o.hand_in(i, how == "goodwill" or how == "mixed" and tally.n % 2 == 1); tally[b.kind] = int(tally.get(b.kind, 0)) + 1
func first_half(how: String) -> void:
	var g := fresh(); var r := g.rules; var t := 0.0; var buys := 0; var tally := {n = 0, hours = 0.0}; var came := 0.0; var line := ""; var at := g.now(); var f: Feature = g.feature("orders")
	while t < 3600.0:
		t += 0.5; g.skip = at + t - Time.get_unix_time_from_system(); g.last_seen = g.now(); r.tick(0.5)
		if t <= 120 and fmod(t, 1.0) == 0.0: r.bank += 1; r.life += 1
		if how != "none": f.passed(0.5, true)
		if g.crew < 11 and g.upgrades() >= Game.ARRIVE[g.crew] and t - came >= Game.ARRIVE_GAP: g.crew += 1; came = t
		var q := r.best_buy(); var n := Panels.buy_count(r, q.k); if r.can_afford(q.k, n): g.buy(q.k, n); buys += 1
		if how != "none":
			for i in 3:
				var b: Dictionary = f.board[i]
				if b.get("done", false): line += "  %d:%02d %s for %s (rate %.0f)" % [int(t) / 60, int(t) % 60, f.request(b), Game.fmt(f.pay(i)), r.rate()]; f.hand_in(i, false)
		if t in [900.0, 1800.0, 3600.0]: line += "\n   %d min: life %.0f, buys %d, rate %.1f" % [int(t / 60), r.life, buys, r.rate()]
	print(how, line)
func run(how: String, seed_: int) -> Array:
	seed(seed_); var g := fresh(); g.settings.solo = false; g.crew = 11; var tally := {n = 0, hours = 0.0}; tally.took = [[], [], []]; var out := []; g.rules.bank = 10.0; var slow := 0.0
	for i in 60: g.rules.tick(30.0); spend(g)
	for d in 60:
		for gap: float in [10.0, 14.0]:
			g.skip += gap * 3600.0; g.visit(); g.take_shifts(); spend(g); var t := Time.get_ticks_usec(); orders(g, how, tally); slow = maxf(slow, (Time.get_ticks_usec() - t) / 1000.0); spend(g)
			if g.rules.can_renew(): g.renew(3); spend(g); for i in 20: g.rules.tick(12.0); spend(g)
			orders(g, how, tally)
		if d in [6, 13, 29, 59]: out.append([log(g.rules.life) / log(10), g.rules.best + 1, g.rules.renewals, tally.n, snappedf(tally.hours, 0.1), g.rules.shift_factor, g.feature("orders").rate_factor(g.rules._top), g.feature("orders").price_factor(0)])
	if seed_ == 1: print("  slowest %d ms  goodwill %s  %s" % [slow, g.feature("orders").goodwill, tally.keys().filter(func(q: Variant) -> bool: return str(q) != "took").map(func(q: Variant) -> String: return "%s %s" % [q, tally[q]])]); print("  hours taken, median and longest: ", tally.took.map(func(a: Array) -> String: a.sort(); return "%d orders %.0f %.0f" % [a.size(), a[a.size() / 2], a[-1]] if not a.is_empty() else "-"))
	return out
func _init() -> void:
	if "--half" in OS.get_cmdline_user_args() or true: for how in ["none", "supplies"]: seed(3); first_half(how)
	for how in ["none", "supplies", "mixed", "goodwill"]:
		print(how); var all := []
		for s in 3: all.append(run(how, s + 1))
		for i in 4: print("   day %d: life 10^%.2f   %s" % [[7, 14, 30, 60][i], (all[0][i][0] + all[1][i][0] + all[2][i][0]) / 3.0, all[0][i].slice(1)])
	quit()
