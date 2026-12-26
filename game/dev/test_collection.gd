extends SceneTree
## godot --headless --path . --script res://dev/test_collection.gd     The collection log: chances and their protection, rewards, bonuses, saves, and whether everything in it can be found.
var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)


## Stands in for the equipment: 8 tiers of 6 places, materials of twelve bosses, and the rings and amulets of tiers 6 to 8 drop from bosses.
class Gear extends Feature:
	signal got(id: String)
	var own := {}; var mats := {}; var list := []
	func _init() -> void: for t in range(1, 9): for s in ["weapon", "helmet", "armor", "boots", "ring", "amulet"]: list.append({id = "%s%d" % [s, t], name = "%s %d" % [s, t], slot = s, tier = t, boss = -1 if t < 6 or s not in ["ring", "amulet"] else (t - 6) * 2 + (6 if s == "ring" else 7)})
	func id() -> String: return "armory"
	func items() -> Array: return list
	func owned(i: String) -> bool: return own.has(i)
	func worn_id(_s: String) -> String: return ""
	func materials() -> Array: return [{id = "iron", name = "Iron", boss = -1}] + range(12).map(func(b: int) -> Dictionary: return {id = "boss%d" % b, name = "Material %d" % b, boss = b})
	func found_material(i: String) -> bool: return mats.has(i)
	func get_one(i: String) -> void: own[i] = true; got.emit(i)


const PATH := "user://test_collection.json"
func fresh(with := true) -> Game:
	for f in [PATH, PATH + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	return make(with)
func make(with := true) -> Game:
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = PATH; g.features = g.features.filter(func(f: Feature) -> bool: return f.id() != "armory")
	if with: var a := Gear.new(); a.game = g; g.features.insert(g.features.size() - 1, a)
	(g.feature("collection") as Collection)._built = -1; g.start(); return g
func log_of(g: Game) -> Collection: var c: Collection = g.feature("collection"); c.rng.seed = 7; return c
func write(d: Variant) -> void: for p: String in [PATH, PATH + ".bak"]: var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(JSON.stringify(d, "", true, true)); f.close()
func read() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string(PATH))
func beat(g: Game, k: int) -> void: var e := {n = k, star = 1, cash = 1.0, bags = 0, at = g.now(), first = true, part = 1.0, drops = [], roll = 1}; g.road.append(e); g.week_n = maxi(g.week_n, k + 1); (g.feature("collection") as Collection).raided(e)
func near(a: float, b: float) -> bool: return absf(a - b) < 1e-6
func _init() -> void:
	_words(); _pages(); _chances(); _rewards(); _everything(); _saves(); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)


func _words() -> void:
	var titles := {}; var all: Array = range(12).map(func(i: int) -> String: return "boss%d" % i) + range(1, 9).map(func(i: int) -> String: return "tier%d" % i) + Collection.data.sets.keys() + ["m0", "m1", "m2", "m3"]; var income := 0
	for id_: String in all:
		var r := Collection.reward_of(id_); ok(r.has("title") and not titles.has(r.title) and str(r.title).length() <= 20, "a title of its own for " + id_); titles[r.get("title", "")] = true; income += int(r.get("income", 0))
		for l in Collection.gives(id_): ok(not l.contains("%d") and not l.contains("%s"), "words for %s: %s" % [id_, l])
	ok(income in range(80, 111), "all income together about doubles it: %d" % income)
	for id_ in ["", "boss12", "boss-1", "boss", "tier0", "tier9", "m4", "boss01", "x"]: ok(Collection.reward_of(id_).is_empty(), "no reward for '%s'" % id_)


func _pages() -> void:
	var g := fresh(false); var c := log_of(g); ok(c.sets().size() == 12 + 2 + 6 and not c.sets().any(func(s: Dictionary) -> bool: return s.group == "gear"), "without equipment its pages are hidden: %d" % c.sets().size()); ok(c.page("boss3").entries.size() == 1, "and a boss is one entry")
	g = fresh(); c = log_of(g); ok(c.sets().size() == 12 + 8 + 1 + 2 + 6, "all pages: %d" % c.sets().size()); var by := {}
	for s: Dictionary in c.sets():
		ok(not s.entries.is_empty() and s.name != "" and not by.has(s.id) and not Collection.reward_of(s.id).is_empty(), "page %s has something on it and gives something" % s.id); by[s.id] = s
		for e: Dictionary in s.entries: ok(e.name != "" and not c.short(e).contains("%") and not c.where(e).contains("%") and c.where(e) != "", "words for %s: %s / %s" % [e.key, c.short(e), c.where(e)])
	ok(by.boss6.entries.size() == 3 and by.boss0.entries.size() == 2, "a boss, its material and its ring"); ok(by.tier5.entries.size() == 6 and by.tier6.entries.size() == 4 and by.jewelry.entries.size() == 6, "what drops whole is not on the crafting pages"); ok(by.quest.entries.size() == 10 and by.chest.entries.size() == 6 and by.open10.entries.size() == 20 and by.open25.entries.size() == 12 and by.open60.entries.size() == 5, "finds and businesses")
	ok(c.total() == 12 + 12 + 48 + 16 + 37 + 12 + 9 + 8, "everything counted once, also what is on two pages: %d" % c.total()); ok(c.total_found() == 0 and not c.mark("goals"), "nothing found yet")


