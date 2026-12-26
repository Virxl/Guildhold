extends SceneTree
## Raids and the hall from one player's side, saves, and what an old save brings along.
var bad := 0; var n := 0
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
func fresh() -> Game: var g := Game.new(data); g.path = "user://test_raid.json"; g.reset(); g.made = true; g.me.name = "Wren"; g.me.role = 0; return g
func again(g: Game) -> Game: g.save(); var h := Game.new(data); h.path = g.path; h.start(); return h
func _init() -> void:
	seed(3); var g := fresh(); var raid: Raid = g.feature("raid"); var gl: Guild = g.feature("guild"); var hall: Hall = g.feature("hall"); var r := g.rules
	ok(not raid.open() and raid.phase() == "none" and not hall.open() and not gl.create("X", 0, 0), "nothing at the start"); g.met.append("grown"); r.lv[0] = 20; r.bank = 1e6; g.boosts(); ok(gl.open() and gl.create("Iron Wolves", 2, 1) and raid.phase() == "pick" and raid.target() == 0 and gl.state().members.size() == 1, "a guild of your own, with nobody else in it")
	ok(not raid.start(3) and raid.start(0) and raid.phase() == "prepare", "started"); var bank := r.bank; ok(raid.supply(0) and is_equal_approx(bank - r.bank, raid.num.supply_minutes * raid.num.supply_first * 60.0 * r.rate()) and raid.state().part(0) == 2, "your own class brings two"); ok(raid.supply_price(0) > raid.supply_price(1), "the next costs more")
	g.take_shifts(); r.charges = 3.0; var part := raid.share(); g.take_shifts(); r.bank = 1e9; ok(raid.share() > part, "quests bring supplies"); for b in 3: while raid.supply(b): pass
	ok(raid.phase() == "fight" and raid.hits() == 10 and raid.ready(), "the fight starts by itself"); var h := again(g); ok((h.feature("raid") as Raid).phase() == "fight" and (h.feature("raid") as Raid).hits() == 10 and h.feature("guild").link.me == gl.link.me, "and is saved")
	raid.lv.assign([6, 6, 6]); var tools := r.tools; var out := {}; var many := 0
	while raid.phase() == "fight" and many < 400: out = raid.attack(); many += 1; if not out.ok: g.skip += 600.0; g.visit()
	ok(out.has("entry") and g.road.size() == 1 and g.road[0].first and g.week_n == 1 and r.tools == tools + 1 and g.road[0].part == 1.0 and out.entry.cash > 0.0, "won after %d attacks" % many); ok(raid.hits() == raid.hits_most(), "the first win over a boss brings all attacks back"); ok(raid.phase() == "pick", "and the next can be picked")
	ok(raid.start(0), "the same boss again"); for b in 3: gl.state()._bring(gl.link.me, b, 9, g.now())
	raid.lv.assign([90, 90, 90]); ok(raid.attack().won and g.road.size() == 2 and not g.road[1].first and r.tools == tools + 1 and g.week_n == 1, "the trophy comes once")
	ok(raid.next_start() > 0.0 and not raid.due() and not raid.start(0), "one raid a week"); g.skip += 7 * 86400.0; g.visit(); ok(raid.due(), "the next week has one too"); var s_: GuildState = raid.state(); s_._add("twin", {name = gl.me().name, role = 1, look = {}}, g.now()); raid.start(0); for b in 3: s_._bring("twin", b, 99, g.now())
	s_.raid.hp = 1000.0; s_.raid.most = 1000.0; s_.raid.damage = {"twin": 750.0}; s_.raid.hits = {"twin": 1}; s_.raid.hp = 1.0; g.skip += 600.0; g.visit(); var twin := raid.attack()
	ok(twin.get("won", false) and twin.entry.part < 0.5, "a member with your name keeps their own damage: %s" % twin.entry.get("part", -1)); s_.act("twin", "leave", {}, g.now())
	# training
	r.bank = 1e4; raid.lv.assign([0, 0, 0]); var had := raid.have(0); ok(raid.train(0) and raid.have(0) > had and raid.buy_count(0) >= 5, "trained"); r.bank = 1e30; ok(raid.have(0, raid.buy_count(0)) >= had + raid.to_bonus(0) - 5 and raid.buy_count(0) <= 5, "one press goes to the next bonus")
	var odd := []; for l in range(0, 90, 3):
		raid.lv[0] = l; var goal := raid.have(0) + raid.to_bonus(0); var n_ := raid.buy_count(0); if raid.have(0, n_) < goal or (n_ > Raid.PACK and raid.have(0, n_ - Raid.PACK) >= goal): odd.append(l)
	ok(odd.is_empty(), "and never buys more than that takes: %s" % [odd]); raid.lv[0] = 3
	# the hall
	r.bank = 1e12; var rate := r.rate(); var by := gl.state().level_factor(); ok(hall.pay(0) and hall.level(0) == 1 and is_equal_approx(r.rate(), rate * 1.1 * gl.state().level_factor() / by) and hall.fresh() == [0], "a level by yourself"); h = again(g); ok(h.feature("hall").level(0) == 1 and is_equal_approx(h.rules.rate(), r.rate()) and is_equal_approx(h.feature("hall").heat[0], hall.heat[0]), "saved")
	# prestige keeps the guild
	r.life = Rules.RANK_GOLD[0]; ok(g.can_prestige() and g.prestige() and hall.level(0) == 1 and not g.can_prestige() and g.prestige_share() < 0.01, "prestige"); r.life = 1e30; ok(g.prestige_gain().rank == 8 and g.prestige() and not g.can_prestige() and g.prestige_need() < 0.0, "all ranks")
	# sense: what the game says and counts fits how things stand
	var a_ := fresh(); var al: Guild = a_.feature("guild"); var ar: Raid = a_.feature("raid"); var ag: Goals = a_.feature("goals"); a_.met.append("grown"); a_.rules.lv[0] = 20; a_.boosts(); al.create("One", 0, 0)
	a_.met.append_array(["stone", "pick", "pick5", "cart", "saw", "shift", "guild", "bakery", "many", "collect"]); ok(a_.goal_now().get("id") == "raid" and a_.goal_help(a_.goal_now()).contains("Goblin Chief"), "the leader starts the raid"); al.state().members["boss"] = al.state().members[al.link.me].duplicate(true); al.state().members[al.link.me].rank = GuildState.MEMBER; ok(a_.goal_now().id in ["aim", "buy"] and a_.goal_card(a_.goal_now()) != "", "a member is not told to, and has something else to do: %s" % a_.goal_now().id)
	al.state().members[al.link.me].rank = GuildState.LEADER; ar.start(0); al.state().raid.n = 1; ok(a_.goal_now().id == "supply", "supplies"); a_.met.append_array(["supply", "train"]); al.state().raid.stage = GuildState.FIGHT; ok(a_.goal_title(a_.goal_now()) == "Beat the Cave Spider", "the boss there is: " + a_.goal_title(a_.goal_now()))
	al._tell(); al.state().goals[0] = {kind = "goal", need = 2, by = {}, done = 0.0, at = al.now(), bonus = "income"}; al._tell(); ag.had.clicks = 18000.0; ag.top.clicks = 18000.0; al._tell(); var steps := ag.passed_steps(ag.track("clicks"), 18000.0); ag.had.jobs = 1.0; ok(GuildState.total(al.state().goals[0].by) == mini(2, steps) and steps > 2, "goals are counted, not what they were for: %s of %d steps" % [al.state().goals[0], steps])
	al.state().goals[0] = {kind = "goal", need = 2, by = {}, done = 0.0, at = al.now(), bonus = "income"}; al._tell(); ok(GuildState.total(al.state().goals[0].by) == 1, "one goal is one: %s" % al.state().goals[0])
	a_.rules.lv[0] = 30; a_.rules.bank = 0.0; a_.boosts(); al._measure(); ok(al._pace.upgrade >= 1 and al._pace.upgrade <= 40, "what you can buy in 45 minutes: %d" % al._pace.upgrade); a_.last_touch = a_.last_seen - 1000.0; ok(al.profile().idle, "a game left open is not play")
	al.waiting.append({kind = "quest", minutes = 12.0, at = 0.0}); ag.look(); a_.rules.life = Rules.RANK_GOLD[0]; var was_ := a_.rules.life; ok(a_.prestige() and al.waiting.is_empty() and a_.rules.life > was_, "a prestige pays what waits first"); ok(al.income() < al.best_income() and ar.gold(1.0) >= al.best_income() * 60.0, "small prices and rewards afterwards, but a raid is worth the same: %s %s %s %s" % [al.income(), al.best_income(), ar.gold(1.0), a_.rules.rate()])
	a_.path = "user://test_left.json"; a_.road = [{n = 0, star = 1, cash = 1.0, bags = 0, at = 0.0, first = true, part = 1.0, drops = []}]; al.act("leave"); ok(not al.has(), "the last one can leave"); a_.save(); var b_ := Game.new(data); b_.path = a_.path; b_.start(); ok(b_.road.size() == 1 and not b_.feature("guild").has(), "and no guild of your own comes back")
	# training never costs more than it did, and rises more slowly after a while
	for i in 80: ok(Raid._price(i) <= Raid.COST0 * pow(2.2, mini(i, 4)) * pow(4.6, maxi(0, i - 4)) * 1.000001 and Raid._price(i + 1) > Raid._price(i), "training %d" % i)
	# goals of the guild are paid when you collect them
	gl.collect(); gl.waiting.append({kind = "quest", minutes = 6.0, at = 0.0}); r.bank = 0.0; ok(is_equal_approx(gl.collect(), 360.0 * gl.income()) and r.bank > 0.0 and gl.waiting.is_empty(), "collected")
	for x: Variant in [{}, {"lv": 4}, {"guild": 5, "waiting": 3}, {"me": 4, "guild": {"id": "q", "members": {"z": {}}}}]: raid.from_dict(x); gl.from_dict(x); hall.from_dict(x); ok(gl.link.me != "" and not gl.has(), "damaged data")
	# saves from before 0.6
	for f in ["a", "b", "c", "d"]:
		var p := "E:/twelve-fires-tools/oldsave5/%s_old.json" % f; if not FileAccess.file_exists(p): continue
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(p)); var o := Game.new(data); o.path = "user://test_old.json"; DirAccess.copy_absolute(p, ProjectSettings.globalize_path("user://test_old.json")); o.start(); var oh: Hall = o.feature("hall"); var os: GuildState = o.feature("guild").state()
		ok(o.loaded and Array(o.rules.lv) == d.rules.lv.map(func(q: float) -> int: return int(q)) and o.rules.bank == d.rules.bank and o.rules.tools == int(d.rules.tools), "%s: businesses, gold and trophies as before" % f)
		if d.has("play") and d.play.has("hall") and d.play.hall.get("opened", false): for k in Hall.N: ok(oh.level(k) == int(d.play.hall.buildings[Hall.data.buildings[k].id].level), "%s: building %d" % [f, k])
		print("  %s: guild %s, level %d, renown %d, hall %s, bosses open %d, rate %s, trained %s" % [f, os.name if os else "-", os.level() if os else 0, os.renown if os else 0, os.lv if os else [], range(12).filter(func(q: int) -> bool: return os.unlocked(q)).size() if os else 0, Game.fmt(o.rules.rate()), o.feature("raid").lv])
		var o2 := again(o); ok(is_equal_approx(o2.rules.rate(), o.rules.rate()) and o2.feature("goals").income() == o.feature("goals").income(), "%s: the same when saved again" % f)
	for at: int in [0, 7, 40, 200, 3000]:        # the kept sums are what adding one after the other gives
		var q: Raid = Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))).feature("raid"); q.paid[1] = at; for pts: int in [300, 5, 1, 30, 3000]:
			var sum := 0.0; for w in ceili(pts / 5.0) * 5: sum = Rules._add(sum, Raid._price((at + w) / 3) / 3.0)
			ok(is_equal_approx(q.cost(1, pts), minf(sum, Rules.MAX_VALUE)), "%d points from %d: %s, %s" % [pts, at, q.cost(1, pts), sum])
	# every purchase is felt, nobody is weaker than before, and a save goes to 0.16 and back
	for x in range(20, 900, 7): ok(GuildState.gear_worth(x) >= x * pow(1.25, x / 25) * 0.999999 and GuildState.gear_worth(x) <= x * pow(1.25, x / 25.0) * 1.000001 and GuildState.gear_worth(x + 5) > GuildState.gear_worth(x) * 1.045, "strength %d" % x)
	raid.reset(); raid.lv.assign([40, 9, 0]); raid.paid.assign([31, 5, 0]); var kept: Dictionary = JSON.parse_string(JSON.stringify(raid.to_dict())); raid.reset(); raid.from_dict(kept); ok(Array(raid.paid) == [31, 5, 0] and Array(raid.lv) == [40, 9, 0], "kept"); ok(kept.paid[0] == 11.0 and kept.paid[1] == 2.0, "0.16 asks no less for the next"); kept.erase("points"); raid.from_dict(kept); ok(Array(raid.paid) == [33, 6, 0], "and back from it")
	raid.from_dict({"lv": [30, 0, 0], "paid": [10, 0, 0]}); ok(is_equal_approx(raid.cost(0), (Raid._price(10) * 3.0 + Raid._price(11) * 2.0) / 3.0), "points cost what they did")
	print("RESULT %d checks, %d failed" % [n, bad]); quit()
