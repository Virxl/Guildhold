extends SceneTree
## godot --headless --path . --script res://dev/test_trips.gd     The expeditions: when they open, who goes, what they bring, time away, a clock that is put forward and back, old and damaged saves, and how much it is in a day.
var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
const PATH := "user://test_trips.json"
const HOUR := 3600.0
func make() -> Game: var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = PATH; g.start(); return g
func fresh() -> Game:
	for f in [PATH, PATH + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var g := make(); g.made = true; return g
func t(g: Game) -> Trips: var f: Trips = g.feature("trips"); f.rng.seed = 3; return f
func pass_(g: Game, s: float) -> void: g.skip += s; g.advance(g.now())
func beat(g: Game, k: int) -> void: g.road.append({n = k, star = 1, cash = 1.0, bags = 0, at = g.now(), first = true, part = 1.0, drops = [], roll = 1}); g.week_n = maxi(g.week_n, k + 1)
func own(g: Game, l: Array) -> void: for p: String in l: (g.feature("pets") as Pets).have[p] = 0.0; if (g.feature("pets") as Pets).with == "": (g.feature("pets") as Pets).with = p
## Somebody some weeks in.
func later() -> Game:
	var g := fresh(); for k in 20: g.rules.lv[k] = 5
	g.rules.best = 19; g.yard_high = 19; for k in 9: beat(g, k)
	own(g, Pets.all.map(func(p: Dictionary) -> String: return p.id)); g.boosts(); g.rules.rate(); pass_(g, 1.0); return g
func read() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string(PATH))
func write(d: Dictionary) -> void: for p: String in [PATH, PATH + ".bak"]: var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(JSON.stringify(d, "", true, true)); f.close()


func _init() -> void:
	_words(); _opens(); _goes(); _brings(); _finds(); _clock(); _saves(); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)


func _words() -> void:
	var good := {}; ok(Trips.places.size() == 6 and Trips.times.size() == 4, "six places and four times")
	for p: Dictionary in Trips.places:
		ok(Armory.mats.has(p.mat) and p.good.size() == 3 and p.lair < Lair.PLACES.size(), p.id + " is complete"); for x: String in p.good: ok(not Pets.pet(x).is_empty(), x + " is a pet"); good[x] = true
	ok(good.size() == Pets.all.size(), "every pet is good somewhere"); ok(Trips.places.map(func(p: Dictionary) -> String: return p.mat).all(func(m: String) -> bool: return Trips.places.filter(func(q: Dictionary) -> bool: return q.mat == m).size() == 1), "every place has its own material")


func _opens() -> void:
	var g := fresh(); var f := t(g); ok(not f.open() and not f.mark("goals"), "closed at first"); own(g, ["dog"]); ok(not f.open(), "a pet alone does not open it"); beat(g, 0); ok(f.open(), "the first raid and a pet do")
	pass_(g, 2.0); var news: Array = (g.feature("pets") as Pets).news.filter(func(q: Array) -> bool: return q.size() > 2); ok(news.size() == 1 and news[0][0] == Trips.ui.opened, "one note says so: %s" % [news]); ok(f.mark("goals"), "with a mark until it is looked at"); f.known.seen = true; ok(not f.mark("goals"), "and then none")
	ok(f.slot_open(0) and not f.slot_open(1) and not f.slot_open(2), "one expedition at first"); ok(Trips.places.filter(f.place_open).size() == 1, "and one place"); beat(g, 0); ok(f.bosses() == 1, "the same boss counts once")
	for k in [1, 2, 3]: beat(g, k)
	ok(f.slot_open(1) and not f.slot_open(2), "the second with four bosses"); for k in range(4, 8): beat(g, k)
	ok(f.slot_open(2), "the third with eight"); g.yard_high = 19; ok(Trips.places.all(f.place_open), "and in the end every place")


