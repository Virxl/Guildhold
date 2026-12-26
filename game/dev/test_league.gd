extends SceneTree
## The end of a week in the weekly ranking: the list the server makes of it, the rewards, the medals, and that nobody gets them twice or goes without. Without a network: the requests go straight in.
var s: ClanServer; var K := "k".repeat(40); var bad := 0; var n := 0; var dir := ProjectSettings.globalize_path("user://league_%d" % Time.get_ticks_usec()); var skew := 0.0
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
func hi(id: String, level := 3) -> ClanServer.Conn: var c := ClanServer.Conn.new(); s._hello(c, {v = 1, id = id, key = K, profile = {name = id, role = 0}, level = level}, s.now()); return c
func act(c: ClanServer.Conn, op: String, a := {}) -> void: s._act(c, {q = 1, op = op, a = a}, s.now())
func boot() -> void: s = ClanServer.new(); s.skew = skew; ok(s.start(18471, dir), "it starts"); s.poll()
func down() -> void: s.save(); s.tcp.stop()
func later(days: float) -> void: skew += days * 86400.0; s.skew = skew
func week() -> int: return GuildState.week_of(s.now())
## A guild with so many members and points, and the ids of them.
func guild(name_: String, many: int, points: int) -> GuildState:
	var a := hi(name_ + "-member-0"); s._create(a, {name = name_, profile = {name = a.who}}, s.now()); for i in range(1, many): var b := hi("%s-member-%d" % [name_, i]); s._join(b, {id = a.clan, profile = {name = b.who}}, s.now())
	return play(s.clans[a.clan].g, points)
## So many points this week. Everybody has opened their chests, so that only the reward changes their coins.
func play(g: GuildState, points: int) -> GuildState:
	g.tick(s.now()); g.chest.n = points; for x: String in g.members: g.chest.took[x] = 3
	g.version += 1; s._touched(s.clans[g.id]); return g
func of(name_: String) -> GuildState:
	for k: ClanServer.Clan in s.clans.values(): if k.g.name == name_: return k.g
	return null
func coins(id: String) -> int: var k: ClanServer.Clan = s.clans.get(s.players[id].clan); return int(k.g.members[id].coins) if k else -1
func letters(id: String) -> Array: return s._mail(id, s.clans[s.players[id].clan]).filter(func(m: Dictionary) -> bool: return m.what == "rank")
func file() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string(dir + "/league.json"))


func _init() -> void:
	skew = GuildState.week_start(GuildState.week_of(Time.get_unix_time_from_system()) + 1) - Time.get_unix_time_from_system() + 86400.0        # on a Tuesday, whatever day it is
	rules(); boot(); ends(); crash(); off(); moves(); older(); brought(); full(); places(); s.tcp.stop(); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)


func rules() -> void:
	ok([1, 2, 3, 4, 50].map(func(p: int) -> int: return GuildState.rank_coins(p, 5)) == [40, 30, 20, 10, 10] and GuildState.rank_coins(1, 4) == 0 and GuildState.rank_coins(0, 9) == 0, "what a place gives"); ok(int(GuildState.num.rank.first[0]) <= int(GuildState.num.coins.raid), "never more than a raid")
	for d: Variant in [{}, {medals = "x", best = -4, ranked_for = [], sums = 5}, {medals = [1e300, "a", -5, 7], best = NAN, sums = {tasks = -1, gifts = "x", since = INF}}]:
		var g := GuildState.from_dict({id = "a", members = {q = {}}}.merged(d)); ok(g != null and g.medals.size() == 3 and g.medals.min() >= 0 and g.best >= 0 and int(g.sums.tasks) == 0 and g.sums.since >= 0.0 and GuildState.from_dict(JSON.parse_string(JSON.stringify(g.to_dict()))) != null, "nonsense and old guilds: %s" % [d])
	var m: Array = GuildState.letters_([{what = "rank", n = 140, coins = 10, roll = 4}, {what = "future", n = 1}]); ok(m.size() == 1 and int(m[0].n) == 140, "the letter, with a place far down; what is not known is left out"); var was := GuildState.from_dict({id = "a", members = {q = {}}}); was.tick(5000000.0); ok(was.sums.since == 5000000.0, "an old guild begins to count now")


