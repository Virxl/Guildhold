extends RefCounted
## Somebody new to the game, without a screen: plays the first hours one second at a time and does only what the step on the screen, the suggested upgrade and the lit buttons say.
## kind: "active" clicks nearly all the time. "relaxed" clicks for four minutes and then looks in for half a minute every four. clan: whether they ever make a clan, "" at once, "no" never.
## Used by dev/first.gd, which prints it, and dev/test_first.gd, which checks it.
var g: Game; var kind := "active"; var clan := ""; var t := 0
var opens := []                      # [second, what]
var steps := []                      # [second, id, title, help]
var buys := []                       # [second, what]
var idle := []                       # [from, to]: nothing worth doing but clicking
var dry := []                        # [from, to]: nothing bought
var short := []                      # [from, to]: no upgrade could be paid for
var unsaid := 0                      # seconds without a step on the screen
var stuck := {}                      # id of a step: how many seconds in all it could not be done yet
var stuck_most := {}                 # and the longest of them in one piece
var rows := []                       # what there was at certain times
var goals_had := 0; var raid_at := 0; var rank_at := 0
var _known := {}; var _idle_from := -1; var _short_from := -1; var _last_buy := 0; var _step := ""; var _busy := 0; var _stuck_from := -1
const AT: Array[int] = [60, 180, 300, 480, 600, 900, 1200, 1800, 2700, 3599]


func setup(kind_: String, clan_ := "", role := 0) -> void:
	kind = kind_; clan = clan_; g = Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = "user://newcomer.json"; g.reset(); g.made = true; g.me.name = "Wren"; g.me.role = role; (g.feature("clicks") as Clicks).rng.seed = 7; seed(7)


func here() -> bool: return kind == "active" or t < 240 or t % 240 < 30
func clicks_now() -> int: return (3 if t < 900 or t % 300 < 100 else 0) if kind == "active" else (2 if t < 240 else 1 if here() else 0)


func play(until: int) -> void:
	while t < until: second()
	_close()
func _close() -> void:
	if _idle_from >= 0: idle.append([_idle_from, t]); _idle_from = -1
	if _short_from >= 0 and t - _short_from > 20: short.append([_short_from, t]); _short_from = -1
	if t - _last_buy > 45: dry.append([_last_buy, t])


func second() -> void:
	t += 1; g.skip += 1.0; g.advance(g.now()); if t in AT: _row()
	_watch(); if not here(): _look(); return
	g.touch(); if _busy > 0: _busy -= 1        # somebody who reads does not click
	else: for i in clicks_now(): g.strike()
	_look(); _guide(); _act()


## What the screen shows for the first time.
func _look() -> void:
	var raid: Raid = g.feature("raid"); var r := g.rules; var road := g.road.size() > 0
	var all := {quests = g.quests_open(), clan = g.feature("guild").open(), raid = _page("raid"), equipment = _page("gear"), goals = _page("goals"), clan_card = g.feature("guild").has() and not (g.has_method("first_raid_alone") and g.call("first_raid_alone")), lucky = g.feature("clicks").open("luck"), training = raid.open() if not g.has_method("page_open") else g.call("training_open"), log = g.feature("collection").open(), visitor = not g.feature("events").now.is_empty(), prestige = g.can_prestige(), raid_won = road, pets = g.feature("pets").open() if g.feature("pets").has_method("open") else false}
	for k: String in all: if all[k] and not _known.has(k): _known[k] = t; opens.append([t, k]); if k in ["quests", "clan", "raid", "equipment", "goals"] and here(): _busy = 4
	for k in Rules.STATIONS: if r.lv[k] > 0 and not _known.has(k): _known[k] = t; if k > 0: opens.append([t, g.content.stations[k].name])
func _page(k: String) -> bool:
	if g.has_method("page_open"): return g.call("page_open", k)
	match k:
		"raid": return g.feature("raid").open()
		"gear": return g.road.size() > 0 or g.feature("raid").phase() in ["prepare", "fight"]
		"goals": return g.feature("goals").open()
	return true


