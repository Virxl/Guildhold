extends SceneTree
## Equipment: what it costs, what bosses and quests give, wearing, and the save. Add "pace" to see how long each tier takes: test_armory.gd -- pace
var bad := 0; var n := 0
var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
func json(v: Variant) -> Variant: return JSON.parse_string(JSON.stringify(v, "", true, true))
func fresh(at := 0) -> Game:
	var g := Game.new(content); g.path = "user://test_armory.json"; g.reset(); g.made = true; g.met.append("grown"); for k in at + 1: g.rules.lv[k] = 10
	g.rules.best = at; g.boosts(); return g
func arm(g: Game) -> Armory: return g.feature("armory")
func fill(a: Armory, x: Dictionary) -> void: for m: String in x.needs: a._add(m, int(x.needs[m]))
func boost_of(a: Armory) -> float: return a.rate_factor(3) * a.shift_factor() * a.click_factor()
func _init() -> void:
	if "pace" in OS.get_cmdline_user_args(): pace(); quit(); return
	_list(); _craft(); _quests(); _bosses(); _wear(); _improve(); _melt(); _saves(); _figure(); _whole(); print("RESULT %d checks, %d failed" % [n, bad]); quit()


func _list() -> void:
	var a := arm(fresh()); var ids := {}; ok(a.items().size() == 64 and a.materials().size() == 18, "64 items and 18 materials"); var sums := []
	for x: Dictionary in Armory.all:
		ok(not ids.has(x.id) and not Armory.mats.has(x.id) and x.name != "" and x.slot in Armory.places, "%s is one of a kind" % x.id); ids[x.id] = true
		ok((x.boss >= 0) == x.needs.is_empty(), "%s is either crafted or dropped" % x.id); ok((x.boss >= 0) == (x.tier >= 6 and x.slot in ["ring", "amulet"]), "%s: only the best rings and amulets drop" % x.id)
		ok(x.points.max() + x.income + x.quests + x.clicks > 0 and x.points.min() >= 0, "%s does something" % x.id); if x.boss < 0: ok(x.minutes > 0.0 and x.needs.values().all(func(q: int) -> bool: return q > 0) and x.needs.keys().all(func(m: String) -> bool: return Armory.mats.has(m)), "%s has a price" % x.id)
		var boss_: bool = x.needs.keys().any(func(m: String) -> bool: return Armory.mats[m].has("boss")); ok(x.boss >= 0 or boss_ == (x.tier >= 3), "%s: boss material from tier 3 on" % x.id)
		if x.tier > 1: var y: Dictionary = Armory.by_id[str(x.id).left(-1) + str(int(x.tier) - 1)]; ok(x.points[0] + x.points[1] + x.points[2] + x.income + x.quests > y.points[0] + y.points[1] + y.points[2] + y.income + y.quests and (x.boss >= 0 or y.boss >= 0 or x.minutes > y.minutes), "%s is better than the tier before" % x.id)
	for t in range(1, 9):
		var s := [0, 0, 0]; for x: Dictionary in Armory.all: if x.tier == t and x.kind != Armory.TOWN: for i in 3: s[i] += int(x.points[i])
		sums.append(s[0]); ok(s[0] == s[1] and s[1] == s[2], "a full set helps all three alike")
	for t in 8: ok(absf(sums[t] - [3, 6, 10, 15, 21, 30, 40, 52][t]) <= 2.0, "tier %d adds about what CLANS.md says" % (t + 1))
	for m: Dictionary in Armory.data.materials:
		ok(Armory.all.any(func(x: Dictionary) -> bool: return x.needs.has(m.id)), "%s is of use" % m.name); ok(a.source(m.id) != "" and a.source(m.id, true) != "", "and has a place it comes from")
		if m.has("boss"):
			var least := 999; for x: Dictionary in Armory.all: if x.needs.has(m.id): least = mini(least, int(x.needs[m.id]))
			ok(int(m.first) >= least, "the first win gives enough for something: " + m.name)
	ok(a.materials()[6].boss == 0 and a.materials()[0].boss == -1, "who drops what"); print("a full set adds ", sums)


