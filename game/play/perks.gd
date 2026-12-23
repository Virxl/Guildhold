class_name Perks extends Feature
## Lasting perks, bought with the experience that every rebuild earns. All numbers and words are in perks.json.
## Experience is never stored: it is what your rebuilds have earned, less what your perks cost. So it cannot be lost, and a save cannot spoil it.

var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/perks.json"))
var levels := {}                # perk id: how many levels you have
var worked := 0.0               # seconds spent at the yard since the last rebuild
var gone := 0.0                 # and seconds away
var second := 0                 # the plan picked as the second one, for the next rebuild
var looked := 0                 # how many rebuilds there had been when the list was last opened
var tab := 0
var waiting := 1                # shifts that would be sent now
var _wide := 0                  # stations at wide_level or higher
var _deep := 0                  # stations at deep_level or higher, one bit each


func id() -> String: return "perks"


func reset() -> void:
	levels.clear(); worked = 0.0; gone = 0.0; second = 0; looked = 0; tab = 0; waiting = 1
	for p: Dictionary in data.perks: levels[p.id] = 0
	apply(game.rules); _count()


func to_dict() -> Dictionary: return {levels = levels, worked = worked, gone = gone, plan2 = game.rules.plan2, looked = looked, charges = game.rules.charges}


func from_dict(d: Dictionary) -> void:
	reset(); var had: Dictionary = d.levels if d.get("levels") is Dictionary else {}; var r := game.rules
	for p: Dictionary in data.perks: levels[p.id] = clampi(int(Game._n(had, p.id, 0)), 0, p.price.size())
	if left() < 0: for k: String in levels: levels[k] = 0        # prices have changed, or the save is damaged: all of it is yours to spend again
	worked = maxf(0.0, Game._n(d, "worked", 0.0)); gone = maxf(0.0, Game._n(d, "gone", 0.0)); looked = clampi(int(Game._n(d, "looked", 0)), 0, r.renewals)
	var two := int(Game._n(d, "plan2", 0)); r.plan2 = two if r.renewals > 0 and two in [1, 2, 3] and two != r.plan else 0
	apply(r)
	# The rules let in no more than the ordinary number of shifts when they load.
	var most := r.shift_room; var most_ever: Variant = perk("room").value[-1]; r.shift_room = float(most_ever); r.charges = maxf(r.charges, Game._n(d, "charges", 0.0)); r.shift_room = most
	_count()


# ---- experience

func perk(id_: String) -> Dictionary:
	for p: Dictionary in data.perks: if p.id == id_: return p
	return {}
func earned() -> int: return int(data.experience) * game.rules.renewals
func spent(line := "") -> int:
	var n := 0
	for p: Dictionary in data.perks: if line == "" or p.line == line: for i in int(levels[p.id]): n += int(p.price[i])
	return n
func left() -> int: return earned() - spent()
func full(p: Dictionary) -> bool: return int(levels[p.id]) >= p.price.size()
func price(p: Dictionary) -> int: return 0 if full(p) else int(p.price[int(levels[p.id])])
func open(p: Dictionary) -> bool: return int(levels[p.id]) > 0 or (spent(p.line) >= int(p.opens) and game.rules.renewals >= int(p.get("rebuilds", 0)))
func can_buy(p: Dictionary) -> bool: return not full(p) and open(p) and price(p) <= left()


func learn(id_: String) -> bool:
	var p := perk(id_)
	if p.is_empty() or not can_buy(p): return false
	levels[id_] = int(levels[id_]) + 1; _changed(); return true


## Every perk back, for nothing, whenever a rebuild is ready.
func can_refund() -> bool: return spent() > 0 and game.rules.can_renew()
func refund() -> bool:
	if not can_refund(): return false
	for k: String in levels: levels[k] = 0
	second = 0; _changed(); return true


func _changed() -> void: apply(game.rules); _count(); game.boosts()


# ---- what they do

func value(id_: String) -> float: return float(perk(id_).value[int(levels[id_])])


func apply(r: Rules) -> void:
	r.start_hours = value("start"); r.full_hours = value("full"); r.shift_room = value("room"); r.long_bonus = value("long") / 100.0; r.start_built = int(value("built")); r.keep_share = value("keep") / 100.0


func rate_factor(k: int) -> float: return _factor(k, _wide, _deep)
func _factor(k: int, wide: int, deep: int) -> float: return (1.0 + value("wide") / 100.0 * wide) * (1.0 + (value("deep") / 100.0 if deep & (1 << k) else 0.0))
func shift_factor() -> float: return 1.0 + value("first") / 100.0 * minf(waiting, float(data.first_count)) / waiting


## Which stations have passed the two marks. True if that has changed.
func _count() -> bool:
	var was := [_wide, _deep, waiting]; var m := _marks(game.rules); _wide = m.x; _deep = m.y; waiting = maxi(1, int(game.rules.charges)); return was != [_wide, _deep, waiting]
