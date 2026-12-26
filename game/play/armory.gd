class_name Armory extends Feature
## What you wear: six places, eight tiers. You craft it from materials and gold; the best rings and amulets drop whole from bosses.
## Quests bring common materials, and each boss has a material of its own. Every item exists once, and nothing you own is ever lost, not even by a prestige.
## All numbers and words are in armory.json. The page is ui/gear_page.gd, the pictures are ui/gear_icon.gd.

signal got(id: String)                   # you own a new item, or have a material for the first time
signal gathered(finds: Dictionary)       # what quests have just brought: {material: how many}

const MOST := 1000000000
const RAID := "raid"                     # rings and amulets come in two kinds: strength for raids, or gold from the town
const TOWN := "town"
const SET := "set"                       # everything else
const BONUS: Array[String] = ["income", "quests", "clicks"]

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/armory.json"))
static var num: Dictionary = data.numbers
static var ui: Dictionary = data.ui
static var places: Array = data.slots.map(func(s: Dictionary) -> String: return s.id)
static var mats: Dictionary = _by_id(data.materials)
static var all: Array = _make()          # every item there is, place by place and tier by tier
static var by_id: Dictionary = _by_id(all)

var own := {}                            # id: true
var worn := {}                           # place: id
var have := {}                           # material: how many
var found := {}                          # material: true, once you have had one
var wins: Array[int] = []                # how often you had a part in beating each boss since there is equipment
var helmet := true                       # whether your figure shows its helmet
var dry: Array[int] = []                 # and how often in a row it dropped neither ring nor amulet
var far := 0                             # the furthest business there has been. It decides what quests bring
var rng := RandomNumberGenerator.new()
var _points: Array[int] = [0, 0, 0]
var _bonus := {income = 1.0, quests = 1.0, clicks = 1.0}


# ---- the list

static func _by_id(list: Array) -> Dictionary:
	var out := {}; for x: Dictionary in list: out[x.id] = x
	return out
static func _make() -> Array:
	var out := []
	for l: Dictionary in data.lines:
		for i in data.tiers.size():
			var t: Dictionary = data.tiers[i]; var boss := int(t.boss[int(l.side)]) if t.has("boss") else -1; var drops: bool = t.has("drop") and l.kind != SET; var needs := {}
			if not drops: for q: Array in [[t.main, l.main[i]], [t.second, l.second[i]], ["gem", l.gems[i] if l.has("gems") else 0], ["boss%d" % boss, l.boss[i]]]: if int(q[1]) > 0: needs[q[0]] = int(q[1])
			var x := {id = "%s%d" % [l.id, i + 1], name = l.names.get(str(i + 1), str(l.name) % (t.other if t.has("other") and int(l.side) == 1 else t.name)), slot = l.slot, tier = i + 1, kind = l.kind, boss = boss if drops else -1, needs = needs, points = (l.points[i] as Array).map(func(p: float) -> int: return int(p)) if l.has("points") else [0, 0, 0], minutes = 0.0 if drops else float(t.minutes) * float(data.slots[places.find(l.slot)].price)}
			for b in BONUS: x[b] = int(l[b][i]) if l.has(b) else 0
			out.append(x)
	return out
static func tier_color(tier: int) -> Color: return Color(str(data.tiers[clampi(tier, 1, data.tiers.size()) - 1].color))
## Everybody has the same eight weapons, but a Ranger is given them as bows and a Mage as staves: in name and in the pictures.
static func suit(role: int) -> void:
	if role == GearIcon.role: return
	GearIcon.role = role; for l: Dictionary in data.lines:
		if l.has("by_class"): for x: Dictionary in all: if x.slot == l.slot: var t: String = data.tiers[int(x.tier) - 1].name; x.name = l.names.get(str(int(x.tier)), str(l.name) % t) if role == 2 else l.by_class[role][1] if int(x.tier) == 1 else str(l.by_class[role][0]) % t
## The name of an item or a material.
static func name_of(id_: String) -> String: return by_id[id_].name if by_id.has(id_) else mats[id_].name if mats.has(id_) else ""
static func bosses() -> int: return GuildState.bosses()
## What boss n can drop whole.
static func drops_of(n: int) -> Array: return all.filter(func(x: Dictionary) -> bool: return x.boss == n)
static func in_place(slot: String, kind := "") -> Array: return all.filter(func(x: Dictionary) -> bool: return x.slot == slot and (kind == "" or x.kind == kind))


