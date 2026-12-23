class_name Improve extends Feature
## At levels 25, 50 and 100 of a station you choose one of two improvements for it. They last until the yard is rebuilt.
## Nothing here can lower what a station makes or raise what it costs. Every number and word is in improve.json.

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/improve.json"))
const NONE := -1

var picks: Array = []            # for each station, what was chosen at each level: 0, 1 or NONE
var last: Array = []             # the same from the yards before this one, to choose again with one click
var away_got := 0.0              # what the "while you're away" improvements earned since the last touch
var _more := PackedFloat64Array()
var _less := PackedFloat64Array()
var _away := PackedFloat64Array()
var _shift := 1.0


func id() -> String: return "improve"
func reset() -> void: picks = _blank(); last = _blank(); away_got = 0.0; _work()
func to_dict() -> Dictionary: return {picks = picks, last = last, away_got = away_got}


func from_dict(d: Dictionary) -> void:
	picks = _read(d.get("picks")); last = _read(d.get("last")); away_got = maxf(0.0, Game._n(d, "away_got", 0.0))
	for k in Rules.STATIONS: for t in tiers(): if game.rules.lv[k] < level(t): picks[k][t] = NONE
	_work()


static func _blank() -> Array:
	var out := []
	for k in Rules.STATIONS: var a := []; a.resize(tiers()); a.fill(NONE); out.append(a)
	return out


static func _read(v: Variant) -> Array:
	var out := _blank(); if not v is Array: return out
	for k in mini(v.size(), Rules.STATIONS): if v[k] is Array: for t in mini(v[k].size(), tiers()): var x: Variant = v[k][t]; if (x is float or x is int) and (x == 0 or x == 1): out[k][t] = int(x)
	return out


# ---- what there is to choose

static func tiers() -> int: return data.levels.size()
static func level(t: int) -> int: return int(data.levels[t])
static func option(k: int, t: int, i: int) -> Array: return data.stations[k][t][i]
static func amount(k: int, t: int, i: int) -> float: return clampf(float(data.numbers[option(k, t, i)[1]][t]) * float(data.strength), 0.0, 0.9 if option(k, t, i)[1] == "cheap" else 9.0)


## Which level of station k has a choice waiting: the lowest one first, or NONE.
func waiting(k: int) -> int:
	for t in tiers(): if game.rules.lv[k] >= level(t) and picks[k][t] == NONE: return t
	return NONE


## How many choices wait in the whole yard. known counts only those you have made before.
func count(known := false) -> int:
	var n := 0
	for k in Rules.STATIONS: for t in tiers(): if game.rules.lv[k] >= level(t) and picks[k][t] == NONE and (not known or last[k][t] != NONE): n += 1
	return n


func choose(k: int, t: int, i: int) -> bool:
	if k < 0 or k >= Rules.STATIONS or t != waiting(k) or t == NONE or i not in [0, 1]: return false
	picks[k][t] = i; _work(); game.boosts(); return true


## Everything that waits, as it was last time. all also takes the first of the two where there was no last time.
func choose_again(all := false) -> void:
	for k in Rules.STATIONS: for t in tiers(): if game.rules.lv[k] >= level(t) and picks[k][t] == NONE and (all or last[k][t] != NONE): picks[k][t] = maxi(0, last[k][t])
	_work(); game.boosts()


# ---- what they do. Percentages for the same station add up.

func _work() -> void:
	_more.resize(Rules.STATIONS); _more.fill(1.0); _less.resize(Rules.STATIONS); _less.fill(1.0); _away.resize(Rules.STATIONS); _away.fill(0.0); _shift = 1.0
	for k in Rules.STATIONS: for t in tiers():
		if picks[k][t] == NONE: continue
		var o := option(k, t, picks[k][t]); var x := amount(k, t, picks[k][t])
		match str(o[1]):
			"own": _more[k] += x
			"feed": for to: int in o.slice(2): _more[to] += x
			"cheap": _less[k] *= 1.0 - x
			"away": _away[k] += x
			"shift": _shift += x


func rate_factor(k: int) -> float: return _more[k]
func price_factor(k: int) -> float: return _less[k]
func shift_factor() -> float: return _shift


## Away time counts as it does in Rules: fully for a day, then a quarter. Measured from the last touch, so it does not matter how the time is sliced.
func passed(seconds: float, _here: bool) -> void:
	var sum := 0.0; var all := game.rules.rate()
	for k in Rules.STATIONS: if _away[k] > 0.0: sum += _away[k] * game.rules.station_rate(k)
	if sum <= 0.0 or all <= 0.0: return
	var a := game.last_seen - game.last_touch; if a < 1.0: away_got = 0.0
	var from := maxf(a, data.away_after); var to := maxf(a + seconds, data.away_after)
	var had := game.rules.life; game.rules.earn(sum / all * (game.rules.counted_away_hours(to / 3600.0) - game.rules.counted_away_hours(from / 3600.0)) * 3600.0); away_got += game.rules.life - had


func rebuilt() -> void:
	for k in Rules.STATIONS: for t in tiers(): if picks[k][t] != NONE: last[k][t] = picks[k][t]
	picks = _blank(); _work()


# ---- words

