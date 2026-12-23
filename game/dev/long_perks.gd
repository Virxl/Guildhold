extends SceneTree
## godot --headless --path . --script res://dev/long_perks.gd -- [seeds] [days] [each] [player]     What the perks do to half a year: supplies made so far, against the same player without any.
## Three ways of playing, six ways of spending the experience. Visits come at uneven times; every way of spending gets the same visits.
const LOOK := [7, 14, 30, 60, 90, 180]
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
func spend(g: Game) -> void:
	while true:
		var q := g.rules.best_buy()
		if int(q.k) < 0 or not g.buy(q.k, q.n): return
func learn(p: Perks, how: String, rng: RandomNumberGenerator) -> void:
	if how.begins_with("="):        # one perk at its highest from the first rebuild on, to see what it is worth by itself
		p.levels[how.substr(1)] = p.perk(how.substr(1)).price.size(); p._changed(); return
	while how != "none":
		var can: Array = p.data.perks.filter(func(x: Dictionary) -> bool: return p.can_buy(x))
		if can.is_empty(): return
		var pick: Dictionary = can[rng.randi() % can.size()]
		if how != "random":
			can.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return p.price(a) < p.price(b)); pick = can[0]
			if how != "even":
				var mine: Array = can.filter(func(x: Dictionary) -> bool: return x.line == how)
				if mine.is_empty():
					if p.data.perks.any(func(x: Dictionary) -> bool: return x.line == how and not p.full(x) and p.game.rules.renewals >= int(x.get("rebuilds", 0))): return        # save up
				else: pick = mine[0]
		p.learn(pick.id)
func run(how: String, gaps: Array, seed_: int, days: int) -> Array:
	var g := Game.new(data); g.settings.solo = true; var r := g.rules; var p: Perks = g.feature("perks"); var rng := RandomNumberGenerator.new(); rng.seed = seed_; var own := RandomNumberGenerator.new(); own.seed = seed_ + 99; r.bank = 10.0; var h := 0.0; var out := []; var d := 0; var week := 1; var i := 0
	for s in 1800: r.tick(1.0); spend(g)
	while h < days * 24.0:
		var gap: float = gaps[i % gaps.size()] * rng.randf_range(0.75, 1.25); i += 1; h += gap; r.return_from_away(gap); p.away(gap * 3600.0); p.passed(0.0, true)
		while h >= week * 168.0: r.add_marks(26 if gaps.size() > 1 else 22); week += 1
		g.take_shifts(); spend(g)
		var stay := 100
		if r.can_renew(): p.second = 1; g.renew(3); learn(p, how, own); spend(g)
		for s in stay: r.tick(6.0); p.at_work(6.0); spend(g)
		while d < days and h >= d * 24.0: out.append([log(r.life) / log(10), r.renewals, p.left()]); d += 1
	return out
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var seeds := int(a[0]) if a.size() > 0 else 4; var days := int(a[1]) if a.size() > 1 else 199
	var ways := ["yard", "away", "stations", "even", "random"]
	if a.size() > 2 and a[2] != "all": ways = []
	if a.size() > 2 and a[2] != "all": for p: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://play/perks.json")).perks: if a[2] == "each" or p.id in a[2].split(","): ways.append("=" + p.id)
	var mark := func(o: Array, j: int) -> Array: return LOOK.filter(func(x: int) -> bool: return x < o.size()).map(func(x: int) -> int: return o[x][j])
	print("supplies made so far, times the same player without perks, on day ", LOOK)
	for who: Array in ([["two visits a day", [10.0, 14.0]], ["five visits a day", [3.0, 3.0, 3.0, 5.0, 10.0]], ["every other day", [48.0]]]).slice(int(a[3]) if a.size() > 3 else 0, int(a[3]) + 1 if a.size() > 3 else 3):
		var plain := []
		for s in seeds: plain.append(run("none", who[1], s, days))
		print(who[0], "   rebuilds without: ", mark.call(plain[0], 1))
		for how: String in ways:
			var line := ""; var all := []
			for s in seeds: all.append(run(how, who[1], s, days))
			for at: int in LOOK:
				if at * 1.1 > days: break
				var sum := 0.0; var n := 0
				for s in seeds: for d in range(int(at * 0.9), int(at * 1.1) + 1): sum += all[s][d][0] - plain[s][d][0]; n += 1        # a few days around it, or the luck of a rebuild falling just then would hide the rest
				line += "  %5.2f" % pow(10.0, sum / n)
			print("  %-10s" % how, line, "    rebuilds ", mark.call(all[0], 1), "  not spent ", mark.call(all[0], 2))
	quit()