func _craft() -> void:
	var g := fresh(6); var a := arm(g); var r := g.rules
	for x: Dictionary in Armory.all:
		ok(not a.can_craft(x.id) and not a.craft(x.id), "nothing from nothing: " + x.id); if x.boss >= 0: r.bank = 1e200; ok(not a.craft(x.id), "a drop cannot be crafted"); r.bank = 0.0; continue
		fill(a, x); r.bank = a.price(x.id) * 0.999; ok(not a.craft(x.id) and a.has_materials(x.id), "not without the gold"); var p := a.price(x.id); r.bank = p * 1.5; var life := r.life; var had := a.have.duplicate(); ok(a.can_craft(x.id) and a.craft(x.id), "crafted " + x.id)
		ok(absf(r.bank - p * 0.5) <= p * 1e-6 and r.life == life and p >= 10.0 and is_finite(p), "paid in full"); ok(x.needs.keys().all(func(m: String) -> bool: return a.count(m) == had[m] - int(x.needs[m]) and a.count(m) >= 0), "and with all the materials"); fill(a, x); r.bank = 1e200; ok(not a.craft(x.id), "only once"); for m: String in x.needs: a.have[m] = 0
		r.bank = 0.0
	ok(not a.craft("nothing") and not a.owned("nothing") and a.worn_id("nose") == "", "no such thing"); a.have.leather = 6; r.bank = 1e200
	# a price is minutes of income
	var b := arm(fresh(3)); var one := b.price("weapon1"); b.game.rules.lv[3] = 40; b.game.boosts(); ok(b.price("weapon1") > one * 5.0, "a price grows with the income"); ok(absf(b.price("weapon5") / (b.game.feature("guild") as Guild).income() - 1500.0) < 1.0, "25 minutes for tier 5")


func _quests() -> void:
	var g := fresh(); var a := arm(g); var seen := [{}]; a.gathered.connect(func(f: Dictionary) -> void: seen[0] = f); a.shifts(0); ok(a.count("leather") == 0, "no quest, no leather"); a.shifts(1); ok(a.count("leather") >= 1 and seen[0].has("leather") and a.found_material("leather") and not a.found_material("iron"), "one quest gives something")
	for i in 400:
		var was := 0; for m: String in a.have: was += a.have[m]
		a.shifts(1); var now_ := 0; for m: String in a.have: now_ += a.have[m]
		if now_ <= was: ok(false, "every quest gives something"); break
	ok(a.count("iron") == 0 and a.count("gem") > 20 and a.count("gem") < 110, "at the start leather and gems only: %d" % a.count("gem"))
	g.rules.lv[14] = 1; g.rules.best = 14; a.shifts(1000); ok(["iron", "steel", "silver", "mithril"].all(func(m: String) -> bool: return a.count(m) > 80), "later all of them"); ok(a.count("mithril") > a.count("iron"), "the newest most often")
	g.rules.best = 0; g.rules.lv[14] = 0; a.rebuilt(); ok(a.common().size() == 5, "a prestige takes none of them away")


