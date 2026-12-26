class_name Trips extends Feature
## Expeditions: up to three pets go to a place and come back after a while with materials, some gold and now and then a rare find. A pet that is away still gives its bonus, only it does not follow you.
## What has come back waits for as long as you like. All numbers and words are in trips.json, the page is ui/trips_page.gd, a part of the tab Pets.

static var data: Dictionary = Phone.read("res://play/trips.json")
static var ui: Dictionary = data.ui
static var places: Array = data.places
static var times: Array = data.times

const KEEP := 40                     # so many stretches of time are remembered, see passed
var out: Array = []                  # for each slot {} or {place, time, pets, left, gold, seed}. left: seconds until they are back
var last: Array = []                 # for each slot {} or {place, time, pets}: what it did before
var maps := {}                       # place: its map has been found
var dry := {}                        # place: seconds spent there without a rare find
var time := 1                        # the time you chose last
var done := 0                        # how many have been collected
var known := {}                      # places and slots the player has been told of
var ask := false                     # the note about it has been clicked
var serial := 0                      # goes up when something starts, comes back or is collected
var used: Array = []                 # stretches of the clock in which an expedition has already moved on: [from, to]
var rng := RandomNumberGenerator.new()
var _tick := -1
var _told := -1


func id() -> String: return "trips"
func _init() -> void: rng.randomize()
func reset() -> void: out = [{}, {}, {}]; last = [{}, {}, {}]; maps.clear(); dry.clear(); known.clear(); used.clear(); time = 1; done = 0; ask = false; serial += 1; _tick = -1; _told = -1
func to_dict() -> Dictionary: return {out = out, last = last, maps = maps.keys(), dry = dry, time = time, done = done, known = known.keys(), used = used}
func from_dict(d: Dictionary) -> void:
	reset(); time = clampi(int(Game._n(d, "time", 1.0)), 0, times.size() - 1); done = int(clampf(Game._n(d, "done", 0.0), 0.0, 1e9))
	if d.get("maps") is Array: for x: Variant in d.maps: if x is String and not place(x).is_empty(): maps[x] = true
	if d.get("known") is Array: for x: Variant in d.known: if x is String: known[x] = true
	if d.get("dry") is Dictionary: for p: Dictionary in places: dry[p.id] = clampf(Game._n(d.dry, p.id, 0.0), 0.0, float(data.sure))
	if d.get("used") is Array: for x: Variant in d.used: if x is Array and x.size() == 2 and Raid._num(x[1]) > Raid._num(x[0]) and used.size() < KEEP: used.append([Raid._num(x[0]), Raid._num(x[1])])
	used.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); var busy := {}
	for i in out.size():
		if d.get("last") is Array and i < d.last.size(): last[i] = _read(d.last[i], {})
		if not d.get("out") is Array or i >= d.out.size(): continue
		var t := _read(d.out[i], busy); if t.is_empty(): continue
		t.left = clampf(Game._n(d.out[i], "left", 0.0), 0.0, float(times[t.time].seconds)); t.gold = maxf(0.0, Game._n(d.out[i], "gold", 0.0)); t.seed = int(Game._n(d.out[i], "seed", 1.0)); if t.left > 0.0: for p: String in t.pets: busy[p] = true
		out[i] = t
static func _read(x: Variant, busy: Dictionary) -> Dictionary:
	if not x is Dictionary or not x.get("place") is String or place(x.place).is_empty() or not x.get("pets") is Array: return {}
	var l := []; for p: Variant in x.pets: if p is String and not Pets.pet(p).is_empty() and p not in l and not busy.has(p) and l.size() < int(data.most): l.append(p)
	return {} if l.is_empty() else {place = x.place, time = clampi(int(Game._n(x, "time", 0.0)), 0, times.size() - 1), pets = l}


static func place(id_: String) -> Dictionary:
	for p: Dictionary in places: if p.id == id_: return p
	return {}


# ---- what is open

func pets() -> Pets: return game.feature("pets")
func open() -> bool: return game.road.size() > 0 and not pets().have.is_empty()
func bosses() -> int:
	var l := {}; for e: Dictionary in game.road: l[int(e.n) % 12] = true
	return l.size()
