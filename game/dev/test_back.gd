extends SceneTree
## The page after being away and the statistics, without a window: what is counted, what an old or damaged save gets, what the clan did meanwhile, and where the buttons lead.
var bad := 0; var n := 0
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
func fresh() -> Game: var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = "user://test_back.json"; g.start(); g.made = true; g.met.append("grown"); g.feature("events").next = 1e9; return g
func st(g: Game) -> Stats: return g.feature("stats")
func row(g: Game, id: String) -> String:
	for q: Array in st(g).groups(): for r: Array in q[1]: if r[0] == id: return r[1]
	return ""
func wipe() -> void: for e in ["", ".bak", ".tmp"]: if FileAccess.file_exists("user://test_back.json" + e): DirAccess.remove_absolute("user://test_back.json" + e)


func _init() -> void:
	wipe(); print("at counts"); counts(); print("at old"); old(); print("at clan"); clan(); print("at ways"); ways(); wipe(); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)


func counts() -> void:
	var g := fresh(); var s := st(g); ok(row(g, "clicks") == "" and row(g, "wins") == "" and row(g, "hits") == "" and s.boss_rows().is_empty(), "nothing is shown that is nothing"); for q: Array in s.groups(): ok(not q[1].is_empty(), "no empty group: " + q[0])
	for q: String in Stats.data.rows: ok(str(Stats.data.rows[q]).length() < 28, "short enough: " + q)
	var life := g.rules.life; for i in 30: g.strike()
	ok(row(g, "clicks") == "30" and absf(s.n.from_clicks - g.rules.life + life) < 0.01, "clicks and their gold: %s" % s.n.from_clicks); s.n.lucky = 0.0; s.clicked(5.0, true); ok(s.n.lucky == 1.0, "lucky ones")
	g.rules.bank = 1e6; g.buy(0, 5); g.buy(1, 1); ok(s.n.bought == 6.0, "upgrades: %s" % s.n.bought); g.rules.charges = 2.0; life = g.rules.life; var got := g.take_shifts(); ok(got.count == 2 and absf(s.n.from_quests - got.supplies) < 0.01 and row(g, "quests") == "2", "quests")
	s.look(); var had: float = s.n.mats; var a: Armory = g.feature("armory"); a.give("iron", 7); s.look(); ok(s.n.mats == had + 7.0, "materials found"); a.have.iron -= 4; s.look(); ok(s.n.mats == had + 7.0, "spending them takes nothing away"); a.give("iron", 2); s.look(); ok(s.n.mats == had + 9.0, "and later ones count")
	s.passed(30.0, true); s.passed(30.0, false); ok(s.n.played == 30.0, "only time that was played: %s" % s.n.played); s.passed(5000.0, true); ok(s.n.played == 30.0, "and not a night away")
	for i in 3: s.hit(1, {damage = 10.0 * (i + 1), critical = i == 2})
	ok(s.boss_rows().size() == 1 and s.boss_rows()[0].best == 30.0 and s.boss_rows()[0].all == 60.0 and s.n.critical == 1.0 and row(g, "hits") == "3", "attacks, by boss: %s" % [s.boss_rows()]); s.buy = "max"
	ok(not s.late("played"), "a new character is counted from the start"); g.save(); var b := fresh(); ok(st(b).n.hash() == s.n.hash() and st(b).boss_rows() == s.boss_rows() and st(b).buy == "max" and st(b).since == 0.0, "all of it is kept"); g.let_go(); b.let_go(); wipe()


