extends Feature
## Orders from the towns on the road: at most three open, one for an hour, one for a day, one for a few days. They never run out of time.
## Finishing one is paid in supplies now, or in that town's goodwill, which is kept for good and makes the yard a little better at three steps.
## All the numbers and words are in orders.json.

const KINDS: Array[String] = ["level", "upgrades", "earn", "shifts", "own", "build"]
const SUITS := [["level", "upgrades", "earn", "shifts"], ["level", "upgrades", "earn", "shifts", "own", "build"], ["upgrades", "earn", "shifts", "own", "build"]]        # what fits an hour, a day, a few days
const MOST := 1000000

var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/orders.json"))
var n: Dictionary = data.rules
var ui: Dictionary = data.ui
var board: Array = [{}, {}, {}]              # {kind, town, k, need, have, from, title, lean, done, rate}; {} is an empty place
var wait: Array[float] = [0.0, 0.0, 0.0]     # seconds until a place may be filled again, counted from when its last order came
var swaps := 3.0
var goodwill: Array[int] = []
var handed := 0                              # orders handed in, ever
var seen := false                            # the board has been looked at
var last_kind := ""
# only while the panel is open
var choosing := -1
var towns_open := false
var said := ""


func id() -> String: return "orders"


func reset() -> void:
	board = [{}, {}, {}]; wait = [0.0, 0.0, 0.0]; swaps = float(n.swaps); goodwill.resize(12); goodwill.fill(0); handed = 0; seen = false; last_kind = ""; choosing = -1; towns_open = false; said = ""


func to_dict() -> Dictionary: return {board = board, wait = wait, swaps = swaps, goodwill = goodwill, handed = handed, seen = seen}


func from_dict(d: Dictionary) -> void:
	reset(); swaps = clampf(Game._n(d, "swaps", n.swaps), 0.0, n.swaps); handed = clampi(int(Game._n(d, "handed", 0)), 0, MOST); seen = d.get("seen") is bool and d.seen
	if d.get("goodwill") is Array: for i in mini(12, d.goodwill.size()): goodwill[i] = clampi(int(_num(d.goodwill[i])), 0, MOST)
	if d.get("wait") is Array: for i in mini(3, d.wait.size()): wait[i] = clampf(_num(d.wait[i]), 0.0, float(n.every_hours[i]) * 3600.0)
	if d.get("board") is Array: for i in mini(3, d.board.size()): if d.board[i] is Dictionary: board[i] = _read(d.board[i])


static func _num(v: Variant) -> float: return float(v) if (v is float or v is int) and is_finite(float(v)) else 0.0


## An order from the save file, or an empty place if anything about it is wrong.
func _read(o: Dictionary) -> Dictionary:
	var kind := str(o.get("kind", "")); var need := Game._n(o, "need", 0.0); var at := {town = int(Game._n(o, "town", -1)), k = int(Game._n(o, "k", 0)), title = int(Game._n(o, "title", 0)), lean = int(Game._n(o, "lean", 1)), min_level = int(Game._n(o, "min_level", 25))}
	if kind not in KINDS or need < 1.0 or at.town < 0 or at.town > 11 or at.k < 0 or at.k >= Rules.STATIONS: return {}
	return {kind = kind, town = at.town, k = at.k, need = need, have = maxf(0.0, Game._n(o, "have", 0.0)), from = maxf(0.0, Game._n(o, "from", game.rules.life)), title = clampi(at.title, 0, 1), lean = clampi(at.lean, 0, 2), min_level = maxi(1, at.min_level), done = o.get("done") is bool and o.done, rate = maxf(0.0, Game._n(o, "rate", 0.0))}


# ---- what goodwill gives

func step(t: int) -> int:
	var s := 0
	for g: float in n.steps: if goodwill[t] >= int(g): s += 1
	return s + int((goodwill[t] - int(n.steps[-1])) / float(n.further)) if s == n.steps.size() else s
