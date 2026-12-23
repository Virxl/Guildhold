extends SceneTree
## godot --headless --path . --script res://dev/pace_crew.gd     What the crew at the stations is worth: nobody at work, the button, and choosing by hand.
var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
func spend(g: Game) -> void:
	var r := g.rules; var top := r.best; var any := false
	while true:
		var q := r.best_buy()
		if int(q.k) < 0 or not r.can_afford(q.k, q.n): break
		r.buy(q.k, q.n); any = true
		if r.best != top: top = r.best; g.feature("crew").bought(0, 0)
	if any: g.feature("crew").bought(0, 0)
## As a new player does it, taking the advice on screen: see pace.gd. how: 0 nobody, 1 the button as soon as it is there.
func first_half_hour(how: int) -> Array:
	var g := Game.new(content); var r := g.rules; var c: Variant = g.feature("crew"); var t := 0.0; var buys := 0; var came := 0.0; var born := g.now(); g.started = born; var opens := 0.0
	while t < 1800.0:
		t += 0.5; r.tick(0.5); g.skip += 0.5; if t <= 120 and fmod(t, 1.0) == 0.0: r.bank += 1; r.life += 1
		c.passed(0.5, true); if c.opened and opens == 0.0: opens = t; if how == 1: c.all_best()
		var q := r.best_buy(); var k := Panels.buy_count(r, q.k); if r.can_afford(q.k, k): g.buy(q.k, k); buys += 1
		if g.crew < 11 and g.upgrades() >= Game.ARRIVE[g.crew] and t - came >= Game.ARRIVE_GAP: g.crew += 1; came = t
	return [r.life, buys, r.rate(), opens]
## how: 0 nobody, 1 the button, 2 the button and those who hardly matter today learn what the next stations need, 3 two people kept at every kind from the start, 4 three people learn stonework early, before the yard needs them.
func long(how: int, gaps: Array) -> Array:
	var g := Game.new(content); var r := g.rules; var c: Variant = g.feature("crew"); g.crew = 11; g.started = 0.0; r.bank = 10.0; var h := 0.0; var out := []; var i := 0; var week := 1; var days := [1, 7, 14, 30, 60, 90]; var high := 0
	for s in 1800: r.tick(1.0); spend(g)
	c.passed(1.0, true); if how > 0: c.all_best()
	while h < 90.0 * 24.0:
		var gap: float = gaps[i % gaps.size()]; i += 1; h += gap; r.return_from_away(gap); if how > 0: c.passed(gap * 3600.0, false)
		while h >= week * 168.0: r.add_marks(26); week += 1
		r.use_charges(); spend(g); high = maxi(high, r.best)
		if how == 2: ahead(c, mini(19, high + 1))
		if how == 3: for q in 5: for p in 11: if c.ease_of(p, q) == 0 and c.pins[p] < 0 and c.pins.count(q) < 2: c.choose(p, q)
		if how == 4 and h > 24.0: for p in ([0, 8, 7] if h < 40 * 24.0 else []): if c.pins[p] != 0: c.choose(p, 0)
		if how == 4 and h > 40 * 24.0 and c.pins.count(-1) < 11: c.all_best()
		if r.can_renew(): g.renew(3); for s in 100: r.tick(6.0); spend(g)
		if out.size() < days.size() and h >= days[out.size()] * 24.0: var bare: PackedFloat64Array = c._bare(); var none := PackedInt32Array(); none.resize(11); none.fill(-1); out.append([c._income(bare, c.at) / c._income(bare, none), log(r.life) / log(10.0), r.renewals, high + 1])
	return out
func ahead(c: Variant, next: int) -> void:
	c.pins.fill(-1); c.settle(1.0); var bare: PackedFloat64Array = c._bare(); var most := 0.0; for x in bare: most = maxf(most, x)
	var free := range(11).filter(func(p: int) -> bool: return c.at[p] < 0 or bare[c.at[p]] < most * 0.02)
	for k in range(next, mini(20, next + 3)):
		if free.is_empty(): break
		var q: int = c.kind_of[k]; free.sort_custom(func(a: int, b: int) -> bool: return c.hours[a][q] + 40.0 * c.PACE[c.ease_of(a, q)] > c.hours[b][q] + 40.0 * c.PACE[c.ease_of(b, q)]); c.choose(free.pop_front(), q)
func _init() -> void:
	var a := first_half_hour(0); var b := first_half_hour(1); print("first half hour: opens at %d s; supplies made x%.3f, things bought %d and %d, supplies a second x%.3f" % [b[3], b[0] / a[0], a[1], b[1], b[2] / a[2]])
	for who: Array in [["two visits a day", [10.0, 14.0]], ["every other day", [48.0]]]:
		print(who[0], ": what the crew multiplies supplies by / lifetime, power of ten / rebuilds / station, on days 1, 7, 14, 30, 60, 90")
		for how in 5: print("  %-14s" % ["nobody", "the button", "learn ahead", "two a kind", "stone early"][how], "   ".join(long(how, who[1]).map(func(x: Array) -> String: return "x%.2f 10^%.2f %d %d" % x)))
	quit()