func _bosses() -> void:
	var got_ := 0; var most := 0; var wins_ := 0
	for s in 60:
		var g := fresh(4); var a := arm(g); var i := 0
		for b in 12:
			var sum := 0; var since := 0; var of: int = a.sure(b).of; var drops := Armory.drops_of(b).size()
			for w in 24:
				i += 1; var e := {n = b, cash = 1.0, first = w == 0, part = 1.0, drops = [], roll = s * 100003 + i * 7919}; a.raided(e); var x: int = e.drops[0].n; sum += x
				if s == 0: ok(e.drops[0].id == "boss%d" % b, "always its material")
				if s == 0: ok(x == int(Armory.mats["boss%d" % b].first) if w == 0 else x >= int(Armory.mats["boss%d" % b].first) * 0.69 and x <= int(Armory.mats["boss%d" % b].first), "as much as there should be"); ok(e.drops.all(func(q: Dictionary) -> bool: return Armory.name_of(q.id) != "" and q.n > 0), "all of it has a name")
				if drops == 0: ok(e.drops.size() == 1, "nothing twice"); continue
				since += 1
				if e.drops.size() > 1: most = maxi(most, since); wins_ += since; got_ += 1; since = 0; drops -= 1; ok(a.owned(e.drops[1].id) and Armory.by_id[e.drops[1].id].boss == b, "yours")
				elif since >= of: ok(false, "certain after %d wins" % of)
			ok(a.count("boss%d" % b) == sum and a.wins[b] == 24, "it adds up"); ok(Armory.drops_of(b).all(func(q: Dictionary) -> bool: return a.owned(q.id)), "24 wins give both")
	# a win also brings some of what is still missing from a weaker boss, and nothing when nothing is missing
	var g_ := fresh(14); var c := arm(g_); var first_ := {n = 0, roll = 1, drops = []}; c.raided(first_); ok(first_.drops.size() == 1 and c.behind(0) == -1, "there is no weaker boss yet"); for m in ["leather", "iron", "steel", "gem"]: c.have[m] = 500
	g_.rules.bank = 1e200; ok(c.craft("weapon3") and c.craft("armor3"), "the first win is enough for two pieces"); var second := {n = 1, roll = 1, drops = []}; c.raided(second); ok(second.drops.any(func(q: Dictionary) -> bool: return q.id == "boss0" and q.n == ceili(int(Armory.mats.boss0.first) * float(Armory.num.old_share))) and c.count("boss0") == ceili(int(Armory.mats.boss0.first) * float(Armory.num.old_share)), "the next boss brings some of the last one: %s" % [second.drops])
	c.have.boss0 = 99; second = {n = 1, roll = 2, drops = []}; c.raided(second); ok(not second.drops.any(func(q: Dictionary) -> bool: return q.id == "boss0"), "but not more than is needed")
	ok(most <= 12, "never more than 12 wins without one"); print("a ring or amulet every %.1f wins, at most %d" % [wins_ / float(got_), most])
	var one := arm(fresh()); var two := arm(fresh()); var ea := {n = 8, roll = 77, drops = []}; var eb := {n = 8, roll = 77.0, drops = []}; one.wins[8] = 3; two.wins[8] = 3; one.raided(ea); two.raided(eb); ok(str(ea.drops) == str(eb.drops), "the same roll gives the same"); one.raided({n = 3}); ok(one.count("boss3") > 0, "an entry without a roll")


func _wear() -> void:
	var g := fresh(5); var a := arm(g); var raid: Raid = g.feature("raid"); var r0 := g.rules.rate(); var c0 := g.click_worth(); var had := raid.have(0); var said := []; a.got.connect(func(x: String) -> void: said.append(x))
	a._gain("weapon2"); ok(a.worn_id("weapon") == "weapon2" and raid.have(0) >= had + 4 and said == ["weapon2"], "worn at once, and it helps"); a._gain("weapon1"); ok(a.worn_id("weapon") == "weapon2" and a.owned("weapon1"), "a worse one is kept"); a._gain("weapon3"); ok(a.worn_id("weapon") == "weapon3", "a better one is put on")
	a._gain("ring_raid2"); a._gain("ring_town3"); ok(a.worn_id("ring") == "ring_raid2", "another kind waits for you to choose"); var d := a.change("ring_town3"); ok(d.points == [-2, -2, -2] and d.income == 7, "what changes"); ok(a.wear("ring_town3") and is_equal_approx(g.rules.rate(), r0 * 1.07) and a.raid_points(1) == 0, "income goes up by 7%"); ok(not a.wear("ring_town3") and not a.wear("ring_raid8"), "not twice, and not what you do not have")
	a._gain("amulet_town4"); ok(is_equal_approx(g.rules.shift_factor / 1.3, 1.0) or g.rules.shift_factor > 1.29, "quests pay more"); ok(g.click_worth() > c0 * 1.4, "and clicks"); ok(not a.is_best("raid") and a.wear_best("raid") and a.worn_id("ring") == "ring_raid2" and a.worn_id("amulet") == "amulet_town4" and a.is_best("raid") and not a.wear_best("raid"), "wear best for raids"); ok(a.wear_best("town") and a.worn_id("ring") == "ring_town3" and a.worn_id("weapon") == "weapon3", "and for gold")
	var was := a.worn.duplicate(); var own := a.own.size(); a.rebuilt(); ok(a.worn == was and a.own.size() == own, "a prestige keeps everything")
	# the mark
	var b := arm(fresh(5)); ok(not b.mark("gear") and not b.mark("raid"), "no mark without a reason"); fill(b, Armory.by_id.boots1); ok(not b.mark("gear"), "nor without the gold"); b.game.rules.bank = b.price("boots1"); ok(b.mark("gear") and not b.mark("raid"), "a mark for an upgrade"); b._gain("boots2"); ok(not b.mark("gear"), "and none for something worse")