func step_at(s: int) -> int: return int(n.steps[s - 1]) if s <= n.steps.size() else int(n.steps[-1]) + (s - n.steps.size()) * int(n.further)
func percent(t: int, s: int) -> int:
	if s <= 0: return 0
	var row: Array = n[data.towns[t].gives]; var p := int(row[mini(s, row.size()) - 1]) + maxi(0, s - row.size()) * int(n.further_pct)
	return mini(p, 40) if data.towns[t].gives == "price" else p
static func _small(s: String) -> String: return s.left(1).to_lower() + s.substr(1)
func effect(t: int, s: int) -> String: return str(data.towns[t].text) % percent(t, s)
func _all(gives: String, k := -1) -> float:
	var f := 1.0
	for t in 12:
		var w: Dictionary = data.towns[t]
		if w.gives == gives and goodwill[t] > 0 and (k < 0 or not w.has("stations") or float(k) in w.stations): f *= 1.0 + percent(t, step(t)) / 100.0 * (-1.0 if gives == "price" else 1.0)
	return f
func rate_factor(k: int) -> float: return _all("rate", k) * _all("all")
func price_factor(_k: int) -> float: return _all("price")
func shift_factor() -> float: return _all("shift")


# ---- the board

## There is a board once five of the crew are here, and never in the first minutes.
func ready() -> bool: return handed > 0 or board.any(func(o: Dictionary) -> bool: return not o.is_empty()) or (game.crew >= int(n.crew) and game.now() - game.started >= float(n.after_minutes) * 60.0)
func waiting() -> int: return board.filter(func(o: Dictionary) -> bool: return o.get("done", false)).size()
func mark(where: String) -> bool: return where == "company" and ready() and (waiting() > 0 or not seen)


func passed(seconds: float, here: bool) -> void:
	if not ready(): return
	for i in 3: wait[i] = maxf(0.0, wait[i] - seconds)
	swaps = minf(float(n.swaps), swaps + seconds / 3600.0 / float(n.swap_hours)); _check()
	if here: _fill()


func bought(_k: int, many: int) -> void: _count("upgrades", many)
func shifts(count: int) -> void: _count("shifts", count)
func week(_w: Dictionary) -> void: _check()


func _count(kind: String, many: int) -> void:
	for o: Dictionary in board: if o.get("kind", "") == kind: o.have += many
	_check()


func have(o: Dictionary) -> float:
	if o.done: return o.need
	match o.kind:
		"level": return game.rules.lv[o.k]
		"build": return minf(1.0, game.rules.lv[o.k])
		"own": return _at_level(game.rules.lv, o.min_level)
		"earn": return maxf(0.0, game.rules.life - o.from)
	return o.have


static func _at_level(lv: Array, level: int) -> int: return lv.filter(func(l: int) -> bool: return l >= level).size()


## Once finished it stays finished, and its pay never falls below what the yard was making then.
func _check() -> void:
	for o: Dictionary in board:
		if o.is_empty(): continue
		if not o.done and have(o) >= o.need: o.done = true
		if o.done: o.rate = maxf(o.rate, game.rules.rate())


func rebuilt() -> void:
	_check()
	# the stations are back at the start: what is still open may get easier, never harder
	var plans := {}
	for i in 3:
		var o: Dictionary = board[i]
		if o.is_empty() or o.done or o.kind not in ["level", "own", "build"]: continue
		if not plans.has(i): plans[i] = _plan(float(n.hours[i]))
		var then: Array = plans[i].then; var reach := float(_at_level(then, o.min_level)) if o.kind == "own" else float(then[o.k])
		if reach >= o.need: continue
		if o.kind == "level" and reach >= 2.0: o.need = reach
		elif o.kind == "own" and reach >= 1.0: o.need = reach
		else: board[i] = _make(i, o.town, "", plans[i], ["earn"])


## One at a time: the first order alone, then the one for a day, and the long one after that.
func _fill() -> void:
	for i in 3:
		if not board[i].is_empty() or wait[i] > 0.0 or (i == 1 and handed < 1) or (i == 2 and handed < 3 and (handed < 1 or game.now() - game.started < 86400.0)): continue
		board[i] = _first() if i == 0 and handed == 0 else _make(i); wait[i] = float(n.every_hours[i]) * 3600.0; _check(); return