func _goes() -> void:
	var g := fresh(); var f := t(g); beat(g, 0); own(g, ["dog"]); f.known = {open = true}; ok(f.team(Trips.place("camp")) == ["dog"], "with one pet it goes itself"); own(g, ["cat", "hen"]); ok(f.team(Trips.place("camp")) == ["hen", "cat"], "with others the one that walks with you stays: %s" % [f.team(Trips.place("camp"))])
	var gold := g.rules.life; var was := (g.feature("pets") as Pets).rate_factor(0)
	for q: Array in [[1, "camp", 1, ["hen"]], [0, "cave", 1, ["hen"]], [0, "nowhere", 1, ["hen"]], [0, "camp", 7, ["hen"]], [0, "camp", -1, ["hen"]], [0, "camp", 1, []], [0, "camp", 1, ["dragon"]], [5, "camp", 1, ["hen"]]]: ok(not f.send(q[0], q[1], q[2], q[3]), "not possible: %s" % [q])
	ok(f.send(0, "camp", 1, ["hen", "cat"]) and f.away("hen") and not f.away("dog") and f.free_slot() == -1, "off they go"); ok(not f.send(0, "camp", 1, ["dog"]), "one at a time"); ok(is_equal_approx((g.feature("pets") as Pets).rate_factor(0), was), "their bonus stays")
	pass_(g, HOUR); ok(absf(f.out[0].left - HOUR) < 2.0 and f.collect(0).is_empty(), "half way %.0f" % f.out[0].left); pass_(g, HOUR + 1.0); ok(f.ready(0) and f.mark("goals") and not f.away("hen") and f.home().size() == 3, "back again, with a mark"); pass_(g, 40 * 86400.0); ok(f.ready(0), "and it waits as long as you like")
	var pay := f.pay(f.out[0]); var arm: Armory = g.feature("armory"); var had := arm.count("leather"); gold = g.rules.life; var got := f.collect(0); ok(got.n == pay.n and arm.count("leather") - had >= pay.n and is_equal_approx(g.rules.life - gold, pay.gold), "it brings what it said %s" % [got])
	ok(f.collect(0).is_empty(), "once"); ok(f.can_again(0) and f.again(0) and f.out[0].pets == ["hen", "cat"] and f.out[0].time == 1, "the same again"); g.let_go()


func _brings() -> void:
	var g := later(); var f := t(g)
	for p: Dictionary in Trips.places:
		var all := []; for k in 4: all.append(f.many(p, k, p.good)); ok(f.many(p, k, p.good) >= f.many(p, k, [p.good[0]]) and f.gold(p, k, p.good) > f.gold(p, k, ["hen"]) * 1.2, p.id + ": good pets bring more")
		ok(all[0] >= 1 and all[1] > all[0] and all[2] > all[1] and all[3] > all[2], "%s: longer brings more %s" % [p.id, all])
	ok(f.many(Trips.place("camp"), 3, ["dog", "hen", "boar"]) > f.many(Trips.place("camp"), 3, ["cat"]), "one can see it in whole numbers"); var a := f.gold(Trips.place("camp"), 3, ["dog"]) / g.rules.rate() / 60.0; ok(a < 20.0, "8 hours bring %.1f minutes of income" % a); g.let_go()


func _finds() -> void:
	var g := later(); var f := t(g); var maps := 0; var tries := 0
	while not f.maps.has("camp") and tries < 50: tries += 1; f.send(0, "camp", 3, ["dog"]); pass_(g, 8 * HOUR + 1.0); f.collect(0)
	ok(tries <= 9, "the map comes at the latest after 72 hours there, here after %d times 8" % tries); var x := f.many(Trips.place("camp"), 3, ["dog"]); f.maps.erase("camp"); ok(x > f.many(Trips.place("camp"), 3, ["dog"]), "and then it brings more"); f.maps.camp = true
	var r := f.rare(Trips.place("camp")); ok(r.id == "chest" and r.gold > f.gold(Trips.place("camp"), 3, ["dog"]), "then it is a chest of gold %s" % r); f.out[0] = {place = "camp", time = 3, pets = ["dog"], left = 0.0, gold = 0.0, seed = 1}; f.dry.camp = float(Trips.data.sure); var life := g.rules.life; var got := f.collect(0); ok(got.rare.id == "chest" and is_equal_approx(g.rules.life - life, got.gold + got.rare.gold), "which is paid"); maps = 0
	for i in 100: f.send(0, "river", 3, ["cat"]); pass_(g, 8 * HOUR + 1.0); maps += int(f.collect(0).has("rare"))
	ok(maps >= 15 and maps <= 40, "a rare find every few times: %d of 100" % maps); g.let_go()


