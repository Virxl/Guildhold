extends SceneTree
## godot --headless --path . --script res://dev/together.gd -- [who] [features] [seeds] [days] [weeks]     The whole game as somebody would play it, with every feature in use.
## who: half (the first two hours), two, five, rare. features: all, none, or a list with commas. Compare "all" with "none" to see what the features add.
const LOOK := [1, 3, 7, 14, 30, 60, 90, 180]
const VISITS := {two = [10.0, 14.0], five = [3.0, 3.0, 3.0, 5.0, 10.0], rare = [48.0]}
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
var bought := 0
var plans := true        # "alone" among the features: nobody ever makes a plan for the job
func fresh(on: String) -> Game:
	var g := Game.new(data); g.path = "user://together.json"; g.reset()
	if on != "all": g.features = g.features.filter(func(f: Feature) -> bool: return f.id() in on.split(",")); g.boosts()
	return g
func spend(g: Game, once := false) -> void:
	for i in 4000:
		var q := g.rules.best_buy(); if int(q.k) < 0: return
		var n := Panels.buy_count(g.rules, q.k) if once else int(q.n)
		if not g.buy(q.k, n): return
		bought += 1; if once: return
func choices(g: Game) -> void:
	var im: Variant = g.feature("improve")
	if im: for k in Rules.STATIONS: while im.waiting(k) >= 0: im.choose(k, im.waiting(k), randi() % 2)
	var cr: Variant = g.feature("crew"); if cr and cr.opened and not cr.begun: cr.all_best()
	var o: Variant = g.feature("orders")
	if o: for i in 3: if o.board[i].get("done", false): o.hand_in(i, g.now() - g.started > 86400.0 and randi() % 2 == 0)
	var e: Variant = g.feature("events")
	if e and not e.now.is_empty(): if e.take(randi() % 2).is_empty(): e.take(1)
	var h: Variant = g.feature("heist")
	if h and h.ready() and plans: for w in 3: if h.way < 0 or h.hours(h.ways()[w], h.best_team(h.ways()[w]), h.grade()) > h.hours(h.ways()[h.way], h.best_team(h.ways()[h.way]), h.grade()): h.choose(w); h.put_best()
func perks(g: Game) -> void:
	var p: Variant = g.feature("perks"); if not p: return
	while true:
		var can: Array = p.data.perks.filter(func(x: Dictionary) -> bool: return p.can_buy(x))
		if can.is_empty(): return
		can.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return p.price(a) < p.price(b)); p.learn(can[0].id)
func step(g: Game, dt: float) -> void: g.skip += dt; g.advance(g.now())
func half(on: String) -> void:
	var g := fresh(on); var t := 0.0; var last := 0.0; var worst := 0.0; var line := ""; var top := 0; var said := ""
	while t < 7200.0:
		t += 0.5; if fmod(t, 20.0) == 0.0: g.skip += 0.5; g.touch()
		else: step(g, 0.5)
		if t <= 120 and fmod(t, 1.0) == 0.0: g.rules.bank += 1; g.rules.life += 1
		if g.crew_due(): g.crew += 1; g.crew_at = g.now()
		var b := bought; spend(g, true); if bought > b: worst = maxf(worst, t - last); last = t
		choices(g); if g.rules.best > top: top = g.rules.best; line += "  %d at %d:%02d" % [top + 1, int(t) / 60, int(t) % 60]
		if t in [600.0, 1200.0, 1800.0, 3600.0, 7200.0]: said += "  %d min: %d buys, life %s, rate %s, longest wait %ds." % [int(t / 60), bought, Game.fmt(g.rules.life), Game.fmt(g.rules.rate()), int(worst)]
	print(on, ": stations", line, "\n   ", said)
func run(on: String, gaps: Array, days: int) -> Array:
	var g := fresh(on); var h := 0.0; var out := []; var i := randi() % gaps.size(); var top := 0
	for s in 360: step(g, 5.0); g.touch(); spend(g); choices(g); if g.crew_due(): g.crew += 1; g.crew_at = g.now()
	while h < days * 24.0:
		var gap: float = gaps[i % gaps.size()] * randf_range(0.85, 1.15); i += 1; h += gap; step(g, gap * 3600.0); g.touch(); if g.crew_due(true): g.crew = mini(11, g.crew + 3); g.crew_at = g.now()
		g.take_shifts(); choices(g); spend(g); choices(g); spend(g); top = maxi(top, g.rules.best)
		if g.rules.can_renew(): g.renew(3); perks(g); spend(g)
		for s in 40: step(g, 15.0); g.touch(); spend(g); choices(g)        # ten minutes in the yard
		while out.size() < LOOK.size() and LOOK[out.size()] <= days and h >= LOOK[out.size()] * 24.0: out.append([log(g.rules.life) / log(10), top + 1, g.rules.renewals])
	var job: Variant = g.feature("heist"); if job and "weeks" in OS.get_cmdline_user_args(): print("    hours of cash each Sunday: ", job.log_.map(func(e: Dictionary) -> String: return "%.1f %s" % [e.hours, job.ways(e.n)[e.way].trait if e.planned else "alone"]), "  share of all cash: %.4f" % (job.log_.reduce(func(sum: float, e: Dictionary) -> float: return sum + e.cash, 0.0) / g.rules.life))
	return out
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var who: String = a[0] if a.size() > 0 else "two"; var on: String = a[1] if a.size() > 1 else "all"; var seeds := int(a[2]) if a.size() > 2 else 2; var days := int(a[3]) if a.size() > 3 else 60
	plans = not "alone" in on; on = on.trim_suffix(",alone"); seed(5); if who == "half": half(on); quit(); return
	var all := []
	for s in seeds: seed(s + 1); all.append(run(on, VISITS[who], days))
	var line := ""
	for d in all[0].size():
		var v := [0.0, 0.0, 0.0]
		for s in seeds: for j in 3: v[j] += all[s][d][j] / float(seeds)
		line += "  d%d 10^%.1f st %.0f reb %.0f |" % [LOOK[d], v[0], v[1], v[2]]
	print("%-5s %-28s" % [who, on], line); quit()
