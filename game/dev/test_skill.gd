extends SceneTree
## The special attacks of the classes and the weak spot: the clan counts them, nobody gets more than their attacks allow, and games and servers from before 0.18 go on as they were.
var bad := 0; var n := 0
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
func json(v: Variant) -> Variant: return JSON.parse_string(JSON.stringify(v, "", true, true))
var s: GuildState; var t := 1.0e6; const GEAR := [40, 60, 50]
func who(i: int, role: int) -> Dictionary: return {name = "Player %d" % i, role = role, look = {}, room = 0}
## A guild in the middle of a fight against boss b, with one member of each of these classes.
func fight(roles: Array, b := 1) -> void:
	s = GuildState.found("p0", who(0, roles[0]), "Iron Wolves", 3, 2, t); for i in range(1, roles.size()): s.act("p%d" % i, "join", who(i, roles[i]), t)
	s.renown = 100000; s.won["0"] = 1; s.act("p0", "start", {n = b}, t); for i in 3: s._bring("p0", i, 9999, t)
	s.raid.hp = 1e15; s.raid.most = 1e15; for x: String in s.members: s.members[x].extra = 20
func hit(p := "p0", how := "", gear: Array = GEAR) -> Dictionary:
	var a := {gear = gear}; if how != "": a.how = how
	var out: Dictionary = json(s.act(p, "hit", a, t)); if out.get("critical", false): out.damage *= 0.5        # without luck
	return out
func full(p := "p0") -> void: s.members[p].hits = 10.0; s.members[p].hits_at = t; s.members[p].extra = 20
func near(a: float, b: float) -> bool: return absf(a - b) <= maxf(a, b) * 1e-6


func _init() -> void: charging(); classes(); spots(); worth(); copies(); older(); game_(); says_(); print("RESULT %d checks, %d failed" % [n, bad]); quit()


func charging() -> void:
	fight([0]); var plain: float = hit().damage; ok(s.charge("p0") == 1 and not s.charged("p0"), "one attack, one mark"); var out := hit("p0", "skill"); ok(out.ok and out.how == "" and near(out.damage, plain) and s.charge("p0") == 2, "asked for too early it is a plain attack")
	for i in 3: hit()
	ok(s.charged("p0"), "five attacks charge it"); for i in 3: hit(); if i == 2: ok(s.charge("p0") == 5, "and no more than one is kept")
	var had := s.hits("p0", t); out = hit("p0", "skill"); ok(out.how == "skill" and near(out.damage, plain * 2.0) and s.charge("p0") == 0 and is_equal_approx(s.hits("p0", t), had - 1.0), "double damage, for one attack"); ok(hit("p0", "skill").how == "", "then it is used up")
	# somebody who asks for it every time gets one in six
	fight([0]); var got := 0; for i in 60: full(); got += int(hit("p0", "skill").how == "skill")
	ok(got == 10, "one in six at most: %d of 60" % got); s.members.p0.hits = 0.0; s.members.p0.hits_at = t; s.members.p0.extra = 0; s.members.p0.charge = 5; ok(hit("p0", "skill").get("why") == "no_hits" and s.charge("p0") == 5, "not without an attack, and it is kept")
	for x: Variant in [5, [], {}, null, "SKILL", "skill ", "spot"]: full(); s.raid.spot = {}; s.members.p0.charge = 5; ok(json(s.act("p0", "hit", {gear = GEAR, how = x}, t)).how == "", "nonsense is a plain attack: %s" % [x])
	full(); s.members.p0.charge = 5; var a := {gear = GEAR, how = "skill", rid = "abc"}; var one := s.act("p0", "hit", a, t); var hp: float = s.raid.hp; ok(json(s.act("p0", "hit", a, t)) == json(one) and s.raid.hp == hp, "sent twice it counts once")
	ok(s.log_.any(func(e: Dictionary) -> bool: return e.what == "skill" and e.who == "p0" and int(e.k) == 0), "the others see it"); s.members.p0.charge = 4; s.act("p0", "leave", {}, t)
	fight([0, 1]); for i in 5: hit("p1")
	s.act("p1", "leave", {}, t); s.act("p1", "join", who(1, 1), t); ok(s.charge("p1") == 0, "leaving and coming back charges nothing"); fight([0]); for i in 5: hit()
	s.act("p0", "profile", who(0, 1), t); ok(s.role_of("p0") == 0, "the class for this raid stays"); ok(near(hit("p0", "skill").damage, plain * 2.0), "and so does its attack")