func _clock() -> void:
	var g := later(); var f := t(g); f.send(0, "camp", 3, ["dog"]); pass_(g, 8 * HOUR); ok(f.ready(0), "forward by eight hours"); f.collect(0)
	f.send(0, "camp", 3, ["dog"]); pass_(g, -8 * HOUR); ok(not f.ready(0), "back again"); pass_(g, 7.9 * HOUR); ok(f.out[0].left > 7.8 * HOUR, "the same hours do not count twice, left %.1f h" % (f.out[0].left / HOUR)); pass_(g, 8.2 * HOUR); ok(f.ready(0), "new ones do"); f.collect(0)
	# ten times to and fro
	var many := 0; for i in 10:
		f.send(0, "camp", 3, ["dog"]); pass_(g, 8 * HOUR); if f.ready(0): f.collect(0); many += 1
		pass_(g, -8 * HOUR)
	ok(many <= 1, "to and fro ten times brings %d" % many)
	# also over a save
	g = later(); f = t(g); f.send(0, "camp", 3, ["dog"]); pass_(g, 8 * HOUR); f.collect(0); f.send(0, "camp", 3, ["dog"]); g.skip -= 8 * HOUR; g.advance(g.now()); g.save(); var s := g.skip; g.let_go(); g = make(); g.skip = s; f = t(g); pass_(g, 7 * HOUR); ok(f.out[0].left > 7.9 * HOUR, "nor after a restart, left %.1f h" % (f.out[0].left / HOUR))
	# a clock that was wrong by years, once
	g = later(); f = t(g); f.send(0, "camp", 3, ["dog"]); pass_(g, 9 * 365 * 86400.0); ok(f.ready(0), "years ahead"); f.collect(0); pass_(g, -9 * 365 * 86400.0); f.send(0, "camp", 1, ["dog"]); pass_(g, 10.1 * HOUR); ok(f.ready(0), "costs eight hours and not nine years")
	# two that overlap, sliced differently, end the same
	var ends := []; for step: float in [60.0, 1800.0, 6.0 * HOUR]:
		g = later(); f = t(g); f.send(0, "camp", 2, ["dog"]); f.send(1, "cave", 3, ["cat"]); var x := 0.0; while x < 6 * HOUR: pass_(g, step); x += step
		ends.append([f.ready(0), roundi(f.out[1].left / 60.0)]); ok(f.used.size() < 5, "few stretches to remember %d" % f.used.size())
	ok(ends[0] == ends[1] and ends[1] == ends[2], "however the time is sliced %s" % [ends])
	for i in 200: f.collect(1); f.send(1, "cave", 0, ["cat"]); pass_(g, 5000.0)
	ok(f.used.size() <= Trips.KEEP, "and it does not grow without end"); g.let_go()


func _saves() -> void:
	var g := later(); var f := t(g); f.send(0, "camp", 3, ["dog", "hen"]); f.send(2, "river", 0, ["cat"]); f.maps.cave = true; f.time = 2; pass_(g, HOUR); g.save(); g = make(); f = t(g); ok(f.away("dog") and not f.away("cat") and f.ready(2) and absf(f.out[0].left - 7 * HOUR) < 5.0 and f.maps.has("cave") and f.time == 2 and f.last[2].place == "river", "a save keeps it"); ok(f.open(), "and it is open")
	var d := read(); d.play.erase("trips"); write(d); g = make(); f = t(g); ok(f.out == [{}, {}, {}] and f.open(), "a save from before there were expeditions")
	for x: Variant in [{}, [], 7, "x", {out = 3, last = "x", used = {}, maps = 4, time = "x"}, {out = [1, {place = "moon", pets = ["dog"]}, {place = "camp", time = 99, pets = ["dog", "dog", "unicorn", 4], left = -5, gold = "x"}, {}, {}], used = [[5, 1], [1, "x"], 3], time = 77, dry = {camp = 1e300}}, {out = [{place = "camp", time = 0, pets = ["dog"], left = 1e12}, {place = "cave", time = 0, pets = ["dog"], left = 3}]}]:
		d.play.trips = x; write(d); g = make(); f = t(g); pass_(g, 2.0); ok(f.out.size() == 3 and f.time >= 0 and f.time < 4 and f.out.all(func(q: Dictionary) -> bool: return q.is_empty() or (q.left >= 0.0 and q.left <= 28800.0 and not q.pets.is_empty())), "damaged data is no trouble: %s" % [x]); ok(f.out.filter(func(q: Dictionary) -> bool: return not q.is_empty() and q.left > 0.0 and "dog" in q.pets).size() <= 1, "and no pet is in two places"); f.collect(0); f.collect(2)
	g.reset(); ok((g.feature("trips") as Trips).out == [{}, {}, {}], "a new character begins again"); g.let_go()
