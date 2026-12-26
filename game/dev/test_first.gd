extends SceneTree
## The first hour of somebody new: there is always one next step that can be done, new things come one at a time, and nobody waits long. See dev/newcomer.gd.
var bad := 0; var n := 0
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
func play(kind: String, clan: String, long: int) -> RefCounted: var p: RefCounted = load("res://dev/newcomer.gd").new(); p.setup(kind, clan); p.play(long); return p
func when(p: RefCounted, what: String) -> int:
	for q: Array in p.opens: if q[1] == what: return q[0]
	return 1000000
func most(l: Array, from: int, to: int) -> int: return l.reduce(func(m: int, q: Array) -> int: return maxi(m, q[1] - q[0]) if q[0] >= from and q[0] < to else m, 0)


func _init() -> void:
	# somebody who clicks all the time, somebody who looks in now and then, and somebody who never wants a clan
	for q: Array in [["active", "", 1800], ["relaxed", "", 1500], ["active", "no", 1200]]:
		var ms := Time.get_ticks_msec(); var p := play(q[0], q[1], q[2]); print("  %s %s: %d s of play in %d ms" % [q[0], q[1], q[2], Time.get_ticks_msec() - ms]); var who: String = q[0] + (" without a guild" if q[1] != "" else ""); var g: Game = p.g
		ok(p.unsaid == 0, "%s: always a step on the screen, %d s without" % [who, p.unsaid]); ok(p.steps.all(func(s: Array) -> bool: return s[2] != "" and s[3] != "" and not s[3].contains("%") and not s[3].contains("inf")), "%s: every step has words" % who)
		ok(int(p.stuck_most.get("supply", 0)) <= 60 and int(p.stuck_most.get("train", 0)) <= 90 and int(p.stuck.get("fight", 0)) <= 10 and int(p.stuck.get("guild", 0)) == 0 and int(p.stuck.get("collect", 0)) == 0, "%s: steps can be done when they are asked for: %s" % [who, p.stuck_most])
		var o: Array = ["quests", "goals", "clan"]; for i in 2: ok(when(p, o[i + 1]) - when(p, o[i]) >= 15, "%s: %s come well after %s, %d s and %d s" % [who, o[i + 1], o[i], when(p, o[i + 1]), when(p, o[i])])
		ok(when(p, "quests") <= 120 and when(p, "clan") <= 270, "%s: but not late, guilds at %d s" % [who, when(p, "clan")])
		if q[0] == "active": ok(most(p.idle, 0, 900) <= 60 and most(p.idle, 900, 3600) <= 180, "%s: never long with nothing to do: %d s, later %d s" % [who, most(p.idle, 0, 900), most(p.idle, 900, 3600)])
		ok(p.rank_at == 0 and not g.can_prestige(), "%s: the first rank takes longer than this" % who)
		if q[1] == "": ok(p.raid_at > 0 and p.raid_at <= (600 if q[0] == "active" else 900), "%s: the first boss is beaten early on, after %d s" % [who, p.raid_at]); ok(when(p, "equipment") >= p.raid_at and when(p, "clan_card") >= p.raid_at, "%s: equipment and guild tasks wait for that" % who)
		else: ok(p.steps.filter(func(s: Array) -> bool: return s[1] == "guild").size() <= 3 and p.steps[-1][1] != "guild", "%s: being asked for a guild passes" % who)
	# the step about a clan can be put off, and comes back
	var g: Game = play("active", "no", 100).g; g.rules.lv[0] = 40; for q: Dictionary in g.first.goals: if q.id not in ["guild", "raid", "supply", "train", "fight", "next", "gear"]: g.met.append(q.id)
	g.later.clear(); ok(g.goal_now().get("id") == "guild" and g.goal_card(g.goal_now()) == "company", "asked for a guild"); g.put_off("guild"); var s := g.goal_now(); ok(s.id in ["aim", "buy"] and g.goal_card(s) != "" and g.goal_title(s) != "", "later there is something else to do: %s" % g.goal_title(s))
	g.path = "user://test_first.json"; g.save(); var h := Game.new(g.content); h.path = g.path; h.start(); ok(h.goal_now().get("id") != "guild" and "grown" not in h.met, "also after loading"); g.skip += Game.LATER + 1.0; ok(g.goal_now().get("id") == "guild", "and it comes back")
	# a save from before 0.15 keeps every page it had, and one from the first minutes goes on as a new game
	for up: int in [Game.OLD_FROM, 5]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path)); d.erase("later"); d.rules.lv = d.rules.lv.map(func(_x: float) -> int: return 0); d.rules.lv[0] = 1 + up; d.rules.best = 0; d.play.clicks = {}; var f := FileAccess.open(g.path, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close(); h = Game.new(g.content); h.path = g.path; h.start()
		var all := ["goals", "company", "raid"].all(func(k: String) -> bool: return h.page_open(k)) and h.quests_open() and h.training_open(); ok(all == (up >= Game.OLD_FROM), "an old save with %d upgrades: %s" % [up, all])
	# the first boss does not pay a whole rank, however late it is beaten
	g = play("active", "no", 60).g; var raid: Raid = g.feature("raid"); g.rules.lv[0] = 200; g.rules.lv[1] = 200; g.boosts(); g.rules.rate(); ok(g.rules.rate() > 1e5 and raid.pay(0) * 1.75 < Rules.RANK_GOLD[0] * 0.05, "the first boss pays %s at %s a second" % [Game.fmt(raid.pay(0)), Game.fmt(g.rules.rate())])
	# feedback says the version and the system, and nothing about whoever sends it
	var url := Panels.feedback_url().uri_decode(); ok(url.begins_with("https://github.com/Virxl/Guildmoor/issues/new?title=") and url.contains(str(ProjectSettings.get_setting("application/config/version"))) and url.contains(OS.get_name()), "feedback: " + url)
	for x: String in [OS.get_environment("USERNAME"), OS.get_environment("COMPUTERNAME"), OS.get_user_data_dir(), "Wren"]: ok(x == "" or not url.contains(x), "nothing personal in it")
	print("RESULT %d checks, %d failed" % [n, bad]); quit()
