extends SceneTree
## The rules of a shared clan, played by several people over one copy of it. Every request and every answer goes through JSON, as it would over a network.
var bad := 0; var n := 0
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
func json(v: Variant) -> Variant: return JSON.parse_string(JSON.stringify(v, "", true, true))
## Stands in for the server: it holds the one true clan and sends copies.
var server: GuildState; var t := 1.0e6
func ask(who: String, op: String, a := {}) -> Dictionary:
	var out: Dictionary = json(server.act(who, op, json(a), t)); same(op); return out
## A copy sent to somebody is the clan itself, to the last value.
func same(op: String) -> void:
	var copy := GuildState.from_dict(json(server.to_dict())); var y := JSON.stringify(json(server.to_dict()), "", true); var x := JSON.stringify(json(copy.to_dict()), "", true) if copy else ""
	if x != y and bad < 3: for i in mini(x.length(), y.length()): if x[i] != y[i]: print(op, " ", x.substr(i - 60, 90), "\n     ", y.substr(i - 60, 90)); break
	ok(x == y, "the copy is the same after %s" % op)
func who_(i: int) -> Dictionary: return {name = "Player %d" % i, role = i % 3, look = {skin = 1}, room = 0}
func coins(who: String) -> int: return int(server.members[who].coins)
func task(i: int, kind: String, need: int, bonus: String) -> void: server.goals[i] = {kind = kind, need = need, by = {}, done = 0.0, at = t, bonus = bonus}
func bot(i: int) -> String: return "p%d" % (i % 4)
func whys(who: String, op: String, a := {}) -> String: return str(ask(who, op, a).get("why", ""))
func monday() -> float: return GuildState.week_start(GuildState.week_of(t) + 1)
func fresh(many := 5) -> void:
	server = GuildState.found("p0", who_(0), "Iron Wolves", 3, 2, t); for i in range(1, many): server.act("p%d" % i, "join", who_(i), t)


func _init() -> void:
	basics(); raid_week(); tasks(); sizes(); chest(); chat(); words_(); people_(); shop(); twice(); old_save(); broken(); link(); muted(); leaving(); nobody_leads(); alone(); print("RESULT %d checks, %d failed" % [n, bad]); quit()


## A clan task fits those who play: their own pace, nobody who is away, and no silly numbers.
func sizes() -> void:
	fresh(2); ask("p0", "profile", who_(0).merged({pace = {upgrade = 7, quest = 9}})); ask("p1", "profile", who_(1)); ok(server._goal_need("upgrade") == 17 and server._goal_need("quest") == 17, "seven, and the usual ten of an older game: %d" % server._goal_need("upgrade"))
	ask("p1", "profile", who_(1).merged({pace = {upgrade = 1000000, quest = -5, click = "x", rubbish = 3}})); ok(server.members.p1.pace.upgrade == 40 and server.members.p1.pace.quest == 6 and server.members.p1.pace.click == 1000 and not server.members.p1.pace.has("rubbish"), "no silly numbers")
	task(0, "upgrade", 160, "income"); ask("p0", "take"); ok(int(server.goals[0].need) == 45, "160 upgrades become what two can do: %s" % server.goals[0].need); ask("p1", "progress", {kind = "upgrade", n = 20}); ok(int(server.goals[0].need) == 45, "and stay that")
	t += 7300.0; ask("p0", "take"); ok(server.here() == ["p0"] and int(server.goals[0].need) == 25 and server.goals[0].done == 0.0, "one has gone: seven are left of %s" % server.goals[0].need); ask("p1", "take"); ok(int(server.goals[0].need) == 25, "it does not grow again")
	t += 90000.0; server.tick(t); ok(server.here().size() == 1 and server.goals.all(func(g: Dictionary) -> bool: return int(g.need) > GuildState.total(g.by) or g.done > 0.0), "nobody there: never finished by itself")
	ok(GuildState._even(7) == 7 and GuildState._even(33) == 35 and GuildState._even(148) == 150 and GuildState._even(1740) == 1700, "easy to read"); ask("p0", "profile", who_(0)); ok(server.members.p0.pace.is_empty(), "an older game")
	ask("p0", "profile", who_(0).merged({pace = {upgrade = 0}})); ask("p1", "profile", who_(1).merged({idle = true, pace = {upgrade = 30}})); ok(server.here() == ["p0"] and server.able("upgrade") == 0 and not server._fits("upgrade"), "nobody is asked for what they cannot do, and an open game without a player does not count")
	ask("p1", "profile", who_(1)); ok(server.here().size() == 2, "back at it")
	# a raid counts who plays, a class holds for the whole raid, and nobody comes back with new attacks
	fresh(4); server.won["0"] = 1; t += 400000.0; for x in ["p0", "p1", "p2"]: ask(x, "profile", who_(int(x[1])))
	ok(server.recent(t) == 3 and ask("p0", "start", {n = 0}).ok and server.raid.size == 3, "one of four has stopped playing: %s" % server.raid.get("size"))
	ok(ask("p0", "supply", {b = 0}).n == 2, "two of your own"); ask("p0", "profile", who_(0).merged({role = 1}, true)); ok(server.members.p0.role == 1 and ask("p0", "supply", {b = 1}).n == 1 and ask("p0", "supply", {b = 0}).n == 2, "changing class does not double another supply")
	server.raid.need = 1; server._gathered(t); for b in 3: server.raid.parts[b]["p1"] = 1
	server._gathered(t); for i in 10: ask("p2", "hit", {gear = [1, 1, 1]})
	ok(server.hits("p2", t) < 1.0, "ten attacks"); ask("p2", "leave"); ask("p2", "join", who_(2)); ok(server.hits("p2", t) < 1.0, "no new ones for leaving and joining: %s" % server.hits("p2", t)); t += 1300.0; ok(int(server.hits("p2", t)) == 2, "they come back in time")
	ask("p0", "stop"); ok(not server.raid_won(), "called off is not won")


