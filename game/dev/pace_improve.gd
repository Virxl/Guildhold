extends SceneTree
## godot --headless --path . --script res://dev/pace_improve.gd     What the improvements do to income, for several ways of choosing. About a minute.
## "in all" compares two whole games, one with and one without them. "at once" is what the yard makes against the same yard without them, that minute.
## After -- : another strength, for example 2.0
const WAYS := {"none": [], "cheaper, then more": ["cheap", "own"], "cheaper, away, shifts": ["cheap", "away", "shift"], "help the next": ["feed", "own"], "help the next, away": ["feed", "away"], "any": ["?"]}
const SPANS := [[48, 96], [120, 216], [27 * 24, 33 * 24]]
var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
func spend(g: Game, way: Array) -> void:
	var f: Improve = g.feature("improve")
	while true:
		var q := g.rules.best_buy()
		if int(q.k) < 0 or not g.rules.can_afford(q.k, q.n): break
		g.buy(q.k, q.n); var t := f.waiting(q.k)
		while t >= 0 and not way.is_empty():
			var i := randi() % 2
			for kind: String in way:
				if Improve.option(q.k, t, 0)[1] == kind: i = 0; break
				if Improve.option(q.k, t, 1)[1] == kind: i = 1; break
			f.choose(q.k, t, i); t = f.waiting(q.k)
func mean(a: Array) -> float: return a.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / maxf(1, a.size())
func _init() -> void:
	seed(3); var args := OS.get_cmdline_user_args(); if args.size() > 0: Improve.data.strength = float(args[0])
	for who: Array in [["two visits a day", [10.0, 14.0]], ["five visits a day", [3.0, 3.0, 3.0, 5.0, 10.0]]]:
		var base := []; print(who[0])
		for way: String in WAYS:
			var income := [[], [], []]; var once := [[], [], []]
			for start in 6:
				var g := Game.new(content); g.path = "user://pace_improve.json"; g.skip = start * 37 * 3600.0; g.start(); g.rules.bank = 24.0;
				for s in 1800: g.rules.tick(1.0); spend(g, WAYS[way])
				var i := start; var h := 0.0
				while h < 33 * 24.0:
					var gap: float = who[1][i % who[1].size()]; i += 1; h += gap; g.skip += gap * 3600.0; g.visit(); g.take_shifts(); spend(g, WAYS[way])
					if g.rules.can_renew(): g.renew(3); spend(g, WAYS[way]); for s in 40: g.rules.tick(6.0); spend(g, WAYS[way])
					for w in 3: if h >= SPANS[w][0] and h <= SPANS[w][1]:
						income[w].append(log(g.rules.rate())); var bare := Rules.new(); bare.from_dict(g.rules.to_dict()); once[w].append(log(g.rules.rate() / bare.rate()))
			var m := income.map(mean); var o := once.map(mean)
			if way == "none": base = m; continue
			print("  %-24s in all: day 3 x%.2f  day 7 x%.2f  day 30 x%.2f     at once: x%.2f  x%.2f  x%.2f" % [way, exp(m[0] - base[0]), exp(m[1] - base[1]), exp(m[2] - base[2]), exp(o[0]), exp(o[1]), exp(o[2])])
	quit()