## The first three, everybody else with enough points, and nobody below.
func ends() -> void:
	guild("Alpha", 3, 20); guild("Beta", 2, 15); guild("Gamma", 1, 9); guild("Delta", 3, 5); guild("Epsilon", 1, 4); guild("Zeta", 1, 0); var w := week(); var c := hi("Alpha-member-0"); s._ranking(c, s.now()); ok(s._last(c.clan).is_empty(), "the first week has nothing before it")
	s._close_week(s.now()); ok(s.league.all.is_empty() and int(s.league.week) == w - 1, "the week still goes on"); var had := of("Alpha").version; later(7.0); s.poll()
	ok(int(s.league.of) == w and s.league.all.map(func(x: Dictionary) -> String: return x.name) == ["Alpha", "Beta", "Gamma", "Delta", "Epsilon"] and file().all.size() == 5, "the final list"); ok(["Alpha", "Beta", "Gamma", "Delta", "Epsilon", "Zeta"].map(func(x: String) -> int: return coins(x + "-member-0")) == [40, 30, 20, 10, 0, 0] and coins("Delta-member-2") == 10, "every member of them gets it")
	ok(of("Alpha").medals == [1, 0, 0] and of("Beta").medals == [0, 1, 0] and of("Gamma").medals == [0, 0, 1] and of("Delta").medals == [0, 0, 0] and of("Delta").best == 4 and of("Epsilon").best == 0 and of("Alpha").version > had, "medals and the best place"); ok(of("Alpha").chest.n == 0 and of("Alpha").log_.any(func(e: Dictionary) -> bool: return e.what == "rank" and int(e.n) == 1), "a new week has begun, and it stands under Activity")
	var m := letters("Beta-member-1"); ok(m.size() == 1 and int(m[0].n) == 2 and int(m[0].coins) == 30 and float(m[0].at) >= GuildState.week_start(week()), "and a letter: %s" % [m]); var l := s._last(of("Delta").id); ok(l.all.size() == 3 and l.all[0].name == "Alpha" and int(l.mine.place) == 4 and int(l.mine.coins) == 10 and not JSON.stringify(l).contains("member"), "the page shows it, without who is in them")
	of("Alpha").name = "Renamed"; ok(s._last("").all[0].name == "Renamed" and s._last("").mine.is_empty(), "a new name counts"); of("Renamed").name = "Alpha"; for i in 5: later(0.5); s.poll()
	ok(coins("Alpha-member-0") == 40 and of("Alpha").medals == [1, 0, 0] and letters("Alpha-member-0").size() == 1, "once, not every day")


## The server stops after the list is written, and before a guild is: the guild is as it was, and gets it now. One that has it gets nothing.
func crash() -> void:
	var g := play(of("Alpha"), 12); play(of("Beta"), 30); s.save(); var path := "%s/clans/%s.json" % [dir, g.id]; var before := FileAccess.get_file_as_string(path); later(5.0); s.poll(); ok(coins("Alpha-member-0") == 70 and coins("Beta-member-0") == 70, "second and first"); down()
	var f := FileAccess.open(path, FileAccess.WRITE); f.store_string(before); f.close(); boot(); ok(coins("Alpha-member-0") == 70 and of("Alpha").medals == [1, 1, 0], "the one from before gets it again"); ok(coins("Beta-member-0") == 70 and of("Beta").medals == [1, 1, 0] and letters("Beta-member-0").size() == 2, "the other does not"); down(); boot(); ok(coins("Alpha-member-0") == 70 and coins("Beta-member-0") == 70, "nor with the next start"); ok(s._last("").all[0].name == "Beta", "and the page still shows the last week")
	down(); for e: String in ["", ".bak"]: DirAccess.remove_absolute(dir + "/league.json" + e)
	boot(); ok(coins("Alpha-member-0") == 70 and s.league.all.is_empty() and FileAccess.file_exists(dir + "/league.json"), "without the file it begins anew, and pays nothing twice")


## The server is off on Monday, or for weeks.
func off() -> void:
	play(of("Gamma"), 8); var had := coins("Gamma-member-0"); var w := week(); down(); later(18.0); boot(); ok(int(s.league.of) == w and int(s.league.week) == week() - 1 and coins("Gamma-member-0") == had + 40 and of("Gamma").medals == [1, 0, 1], "made up for when it starts again: %s" % [s.league])
	ok(coins("Beta-member-0") == 70, "whoever did nothing gets nothing"); later(7.0); s.poll(); ok(coins("Gamma-member-0") == had + 40 and s.league.all.is_empty() and s._last("").is_empty(), "a week in which nobody played has no list")


