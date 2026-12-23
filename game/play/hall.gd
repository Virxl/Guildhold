class_name Hall extends Feature
## The guild hall: six buildings that belong to the whole guild. You and the members donate, and every level helps everybody for good.
## A level needs a number of donations from everybody together, and at least a third of them must be yours, so the members never finish one without you.
## Each donation of yours costs more than your last one in the same building, and the price falls again with time. All numbers and words are in hall.json, the page is ui/hall_page.gd.
## What you gave is kept apart from what the others gave, everywhere. It counts by itself, whoever the others are.

signal raised(k: int)                # building k has a new level

const N := 6
const TREASURY := 0
const YARD := 1
const WORKSHOP := 2
const TAVERN := 3
const LIBRARY := 4
const VAULT := 5
const MOST := 1000000000
const STEP := 5.0                    # seconds: the members are looked after this often
const HOTTEST := 200.0

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/hall.json"))
static var num: Dictionary = data.numbers
var lv: Array[int] = []
var mine: Array[int] = []            # your donations for the level being built
var others: Array[int] = []          # and everybody else's
var mine_all: Array[int] = []        # all you ever gave to each building
var others_all: Array[int] = []
var heat: Array[float] = []          # how often your price has risen and not yet fallen again
var given: Array[int] = []           # what each of the eleven gave
var due: Array[float] = []           # how near each of them is to their next donation: at 1 they give
var log_: Array = []                 # the last donations, newest first: {who, k, n, at}. 0 is you
var top := 0.0                       # the best income there has been: prices go by this
var clock := 0.0                     # up to when the members have been looked after. It never goes back, so putting the PC's clock back and forth gains nothing
var opened := false
var seen := false                    # you have looked at it
var fresh: Array[int] = []           # new levels you have not been shown yet
var gone := {n = 0, up = []}         # what the members did while you were away, until you are told
var version := 0                     # goes up whenever something on the screen would change
var rng := RandomNumberGenerator.new()


func id() -> String: return "hall"
func _init() -> void: rng.randomize()
func reset() -> void:
	for a: Array in [lv, mine, others, mine_all, others_all]: a.resize(N); a.fill(0)
	heat.resize(N); heat.fill(0.0); given.resize(Crew.N); given.fill(0); due.resize(Crew.N); due.fill(0.0); log_.clear(); fresh.clear(); gone = {n = 0, up = []}; top = 0.0; clock = 0.0; opened = false; seen = false; version += 1
func to_dict() -> Dictionary:
	var b := {}
	for k in N: b[data.buildings[k].id] = {level = lv[k], mine = mine[k], others = others[k], mine_all = mine_all[k], others_all = others_all[k], heat = heat[k]}
	return {opened = opened, seen = seen, top = top, clock = clock, buildings = b, given = given, due = due, log = log_, fresh = _ids(fresh), gone = {n = gone.n, up = _ids(gone.up)}}
func from_dict(d: Dictionary) -> void:
	reset(); opened = d.get("opened") is bool and d.opened; seen = opened and d.get("seen") is bool and d.seen; top = clampf(Game._n(d, "top", 0.0), 0.0, game.rules.life)
	if not opened: return        # nothing can have been given yet
	clock = clampf(Game._n(d, "clock", game.last_seen), 0.0, game.last_seen + 366.0 * 86400.0); var b: Dictionary = d.buildings if d.get("buildings") is Dictionary else {}
	for k in N:
		var x: Dictionary = b[data.buildings[k].id] if b.get(data.buildings[k].id) is Dictionary else {}; lv[k] = _whole(x.get("level"), most()); heat[k] = clampf(Game._n(x, "heat", 0.0), 0.0, HOTTEST)
		if not full(k): mine[k] = _whole(x.get("mine"), need(k) - 1); others[k] = _whole(x.get("others"), mini(room(k), need(k) - 1 - mine[k]))
		mine_all[k] = maxi(mine[k], _whole(x.get("mine_all"))); others_all[k] = maxi(others[k], _whole(x.get("others_all")))
	for i in Crew.N:
		if d.get("given") is Array and i < d.given.size(): given[i] = _whole(d.given[i])
		if d.get("due") is Array and i < d.due.size(): due[i] = clampf(Raid._num(d.due[i]), 0.0, 1.0)
	if d.get("log") is Array: for e: Variant in d.log: if e is Dictionary and log_.size() < int(num.log): log_.append({who = _whole(e.get("who"), Crew.N), k = _whole(e.get("k"), N - 1), n = maxi(1, _whole(e.get("n"))), at = Game._n(e, "at", 0.0)})
	fresh.assign(_known(d.get("fresh"))); if d.get("gone") is Dictionary: gone = {n = _whole(d.gone.get("n")), up = _known(d.gone.get("up"))}