func _chances() -> void:
	# nothing before the goals are there, and clicks from before do not count
	var g := fresh(); var c := log_of(g); c.shifts(500); g.clicks = 100000; c.passed(1.0, true); ok(c.have.is_empty() and c.since.is_empty(), "nothing is found during the first steps"); beat(g, 0); ok(c.open(), "it opens with the first raid"); c.passed(1.0, true); ok(c.since.is_empty(), "clicks from before do not count"); g.clicks += 50; c.passed(0.1, true); ok(c.since["chest:coin"] == 50, "and later ones do: %s" % c.since)
	c.passed(0.1, true); ok(c.since["chest:coin"] == 50, "each once"); g.clicks = 10; c.passed(0.1, true); ok(c.since["chest:coin"] == 50, "a count that falls does no harm")
	# the chances themselves, with everything already found so that the protection is out of the way
	for kind: String in Collection.data.finds:
		g = fresh(); c = log_of(g); beat(g, 0); var rolls := 40000 if kind == "quest" else 400000; for f: Dictionary in Collection.data.finds[kind]: c.have["%s:%s" % [kind, f.id]] = 1
		for i in rolls / 1000: c._roll(kind, 1000)
		for f: Dictionary in Collection.data.finds[kind]: var want := rolls / float(f.one_in); var had: int = c.have["%s:%s" % [kind, f.id]] - 1; ok(absf(had - want) <= 5.0 * sqrt(want), "%s: %d found, %.0f expected" % [f.id, had, want])
	# protection: nobody waits longer than sure, and some do reach it; the first find comes soon
	var late := 0; var worst := {}; var first := 0.0; var all := 0.0
	for s in 200:
		c.reset(); c.rng.seed = s; var i := 0; var begun := false
		while c.count(c.page("quest")) < 10 and i < 1000:
			i += 1; c._roll("quest", 1); if not begun and not c.have.is_empty(): begun = true; first += i / 200.0
			for f: Dictionary in Collection.data.finds.quest: var k := "quest:" + str(f.id); if c.have.has(k) and not worst.has([s, k]): worst[[s, k]] = i; late += int(i == Collection.sure(f)); if i > Collection.sure(f): ok(false, "%s took %d" % [k, i])
		all += i / 200.0
	ok(worst.size() == 2000, "all ten turn up for everybody"); ok(late > 100 and late < 500, "the protection helps some: %d of 2000" % late); ok(first < 8.0, "the first find comes soon: %.1f quests" % first); print("  quests until all ten: %.0f on average, at most 400" % all)
	c.reset(); for i in 80: c._roll("chest", 1000)
	ok(c.count(c.page("chest")) == 6 and c.since.is_empty(), "80,000 clicks find everything in the chest")
	# announcements
	g = fresh(); c = log_of(g); beat(g, 0); var heard := []; c.found.connect(func(x: String) -> void: heard.append(x)); c._roll("quest", 20); ok("Horseshoe" in heard and heard.count("Horseshoe") == 1 and c.fresh.has("quest:horseshoe"), "a find is announced once: %s" % [heard]); ok(c.news(c.page("quest")), "and marked as new"); var new_ := c.seen(c.page("quest")); ok(new_.size() == heard.size() and c.seen(c.page("quest")).is_empty(), "until it has been looked at")
	var a: Gear = g.feature("armory"); a.get_one("boots1"); ok("boots 1" in heard and c.have.has("item:boots1"), "equipment tells the log at once"); a.mats.boss0 = true; beat(g, 0); ok(c.have.has("mat:boss0") and c.ready("boss0"), "a raid does as well"); ok(c.short(c.page("boss0").entries[0]) == "Beaten 2 times", "with its count")