func basics() -> void:
	server = GuildState.found("p0", who_(0), "  Iron Wolves  ", 3, 2, t); ok(server.name == "Iron Wolves" and server.leads("p0") and server.members.size() == 1 and server.goals.size() == 3, "founded")
	for i in range(1, 5): ok(ask("p%d" % i, "join", who_(i)).ok, "joined")
	ok(whys("p1", "join", who_(1)) == "already" and whys("x", "donate", {k = 0}) == "not_member" and server.members.size() == 5 and server.need(0) == 5, "nobody twice, no strangers, five have more to do")
	for i in 4: ok(ask("p%d" % i, "donate", {k = 0}).ok and server.lv[0] == 0, "gave")
	ok(ask("p4", "donate", {k = 0}).up and server.lv[0] == 1 and server.have(0) == 0 and is_equal_approx(server.bonus(0), 1.1), "the fifth finishes it"); ok(not ask("p1", "donate", {k = 9}).ok and not ask("p1", "donate", {k = "x"}).ok, "no such building"); ok(coins("p0") == 1 and int(server.members.p0.week_points) == 1, "a donation gives a coin")
	ok(whys("p1", "promote", {who = "p2"}) == "rank" and ask("p0", "promote", {who = "p1"}).ok and server.officer("p1"), "only the leader makes officers"); ok(whys("p1", "nonsense") == "unknown" and whys("p1", "_empty") == "unknown", "only known requests")


func raid_week() -> void:
	ok(whys("p2", "start", {n = 0}) == "rank" and whys("p1", "start", {n = 9}) == "locked" and server.next_raid(t) == 0.0 and ask("p1", "start", {n = 0}).ok and whys("p0", "start", {n = 0}) == "raid_on", "officers choose the raid"); var b0 := GuildState.boss(0)
	ok(int(server.raid.need) == int(b0.supplies) * 5 and is_equal_approx(server.raid.most, b0.hp * 5.0), "it counts five"); ok(whys("p0", "hit", {gear = [10, 10, 10]}) == "no_raid", "no attack before the supplies are there")
	ok(ask("p0", "stop").ok and server.next_raid(t) == 0.0 and ask("p0", "start", {n = 0}).ok, "called off before anything was paid, another can start in the same week"); for g: Dictionary in server.goals: g.need = 999999        # tasks have a test of their own
	var turns := 0
	while server.raid.stage == "prepare" and turns < 2000: var b := range(3).filter(func(x: int) -> bool: return server.part(x) < int(server.raid.need)); server.act(bot(turns), "supply", {b = b[turns % b.size()]}, t); turns += 1
	same("supplies"); ok(server.raid.stage == "fight" and range(3).all(func(b: int) -> bool: return GuildState.total(server.raid.parts[b]) == int(server.raid.need)) and whys("p0", "supply", {b = 0}) == "no_raid", "ready after %d, with nothing too much" % turns)
	# two at once: both get what they did, and the week turns in the middle of the fight
	var hp: float = server.raid.hp; var a := ask("p0", "hit", {gear = [10, 10, 10]}); var b2 := ask("p1", "hit", {gear = [10, 10, 10]}); ok(a.ok and b2.ok and is_equal_approx(server.raid.hp, hp - a.damage - b2.damage), "two attacks in the same moment both count")
	var next := monday(); ok(is_equal_approx(server.next_raid(t), next - t) and Time.get_datetime_dict_from_unix_time(int(next)).weekday == 1 and Time.get_datetime_dict_from_unix_time(int(next)).hour == 0, "weeks begin on Monday"); var left: float = server.raid.hp; t = next + 5.0
	ok(ask("p2", "hit", {gear = [1, 1, 1]}).ok and server.raid.hp < left and server.raid.stage == "fight" and int(server.members.p2.week_points) == 1 and int(server.members.p0.week_points) == 0 and int(server.members.p0.points) > 1, "the raid goes on in the next week, the contributions of the week begin again"); ok(server.next_raid(t) == 0.0, "the new week has a raid of its own")
	var hits := 0; var won := false; var gold := {}; var had := coins("p0")
	while not won and hits < 40000:
		var who := bot(hits); var h := server.hits(who, t); a = json(server.act(who, "hit", {gear = [3, 3, 3]}, t)); hits += 1
		if not a.ok: ok(a.why == "no_hits" and h < 1.0, "out of attacks"); t += 600.0
		else: won = a.won
	same("the win"); ok(won and server.raid.is_empty() and server.won["0"] == 1 and server.renown >= 36, "the boss fell after %d" % hits); ok(coins("p0") > had + int(GuildState.num.coins.raid) - 1, "the win gives coins")
	ok(server.last_raid.gave.p0.attacks > 0 and server.last_raid.gave.p0.damage > 0.0 and server.last_raid.gave.p0.supplies > 0 and not server.last_raid.gave.has("p4"), "who gave what is kept")
	for i in 5:
		var m: Array = ask("p%d" % i, "take").mail; var minutes := 0.0
		for x: Dictionary in m:
			if x.what in ["raid", "quarter"]: minutes += x.minutes; ok(int(x.n) == 0, "the right one")
			if x.what == "raid": ok(int(x.mats) > 0 and int(x.supplies.p0) > 0 and int(x.hits.p1) > 0, "with materials, and what everybody did")
		gold[i] = minutes; ok(ask("p%d" % i, "take").mail.is_empty(), "taken once")
	ok(is_equal_approx(gold[0], b0.minutes * 1.75) and gold[0] == gold[3] and gold[4] == 0.0, "everybody who helped gets the same: %s" % gold); ok(range(1, 12).all(func(i: int) -> bool: return GuildState.boss(i).minutes * 1.75 >= 180.0), "hours of it from the second boss on")
	var finish := func() -> bool: server.raid.stage = "fight"; server.raid.hp = 1.0; server.raid.quarters = 3; server.members.p0.hits = 5.0; return ask("p0", "hit", {gear = [9, 9, 9]}).won
	ok(ask("p0", "start", {n = 0}).ok and finish.call() and whys("p0", "start", {n = 0}) == "this_week" and server.next_raid(t) == monday() - t, "won in the new week, the raid of the new week can start, but no second one"); t = monday(); ok(server.next_raid(t) == 0.0 and ask("p0", "start", {n = 0}).ok, "until Monday")
	server.raid.quarters = 1; ok(ask("p0", "stop").ok and whys("p0", "start", {n = 0}) == "this_week", "called off after a reward, the week is used")
	fresh(1); t = monday() + 9.0; ok(ask("p0", "start", {n = 0}).ok and server.next_raid(t) > 0.0 and finish.call() and server.next_raid(t) == 0.0 and ask("p0", "start", {n = 0}).ok and finish.call() and whys("p0", "start", {n = 0}) == "this_week", "the first win of a guild does not use up the week, the second does")