func id() -> String: return "armory"
func _init() -> void: rng.randomize()
func reset() -> void:
	own.clear(); worn.clear(); have.clear(); found.clear(); far = 0; wins.resize(bosses()); wins.fill(0); dry.resize(bosses()); dry.fill(0); helmet = true
	for s: String in places: worn[s] = ""
	for m: String in mats: have[m] = 0
	_add_up()
func to_dict() -> Dictionary: return {own = own.keys(), worn = worn, have = have, found = found.keys(), wins = wins, dry = dry, far = far, helmet = helmet}
func from_dict(d: Dictionary) -> void:
	reset(); far = clampi(int(Game._n(d, "far", 0.0)), 0, Rules.STATIONS - 1)
	if d.get("own") is Array: for x: Variant in d.own: if x is String and by_id.has(x): own[x] = true
	if d.get("found") is Array: for x: Variant in d.found: if x is String and mats.has(x): found[x] = true
	if d.get("have") is Dictionary: for m: String in mats: have[m] = int(clampf(Game._n(d.have, m, 0.0), 0.0, float(MOST))); if have[m] > 0: found[m] = true
	if d.get("worn") is Dictionary: for s: String in places: var x: Variant = d.worn.get(s); if x is String and own.has(x) and by_id[x].slot == s: worn[s] = x
	for q: Array in [["wins", wins], ["dry", dry]]: if d.get(q[0]) is Array: for i in mini(bosses(), d[q[0]].size()): q[1][i] = int(clampf(Raid._num(d[q[0]][i]), 0.0, float(MOST)))
	helmet = d.helmet if d.get("helmet") is bool else true; _reach(); _add_up()


# ---- for the other parts of the game

func owned(id_: String) -> bool: return own.has(id_)
## Every item: {id, name, slot, tier, boss}. boss is who drops it whole, -1 if it is crafted.
func items() -> Array: return all.map(func(x: Dictionary) -> Dictionary: return {id = x.id, name = x.name, slot = x.slot, tier = x.tier, boss = x.boss})
func worn_id(slot: String) -> String: return worn.get(slot, "")
func found_material(id_: String) -> bool: return found.has(id_)
## Every material: {id, name, boss}. boss is who drops it, -1 if quests bring it.
func materials() -> Array: return data.materials.map(func(m: Dictionary) -> Dictionary: return {id = m.id, name = m.name, boss = int(m.get("boss", -1))})
func count(m: String) -> int: return int(have.get(m, 0))

func raid_points(bar: int) -> int: return _points[bar] if bar >= 0 and bar < 3 else 0
func rate_factor(_k: int) -> float: return _bonus.income
func shift_factor() -> float: return _bonus.quests
func click_factor() -> float: return _bonus.clicks
func _add_up() -> void:
	_points = [0, 0, 0]; for b in BONUS: _bonus[b] = 1.0
	for s: String in places:
		if worn[s] == "": continue
		var x: Dictionary = by_id[worn[s]]; for i in 3: _points[i] += int(x.points[i])
		for b in BONUS: _bonus[b] += int(x[b]) / 100.0


# ---- wearing

func wear(id_: String) -> bool:
	if not own.has(id_) or worn[by_id[id_].slot] == id_: return false
	worn[by_id[id_].slot] = id_; _add_up(); game.boosts(); Outfit.tell(gear()); return true
## Whether it would replace what you wear without a doubt: the place is empty, or it is the same kind and a higher tier.
func better(id_: String) -> bool: var x: Dictionary = by_id[id_]; var w: String = worn[x.slot]; return w == "" or (by_id[w].kind == x.kind and by_id[w].tier < x.tier)
## The best you own for each place. kind says what the ring and the amulet are for; without one of that kind the other has to do.
func best(kind: String) -> Dictionary:
	var out := {}
	for s: String in places:
		out[s] = ""; var top := -1
		for x: Dictionary in in_place(s): if own.has(x.id): var v: int = x.tier + (100 if x.kind == kind else 0); if v > top: top = v; out[s] = x.id
	return out