## One reward for each player: from the guild they were in when the week ended.
func moves() -> void:
	guild("Kilo", 2, 11); guild("Lima", 1, 9); guild("Mike", 1, 7); var x := hi("wanderer-1"); for g: String in ["Kilo", "Lima", "Mike"]: s._join(x, {id = of(g).id, profile = {name = "W"}}, s.now()); if g != "Mike": act(x, "leave")
	play(of("Mike"), 7); later(7.0); s.poll(); ok(coins("wanderer-1") == 20 and letters("wanderer-1").size() == 1, "only where they were in the end: %d" % coins("wanderer-1")); s._join(x, {id = of("Kilo").id, profile = {}}, s.now()); act(x, "leave"); ok(s.players["wanderer-1"].get("mail", []).all(func(m: Dictionary) -> bool: return m.what != "rank"), "whoever leaves is not told of coins that stay behind"); s._join(x, {id = of("Lima").id, profile = {name = "W"}}, s.now()); ok(coins("wanderer-1") == 0 and letters("wanderer-1").is_empty(), "the next guild has nothing for them")
	# somebody who acts in the new week before the list is made
	var g := play(of("Kilo"), 14); var had := coins("Kilo-member-0"); later(7.0); act(hi("Kilo-member-0"), "say", {text = "good morning"}); ok(int(g.chest.n) == 0 and int(g.ended.n) == 14, "the guild is in the new week already"); s.poll(); ok(coins("Kilo-member-0") == had + 40 and int(s.league.all[0].points) == 14, "its points still count for the old one")


## Games from before 0.18 get the coins, and nothing they do not know.
func older() -> void:
	var g := guild("November", 1, 6); var o := hi("old-game-1", 2); s._join(o, {id = g.id, profile = {name = "Old"}}, s.now()); play(g, 6); later(7.0); s.poll(); o.clan = g.id; s._news(o, true); ok(coins("old-game-1") == 40 and letters("old-game-1").size() == 1 and not o.mail.contains("\"rank\""), "an old game: %s" % o.mail); var c := hi("November-member-0"); s._news(c, true); ok(c.mail.contains("\"rank\""), "a new one is told")


## A guild that comes from a PC brings its chests, but no medals, and no points that would win the week.
func brought() -> void:
	var c := hi("mover-0001"); var g := GuildState.found("mover-0001", {name = "Mo"}, "Oscar", 0, 0, s.now()); g.medals = [9, 9, 9]; g.best = 1; g.chest.n = 5000; ok(s._create(c, {clan = JSON.parse_string(JSON.stringify(g.to_dict())), profile = {name = "Mo"}}, s.now()) == "", "it comes in"); g = s.clans[c.clan].g; ok(g.medals == [0, 0, 0] and g.best == 0 and int(g.chest.n) == 15 and g.chests("mover-0001") == 3, "without medals")


## The disk does not take the list: nobody is paid until it is there, and nothing is lost.
func full() -> void:
	var g := play(of("Oscar"), 15); var had := coins("mover-0001"); DirAccess.make_dir_recursive_absolute(dir + "/league.json.tmp"); later(7.0); g.tick(s.now()); print("(two errors about league.json are meant to be here)"); s.poll(); ok(coins("mover-0001") == had and int(g.chest.n) == 0, "not yet, though the week is over in the guild"); s.poll(); DirAccess.remove_absolute(dir + "/league.json.tmp"); s.poll(); ok(coins("mover-0001") == had, "tried once a minute"); later(0.01); s.poll(); ok(coins("mover-0001") == had + 40 and g.medals == [1, 0, 0], "and then it is all there")
	skew += 400.0 * 86400.0; s.skew = skew; s.poll(); later(-400.0); s.poll(); s.poll(); ok(int(s.league.week) == week() - 1, "a clock that was a year ahead does not stop it for a year")


func places() -> void:
	ok([1, 2, 3, 4, 11, 12, 13, 21, 22, 103, 111].map(GuildMarks.place) == ["1st", "2nd", "3rd", "4th", "11th", "12th", "13th", "21st", "22nd", "103rd", "111th"], "places in words"); var g := GuildState.from_dict({id = "a", members = {q = {}}}); ok(GuildRecords.list(g).is_empty(), "no empty rows"); g.won = {"0": 2, "3": 1}; g.best = 2; g.sums.gifts = 1200; ok(GuildRecords.list(g) == [["Raids won", "3"], ["Donations", "1,200"], ["Best week", "2nd place"]], "the records: %s" % [GuildRecords.list(g)])
