extends SceneTree
## godot --headless --path . --script res://dev/long.gd     Half a year at three ways of playing: how far, how many rebuilds, how long between milestones.
const DAYS := [1, 3, 7, 14, 30, 60, 90, 180]
func spend(r: RefCounted) -> void:
	while true:
		var q: Dictionary = r.best_buy()
		if int(q.k) < 0 or not r.can_afford(q.k, q.n): break
		r.buy(q.k, q.n)
func run(make: Script, gaps: Array) -> void:
	var r: RefCounted = make.new(); r.bank = 10.0; var h := 0.0; var line := ""; var top := 0; var peak := []; peak.resize(20); peak.fill(0); var last := 0.0; var worst := 0.0; var d := 0; var week := 1; var i := 0
	for s in 1800: r.tick(1.0); spend(r)
	while h < 180.0 * 24.0:
		var g: float = gaps[i % gaps.size()]; i += 1; h += g; r.return_from_away(g)
		while h >= week * 168.0: r.add_marks(26 if gaps.size() > 1 else 22); week += 1
		r.use_charges(); spend(r); var new := false
		if r.can_renew(): r.renew(3); new = true; for s in 100: r.tick(6.0); spend(r)
		for k in 20:
			var m := int(r.lv[k] / 25.0) + (1 if r.lv[k] > 0 else 0)
			if m > peak[k]: peak[k] = m; new = true
		top = maxi(top, r.best)
		if new: worst = maxf(worst, h - last); last = h
		while d < DAYS.size() and h >= DAYS[d] * 24.0: line += "  d%d: %d/%d" % [DAYS[d], top + 1, r.renewals]; d += 1
	print("   ", line, "  life 10^%.2f  longest gap %.1f days" % [log(r.life) / log(10), worst / 24.0])
func _init() -> void:
	var all := [["now", Rules]]
	if FileAccess.file_exists("res://dev/_old_rules.gd"): all.push_front(["before", load("res://dev/_old_rules.gd")])
	print("station reached / rebuilds")
	for who: Array in [["two visits a day", [10.0, 14.0]], ["five visits a day", [3.0, 3.0, 3.0, 5.0, 10.0]], ["every other day", [48.0]]]:
		for v: Array in all: print(who[0], ", ", v[0]); run(v[1], who[1])
	quit()
