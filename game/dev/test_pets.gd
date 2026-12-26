extends SceneTree
## godot --headless --path . --script res://dev/test_pets.gd     The pets: how each comes, what it gives, how it grows, old and damaged saves, and that all of it stays within its measure.
var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
const PATH := "user://test_pets.json"
func make() -> Game: var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = PATH; g.start(); return g
func fresh() -> Game:
	for f in [PATH, PATH + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var g := make(); g.made = true; return g
func pets(g: Game) -> Pets: var p: Pets = g.feature("pets"); p.rng.seed = 7; return p
func begin(g: Game) -> void: g.met.append("grown"); (g.feature("guild") as Guild).create("Iron Wolves", 1, 1)
func pass_(g: Game, s: float) -> void: g.skip += s; g.advance(g.now()); (g.feature("pets") as Pets).look()
func beat(g: Game, k: int) -> void: var e := {n = k, star = 1, cash = 1.0, bags = 0, at = g.now(), first = true, part = 1.0, drops = [], roll = 1}; g.road.append(e); g.week_n = maxi(g.week_n, k + 1); pets(g).raided(e); pets(g).look()
func near(a: float, b: float) -> bool: return absf(a - b) < 1e-6
func read() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string(PATH))
func write(d: Dictionary) -> void: for p: String in [PATH, PATH + ".bak"]: var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(JSON.stringify(d, "", true, true)); f.close()


func _init() -> void:
	_words(); _comes(); _finds(); _grows(); _measure(); _saves(); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)


func _words() -> void:
	var g := fresh(); var p := pets(g); ok(Pets.all.size() == 12, "twelve pets"); var ids := {}
	for q: Dictionary in Pets.all:
		ids[q.id] = true; ok(Pet.RIGS.has(q.id), q.id + " has a drawing"); ok(p.how(q) != "" and not p.how(q).contains("%") and not p.tip(q).contains("%"), "%s says how to get it: %s | %s" % [q.id, p.how(q), p.tip(q).replace("\n", " ")]); ok(Pets.goal(q) > 0 and p.count(q) <= 1, q.id + " starts at nothing"); if Pets.find(q): ok(int(q.sure) > int(q.one_in) and p.latest(q) != "", q.id + " is certain in the end")
		var a := Pet.new().setup(q.id); for i in 200: a.step(0.05, 14.0 if i % 90 < 40 else 0.0)
		ok(a.scale.is_finite() and a.torso.position.is_finite() and a.position.is_finite(), q.id + " moves"); a.free()
	ok(ids.size() == 12, "no name twice"); ok(p.how(Pets.pet("dragon")) == "Rare find from the Red Dragon" and p.bosses(Pets.pet("dragon")).size() == 2, "the dragon comes from the dragons"); ok(p.how(Pets.pet("hen")) == "Open 12 businesses", "in plain words")


func _comes() -> void:
	var g := fresh(); var p := pets(g); g.yard_high = 7; pass_(g, 5.0); ok(p.have.is_empty() and near(p.rate_factor(0), 1.0), "nothing before the goals are open"); begin(g); pass_(g, 5.0)
	ok(p.have.keys() == ["dog"] and p.with == "dog" and p.news.size() == 1 and p.news[0][0] == "New pet: Dog", "the first one comes early, and it is with you: %s" % [p.news]); ok(near(p.rate_factor(3), 1.02) and near(g.rules._boost[0] / p.rate_factor(0), g.features.reduce(func(a: float, f: Feature) -> float: return a if f == p else a * f.rate_factor(0), 1.0)), "its bonus counts at once")
	p.news.clear(); g.clicks = 2000; pass_(g, 2.0); ok(p.has("cat") and p.with == "dog" and p.news.size() == 1, "another one does not push the first aside"); g.yard_high = 11; g.shifts_worked = 100; pass_(g, 2.0); ok(p.has("hen") and p.has("goat"), "businesses and quests"); g.rules.rank = 1; pass_(g, 2.0); ok(p.has("owl"), "prestige")
	for i in 5: beat(g, 3)
	ok(p.has("boar") and not p.has("wolf") and not p.has("spider"), "raids won"); for i in 20: beat(g, 3)
	ok(p.has("wolf") and p.fresh.size() == p.have.size(), "and more of them"); var s := p.serial; pass_(g, 60.0); ok(p.have.size() == 7 and p.serial == s, "each comes once: %d" % p.have.size())