static func _whole(v: Variant, highest := MOST) -> int: return int(clampf(Raid._num(v), 0.0, float(highest)))
static func _ids(a: Array) -> Array: return a.map(func(k: int) -> String: return data.buildings[k].id)
static func _known(v: Variant) -> Array: return range(N).filter(func(k: int) -> bool: return data.buildings[k].id in v) if v is Array else []


# ---- the buildings

## The hall opens with the first raid won.
func open() -> bool: return opened or game.road.size() > 0 or game.week_n > 0
func level(k: int) -> int: return lv[k]
static func most() -> int: return num.need.size()
func full(k: int) -> bool: return lv[k] >= most()
## How many donations the next level needs from everybody together, how many of them at least from you, and how many the others give at most.
func need(k: int) -> int: return int(num.need[mini(lv[k], most() - 1)])
func yours(k: int) -> int: return ceili(need(k) / float(num.yours) - 1e-9)
func room(k: int) -> int: return need(k) - yours(k)
func levels() -> int: return sum(lv)
static func sum(a: Array) -> int: return a.reduce(func(x: int, y: int) -> int: return x + y, 0)


# ---- what you give

## The best income there has been. Prices go by this, so nothing gets cheap because your income has just fallen, as after a prestige.
func income() -> float: return maxf(maxf(top, game.rules.rate()), float((game.feature("goals") as Goals).top.rate))
## What your next donation costs, in minutes of that income.
func minutes(k: int) -> float: return float(num.minutes) * pow(float(num.rise), heat[k])
func price(k: int) -> float: return maxf(1.0, Rules._mul(minutes(k) * 60.0, income()))
func can_pay(k: int) -> bool: return k >= 0 and k < N and open() and not full(k) and game.rules.bank >= price(k) and price(k) < Rules.MAX_VALUE
func pay(k: int) -> bool:
	if not can_pay(k): return false
	_open(); game.rules.bank -= price(k); heat[k] = minf(HOTTEST, heat[k] + 1.0); mine[k] += 1; mine_all[k] = mini(MOST, mine_all[k] + 1); _note(0, k, game.now()); _check(k); return true
## The wisest donation now: what helps most for the least. Never more than your third: -1 when it is better to wait for the others.
func best() -> int:
	var out := -1; var score := 0.0
	if open(): for k in N: if not full(k) and mine[k] < yours(k): var x := float(data.buildings[k].worth) / minutes(k) / need(k); if x > score: score = x; out = k
	return out
## Whether you could finish a level right now, because the others have given their part.
func ripe(k: int) -> bool:
	if full(k) or others[k] < room(k): return false
	var r := float(num.rise); return game.rules.bank >= Rules._mul(price(k), (pow(r, yours(k) - mine[k]) - 1.0) / (r - 1.0))


## A level is reached with enough donations, a third of them yours.
func _check(k: int) -> void:
	version += 1
	if full(k) or mine[k] < yours(k) or mine[k] + others[k] < need(k): return
	lv[k] += 1; mine[k] = 0; others[k] = 0; if k not in fresh: fresh.append(k)
	game.boosts(); raised.emit(k)


func _note(who: int, k: int, at: float) -> void:
	for i in log_.size():        # somebody who gives again to the same building keeps to one line for a while
		var e: Dictionary = log_[i]
		if e.who == who and e.k == k and at - float(e.at) < (600.0 if who == 0 else 43200.0): e.n += 1; e.at = at; log_.remove_at(i); log_.push_front(e); return
	log_.push_front({who = who, k = k, n = 1, at = at}); if log_.size() > int(num.log): log_.pop_back()


# ---- what the members give

## How often member i donates in a day. The better they are the more often, and the Tavern helps.
func a_day(i: int) -> float: return minf(float(num.gives_most), float(num.gives) + float(num.gives_level) * (game.feature("crew") as Crew).overall(i)) * _bonus(TAVERN)
func _give(i: int, k: int, at: float) -> void: others[k] += 1; others_all[k] = mini(MOST, others_all[k] + 1); given[i] = mini(MOST, given[i] + 1); _note(i + 1, k, at); _check(k)
## Where a member gives: rather where you have given too, and rather to what is behind. -1 when everything waits for you.
func _pick() -> int:
	var w := PackedFloat64Array(); var all := 0.0; var out := -1
	for k in N: var x := 0.0 if full(k) or others[k] >= room(k) else (2.0 if mine[k] > 0 else 1.0) * (1.2 - others[k] / float(room(k))) / (1.0 + lv[k]); w.append(x); all += x
	var r := rng.randf() * all
	for k in N: if w[k] > 0.0 and (out < 0 or r > 0.0): out = k; r -= w[k]
	return out


