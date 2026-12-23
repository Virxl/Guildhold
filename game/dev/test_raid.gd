extends SceneTree
## godot --headless --path . --script res://dev/test_raid.gd     The raids: what they need, training, stars, what they pay, the three classes, and the save file.
const P := "user://test_raid.json"
var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func near(a: float, b: float) -> bool: return absf(a - b) <= 1e-6 * maxf(1.0, absf(b))
func wipe() -> void: for f in DirAccess.get_files_at("user://"): if f.begins_with("test_raid"): DirAccess.remove_absolute("user://" + f)
func load_() -> Game: var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = P; g.start(); return g
func fresh(crew := 11) -> Game: wipe(); var g := load_(); g.crew = crew; g.made = true; of(g).rest_time = 0.0; return g
func of(g: Game) -> Raid: return g.feature("raid")
func fill(g: Game) -> void: var r := of(g); for b in 3: r.lv[b] += r.short(b)
func _init() -> void:
	# what the targets ask for: always more, and the stars fall between the targets ahead
	var g := fresh(); var r := of(g); var was := 0
	for t in 40:
		var sum := 0
		for b in 3: sum += r.need(t, b, 1); ok(r.need(t, b, 1) >= 1 and r.need(t, b, 2) > r.need(t, b, 1) and r.need(t, b, 3) > r.need(t, b, 2), "each star asks for more at %d" % t)
		ok(sum > was, "target %d asks for more than the one before" % t); was = sum
	for w: Dictionary in g.content.weeks: ok(Raid.LEAN.has(w.silhouette) and near(Raid.LEAN[w.silhouette].reduce(func(a: float, b: float) -> float: return a + b, 0.0), 3.0), "leanings of " + w.tower)
	# not before there are enough of you
	g = fresh(2); r = of(g); g.rules.bank = 1e9; ok(not r.open() and not r.train(0) and not r.ready() and r.start().is_empty(), "two people are not enough"); g.crew = 3; ok(r.open() and r.train(0), "three are")
	# training: what it costs is what it says, one by one or all at once
	g = fresh(); r = of(g); g.rules.bank = 1e12; var many := r.cost(1, 9); var sum := 0.0; var points := r.lv[1]
	for i in 3: sum += r.cost(1); r.train(1)
	ok(near(many, sum) and near(g.rules.bank, 1e12 - sum) and r.lv[1] == points + 9 and r.paid[1] == 3, "three purchases at once cost the same as three"); ok(not r.train(3) and not r.train(-1) and not r.train(0, 0) and not r.train(0, -2), "nothing else can be trained")
	g.rules.bank = 0.0; ok(r.buy_count(0) == Raid.PACK and not r.can_train(0), "no cash, no training"); g.rules.bank = r.cost(0, 3) + 0.01; ok(r.buy_count(0) == 3, "as many as you can pay for"); g.rules.bank = 1e30; var short_ := r.short(0); ok(r.buy_count(0) in range(short_, short_ + Raid.PACK) and r.train(0, r.buy_count(0)) and r.met(0) and r.have(0) <= r.need(0, 0) + Raid.PACK, "and no more than you need")
	# a raid: only when all three are full; it pays, gives a star and opens the next
	ok(not r.ready() and r.start().is_empty() and g.week_n == 0, "one is not enough"); fill(g); g.rules.lv[2] = 30; g.rules.best = 2; ok(r.ready() and r.share() == 1.0, "now it is ready"); var rate := g.rules.rate(); var bank := g.rules.bank; var pay := r.pay(0); g.made = false; ok(near(r.pay(0), Raid.PAY_FIRST * 60.0 * rate), "a few minutes of income"); g.made = true; pay = r.pay(0)
	var heard := []; r.done.connect(func(e: Dictionary) -> void: heard.append(e)); var e := r.start(); ok(e.n == 0 and e.star == 1 and near(e.cash, pay) and near(g.rules.bank, bank + pay) and g.week_n == 1 and r.stars == [1] and g.road.size() == 1 and g.unseen == 0 and heard.size() == 1, "the first raid"); ok(near(g.rules.rate(), rate * 1.08), "and 8% more for good"); ok(r.target() == 1 and not r.ready(), "on to the next")
	# bags
	bank = g.rules.bank; var got := 0.0
	for i in 15: got += r.grab(e)
	ok(e.bags == 10 and near(got, e.cash * 0.5) and near(g.rules.bank, bank + got), "ten bags, half as much again")
	# back for more stars
	r.choose(5); ok(r.target() == 1, "you cannot go where you have not been"); r.choose(0); ok(r.target() == 0 and r.star(0) == 2 and r.need(0, 0) == r.need(0, 0, 2), "back for the second star"); fill(g); e = r.start(); ok(e.star == 2 and r.stars == [2] and g.week_n == 1 and r.target() == 1, "won"); r.choose(0); fill(g); e = r.start(); ok(e.star == 3 and r.all_stars() == 3, "and the third"); r.choose(0); ok(r.target() == 1, "then there is nothing left to win")
	# the classes: a little better at one thing, and never the difference between winning and not
	for role in 3:
		g = fresh(); r = of(g); r.lv = [50, 50, 50]; g.made = false; var plain := [r.have(0), r.have(1), r.have(2)]; var p := r.pay(0); g.made = true; g.set_role(role)
		for b in 3: ok(r.have(b) == plain[b] + (floori(plain[b] * 0.1) if b == role else 0), "class %d, bar %d" % [role, b])
		ok(near(r.pay(0), p * (1.2 if role == Game.SAFE else 1.0)), "pay of class %d" % role)
	g.set_role(99); ok(g.me.role == 2, "only three"); var all := [0, 0, 0]; for m: Dictionary in g.members().slice(1): all[m.role] += 1
	ok(all.min() >= 3, "the gang has some of each: %s" % [all]); ok([0, 1, 2].all(func(i: int) -> bool: return range(3).any(func(k: int) -> bool: return int(g.content.company[k].role) == i)), "one of each among the first three")
	# moving the hideout keeps everything for the raids
	g = fresh(); r = of(g); r.lv = [9, 8, 7]; r.stars.assign([3, 1]); g.week_n = 2; g.rules.lv[3] = 5; g.rules.rate(); ok(g.prestige() and Array(r.lv) == [9, 8, 7] and Array(r.stars) == [3, 1] and g.rules.lv[3] == 0, "training and stars stay after a prestige")
	# the guild rests between two raids
	g = fresh(); r = of(g); r.rest_time = Raid.REST; fill(g); ok(r.rest() == 0.0 and not r.start().is_empty(), "nobody waits for the first"); r.choose(0); fill(g); ok(not r.ready() and r.start().is_empty() and r.rest() > 120.0, "never two within two minutes"); g.skip += Raid.REST; ok(r.rest() == 0.0 and r.ready(), "then it goes on")
	# every star asks for enough more than the one before it, in the order they are won
	var all_ := []
	for i in 40: for s in 3: all_.append(Raid.need_at(i + Raid.STAR_AHEAD[s]))
	all_.sort()
	for i in range(1, 100): ok(all_[i] - all_[i - 1] >= 2.0, "star %d is %.1f points on" % [i + 1, all_[i] - all_[i - 1]])
	# full victory
	g = fresh(); r = of(g); g.rules.rank = 4; r.lv.assign([500, 500, 500]); var e_ := r.start(); ok(e_.star == 3 and Array(r.stars) == [3] and g.rules.tools == 3, "a raid wins every star you are strong enough for")
	# all the way round, twice and a half, with every star in between
	g = fresh(); r = of(g); g.rules.lv[4] = 10; g.rules.best = 4
	for i in 30: fill(g); ok(not r.start().is_empty(), "raid %d" % i); if i % 3 == 0: r.choose(i / 2); fill(g); r.start()
	ok(g.week_n >= 25 and is_finite(g.rules.rate()) and g.week_info(r.target()).has("tower"), "it goes on after the twelfth: %d" % g.week_n)
	# the save file
	r.choose(3); g.rules.bank = 5.0; ok(g.save(), "saved"); var h := load_(); var q := of(h); ok(q.lv == r.lv and q.stars == r.stars and q.aim == r.aim and h.week_n == g.week_n and h.road.size() == g.road.size() and h.unseen == g.unseen and near(h.rules.rate(), g.rules.rate()), "and loaded")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(P))
	for junk: Variant in [null, 3, "x", [], {}, {lv = "a", stars = 5, aim = {}}, {lv = [-5, 1e30, "x", 7], stars = [9, -3, null, "b", 1.5], aim = 1e12}, {lv = [NAN], stars = [], aim = -99}]:
		var x := d.duplicate(true); x.play.raid = junk; var f := FileAccess.open(P, FileAccess.WRITE); f.store_string(JSON.stringify(x)); f.close(); h = load_(); q = of(h); ok(h.loaded and q.lv.size() == 3 and q.lv.all(func(v: int) -> bool: return v >= 0 and v <= Raid.MOST) and q.stars.size() == h.week_n and q.stars.all(func(v: int) -> bool: return v in [1, 2, 3]) and q.target() >= 0 and is_finite(q.cost(0)) and q.share() >= 0.0, "damaged: %s" % [junk])
	h.begin({name = "Wren", company = "", role = 1, skin = 0, hair = 0, tint = 0, hat = 0, beard = 0, cloak = 0, flame = 0}); ok(of(h).lv == [0, 0, 0] and of(h).stars.is_empty() and h.week_n == 0 and h.me.role == 1, "a new character starts with nothing")
	wipe(); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
