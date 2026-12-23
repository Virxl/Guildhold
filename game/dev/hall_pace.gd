extends SceneTree
## godot --headless --path . --script res://dev/hall_pace.gd     How the guild hall grows for somebody who looks in 2, 5 or 10 times a day and spends this share of the income on it: levels, how much of it was theirs, and what it cost.
const VISITS := {two = [10.0, 14.0], five = [3.0, 3.0, 3.0, 5.0, 10.0], ten = [1.0, 1.0, 1.0, 1.0, 2.0, 2.0, 3.0, 3.0, 2.0, 8.0]}
func _init() -> void:
	for who: String in VISITS: for share: float in [0.05, 0.15]:
		var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = "user://hall_pace.json"; g.reset(); g.made = true; g.crew = 4; for k in 5: g.rules.lv[k] = 10
		g.road.append({n = 0, star = 1, cash = 1.0, bags = 0, at = g.now()}); g.week_n = 1; g.boosts(); var h: Hall = g.feature("hall"); h.rng.seed = 3; var t := 0.0; var i := 0; var purse := 4.0; var spent := 0.0; var out := ""; var next := [1.0 / 24.0, 1.0, 3.0, 7.0, 14.0, 30.0, 45.0, 60.0]; var first := [0.0]; var from := t
		h.raised.connect(func(_k: int) -> void: if first[0] == 0.0: first[0] = 1.0; print("  first level after %.0f minutes" % (t / 60.0)))
		while t < 60.0 * 86400.0:
			var long := 7200.0 if i == 0 else 720.0; var stop := t + long; var step := 60.0
			while t < stop:
				t += step; g.skip += step; g.advance(g.now()); purse += step / 60.0 * share; if t < 7200.0 and int(t) % 900 == 0 and g.crew < 11: g.crew += 1
				for q in 200:
					var k := h.best(); if k < 0 or h.minutes(k) > purse or h.minutes(k) > 40.0: break
					purse -= h.minutes(k); spent += h.minutes(k); g.rules.bank = 1e300; h.top = 1.0; h.pay(k); g.rules.bank = 0.0
				if next.size() > 0 and t >= next[0] * 86400.0: out += "\n    %5.2f days  %s  %d levels, yours %d of %d, %.0f minutes of income (%.1f%%)" % [next[0], h.lv, h.levels(), Hall.sum(h.mine_all), Hall.sum(h.mine_all) + Hall.sum(h.others_all), spent, spent / (t / 60.0) * 100.0]; next.pop_front()
			g.crew = 11; var gap: float = VISITS[who][i % VISITS[who].size()] * 3600.0; i += 1; t += gap; g.skip += gap; g.advance(g.now()); purse += gap / 60.0 * share
		print(who, " visits a day, %d%% of the income" % int(share * 100.0), out)
	quit()
