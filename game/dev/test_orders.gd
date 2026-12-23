extends SceneTree
## godot --headless --path . --script res://dev/test_orders.gd     Orders from the towns: when they come, what they ask, what they pay, and that nothing is ever lost.
var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func fresh(p := "user://test_orders.json") -> Game:
	for f in [p, p + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = p; g.start(); return g
func again(g: Game) -> Game: var h := Game.new(g.content); h.path = g.path; h.start(); return h
func same(a: Variant, b: Variant) -> bool: return JSON.stringify(a, "", true, true) == JSON.stringify(b, "", true, true)
## A yard some way in, with a full board.
func grown(level := 30, best := 4, handed := 5) -> Game:
	var g := fresh(); g.crew = 11; g.started -= 20 * 86400.0; g.rules.renewals = 1
	for k in best + 1: g.rules.lv[k] = level
	g.rules.best = best; var o: Variant = g.feature("orders"); o.handed = handed; o.seen = true
	for i in 3: o.passed(0.0, true)
	return g
func full(o: Variant) -> bool: return o.board.all(func(b: Dictionary) -> bool: return not b.is_empty())
func write(g: Game, d: Dictionary) -> void: for p: String in [g.path, g.path + ".bak"]: var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(JSON.stringify(d, "", true, true)); f.close()
func _init() -> void:
	seed(11); var g := fresh(); var o: Variant = g.feature("orders"); ok(o != null and o.data.towns.size() == 12 and o.data.needs.size() == Rules.STATIONS, "the feature and its words are there")
	for t in 12:        # every heading fits beside its size
		var town: String = g.content.weeks[t].town
		for s: String in o.data.towns[t].works + [o.data.towns[t].hands] + o.data.needs.map(func(q: String) -> String: return "needs " + q): ok((town + " " + s).length() <= 45, "a short heading: %s %s" % [town, s])
	# not before five of the crew are here and half an hour has gone
	g.crew = 11; o.passed(1.0, true); ok(not o.ready() and o.board[0].is_empty() and not o.mark("company"), "nothing in the first minutes"); g.started -= o.n.after_minutes * 60 + 1; g.crew = 4; ok(not o.ready(), "nor with four"); g.crew = 5; g.rules.lv[0] = 9; g.rules.lv[1] = 5; g.rules.best = 1; o.passed(1.0, false); ok(o.board[0].is_empty(), "orders come while you are here"); o.passed(1.0, true); o.passed(1.0, true)
	ok(not o.board[0].is_empty() and o.board[1].is_empty() and o.board[2].is_empty(), "one order alone at first"); ok(o.mark("company") and not o.mark("yard") and o.waiting() == 0, "and a mark to say so"); var b: Dictionary = o.board[0]; ok(b.kind == "level" and o.have(b) / b.need > 0.6 and b.need == g.rules.lv[b.k] + 2 and b.town == 0, "it is nearly done")
	ok(o.pay(0) <= g.rules.rate() * 120.0, "and pays no more than two minutes"); ok(not o.hand_in(0, false) and o.handed == 0, "it cannot be handed in early"); g.rules.bank = 1e6; g.buy(b.k, 2); ok(b.done and o.waiting() == 1 and o.mark("company"), "then it is"); var had := g.rules.bank; var due: float = o.pay(0); ok(due > 0 and o.hand_in(0, false) and absf(g.rules.bank - had - due) < 0.01 and o.handed == 1, "supplies are paid once"); ok(not o.hand_in(0, false), "and not twice")
	ok(o.board[0].is_empty() and not o.board[1].is_empty() and o.board[2].is_empty(), "then the one for a day"); o.passed(4 * 3600.0, true); ok(not o.board[0].is_empty() and o.board[2].is_empty(), "the next short one four hours on")
	# every kind of request, at every stage of the game, is possible, readable and not already done
	var kinds := {}; var slow := 0
	for stage: Array in [[3, 1], [12, 3], [30, 6], [60, 9], [110, 13], [200, 19]]:
		for i in 9:
			g = fresh(); g.crew = 11; g.started -= 86400.0 * (1 + i); g.rules.renewals = 0 if stage[1] < 4 else 2; g.rules.charges = i % 6; g.week_n = i; o = g.feature("orders"); o.handed = 5
			for k in stage[1] + 1: g.rules.lv[k] = maxi(1, stage[0] - k * 2)
			g.rules.best = stage[1]; var t := Time.get_ticks_usec(); for j in 3: o.passed(0.0, true)
			slow = maxi(slow, Time.get_ticks_usec() - t); ok(full(o), "three orders"); var towns := {}
			for j in 3:
				b = o.board[j]; kinds[b.kind] = 1; towns[b.town] = 1; var words: String = o.request(b) + o.title(b) + o.progress(b)
				ok(not b.done and o.have(b) < b.need and b.need >= 1.0 and is_finite(b.need) and not words.contains("%") and str(o.title(b)).length() < 60, "a fair order: " + words)
				if b.kind == "level": ok(g.rules.price_n(b.k, int(b.need) - g.rules.lv[b.k]) <= o.pay(j) / o.n.lean[b.lean] * 0.51 + g.rules.price(b.k), "levels cost less than the order pays")
			ok(towns.size() == 3, "from three towns")
	ok(kinds.size() == 6, "all six kinds turn up: %s" % [kinds.keys()]); ok(slow < 400000, "a full board is worked out quickly: %d ms" % (slow / 1000)); print("three orders at once take %d ms at most" % (slow / 1000))
	# progress of each kind
	g = grown(); o = g.feature("orders"); var r := g.rules
	for q: Array in [["earn", 1000.0, func() -> void: r.earn(1001.0 / r.rate())], ["shifts", 2.0, func() -> void: r.charges = 2.0; g.take_shifts()], ["upgrades", 3.0, func() -> void: r.bank = 1e30; g.buy(0, 3)], ["own", 3.0, func() -> void: r.bank = 1e30; g.buy(1, 25); g.buy(2, 25); g.buy(3, 25)], ["build", 1.0, func() -> void: r.bank = 1e30; g.buy(5, 1)]]:
		o.board[0] = o._order(q[0], 0, 5, q[1], 50); ok(o.have(o.board[0]) == 0.0, "%s starts at nothing" % q[0]); q[2].call(); o.passed(0.1, true); ok(o.board[0].done and o.have(o.board[0]) == o.board[0].need, "%s can be done" % q[0])
	# goodwill: three steps, then slowly on. Nothing it does may lower income or raise a price
	g = grown(); o = g.feature("orders"); r = g.rules
	for plan in 4:
		r.plan = plan
		for t in 12:
			for j in 12:
				var rate := r.rate(); var price := r.price(3); var shift := r.shift_factor; o.board[2] = o._order("shifts", t, 0, 1.0); o.board[2].done = true; ok(o.hand_in(2, true), "taken"); ok(r.rate() >= rate and r.price(3) <= price and r.shift_factor >= shift and is_finite(r.rate()), "goodwill never hurts (plan %d, town %d)" % [plan, t])
	ok(o.price_factor(0) >= 0.35 and o.goodwill[0] == 12 * 6 * 4, "and has a floor"); var kept: float = r.rate(); r.bank = 5.0; ok(kept > 0, "income")
	o.goodwill.fill(0); g.boosts(); o.goodwill[0] = 2; ok(o.step(0) == 0 and o.rate_factor(0) == 1.0, "below the first step"); o.goodwill[0] = 3; ok(o.step(0) == 1 and absf(o.rate_factor(0) - 1.08) < 1e-9 and o.rate_factor(7) == 1.0, "first step"); o.goodwill[0] = 30; ok(absf(o.rate_factor(5) - 1.20) < 1e-9, "third"); o.goodwill[0] = 70; ok(absf(o.rate_factor(5) - 1.21) < 1e-9 and o.step_at(5) == 110, "and on")
	# by day 60 the most a regular player can have, all taken as goodwill
	for t in 11: o.goodwill[t] = 40
	var most := 1.0
	for k in 20: most = maxf(most, o.rate_factor(k))
	ok(most * (1.0 + 0.1 * (o.shift_factor() - 1.0)) / o.price_factor(0) <= 1.54, "goodwill stays modest: rate %.2f, prices %.2f, shifts %.2f" % [most, o.price_factor(0), o.shift_factor()]); o.goodwill[8] = 0
	# rebuilding keeps goodwill and what was finished; the rest gets easier or stays
	for s in 12:
		g = grown(60, 8); o = g.feature("orders"); r = g.rules; o.goodwill[2] = 12; g.boosts(); var was: Array = o.board.duplicate(true); o.board[0].done = true; o.passed(0.0, true); due = o.pay(0); r.life = 1e30; o.board[1].from = 1e30; o.board[2].from = 1e30; ok(g.renew(1 + s % 3), "rebuilt")
		ok(o.goodwill[2] == 12 and absf(o.rate_factor(6) - 1.14) < 1e-9 and o.board[0].done and full(o), "kept over a rebuild"); ok(absf(o.pay(0) / due - 1.0) < 1e-6, "finished work keeps its pay"); for j in [1, 2]: ok(o.board[j].kind != was[j].kind or o.board[j].need <= was[j].need, "never harder"); ok(o.board[j].town == was[j].town, "from the same town")
	# swapping, also in the first week, when few towns are known
	g = grown(); o = g.feature("orders"); g.week_n = 0; for i in 20: o.swaps = 3.0; b = o.board[i % 3]; ok(o.swap(i % 3) and o.board[i % 3].town != b.town and o.board[i % 3].town < 4, "always another town")
	g = grown(); o = g.feature("orders"); b = o.board[1]; ok(o.swap(1) and o.board[1].town != b.town and int(o.swaps) == 2 and o.wait[1] > 0, "another order, another town"); o.swap(1); o.swap(1); b = o.board[1]; ok(not o.swap(1) and same(o.board[1], b), "three, then wait"); o.passed(8 * 3600.0, false); ok(o.swap(1), "one more after eight hours"); o.board[1].done = true; o.swaps = 3.0; ok(not o.swap(1), "nobody swaps away a finished order")
	# away an hour, a day, five weeks: orders wait, progress counts, nothing expires, places do not pile up
	for hours: float in [1.0, 24.0, 35 * 24.0]:
		g = grown(); o = g.feature("orders"); o.board[0].done = true; o.board[1] = o._order("earn", 1, 0, g.rules.rate() * 1800.0); o.board[2] = {}; o.goodwill[0] = 5; var names: Array = o.board.map(func(x: Dictionary) -> String: return x.get("kind", "")); g.last_touch = g.now(); g.last_seen = g.now(); g.skip += hours * 3600.0; g.visit()
		ok(o.board[0].done and o.board[1].done and o.board[0].kind == names[0] and o.goodwill[0] == 5, "%d hours away loses nothing" % hours); o.passed(0.0, true); ok(o.board[2].is_empty() == (hours < 60.0), "the empty place after %d hours" % hours); ok(o.wait.all(func(w: float) -> bool: return w >= 0.0), "no odd waits")
	# saving
	g = grown(); o = g.feature("orders"); o.goodwill[1] = 13; o.swaps = 1.5; o.board[0].done = true; o.passed(0.0, true); g.boosts(); o._count("shifts", 2); ok(g.save(), "saved"); var h := again(g); var p: Variant = h.feature("orders"); ok(same(p.to_dict(), o.to_dict()), "the board comes back as it was"); ok(absf(h.rules.shift_factor - 1.20) < 1e-9, "and so does what goodwill does")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path)); var old := d.duplicate(true); old.erase("play"); write(g, old); h = again(g); p = h.feature("orders"); ok(p.handed == 0 and p.goodwill.max() == 0 and p.ready(), "an older save starts with an empty board"); p.passed(0.0, true); ok(not p.board[0].is_empty() and p.board[1].is_empty() and p.have(p.board[0]) / p.board[0].need > 0.6, "and an easy first order")
	for junk: Variant in [7, "x", [], {board = 3, wait = "a", goodwill = {}, swaps = [], handed = "no"}, {board = [1, {}, {kind = "level", need = -4}], goodwill = ["a", -5, 1e300, null], wait = [1e99, -3], swaps = 99, handed = -9}, {board = [{kind = "dance", need = 3, town = 1}, {kind = "level", need = 3, town = 99, k = 2}, {kind = "earn", need = "x", town = 1}, {kind = "own", need = 2, town = 1}], seen = 4}, {board = [{kind = "level", need = 50, town = 1, k = 77}, {kind = "earn", need = 50, town = 2, have = [], from = "z", title = 88, lean = -7, done = "yes", rate = {}}]}]:
		var x := d.duplicate(true); x.play = {orders = junk}; write(g, x); h = again(g); p = h.feature("orders"); ok(p.board.size() == 3 and p.wait.size() == 3 and p.goodwill.size() == 12 and p.swaps <= 3.0 and p.handed >= 0 and h.rules.rate() >= Rules.new().rate() and is_finite(h.rules.rate()), "damaged orders do no harm: %s" % [junk]); h.visit()
		for i in 5: p.passed(5.0, true)
		for i in 3: if not p.board[i].is_empty(): p.request(p.board[i]); p.title(p.board[i]); p.pay(i)
		ok(h.save(), "and can be saved again")
	# a new character has a board of their own
	g = grown(); o = g.feature("orders"); o.goodwill[0] = 30; g.boosts(); g.reset(); ok(o.handed == 0 and o.goodwill.max() == 0 and o.board.all(func(x: Dictionary) -> bool: return x.is_empty()) and g.rules._boost[0] == 1.0 and not o.ready(), "a new character starts with nothing")
	# the income it adds: a regular player's hours of supplies, taking supplies every time
	var hours_ := 0.0
	for i in 3: hours_ += minf(24.0 / o.n.every_hours[i], 2.0) * o.n.pays_hours[i]
	ok(hours_ / 30.0 <= 0.151, "at most %.1f%% on top of 30 hours a day" % (100.0 * hours_ / 30.0))
	for f: String in [g.path, g.path + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