func beat(g: Game, l: Array) -> void: for n: int in l: g.road.append({n = n, star = 1, cash = 1.0, bags = 5, at = g.now(), first = true, part = 1.0, drops = []})
func rich(a: Armory) -> void: for m: String in Armory.mats: a._add(m, 100000)
func _improve() -> void:
	var g := fresh(14); var a := arm(g); var raid: Raid = g.feature("raid"); a._gain("weapon4"); rich(a); g.rules.bank = 1e200; ok(not a.improving() and not a.improve("weapon4"), "not before the second boss"); beat(g, [0, 0, 12]); ok(not a.improving(), "the first boss three times is one boss"); beat(g, [1]); ok(a.improving(), "it begins with the second")
	var told := []; a.improved.connect(func(x: String) -> void: told.append(x)); var had := raid.have(0); var dmg_ := raid.damage(); var need := a.step_needs("weapon4"); var cost := a.step_price("weapon4"); var was := a.have.duplicate(); ok(not need.keys().any(func(m: String) -> bool: return Armory.mats[m].has("boss")), "nothing from a boss for the first step")
	ok(a.improve("weapon4") and a.level("weapon4") == 1 and told == ["weapon4"] and a.raid_points(0) == 10 and raid.have(0) > had and raid.damage() > dmg_, "one step is one point more, and it helps in raids by itself"); ok(need.keys().all(func(m: String) -> bool: return a.count(m) == was[m] - need[m]) and is_equal_approx(g.rules.bank, 1e200 - cost), "it costs what it says")
	for m: String in need: var keep: int = a.have[m]; a.have[m] = 0; ok(not a.improve("weapon4") and m in a.step_missing("weapon4"), "not without " + m); a.have[m] = keep
	g.rules.bank = 0.0; ok(not a.improve("weapon4") and a.level("weapon4") == 1, "nor without gold, and nothing is lost"); g.rules.bank = 1e200
	# with nothing left to craft the mark is only for improving, and only until you have done it once
	var all_ := arm(fresh(14)); for x: Dictionary in Armory.all: all_.own[x.id] = true
	all_.wear_best(); rich(all_); all_.game.rules.bank = 1e200; ok(not all_.mark("gear"), "no mark before the second boss"); beat(all_.game, [0, 1]); ok(all_.mark("gear"), "it is pointed out"); ok(all_.improve(all_.worn.weapon) and not all_.mark("gear"), "and not again")
	# every item can go all the way, each step costs more, gives something, and needs only what exists
	for x: Dictionary in Armory.all:
		a.own[x.id] = true; a.plus.erase(x.id); var last := 0.0; var sum := 0
		for n in Armory.TOP:
			var c := a.step_price(x.id); var q := a.step_needs(x.id); var worth := Armory._worth(x, n); ok(c > last and q.size() in [1, 2, 3] and q.keys().all(func(m: String) -> bool: return Armory.mats.has(m) and int(q[m]) > 0), "%s, step %d has a price" % [x.id, n + 1]); last = c; ok(q.keys().any(func(m: String) -> bool: return Armory.mats[m].has("boss")) == (n >= 2), "from the third step on something from a boss")
			ok(a.improve(x.id) and Armory._worth(x, n + 1) > worth, "%s to +%d" % [x.id, n + 1]); sum += 1
		ok(a.level(x.id) == Armory.TOP and not a.improve(x.id) and a.step_needs(x.id).is_empty() and Armory._worth(x, 10) < Armory._worth(x, 0) * 11 + 1, "+10 is the end")
	ok(not a.improve("nothing") and a.level("nothing") == 0, "no such thing")
	# a new item starts with part of it and is always better
	var b := arm(fresh(14))
	for x: Dictionary in Armory.all:
		if x.tier < 2: continue
		var y: Dictionary = Armory.by_id[str(x.id).left(-1) + str(int(x.tier) - 1)]
		for n in range(1, 11):
			b.reset(); b._gain(y.id); b.plus[y.id] = n; b._add_up(); var says := b.starts(x.id); ok(says >= ceili(n / 2.0) and says <= 10, "half of it at least"); ok(Armory._worth(x, says) > Armory._worth(y, n), "%s +%d is better than %s +%d" % [x.id, says, y.id, n]); var before := b._points[0] + b._points[1] + b._points[2] + roundi((b._bonus.income + b._bonus.quests + b._bonus.clicks) * 100.0)
			b._gain(x.id); ok(b.level(x.id) == says and b.worn_id(x.slot) == x.id and b.level(y.id) == n and b._points[0] + b._points[1] + b._points[2] + roundi((b._bonus.income + b._bonus.quests + b._bonus.clicks) * 100.0) > before, "what was said is what you get, and the old one keeps its own")
	var c := arm(fresh()); c._gain("ring_town3"); c.plus.ring_town3 = 6; ok(c.starts("ring_raid4") == 0 and c.starts("ring_town2") == 0 and c.starts("ring_town4") >= 3, "only within its kind, and only upwards")
	var e := arm(fresh()); e._gain("boots7"); e._gain("boots8"); e.plus.boots7 = 10; e.wear("boots7"); ok(e.is_best("raid") and not e.better("boots8") and e.old_items().is_empty(), "a much improved older one is the best until the new one gives more"); e.plus.boots8 = 9; ok(e.better("boots8") and e.wear_best() and e.worn_id("boots") == "boots8", "and then no longer")
	c._add_up(); ok(c.rate_factor(0) > 1.12 and c.change("ring_town4").income > 0, "income rises too")