func is_best(kind: String) -> bool: return best(kind) == worn
func wear_best(kind := RAID) -> bool:
	if is_best(kind): return false
	worn = best(kind); _add_up(); game.boosts(); Outfit.tell(gear()); return true
## What your own figure wears: {place: tier}, 0 for nothing. A helmet you do not want to see is left out. This is only for drawing and is never sent to the clan.
func gear() -> Dictionary:
	suit(clampi(int(game.me.role), 0, 2)); var out := {}; for s: String in places: out[s] = int(by_id[worn[s]].tier) if worn[s] != "" else 0
	if not helmet: out.helmet = 0
	return out
func show_helmet(on: bool) -> void: helmet = on; Outfit.tell(gear())
## What changes if you wear it now: {points = [attack, magic, defense], income, quests, clicks}, each more or less than with what you wear.
func change(id_: String) -> Dictionary:
	var x: Dictionary = by_id[id_]; var w: String = worn[x.slot]; var y: Dictionary = by_id.get(w, {}); var out := {points = [0, 0, 0]}
	for i in 3: out.points[i] = int(x.points[i]) - (int(y.points[i]) if w != "" else 0)
	for b in BONUS: out[b] = int(x[b]) - (int(y[b]) if w != "" else 0)
	return out


# ---- crafting

func crafted(id_: String) -> bool: return not by_id[id_].needs.is_empty()
## Minutes of your best income, so that a price always means something.
func price(id_: String) -> float: return maxf(float(num.least_price), Rules._mul(float(by_id[id_].minutes) * 60.0, (game.feature("guild") as Guild).income()))
func has_materials(id_: String) -> bool: return missing(id_).is_empty()
## The materials there are not enough of yet.
func missing(id_: String) -> Array: var n: Dictionary = by_id[id_].needs; return n.keys().filter(func(m: String) -> bool: return count(m) < int(n[m]))
func can_craft(id_: String) -> bool: return by_id.has(id_) and crafted(id_) and not own.has(id_) and has_materials(id_) and price(id_) < Rules.MAX_VALUE and game.rules.bank >= price(id_)
func craft(id_: String) -> bool:
	if not can_craft(id_): return false
	game.rules.bank -= price(id_); var n: Dictionary = by_id[id_].needs; for m: String in n: have[m] -= int(n[m])
	_gain(id_); return true
func _gain(id_: String) -> void:
	if own.has(id_): return
	var put_on := better(id_); own[id_] = true; if put_on: wear(id_)
	got.emit(id_)
func _add(m: String, n: int) -> void:
	have[m] = mini(MOST, count(m) + n); if not found.has(m): found[m] = true; got.emit(m)
## Materials that came another way: a gift of the clan, or something bought.
func give(m: String, n: int) -> void: if mats.has(m) and n > 0: _add(m, n)
## Something you can craft now that is better than what you wear.
func upgrade_in(slot: String) -> bool: return in_place(slot).any(func(x: Dictionary) -> bool: return not own.has(x.id) and better(x.id) and can_craft(x.id))
func mark(where: String) -> bool: return where == "gear" and places.any(upgrade_in)


# ---- where materials come from

func _reach() -> void: far = maxi(far, maxi(game.rules.best, game.yard_high))
func bought(_k: int, _n: int) -> void: _reach()
func opened(m: String) -> bool: return not mats[m].has("opens") or far >= int(mats[m].opens)
## The metals and leather quests bring now, the newest first.
func common() -> Array:
	var out := []; for m: Dictionary in data.materials: if m.has("opens") and m.id != "gem" and opened(m.id): out.push_front(m.id)
	return out
func shifts(n: int) -> void:
	_reach(); var finds := {}; var from := common(); var sum := 0.0; for i in from.size(): sum += float(num.quest_weights[i])
	for i in mini(n, 1000):
		var x := rng.randf() * sum; var k := 0; while k < from.size() - 1 and x >= float(num.quest_weights[k]): x -= float(num.quest_weights[k]); k += 1
		finds[from[k]] = int(finds.get(from[k], 0)) + rng.randi_range(int(num.quest_least), int(num.quest_most))
		if rng.randf() < float(num.gem_chance): finds.gem = int(finds.get("gem", 0)) + 1
	var more: float = game.features.reduce(func(x: float, f: Feature) -> float: return x * f.material_factor(), 1.0); for m: String in finds: finds[m] = int(floorf(finds[m] * more + rng.randf()))
	for m: String in finds: _add(m, finds[m])
	if not finds.is_empty(): gathered.emit(finds)


