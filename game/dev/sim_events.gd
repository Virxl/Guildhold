extends SceneTree
## godot --headless --path . --script res://dev/sim_events.gd     What the events in the yard are worth: taking all of them, half, or none.
var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
func spend(g: Game) -> int:
	var n := 0
	while true:
		var q := g.rules.best_buy(); var m := Panels.buy_count(g.rules, q.k)
		if int(q.k) < 0 or not g.rules.can_afford(q.k, m): return n
		g.buy(q.k, m); n += 1
	return n
## how: 0 ignores everything, 1 takes all at once, 2 takes every other one, two minutes late. pick: which of two choices, -1 any.
func step(g: Game, e: Events, dt: float, how: int, pick: int) -> void:
	g.rules.tick(dt); g.skip += dt; var had := g.rules.bank; e.passed(dt, true); _take(e, how, pick); given += g.rules.bank - had
func _take(e: Events, how: int, pick: int) -> void:
	if e.now.is_empty() or how == 0: return
	if how == 2 and (e.now.left > 30.0 or e.count % 2 == 1): return
	var p := pick if pick >= 0 else randi() % 2
	if e.take(p).is_empty(): e.take(1)
var given := 0.0        # what the events paid, less what they cost
func first(how: int, pick: int, goal := 1e99) -> Array:
	var past := -1.0
	var g := Game.new(c); var e: Events = g.feature("events"); g.crew = 5; var buys := 0; var at := []
	for i in 3600:
		var s := e.serial; step(g, e, 0.5, how, pick); if e.serial != s: at.append(snappedf(i / 120.0, 0.1))
		if i < 240 and i % 2 == 0: g.rules.bank += 1.0; g.rules.life += 1.0
		buys += spend(g)
		if past < 0.0 and g.rules.life >= goal: past = i / 2.0
	return [g.rules.life, buys, at, g.rules.rate(), past]
## days of visits: minutes open each, and the hours between them.
func days(how: int, pick: int, minutes: float, gaps: Array, seed_ := 0) -> Array:
	var g := Game.new(c); var e: Events = g.feature("events"); g.crew = 11; g.rules.bank = 10.0; var out := []; var got := 0; given = 0.0; var share := 0.0; var all := 0.0; var jit := RandomNumberGenerator.new(); jit.seed = seed_
	for i in 1800: step(g, e, 1.0, how, pick); spend(g)
	for d in 30:
		for gap: float in gaps:
			var s := e.serial; gap *= jit.randf_range(0.93, 1.05); var had := g.rules.life; given = 0.0; g.rules.return_from_away(gap); g.skip += gap * 3600.0; e.passed(gap * 3600.0, false); g.take_shifts(); spend(g)
			for i in int(minutes * 12.0): step(g, e, 5.0, how, pick); if i % 6 == 0: spend(g)
			got += e.serial - s; share += given / maxf(g.rules.life - had - given, 1.0); all += 1.0; if g.rules.can_renew(): g.renew(3); for i in 100: step(g, e, 6.0, how, pick); spend(g)
		if d % 7 == 6: g.rules.add_marks(24)
		if d in [6, 29]: out.append(g.rules.life)
	return [out, got / 30.0, share / all]
func mean(f: Callable, n: int) -> float:
	var s := 0.0
	for i in n: s += f.call()
	return s / n
func _init() -> void:
	# income while open, on a yard that stands still: the plain share
	for how in [1, 2]:
		for pick in [0, 1]:
			var g := Game.new(c); var e: Events = g.feature("events"); g.crew = 11; g.rules.lv[2] = 20; g.rules.lv[3] = 20; g.rules.best = 3; e.open = 4000.0; g.rules.bank = 1e6; g.rules.life = 0.0; var b := g.rules.life; var r := g.rules.rate(); var spent := 0.0
			for i in 3600 * 40: var h := e.owed.is_empty(); var q := e.cost(); step(g, e, 1.0, how, pick); if h and not e.owed.is_empty(): spent += q
			print("open 40 hours, ", ["", "takes all", "takes half, late"][how], ", choice ", pick, ": +%.1f%%  events an hour %.1f" % [((g.rules.life - spent - b) / (r * 3600 * 40) - 1.0) * 100.0, e.serial / 40.0])
	var plain := 0.0
	for how in [0, 1, 2]:
		var life := 0.0; var buys := 0.0; var rate := 0.0; var x := []; var past := 0.0
		for i in 12: seed(i); x = first(how, -1, plain if plain > 0.0 else 1e99); life += x[0]; buys += x[1]; rate += x[3]; past += x[4]
		if how == 0: plain = life / 12
		print("first half hour, ", ["ignores", "takes all", "takes half"][how], ": supplies %.0f, bought %.1f, rate %.1f, as far as the first after %d s, came at %s" % [life / 12, buys / 12, rate / 12, past / 12, x[2]])
	for who: Array in [["2 visits of 5 min", 5.0, [10.0, 14.0]], ["3 visits of 30 min", 30.0, [4.0, 6.0, 12.5]], ["one sitting of 3 hours", 180.0, [21.0]]]:
		var log_ := [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0]]; var got := 0.0; var part := [0.0, 0.0, 0.0]; var n := int(clampf(80.0 / who[1], 2, 16))
		for how in 3: for i in n: seed(i); var x := days(how, -1, who[1], who[2], i); log_[how][0] += log(x[0][0]) / log(10) / n; log_[how][1] += log(x[0][1]) / log(10) / n; part[how] += x[2] / n; if how == 1: got = x[1]
		print(who[0], ": events paid %.1f%% of a visit and the time before it (half of them %.1f%%); lifetime, powers of ten ahead, day 7 %.2f, day 30 %.2f; %.1f events a day" % [part[1] * 100, part[2] * 100, log_[1][0] - log_[0][0], log_[1][1] - log_[0][1], got])
	quit()