func tasks() -> void:
	fresh(); task(0, "quest", 10, "supplies"); task(1, "click", 9999, "income"); task(2, "upgrade", 9999, "coins"); ask("p0", "take"); var had := coins("p0"); var raids := server.stock
	for i in 5: ask("p%d" % i, "progress", {kind = "quest", n = 2})
	ok(server.goals[0].done > 0.0 and ask("p4", "take").mail.any(func(m: Dictionary) -> bool: return m.what == "goal" and int(m.coins) == 8) and coins("p0") == had + 8 and int(server.members.p0.points) == 1, "finished together, with coins"); ok(server.stock == raids + 4, "its bonus waits for the next raid")
	ok(int(ask("p0", "take").mail.size()) == 1 and ask("p0", "take").mail.is_empty(), "one reward each"); t += 1700.0; ask("p0", "take"); ok(server.goals[0].done > 0.0, "a short wait"); t += 200.0; ask("p0", "take"); ok(server.goals[0].done == 0.0 and server.goals[0].kind in ["quest", "donate"], "and the next one comes, of a kind that makes sense: %s" % server.goals[0].kind)
	ok(whys("p0", "progress", {kind = "donate", n = 50}) == "unknown" and whys("p0", "progress", {kind = "quest", n = -5}) == "unknown" and whys("p0", "progress", {kind = "hit", n = 5}) == "unknown", "only what can be claimed is believed")
	# kinds that need something: nobody can craft, so it is never asked for
	for i in 40: server._new_goal(i % 3, t); ok(server.goals[i % 3].kind in ["quest", "donate", "click", "upgrade"], "no %s without a raid or anything to craft" % server.goals[i % 3].kind)
	for q in 3: ok(range(3).all(func(i: int) -> bool: return i == q or server.goals[i].kind != server.goals[q].kind), "three different ones")
	ask("p1", "profile", who_(1).merged({can = ["craft", "goal", "rubbish"]})); ok(server.members.p1.can == ["craft", "goal"] and server.able("craft") == 1 and server._goal_need("goal") == 2, "one who can"); var kinds := {}
	for i in 40: server._new_goal(i % 3, t); kinds[server.goals[i % 3].kind] = true
	ok(kinds.has("craft") and kinds.has("goal"), "now they come: %s" % str(kinds.keys())); task(0, "craft", 1, "coins"); had = coins("p1"); ok(ask("p1", "progress", {kind = "craft", n = 1}).ok and coins("p1") == had + 8 + 15, "a bonus of coins")
	# a kind that vanishes: what was done counts for what comes instead
	ask("p0", "start", {n = 0}); ok(server.part(0) == 4 * 5 and server.stock == 0, "the supplies that waited are there"); server.raid.need = 30; task(0, "supply", 60, "supplies"); task(1, "quest", 9999, "damage"); task(2, "click", 9999, "income")
	for i in 90: if server.raid.stage == "prepare": server.act("p1", "supply", {b = 0 if server.part(0) < 30 else 1 if server.part(1) < 30 else 2}, t)
	ok(server.raid.stage == "fight" and server.goals.all(func(g: Dictionary) -> bool: return g.kind != "supply" and g.bonus != "supplies") and int(server.goals[0].by.get("p1", 0)) > 0 and GuildState.total(server.goals[0].by) < int(server.goals[0].need), "the fight has begun, so nobody is asked for supplies: %s" % str(server.goals[0])); same("a swap")
	# damage: a little each time, up to a limit, and the attack itself counts it
	server.raid.hp = 1e9; server.raid.most = 1e9; var plain_ := server.damage([10, 10, 10]); for i in 20: task(0, "quest", 1, "damage"); ask("p2", "progress", {kind = "quest", n = 1})
	var a := ask("p2", "hit", {gear = [10, 10, 10]}); ok(int(server.raid.boost) == 30 and is_equal_approx(server.raid_bonus(), 0.3) and is_equal_approx(a.damage, plain_ * 1.3 * (2.0 if a.critical else 1.0)), "never more than 30%"); server._new_goal(0, t); ok(server.goals[0].bonus != "damage", "then it is no longer offered")
	# attacks, above what can be saved
	server.members.p3.hits = 10.0; server.members.p3.hits_at = t; for i in 9: task(0, "quest", 1, "attacks"); ask("p3", "progress", {kind = "quest", n = 1})
	ok(server.hits("p3", t) == 30.0 and int(server.members.p3.extra) == 20 and server.next_hit("p3", t) == 0.0, "extra attacks, 20 at most"); var did := 0; while ask("p3", "hit", {gear = [1, 1, 1]}).ok and did < 99: did += 1
	ok(did == 30 and int(server.members.p3.extra) == 0, "and each can be used: %d" % did)
	# income, for an hour, and it ends
	ok(server.bonus_income(t) == 0.0, "none"); task(0, "quest", 1, "income"); ask("p3", "progress", {kind = "quest", n = 1}); ok(is_equal_approx(server.bonus_income(t), 0.1) and is_equal_approx(server.bonus_income(t + 3599.0), 0.1) and server.bonus_income(t + 3601.0) == 0.0, "10% for an hour"); for i in 9: task(0, "quest", 1, "income"); ask("p3", "progress", {kind = "quest", n = 1})
	ok(server.bonus_income(t + 4 * 3600.0 - 1.0) > 0.0 and server.bonus_income(t + 4 * 3600.0 + 1.0) == 0.0, "four hours at most")
	# an old one does not stand in the way for ever, and nobody waits for those who have left
	for x: String in server.members: server.members[x].seen = t; server.members[x].played = t
	task(1, "upgrade", 45, "income"); ask("p1", "progress", {kind = "upgrade", n = 20}); server.goals[1].at = t - 172801.0; ask("p1", "take"); ok(server.goals[1].kind != "upgrade" and int(server.goals[1].by.p1) > 0, "after two days another takes its place"); task(1, "quest", 40, "income"); ask("p4", "leave"); ask("p3", "leave"); ok(int(server.goals[1].need) == 25, "three have less to do: %s" % server.goals[1].need)


