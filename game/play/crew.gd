extends Feature
## The eleven as people you manage. Each knows some work better than other work, gets better at whatever they do, and never forgets it.
## You choose the kind of work, not the exact station: they take the station of that kind where they help most, and move by themselves when the yard changes.
## Anybody you have not chosen for goes where they help most today, so nothing has to be done twice.

# ---- every number
const GAIN := 0.02                              # what one level adds to a station
const CLIMB := 1.2                              # level = 1 + CLIMB x root of the hours: quick at first, slower and slower, never stopping
const PACE: Array[float] = [1.0, 0.7, 0.45]     # an hour's work counts this much in their own trade, their second, and anything else
const KNOWN: Array[float] = [0.7, 0.0, 0.0]    # hours they bring with them: level 2 in their own trade, 1 in the rest
const PRACTICE := 0.5                           # without a station they practise at half speed
const FROM_CREW := 3
const FROM_STATION := 2                         # the third
const FROM_AGE := 1200.0                        # seconds since the yard was begun
const WORTH_MOVING := 0.002                     # nobody walks across the yard for less
const MOST_HOURS := 1.0e7
const N := 11

static var _words: Dictionary = {}
var words: Dictionary
var kind_of := PackedInt32Array()               # station: its kind of work
var kinds := 0
var hours: Array[PackedFloat64Array] = []       # person: hours in each kind
var pins := PackedInt32Array()                  # person: the kind you chose for them, or -1
var at := PackedInt32Array()                    # person: the station they are at, or -1
var opened := false                             # the yard is ready for this
var begun := false                              # you have put them to work
var seen := false
var version := 0                                # goes up whenever something on the screen would change
var _factor := PackedFloat64Array()             # what the rules have been told
var _crew := 0
var _was_here := true
var _before: Array = []                         # levels when you left
var _who := -1                                  # whose page is open


func _init() -> void:
	if _words.is_empty(): _words = JSON.parse_string(FileAccess.get_file_as_string("res://play/crew.json"))
	words = _words; kinds = words.kinds.size(); kind_of.resize(Rules.STATIONS)
	for c in kinds: for k: float in words.kinds[c].stations: kind_of[int(k)] = c


func id() -> String: return "crew"


func reset() -> void:
	hours.clear(); pins.resize(N); pins.fill(-1); at.resize(N); at.fill(-1); _factor.resize(Rules.STATIONS); _factor.fill(1.0); opened = false; begun = false; seen = false; _crew = 0; _was_here = true; _before = []; _who = -1; version += 1
	for i in N:
		var h := PackedFloat64Array()
		for c in kinds: h.append(KNOWN[ease_of(i, c)])
		hours.append(h)


func to_dict() -> Dictionary: return {hours = hours.map(func(h: PackedFloat64Array) -> Array: return Array(h)), pins = Array(pins), at = Array(at), opened = opened, begun = begun, seen = seen}


func from_dict(d: Dictionary) -> void:
	reset(); opened = d.get("opened") is bool and d.opened; begun = opened and d.get("begun") is bool and d.begun; seen = d.get("seen") is bool and d.seen
	for i in N:
		if d.get("hours") is Array and i < d.hours.size() and d.hours[i] is Array: for c in mini(kinds, d.hours[i].size()): hours[i][c] = clampf(_num(d.hours[i][c], 0.0), KNOWN[ease_of(i, c)], MOST_HOURS)
		if not begun: continue
		if d.get("pins") is Array and i < d.pins.size(): var c := int(clampf(_num(d.pins[i], -1.0), -1, 99)); pins[i] = c if c < kinds else -1
		if d.get("at") is Array and i < d.at.size(): var k := int(clampf(_num(d.at[i], -1.0), -1, 99)); if i < game.crew and k >= 0 and k < Rules.STATIONS and game.rules.lv[k] > 0 and k not in at: at[i] = k
	_crew = game.crew; _factor = _factors(at)


static func _num(v: Variant, other: float) -> float: return float(v) if (v is float or v is int) and is_finite(float(v)) else other