## On the first day everybody who is there gives something, so that you see how it works: the first building only waits for you.
func _open() -> void:
	if opened: return
	opened = true; clock = maxf(clock, game.now()); version += 1
	for i in game.crew:
		due[i] = fposmod(i * 0.37, 1.0)
		for k in N: if others[k] < room(k): _give(i, k, game.now()); break


func passed(seconds: float, _here: bool) -> void:
	top = maxf(top, game.rules.rate())
	if not open(): return
	_open(); for k in N: heat[k] = maxf(0.0, heat[k] - seconds / float(num.falls))
	var end := game.last_seen + seconds; var t := end - clock
	if t < STEP: return
	clock = end; var speed: Array[float] = []; var was := sum(others_all); var ups := lv.duplicate()
	for i in game.crew: speed.append(a_day(i) / 86400.0); due[i] += t * speed[i]
	while true:        # one after the other, in the order in which it happened
		var who := -1; var ago_ := -1.0
		for i in game.crew: if due[i] >= 1.0 and (due[i] - 1.0) / speed[i] > ago_: ago_ = (due[i] - 1.0) / speed[i]; who = i
		if who < 0: break
		var k := _pick()
		if k < 0:        # everything waits for you. They have their next donation ready, but do not save up more
			for i in game.crew: due[i] = minf(due[i], 1.0)
			break
		due[who] -= 1.0; _give(who, k, end - ago_)
	if t < 600.0: return
	gone.n = mini(MOST, int(gone.n) + sum(others_all) - was)
	for k in N: if lv[k] > ups[k] and k not in gone.up: gone.up.append(k)


# ---- what it is good for

## What building k multiplies by: compounding, or the same step each time.
func _bonus(k: int, more := 0) -> float: var b: Dictionary = data.buildings[k]; return pow(float(b.times), lv[k] + more) if b.has("times") else 1.0 + (lv[k] + more) * float(b.add) / 100.0
func rate_factor(_k: int) -> float: return _bonus(TREASURY)
func price_factor(_k: int) -> float: return _bonus(WORKSHOP)
func shift_factor() -> float: return _bonus(TAVERN)
func raid_factor() -> float: return _bonus(YARD)        # for the members' part of the strength only: see Raid.gang
func click_factor() -> float: return _bonus(VAULT)
func learn_factor() -> float: return _bonus(LIBRARY)


# ---- in words

static func name_(k: int) -> String: return data.buildings[k].name
func percent(k: int, more := 0) -> int: return roundi(absf(_bonus(k, more) - 1.0) * 100.0)
func now_(k: int) -> String: return data.buildings[k].now % percent(k) if lv[k] > 0 else str(data.ui.nothing)
func then_(k: int) -> String: return data.ui.full if full(k) else data.ui.next % [lv[k] + 1, (data.buildings[k].now if lv[k] == 0 else data.buildings[k].then) % percent(k, 1)]
func line(e: Dictionary) -> String: return data.ui.gave % [data.ui.you_name if e.who == 0 else str(game.content.company[int(e.who) - 1].name), e.n, name_(e.k)]
func ago(e: Dictionary) -> String: var s := game.now() - float(e.at); return data.ui.now if s < 60.0 else data.ui.ago[0] % int(s / 60.0) if s < 3600.0 else data.ui.ago[1] % int(s / 3600.0) if s < 86400.0 else data.ui.ago[2] % int(minf(s / 86400.0, 999.0))


# ---- the screen

var tab := "hall"
func mark(where: String) -> bool: return where == "company" and open() and (not seen or not fresh.is_empty() or range(N).any(ripe))


## The page Guild with its two tabs. False while there is no hall yet: then the members have the page to themselves.
func page(panels: Panels) -> bool:
	if not open(): return false
	_open(); var p := HallPage.new(); panels.body.add_child(p); p.setup(self, panels); return true


## The page always opens on the hall. And what the members gave while you were away, when you come back.
func panel(where: String, box: Control, _panels: Panels) -> void:
	if where in Panels.PAGES and where != "company": tab = "hall"
	if where != "away" or int(gone.n) == 0: return
	var u: Dictionary = data.ui; var s: String = u.away_one if int(gone.n) == 1 else u.away % gone.n
	for k: int in gone.up: s += " " + u.away_up % [name_(k), lv[k]]
	var at := box.get_child_count()
	for c in box.get_children(): if c is Button: at = c.get_index(); break
	var l := PageBits.centred(Kit.wrap(s, 15, Pal.CREAM)); box.add_child(l); box.move_child(l, at); var g := Kit.gap(0, 14); box.add_child(g); box.move_child(g, at + 1); gone = {n = 0, up = []}
