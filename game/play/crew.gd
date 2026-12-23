class_name Crew extends Feature
## The eleven. Each knows some work better than other work, gets better at whatever they do, and never forgets it.
## They find their own work: everybody goes where they help most today, and moves when the hideout changes. What they have learned also counts on raids.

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
var at := PackedInt32Array()                    # person: the station they are at, or -1
var opened := false                             # the yard is ready for this
var seen := false
var version := 0                                # goes up whenever something on the screen would change
var _factor := PackedFloat64Array()             # what the rules have been told
var _crew := 0


func _init() -> void:
	if _words.is_empty(): _words = JSON.parse_string(FileAccess.get_file_as_string("res://play/crew.json"))
	words = _words; kinds = words.kinds.size(); kind_of.resize(Rules.STATIONS)
	for c in kinds: for k: float in words.kinds[c].stations: kind_of[int(k)] = c


func id() -> String: return "crew"


func reset() -> void:
	hours.clear(); at.resize(N); at.fill(-1); _factor.resize(Rules.STATIONS); _factor.fill(1.0); opened = false; seen = false; _crew = 0; version += 1
	for i in N:
		var h := PackedFloat64Array()
		for c in kinds: h.append(KNOWN[ease_of(i, c)])
		hours.append(h)


func to_dict() -> Dictionary: return {hours = hours.map(func(h: PackedFloat64Array) -> Array: return Array(h)), at = Array(at), opened = opened, seen = seen}


func from_dict(d: Dictionary) -> void:
	reset(); opened = d.get("opened") is bool and d.opened; seen = d.get("seen") is bool and d.seen
	for i in N:
		if d.get("hours") is Array and i < d.hours.size() and d.hours[i] is Array: for c in mini(kinds, d.hours[i].size()): hours[i][c] = clampf(_num(d.hours[i][c], 0.0), KNOWN[ease_of(i, c)], MOST_HOURS)
		if not opened: continue
		if d.get("at") is Array and i < d.at.size(): var k := int(clampf(_num(d.at[i], -1.0), -1, 99)); if i < game.crew and k >= 0 and k < Rules.STATIONS and game.rules.lv[k] > 0 and k not in at: at[i] = k
	_crew = game.crew; _factor = _factors(at)


static func _num(v: Variant, other: float) -> float: return float(v) if (v is float or v is int) and is_finite(float(v)) else other


# ---- how good they are

## 0 for their own trade, 1 for their second, 2 for anything else.
func ease_of(i: int, c: int) -> int: var p: Dictionary = words.people[i]; return 0 if int(p.trade) == c else (1 if int(p.second) == c else 2)
func level(i: int, c: int) -> int: return 1 + int(floorf(CLIMB * sqrt(hours[i][c]) + 1e-9))
## One number for everything a person has learned: this is what raids go by.
func overall(i: int) -> int:
	var sum := 0.0
	for x in hours[i]: sum += x
	return 1 + int(floorf(CLIMB * sqrt(sum) + 1e-9))
## How far they are from that level to the next, from 0 to 1.
func progress(i: int) -> float:
	var sum := 0.0; var l := overall(i); var a := pow((l - 1) / CLIMB, 2.0); var b := pow(l / CLIMB, 2.0)
	for x in hours[i]: sum += x
	return clampf((sum - a) / (b - a), 0.0, 1.0)
func bonus(i: int, c: int) -> float: return GAIN * level(i, c)
## The work they are doing now, at a station or practising.
func work_of(i: int) -> int: return kind_of[at[i]] if at[i] >= 0 else int(words.people[i].trade)
func speed(i: int) -> float: return PACE[ease_of(i, work_of(i))] * (1.0 if at[i] >= 0 else PRACTICE) * _hall()
func _hall() -> float: var h: Hall = game.feature("hall"); return h.learn_factor() if h else 1.0        # none yet while the features load
## Seconds until the next level at the work they are doing now.
func to_next(i: int) -> float: var c := work_of(i); return maxf(0.0, pow(level(i, c) / CLIMB, 2.0) - hours[i][c]) / speed(i) * 3600.0
func word_for(l: int) -> String:
	var out := ""
	for w: Array in words.words: if l >= int(w[0]): out = w[1]
	return out


# ---- time

