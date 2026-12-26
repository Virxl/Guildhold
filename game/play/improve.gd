class_name Improve extends Feature
## At levels 25, 50 and 100 of a business the better of two improvements is fitted by itself. They last until the hideout moves. Nothing on screen asks about them.
## From the fifth prestige on there is also mastery: see further down and ui/mastery_page.gd.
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
func reset() -> void: picks = _blank(); last = _blank(); away_got = 0.0; points.resize(Rules.STATIONS); points.fill(0.0); training = NONE; news = false; _due = false; _star(); _work()
func to_dict() -> Dictionary: return {picks = picks, last = last, away_got = away_got, mastery = Array(points), training = training, stars = Array(on)}


func from_dict(d: Dictionary) -> void:
	reset(); picks = _read(d.get("picks")); last = _read(d.get("last")); away_got = maxf(0.0, Game._n(d, "away_got", 0.0))
	if d.get("mastery") is Array: for k in mini(Rules.STATIONS, d.mastery.size()): points[k] = minf(Raid._num(d.mastery[k]), most()) if Raid._num(d.mastery[k]) > 0.0 else 0.0
	training = clampi(int(Game._n(d, "training", NONE)), NONE, Rules.STATIONS - 1); _star()
	if d.get("stars") is Array: for k in mini(Rules.STATIONS, d.stars.size()): var x := clampi(int(Raid._num(d.stars[k])), 0, star(k)); _due = _due or x < on[k]; on[k] = x        # a level reached while away counts from the next time you are here, also when the game was closed in between
	_stars_()
	for k in Rules.STATIONS: for t in tiers(): if game.rules.lv[k] < level(t): picks[k][t] = NONE
	_work(); auto()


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


const LIKED: Array[String] = ["own", "feed", "shift", "cheap", "away"]
## Improvements are fitted by themselves as levels are reached: whichever of the two helps the business most.
func auto() -> void:
	var some := false
	for k in Rules.STATIONS: for t in tiers():
		if picks[k][t] == NONE and game.rules.lv[k] >= level(t): picks[k][t] = 0 if LIKED.find(option(k, t, 0)[1]) <= LIKED.find(option(k, t, 1)[1]) else 1; some = true
	if some: _work(); game.boosts()
func bought(_k: int, _n: int) -> void: auto()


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


func rate_factor(k: int) -> float: return _more[k] * _stars[k]
func price_factor(k: int) -> float: return _less[k]
func shift_factor() -> float: return _shift


## Away time counts as it does in Rules: fully for a day, then a quarter. Measured from the last touch, so it does not matter how the time is sliced.
func passed(seconds: float, here: bool) -> void:
	if here and _due: _due = false; _star(); game.boosts()
	learn(seconds / 60.0); var sum := 0.0; var all := game.rules.rate()
	for k in Rules.STATIONS: if _away[k] > 0.0: sum += _away[k] * game.rules.station_rate(k)
	if sum <= 0.0 or all <= 0.0: return
	var a := game.last_seen - game.last_touch; if a < 1.0: away_got = 0.0
	var from := maxf(a, data.away_after); var to := maxf(a + seconds, data.away_after)
	var had := game.rules.life; game.rules.earn(sum / all * (game.rules.counted_away_hours(to / 3600.0) - game.rules.counted_away_hours(from / 3600.0)) * 3600.0); away_got += game.rules.life - had


func shifts(n: int) -> void: learn(float(mastery.quest) * n)


func rebuilt() -> void:
	for k in Rules.STATIONS: for t in tiers(): if picks[k][t] != NONE: last[k][t] = picks[k][t]
	picks = _blank(); auto(); _work()


# ---- mastery: something to work towards for the months after the fifth prestige. One business at a time gains it. Nothing waits for a click: when one is finished the next one follows by itself.

static var mastery: Dictionary = data.mastery
var points := PackedFloat64Array()        # for each business, the minutes it has been in training
var training := NONE
var news := false                         # a level was reached since you last looked
var _due := false                         # it counts from the next time you are here, so that time away pays the same however it is sliced
var on := PackedInt32Array()                # the levels that count already
var _stars := PackedFloat64Array()
static var _need: Array = []
## The points each level begins at, from level 1 on.
static func marks() -> Array:
	if _need.is_empty(): var x := 0.0; for m: float in mastery.minutes: x += m; _need.append(x)
	return _need