func _rewards() -> void:
	var g := fresh(); var c := log_of(g); g.made = true; g.met.append("grown"); var a: Gear = g.feature("armory"); g.rules.lv[0] = 30; g.rules.lv[1] = 20; g.boosts()
	ok(not c.collect("boss0") and not c.collect("") and not c.collect("m0") and not c.collect("nothing") and c.taken.is_empty(), "nothing to collect yet"); a.mats.boss0 = true; beat(g, 0); ok(c.mark("goals") and not c.mark("raid") and c.waiting() == (["boss0"] as Array[String]), "the first page is done: %s" % [c.waiting()]); ok(c.title() == "", "no title before it is collected")
	ok(c.collect("boss0") and c.title() == "Goblin slayer", "the first title is shown at once"); ok(not c.collect("boss0") and not c.mark("goals"), "each reward once")
	a.mats.boss5 = true; beat(g, 5); var raid: Raid = g.feature("raid"); var had := raid.worn(1); ok(c.collect("boss5") and raid.worn(1) == had + 5 and c.title() == "Goblin slayer", "points for raids, and the title stays"); ok(c.titles().size() == 2, "two titles"); c.turn(1); ok(c.title() == "Dragon slayer", "the next title"); c.turn(1); ok(c.title() == "", "no title is a choice"); c.turn(-1); ok(c.title() == "Dragon slayer", "and back"); c.wear("boss7"); ok(c.title() == "", "a title you do not have cannot be worn")
	# every bonus reaches the game
	var r := g.rules; var click := (g.feature("clicks") as Clicks).base(); var shift := r.shift_factor; var price := r.price(1); var rate := r.rate(); var learn := c.material_factor()
	for k: String in ["income", "quests", "clicks", "learn", "raid", "price"]:
		var id_: String = {income = "jewelry", quests = "quest", clicks = "chest", learn = "boss6", raid = "boss10", price = "open60"}[k]; for e: Dictionary in c.page(id_).entries: c._find(e.key, e.name)
		had = raid.worn(0); ok(c.collect(id_), "collected " + id_)
		match k:
			"income": ok(near(r.rate() / rate, 1.10), "+10%% income: %s" % (r.rate() / rate)); click = (g.feature("clicks") as Clicks).base()
			"quests": ok(near(r.shift_factor / shift, 1.25), "quests pay more")
			"clicks": ok(near((g.feature("clicks") as Clicks).base() / click, 1.30), "clicks pay more")
			"learn": ok(near(c.material_factor() / learn, 1.25), "quests bring more materials")
			"raid": ok(raid.worn(0) == had + 8, "raids: %d" % raid.worn(0))
			"price": ok(near(r.price(1) / price, 0.90), "businesses cost less: %s" % (r.price(1) / price))
	ok(c.bonuses().size() == 6, "all bonuses in words: %s" % [c.bonuses()])
	# milestones: in order, each once
	var keys := c._total.keys(); for x: String in keys: if c.total_found() < c.milestone_at(0) - 1 and not c.have.has(x): c.have[x] = 1
	ok(not c.ready("m0"), "one before the first milestone") if c.total_found() < c.milestone_at(0) else null
	for i in 4:
		for x: String in keys: if c.total_found() < c.milestone_at(i): c.have[x] = c.have.get(x, 1)
		ok(c.milestone() == i and c.ready("m%d" % i) and c.collect("m%d" % i) and not c.collect("m%d" % i), "milestone %d at %d" % [i, c.milestone_at(i)])
	ok(c.milestone() == -1 and c.total_found() == c.total() and c.milestone_at(3) == c.total(), "the last one asks for everything")
	while not c.waiting().is_empty(): c.collect(c.waiting()[0])
	ok(near(c.rate_factor(0), 2.05) and near(c.price_factor(0), 0.85) and c.raid_points(2) == 31 and near(c.shift_factor(), 1.45) and near(c.click_factor(), 1.75) and near(c.material_factor(), 1.65), "at the very end: %s" % [c.bonuses()]); ok(c.titles().size() == 12 + 8 + 9 + 4, "every title")


## Everything can be found by playing: nothing here writes into the log.
func _everything() -> void:
	var g := fresh(); var c := log_of(g); g.made = true; g.met.append("grown"); var a: Gear = g.feature("armory"); var gl: Guild = g.feature("guild"); ok(gl.create("Test", 0, 0), "a guild"); var s := gl.state()
	for k in 12: beat(g, k); a.mats["boss%d" % k] = true
	for i: Dictionary in a.items(): a.get_one(i.id)
	for l in [10, 25, 60]:
		for k in Rules.STATIONS: g.rules.lv[k] = l
		c.passed(2.0, true); ok(c.full(c.page("open%d" % l)), "all businesses at %d" % l)
	g.rules.prestige(1); c.passed(2.0, true); ok(c.full(c.page("open60")) and g.rules.lv[5] < 25, "a prestige takes nothing away")
	for l in [5, 10]: for k in s.lv.size(): s.lv[k] = l
	ok(GuildState.top_level() >= 10 and int(GuildState.num.level_most) >= 25, "the guild can get that far"); s.renown = GuildState.renown_for(25); c.passed(2.0, true); ok(c.full(c.page("hall")), "the guild hall")
	while g.road.size() < 100: beat(g, g.road.size() % 12)
	ok(c.full(c.page("guild")), "the guild: %s" % [c.page("guild").entries.filter(func(e: Dictionary) -> bool: return not c.has(e)).map(func(e: Dictionary) -> String: return e.key)])
	for e: Dictionary in Festival.data.events: (g.feature("festival") as Festival).kept[e.id] = true
	for i in 80: c.shifts(5); g.clicks += 1000; c.passed(1.0, true)
	ok(c.total_found() == c.total(), "everything is found: %d of %d, missing %s" % [c.total_found(), c.total(), c._total.keys().filter(func(k: String) -> bool: return not c.have.has(k))]); ok(c.waiting().size() == c.sets().size() + 4, "and every reward waits")