func _marks(r: Rules) -> Vector2i:
	var wide := 0; var deep := 0
	for k in Rules.STATIONS:
		if r.lv[k] >= int(data.wide_level): wide += 1
		if r.lv[k] >= int(data.deep_level): deep |= 1 << k
	return Vector2i(wide, deep)


func bought(_k: int, _n: int) -> void: if _count(): game.boosts()
func shifts(_count_: int) -> void: if _count(): game.boosts()
func rebuilt() -> void:
	game.rules.plan2 = second if second != game.rules.plan and int(levels.second) > 0 else 0; second = 0; worked = 0.0; gone = 0.0; _count()


func fresh_left() -> float: return maxf(0.0, value("fresh") * 60.0 - worked)
func night_left() -> float: return maxf(0.0, value("night") * 3600.0 - gone)


func passed(seconds: float, _here: bool) -> void:
	var r := game.rules; var here := clampf(float(data.here_seconds) - (game.last_seen - game.last_touch), 0.0, seconds)        # only the first minutes after you last did something
	if here > 0.0: at_work(here)
	if seconds > here: away(seconds - here)
	var n := maxi(1, int(minf(maxf(r.shift_room, r.charges), r.charges + seconds / 14400.0 + 1e-9)))
	if n != waiting: waiting = n; game.boosts()


## Time you spend at the yard yourself.
func at_work(here: float) -> void:
	var r := game.rules; var extra := minf(here, fresh_left())
	if extra > 0.0: r.earn(extra * (float(data.fresh_factor) - 1.0))
	worked += here; r.charges += here / 14400.0 * value("quick") / 100.0


## Time the yard runs without you.
func away(seconds: float) -> void:
	var extra := minf(seconds, night_left()); gone += seconds
	if extra > 0.0: game.rules.earn(extra * (float(data.night_factor) - 1.0))


# ---- how long until you are back where you were

## Seconds of staying and buying until the yard makes as much as it does now, after rebuilding with these plans. Played through with the real rules.
func way_back(plan: int, plan2 := 0) -> float:
	var r := Rules.new(); r.from_dict(game.rules.to_dict()); r.plan2 = game.rules.plan2; var goal := game.rules.rate(); var a := PackedFloat64Array(); var c := game.rules._cheaper
	for k in Rules.STATIONS: a.append(game.rules._boost[k] / rate_factor(k))        # what the other features give stays
	var m := Vector2i(-1, -1); apply(r); r.set_boosts(game.rules._boost, c)
	if not r.renew(plan): return -1.0
	r.plan2 = plan2; var t := 0.0; var good := value("fresh") * 60.0; var more := float(data.fresh_factor)
	for i in 6000:
		var now := _marks(r)
		if now != m:
			m = now; var b := PackedFloat64Array()
			for k in Rules.STATIONS: b.append(a[k] * _factor(k, m.x, m.y))
			r.set_boosts(b, c)
		if r.rate() >= goal: return t
		var q := r.best_buy(); var short := float(q.cost) - r.bank
		if short > 0.0:
			var wait := short / r.rate(); var fast := minf(wait / more, maxf(0.0, good - t)); r.earn(wait + 1e-6); t += fast + (wait - fast * more)
		if not r.buy(q.k, q.n): r.earn(1.0); t += 1.0
	return -1.0


## The shortest and the longest way back over the plans you can pick, in words. Worked out one plan a frame, so that opening the panel never stutters.
func say_way_back(l: Label) -> void:
	l.text = data.words.back_wait; var two := int(levels.second) > 0; var low := INF; var high := 0.0; var tree := l.get_tree()
	for q: Array in ([[1, 2], [1, 3], [2, 3]] if two else [[1, 0], [2, 0], [3, 0]]):
		if tree: await tree.process_frame
		if not is_instance_valid(l): return
		var t := way_back(q[0], q[1])
		if t < 0.0: l.text = data.words.back_far; return
		low = minf(low, t); high = maxf(high, t)
	l.text = back_words(low, high)


func back_words(low: float, high: float) -> String:
	if high < 60.0: return data.words.back_now
	var a := about(low); var b := about(high); return data.words.back_one % b if a == b or low < 60.0 else data.words.back % [a.trim_suffix(" hours") if b.ends_with("hours") else a.trim_suffix(" minutes"), b]
static func about(s: float) -> String:
	if s < 5400.0: var m := int(maxf(1.0, snappedf(s / 60.0, 5.0 if s > 600.0 else 1.0))); return "%d minute%s" % [m, "" if m == 1 else "s"]
	return "%d hours" % int(roundf(s / 3600.0))


# ---- the screen

func mark(where: String) -> bool: return where == "yard" and looked < game.rules.renewals and data.perks.any(can_buy)


func panel(where: String, box: Control, panels: Panels) -> void:
	match where:
		"yard": if game.rules.renewals > 0: _yard(box, panels)
		"rebuild": if game.rules.renewals > 0: _before(box, panels)
		"perks": _list(box, panels)