func chest() -> void:
	fresh(3); t = monday() + 10.0; ask("p0", "take"); ok(whys("p0", "chest") == "no_chest", "nothing yet"); for i in 3: task(i, "quest" if i < 1 else ["", "click", "upgrade"][i], 9999, "income")
	server._fill(4, t); ask("p0", "donate", {k = 1}); ok(whys("p0", "chest") == "no_chest", "four are not five"); task(0, "quest", 1, "income"); ask("p0", "progress", {kind = "quest", n = 1}); ok(server.chests("p0") == 1 and server.chests("p1") == 1, "the fifth fills the first step, for everybody")
	ask("p0", "take"); var had := coins("p0"); ok(int(ask("p0", "chest").n) == 1 and coins("p0") == had + 20 and whys("p0", "chest") == "no_chest", "opened once"); var m: Array = ask("p0", "take").mail; ok(m.size() == 1 and m[0].what == "chest" and int(m[0].mats) == 6 and not m[0].late, "gold and materials come with it")
	server._fill(20, t); ok(server.chest_steps() == 3 and server.chests("p0") == 2, "three steps"); ask("p5", "join", who_(5)); ask("p5", "donate", {k = 1}); ok(server.chests("p5") == 3, "whoever joins later gets them, too"); ask("p5", "chest"); ask("p5", "leave"); ask("p5", "join", who_(5)); ok(server.chests("p5") == 0, "but not twice by leaving and coming back"); ask("p1", "donate", {k = 1}); had = coins("p1")
	t += 604800.0; var idle: Array = ask("p2", "take").mail; ok(int(server.chest.n) == 0 and server.chest.took.is_empty() and server.members.values().all(func(x: Dictionary) -> bool: return int(x.week_points) == 0), "a new week"); m = ask("p1", "take").mail; ok(m.size() == 3 and m.all(func(x: Dictionary) -> bool: return x.what == "chest" and x.late) and coins("p1") == had + 140, "chests nobody opened are sent"); ok(ask("p0", "take").mail.size() == 2 and idle.size() == 3 and ask("p5", "take").mail.filter(func(x: Dictionary) -> bool: return x.late).is_empty(), "only what is due, also to somebody who did nothing"); t += 3 * 604800.0; ok(ask("p1", "take").mail.is_empty(), "and only once")


func chat() -> void:
	fresh(); server.act("p0", "promote", {who = "p1"}, t); ok(server.chat.size() == 6 and server.chat[-1].what == "officer" and server.chat[-1].name == "Player 1", "joining and ranks stand in the chat"); var out := ask("p2", "say", {text = "  Hello\u202e there\n\tall\u0007 [b]x[/b] "}); ok(out.ok and server.chat[-1].text == "Hello there all [b]x[/b]" and server.chat[-1].rank == "member", "one plain line: " + server.chat[-1].text)
	for v: Variant in ["", "   ", "\n\u200b\u0001", null, 5, {}, []]: ok(whys("p2", "say", {text = v}) == "no_text", "nothing to say: %s" % str(v))
	ok(ask("p2", "say", {text = "x".repeat(5000)}).ok and server.chat[-1].text.length() == 200, "200 at most"); ok(ask("p2", "say", {text = "3"}).ok and ask("p2", "say", {text = "4"}).ok and whys("p2", "say", {text = "5"}) == "slow" and ask("p3", "say", {text = "me"}).ok, "not too fast, each for themselves"); t += 11.0; ok(ask("p2", "say", {text = "again"}).ok, "after a moment it goes on")
	var id := int(server.chat[-1].id); ok(whys("p3", "unsay", {id = id}) == "rank" and whys("p1", "unsay", {id = 9999}) == "not_there" and whys("p1", "unsay", {id = "x"}) == "not_there" and whys("p1", "unsay", {id = server.chat[0].id}) == "not_there", "a member cannot delete what others say, and nobody what has happened"); ok(ask("p1", "unsay", {id = id}).ok and server.chat.all(func(e: Dictionary) -> bool: return int(e.id) != id) and whys("p1", "unsay", {id = id}) == "not_there", "an officer can"); ok(ask("p3", "say", {text = "mine"}).ok and ask("p3", "unsay", {id = server.chat[-1].id}).ok, "and everybody their own")
	for i in 150: t += 4.0; server.act("p%d" % (i % 5), "say", {text = "message %d" % i}, t)
	ok(server.chat.size() == 100 and server.chat[-1].text == "message 149" and server.chat[0].text == "message 50" and range(1, 100).all(func(i: int) -> bool: return int(server.chat[i].id) > int(server.chat[i - 1].id)), "the last hundred"); same("much talk"); ok(whys("x", "say", {text = "hi"}) == "not_member", "no strangers")


func words_() -> void:
	fresh(); ask("p0", "promote", {who = "p1"}); ok(ask("p1", "edit", {notice = "Raid tonight\u202e "}).ok and server.notice.text == "Raid tonight" and server.notice.name == "Player 1", "an officer writes the notice"); ok(whys("p1", "edit", {notice = "a", name = "Mine"}) == "rank" and whys("p1", "edit", {about = "x"}) == "rank" and whys("p2", "edit", {notice = "a"}) == "rank" and server.name == "Iron Wolves", "nothing else, and a member not even that")
	ok(ask("p0", "edit", {about = "y".repeat(500), notice = "z".repeat(500)}).ok and server.about.length() == 90 and server.notice.text.length() == 160, "both have an end"); ok(ask("p0", "edit", {notice = "  "}).ok and server.notice.is_empty() and whys("p0", "edit", {name = " \u200b "}) == "no_name", "empty takes it away, but not a name"); ok(ask("p0", "edit", {pattern = "stripes"}).ok and server.pattern == "", "no pattern the guild does not have")