func _saves() -> void:
	# there and back
	var g := fresh(); var c := log_of(g); g.made = true; g.met.append("grown"); g.rules.life = 1e9; for k in 3: beat(g, k); (g.feature("armory") as Gear).mats["boss%d" % k] = true
	c.shifts(30); g.clicks = 300; c.passed(2.0, true); c.collect("boss0"); c.collect("boss1"); c.wear("boss1"); var was := c.to_dict().duplicate(true); ok(c.have.size() >= 7 and not c.fresh.is_empty(), "something to save: %d" % c.have.size()); ok(g.save(), "saved")
	var h := make(); var d := log_of(h); ok(JSON.stringify(d.to_dict(), "", true) == JSON.stringify(was, "", true), "comes back the same:\n%s\n%s" % [JSON.stringify(d.to_dict(), "", true), JSON.stringify(was, "", true)]); ok(d.title() == "Spider slayer" and not d.collect("boss0"), "with its title and no second reward")
	var heard := []; d.found.connect(func(x: String) -> void: heard.append(x)); h.rules.lv[0] = 30; d.passed(2.0, true); ok(heard.is_empty() and d.fresh.has("open:0@25"), "nothing is announced while a save loads, only marked"); h.rules.lv[1] = 30; d.passed(2.0, true); ok(heard.size() == 2, "and then it is: %s" % [heard])
	# without the equipment nothing it had is lost
	var kept := make(false); var e := log_of(kept); e.passed(2.0, true); ok(e.have.has("mat:boss0") and e.taken.size() == 2, "found things stay without the equipment"); kept.save(); h = make(); ok(log_of(h).have.has("mat:boss0") and log_of(h).count(log_of(h).page("boss0")) == 2, "and are there again with it")
	# a save from before the log: credit, silently, rewards wait
	var o := read(); o.play.erase("collection"); o.rules.lv[2] = 120; write(o); h = make(); d = log_of(h); heard.clear(); d.found.connect(func(x: String) -> void: heard.append(x)); d.passed(2.0, true); ok(d.have.has("beat:0") and d.have.has("beat:2") and d.have.has("open:2@60"), "an old save gets its credit"); ok(heard.is_empty() and d.fresh.is_empty() and d.since.is_empty(), "without noise, and old clicks are not rolled"); (h.feature("armory") as Gear).get_one("ring1"); ok(heard.size() == 1 and d.fresh.size() == 1, "what comes after is new")
	# damaged
	o = read(); var hurt: Array = [null, 5, "x", [], {}, {have = 3, fresh = 3, taken = 3, since = 3, worn = 3, clicks = "a"}, {have = {"beat:0": "x", "bad": 1, "quest:key": -4, "quest:map": 1e300, "": 2}, fresh = ["beat:9", 4, null], taken = ["boss0", "boss99", "m7", 4, "m0"], since = {"quest:bell": -1e9, "quest:goblet": 1e300, "zz": 4}, worn = "boss3", clicks = -1e300}, {have = {}, taken = {"boss0": true}, clicks = 1e300}]
	for x: Variant in hurt:
		o.play["collection"] = x; write(o); h = make(); d = log_of(h); d.passed(2.0, true); d.shifts(3); h.clicks += 5; d.passed(2.0, true); ok(h.loaded and d.have.has("beat:0") and is_finite(d.rate_factor(0)) and d.rate_factor(0) >= 1.0 and d.price_factor(0) > 0.5 and d.title() == "" and h.save(), "a damaged save plays on: %s" % [x])
		for k: String in d.have: ok(d.have[k] >= 1 and d.have[k] <= Collection.MOST + 5, "sensible counts") if d.have[k] < 1 else null
		ok(not d.have.has("bad") and not d.have.has("") and not d.taken.has("boss99") and not d.taken.has("m7"), "and believes nothing impossible")
	h = make(); h.begin({name = "New", company = "", role = 0, skin = 1, hair = 1, tint = 1, hat = 0, beard = 0, cloak = 0, flame = 0}); d = log_of(h); ok(d.have.is_empty() and d.taken.is_empty() and d.title() == "" and near(d.rate_factor(0), 1.0), "a new character starts with an empty log")