## One line saying what an option does.
static func says(k: int, t: int, i: int) -> String:
	var o := option(k, t, i); var pc := int(round(amount(k, t, i) * 100.0)); var line: String = data.lines[o[1]]
	return line % [pc, " and ".join(o.slice(2).map(func(to: float) -> String: return data.short[int(to)])).replace(" and the ", " and ")] if o[1] == "feed" else line % pc


## The longer version, for a tooltip.
func explains(k: int, t: int, i: int) -> String:
	var o := option(k, t, i); var out: String = data.ui.keeps; var x := amount(k, t, i); var gain := 0.0
	match str(o[1]):
		"own": gain = x * game.rules.station_rate(k) / _more[k]
		"feed": for to: int in o.slice(2): gain += x * game.rules.station_rate(to) / _more[to]
		"away": return data.ui.away % int(data.away_after / 60.0) + "\n" + out
		_: return out
	return (data.ui.now % Game.fmt(gain) if gain > 0.0 else data.ui.not_yet) + "\n" + out


## The names of what station k has, on one line.
func names(k: int) -> String:
	var out: Array[String] = []
	for t in tiers(): if picks[k][t] != NONE: out.append(option(k, t, picks[k][t])[0])
	return "  ·  ".join(out)


## Everything that works on station k, what it does for others, and what comes next.
func details(k: int) -> String:
	var out: Array[String] = []
	for t in tiers(): if picks[k][t] != NONE: out.append("%s: %s" % [option(k, t, picks[k][t])[0], says(k, t, picks[k][t])])
	for j in Rules.STATIONS: for t in tiers():
		if picks[j][t] == NONE: continue
		var o := option(j, t, picks[j][t]); if o[1] == "feed" and o.slice(2).any(func(to: float) -> bool: return int(to) == k): out.append(data.ui.from % [o[0], int(round(amount(j, t, picks[j][t]) * 100.0))])
	for t in tiers(): if game.rules.lv[k] < level(t): out.append(data.ui.next % [level(t), option(k, t, 0)[0], option(k, t, 1)[0]]); break
	return "\n".join(out)


# ---- the screen

func mark(where: String) -> bool: return where == "yard" and count() > 0


func panel(where: String, box: Control, panels: Panels) -> void:
	match where:
		"yard":
			var b := Kit.link(""); box.add_child(b); var used := [false]        # once clicked it is done, so that a second click cannot mean something else
			b.pressed.connect(func() -> void: used[0] = true; choose_again(count(true) == 0); panels.refresh())
			var show_ := func() -> void: var known := count(true); var n := count(); b.visible = not used[0] and (known > 1 or (known == 0 and n > 5)); b.text = data.ui.again % known if known > 0 else data.ui.rest % n
			panels.live.append(show_); show_.call()
		"away":
			if away_got >= 1.0: var l := Kit.text(data.ui.earned % Game.fmt(away_got), 13, Pal.MUTED); box.add_child(l); box.move_child(l, 2)
			away_got = 0.0


## The two options, for the card of a station and, in the strip, for its row in the yard list. Shows one choice at a time.
class Pick extends VBoxContainer:
	signal chosen
	var of: Improve; var k := -1; var t := NONE; var since := 0
	func _init(f: Improve) -> void: of = f; add_theme_constant_override("separation", 6); visible = false
	func put(station: int) -> void:
		var tier := of.waiting(station); visible = tier != NONE
		if station == k and tier == t: return
		k = station; t = tier; since = Time.get_ticks_msec()
		for c in get_children(): remove_child(c); c.queue_free()
		if t == NONE: return
		var h := Kit.row(8); h.add_child(Kit.text(Improve.data.ui.choose, 14, Pal.EMBER, "bold")); h.add_child(Kit.push()); h.add_child(Kit.text(Improve.data.ui.level % Improve.level(t), 13, Pal.FAINT)); add_child(h)
		for i in 2: add_child(_option(i))
	## In a list that scrolls: bring both options into view.
	func reveal() -> void:
		await get_tree().process_frame; await get_tree().process_frame; if not is_inside_tree(): return
		var up := get_parent()
		while up and not up is ScrollContainer: up = up.get_parent()
		if up: (up as ScrollContainer).ensure_control_visible(self)
	func _option(i: int) -> Button:
		var b := Button.new(); b.custom_minimum_size = Vector2(0, 52); b.mouse_default_cursor_shape = CURSOR_POINTING_HAND; b.tooltip_text = of.explains(k, t, i); Kit.card(b, false)
		var v := Kit.col(0); v.size_flags_vertical = SIZE_SHRINK_CENTER; v.mouse_filter = MOUSE_FILTER_IGNORE; var h := Kit.row(6); h.mouse_filter = MOUSE_FILTER_IGNORE; h.add_child(Kit.text(Improve.option(k, t, i)[0], 15, Pal.CREAM, "bold")); h.add_child(Kit.push())
		if of.last[k][t] == i: h.add_child(Kit.text(Improve.data.ui.last, 12, Pal.FAINT))
		v.add_child(h); v.add_child(Kit.text(Improve.says(k, t, i), 13, Pal.MUTED)); var m := Kit.pad(v, 12, 0, 10, 0); m.set_anchors_preset(PRESET_FULL_RECT); m.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(m)
		b.pressed.connect(func() -> void: if Time.get_ticks_msec() - since > 500 and of.choose(k, t, i): chosen.emit())        # a click meant for something else must never choose
		return b