func people_() -> void:
	fresh(); ask("p0", "promote", {who = "p1"}); ok(whys("p1", "remove", {who = "p0"}) == "rank" and ask("p1", "remove", {who = "p3"}).ok and server.members.size() == 4, "removed"); ok(ask("p0", "leave").ok and server.leads("p1"), "somebody leads after the leader left"); ok(ask("p1", "hand_over", {who = "p2"}).ok and server.leads("p2") and server.officer("p1"), "handed over")
	ok(ask("p2", "edit", {name = "New name", entry = "ask", colour = 4}).ok and whys("p7", "join", who_(7)) == "ask_first" and ask("p7", "ask", who_(7)).ok and whys("p4", "accept", {who = "p7"}) == "rank" and ask("p2", "accept", {who = "p7"}).ok and server.members.has("p7"), "asked and let in"); ok(ask("p8", "ask", who_(8)).ok and ask("p8", "cancel").ok and server.asked.is_empty() and whys("p8", "cancel") == "not_there" and whys("p2", "accept", {who = "p8"}) == "not_there", "asked and thought better of it")
	ask("p2", "edit", {entry = "closed"}); ok(whys("p8", "ask", who_(8)) == "closed" and whys("p4", "invite", {who = "p8", name = "Player 8"}) == "rank" and whys("p2", "invite", {who = ""}) == "not_there" and whys("p2", "invite", {who = "p4"}) == "already_in" and ask("p2", "invite", {who = "p8", name = "Player 8"}).ok and ask("p8", "join", who_(8)).ok and server.invited.is_empty(), "an invitation opens a closed guild"); ask("p2", "invite", {who = "p9", name = "Player 9"}); ok(ask("p9", "refuse").ok and whys("p9", "join", who_(9)) == "closed", "or not")
	ask("p2", "invite", {who = "p9", name = "Player 9"}); t += 15 * 86400.0; ask("p2", "take"); ok(server.invited.is_empty(), "after two weeks it is gone")
	ok(ask("p4", "profile", {name = "P", role = 9, look = {skin = 1e12, junk = "x".repeat(50), hat = "q"}, power = [5, "x"], worn = [1, 2, 3, 4], room = 99}).ok and server.members.p4.look == {skin = 100, hat = 0} and server.members.p4.power == [5, 0, 0] and server.members.p4.worn == [1, 2, 3] and int(server.members.p4.role) == 2 and int(server.members.p4.room) == 5, "of a profile only what is known is kept")
	for i in range(10, 40): server.entry = "open"; ask("p%d" % i, "join", who_(i))
	ok(server.members.size() == 20 and whys("p39", "join", who_(39)) == "no_room", "twenty at most"); while server.members.size() > 1: ask(server.members.keys()[-1], "leave")
	ok(range(6).all(func(k: int) -> bool: return server.size_[k] == 1) and server.goals.all(func(g: Dictionary) -> bool: return int(g.need) <= server._goal_need(g.kind)), "one alone has one part to do")


func shop() -> void:
	fresh(2); ok(whys("p0", "buy", {id = "materials"}) == "no_coins" and whys("p0", "buy", {id = "gold bar"}) == "unknown" and whys("p0", "buy") == "unknown" and coins("p0") == 0, "nothing for nothing"); server.members.p0.coins = 1000; for i in 3: ok(ask("p0", "buy", {id = "materials"}).ok, "a bag")
	ok(whys("p0", "buy", {id = "materials"}) == "sold_out" and coins("p0") == 910 and server.left_today("p0", "materials", t) == 0 and server.left_today("p1", "materials", t) == 3, "three a day, each for themselves"); var m: Array = ask("p0", "take").mail; ok(m.size() == 3 and m[0].what == "shop" and m[0].kind == "materials" and int(m[0].mats) == 12, "they are sent"); t = (floorf(t / 86400.0) + 1.0) * 86400.0; ok(server.left_today("p0", "materials", t) == 3 and ask("p0", "buy", {id = "materials"}).ok, "a new day by the server's clock"); ok(ask("p0", "buy", {id = "hour"}).ok and ask("p0", "take").mail.any(func(x: Dictionary) -> bool: return x.kind == "hour" and x.minutes == 60.0), "an hour of income")
	ok(whys("p0", "buy", {id = "attacks"}) == "no_fight", "attacks only in a fight"); ask("p0", "start", {n = 0}); server.raid.stage = "fight"; server.members.p0.hits = 10.0; server.members.p0.hits_at = t; ok(whys("p0", "buy", {id = "attacks"}) == "hits_full", "nor when there are enough"); for i in 4: ask("p0", "hit", {gear = [1, 1, 1]})
	ok(ask("p0", "buy", {id = "attacks"}).ok and server.hits("p0", t) == 10.0, "all back"); ask("p0", "hit", {gear = [1, 1, 1]}); ok(whys("p0", "buy", {id = "attacks"}) == "sold_out", "once a day")
	ok(whys("p0", "buy", {id = "t_guard"}) == "locked", "the guild's level counts"); server.renown = GuildState.renown_for(10); server.members.p0.coins = 5000; ok(ask("p0", "buy", {id = "t_guard"}).ok and server.members.p0.title == "t_guard" and whys("p0", "buy", {id = "t_guard"}) == "owned", "a title, once"); ok(ask("p0", "title", {id = ""}).ok and server.members.p0.title == "" and ask("p0", "title", {id = "t_guard"}).ok and whys("p0", "title", {id = "t_champion"}) == "not_there" and whys("p1", "title", {id = "t_guard"}) == "not_there", "worn or not")
	ok(ask("p0", "buy", {id = "stripes"}).ok and server.patterns == ["stripes"] and ask("p0", "edit", {pattern = "stripes"}).ok and server.pattern == "stripes" and whys("p1", "buy", {id = "stripes"}) == "owned", "a pattern for the whole guild"); server.members.p0.coins = 29; t += 86400.0; ok(whys("p0", "buy", {id = "materials"}) == "no_coins" and coins("p0") == 29, "one short is short")
	var dice := RandomNumberGenerator.new(); dice.seed = 4; var least := 0
	for i in 600: t += dice.randf() * 9000.0; server.act("p%d" % (i % 2), ["buy", "donate", "buy", "supply", "hit", "chest"][dice.randi() % 6], {id = ["materials", "hour", "attacks", "t_bearer", "checks"][dice.randi() % 5], k = i % 6, b = i % 3, gear = [1, 2, 3]}, t); least = mini(least, mini(coins("p0"), coins("p1")))
	ok(least == 0, "never below nothing"); same("a lot of shopping")