## The very first is nearly finished when it comes: a level or two more of whatever is cheapest.
func _first() -> Dictionary:
	var r := game.rules; var k := 0
	for i in r.best + 1: if r.lv[i] >= 3 and (r.lv[k] < 3 or r.price(i) < r.price(k)): k = i
	return _order("level", _town(-1), k, r.lv[k] + 2.0)


func _order(kind: String, town: int, k: int, need: float, min_level := 25) -> Dictionary: return {kind = kind, town = town, k = k, need = need, have = 0.0, from = game.rules.life, title = randi() % 2, lean = 1, min_level = min_level, done = false, rate = 0.0}


## Towns you have built for, and the next ones on the road. Each has one order on the board at most.
func _town(not_this: int) -> int:
	var pool: Array[int] = []
	for t in mini(12, game.week_n + int(n.towns_ahead)): if t != not_this and not board.any(func(o: Dictionary) -> bool: return o.get("town", -1) == t): pool.append(t); if t == game.week_n % 12: pool.append(t)
	if pool.is_empty(): return maxi(0, not_this)
	return pool[randi() % pool.size()] if handed > 0 else game.week_n % 12


## What this yard would do in some hours if it only bought what is advised: the measure for every request.
func _plan(hours: float) -> Dictionary:
	var r := Rules.new(); r.set_boosts(game.rules._boost, game.rules._cheaper); r.plan2 = game.rules.plan2; r.from_dict(game.rules.to_dict()); var out := {ups = 0}; _spend(r, out)
	out.now = Array(r.lv); out.best = r.best; out.rate = r.rate(); out.r = Rules.new(); out.r.set_boosts(r._boost, r._cheaper); out.r.plan2 = r.plan2; out.r.from_dict(r.to_dict()); out.ups = 0; var was := r.life; var parts := maxi(1, roundi(hours / float(n.visit_every)))
	for i in parts: r.earn(hours * 3600.0 / parts); _spend(r, out)
	out.then = Array(r.lv); out.top = r.best; out.earned = r.life - was; return out


func _spend(r: Rules, out: Dictionary) -> void:
	for i in 150:
		var q := r.best_buy()
		if int(q.k) < 0 or not r.buy(q.k, q.n): return
		out.ups += int(q.n)


## An order for one place on the board, sized to what the yard can do in that time.
func _make(i: int, town := -1, not_kind := "", p := {}, only := []) -> Dictionary:
	if town < 0: town = _town(-1)
	if p.is_empty(): p = _plan(float(n.hours[i]))
	var kinds: Array = (only if not only.is_empty() else SUITS[i]).duplicate(); kinds.shuffle(); var late: Array = kinds.filter(func(q: String) -> bool: return q in [last_kind, not_kind] or board.any(func(o: Dictionary) -> bool: return o.get("kind", "") == q)); kinds = kinds.filter(func(q: String) -> bool: return q not in late and q != "earn") + ["earn"] + late
	if "earn" not in late and randf() < 0.3: kinds.erase("earn"); kinds.push_front("earn")
	for kind: String in kinds:
		var o := _try(kind, i, town, p)
		if not o.is_empty(): o.lean = randi() % 3; last_kind = kind; return o
	return _order("earn", town, 0, _neat(maxf(10.0, p.earned * float(n.aim))))


