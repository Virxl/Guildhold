class_name Pets extends Feature
## Pets: a long-term thing to collect. Every pet you have gives a small lasting bonus. One of them is with you, follows you around the town and gains levels while time passes and quests are done.
## All numbers and words are in pets.json. What a pet asks for is read from the game itself, so an old save gets what it has already earned. Nothing here is ever lost.

const MOST := 1000000000
const ROLLS := 5000                  # no more clicks than this are looked at in one go

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/pets.json"))
static var all: Array = data.list
static var ui: Dictionary = data.ui
var have := {}                       # pet: the points it has
var fresh := {}                      # pets you have not looked at yet
var with := ""                       # the one that is with you
var news: Array = []                 # what the town should tell you: [title, line], see world/pet.gd
var ask := false                     # the note about it has been clicked: show the page of the pets
var serial := 0                      # goes up when there is a new pet, another one with you, or a new level
var rng := RandomNumberGenerator.new()
var _clicks := -1                    # up to where your clicks have been looked at
var _due := false                    # there is a new bonus, which counts from the next look on
var _credit := false                 # this save knew nothing of pets: what it has earned comes all at once
var _sum := {}


func _init() -> void: rng.randomize()
func id() -> String: return "pets"
func reset() -> void: have.clear(); fresh.clear(); news.clear(); with = ""; ask = false; serial += 1; _clicks = -1; _due = false; _credit = false; _add_up()
func to_dict() -> Dictionary: return {have = have, fresh = fresh.keys(), with = with}
func from_dict(d: Dictionary) -> void:
	reset(); _credit = not d.get("have") is Dictionary
	if not _credit: for p: Dictionary in all: if d.have.has(p.id): have[p.id] = clampf(Game._n(d.have, p.id, 0.0), 0.0, most())
	if d.get("fresh") is Array: for k: Variant in d.fresh: if k is String and have.has(k): fresh[k] = true
	if d.get("with") is String and have.has(d.with): with = d.with
	elif not have.is_empty(): with = have.keys()[0]
	_add_up()


static func pet(id_: String) -> Dictionary:
	for p: Dictionary in all: if p.id == id_: return p
	return {}


# ---- levels

static var _marks: Array = []
## The points a level begins at, from level 1.
static func marks() -> Array:
	if _marks.is_empty(): var x := 0.0; _marks = [0.0]; for s: float in data.steps: x += s; _marks.append(x)
	return _marks
static func top() -> int: return marks().size()
static func most() -> float: return marks()[-1]
func level(id_: String) -> int:
	if not have.has(id_): return 0
	var n := 1; while n < top() and have[id_] >= marks()[n]: n += 1
	return n
## How far it is to the next level, from 0 to 1.
func share(id_: String) -> float:
	var n := level(id_); if n == 0: return 0.0
	return 1.0 if n >= top() else (have[id_] - marks()[n - 1]) / (marks()[n] - marks()[n - 1])
## Minutes to the next level, without quests.
func left(id_: String) -> float: var n := level(id_); return 0.0 if n >= top() else marks()[n] - have[id_]


func _grow(points: float) -> void:
	if not have.has(with) or points <= 0.0 or have[with] >= most(): return
	var n := level(with); have[with] = minf(most(), have[with] + points); if level(with) == n: return
	serial += 1; _due = true; if level(with) >= top(): news.append([ui.grown % pet(with).name, ui.grown_line])


## Another one comes with you. The one before keeps its level.
func take(id_: String) -> void: if have.has(id_) and id_ != with: with = id_; serial += 1


# ---- how you come by them

func has(id_: String) -> bool: return have.has(id_)
static func find(p: Dictionary) -> bool: return p.from in ["quest", "chest", "boss"]
## What a pet asks for, and how much of it there is.
static func goal(p: Dictionary) -> int: return int(p.sure if find(p) else p.n)
func count(p: Dictionary) -> int:
	match p.from:
		"open": return maxi(game.yard_high + 1, Rules.STATIONS - Array(game.rules.lv).count(0))
		"clicks", "chest": return game.clicks
		"quests", "quest": return game.shifts_worked
		"wins": return game.road.size()
		"rank": return game.rules.rank + game.rules.renewals
		"boss": return game.road.filter(func(e: Dictionary) -> bool: return _fits(p, int(e.n))).size()
	return 0