## The same request again, because its answer was lost.
func twice() -> void:
	fresh(2); server.members.p0.coins = 100; var a := ask("p0", "buy", {id = "hour", rid = "r1"}); var b := ask("p0", "buy", {id = "hour", rid = "r1"}); ok(a.ok and a == b and coins("p0") == 75 and ask("p0", "take").mail.size() == 1, "bought once"); ok(ask("p0", "buy", {id = "hour", rid = "r2"}).ok and coins("p0") == 50, "a new one is a new one")
	ask("p1", "donate", {k = 2, rid = "a"}); ask("p1", "donate", {k = 2, rid = "a"}); ok(server.have(2) == 1 and coins("p1") == 1, "given once"); ask("p1", "say", {text = "hi", rid = "b"}); ask("p1", "say", {text = "hi", rid = "b"}); ok(server.chat.filter(func(e: Dictionary) -> bool: return e.what == "say").size() == 1, "said once"); var m := ask("p0", "take", {rid = "c"}); ok(m.mail.size() == 1 and ask("p0", "take", {rid = "c"}).mail.size() == 1 and ask("p0", "take", {rid = "d"}).mail.is_empty(), "a lost letter comes again, and only then")
	server._fill(5, t); var had := coins("p1"); ask("p1", "chest", {rid = "e"}); ask("p1", "chest", {rid = "e"}); ok(coins("p1") == had + 20, "one chest"); ok(whys("p1", "buy", {id = "t_guard", rid = "f"}) == "locked" and ask("p0", "donate", {k = 2, rid = "a"}).ok and server.lv[2] == 1, "each player has numbers of their own"); for i in 60: ask("p1", "progress", {kind = "click", n = 1, rid = "x%d" % i})
	ok(server.answers.p1.size() == int(GuildState.num.answers), "only the last ones are kept"); server = GuildState.from_dict(json(server.to_dict())); had = coins("p1"); ask("p1", "donate", {k = 3, rid = "x59"}); ok(coins("p1") == had, "also after a restart")


## A clan as version 0.6 saved it.
func old_save() -> void:
	var d := {id = "f42401", name = "Iron Wolves", colour = 3, crest = 2, entry = "ask", made_at = 1e6, renown = 150, members = {p0 = {name = "Rowan", role = 1, look = {skin = 2, hat = 3}, rank = "leader", joined = 1e6, seen = 1.1e6, points = 77, hits = 4.0, hits_at = 1.1e6, room = 5}, p1 = {name = "Clara", role = 0, look = {}, rank = "officer", joined = 1e6, seen = 1.1e6, points = 12, hits = 10.0, hits_at = 1e6, room = 0}}, asked = {q = {name = "Luis", role = 2, look = {}, at = 1.1e6}}, lv = [2, 1, 0, 0, 3, 0], size = [2, 2, 2, 2, 2, 2], given = [{p0 = 5}, {}, {p1 = 1}, {}, {}, {}],
		raid = {n = 1, at = 1.1e6, stage = "fight", size = 2, need = 10, parts = [{p0 = 10}, {p1 = 10}, {p0 = 4, p1 = 6}], hp = 100.0, most = 800.0, damage = {p0 = 500.0, p1 = 200.0}, hits = {p0 = 9, p1 = 4}, quarters = 3}, won = {"0": 2}, goals = [{kind = "quest", need = 12, by = {p0 = 7}, done = 0.0}, {kind = "hit", need = 16, by = {}, done = 0.0}, {kind = "supply", need = 12, by = {p0 = 12}, done = 1.1e6}], next_goal = 5, log = [{who = "p0", name = "Rowan", what = "gave", k = 0, n = 5, at = 1.1e6}, {who = "", name = "", what = "built", k = 0, n = 2, at = 1.1e6}], mail = {p0 = [{what = "goal", kind = "supply", n = 0, minutes = 6.0, at = 1.1e6, damage = {}, roll = 5}], p1 = []}, version = 40}
	server = GuildState.from_dict(json(d)); ok(server != null and server.members.p0.points == 77 and server.members.p0.look.hat == 3 and server.members.p0.coins == 0 and server.officer("p1") and server.asked.has("q") and server.lv == [2, 1, 0, 0, 3, 0] and server.have(0) == 5 and server.have(2) == 1, "nothing is lost")
	ok(server.raid.hp == 100.0 and server.raid.hits.p0 == 9 and server.won["0"] == 2 and server.goals.size() == 3 and server.goals[0].by.p0 == 7 and server.goals[0].need == 12 and server.log_.size() == 2 and server.log_[0].n == 5 and server.mail.p0.size() == 1 and server.renown == 150, "nor what was going on"); t = 1.12e6
	ok(ask("p0", "take").mail.size() == 1 and server.goals.all(func(g: Dictionary) -> bool: return g.bonus != "" or g.done > 0.0) and server.week == GuildState.week_of(t), "and it goes on with what is new"); var won := false; for i in 9: won = bool(ask("p1", "hit", {gear = [20, 20, 20]}).get("won", false)) or won
	ok(won and server.next_raid(t) == 0.0 and ask("p0", "start", {n = 2}).ok, "an old raid is finished, and does not stand for this week's")


