class_name Collection extends Feature
## The collection log: pages (sets) of things to find or do. Whatever has been found once stays found. A complete page gives a reward when you collect it: a title, a lasting bonus, or both.
## Most entries are read from the game itself, so an old save gets its credit. The rare finds from quests and from the treasure chest are rolled here. All numbers and words are in collection.json.
## Equipment is known only through the feature "armory": items(), owned(id), materials(), found_material(id) and its signal got. Without it those pages are not there.

signal found(name_: String)          # a new entry, never for what an old save is credited with

const KINDS: Array[String] = ["beat", "mat", "item", "quest", "chest", "open", "hall", "level", "wins", "fest"]
const MOST := 1000000000
const ROLLS := 5000                  # no more clicks than this are looked at in one go
const KEPT := 4000                   # and no save has more entries than this

static var data: Dictionary = Phone.read("res://play/collection.json")
static var num: Dictionary = data.numbers
static var ui: Dictionary = data.ui
var have := {}                       # entry: how often it was found, at least 1
var fresh := {}                      # entries you have not looked at yet
var taken := {}                      # pages and milestones whose reward you have
var since := {}                      # rare find: tries without it
var worn := ""                       # the page whose title you show
var serial := 0                      # goes up when anything here changes
var rng := RandomNumberGenerator.new()
var _clicks := -1                    # up to where your clicks have been counted
var _wait := 0.0
var _quiet := false                  # nothing is announced the first time after loading
var _credit := false                 # nor marked as new, when the save knew nothing of the log
var _sum := {}                       # each kind of bonus, added up
var _sets: Array = []
var _total := {}                     # every entry once
var _built := -1
var _gear: Feature


func _init() -> void: rng.randomize()
func id() -> String: return "collection"
func reset() -> void: have.clear(); fresh.clear(); taken.clear(); since.clear(); worn = ""; serial += 1; _clicks = -1; _wait = 0.0; _quiet = false; _credit = false; _add_up()
func to_dict() -> Dictionary: return {have = have, fresh = fresh.keys(), taken = taken.keys(), since = since, worn = worn, clicks = _clicks}
func from_dict(d: Dictionary) -> void:
	reset(); _quiet = true; _credit = not d.get("have") is Dictionary
	if not _credit:
		for k: Variant in d.have: if k is String and k.length() < 100 and k.get_slice(":", 0) in KINDS and k.contains(":") and have.size() < KEPT: have[k] = int(clampf(Game._n(d.have, k, 1.0), 1.0, MOST))
	if d.get("fresh") is Array: for k: Variant in d.fresh: if k is String and have.has(k): fresh[k] = true
	if d.get("taken") is Array: for k: Variant in d.taken: if k is String and not reward_of(k).is_empty(): taken[k] = true
	if d.get("since") is Dictionary: for kind: String in data.finds: for f: Dictionary in data.finds[kind]: var k := "%s:%s" % [kind, f.id]; if d.since.has(k) and not have.has(k): since[k] = int(clampf(Game._n(d.since, k, 0.0), 0.0, sure(f)))
	if d.get("worn") is String and titled(d.worn): worn = d.worn
	_clicks = int(clampf(Game._n(d, "clicks", -1.0), -1.0, MOST)); _add_up()


# ---- the pages. Each is {id, group, name, about, entries, boss, gear}; an entry is {key, kind, name, id, n, goal}