## One quiet line under the stations.
func _yard(box: Control, panels: Panels) -> void:
	for c in box.get_children(): if c is ScrollContainer and c.custom_minimum_size.y > 240.0: c.custom_minimum_size.y -= 44.0        # room for the line
	var h := Kit.row(8); var t := Kit.text("", 13, Pal.MUTED); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(t); var b := Kit.button(data.words.perks, "soft" if data.perks.any(can_buy) else "quiet"); b.pressed.connect(func() -> void: panels.open("perks")); h.add_child(b); box.add_child(h)
	var say := func() -> void: t.text = _status()
	say.call(); panels.live.append(say)


func _status() -> String:
	var w: Dictionary = data.words
	if data.perks.any(can_buy): return w.to_spend % left()
	if fresh_left() > 0.0: return w.fresh % ceili(fresh_left() / 60.0)
	if night_left() > 0.0: return w.night % about(night_left())
	return w.next % left()


func _before(box: Control, panels: Panels) -> void:
	var b := Kit.link(data.words.look % left() if data.perks.any(can_buy) else data.words.look_only); b.pressed.connect(func() -> void: panels.open("perks")); box.add_child(b)


## One line of perks at a time.
func _list(box: Control, panels: Panels) -> void:
	var w: Dictionary = data.words; var r := game.rules; looked = r.renewals; panels._head(w.perks, w.head % [left(), int(data.experience)])
	var tabs := Kit.row(6); box.add_child(tabs)
	for i in data.lines.size():
		var b := Kit.button(data.lines[i].name, "quiet", 14); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size.y = 36; b.pressed.connect(func() -> void: tab = i; panels.open("perks")); Kit.card(b, tab == i); b.add_theme_color_override("font_color", Pal.CREAM if tab == i else Pal.MUTED); tabs.add_child(b)
	var line: Dictionary = data.lines[tab]; box.add_child(Kit.wrap(line["for"], 13, Pal.MUTED)); var list := Kit.col(0); box.add_child(list); var first := true
	for p: Dictionary in data.perks:
		if p.line != line.id: continue
		if not first: list.add_child(Kit.rule())
		first = false; list.add_child(Kit.pad(_row(p, panels), 0, 10, 0, 10))
		if not open(p): break        # only the next one, not a list of locks
	var ready_ := r.can_renew(); box.add_child(Kit.rule()); var h := Kit.row(8); box.add_child(h)
	var back := Kit.link(w.back_rebuild if ready_ else w.back_yard); back.pressed.connect(func() -> void: panels.open("rebuild" if ready_ else "yard")); h.add_child(back); h.add_child(Kit.push())
	if can_refund(): var b := Kit.button(w.refund % spent(), "quiet"); b.pressed.connect(func() -> void: panels.wants.emit("perk", ""); if refund(): panels.open("perks")); h.add_child(b)
	elif spent() > 0: var t := Kit.text(w.refund_later, 13, Pal.FAINT); t.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(t)
	panels.live.append(func() -> void: if r.can_renew() != ready_: panels.open.call_deferred("perks"))


func _row(p: Dictionary, panels: Panels) -> Control:
	var w: Dictionary = data.words; var n := int(levels[p.id]); var h := Kit.row(12); var t := Kit.col(2); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(t); var top := Kit.row(8); t.add_child(top); top.add_child(Kit.text(p.name, 15, Pal.CREAM if open(p) else Pal.MUTED, "bold"))
	if n > 0 and p.price.size() > 1: top.add_child(Kit.text(w.level % [n, p.price.size()], 13, Pal.FAINT))
	t.add_child(Kit.wrap(says(p), 13, Pal.MUTED if open(p) else Pal.FAINT))
	if not open(p): t.add_child(Kit.wrap(_opens(p), 13, Pal.MUTED)); return h
	if full(p): var s := Kit.row(6); s.add_child(Kit.Tick.new()); s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; s.add_child(Kit.text(w.done, 13, Pal.MUTED)); h.add_child(s); return h
	var b := Kit.Buy.new(); b.custom_minimum_size.x = 118; b.put(w.learn if n == 0 else w.more, w.cost % price(p), "soft" if can_buy(p) else "wait"); b.tooltip_text = "" if can_buy(p) else w.short % [price(p) - left()]
	b.pressed.connect(func() -> void: panels.wants.emit("perk", p.id); if learn(p.id): panels.open("perks")); h.add_child(b); return h


func _opens(p: Dictionary) -> String:
	if game.rules.renewals < int(p.get("rebuilds", 0)): return data.words.opens_rebuilds % [int(p.rebuilds), game.rules.renewals]
	return data.words.opens_spent % (int(p.opens) - spent(p.line))


## What it does, in numbers: now, and with one more level.
func says(p: Dictionary) -> String:
	var n := int(levels[p.id]); var a := _num(p.value[n]); var b := _num(p.value[mini(n + 1, p.value.size() - 1)])
	if n == 0 and b == "1" and p.has("one"): return p.one
	return p.says % (b if a == b or float(p.value[n]) == 0.0 else "%s → %s" % [a, b])
static func _num(x: float) -> String: return "%d" % int(x) if x == floorf(x) else String.num(x, 2)