func _finds() -> void:
	for q: Array in [["fox", 100], ["raven", 5000], ["spider", 4], ["dragon", 5]]:
		var d := Pets.pet(q[0]); var early := 0; var most := 0; var sum := 0; var g := fresh(); begin(g); pass_(g, 2.0); var p := pets(g); var tries := 40 if q[0] == "raven" else 120
		for i in tries:
			p.have.clear(); p.with = ""; g.road.clear(); g.shifts_worked = 0; g.clicks = 0; p._clicks = 0; var c := 0; p.rng.seed = 100 + i
			while not p.has(q[0]) and c < 99999:
				match q[0]:
					"fox": g.shifts_worked += 1; p.shifts(1); p.look(); c += 1
					"raven": g.clicks += 50; c += 50; p.passed(0.0, true); p.look()
					"spider": beat2(g, [1, 7][c % 2], p); c += 1
					"dragon": beat2(g, [5, 11][c % 2], p); c += 1
			sum += c; most = maxi(most, c); if c < Pets.goal(d): early += 1
		ok(most <= Pets.goal(d) and early > tries / 2, "%s: found after %d on average, at the latest %d of %d, by luck %d of %d" % [q[0], sum / tries, most, Pets.goal(d), early, tries])
	var g2 := fresh(); begin(g2); var p2 := pets(g2); for i in 60: beat2(g2, 0, p2)
	ok(not p2.has("spider") and not p2.has("dragon") and not p2.has("serpent"), "only from the right boss")
func beat2(g: Game, k: int, p: Pets) -> void: var e := {n = k}; g.road.append(e); p.raided(e); p.look()


func _grows() -> void:
	var g := fresh(); begin(g); g.yard_high = 6; pass_(g, 2.0); var p := pets(g); p.have.dog = 0.0; ok(p.level("dog") == 1 and p.level("cat") == 0 and Pets.top() == 10, "it begins at level 1"); g.clicks = 2000; pass_(g, 1.0); p.have.cat = 0.0; p.have.dog = 0.0
	pass_(g, 1800.0); ok(absf(p.have.dog - 30.0) < 0.1 and p.have.cat == 0.0, "a point a minute for the one with you: %s" % p.have.dog); g.rules.charges = 6.0; g.met.append("grown"); g.take_shifts(); ok(p.have.dog > 59.9 and p.have.cat == 0.0, "and five for each quest: %s" % p.have.dog); pass_(g, 60.0); ok(p.level("dog") == 2 and near(p.rate_factor(0), 1.0 + (2.2 + 2.0) / 100.0), "level 2 gives a little more: %s" % p.sum())
	p.take("cat"); p.take("owl"); ok(p.with == "cat", "only one you have comes along"); var had: float = p.have.dog; pass_(g, 86400.0); ok(p.have.dog == had and p.have.cat > 1439.0, "a day away counts in full"); p.news.clear(); pass_(g, 86400.0 * 7); ok(p.level("cat") == 10 and p.have.cat == Pets.most() and p.share("cat") == 1.0 and p.news.size() == 1 and p.news[0][0] == "Cat is fully grown", "until it is grown: %s" % [p.news]); p.news.clear(); pass_(g, 86400.0); ok(p.news.is_empty() and p.have.cat == Pets.most(), "which is said once")
	# a new level counts from the next look on, so that the time away pays the same however it is sliced
	p.take("dog"); p.have.dog = 0.0; p._add_up(); g.boosts(); had = p.rate_factor(0); g.skip += 86400.0; g.advance(g.now()); ok(p.level("dog") > 3 and p.rate_factor(0) == had, "nothing changes in the middle of the time away"); p.look(); ok(p.rate_factor(0) > had, "but after it")
	var g2 := fresh(); begin(g2); g2.yard_high = 6; pass_(g2, 2.0); var p2 := pets(g2); p2.have.dog = 0.0; for i in 3600: g2.skip += 1.0; g2.advance(g2.now())
	ok(absf(p2.have.dog - 60.0) < 0.3, "however the time is sliced: %s" % p2.have.dog)