func armory() -> Feature: return game.feature("armory")
func sets() -> Array:
	var a := armory(); var now_ := a.get_instance_id() if a else 0; if now_ == _built: return _sets
	_built = now_; _sets = []; _total = {}
	if a and _gear != a: _gear = a; if a.has_signal("got"): a.connect("got", func(_id: Variant) -> void: look())
	var items: Array = a.call("items") if a else []; var mats: Array = a.call("materials") if a else []; var w: Dictionary = data.names; var say: Dictionary = data.about_set
	for n in GuildState.bosses():
		var name_ := boss_name(n); var e := [_entry("beat", str(n), w.beat % name_, n)]
		for m: Dictionary in mats: if int(m.boss) == n: e.append(_entry("mat", str(m.id), m.name, n))
		for i: Dictionary in items: if _drops(i) and int(i.boss) == n: e.append(_item(i))
		_page("boss%d" % n, "bosses", name_, say.boss, e).boss = n
	for t in range(1, data.tiers.size() + 1):
		var of := items.filter(func(i: Dictionary) -> bool: return not _drops(i) and int(i.tier) == t); if not of.is_empty(): _page("tier%d" % t, "gear", w.tier % t, say.tier_boss if t >= int(num.boss_tier) else say.tier, of.map(_item))
	var rare := items.filter(_drops); if not rare.is_empty(): _page("jewelry", "gear", w.jewelry, say.jewelry, rare.map(_item))
	for kind: String in data.finds: _page(kind, "other", w[kind], say[kind], data.finds[kind].map(func(f: Dictionary) -> Dictionary: var e := _entry(kind, f.id, f.name, 0, int(f.one_in)); e.find = f; return e))
	for q: Array in num.levels: var l := int(q[0]); _page("open%d" % l, "other", w.open % l, say.open % l if int(q[1]) == Rules.STATIONS else say.open_first % [int(q[1]), l], range(int(q[1])).map(func(k: int) -> Dictionary: return _entry("open", "%d@%d" % [k, int(l)], game.content.stations[k].name, k, int(l))))
	var h := []; for l: float in num.hall_levels: for k in GuildState.buildings(): h.append(_entry("hall", "%s@%d" % [GuildState.data.buildings[k].id, int(l)], w.hall_at % [Hall.name_(k), int(l)], k, int(l)))
	_page("hall", "other", w.hall, say.hall, h)
	_page("guild", "other", w.guild, say.guild, num.guild_levels.map(func(l: float) -> Dictionary: return _entry("level", str(int(l)), w.level % int(l), 0, int(l))) + num.wins.map(func(l: float) -> Dictionary: return _entry("wins", str(int(l)), w.wins % int(l), 0, int(l))))
	var f := game.feature("festival"); if f: _page("festival", "other", w.festival, say.festival, Festival.data.events.map(func(x: Dictionary) -> Dictionary: var e := _entry("fest", x.id, x.keep); e.of = x.name; return e))
	return _sets
func _entry(kind: String, id_: String, name_: String, n := 0, goal := 1) -> Dictionary: return {key = "%s:%s" % [kind, id_], kind = kind, name = name_, id = id_, n = n, goal = goal}
func _item(i: Dictionary) -> Dictionary: var e := _entry("item", str(i.id), i.name, int(i.boss), int(i.tier)); e.drop = _drops(i); return e
func _page(id_: String, group: String, name_: String, about: String, entries: Array) -> Dictionary:
	for e: Dictionary in entries: _total[e.key] = true
	var s := {id = id_, group = group, name = name_, about = about, entries = entries, boss = -1}; _sets.append(s); return s
## Rings and amulets of a boss drop whole. Everything else is crafted, also when a boss has the material.
static func _drops(i: Dictionary) -> bool: return int(i.boss) >= 0 and str(i.slot) in ["ring", "amulet"]
func boss_name(n: int) -> String: return game.content.weeks[n].tower
func page(id_: String) -> Dictionary:
	for s: Dictionary in sets(): if s.id == id_: return s
	return {}


# ---- what has been found

func has(e: Dictionary) -> bool: return have.has(e.key)
func count(s: Dictionary) -> int: return s.entries.filter(has).size()
func full(s: Dictionary) -> bool: return s.entries.all(has)
func total() -> int: sets(); return _total.size()
func total_found() -> int: sets(); return _total.keys().filter(func(k: String) -> bool: return have.has(k)).size()
func news(s: Dictionary) -> bool: return s.entries.any(func(e: Dictionary) -> bool: return fresh.has(e.key))
## You have looked at this page. Says what was new on it.
func seen(s: Dictionary) -> Array:
	var out: Array = s.entries.filter(func(e: Dictionary) -> bool: return fresh.has(e.key)).map(func(e: Dictionary) -> String: return e.key)
	for k: String in out: fresh.erase(k)
	return out


