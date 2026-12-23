extends SceneTree
## godot --headless --path . --script res://dev/pace.gd     How fast the shipped rules play, and whether the three rebuild plans are a fair choice.
func spend(r: Rules) -> void:
	while true:
		var q := r.best_buy()
		if int(q.k) < 0 or not r.can_afford(q.k, q.n): break
		r.buy(q.k, q.n)
## As a new player does it: one blow a second for two minutes, then none, taking the advice on screen.
func first_day() -> void:
	var r := Rules.new(); var t := 0.0; var last := 0.0; var worst := 0.0; var s := ""; var top := 0; var buys := 0; var after := false; var crew := 0; var came := 0.0; var walk := ""
	r.bank = 0
	while t < 1800 or t - last > 0.0 and t < 4000 and not after:        # and on to the next buy, so an unfinished wait counts too
		t += 0.5; r.tick(0.5); if t <= 120 and fmod(t, 1.0) == 0.0: r.bank += 1; r.life += 1
		var b := r.bank; var q := r.best_buy(); var n := Panels.buy_count(r, q.k); if r.can_afford(q.k, n): r.buy(q.k, n)
		if r.bank < b:
			if t >= 1800: after = true
			else: buys += 1
			worst = maxf(worst, t - last); last = t
		var up := 0
		for l in r.lv: up += maxi(0, l - 1)
		if crew < 11 and up >= Game.ARRIVE[crew] and t - came >= Game.ARRIVE_GAP: crew += 1; came = t; walk += " %d:%02d" % [int(t) / 60, int(t) % 60]
		if r.best > top: top = r.best; s += "  %d at %ds" % [top + 1, int(t)]
	print("rate %.1f a second" % r.rate()); print("first half hour, station opens:", s, "\n  buys %d, longest wait %ds, ready to rebuild %s" % [buys, int(worst), r.can_renew()]); print("  the eleven arrive at", walk)
func run(plan: int, days: int, gaps: Array) -> Array:
	var r := Rules.new(); var out := []; r.bank = 10; var renew_days := []
	for i in 1200: r.tick(1.0); spend(r)
	for d in days:
		for g: float in gaps:
			r.return_from_away(g); r.use_charges(); spend(r)
			if r.can_renew(): r.renew((randi() % 3 + 1) if plan == 9 else plan); renew_days.append(d); for i in 40: r.tick(6.0); spend(r)
		if d % 7 == 6: r.add_marks(24)
		if d in [13, 27, 55]: out.append(log(maxf(1, r.life)) / log(10))
	return [out, renew_days.size(), renew_days.slice(0, 5)]
func _init() -> void:
	first_day()
	for who: Array in [["two visits a day", [10.0, 14.0]], ["five visits a day", [3.0, 3.0, 3.0, 5.0, 10.0]]]:
		print(who[0])
		for p in [0, 1, 2, 3]: var x := run(p, 56, who[1]); print("  plan %d: lifetime 10^ %s  rebuilds %d, first on days %s" % [p, x[0].map(func(v: float) -> String: return "%.2f" % v), x[1], x[2]])
	quit()