func _melt() -> void:
	var g := fresh(14); var a := arm(g); var log_: Collection = g.feature("collection"); beat(g, [0, 1]); for id: String in ["weapon1", "weapon2", "weapon3", "ring_town2", "ring_raid3", "amulet_raid5", "amulet_raid6", "helmet2"]: a._gain(id)
	ok(a.old_items().is_empty() == log_.have.is_empty(), "nothing before it is in the log"); log_.have.clear(); ok(a.old_items().is_empty(), "nothing the log does not know"); log_.look(); a.wear("weapon1"); var old := a.old_items(); old.sort(); ok(old == ["amulet_raid5", "weapon2"], "never what is worn, the best, or the only one of its kind: %s" % [old])
	ok(a.melts(old) == {"mithril": 10, "gem": 5, "iron": 10, "leather": 3}, "what they were crafted from, without what bosses gave: %s" % a.melts(old)); var had := a.have.duplicate(); var said := a.melts(old); var got_ := a.melt(); ok(got_ == said and said.keys().all(func(m: String) -> bool: return a.count(m) == had[m] + said[m]) and a.old_items().is_empty() and a.melt().is_empty(), "as said, once")
	ok(a.owned("weapon2") and a.gone.has("weapon2") and not a.wear("weapon2") and not a.can_craft("weapon2") and not a.can_improve("weapon2"), "it counts as found, but cannot be worn or crafted again"); a.wear_best(); ok(a.worn_id("weapon") == "weapon3" and log_.have.has("item:weapon2") and a.lacks(0) == arm_lacks(a, 0), "the best is still there")
	# nothing is won by melting, crafting and melting again
	rich(a); g.rules.bank = 1e200; var n_ := a.own.size(); ok(not a.craft("weapon2") and a.own.size() == n_, "no circle")
	# saved, and read by a game that knows nothing of it
	a.improve("weapon3"); a.improve("weapon3"); var d: Dictionary = json(a.to_dict()); var b := arm(fresh()); b.from_dict(d); ok(b.level("weapon3") == 2 and b.gone.has("weapon2") and b.raid_points(0) == a.raid_points(0), "the same after saving"); var older := d.duplicate(true); older.erase("plus"); older.erase("gone"); var c := arm(fresh()); c.from_dict(older); ok(c.own.size() == a.own.size() and c.worn == a.worn and c.level("weapon3") == 0, "back from 0.17 no item is missing")
	for v: Dictionary in [{"own": ["weapon3"], "gone": ["weapon3", "helmet1", 5], "plus": {"weapon3": 99, "boots1": 4, "x": 1}}, {"own": ["weapon3", "weapon2"], "worn": {"weapon": "weapon2"}, "gone": ["weapon2"], "plus": []}, {"own": ["weapon3"], "gone": {"a": 1}, "plus": {"weapon3": NAN}}, {"own": ["weapon3"], "gone": 4, "plus": {"weapon3": "x"}}, {"own": ["weapon3"], "plus": {"weapon3": -4}}]:
		b.from_dict(v); ok(b.gone.is_empty() and b.level("weapon3") in [0, Armory.TOP] and not b.plus.has("boots1") and b.raid_points(0) >= 0 and b.raid_points(0) <= 16, "damaged data: %s" % v); b.wear_best(); b.to_dict(); b.old_items()
	g.reset(); ok(arm(g).plus.is_empty() and arm(g).gone.is_empty() and not arm(g).improving(), "a new character begins again")