func _measure() -> void:
	var g := fresh(); var p := pets(g); for q: Dictionary in Pets.all: p.have[q.id] = 0.0
	p._add_up(); var a := p.rate_factor(0); print("all at level 1: ", p.sum()); for q: Dictionary in Pets.all: p.have[q.id] = Pets.most()
	p._add_up(); print("all at level 10: ", p.sum(), ", days for one without quests: %.1f, for all: %.0f" % [Pets.most() / 1440.0, 12 * Pets.most() / 1440.0]); ok(a > 1.2 and p.rate_factor(0) <= 1.60 and p.rate_factor(0) > 1.5, "all of them together: %s, then %s" % [a, p.rate_factor(0)]); ok(p.shift_factor() <= 1.15 and p.click_factor() <= 1.15, "quests and clicks"); ok(range(3).all(func(b: int) -> bool: return p.raid_points(b) == 0), "nothing for raids, so the guilds see no change")


func _saves() -> void:
	var g := fresh(); begin(g); g.yard_high = 11; g.clicks = 2500; pass_(g, 2.0); var p := pets(g); p.take("hen"); p.have.hen = 777.0; p.fresh.erase("dog"); p.news.clear(); g.save(); g = make(); p = pets(g); ok(p.with == "hen" and is_equal_approx(p.have.hen, 777.0) and p.have.size() == 3 and p.fresh.size() == 2 and near(p.rate_factor(0), 1.06 + 0.006), "saved and loaded: %s" % [p.to_dict()]); pass_(g, 3.0); ok(p.news.is_empty(), "nothing is new after loading")
	# from before there were pets
	for i in 26: g.road.append({n = i, star = 1, cash = 1.0, bags = 0, at = g.now()})
	g.shifts_worked = 400; g.save(); var d := read(); d.play.erase("pets"); write(d); g = make(); p = pets(g); ok(p.have.is_empty(), "an old save has none yet"); pass_(g, 2.0); ok(p.have.size() >= 7 and p.has("fox") and p.has("wolf") and p.with == "dog" and p.news.size() == 1 and p.news[0][0] == "You have %d pets" % p.have.size(), "gets what it has earned, with one note: %s %s" % [p.have.keys(), p.news]); g.save(); g = make(); pass_(g, 2.0); ok(pets(g).news.all(func(x: Array) -> bool: return x.size() > 2), "once")        # the third word is for the expeditions
	# damaged
	for x: Variant in [[], "x", 5, {have = []}, {have = {dog = "x", unicorn = 5, cat = -4.0, hen = 1e300, owl = null}, fresh = [1, "cat", "unicorn"], with = "unicorn"}, {have = {dog = 5}, with = 7, fresh = "x"}]:
		d.play.pets = x; write(d); g = make(); p = pets(g); pass_(g, 2.0); ok(p.have.size() >= 7 and not p.have.has("unicorn") and p.have.values().all(func(v: float) -> bool: return v >= 0.0 and v <= Pets.most()) and p.have.has(p.with) and p.rate_factor(0) < 1.6, "damaged: %s" % [x])
	g.reset(); ok(pets(g).have.is_empty() and near(pets(g).rate_factor(0), 1.0), "a new character begins again")