func _try(kind: String, i: int, town: int, p: Dictionary) -> Dictionary:
	var r: Rules = p.r; var aim := float(n.aim); var out := {}
	match kind:
		"earn": out = _order(kind, town, 0, _neat(maxf(10.0, p.earned * aim)))
		"upgrades":
			var ups := int(p.ups * aim); ups = mini(ups if ups < 10 else ups - ups % 5, [50, 150, 300][i])
			if ups >= [3, 8, 15][i]: out = _order(kind, town, 0, ups)
		"shifts":
			var c: int = mini(int(game.rules.charges), 3) if i == 0 else [0, 5, 14][i]
			if c >= 1: out = _order(kind, town, 0, c)
		"build":
			var k: int = p.best + 1 if i == 1 else maxi(p.best + 1, p.top - 1)
			if k <= p.top and k < Rules.STATIONS: out = _order(kind, town, k, 1.0)
		"own":
			var fits := []
			for level: int in [100, 75, 50, 25, 10]:
				var had := _at_level(p.now, level); var will := mini(_at_level(p.then, level), had + i)
				if will > had and will >= 2: fits.append([will, level])
			if not fits.is_empty(): var f: Array = fits[randi() % mini(2, fits.size())]; out = _order(kind, town, 0, f[0], f[1])
		"level":        # any station you own, also one the advice passes over; it never costs more than a part of what the order pays
			var budget: float = p.rate * pay_hours(i) * 3600.0 * float(n.cost_share); var fits := []
			for k in range(p.best + 1):
				if p.now[k] < 1: continue
				var many := 0
				while many < 25 and r.price_n(k, many + 1) <= budget: many += 1
				var to: int = p.now[k] + many; var full := to - to % 25
				if full > p.now[k] + 1: to = full
				elif to - to % 5 > p.now[k] + 1: to -= to % 5
				if to >= p.now[k] + [2, 4, 8][i]: fits.append([k, to])
			if not fits.is_empty(): var f: Array = fits[randi() % fits.size()]; out = _order(kind, town, f[0], f[1])
	return {} if out.is_empty() or have(out) >= out.need else out


## Two figures, so the number reads well.
static func _neat(x: float) -> float: var p := pow(10.0, floorf(log(x) / log(10.0)) - 1.0); return maxf(1.0, floorf(x / p) * p)


# ---- pay

## Hours of supplies an order of this size pays. A yard that has only just begun gets less, so the first hour keeps its pace.
func pay_hours(i: int, lean := 1) -> float: return minf(float(n.pays_hours[i]), float(n.pay_by_age) * maxf(0.0, game.now() - game.started) / 3600.0) * float(n.lean[lean])
func pay(i: int) -> float: return Rules._mul(maxf(board[i].rate, game.rules.rate()), pay_hours(i, board[i].lean) * 3600.0)


## Hand in a finished order for supplies, or for goodwill. Nothing happens if it is not finished.
func hand_in(i: int, for_goodwill: bool) -> bool:
	var o: Dictionary = board[i]
	if not o.get("done", false): return false
	var town: String = game.content.weeks[o.town].town
	if for_goodwill:
		var was := step(o.town); goodwill[o.town] = mini(MOST, goodwill[o.town] + int(n.goodwill[i])); game.boosts(); var s := step(o.town)
		said = ui.thanks_step % [town, goodwill[o.town], _small(effect(o.town, s))] if s > was else ui.thanks % [town, goodwill[o.town]]
	else: var sum := pay(i); game.rules._credit(sum); said = ui.paid % [town, Game.fmt(sum)]
	board[i] = {}; handed += 1; _check(); _fill(); return true


## Send one back for another of the same size, from another town if there is one.
func swap(i: int) -> bool:
	if swaps < 1.0 or board[i].is_empty() or board[i].done: return false
	var o: Dictionary = board[i]; swaps -= 1.0; board[i] = _make(i, _town(o.town), o.kind); _check(); said = ""; return true


# ---- words

func title(o: Dictionary) -> String:
	var town: String = game.content.weeks[o.town].town; var t: Dictionary = data.towns[o.town]
	if o.kind in ["level", "build"]: return "%s needs %s" % [town, data.needs[o.k]]
	return "%s %s" % [town, t.hands if o.kind == "shifts" else t.works[o.title]]
func _station(k: int) -> String: var s: String = game.content.stations[k].name; return s.replace("The ", "the ") if s.begins_with("The ") else "the " + s.left(1).to_lower() + s.substr(1)
func request(o: Dictionary) -> String:
	match o.kind:
		"level": return data.ask.level % [_station(o.k), int(o.need)]
		"build": return data.ask.build % _station(o.k)
		"own": return data.ask.own % [int(o.need), o.min_level]
		"earn": return data.ask.earn % Game.fmt(o.need)
		"shifts": if o.need < 2.0: return data.ask.shifts1
	return data.ask[o.kind] % int(o.need)