func classes() -> void:
	fight([1]); s.members.p0.charge = 5; var gear: float = GEAR.reduce(func(x: float, g: int) -> float: return x + GuildState.gear_worth(g), 0.0); ok(near(hit("p0", "skill").damage, gear * float(GuildState.num.skill_mage)), "a Mage: all strengths alike, whatever the boss resists")
	fight([2, 0]); var usual: float = hit("p1").damage; s.members.p0.charge = 5; ok(near(hit("p0", "skill").damage, usual) and s.opened() == 5, "a Knight: a plain attack, and the next five do more"); ok(near(hit("p1").damage, usual * 1.2) and s.opened() == 4, "also those of the others")
	s.members.p1.charge = 5; ok(near(hit("p1", "skill").damage, usual * 2.4), "a Ranger too"); for i in 3: hit()
	ok(s.opened() == 0 and near(hit("p1").damage, usual), "then it is over"); for i in 9: full(); s.members.p0.charge = 5; hit("p0", "skill")
	ok(s.opened() == int(GuildState.num.open_most), "never more than %d waiting" % s.opened()); s.raid.hp = 1.0; ok(hit().won and s.raid.is_empty() and s.opened() == 0 and s.open_bonus() == 1.0, "nothing is left after the raid")


func spots() -> void:
	fight([0]); var plain: float = hit().damage; var seen := 0; var next := 0; var many := 1500
	for i in many:
		full(); s.members.p0.charge = 0; s.raid.spot = {}; var out := hit(); if not out.spot: continue
		seen += 1; ok(s.spot("p0"), "it is there") if seen < 4 else null; if seen < 4: var x := hit("p0", "spot"); next += int(x.how == "spot" and near(x.damage, plain * 1.5) and not x.spot); ok(hit("p0", "spot").how == "", "once")
	ok(absf(seen / float(many) - 0.12) < 0.03, "after about one attack in eight: %.3f" % (seen / float(many))); ok(next == 3, "half as much again")
	# asking for it all the time gives no more than what was shown
	fight([0]); var used := 0; var shown := 0; for i in 600: full(); var out := hit("p0", "spot"); used += int(out.how == "spot"); shown += int(out.spot)
	ok(used <= shown and used >= shown - 1, "every spot once: %d shown, %d used" % [shown, used]); full(); s.members.p0.hits = 1.0; s.members.p0.extra = 0; for i in 40: s.raid.hits.p0 = i; s.members.p0.hits = 1.0; ok(not s.act("p0", "hit", {gear = GEAR}, t).spot, "none without an attack left") if i % 10 == 0 else null


## What each class does with sixty attacks, against each kind of boss, compared with plain attacks.
func worth() -> void:
	var gain := [0.0, 0.0, 0.0]
	for role in 3:
		for b in 3:
			for own in [[50, 50, 50], [80, 50, 50], [50, 80, 50], [50, 50, 80]]:
				fight([role], b); var plain := s.damage(own); var sum := 0.0; for i in 60: full(); sum += hit("p0", "skill", own).damage
				gain[role] += (sum / plain / 60.0 - 1.0) / 12.0
	print("  special attacks add: Ranger %.1f%%, Mage %.1f%%, Knight %.1f%%" % gain.map(func(x: float) -> float: return x * 100.0))
	for x: float in gain: ok(x > 0.14 and x < 0.19, "about the same for every class: %s" % [gain])


## A copy sent to a player and the clan itself always say the same, so that what you see at once is what happened.
func copies() -> void:
	fight([0, 1, 2]); var c := GuildState.from_dict(json(s.to_dict())); var wrong := 0; ok(JSON.stringify(json(s.to_dict()), "", true) == JSON.stringify(json(c.to_dict()), "", true), "the same copy")
	for i in 200:
		for x: String in ["p0", "p1", "p2"]: for g: GuildState in [s, c]: g.members[x].extra = 20
		var p := "p%d" % (i % 3); var a := {gear = GEAR, rid = "r%d" % i, how = ["skill", "spot"][i % 2]}; wrong += int(json(s.act(p, "hit", a, t)) != json(c.act(p, "hit", a, t))); if i % 40 == 0: c = GuildState.from_dict(json(s.to_dict()))
	ok(wrong == 0 and near(s.raid.hp, c.raid.hp) and s.opened() == c.opened(), "both see the same: %d differ, %s %s, %s %s" % [wrong, s.raid.hp, c.raid.hp, s.opened(), c.opened()])
	for x: Variant in [-5, 1e300, "x", [], NAN]: var d: Dictionary = s.to_dict().duplicate(true); d.members.p0.charge = x; d.raid.open = x; d.raid.spot = x; c = GuildState.from_dict(d); ok(c != null and c.charge("p0") >= 0 and c.charge("p0") <= 5 and c.opened() >= 0 and c.opened() <= 20 and not c.spot("p0"), "damaged: %s" % [x])