func broken() -> void:
	for v: Variant in [null, 5, "x", [], {}, {"id": "a", "members": {}}, {"id": "a", "members": {"q": 4}}, {"id": "a", "members": {"q": {}}, "lv": [99, -4, "x"], "size": [0], "given": [{"q": -9}, 4], "raid": {"parts": [1, 2, 3], "hp": 5, "most": 1, "stage": "fight"}, "goals": [4, {"kind": "zz"}], "log": [3], "mail": {"q": [4, {"what": "raid", "n": 99, "minutes": 1e99}]}, "won": 7, "renown": 1e300},
		{"id": "a", "members": {"q": {"coins": -50, "owned": ["x", "t_guard", 5], "title": "x", "day": 4, "power": "x", "can": 5, "talk": ["a", 1e300], "extra": 999, "week_points": NAN}}, "chat": [4, {"what": "say", "text": 5, "id": "x"}, {"what": "zz"}], "chest": {"n": -4, "took": {"q": 99, "z": 1}}, "notice": 4, "patterns": ["x", "split"], "pattern": "x", "last_raid": {"gave": {"q": 4}}, "week": "x", "raid_week": INF, "stock": 1e9, "answers": {"q": [4, ["a", 5]]}, "invited": [], "income_until": "x", "chat_next": -4}]:
		var g := GuildState.from_dict(v); if g == null: continue
		for q: Array in [["donate", {k = 0}], ["take", {}], ["hit", {gear = [INF, NAN, "x"]}], ["start", {n = 0}], ["say", {text = "x"}], ["buy", {id = "hour"}], ["chest", {}], ["edit", {notice = 5, pattern = []}], ["unsay", {id = {}}], ["title", {id = 4}], ["invite", {who = []}], ["progress", {kind = [], n = "x"}]]: g.act("q", q[0], q[1], t)
		ok(g.leads("q") and int(g.members.q.coins) >= 0 and GuildState.from_dict(json(g.to_dict())) != null, "it still works")
	ok(is_finite(server.level_factor()) and GuildState.renown_for(1) == 0 and GuildState.renown_for(2) == 20, "levels")


## Without a server everything about other clans says so.
func link() -> void:
	var l := LocalGuild.new(); l.me = "p0"; ok(not l.online() and l.search("") == [] and l.requests() == [] and l.invitations() == [], "nobody is made up"); for o: Dictionary in [l.join("x", {}, t), l.ask("x", {}, t), l.cancel("x", t), l.refuse("x", t), l.invite("Rowan", t)]: ok(not o.ok and o.why == "offline", "offline")
	ok(l.create(who_(0), "Mine", 1, 1, t).ok and l.has() and l.create(who_(0), "Two", 1, 1, t).why == "already" and l.send("say", {text = "alone"}, t).ok and GuildLink.card(l.guild).members == 1, "alone it works"); ok(l.receive(json(l.guild.to_dict())) and not l.receive({}), "a copy is taken"); var a := GuildLink.once({k = 1}); ok(a.k == 1 and str(a.rid).length() == 16 and GuildLink.once({}).rid != a.rid, "numbered requests"); ok(l.send("leave", {}, t).ok and not l.has(), "gone")


## Kept from writing for a day: by whom, whom, and for how long.
func muted() -> void:
	fresh(5); ask("p0", "promote", {who = "p1"}); ask("p0", "promote", {who = "p2"}); ok(whys("p3", "mute", {who = "p4"}) == "rank" and whys("p1", "mute", {who = "p2"}) == "rank" and whys("p1", "mute", {who = "p0"}) == "rank" and whys("p0", "mute", {who = "p0"}) == "rank" and whys("p0", "mute", {who = "nobody"}) == "not_there" and whys("p1", "mute") == "not_there", "only those above")
	ok(ask("p1", "mute", {who = "p3"}).ok and whys("p3", "say", {text = "hm"}) == "muted" and ask("p4", "say", {text = "hm"}).ok and server.quiet_left("p3", t) == 86400.0, "for a day"); ok(whys("p3", "unmute", {who = "p3"}) == "rank", "not by themselves"); ask("p3", "leave"); ask("p3", "join", who_(3)); ok(whys("p3", "say", {text = "hm"}) == "muted", "also for whoever leaves and comes back"); t += 86399.0; ok(whys("p3", "say", {text = "hm"}) == "muted", "to the last second")
	t += 2.0; ok(ask("p3", "say", {text = "hm"}).ok, "then it is over"); ask("p0", "take"); ok(server.quiet.is_empty(), "and forgotten"); ask("p0", "mute", {who = "p1"}); ok(ask("p2", "unmute", {who = "p1"}).get("why") == "rank" and ask("p0", "unmute", {who = "p1"}).ok and ask("p1", "say", {text = "ok"}).ok, "taken back by the leader")
	var d: Dictionary = json(server.to_dict()); d.erase("quiet"); ok(GuildState.from_dict(d).quiet.is_empty(), "a guild from before"); d.quiet = {p1 = "x", p2 = [], p3 = 9e99}; ok(GuildState.from_dict(d) != null, "nonsense does no harm")


## What somebody has earned and not collected goes with them, once.
func leaving() -> void:
	fresh(4); t = monday() + 10.0; ask("p0", "take"); server._fill(20, t); for x in ["p1", "p2", "p3"]: server.members[x].week_points = 3
	server._send(["p1", "p2"], {what = "goal", kind = "quest", minutes = 5.0, at = t, coins = 1}); ask("p1", "chest"); ask("p1", "take"); ask("p1", "leave"); ok(server.owed.get("p1", []).is_empty(), "nothing is left over for whoever has collected everything")
	ask("p0", "remove", {who = "p2"}); var got: Array = GuildState.letters_(json(server.owed.p2)); var rolls := {}; for m: Dictionary in got: rolls[m.roll] = true
	ok(got.size() == server.chest_steps() + 1 and rolls.size() == got.size() and got.filter(func(m: Dictionary) -> bool: return m.what == "chest").size() == server.chest_steps(), "the letter and every chest that was not opened: %d" % got.size()); ok(not server.mail.has("p2") and not server.to_dict().has("owed"), "and it is no longer in the guild"); ok(whys("p2", "join", who_(2)) == "barred" and whys("p2", "ask", who_(2)) == "barred", "not straight back"); ask("p0", "invite", {who = "p2", name = "Player 2"}); ask("p2", "join", who_(2)); ok(server.members.has("p2") and server.barred.is_empty() and server.chests("p2") == 0 and ask("p2", "take").mail.is_empty(), "coming back gives none of it again")