func old() -> void:
	var g := fresh(); g.clicks = 500; g.rules.life = 5e6; (g.feature("armory") as Armory).give("iron", 20); g.road.append({n = 1, star = 1, cash = 1000.0, bags = 2, at = g.now(), first = true, part = 0.4, drops = []}); var d: Dictionary = JSON.parse_string(JSON.stringify(g.state())); d.play.erase("stats"); var f := FileAccess.open(g.path, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close(); g.let_go()
	g = fresh(); var s := st(g); ok(s.since > 0.0 and s.late("played") and not s.late("clicks"), "an old save says from when on is counted"); ok(row(g, "clicks") == "500" and row(g, "wins") == "1" and row(g, "part") == "40%" and row(g, "from_raids") == "1,100", "what it knew is there: %s" % row(g, "from_raids")); ok(s.n.mats == 20.0, "and the materials it has"); ok(s.boss_rows().size() == 1 and s.boss_rows()[0].best == 0.0, "a boss without known damage")
	var was := s.since; g.save(); g.let_go(); g = fresh(); s = st(g); ok(absf(s.since - was) < 1.0, "the day stays the same")
	for x: Variant in [{}, {n = 5, bosses = [], since = "x", seen = 3, buy = 7}, {n = {played = -5, mats = "a"}, bosses = {"99": {}, "1": 4, "2": {hits = -1, best = INF}}, seen = {id = 4}, buy = "no"}, {seen = {id = "a", stage = "fight"}}]: s.from_dict(x); ok(s.n.size() == Stats.COUNTS.size() and s.n.values().all(func(v: float) -> bool: return is_finite(v) and v >= 0.0) and s.buy == "next", "damaged data"); s.groups(); s.boss_rows(); s.news(); s.ways()
	g.let_go(); wipe()


func clan() -> void:
	var g := fresh(); var s := st(g); g.rules.lv[0] = 30; g.rules.lv[1] = 20; g.rules.best = 1; g.boosts(); ok(s.news().is_empty(), "no clan, no news"); var gl: Guild = g.feature("guild"); gl.create("Iron Wolves", 1, 1); var c := gl.state(); var raid: Raid = g.feature("raid"); raid.lv.assign([20, 20, 20]); raid.start(0)
	for b in 3: c._bring(gl.link.me, b, 999, g.now())
	ok(raid.phase() == "fight", "a fight is on"); c.raid.hp = c.raid.most * 0.8; s.look(); ok(s.seen.stage == "fight" and absf(s.seen.share - 0.2) < 0.01, "how it stood"); g.save(); g.let_go()
	g = fresh(); s = st(g); gl = g.feature("guild"); c = gl.state(); raid = g.feature("raid"); g.skip += 7200.0; c.raid.hp = c.raid.most * 0.5; var rep := g.visit(); ok(rep.hours > 1.9 and absf(s.then.share - 0.2) < 0.01, "it is remembered over the time away: %s" % [s.then]); ok(s.n.from_away > 0.0 and absf(s.n.from_away - rep.supplies) <= rep.supplies * 0.01 + 1.0, "the gold of that time: %s, %s" % [s.n.from_away, rep.supplies])
	c._add("p1", {name = "Clara", role = 1}, gl.now()); c._add("p2", {name = "Mateo", role = 1}, gl.now()); c._note("", "goal", 0, 1, gl.now()); s.passed(2.5, true); var news := s.news(); var all := str(news); ok(all.contains("80% → 50%"), "the health then and now: " + all); ok(all.contains("joined") and all.contains("Clara"), "who is new"); ok(all.contains("1 guild task"), "tasks: " + all); ok(news.size() <= 4, "never more than four")
	c.raid = {}; c.last_raid = {n = 0, at = gl.now(), gave = {}}; ok(str(s.news()).contains("beat the"), "or that the boss is beaten: %s" % [s.news()]); s.then.id = "other"; ok(not str(s.news()).contains("joined"), "another clan than before: nothing is claimed"); g.let_go(); wipe()


func ways() -> void:
	var g := fresh(); var s := st(g); g.rules.bank = 0.0; ok(s.ways().is_empty(), "nothing to do yet"); g.rules.lv[0] = 30; g.rules.lv[1] = 20; g.rules.best = 1; g.boosts(); g.rules.bank = 1e7; ok(s.ways().size() == 1 and str(s.ways()[0][0]).begins_with("s"), "an upgrade: %s" % [s.ways()])
	var gl: Guild = g.feature("guild"); gl.create("Iron Wolves", 1, 1); var raid: Raid = g.feature("raid"); ok(s.ways()[0][0] == "raid", "a raid can be started"); raid.start(0); for b in 3: gl.state()._bring(gl.link.me, b, 999, g.now())
	gl.state().chest.n = 9; g.rules.life = Rules.RANK_GOLD[0] * 2.0; var w := s.ways(); ok(w.size() == 3 and w[0][0] == "raid" and w[1][0] == "company" and w[2][0] == "rebuild", "attacks, the chest, the next rank, and no more than three: %s" % [w]); ok(gl.waits_for_you() >= gl.chests() and gl.chests() > 0, "the icon counts the chests"); g.rules.charges = 2.0; ok(AwayPage.rewards(g).size() >= 1, "quests are rewards"); g.let_go()