func older() -> void:
	fight([0]); var d: Dictionary = json(s.to_dict()); d.members.p0.erase("charge"); d.raid.erase("open"); d.raid.erase("spot"); s = GuildState.from_dict(d); ok(s != null and s.charge("p0") == 0 and s.opened() == 0 and not s.spot("p0"), "a fight from 0.17"); var x := s.damage(GEAR); var same := true
	for i in 30: full(); var out := hit(); same = same and out.ok and near(out.damage, x)
	ok(same, "a game from 0.17 does what it did"); var on := OnlineGuild.new(); on.remote = true; ok(not on.can("skill"), "a server from 0.17"); on.knows = ["ranking", "skill"]; ok(on.can("skill"), "one of 0.18"); on.remote = false; ok(on.can("skill"), "a guild on this PC")
	ok("skill" in (load("res://server/clan_server.gd") as GDScript).get_script_constant_map().CAN, "the server says that it knows")


## What the Raid page and the card in town say.
func says_() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json")); var g := Game.new(data); g.path = "user://test_skill2.json"; g.reset(); g.made = true; g.me.name = "Wren"; g.me.role = 0; g.met.append("grown"); g.rules.lv[0] = 20; g.boosts()
	var raid: Raid = g.feature("raid"); var gl: Guild = g.feature("guild"); gl.create("Iron Wolves", 2, 1); var st := gl.state(); ok(raid.mark("raid") and raid.may_start(), "the leader is told to pick a boss"); st.members.boss = st.members[gl.link.me].duplicate(true); st.members[gl.link.me].rank = GuildState.MEMBER; ok(raid.due() and not raid.may_start() and not raid.mark("raid"), "a member is not"); st.members.erase("boss"); st.members[gl.link.me].rank = GuildState.LEADER
	raid.start(0); st._role(gl.link.me); st._bring(gl.link.me, 0, 9999, g.now()); raid.heat.assign([0.0, 5.0, 2.0]); g.rules.bank = 0.0; ok(raid.supply_full(0) and BossPlate.next_supply(raid) == 2, "the cheapest that is still needed, not the full one"); ok(g.goal_help({id = "supply", title = ""}).contains(Kit.cost(maxf(1.0, raid.supply_price(2)))), "and its price: " + g.goal_help({id = "supply", title = ""})); g.rules.bank = 1e12; ok(BossPlate.next_supply(raid) == 1, "with enough gold the one furthest behind")
	g.me.role = 1; ok(raid.role() == 0, "the class for this raid stays"); st.raid.boost = 10; ok(near(raid.damage(), GuildState.damage_of(raid.strengths(), 0) * 1.1), "the damage shown counts the guild tasks"); raid.lv.assign([0, 0, 0]); st.raid.stage = GuildState.FIGHT; ok(raid.damage_now() >= 1.0, "never less than one")
	st.members[gl.link.me].hits = 5.0; st.members[gl.link.me].hits_at = g.now(); ok(raid.ready() and not raid.lost() and raid.trouble() == "", "all is well"); var on := OnlineGuild.new(); on.me = gl.link.me; on.guild = st; on.remote = true; gl.link = on; ok(raid.lost() and not raid.ready() and not raid.can_supply(1) and raid.trouble() == GuildState.data.raid.lost, "without the server nothing can be pressed, and the page says why"); on.there = true; ok(not raid.lost() and raid.ready() and raid.trouble() == "", "until it is back")


## From one player's side, and in the save.
func game_() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json")); var g := Game.new(data); g.path = "user://test_skill.json"; g.reset(); g.made = true; g.me.name = "Wren"; g.me.role = 2; g.met.append("grown"); g.rules.lv[0] = 20; g.boosts()
	var raid: Raid = g.feature("raid"); var gl: Guild = g.feature("guild"); gl.create("Iron Wolves", 2, 1); raid.start(0); for b in 3: gl.state()._bring(gl.link.me, b, 99, g.now())
	raid.lv.assign([3, 3, 3]); gl.state().raid.hp = 1e9; gl.state().raid.most = 1e9; for i in 5: ok(not raid.skill_ready() and raid.attack().ok, "attack %d" % i)
	ok(raid.skill_ready() and raid.skills(), "ready"); g.save(); var h := Game.new(data); h.path = g.path; h.start(); raid = h.feature("raid"); ok(raid.skill_ready() and raid.charge() == 5, "kept in the save"); var x := raid.skill_damage(); var out := raid.attack("skill"); ok(out.how == "skill" and near(out.damage / (2.0 if out.critical else 1.0), x) and raid.charge() == 0 and raid.last == out, "used"); ok(is_equal_approx(raid.damage_now(), raid.damage() * 1.2), "the next one does more")
	h.feature("guild").state().members[h.feature("guild").link.me].hits = 0.0; ok(not raid.skill_ready(), "not without an attack")
	for q: Dictionary in GuildState.data.raid.skills: ok(q.name != "" and q.says.length() < 24 and not (q.tip % 5).contains("%d"), "words for " + q.name)
	ok(GuildState.data.raid.skills[1].tip.contains(str(GuildState.num.skill_mage)) and GuildState.data.raid.skills[2].tip.contains(str(int(GuildState.num.open_more))) and GuildState.data.raid.skills[2].says.contains(str(int(GuildState.num.open_hits))), "and the numbers in them are right")