func arm_lacks(a: Armory, b: int) -> int:
	var out := 0; for x: Dictionary in Armory.all: if not a.owned(x.id): out += int(x.needs.get("boss%d" % b, 0))
	return maxi(0, out - a.count("boss%d" % b))


func _saves() -> void:
	var g := fresh(14); var a := arm(g); a.shifts(300); for i in 40: a.raided({n = i % 12, roll = i, drops = []})
	for id: String in ["weapon1", "weapon4", "ring_raid4", "ring_town5", "boots2"]: a._gain(id)
	a.wear("weapon1"); a.wear("ring_town5"); var d: Dictionary = json(a.to_dict()); var g2 := fresh(); var b := arm(g2); b.from_dict(d); ok(JSON.stringify(json(b.to_dict()), "", true) == JSON.stringify(d, "", true), "the same after saving"); ok(b.worn_id("weapon") == "weapon1" and b.rate_factor(0) > 1.12 and b.raid_points(0) == a.raid_points(0), "also what it adds"); ok(g.save(), "saved"); var g3 := Game.new(content); g3.path = g.path; ok(g3.load_save() and arm(g3).owned("weapon4") and arm(g3).worn_id("ring") == "ring_town5" and g3.rules.rate() > 0.0 and absf(g3.rules.rate() / g.rules.rate() - 1.0) < 1e-6, "from the file as well")
	for v: Dictionary in [{}, {"own": 5}, {"own": [1, null, "weapon99", "weapon3", "weapon3", {}], "worn": {"weapon": "helmet3", "helmet": "weapon3", "ring": 7, "nose": "x"}}, {"own": ["weapon3"], "worn": {"weapon": "weapon3", "boots": "boots8"}, "have": {"leather": -5, "iron": INF, "steel": NAN, "silver": "x", "mithril": 1e30, "zz": 4}}, {"worn": [], "have": [], "found": {"a": 1}, "wins": {"a": 1}, "dry": "x", "far": "y"}, {"wins": [1, -2, "x", null, 1e40, 2, 3, 4, 5, 6, 7, 8, 9, 10], "dry": [99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99], "far": 1e9, "found": [1, "boss3", "no"]}]:
		b.from_dict(v); g2.boosts(); ok(Armory.places.all(func(s: String) -> bool: return b.worn_id(s) == "" or (b.owned(b.worn_id(s)) and Armory.by_id[b.worn_id(s)].slot == s)), "only what you own is worn: %s" % v); ok(b.have.values().all(func(x: int) -> bool: return x >= 0 and x <= Armory.MOST) and b.wins.min() >= 0 and b.far < Rules.STATIONS and boost_of(b) >= 1.0 and is_finite(g2.rules.rate()), "and nothing is out of bounds")
		b.shifts(3); b.raided({n = 11, roll = 3, drops = []}); b.to_dict(); b.mark("gear"); b.wear_best()
	g.reset(); ok(arm(g).own.is_empty() and arm(g).raid_points(0) == 0 and arm(g).count("leather") == 0, "a new character has nothing")