## What something asks for: [how much there is, how much it takes, in words].
func needs(kind: String, n: int) -> Array: return [mini(n, bosses() if kind == "boss" else game.yard_high + 1), n, data.needs[kind] % n]
func place_needs(p: Dictionary) -> Array:
	if not p.has("opens"): return [0, 0, ""]
	var k: String = p.opens.keys()[0]; return needs(k, int(p.opens[k]))
func place_open(p: Dictionary) -> bool: var x := place_needs(p); return x[0] >= x[1]
func slot_needs(i: int) -> Array: return needs("boss", int(data.slots[i]))
func slot_open(i: int) -> bool: var x := slot_needs(i); return x[0] >= x[1]
func free_slot() -> int:
	for i in out.size(): if out[i].is_empty() and slot_open(i): return i
	return -1


# ---- the pets

## Who has come back is home again, even while what it brought still waits.
func away(pet: String) -> bool: return out.any(func(t: Dictionary) -> bool: return not t.is_empty() and t.left > 0.0 and pet in t.pets)
func home() -> Array: return Pets.all.map(func(p: Dictionary) -> String: return p.id).filter(func(p: String) -> bool: return pets().has(p) and not away(p))
## Who would go: the ones that are good there first. The one that walks with you goes only if there is nobody else.
func team(at: Dictionary) -> Array:
	var l := home(); if l.size() > 1: l.erase(pets().with)
	var a := l.filter(func(p: String) -> bool: return p in at.good); a.append_array(l.filter(func(p: String) -> bool: return p not in at.good)); return a.slice(0, int(data.most))
static func adds(at: Dictionary, pet: String) -> int: return int(data.good if pet in at.good else data.other)


# ---- what it brings

func factor(at: Dictionary, who: Array) -> float:
	var x := 100.0 + (float(data.map) if maps.has(at.id) else 0.0); for p: String in who: x += adds(at, p)
	return x / 100.0
## Material and gold are fixed the moment they leave, so the page can say it. Gold is worth at least what it was then.
func many(at: Dictionary, k: int, who: Array) -> int: return maxi(1, roundi(float(times[k].units) * float(at.share) * factor(at, who)))
func gold(at: Dictionary, k: int, who: Array) -> float: return Rules._mul(float(times[k].minutes) * 60.0 * factor(at, who), (game.feature("guild") as Guild).income())
func pay(t: Dictionary) -> Dictionary: var p := place(t.place); return {mat = p.mat, n = many(p, t.time, t.pets), gold = maxf(t.gold, gold(p, t.time, t.pets))}
## The rare find: the map first, and then a chest of gold. {id = "map"} or {id = "chest", gold}.
func rare(at: Dictionary) -> Dictionary:
	if not maps.has(at.id): return {id = "map"}
	return {id = "chest", gold = Rules._mul(float(data.chest) * 60.0, (game.feature("guild") as Guild).income())}
static func some(id_: String, n: int) -> String: return ui.gem if id_ == "gem" and n == 1 else ui.brings % [n, Armory.name_of(id_)]
func says(x: Dictionary) -> String: return some(x.mat, x.n) + ", " + ui.gold % Kit.num(x.gold)


# ---- going and coming

func send(i: int, at: String, k: int, who: Array) -> bool:
	var p := place(at); var l := []; for x: Variant in who: if x is String and pets().has(x) and not away(x) and x not in l: l.append(x)
	if i < 0 or i >= out.size() or not open() or not slot_open(i) or not out[i].is_empty() or p.is_empty() or not place_open(p) or k < 0 or k >= times.size() or l.is_empty() or l.size() > int(data.most): return false
	out[i] = {place = at, time = k, pets = l, left = float(times[k].seconds), gold = gold(p, k, l), seed = rng.randi()}; last[i] = {place = at, time = k, pets = l.duplicate()}; serial += 1; return true