## The step on the screen, and whether it can be done now.
func _guide() -> void:
	g.goal_step(); var s := g.goal_now(); var id: String = s.get("id", ""); if s.is_empty(): unsaid += 1
	var key: String = id + str(s.get("title", "")); if key != _step: _step = key; steps.append([t, id, g.goal_title(s) if id != "" else "-", g.goal_help(s) if id != "" else ""])
	if id == "" or possible(s):
		if _stuck_from >= 0: stuck[id] = stuck.get(id, 0); _stuck_from = -1
		return
	if _stuck_from < 0: _stuck_from = t
	stuck[id] = int(stuck.get(id, 0)) + 1; stuck_most[id] = maxi(int(stuck_most.get(id, 0)), t - _stuck_from + 1)
func possible(s: Dictionary) -> bool:
	if g.has_method("goal_can"): return g.call("goal_can", s)
	var c: Clicks = g.feature("clicks"); var raid: Raid = g.feature("raid")
	match s.id:
		"pick": return c.can_buy("crowbar")
		"pick5": return g.rules.can_afford(0)
		"cart", "saw", "bakery": return g.rules.can_afford(["cart", "saw", "bakery"].find(s.id) + 1)
		"supply": return range(3).any(raid.can_supply)
		"fight": return raid.ready()
	return true


## Whether an upgrade can be paid for: a business, a level, clicks or training.
func can_buy() -> bool:
	var r := g.rules; var c: Clicks = g.feature("clicks"); var raid: Raid = g.feature("raid")
	for k in mini(Rules.STATIONS, r.best + 2): if r.can_afford(k): return true
	for id: String in c.list(): if c.can_buy(id): return true
	return g.feature("guild").has() and (not g.has_method("training_open") or g.call("training_open")) and range(3).any(func(b: int) -> bool: return raid.can_train(b))
## Whether there is anything to do besides clicking the chest.
func worth(yes: bool) -> bool:
	var raid: Raid = g.feature("raid"); if yes or (g.rules.charges >= 1.0 and g.quests_open()) or not g.feature("events").now.is_empty() or g.can_prestige(): return true
	if g.feature("guild").has() and (raid.ready() or raid.due() or range(3).any(raid.can_supply)): return true
	return not g.feature("goals").ready().is_empty()
func _watch() -> void:
	var yes := can_buy()
	if not yes and _short_from < 0: _short_from = t
	if yes and _short_from >= 0: if t - _short_from > 20: short.append([_short_from, t])
	if yes: _short_from = -1
	yes = worth(yes)
	if not yes and _idle_from < 0: _idle_from = t
	if yes and _idle_from >= 0: if t - _idle_from > 20: idle.append([_idle_from, t])
	if yes: _idle_from = -1


func _act() -> void:
	if _busy > 0: return
	var r := g.rules; var c: Clicks = g.feature("clicks"); var raid: Raid = g.feature("raid"); var gl: Guild = g.feature("guild"); var s := g.goal_now(); var id: String = s.get("id", "")
	if r.charges >= 1.0 and g.quests_open(): g.take_shifts(); return
	var goals: Goals = g.feature("goals"); if _page("goals") and not goals.ready().is_empty(): goals.collect(goals.ready()[0].id); goals_had += 1; return
	if gl.has(): gl.collect(); for i in gl.chests(): gl.act("chest")
	if not g.feature("events").now.is_empty() and t % 7 == 0: g.feature("events").take(0); return
	match id:
		"guild":
			if clan == "": gl.create("Wrens", 0, 0); _busy = 12; return
			if g.has_method("put_off") and t % 5 == 0: g.call("put_off", id)
		"raid", "next": raid.start(raid.target()); _busy = 6; return
		"supply":
			var k := BossPlate.next_supply(raid); if k >= 0 and raid.can_supply(k): raid.supply(k); return
		"fight":
			if raid.ready() and not (g.has_method("too_weak") and g.call("too_weak")): raid.attack(); if g.road.size() > 0 and raid_at == 0: raid_at = t; g.unseen = -1; for i in 7: raid.grab(g.road[-1]); _busy = 25
			if (raid.ready() and not (g.has_method("too_weak") and g.call("too_weak"))) or _busy > 0: return
	var want: String = g.call("goal_card", s) if g.has_method("goal_card") else {pick = "crowbar", pick5 = "s0", cart = "s1", saw = "s2", bakery = "s3", fight = "guns"}.get(id, "")
	if want != "" and buy(want): return
	if id == "gear": var a: Armory = g.feature("armory"); for x: Dictionary in Armory.all: if a.crafted(x.id) and not a.own.has(x.id) and a.has_materials(x.id) and a.price(x.id) <= r.bank: a.craft(x.id); a.wear_best(); _busy = 8; return
	if id == "prestige" or (g.can_prestige() and not g.has_method("goal_card")): if rank_at == 0: rank_at = t
	if not raid.wins_none() and raid.phase() == "prepare": var k := BossPlate.next_supply(raid); if k >= 0 and raid.can_supply(k) and raid.supply_price(k) < r.bank * 0.2: raid.supply(k); return
	for x: String in ["crowbar", "luck"]: if c.can_buy(x) and c.price(x) < r.bank * 0.35 and buy(x): return
	if raid.open() and gl.has(): for b in 3: if raid.can_train(b) and raid.cost(b) < r.bank * 0.3 and buy(RaidBits.ICONS[b]): return
	var q := r.best_buy(); if int(q.k) >= 0 and r.can_afford(q.k): buy("s%d" % q.k)