static func top() -> int: return marks().size()
static func most() -> float: return marks()[-1]
func mastery_open() -> bool: return game.rules.rank >= int(mastery.rank)
func star(k: int) -> int:
	var n := 0; while n < top() and points[k] >= marks()[n]: n += 1
	return n
func stars() -> int: return range(Rules.STATIONS).reduce(func(n: int, k: int) -> int: return n + star(k), 0)
func finished() -> int: return range(Rules.STATIONS).filter(func(k: int) -> bool: return points[k] >= most()).size()
## How far it is to the next level, from 0 to 1, and how many minutes without quests.
func star_share(k: int) -> float: var n := star(k); var from: float = marks()[n - 1] if n > 0 else 0.0; return 1.0 if n >= top() else (points[k] - from) / (marks()[n] - from)
func star_left(k: int) -> float: return 0.0 if points[k] >= most() else marks()[star(k)] - points[k]
## A business you have opened at some time, also if it is closed after a prestige.
func can_learn(k: int) -> bool: return k >= 0 and k < Rules.STATIONS and mastery_open() and points[k] < most() and k <= maxi(game.yard_high, game.rules.best)
func teach(k: int) -> bool:
	if not can_learn(k) or k == training: return false
	training = k; return true
## The one that earns most by itself: the furthest that is not finished.
func _next() -> int:
	for k in range(Rules.STATIONS - 1, -1, -1): if can_learn(k): return k
	return NONE
func learn(minutes: float) -> void:
	if not mastery_open(): return
	while minutes > 0.0:
		if not can_learn(training): training = _next()
		if training == NONE: return
		var x := minf(minutes, most() - points[training]); var n := star(training); minutes -= x; points[training] = most() if x >= most() - points[training] else points[training] + x
		if star(training) > n: news = true; _due = true
func _star() -> void:
	on.resize(Rules.STATIONS); for k in Rules.STATIONS: on[k] = star(k)
	_stars_()
func _stars_() -> void:
	_stars.resize(Rules.STATIONS); var all := 1.0 + Array(on).count(top()) * float(mastery.all) / 100.0
	for k in Rules.STATIONS: _stars[k] = (1.0 + on[k] * float(mastery.gain) / 100.0) * all
func mark(where: String) -> bool: return where == "goals" and news and mastery_open()


# ---- words

## One line saying what an option does.
static func says(k: int, t: int, i: int) -> String:
	var o := option(k, t, i); var pc := int(round(amount(k, t, i) * 100.0)); var line: String = data.lines[o[1]]
	return line % [pc, " and ".join(o.slice(2).map(func(to: float) -> String: return data.short[int(to)])).replace(" and the ", " and ")] if o[1] == "feed" else line % pc


## The names of what station k has, on one line.
func names(k: int) -> String:
	var out: Array[String] = []
	for t in tiers(): if picks[k][t] != NONE: out.append(option(k, t, picks[k][t])[0])
	return "  ·  ".join(out)


## Everything that works on station k, and what it does for others: a tooltip.
func details(k: int) -> String:
	var out: Array[String] = []; if star(k) > 0: out.append(mastery.ui.line % [star(k), star(k) * int(mastery.gain)])
	for t in tiers(): if picks[k][t] != NONE: out.append("%s: %s" % [option(k, t, picks[k][t])[0], says(k, t, picks[k][t])])
	for j in Rules.STATIONS: for t in tiers():
		if picks[j][t] == NONE: continue
		var o := option(j, t, picks[j][t]); if o[1] == "feed" and o.slice(2).any(func(to: float) -> bool: return int(to) == k): out.append(data.ui.from % [o[0], int(round(amount(j, t, picks[j][t]) * 100.0))])
	return "\n".join(out)


# ---- the screen

func panel(where: String, box: Control, _panels: Panels) -> void:
	if where != "away": return
	if away_got >= 1.0: var l := Kit.text(data.ui.earned % Game.fmt(away_got), 14, Pal.MUTED); box.add_child(l); box.move_child(l, 2)
	away_got = 0.0