## What your figure wears, and that nobody else hears of it.
func _figure() -> void:
	var g := fresh(5); var a := arm(g); ok(a.gear().values().all(func(t: int) -> bool: return t == 0) and a.gear().size() == 6, "nothing to begin with"); a._gain("armor3"); a._gain("helmet7"); a._gain("ring_town8"); var w := a.gear(); ok(w.armor == 3 and w.helmet == 7 and w.ring == 8 and w.boots == 0, "the tier of each place"); ok(g.members()[0].look.gear == w, "on your own figure")
	a.show_helmet(false); ok(a.gear().helmet == 0 and a.worn_id("helmet") == "helmet7" and a.raid_points(1) >= 25, "a hidden helmet still counts"); var b := arm(fresh()); b.from_dict(json(a.to_dict())); ok(not b.helmet and b.gear() == a.gear(), "and stays hidden after loading")
	for v: Variant in [null, 3, "x", {}, []]: b.from_dict({"helmet": v}); ok(b.helmet, "shown, whatever a save says"); b.show_helmet(false); b.reset(); ok(b.helmet, "and for a new character")
	var guild: Guild = g.feature("guild"); ok(not JSON.stringify(guild.profile()).contains("gear"), "the guild is not told"); guild.create("Wolves", 1, 1); ok(not JSON.stringify(guild.state().to_dict()).contains("\"gear\""), "nor does it keep it")
	var other := {name = "R", role = 2, look = {skin = 1, hair = "x", hat = 2, gear = {weapon = 99}, wings = [1]}}; guild.state()._add("p1", other, 0.0); ok(not g.members()[1].look.has("gear") and not GuildBits.person(other).look.has("gear") and g.members()[0].look.has("gear"), "others look as they always did")
	for l: Dictionary in [{}, {gear = null}, {gear = 5}, {gear = {}}, {gear = {weapon = 99, armor = -4}}]: var t := Outfit.tier(l, "weapon"); ok(t >= 0 and t <= 8 and Outfit.tier(l, "armor") == 0, "no tier that does not exist")
	for r in 3:        # every item can be drawn on everybody, and changes at once
		var p := Person.new().setup("", Color.RED, Color.WHITE, 0, {skin = 1, hair = 1, tint = 1, hat = 1, beard = 0, role = r, gear = a.gear()}); ok(p.is_in_group(Outfit.GROUP) and not p.slung.visible, "no weapon, nothing at the belt"); p.dress({weapon = 4}); ok(p.slung.visible and p.gear().weapon == 4, "a weapon at the belt or on the back"); p.armed(); ok(not p.slung.visible, "or in the hand"); p.hold("arm"); ok(p.slung.visible, "and back"); p.set_job(Person.Job.HAMMER); ok(p.slung.visible, "also at work"); p.free()
	var q := Person.new().setup("", Color.RED, Color.WHITE, 0, {role = 1}); ok(not q.is_in_group(Outfit.GROUP) and not q.slung.visible and q.gear().is_empty(), "somebody else"); q.armed(); q.free()
	for r in 3: Armory.suit(r); ok(Armory.name_of("weapon1") == ["Hunting bow", "Wooden staff", "Hunting knife"][r] and Armory.name_of("weapon6") == ["Warlord's bow", "Warlord's staff", "Warlord's blade"][r] and Armory.name_of("helmet1") == "Leather cap", "weapons have the name of what the class fights with")


## Everything can be had by playing: quests, raids and gold, and nothing else.
func _whole() -> void:
	var g := fresh(14); var a := arm(g); var raids := 0; var quests := 0; g.rules.bank = 1e250
	while a.own.size() < Armory.all.size() and raids < 1500:
		a.shifts(20); quests += 20; a.raided({n = raids % 12, roll = raids * 31, drops = []}); raids += 1; for x: Dictionary in Armory.all: a.craft(x.id)
	ok(a.own.size() == 64, "all 64 after %d raids and %d quests" % [raids, quests]); print("all 64 items after %d raids and %d quests" % [raids, quests]); ok(a.raid_points(0) == 52 or a.worn_id("ring") != "ring_raid8" or a.worn_id("amulet") != "amulet_raid8", "the full set")


# ---- how long it takes. The guild and its raids are real; strength without equipment and the businesses follow the days as BALANCE.md measured them

const DAYS: Array[float] = [0.0, 0.04, 0.2, 1.0, 3.0, 7.0, 14.0, 21.0, 35.0, 60.0, 90.0]
const TRAINED: Array[float] = [4.0, 14.0, 35.0, 52.0, 66.0, 88.0, 112.0, 128.0, 148.0, 170.0, 185.0]
const OPEN: Array[float] = [0.0, 4.0, 6.0, 9.0, 11.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0]
func at_day(d: float, v: Array[float]) -> float:
	for i in range(1, DAYS.size()): if d < DAYS[i]: return lerpf(v[i - 1], v[i], (d - DAYS[i - 1]) / (DAYS[i] - DAYS[i - 1]))
	return v[-1]