func _find(key: String, name_: String) -> void:
	have[key] = mini(MOST, int(have.get(key, 0)) + 1); since.erase(key); if have[key] > 1: return
	serial += 1; if not _credit: fresh[key] = true
	if not _quiet: found.emit(name_)


## Read everything there is to read from the game.
func look() -> void:
	for s: Dictionary in sets(): for e: Dictionary in s.entries: if not have.has(e.key) and _reached(e): _find(e.key, e.name)
func _reached(e: Dictionary) -> bool:
	match e.kind:
		"mat": return armory().call("found_material", e.id)
		"item": return armory().call("owned", e.id)
		"quest", "chest": return false
		"fest": return (game.feature("festival") as Festival).kept.has(e.id)
	return now_(e) >= e.goal
## How far an entry has got, where it is a number.
func now_(e: Dictionary) -> int:
	match e.kind:
		"beat": return game.road.filter(func(x: Dictionary) -> bool: return int(x.n) % GuildState.bosses() == e.n).size()
		"open": return game.rules.lv[e.n]
		"hall": return (game.feature("hall") as Hall).level(e.n)
		"level": var g: Guild = game.feature("guild"); return g.state().level() if g.has() else 0
		"wins": return game.road.size()
	return int(have.get(e.key, 0))


## It begins with the goals, once the first steps are done.
func open() -> bool: return game.road.size() > 0 or game.rules.begun_again() or (game.feature("guild") as Guild).has()
func passed(seconds: float, _here: bool) -> void:
	var from := _clicks; _clicks = game.clicks; if not open(): return
	if from >= 0 and _clicks > from: _roll("chest", mini(ROLLS, _clicks - from))
	_wait -= seconds; if _wait > 0.0: return
	_wait = 1.0; look(); _quiet = false; _credit = false
func shifts(n: int) -> void: if open(): _roll("quest", mini(ROLLS, n))
func raided(_e: Dictionary) -> void: look()
func bought(_k: int, _n: int) -> void: if open(): look()
## The levels are about to go: what they have reached is kept, also while the log is not open yet. Then without a word, as it opens a moment later.
func before_prestige() -> void:
	if not open(): _quiet = true
	look()


# ---- rare finds: each has its own chance every time, and comes for certain when it has stayed away too long

static func sure(f: Dictionary) -> int: return int(float(f.one_in) * float(num.sure))
func _roll(kind: String, times: int) -> void:
	for f: Dictionary in data.finds[kind]:
		var key := "%s:%s" % [kind, f.id]; var p := 1.0 / float(f.one_in)
		for i in times:
			var hit := rng.randf() < p
			if not have.has(key): since[key] = int(since.get(key, 0)) + 1; hit = hit or since[key] >= sure(f)
			if hit: _find(key, f.name)


# ---- rewards

## What a page or a milestone ("m0" to "m3") gives. Empty for one that does not exist.
static func reward_of(id_: String) -> Dictionary:
	for q: Array in [["boss", data.bosses, 0], ["tier", data.tiers, 1], ["m", data.milestones, 0]]:
		var n := id_.trim_prefix(q[0]); if id_.begins_with(q[0]) and n.is_valid_int() and n == str(int(n)): var i := int(n) - int(q[2]); return q[1][i] if i >= 0 and i < q[1].size() else {}
	return data.sets.get(id_, {})
## In words: "Title: Troll slayer", "+10% income".
static func gives(id_: String) -> Array[String]:
	var r := reward_of(id_); var out: Array[String] = []; if r.has("title"): out.append(ui.title % r.title)
	out.append_array(_words(r)); return out
static func _words(r: Dictionary) -> Array[String]:
	var out: Array[String] = []; for q: Array in data.gives: if int(r.get(q[0], 0)) > 0: out.append(q[1] % int(r[q[0]]))
	return out
## All lasting bonuses you have, in words.
func bonuses() -> Array[String]: return _words(_sum)


## How many entries milestone i asks for.
func milestone_at(i: int) -> int: return ceili(total() * float(data.milestones[i].share) - 1e-6)
## The first milestone whose reward you do not have, or -1.
func milestone() -> int:
	for i in data.milestones.size(): if not taken.has("m%d" % i): return i
	return -1
