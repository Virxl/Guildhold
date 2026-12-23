class_name Perks extends Feature
## Lasting perks, bought with the experience that every rebuild earns. All numbers and words are in perks.json.
## Experience is never stored: it is what your rebuilds have earned, less what your perks cost. So it cannot be lost, and a save cannot spoil it.

var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/perks.json"))
var levels := {}                # perk id: how many levels you have
var worked := 0.0               # seconds spent at the yard since the last rebuild
var second := 0                 # the plan picked as the second one, for the next rebuild
var _wide := 0                  # stations at wide_level or higher
var _deep := 0                  # stations at deep_level or higher, one bit each


func id() -> String: return "perks"


func reset() -> void:
	levels.clear(); worked = 0.0; second = 0
	for p: Dictionary in data.perks: levels[p.id] = 0
	apply(game.rules); _count()


func to_dict() -> Dictionary: return {levels = levels, worked = worked, plan2 = game.rules.plan2, charges = game.rules.charges}


func from_dict(d: Dictionary) -> void:
	reset(); var had: Dictionary = d.levels if d.get("levels") is Dictionary else {}; var r := game.rules
	for p: Dictionary in data.perks: levels[p.id] = clampi(int(Game._n(had, p.id, 0)), 0, p.price.size())
	if left() < 0: for k: String in levels: levels[k] = 0        # prices have changed, or the save is damaged: all of it is yours to spend again
	worked = maxf(0.0, Game._n(d, "worked", 0.0))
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
func can_spend() -> bool: return data.perks.any(can_buy)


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
	r.start_hours = value("start"); r.shift_room = value("room"); r.start_built = int(value("built")); r.keep_share = value("keep") / 100.0


func rate_factor(k: int) -> float: return _factor(k, _wide, _deep)
func _factor(k: int, wide: int, deep: int) -> float: return (1.0 + value("wide") / 100.0 * wide) * (1.0 + (value("deep") / 100.0 if deep & (1 << k) else 0.0))
func shift_factor() -> float: return 1.0 + value("first") / 100.0


## Which stations have passed the two marks. True if that has changed.
func _count() -> bool:
	var was := [_wide, _deep]; var m := _marks(game.rules); _wide = m.x; _deep = m.y; return was != [_wide, _deep]
func _marks(r: Rules) -> Vector2i:
	var wide := 0; var deep := 0
	for k in Rules.STATIONS:
		if r.lv[k] >= int(data.wide_level): wide += 1
		if r.lv[k] >= int(data.deep_level): deep |= 1 << k
	return Vector2i(wide, deep)


func bought(_k: int, _n: int) -> void: if _count(): game.boosts()
func rebuilt() -> void:
	game.rules.plan2 = second if second != game.rules.plan and int(levels.second) > 0 else 0; second = 0; worked = 0.0; _count()


func fresh_left() -> float: return maxf(0.0, value("fresh") * 60.0 - worked)


func passed(seconds: float, _here: bool) -> void:
	var here := clampf(float(data.here_seconds) - (game.last_seen - game.last_touch), 0.0, seconds)        # only the first minutes after you last did something
	if here > 0.0: at_work(here)


## Time you spend at the yard yourself.
func at_work(here: float) -> void:
	var r := game.rules; var extra := minf(here, fresh_left())
	if extra > 0.0: r.earn(extra * (float(data.fresh_factor) - 1.0))
	worked += here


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

func panel(where: String, box: Control, panels: Panels) -> void:
	match where:
		"rebuild":
			if game.rules.renewals > 0: var b := Kit.button(Hud.words.move.perks, "soft", 14); b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; b.pressed.connect(func() -> void: panels.open("perks")); box.add_child(b)
		"perks": _list(box, panels)


## Every perk there is to get now, the cheapest first. What is finished or not open yet stays out of the way.
func _list(box: Control, panels: Panels) -> void:
	var w: Dictionary = data.words; var mine: Dictionary = Hud.words.move; var r := game.rules; panels._head(mine.perk_head, mine.perk_sub % left() if can_spend() else mine.perk_none % [left(), int(data.experience)])
	var list := Kit.col(0); var some: Array = data.perks.filter(func(p: Dictionary) -> bool: return open(p) and not full(p)); var order: Array = data.perks; some.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return price(a) < price(b) or (price(a) == price(b) and order.find(a) < order.find(b)))
	for p: Dictionary in some:
		if list.get_child_count() > 0: list.add_child(Kit.rule())
		list.add_child(Kit.pad(_row(p, panels), 0, 9, 0, 9))
	var ready_ := r.can_renew(); box.add_child(panels._scroll(list, minf(panels.room - (48.0 if ready_ else 0.0), 72.0 * some.size()))); var h := Kit.row(8)
	if ready_: var back := Kit.link(w.back_rebuild); back.pressed.connect(func() -> void: panels.open("rebuild")); h.add_child(back)
	h.add_child(Kit.push())
	if can_refund(): var b := Kit.button(w.refund % spent(), "quiet", 14); b.pressed.connect(func() -> void: if refund(): panels.open("perks")); h.add_child(b)
	if ready_: box.add_child(Kit.rule()); box.add_child(h)
	else: h.free()
	panels.live.append(func() -> void: if r.can_renew() != ready_: panels.open.call_deferred("perks"))


func _row(p: Dictionary, panels: Panels) -> Control:
	var w: Dictionary = data.words; var n := int(levels[p.id]); var h := Kit.row(12); var t := Kit.col(2); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(t); t.add_child(Kit.text(p.name, 16, Pal.CREAM, "bold")); t.add_child(Kit.wrap(says(p), 14, Pal.MUTED))
	var b := Kit.Buy.new(); b.custom_minimum_size.x = 132; b.put(w.learn if n == 0 else w.more, w.cost % price(p), "soft" if can_buy(p) else "wait"); b.tooltip_text = "" if can_buy(p) else w.short % [price(p) - left()]
	b.pressed.connect(func() -> void: if learn(p.id): panels.open("perks")); h.add_child(b); return h


## What it does, in numbers: now, and with one more level.
func says(p: Dictionary) -> String:
	var n := int(levels[p.id]); var a := _num(p.value[n]); var b := _num(p.value[mini(n + 1, p.value.size() - 1)])
	if n == 0 and b == "1" and p.has("one"): return p.one
	return p.says % (b if a == b or float(p.value[n]) == 0.0 else "%s → %s" % [a, b])
static func _num(x: float) -> String: return "%d" % int(x) if x == floorf(x) else String.num(x, 2)