func pace() -> void:
	for who: Array in [["two visits a day", [10.0, 14.0]], ["five a day", [3.0, 3.0, 3.0, 5.0, 10.0]], ["ten a day", [1.0, 1.0, 1.0, 1.0, 2.0, 2.0, 3.0, 3.0, 2.0, 8.0]]]:
		seed(3); var g := fresh(); var a := arm(g); a.rng.seed = 4; var gl: Guild = g.feature("guild"); gl.link.create({name = "P", role = 0, look = {}}, "G", 0, 0, 0.0); var s := gl.state(); s.rng.seed = 2; var me := gl.link.me; var t := 600.0; var v := 0; var done := {}; var raids := 0; var minutes := 0.0; var firsts := {}; var built := 0.0
		while t < 90.0 * 86400.0 and done.size() < 8:
			var stop := t + (7200.0 if v == 0 else 720.0); var jobs := 0.0 if v == 0 else minf(6.0, float(who[1][(v - 1) % who[1].size()]) * 2.5)
			while t < stop:
				var day := t / 86400.0; jobs += 60.0 / 240.0; g.rules.best = int(at_day(day, OPEN)); if jobs >= 1.0: a.shifts(int(jobs)); s.act(me, "progress", {kind = "quest", n = int(jobs)}, t); jobs = fmod(jobs, 1.0)
				built += 60.0 / 720.0 * 2.0; if built >= 1.0:
					built = 0.0; var k := 0; for q in GuildState.buildings(): if s.lv[q] < s.lv[k]: k = q
					s.act(me, "donate", {k = k}, t)
				var tier := 9; for x: Dictionary in Armory.all: if x.kind != Armory.TOWN and x.boss < 0 and not a.owned(x.id): tier = mini(tier, x.tier)
				if s.raid.is_empty():
					var pick := 0; for b in 12: if s.unlocked(b) and s.raid.is_empty() and GuildState.boss(b).hp / dmg(a, s, day, b) < 90.0: pick = b
					if a.wins[pick] > 0 and tier >= 3 and tier <= 8: for b: float in Armory.data.tiers[tier - 1].boss: if s.unlocked(int(b)) and Armory.all.any(func(x: Dictionary) -> bool: return x.tier == tier and not a.owned(x.id) and int(x.needs.get("boss%d" % int(b), 0)) > a.count("boss%d" % int(b))): pick = int(b); break
					s.act(me, "start", {n = pick}, t)
				elif s.raid.stage == "prepare":
					for b in 3: if s.part(b) < int(s.raid.need): s.act(me, "supply", {b = b}, t); break
				else:
					while not s.raid.is_empty() and s.act(me, "hit", {gear = gear(a, day)}, t).ok: pass
				for m: Dictionary in s.act(me, "take", {}, t).get("mail", []): if m.what == "raid": a.raided({n = m.n, roll = m.roll, drops = []}); raids += 1; if not firsts.has(int(m.n)): firsts[int(m.n)] = snappedf(t / 86400.0, 0.1)
				g.rules.bank = 1e250; for x: Dictionary in Armory.all: if x.kind != Armory.TOWN and a.craft(x.id): minutes += x.minutes
				for q in range(1, 9): if not done.has(q) and Armory.all.all(func(x: Dictionary) -> bool: return x.tier != q or x.kind == Armory.TOWN or x.boss >= 0 or a.owned(x.id)): done[q] = snappedf(t / 86400.0, 0.1 if t > 86400.0 else 0.01)
				t += 60.0
			t += float(who[1][v % who[1].size()]) * 3600.0; v += 1
		print(who[0], ": day each tier is complete ", done, ", first wins ", firsts, ", %d raids, gold for %.0f minutes of income" % [raids, minutes])
func gear(a: Armory, day: float) -> Array: return range(3).map(func(b: int) -> int: return int(at_day(day, TRAINED)) + a.raid_points(b))
func dmg(a: Armory, s: GuildState, day: float, b: int) -> float: return GuildState.damage_of(gear(a, day), b) * s.bonus(int(GuildState.num.yard))