func passed(seconds: float, _here: bool) -> void:
	if not opened:
		if game.crew < FROM_CREW or game.rules.best < FROM_STATION or game.now() - game.started < FROM_AGE: return
		opened = true; version += 1; settle(1.0)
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


## Bring everybody up to date. They only move if the hideout then makes this much more.
func settle(least := 1.0 + WORTH_MOVING) -> void:
	if opened:
		var bare := _bare(); var to := best_places(bare); var now_ := _income(bare, at); var then := _income(bare, to)
		if to != at and (then >= now_ * least or (then >= now_ and at.count(-1) > to.count(-1))): at = to; version += 1
	var f := _factors(at)
	if f != _factor: _factor = f; game.boosts()


## The best place for each.
func best_places(bare: PackedFloat64Array) -> PackedInt32Array:
	var order: Array = range(Rules.STATIONS).filter(func(k: int) -> bool: return game.rules.lv[k] > 0); order.sort_custom(func(a: int, b: int) -> bool: return bare[a] > bare[b])
	if not game.rules._has_plan(Rules.PLAN_HIGHEST): return _match(bare, order, -1)
	var out := PackedInt32Array(); var most := -1.0
	for k: int in order.slice(0, 2): var a := _match(bare, order, k); var x := _income(bare, a); if x > most: most = x; out = a
	return out


## The Hungarian method: people against stations, and as many empty places as there are people.
func _match(bare: PackedFloat64Array, open_: Array, favourite: int) -> PackedInt32Array:
	var n := game.crew; var m := open_.size() + n; var most := maxf(bare[open_[0]], 1e-300); var cost: Array[PackedFloat64Array] = []
	for i in n:
		var row := PackedFloat64Array(); row.resize(m); row.fill(0.0)
		for j in open_.size():
			var k: int = open_[j]; var c := kind_of[k]
			row[j] = -(bare[k] / most * bonus(i, c) * (Rules.HIGHEST_FACTOR if k == favourite else 1.0) + 1e-5 * PACE[ease_of(i, c)] + 1e-6 * bonus(i, c))        # where it hardly matters, work they learn quickly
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


## For the picture: who stands at which station. 0 is you, so the crew count from 1.
func posts() -> Dictionary:
	var d := {}
	for i in game.crew: if at[i] >= 0 and game.rules.lv[at[i]] > 0: d[i + 1] = at[i]
	return d


# ---- the screen

func mark(where: String) -> bool: return where == "company" and opened and not seen


## The page with all twelve: see ui/gang_page.gd.
var page: GangPage
func people(_m: Array, panels: Panels) -> void: seen = true; page = GangPage.new(); panels.body.add_child(page); page.setup(self, panels)
## Lets somebody you have clicked on that page speak from their own card. False if the words belong in their usual place.
func place_speech(s: StationCard.Speech) -> bool: return is_instance_valid(page) and page.is_inside_tree() and page.place(s)


## The three classes to choose from, at any time and for nothing.
func classes(panels: Panels) -> void:
	var w: Dictionary = Hud.words.gang_panel; panels._head(w["class"], w.class_help); panels.custom_minimum_size.x = 780.0; var grid := PageBits.Tiles.new(3, 262.0, 12.0); var all: Array[Control] = []; panels.body.add_child(grid)
	for i in 3:
		var c: Dictionary = game.first.maker.classes[i]; var on: bool = game.me.role == i; var b := Button.new(); b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; Kit.card(b, on)
		var v := Kit.col(0); v.add_child(PageBits.Medal.new("e:" + str(c.emblem), 78.0, Color("f3c98a") if on else PageBits.GOLD)); v.add_child(Kit.gap(0, 10)); v.add_child(PageBits.centred(Kit.text(c.name, 24, Pal.CREAM, "serif"))); v.add_child(Kit.gap(0, 10))
		for s: String in [c.raid, c.daily]: v.add_child(PageBits.centred(Kit.wrap(s, 15, Pal.CREAM.darkened(0.06)))); v.add_child(Kit.gap(0, 3))
		v.add_child(PageBits.down()); v.add_child(PageBits.mark(w.class_on, true) if on else PageBits.mark(w.class_pick)); PageBits.fill(b, v)
		b.pressed.connect(func() -> void: panels.wants.emit("role", i); panels.open("company")); all.append(b)
	grid.put(all)
	if panels.back == null: var back := Kit.link(w.back); back.pressed.connect(func() -> void: panels.open("company")); panels.body.add_child(back)