func progress(o: Dictionary) -> String:
	var h := minf(have(o), o.need); if o.kind == "build": return ""
	return "$%s of $%s" % [Game.fmt(h), Game.fmt(o.need)] if o.kind == "earn" else "%d of %d" % [int(h), int(o.need)]
static func about(hours: float) -> String:
	var m := roundi(hours * 60.0)
	return "%d minute%s" % [maxi(1, m), "" if m <= 1 else "s"] if m < 90 else (("%.1f" % hours).trim_suffix(".0") + " hours")
static func _soon(s: float) -> String: return "%d min" % maxi(1, ceili(s / 60.0)) if s < 3600.0 else "%d h" % ceili(s / 3600.0)


# ---- the tab in the company panel

func panel(where: String, box: Control, panels: Panels) -> void:
	if where != "company" or panels.tab != 2 or not ready(): return
	if not panels.visible: choosing = -1; towns_open = false; said = ""        # freshly opened
	seen = true
	var again := func() -> void: panels.open("company")
	if towns_open: _towns(box, panels, again); return
	if said != "": box.add_child(Kit.wrap(said, 14, Pal.GOOD))
	var none := true
	for i in 3:
		if board[i].is_empty(): continue
		if not none: box.add_child(Kit.rule())
		none = false; _row(i, box, panels, again)
	var shown := _shape()
	panels.live.append(func() -> void: if panels.kind == "company" and panels.tab == 2 and _shape() != shown: again.call_deferred())
	var foot := Kit.text("", 13, Pal.FAINT); box.add_child(foot)
	var line := func() -> void: foot.text = _foot(none)
	line.call(); panels.live.append(line)
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if goodwill.any(func(g: int) -> bool: return g > 0): var b := Kit.link(ui.towns); b.pressed.connect(func() -> void: towns_open = true; again.call()); box.add_child(b)


## Changes when a row has to be drawn again.
func _shape() -> String: return ",".join(board.map(func(o: Dictionary) -> String: return "" if o.is_empty() else "%s%d%d%s%s" % [o.kind, o.town, int(o.need), o.done, swaps >= 1.0]))


func _foot(empty: bool) -> String:
	var next := -1.0
	for i in 3: if board[i].is_empty() and wait[i] > 0.0 and (next < 0.0 or wait[i] < next): next = wait[i]
	if empty: return ui.all_done % _soon(maxf(60.0, next))
	if handed == 0: return ui.never
	return ((ui.next % _soon(next) + "  ") if next > 0.0 else "") + (ui.swaps % int(swaps) if swaps >= 1.0 else ui.swaps_none % _soon((1.0 - swaps) * float(n.swap_hours) * 3600.0))


func _row(i: int, box: Control, panels: Panels, again: Callable) -> void:
	var o: Dictionary = board[i]; var v := Kit.col(3); var h := Kit.row(8); box.add_child(v)
	var name_ := Kit.text(title(o), 15, Pal.CREAM, "bold"); h.add_child(name_); h.add_child(Kit.push()); h.add_child(Kit.text(ui.sizes[i], 13, Pal.FAINT)); v.add_child(h)
	var q := Kit.row(8); q.add_child(Kit.text(request(o), 14, Pal.CREAM.darkened(0.06))); q.add_child(Kit.push()); var sum := Kit.text("", 13, Pal.MUTED); q.add_child(sum); v.add_child(q)
	var thin := Kit.Thin.new(3.0, Pal.GOOD if o.done else Color("a99287")); v.add_child(Kit.gap(0, 1)); v.add_child(thin)
	var bar := func() -> void: sum.text = progress(o); thin.put(have(o) / maxf(1.0, o.need))
	bar.call(); panels.live.append(bar)
	if choosing == i and o.done: _choice(i, v, panels, again); return
	var f := Kit.row(8); var line := Kit.text("", 13, Pal.MUTED); f.add_child(line); f.add_child(Kit.push()); v.add_child(f)
	var pays := func() -> void: line.text = ui.pays % [Game.fmt(pay(i)), int(n.goodwill[i])]
	pays.call(); panels.live.append(func() -> void: if board[i] == o: pays.call())
	if o.done:
		var b := Kit.button(ui.hand_in, "go"); b.pressed.connect(func() -> void: game.touch(); choosing = i; said = ""; again.call()); f.add_child(b)
	elif swaps >= 1.0 and handed > 0:
		var b := Kit.link(ui.swap); b.tooltip_text = ui.swap_tip; b.pressed.connect(func() -> void: game.touch(); swap(i); again.call()); f.add_child(b)