func buy(id: String) -> bool:
	var c: Clicks = g.feature("clicks"); var raid: Raid = g.feature("raid"); var yes := false
	if id in ["crowbar", "luck"]: yes = c.buy(id, c.count(id))
	elif id in RaidBits.ICONS: var b := RaidBits.ICONS.find(id); yes = raid.train(b, raid.buy_count(b)) if raid.can_train(b) else false
	elif id.begins_with("s") and id.substr(1).is_valid_int(): var k := int(id.substr(1)); yes = g.buy(k, Panels.buy_count(g.rules, k)) if g.rules.can_afford(k) else false
	if yes: if t - _last_buy > 45: dry.append([_last_buy, t])
	if yes: _last_buy = t; buys.append([t, id])
	return yes


func _row() -> void: rows.append("%6s  %9s/s  all %9s  %d businesses  %3d upgrades  clicks pay %s  raid %s %d%%  strength %s  goals %d" % [Game.span(t), Game.fmt(g.rules.rate()), Game.fmt(g.rules.life), g.rules.best + 1, g.upgrades(), Game.fmt(g.click_worth()), g.feature("raid").phase(), int(g.feature("raid").share() * 100), g.feature("raid").strengths(), goals_had])


## What somebody finds who comes back after so many hours.
func back_after(hours: float) -> String:
	var was := g.rules.bank; var rate := g.rules.rate(); g.skip += hours * 3600.0; var rep := g.visit(); var r := g.rules; var n := 0; var c := Rules.new(); c.from_dict(r.to_dict())
	while n < 200:
		var q := c.best_buy(); if int(q.k) < 0 or not c.buy(q.k, 1): break
		else: n += 1
	var s := g.goal_now(); return "away %s: +%s gold (had %s, %s/s), %d upgrades can be bought at once, %d quests, %d attacks, %d goals, wagon %s, step: %s" % [Game.span(hours * 3600.0), Game.fmt(rep.supplies), Game.fmt(was), Game.fmt(rate), n, int(r.charges), g.feature("raid").hits(), g.feature("goals").ready().size(), not g.feature("events").now.is_empty(), g.goal_title(s) if not s.is_empty() else "none"]


## The longest stretch in a list within these seconds.
static func longest(list: Array, from: int, to: int) -> int: return list.reduce(func(a: int, q: Array) -> int: return maxi(a, mini(q[1], to) - maxi(q[0], from)), 0)
## The most new things that opened within a so short time.
func crowd(within: int) -> Array:
	var best := []; var all := opens.filter(func(q: Array) -> bool: return q[1] in ["quests", "clan", "raid", "equipment", "goals", "training", "log", "pets"])
	for i in all.size(): var some := all.filter(func(q: Array) -> bool: return q[0] >= all[i][0] and q[0] < all[i][0] + within); if some.size() > best.size(): best = some
	return best