## The same again. Pets that are somewhere else now are replaced.
func again_team(i: int) -> Array: var l: Array = last[i].get("pets", []).filter(func(p: String) -> bool: return pets().has(p) and not away(p)); return team(place(last[i].place)) if l.is_empty() else l
func can_again(i: int) -> bool: return not last[i].is_empty() and out[i].is_empty() and slot_open(i) and place_open(place(last[i].place)) and not home().is_empty()
func again(i: int) -> bool: return can_again(i) and send(i, last[i].place, last[i].time, again_team(i))
func ready(i: int) -> bool: return not out[i].is_empty() and out[i].left <= 0.0
func collect(i: int) -> Dictionary:
	if i < 0 or i >= out.size() or not ready(i): return {}
	var t: Dictionary = out[i]; var got := pay(t); var p := place(t.place); var a: Armory = game.feature("armory"); out[i] = {}; done += 1; serial += 1; game.rules._credit(got.gold); a.give(got.mat, got.n)
	var dice := RandomNumberGenerator.new(); dice.seed = hash("trip %d" % int(t.seed)); dry[p.id] = float(dry.get(p.id, 0.0)) + float(times[t.time].seconds)
	if dice.randf() < float(times[t.time].rare) or dry[p.id] >= float(data.sure):
		got.rare = rare(p); dry[p.id] = 0.0; if got.rare.id == "map": maps[p.id] = true
		else: game.rules._credit(got.rare.gold)
	return got


## Time that has passed. Every moment of the clock counts once: whoever puts it forward and back again goes through hours that have been used up already. While the game is open the real time counts in any case, so that a clock that was wrong once holds nothing up for long.
func passed(seconds: float, _here: bool) -> void:
	var now_ := Time.get_ticks_msec(); var real := (now_ - _tick) / 1000.0 if _tick >= 0 else 0.0; _tick = now_
	if now_ - _told > 1000 or _told < 0: _told = now_; _tell()
	if not out.any(func(t: Dictionary) -> bool: return not t.is_empty() and t.left > 0.0): return
	var a := game.last_seen; var b := a + seconds; var fresh := seconds; for u: Array in used: fresh -= maxf(0.0, minf(b, u[1]) - maxf(a, u[0]))
	fresh = maxf(0.0, fresh); var got := fresh + clampf(real, 0.0, seconds - fresh); var ran := 0.0; if got <= 0.0: return
	for t: Dictionary in out:
		if t.is_empty() or t.left <= 0.0: continue
		var x := minf(t.left, got); t.left -= x; ran = maxf(ran, x)
		if t.left < 0.01: t.left = 0.0; serial += 1; _news(ui.done % place(t.place).name, says(pay(t)))
	_use(a, b if ran >= got else _until(a, b, ran))
## Where so many unused seconds after a are over.
func _until(a: float, b: float, need: float) -> float:
	for u: Array in used:
		if u[1] <= a: continue
		var room: float = maxf(0.0, u[0] - a); if room >= need: break
		need -= room; a = maxf(a, u[1])
	return minf(b, a + need)
func _use(a: float, b: float) -> void:
	if b <= a: return
	if not used.is_empty() and used[-1][0] <= a and used[-1][1] >= a - 1.0: used[-1][1] = maxf(used[-1][1], b); return
	var next := []
	for u: Array in used:
		if u[1] >= a - 1.0 and u[0] <= b + 1.0: a = minf(a, u[0]); b = maxf(b, u[1])
		else: next.append(u)
	next.append([a, b]); next.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0]); used = next; while used.size() > KEEP: used[1][0] = used[0][0]; used.pop_front()


# ---- telling

func _news(title: String, line: String) -> void: pets().news.append([title, line, "trips"])
## Something has opened. Only the newest is told, and an old save hears of all of it at once.
func _tell() -> void:
	if not open() or game.unseen >= 0 or known.size() - int(known.has("seen")) >= out.size() + places.size(): return
	var first := not known.has("open"); if first: known.open = true; _news(ui.opened, ui.opened_line)
	for i in range(1, out.size()): if not known.has("slot%d" % i) and slot_open(i): known["slot%d" % i] = true; if not first: _news(ui.slot % ui.slots[i], ui.slot_line if i == 1 else ui.slot_line3)
	for p: Dictionary in places: if not known.has(p.id) and place_open(p): known[p.id] = true; if not first: _news(ui.place % p.name, ui.place_line % Armory.name_of(p.mat).to_lower())
func mark(where: String) -> bool: return where == "goals" and open() and (range(out.size()).any(ready) or not known.has("seen"))
