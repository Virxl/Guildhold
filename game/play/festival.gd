class_name Festival extends Feature
## Town events. There is always one, two a week: Monday to Thursday and Friday to Sunday (UTC). Which one follows from the date alone, so everybody has the same without a server.
## Each makes something better for a few days and nothing worse. Its three goals can be done at any time while it lasts; all three give a keepsake for the collection log (play/collection.gd). All numbers and words are in festival.json.
## With the clock put back the goals you have collected stay collected, and going forward gives no more than waiting would.

signal began                         # another event has started while you play
signal paid(gold: float)             # goals that were done and not collected, paid when their event ended

const DAY := 86400.0
const FAR := 60.0 * DAY              # with a clock that is wrong by more than this the events in between are passed over

static var data: Dictionary = Phone.read("res://play/festival.json")
static var ui: Dictionary = data.ui
var slot := -1                       # which half week it is, counted from the first Monday there is
var on := {}                         # the event of now, empty before the town has events
var done: Array[int] = [0, 0, 0]     # how far its goals are
var took: Array[bool] = [false, false, false]        # and whose reward you have
var kept := {}                       # id: its keepsake is yours
var serial := 0
var _from := INF; var _to := -INF; var _clicks := -1


func id() -> String: return "festival"
func reset() -> void: slot = -1; on = {}; kept = {}; _clicks = -1; _from = INF; _to = -INF; serial += 1; _clear()
func _clear() -> void: done.assign([0, 0, 0]); took.assign([false, false, false])
func to_dict() -> Dictionary: return {slot = slot, done = done, took = took, kept = kept.keys()}
func from_dict(d: Dictionary) -> void:
	reset(); slot = int(clampf(Game._n(d, "slot", -1.0), -1.0, 1e9))
	if d.get("done") is Array: for i in mini(3, d.done.size()): done[i] = int(clampf(Raid._num(d.done[i]), 0.0, 1e6))
	if d.get("took") is Array: for i in mini(3, d.took.size()): took[i] = d.took[i] is bool and d.took[i]
	if d.get("kept") is Array: for k: Variant in d.kept: if k is String and not by_id(k).is_empty(): kept[k] = true
	if slot >= 0: _look(game.last_seen, false)        # an older save hears of its first event a moment later


# ---- the calendar

static func by_id(k: String) -> Dictionary:
	for e: Dictionary in data.events: if e.id == k: return e
	return {}
static func slot_of(t: float) -> int: var w := GuildState.week_of(t); return w * 2 + int(t >= GuildState.week_start(w) + float(data.numbers.friday) * DAY)
static func start_of(s: int) -> float: return GuildState.week_start(floori(s / 2.0)) + (float(data.numbers.friday) * DAY if posmod(s, 2) == 1 else 0.0)
## Every event comes once in four weeks, and the next time in the other half of the week.
static func event_of(s: int) -> Dictionary: var n: int = data.events.size(); var i := posmod(s, n); return data.events[i ^ 1 if posmod(floori(s / float(n)), 2) == 1 else i]
func next() -> Dictionary: return event_of(slot + 1)
## Seconds until the next one.
func left(t := game.last_seen) -> float: return maxf(0.0, start_of(slot_of(t) + 1) - t)
## How far time may go in one step from a towards b, so that every hour is paid as its own event says.
func step(a: float, b: float) -> float:
	if not active() or b - a >= FAR: return INF
	if on.is_empty(): _look(a)        # the first event there is counts from its first second
	return left(a)


## The first hour has enough to learn. Events begin once the first raid is won.
func active() -> bool: return game.road.size() > 0 or game.rules.begun_again()


func passed(seconds: float, _here: bool) -> void: if seconds < 5.0 * DAY: _look(game.last_seen + seconds)        # longer pieces come only from a clock that is far off, see step
func _look(t: float, tell := true) -> void:
	if t < _from or t >= _to or on.is_empty() == active(): _turn(t, tell)
	if _clicks >= 0 and game.clicks > _clicks: _count("click", game.clicks - _clicks)
	_clicks = game.clicks


func _turn(t: float, tell: bool) -> void:
	var s := slot_of(t); _from = start_of(s); _to = start_of(s + 1); serial += 1; var was := on; var same := s == slot
	if s > slot:
		if not was.is_empty() and tell: var x := collect_all(); if x > 0.0: paid.emit(x)
		_clear()
	slot = s; on = event_of(s) if active() else {}
	for i in 3: if took[i] and not on.is_empty(): done[i] = need(i)
	if tell: game.boosts()
	if tell and not on.is_empty() and (was.is_empty() or not same): began.emit()


# ---- what it changes

func about(k: int) -> bool: return not on.is_empty() and (on.stations.is_empty() or float(k) in on.stations)
func _of(what: String) -> float: return float(on.get(what, 1.0))
func rate_factor(k: int) -> float: return _of("rate") if about(k) else 1.0
func price_factor(k: int) -> float: return _of("price") if about(k) else 1.0
func shift_factor() -> float: return _of("quests")
func click_factor() -> float: return _of("clicks")
func material_factor() -> float: return _of("materials")
func training_factor() -> float: return _of("training")
## The small mark on a card of the page Upgrades, or "".
func badge(kind: String, id_: String) -> String:
	if on.is_empty() or on.on != kind or (kind == "business" and not about(int(id_.substr(1)))) or (kind == "clicks" and id_ != "crowbar"): return ""
	return on.badge
func tip() -> String: return ui.tip % [on.name, on.short]


# ---- its goals

func bought(k: int, n: int) -> void: if k >= 0 and about(k): _count("level", n)
func shifts(n: int) -> void: _count("quest", n)
func trained(_bar: int, _many: int) -> void: _count("train", 1)
func _count(what: String, n: int) -> void:
	if on.is_empty(): return
	for i in 3: if on.goals[i][0] == what and done[i] < need(i): done[i] = mini(need(i), done[i] + n); serial += 1
func need(i: int) -> int: return int(on.goals[i][1])
func ready(i: int) -> bool: return not on.is_empty() and done[i] >= need(i) and not took[i]
func waiting() -> int: return range(3).filter(ready).size()
func says(i: int) -> String: var g: Array = on.goals[i]; var s: String = ui.goal["own" if g[0] == "level" and not on.stations.is_empty() else g[0]]; return s % need(i) if s.contains("%d") else s
## What one goal pays.
func gold() -> float: return Rules._mul(game.rules.rate(), float(data.numbers.minutes) * 60.0)
func collect(i: int) -> float:
	if i < 0 or i > 2 or not ready(i): return 0.0
	var x := gold(); game.rules._credit(x); took[i] = true; serial += 1; if took.all(func(b: bool) -> bool: return b): kept[on.id] = true
	return x
func collect_all() -> float: return range(3).reduce(func(a: float, i: int) -> float: return a + collect(i), 0.0)


# ---- the screen: ui/festival_sign.gd in the town and ui/festival_card.gd

func panel(where: String, box: Control, panels: Panels) -> void:
	if where == "festival" and not on.is_empty(): FestivalCard.new().setup(self, box, panels)