## Nobody in charge has played for three days: then any member can start the raid.
func nobody_leads() -> void:
	fresh(3); t = monday() + 10.0; ask("p0", "promote", {who = "p1"}); ask("p2", "take"); ok(not server.may_start("p2", t) and server.may_start("p1", t) and not server.may_start("stranger", t), "while they play, they start it")
	server.members.p0.played = t - 300000.0; server.members.p1.played = t - 200000.0; ok(whys("p2", "start", {n = 0}) == "rank", "an officer was here two days ago")
	server.members.p1.played = t - 300000.0; ok(server.may_start("p2", t) and not server.may_start("stranger", t) and ask("p2", "start", {n = 0}).ok, "nobody for three days: a member starts it"); ok(server.members.p2.rank == GuildState.MEMBER and whys("p2", "stop") == "rank", "and stays a member")


## A clan of one can do everything: what a raid and the hall ask for goes by how many play.
func alone() -> void:
	fresh(1); t = monday() + 10.0; ask("p0", "take"); ok(server.recent(t) == 1 and server.goals.size() == int(GuildState.num.goals_at_once), "tasks"); ok(ask("p0", "start", {n = 0}).ok and int(server.raid.size) == 1 and int(server.raid.need) == int(server.boss(0).supplies) and float(server.raid.most) == float(server.boss(0).hp), "a raid for one"); var one := server.need(0)
	for i in 3: ask("p0", "donate", {k = 0}); server.act("p0", "supply", {b = i}, t)
	ok(server.given.size() > 0 and one > 0, "the hall takes gold"); fresh(5); ok(server.need(0) > one, "more people, more to give: %d and %d" % [one, server.need(0)])


## Who plays, and who only has the game open: raids are for those who play.
func playing() -> void:
	fresh(3); var p := who_(0); p.idle = true; ask("p0", "profile", p); var open := t; for i in 80: t += 3600.0; server.there_("p0", t); server.there_("p1", t)
	ok(server.members.p0.seen == t and server.members.p0.played == open and server.members.p1.played == t, "the leader's game is open, but nobody is at it"); ok(server.recent(t) == 1 and server.may_start("p1", t) and not server.may_start("p9", t), "so another may start, and the raid is not made larger for the leader"); ask("p0", "progress", {kind = "upgrade", n = 1}); ask("p0", "take"); ok(server.may_start("p1", t), "what a game does by itself is not playing")
	ask("p0", "say", {text = "back"}); ok(not server.may_start("p1", t) and server.recent(t) == 2, "a word is"); t += 4 * 86400.0; p.idle = false; ask("p0", "profile", p); ok(server.members.p0.played == t, "and so is a click")
	var d: Dictionary = json(server.to_dict()); for x: String in d.members: d.members[x].erase("played"); d.members.p2.seen = t - 100.0
	ok(GuildState.from_dict(d).members.p2.played == t - 100.0, "a guild from before says only who was there"); var q := who_(0); q.erase("idle"); ask("p0", "profile", q); t += 500000.0; server.there_("p0", t); ok(server.members.p0.played == t, "and so does an older game")


## Requests nobody answers end after two weeks. An old invitation gets back who sent it, if that is clear.
func waiting_() -> void:
	fresh(2); server.entry = "ask"; ask("x1", "ask", who_(7)); t += 13 * 86400.0; ask("p0", "take"); ok(server.asked.has("x1"), "13 days"); ask("x2", "ask", who_(8)); t += 2 * 86400.0; ask("p0", "take"); ok(server.asked.keys() == ["x2"], "15 days"); server.asked.x2.at = 0.0; ask("p0", "take"); ok(server.asked.x2.at == t, "one without a time gets it now")
	fresh(3); ask("p0", "invite", {who = "x5", name = "Maria"}); var d: Dictionary = json(server.to_dict()); d.invited.x5.erase("by_id"); ok(GuildState.from_dict(d).invited.x5.by_id == "p0", "by its name"); d.members.p2.name = "Player 0"; ok(GuildState.from_dict(d).invited.x5.by_id == "", "not if two have that name"); d.invited.x5.by = "Gone"; ok(GuildState.from_dict(d).invited.x5.by_id == "", "nor if nobody has")


## What is given again after a step back has the same number, and what is given another time has another.
func rolls() -> void:
	fresh(2); t = monday() + 10.0; ask("p0", "take"); server._fill(20, t); for x in ["p0", "p1"]: server.members[x].week_points = 3
	server.members.p0.coins = 500; var before: Dictionary = json(server.to_dict()); var run := func() -> Array:
		server = GuildState.from_dict(json(before)); t += 3.0; server.act("p0", "chest", {}, t); server.act("p0", "buy", {id = "materials"}, t); server.act("p0", "buy", {id = "materials"}, t); server._gone("p1", t); return [server.mail.p0.map(func(m: Dictionary) -> int: return int(m.roll)), server.owed.p1.map(func(m: Dictionary) -> int: return int(m.roll))]
	var a: Array = run.call(); var b: Array = run.call(); ok(a == b and a[0].size() == 5 and a[1].size() == 3, "chests and what is bought: %s %s" % [a, b]); var all: Dictionary = {}; for r: int in a[0] + a[1]: all[r] = true
	ok(all.size() == 8, "each its own"); server.act("p1", "join", who_(1), t); server.members.p1.coins = 500; server.act("p1", "buy", {id = "materials"}, t); server.act("p1", "leave", {}, t); server.owed.clear(); t += 1.0; server.act("p1", "join", who_(1), t); server.members.p1.coins = 500; server.act("p1", "buy", {id = "materials"}, t); ok(not all.has(int(server.mail.p1[0].roll)), "bought again on the same day after coming back is another")
	fresh(2); ask("p0", "start", {n = 0}); for k in 3: server._bring("p0", k, 9999, t)
	server.raid.hp = 1.0; before = json(server.to_dict()); var win := func() -> Array: server = GuildState.from_dict(json(before)); t += 3.0; server.act("p0", "hit", {}, t); return server.mail.p0.map(func(m: Dictionary) -> int: return int(m.roll))
	a = win.call(); b = win.call(); ok(a == b and a.size() >= 4 and a.size() == a.reduce(func(q: Dictionary, r: int) -> Dictionary: q[r] = true; return q, {}).size(), "a raid that is won again after a step back pays the same: %s %s" % [a, b])
