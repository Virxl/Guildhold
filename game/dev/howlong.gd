extends SceneTree
## How long the next upgrades take on a given save: godot --headless --path . --script res://dev/howlong.gd -- user://mine.json
func _init() -> void:
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = OS.get_cmdline_user_args()[0]; g.load_save()
	var r := g.rules; print("levels ", r.lv, " rate ", r.rate(), " bank ", r.bank)
	(g.feature("guild") as Guild)._measure(); print("a guild task asks of you: ", (g.feature("guild") as Guild)._pace)
	for x: Dictionary in (g.feature("goals") as Goals).list(): print("  goal: %s  %s  %s" % [x.says, (g.feature("goals") as Goals).progress(x), Game.span(maxf(0.0, x.eta))])
	var n := 0; var t := 0.0
	for want in [5, 10, 15, 20, 30, 40, 60, 80, 160]:
		while n < want:
			var k := -1
			for i in Rules.STATIONS: if (r.lv[i] > 0 or i == Array(r.lv).count(0) * -1 + Rules.STATIONS) and (k < 0 or r.price(i) < r.price(k)): k = i
			var c := r.price(k); if r.bank < c: var w := (c - r.bank) / r.rate(); t += w; r.bank = c
			if not r.buy(k, 1): print("cannot"); break
			n += 1
		print(want, " upgrades: ", Game.span(t) if t > 0 else "now", "  rate ", r.rate())
	quit()