# ---- how good they are

## 0 for their own trade, 1 for their second, 2 for anything else.
func ease_of(i: int, c: int) -> int: var p: Dictionary = words.people[i]; return 0 if int(p.trade) == c else (1 if int(p.second) == c else 2)
func level(i: int, c: int) -> int: return 1 + int(floorf(CLIMB * sqrt(hours[i][c]) + 1e-9))
func bonus(i: int, c: int) -> float: return GAIN * level(i, c)
## The work they are doing now, at a station or practising.
func work_of(i: int) -> int: return kind_of[at[i]] if at[i] >= 0 else (pins[i] if pins[i] >= 0 else int(words.people[i].trade))
func speed(i: int) -> float: return PACE[ease_of(i, work_of(i))] * (1.0 if at[i] >= 0 else PRACTICE)
## Seconds until the next level at the work they are doing now.
func to_next(i: int) -> float: var c := work_of(i); return maxf(0.0, pow(level(i, c) / CLIMB, 2.0) - hours[i][c]) / speed(i) * 3600.0
func word_for(l: int) -> String:
	var out := ""
	for w: Array in words.words: if l >= int(w[0]): out = w[1]
	return out


# ---- time

func passed(seconds: float, here: bool) -> void:
	if not opened:
		if game.crew < FROM_CREW or game.rules.best < FROM_STATION or game.now() - game.started < FROM_AGE: return
		opened = true; version += 1
	if here and seconds < 300.0: _was_here = true        # the first stretch after you leave begins while you are here
	elif _was_here: _was_here = false; _before = _levels()
	var better := false
	for i in game.crew:
		var c := work_of(i); var had := level(i, c); hours[i][c] = minf(hours[i][c] + seconds / 3600.0 * speed(i), MOST_HOURS)
		if level(i, c) != had: better = true
	if better or game.crew != _crew: _crew = game.crew; version += 1; settle()


func bought(_k: int, _n: int) -> void: settle()
func rebuilt() -> void:
	for i in N: if at[i] >= 0 and game.rules.lv[at[i]] == 0: at[i] = -1
	version += 1; settle()


func _levels() -> Array: return range(N).map(func(i: int) -> Array: return range(kinds).map(func(c: int) -> int: return level(i, c)))


# ---- who goes where

func rate_factor(k: int) -> float: return _factor[k]


func _factors(a: PackedInt32Array) -> PackedFloat64Array:
	var f := PackedFloat64Array(); f.resize(Rules.STATIONS); f.fill(1.0)
	for i in N: if a[i] >= 0: f[a[i]] = 1.0 + bonus(i, kind_of[a[i]])
	return f


## What each station would make with nobody at it, and without the plan that favours the best one.
func _bare() -> PackedFloat64Array:
	var r := game.rules; var b := PackedFloat64Array(); r.rate()
	for k in Rules.STATIONS: b.append(r.station_rate(k) / _factor[k] / (Rules.HIGHEST_FACTOR if r._has_plan(Rules.PLAN_HIGHEST) and k == r._top else 1.0))
	return b


func _income(bare: PackedFloat64Array, a: PackedInt32Array) -> float:
	var f := _factors(a); var sum := 0.0; var most := 0.0
	for k in Rules.STATIONS: var x := bare[k] * f[k]; sum += x; most = maxf(most, x)
	return sum + (most * (Rules.HIGHEST_FACTOR - 1.0) if game.rules._has_plan(Rules.PLAN_HIGHEST) else 0.0)


## Bring everybody up to date. They only move if the yard makes this much of what it made before; 0 when you have just chosen for somebody.
func settle(least := 1.0 + WORTH_MOVING) -> void:
	if begun:
		var bare := _bare(); var to := best_places(bare, pins); var now_ := _income(bare, at); var then := _income(bare, to)
		if to != at and (then >= now_ * least or (then >= now_ and at.count(-1) > to.count(-1))): at = to; version += 1
	var f := _factors(at)
	if f != _factor: _factor = f; game.boosts()