var _waits: Array[String] = []; var _looked := []        # it is asked for several times a second
## Its reward waits to be collected.
func ready(id_: String) -> bool:
	if taken.has(id_) or reward_of(id_).is_empty(): return false
	if id_.begins_with("m"): return total_found() >= milestone_at(int(id_.trim_prefix("m")))
	var s := page(id_); return not s.is_empty() and full(s)
func waiting() -> Array[String]:
	var key := [serial, have.size(), taken.size(), _built]; if key == _looked: return _waits.duplicate()
	var out: Array[String] = []; for s: Dictionary in sets(): if ready(s.id): out.append(s.id)
	for i in data.milestones.size(): if ready("m%d" % i): out.append("m%d" % i)
	_looked = [serial, have.size(), taken.size(), _built]; _waits = out.duplicate(); return out
## Take a reward. False if there is none to take. Your first title is shown at once.
func collect(id_: String) -> bool:
	if not ready(id_): return false
	var first := titles().is_empty(); taken[id_] = true; if first and titled(id_): worn = id_
	serial += 1; _add_up(); game.boosts(); return true
func _add_up() -> void:
	_sum = {}; for k: String in taken: var r := reward_of(k); for q: Array in data.gives: _sum[q[0]] = int(_sum.get(q[0], 0)) + int(r.get(q[0], 0))
func _more(what: String) -> float: return 1.0 + int(_sum.get(what, 0)) / 100.0
func rate_factor(_k: int) -> float: return _more("income")
func price_factor(_k: int) -> float: return 1.0 - int(_sum.get("price", 0)) / 100.0
func shift_factor() -> float: return _more("quests")
func click_factor() -> float: return _more("clicks")
func material_factor() -> float: return _more("learn")
func raid_points(_bar: int) -> int: return int(_sum.get("raid", 0))


# ---- titles

func titled(id_: String) -> bool: return taken.has(id_) and reward_of(id_).has("title")
## The pages whose title you may use.
func titles() -> Array: return taken.keys().filter(titled)
## The title under your name, or "".
func title() -> String: return reward_of(worn).title if titled(worn) else ""
func wear(id_: String) -> void: worn = id_ if titled(id_) else ""; serial += 1
## The next title in your list, or the one before. No title is one of them.
func turn(way: int) -> void: var all := [""] + titles(); wear(all[posmod(all.find(worn) + way, all.size())])


# ---- in words

## Under the picture: what is still missing, or how often it was found.
func short(e: Dictionary) -> String:
	var w: Dictionary = data.short; var n := now_(e)
	if has(e):
		match e.kind:
			"beat": return w.beat_many % n if n > 1 else w.beat_one
			"quest", "chest": return w.times % n if n > 1 else w.found
			"mat", "item", "fest": return w.owned
		return w.reached
	match e.kind:
		"beat", "mat": return w[e.kind]
		"fest": return e.of
		"item": return w.drop if e.drop else w.craft
		"quest", "chest": return w[e.kind] % Goals.count(e.goal)
		"wins": return w.wins % [n, e.goal]
	return w.at % [n, e.goal]
## How to get it, in full.
func where(e: Dictionary) -> String:
	var w: Dictionary = data.where
	match e.kind:
		"beat", "mat": return w[e.kind] % boss_name(e.n)
		"item": return w.drop % boss_name(e.n) if e.drop else w.craft_boss % boss_name(e.n) if e.n >= 0 else w.craft
		"quest", "chest": return (w[e.kind] if not has(e) else w[e.kind].get_slice("\n", 0)) % ([Goals.count(e.goal), Goals.count(sure(e.find)), Goals.count(since.get(e.key, 0))] if not has(e) else [Goals.count(e.goal)])
		"open": return w.open % [e.name, e.goal]
		"fest": return w.fest % e.of
		"hall": return w.hall % [Hall.name_(e.n), e.goal]
	return w[e.kind]


# ---- the screen: ui/log_page.gd, a tab of the Goals page

func mark(place: String) -> bool: return place == "goals" and open() and not waiting().is_empty()