func _fits(p: Dictionary, n: int) -> bool: return game.week_info(n).silhouette == p.boss
## The names of the bosses it can come from.
func bosses(p: Dictionary) -> Array: return game.content.weeks.filter(func(w: Dictionary) -> bool: return w.silhouette == p.boss).map(func(w: Dictionary) -> String: return w.tower)


## They come with the goals, once the first steps are done.
func open() -> bool: return game.road.size() > 0 or game.rules.begun_again() or (game.feature("guild") as Guild).has()
func _get_pet(p: Dictionary) -> void:
	if have.has(p.id): return
	have[p.id] = 0.0; fresh[p.id] = true; serial += 1; if with == "": with = p.id
	if not _credit: news.append([ui.toast % p.name, says(p)])
	_due = true
## Everything that has been reached by now. A find comes at the latest here. The town looks once a second (world/pet.gd). New bonuses count from here on and not while time is worked off, so the time away pays the same however it is sliced.
func look() -> void:
	if not open(): return
	for p: Dictionary in all: if not have.has(p.id) and count(p) >= goal(p): _get_pet(p)
	if _credit and not have.is_empty(): news.append([ui.toast_many % have.size() if have.size() > 1 else ui.toast % pet(with).name, ui.toast_line])        # one note for all of them
	_credit = false; if _due: _due = false; _add_up(); game.boosts()
func _roll(kind: String, times: int) -> void:
	for p: Dictionary in all:
		if p.from != kind or have.has(p.id): continue
		for i in mini(times, ROLLS): if rng.randf() * float(p.one_in) < 1.0: _get_pet(p); break


func passed(seconds: float, _here: bool) -> void:
	var from := _clicks; _clicks = game.clicks; if not open(): return
	if from >= 0 and _clicks > from: _roll("chest", _clicks - from)
	_grow(seconds / 60.0)
func shifts(n: int) -> void: if open(): _roll("quest", n); _grow(float(data.quest) * n)
func raided(e: Dictionary) -> void:
	for p: Dictionary in all: if p.from == "boss" and not have.has(p.id) and _fits(p, int(e.n)) and rng.randf() * float(p.one_in) < 1.0: _get_pet(p)


# ---- what they give

## Percent, at a level.
static func worth(p: Dictionary, n: int) -> float: return 0.0 if n < 1 else float(p.base) + float(p.step) * (n - 1)
func _add_up() -> void: _sum = {}; for k: String in have: var p := pet(k); _sum[p.gives] = float(_sum.get(p.gives, 0.0)) + worth(p, level(k))
func _more(what: String) -> float: return 1.0 + float(_sum.get(what, 0.0)) / 100.0
func rate_factor(_k: int) -> float: return _more("gold")
func click_factor() -> float: return _more("clicks")
func shift_factor() -> float: return _more("quests")


# ---- in words

static func _num(x: float) -> String: return "%d" % roundi(x) if absf(x - roundf(x)) < 0.05 else "%.1f" % x
## "+2.4% gold", now, or at another level.
func says(p: Dictionary, n := 0) -> String: return data.gives[p.gives] % _num(worth(p, n if n > 0 else maxi(1, level(p.id))))
## Everything together.
func sum() -> String:
	var out: Array[String] = []; for k: String in data.gives: if _sum.has(k): var s: String = data.gives[k] % _num(_sum[k]); out.append(s if out.is_empty() else s.left(1).to_lower() + s.substr(1))
	return ", ".join(out)
## How to get it, in a few words, and with everything there is to know.
func how(p: Dictionary) -> String:
	match p.from:
		"open", "wins": return data.how[p.from] % int(p.n)
		"clicks", "quests": return data.how[p.from] % Goals.count(int(p.n))
		"boss": return data.how.boss % bosses(p)[0]
	return data.how[p.from]
## The count at which a find comes for certain.
func latest(p: Dictionary) -> String: return data.latest[p.from] % Goals.count(int(p.sure))
func tip(p: Dictionary) -> String:
	if not find(p): return how(p)
	return data.tip[p.from] % ((bosses(p) if p.from == "boss" else []) + [Goals.count(int(p.one_in)), Goals.count(int(p.sure)), Goals.count(count(p))])