## The best place for each, keeping those with a pin to their kind of work.
func best_places(bare: PackedFloat64Array, pin: PackedInt32Array) -> PackedInt32Array:
	var order: Array = range(Rules.STATIONS).filter(func(k: int) -> bool: return game.rules.lv[k] > 0); order.sort_custom(func(a: int, b: int) -> bool: return bare[a] > bare[b])
	if not game.rules._has_plan(Rules.PLAN_HIGHEST): return _match(bare, pin, order, -1)
	var out := PackedInt32Array(); var most := -1.0
	for k: int in order.slice(0, 2): var a := _match(bare, pin, order, k); var x := _income(bare, a); if x > most: most = x; out = a
	return out


## The Hungarian method: people against stations, and as many empty places as there are people.
func _match(bare: PackedFloat64Array, pin: PackedInt32Array, open_: Array, favourite: int) -> PackedInt32Array:
	var n := game.crew; var m := open_.size() + n; var most := maxf(bare[open_[0]], 1e-300); var cost: Array[PackedFloat64Array] = []
	for i in n:
		var row := PackedFloat64Array(); row.resize(m); row.fill(100.0 if pin[i] >= 0 else 0.0)        # whoever you chose for comes first
		for j in open_.size():
			var k: int = open_[j]; var c := kind_of[k]
			row[j] = 1.0e6 if pin[i] >= 0 and pin[i] != c else -(bare[k] / most * bonus(i, c) * (Rules.HIGHEST_FACTOR if k == favourite else 1.0) + 1e-5 * PACE[ease_of(i, c)] + 1e-6 * bonus(i, c))        # where it hardly matters, work they learn quickly
		cost.append(row)
	var u := PackedFloat64Array(); u.resize(n + 1); var v := PackedFloat64Array(); v.resize(m + 1); var p := PackedInt32Array(); p.resize(m + 1); var way := PackedInt32Array(); way.resize(m + 1)
	for i in range(1, n + 1):
		p[0] = i; var j0 := 0; var low := PackedFloat64Array(); low.resize(m + 1); low.fill(INF); var used := PackedByteArray(); used.resize(m + 1)
		while true:
			used[j0] = 1; var i0 := p[j0]; var delta := INF; var j1 := 0; var row := cost[i0 - 1]
			for j in range(1, m + 1):
				if used[j]: continue
				var cur := row[j - 1] - u[i0] - v[j]
				if cur < low[j]: low[j] = cur; way[j] = j0
				if low[j] < delta: delta = low[j]; j1 = j
			for j in m + 1:
				if used[j]: u[p[j]] += delta; v[j] -= delta
				else: low[j] -= delta
			j0 = j1
			if p[j0] == 0: break
		while j0 != 0: var j1 := way[j0]; p[j0] = p[j1]; j0 = j1
	var out := PackedInt32Array(); out.resize(N); out.fill(-1)
	for j in range(1, open_.size() + 1): if p[j] > 0: out[p[j] - 1] = open_[j - 1]
	return out


# ---- what you decide

func all_best() -> void: begun = true; pins.fill(-1); settle(1.0); version += 1
## Keep person i at one kind of work. -1 lets them choose.
func choose(i: int, c: int) -> void: begun = true; pins[i] = c; settle(0.0); version += 1


## The kinds of work there are for person i: the station they would get, and what it does to the supplies you make. Nothing is changed.
func choices(i: int) -> Array:
	var out := []; var bare := _bare(); var now_ := maxf(_income(bare, at), 1e-300)
	for c in kinds:
		var pin := pins.duplicate(); pin[i] = c; var a: PackedInt32Array = best_places(bare, pin)
		var k := a[i]; if k < 0: continue
		var here := at[i] >= 0 and kind_of[at[i]] == c
		out.append({kind = c, station = at[i] if here else k, here = here, change = _income(bare, a) / now_ - 1.0})
	return out