## Finished: supplies now, or goodwill for good.
func _choice(i: int, v: Control, panels: Panels, again: Callable) -> void:
	var o: Dictionary = board[i]; var town: String = game.content.weeks[o.town].town; var g := goodwill[o.town] + int(n.goodwill[i]); var s := step(o.town); v.add_child(Kit.gap(0, 3))
	var up := g >= step_at(s + 1); var after := s + 1
	while g >= step_at(after + 1): after += 1
	var words: String = ui.good_now % _small(effect(o.town, after)) if up else ui.good_at % [g, town, step_at(after), _small(effect(o.town, after))]
	for good in [false, true]:
		var b := _card(ui.good % [int(n.goodwill[i]), town] if good else ui.take % Game.fmt(pay(i)), words if good else ui.take_line % about(pay_hours(i, o.lean) * maxf(1.0, o.rate / maxf(0.001, game.rules.rate()))), panels)
		b.pressed.connect(func() -> void: game.touch(); choosing = -1; hand_in(i, good); again.call()); v.add_child(b)


## A card whose second line may run over two lines.
func _card(head: String, line: String, _panels: Panels) -> Button:
	var b := Button.new(); Kit.card(b, false); b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; var t := Kit.col(1); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.add_child(Kit.text(head, 15, Pal.CREAM, "bold")); t.add_child(Kit.wrap(line, 13, Pal.MUTED))
	var m := Kit.pad(t, 14, 8, 14, 9); m.mouse_filter = Control.MOUSE_FILTER_IGNORE; m.set_anchors_preset(Control.PRESET_FULL_RECT); b.add_child(m); m.minimum_size_changed.connect(func() -> void: b.custom_minimum_size.y = m.get_combined_minimum_size().y); b.custom_minimum_size = Vector2(0, 62); return b


## What each town's goodwill does, for the towns that have any.
func _towns(box: Control, panels: Panels, again: Callable) -> void:
	box.add_child(Kit.wrap(ui.towns_line, 14, Pal.MUTED)); var list := Kit.col(9); var many := 0
	for t in 12:
		if goodwill[t] < 1: continue
		many += 1; var s := step(t); var v := Kit.col(2); var h := Kit.row(8); h.add_child(Kit.text(game.content.weeks[t].town, 15, Pal.CREAM, "bold")); h.add_child(Kit.push()); h.add_child(Kit.text(ui.town_next % [goodwill[t], step_at(s + 1)], 13, Pal.MUTED)); v.add_child(h)
		var thin := Kit.Thin.new(3.0, Color("a99287")); thin.put(goodwill[t] / float(step_at(s + 1))); v.add_child(thin)
		if s > 0: v.add_child(Kit.wrap(effect(t, s), 13, Pal.GOOD))
		v.add_child(Kit.wrap(ui.at % [step_at(s + 1), _small(effect(t, s + 1))] if s == 0 else ui.at_more % [step_at(s + 1), percent(t, s + 1)], 13, Pal.FAINT)); list.add_child(v)
	box.add_child(panels._scroll(list, minf(72.0 * many, panels.room)))
	var b := Kit.link(ui.back); b.pressed.connect(func() -> void: towns_open = false; again.call()); box.add_child(b)