## What a boss gives is decided by the roll the guild has made for you, not by this game.
func raided(e: Dictionary) -> void:
	var n := posmod(int(e.n), bosses()); var dice := RandomNumberGenerator.new(); dice.seed = hash("gear %d %d" % [int(e.get("roll", 0)), n]); if not e.get("drops") is Array: e.drops = []
	var m := "boss%d" % n; wins[n] = mini(MOST, wins[n] + 1); var many := int(mats[m].first) if wins[n] == 1 else ceili(int(mats[m].first) * dice.randf_range(float(num.drop_least), float(num.drop_most))); _add(m, many); e.drops.append({id = m, n = many})
	var old := behind(n); if old >= 0: many = ceili(int(mats["boss%d" % old].first) * float(num.old_share)); _add("boss%d" % old, many); e.drops.append({id = "boss%d" % old, n = many})
	var left := drops_of(n).filter(func(x: Dictionary) -> bool: return not own.has(x.id)); if left.is_empty(): return
	var rule: Dictionary = data.tiers[int(left[0].tier) - 1].drop; dry[n] += 1
	if dice.randf() < float(rule.chance) or dry[n] >= int(rule.sure): dry[n] = 0; var x: String = left[dice.randi() % left.size()].id; _gain(x); e.drops.append({id = x, n = 1})
## The weakest other boss you have beaten whose material you still need for something. Every win brings some of it too, so that nobody has to give up a week to go back.
func behind(n: int) -> int:
	for b in bosses(): if b != n and wins[b] > 0 and lacks(b) > 0: return b
	return -1
## How much more of the material of boss b everything you do not have yet asks for.
func lacks(b: int) -> int: var m := "boss%d" % b; return maxi(0, all.reduce(func(a: int, x: Dictionary) -> int: return a + (int(x.needs[m]) if x.needs.has(m) and not own.has(x.id) else 0), 0) - count(m))
## How near the certain drop is: {now, of, chance}.
func sure(n: int) -> Dictionary: var l := drops_of(n); var r: Dictionary = data.tiers[int(l[0].tier) - 1].drop if not l.is_empty() else {chance = 0.0, sure = 1}; return {now = dry[n], of = int(r.sure), chance = float(r.chance)}


# ---- in words

static func boss_name(n: int, in_line := false) -> String: var s: String = _towers()[posmod(n, 12)]; return "the " + s if in_line else s
static var _names := []
static func _towers() -> Array:
	if _names.is_empty(): _names = JSON.parse_string(FileAccess.get_file_as_string("res://content.json")).weeks.map(func(w: Dictionary) -> String: return w.tower)
	return _names
## Where a material comes from.
func source(m: String, short := false) -> String:
	var x: Dictionary = mats[m]; if x.has("boss"): return ui.from % boss_name(int(x.boss), not short)
	var s: String = str(game.content.stations[int(x.opens)].name); return ui.quest_from if opened(m) else (ui.opens if short else ui.quest_opens) % s
static func signed(n: int) -> String: return "+%d" % n if n >= 0 else "−%d" % -n
## Points and bonuses in words, the good ones first: [[words, 1 or -1]]. d is an item or what change() gives.
static func lines(d: Dictionary) -> Array:
	var up := []; var down := []; var p: Array = d.points; var put := func(s: String, n: int) -> void: (up if n > 0 else down).append([s, signi(n)])
	if p[0] == p[1] and p[1] == p[2] and p[0] != 0: put.call(ui.all % signed(p[0]), p[0])
	else: for i in 3: if int(p[i]) != 0: put.call("%s %s" % [signed(p[i]), ui.bars[i]], p[i])
	for b in BONUS: if int(d[b]) != 0: put.call(ui[b] % (signed(d[b]) + "%"), d[b])
	return up + down


func panel(where: String, box: Control, panels: Panels) -> void:
	if where != "gear": return
	var p := GearPage.new(); box.add_child(p); p.setup(self, panels)