## For the picture: who stands at which station. 0 is you, so the crew count from 1.
func posts() -> Dictionary:
	var d := {}
	for i in game.crew: if at[i] >= 0 and game.rules.lv[at[i]] > 0: d[i + 1] = at[i]
	return d


# ---- the screen

func mark(where: String) -> bool: return where == "company" and opened and not seen


func panel(where: String, box: Control, panels: Panels) -> void:
	if where != "away" or not begun or _before.is_empty(): return
	var most := 0; var who := 0; var what := 0
	for i in game.crew: for c in kinds: var up: int = level(i, c) - int(_before[i][c]); if up > most: most = up; who = i; what = c
	if most == 0: return
	var line := Kit.wrap(words.ui.away % [game.members()[who + 1].name, str(words.kinds[what].name).to_lower(), level(who, what), _before[who][what]], 14, Pal.CREAM.darkened(0.06)); box.add_child(line); box.move_child(line, -2); _before = []


## The People tab. Panels hands it over once this has opened.
func people(m: Array, panels: Panels) -> void:
	seen = true
	if not panels.visible: _who = -1        # always begins with everybody
	var drawn := version
	panels.live.append(func() -> void: if version != drawn: panels.open.call_deferred("company"))
	if _who >= 0 and _who < game.crew: _one(_who, m[_who + 1], panels)
	else: _everybody(m, panels)


func _show(who: int, panels: Panels) -> void: _who = who; panels.open("company")


func _everybody(m: Array, panels: Panels) -> void:
	var box := panels.body; var u: Dictionary = words.ui; var chosen := pins.size() - pins.count(-1)
	if not begun: box.add_child(Kit.wrap(u.first, 14, Pal.CREAM.darkened(0.06))); box.add_child(_all(panels, "go"))
	var list := GridContainer.new(); list.columns = 2; list.add_theme_constant_override("h_separation", 6); list.add_theme_constant_override("v_separation", 3); box.add_child(list)
	for i in game.crew + 1:
		m[i].i = i; var line := "%s  ·  %d h" % [m[i].trade, game.effort_of(0, game.now())]
		if i > 0: var k := at[i - 1]; line = (u.waits if begun else m[i].trade) if k < 0 else "%s  +%d%%" % [game.content.stations[k].name, roundi(100.0 * bonus(i - 1, kind_of[k]))]
		var r := Kit.row(9); r.add_child(Kit.Face.new(m[i], 46)); var v := Kit.col(-1); v.size_flags_vertical = Control.SIZE_SHRINK_CENTER; v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var h := Kit.row(6); h.add_child(Kit.text(m[i].name, 14, Pal.CREAM, "bold")); if i > 0 and pins[i - 1] >= 0: h.add_child(Kit.Tick.new())
		v.add_child(h); v.add_child(Kit.text(line, 13, Pal.MUTED)); r.add_child(v); list.add_child(_cell(r, func() -> void: _show(i - 1, panels), i > 0))
	if begun:
		box.add_child(Kit.wrap(u.sorted if chosen == 0 else (u.picked % chosen if chosen > 1 else u.picked_one % _first(m[_index()])), 13, Pal.FAINT))
		if chosen > 0: box.add_child(_all(panels, "soft"))
	if game.crew < N: box.add_child(Kit.wrap("%d more %s will join as your hideout grows." % [N - game.crew, "person" if game.crew == N - 1 else "people"], 14, Pal.MUTED))


func _index() -> int:
	for i in N: if pins[i] >= 0: return i + 1
	return 0
func _first(m: Dictionary) -> String: return str(m.name).split(" ")[0]
func _all(panels: Panels, look: String) -> Button: var b := Kit.button(words.ui.all, look, 14); b.custom_minimum_size.y = 36; b.pressed.connect(func() -> void: all_best(); panels.open("company")); return b


## A row you can click, without a frame until the mouse is over it. Your own is only a picture.
func _cell(r: Control, act: Callable, live: bool) -> Control:
	var b := Button.new(); b.custom_minimum_size = Vector2(0, 52); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; Kit.paint(b, "quiet"); b.add_child(r); r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in r.find_children("*", "Control", true, false): (c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	if live: b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; b.pressed.connect(act)
	else: b.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.focus_mode = Control.FOCUS_NONE
	return b


func _one(i: int, m: Dictionary, panels: Panels) -> void:
	var box := panels.body; var u: Dictionary = words.ui; var name_ := _first(m); var c := work_of(i); var kind: String = words.kinds[c].name; var says: Dictionary = words.people[i]; m.i = i + 1
	for x in box.get_children().slice(1): (x as Control).visible = false        # one thing at a time: the week's question waits
	var back := Kit.link(u.back); back.pressed.connect(func() -> void: _show(-1, panels)); box.add_child(back)
	var top := Kit.row(14); top.add_child(Kit.Face.new(m, 76)); var v := Kit.col(1); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.size_flags_vertical = Control.SIZE_SHRINK_CENTER; top.add_child(v); box.add_child(top)
	v.add_child(Kit.text(m.name, 20, Pal.CREAM, "serif")); v.add_child(Kit.text(u.hours % [m.trade, int(maxf(40.0 * game.week_done(), game.effort_of(i + 1, game.now())))], 13, Pal.MUTED))
	if not game.settings.solo and at[i] >= 0: v.add_child(Kit.gap(0, 2)); v.add_child(Kit.wrap(says.good if level(i, c) >= 30 and ease_of(i, c) > 0 else (says.own if ease_of(i, c) == 0 else says.other), 15, Pal.CREAM.darkened(0.06), "serif"))
	var line := Kit.wrap("", 14, Pal.CREAM.darkened(0.06)); var thin := Kit.Thin.new(3.0, Color("c0a79b")); var now_ := Kit.col(6); now_.add_child(line); now_.add_child(thin); box.add_child(now_)
	panels.live.append(func() -> void:
		var l := level(i, c); var from := pow((l - 1) / CLIMB, 2.0); var to := pow(l / CLIMB, 2.0); thin.put((hours[i][c] - from) / (to - from))
		line.text = (u.next % [kind, l, l + 1, Game.span(to_next(i))]) if at[i] >= 0 else (u.idle if begun else u.idle_first) % kind.to_lower())
	var ask := Kit.col(1); ask.add_child(Kit.text(u.ask % name_, 16, Pal.CREAM, "serif")); box.add_child(ask); var ahead := game.rules.best + 1
	if ahead < Rules.STATIONS: ask.add_child(Kit.text(u.ahead % [str(game.content.stations[ahead].name).trim_prefix("The "), str(words.kinds[kind_of[ahead]].name).to_lower()], 13, Pal.FAINT))
	var list := Kit.col(6); box.add_child(list)
	for q in choices(i):
		var l := level(i, q.kind); var pc := absf(q.change) * 100.0; var side: String = "" if q.here else ("no change" if pc < 0.05 else ("%s%.1f%% cash" % ["+" if q.change > 0.0 else "−", pc] if pc < 9.95 else "%s%.0f%% cash" % ["+" if q.change > 0.0 else "−", pc]))
		list.add_child(panels._choice(game.content.stations[q.station].name, u.row % [words.kinds[q.kind].name, u.trade if l < 15 and ease_of(i, q.kind) == 0 else word_for(l), l, words.paces[ease_of(i, q.kind)]], side, func() -> void: choose(i, q.kind); panels.open("company"), q.here))
	if pins[i] >= 0: var foot := Kit.row(12); var kept := Kit.wrap(u.kept, 13, Pal.FAINT); kept.size_flags_vertical = Control.SIZE_SHRINK_CENTER; foot.add_child(kept); var let := Kit.link(u.let % name_); let.pressed.connect(func() -> void: choose(i, -1); panels.open("company")); foot.add_child(let); box.add_child(foot)
	elif at[i] >= 0: box.add_child(Kit.wrap(u.free % name_, 13, Pal.FAINT))
