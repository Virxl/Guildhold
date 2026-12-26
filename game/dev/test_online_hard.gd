extends SceneTree
## What somebody with a changed game might send to the clan server, and what must not go wrong when it stops at a bad moment. Without a network: the requests go straight in.
var s := ClanServer.new(); var K := "k".repeat(40); var bad := 0; var n := 0; var dir := ProjectSettings.globalize_path("user://hard_%d" % Time.get_ticks_usec())
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
func hi(id: String, name_: String, level := 2) -> ClanServer.Conn:
	var c := ClanServer.Conn.new(); s._hello(c, {v = 1, id = id, key = K, profile = {name = name_, role = 0}, level = level}, s.now()); return c
func act(c: ClanServer.Conn, op: String, a := {}) -> void: s._act(c, {q = 1, op = op, a = a}, s.now())
func order(a: Array) -> String: return s.admin.order(s, a)
func who(x: String) -> Dictionary: return {profile = {name = x}}
func boot() -> void: s = ClanServer.new(); ok(s.start(18470, dir), "it starts")
func down() -> void: s.save(); s.tcp.stop()
func ms(f: Callable) -> float: var t := Time.get_ticks_usec(); f.call(); return (Time.get_ticks_usec() - t) / 1000.0
func _init() -> void: boot(); ids(); words(); moved(); barred(); owner(); reports(); chests_twice(); ranking(); crash_and_pay(); older(); asks(); crash(); s.tcp.stop(); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)


func ids() -> void:
	for id: String in ["#troll-id-1", "victim-ann x", "abcdefgh\nzzz", "abcdefgh\u001b[2J", "../../../etc", "abcd.efgh", "\u0430bcdefgh", "short", "x".repeat(65), ""]: ok(hi(id, "Troll").who == "" and not s.players.has(id), "no such id: " + id.c_escape())
	for id: String in ["%08x%08x" % [randi(), int(Time.get_unix_time_from_system())], "player-Ann_2", "ABCDEFGH"]: ok(hi(id, "Real").who == id, "but " + id)
	var c := hi("renamer-1", "Mia"); var had := s.names.size(); for i in 50: s._name("renamer-1", {name = "Mia%d" % i})
	ok(s.names.size() == had and not s.names.has("mia") and s.names.has("mia49"), "old names are forgotten: %d, %d" % [had, s.names.size()]); s._create(c, {name = "Solo"}.merged(who("Mia")), s.now()); var old := c; var c2 := hi("renamer-1", "Mia"); s.conns = [old, c2]; old.clan = c2.clan; act(c2, "leave"); s._tick(s.now()); s._news(old); ok(s.clans.is_empty(), "an old connection to a guild that is gone does no harm"); s.conns.clear()


func words() -> void:
	var a := hi("leader-01", "Lea"); s._create(a, {name = "Open house"}.merged(who("Lea")), s.now()); var g: GuildState = s.clans[a.clan].g; var long := ms(func() -> void: act(a, "say", {text = "s".repeat(1000000)}))
	ok(long < 250.0 and g.chat[-1].text.length() == 200, "a million letters: %.0f ms" % long); long = ms(func() -> void: for x: String in ["name", "about", "notice"]: act(a, "edit", {x: "s ".repeat(300000)})); ok(long < 400.0, "in names and notices: %.0f ms" % long); g.name = "Open house"
	g.members["leader-01"].talk.clear(); act(a, "say", {text = "motherfu\u200bcker and sh\u00adit"}); ok(g.chat[-1].text == "mother****er and ****", "signs nobody sees do not help: " + g.chat[-1].text); act(a, "edit", {about = "a f\u200buck b"}); ok(g.about == "a **** b", "nor there: " + g.about)
	g.members["leader-01"].talk.clear(); for i in 4: act(a, "say", {text = "hello %d" % i})
	var size := g.chat.size(); long = ms(func() -> void: for i in 50: act(a, "say", {text = "f u ".repeat(50)})); ok(g.chat.size() == size, "too many at once"); print("50 refused lines: %.1f ms" % long)
	var b := hi("silent-01", "Sid"); ok(order(["silence", "silent-01", "2"]).begins_with("Sid can write"), "silenced"); ok(s._create(b, {name = "My insult"}.merged(who("Sid")), s.now()) == "silenced", "and founds no guild"); ok(s._create(b, {clan = GuildState.found("silent-01", {name = "Sid"}, "Insult", 1, 1, s.now()).to_dict()}.merged(who("Sid")), s.now()) == "silenced" and b.clan == "", "nor brings one"); order(["unsilence", "silent-01"]); ok(s._create(b, {name = "Later"}.merged(who("Sid")), s.now()) == "", "later they can"); act(b, "leave")


func moved() -> void:
	var c := hi("attacker1", "Bad"); hi("victim-ann", "Ann"); var g := GuildState.found("attacker1", {name = "Bad"}, "Nice guild", 0, 0, s.now()); var t := s.now(); g.notice = {text = "Signed", name = "Ann", at = t}
	for q: Array in [["victim-ann", "Ann", "I hate you", "say"], ["attacker1", "Ann", "mine", "say"], ["", "Ann", "nobody", "say"], ["victim-ann", "Ann", "", "joined"]]: g._line({what = q[3], who = q[0], name = q[1], rank = "", text = q[2], k = 0, n = 1, at = t})
	g.log_ = [{who = "victim-ann", name = "Ann", what = "left", k = 0, n = 1, at = t}, {who = "attacker1", name = "Ann", what = "gave", k = 0, n = 1, at = t}]; var d: Dictionary = JSON.parse_string(JSON.stringify(g.to_dict())); var big: Dictionary = d.duplicate(true); big.mail = {attacker1 = [{what = "shop", kind = "z".repeat(200000), roll = 1}]}
	ok(s._create(c, {clan = big}.merged(who("Bad")), t) == "unknown" and c.clan == "" and s.players.attacker1.moved == 0.0, "a guild that is far too big does not come in"); ok(s._create(c, {clan = d}.merged(who("Bad")), t) == "", "an ordinary one does"); g = s.clans[c.clan].g
	ok(g.chat.filter(func(e: Dictionary) -> bool: return e.what == "say").map(func(e: Dictionary) -> String: return e.text) == ["mine"] and g.chat.all(func(e: Dictionary) -> bool: return e.who in ["attacker1", ""] and e.name in ["Bad", ""]) and g.log_.all(func(e: Dictionary) -> bool: return e.who in ["attacker1", ""] and e.name in ["Bad", ""]) and g.notice.name == "Bad", "without a word of anybody else: %s %s %s" % [g.chat, g.log_, g.notice]); ok(s._report(c, {kind = "player", id = "victim-ann", why = "hate"}, t) == "not_there", "so nobody can be reported for it")
	d.mail = {attacker1 = range(900).map(func(i: int) -> Dictionary: return {what = "shop", kind = "x".repeat(500), roll = i})}; d.given = [{}]; for i in 3000: d.given[0]["p%d" % i] = 1
	g = GuildState.from_dict(d); ok(g.mail.attacker1.size() == 400 and g.mail.attacker1[0].kind.length() == 40 and g.given[0].size() <= 1000, "lists have an end"); act(c, "leave")


func barred() -> void:
	var a := hi("host-0001", "Hana"); var x := hi("griefer-1", "Grief"); s._create(a, {name = "Open door"}.merged(who("Hana")), s.now()); var k: ClanServer.Clan = s.clans[a.clan]; var id := a.clan; act(a, "say", {text = "hello all"}); ok(s._join(x, {id = id}.merged(who("Grief")), s.now()) == "", "in"); act(a, "remove", {who = "griefer-1"})
	ok(s._join(x, {id = id}.merged(who("Grief")), s.now()) == "barred" and s._ask(x, {id = id}.merged(who("Grief")), s.now()) == "barred" and GuildState.data.why.has("barred"), "whoever was removed cannot come straight back"); ok(GuildState.from_dict(JSON.parse_string(JSON.stringify(k.g.to_dict()))).barred.has("griefer-1"), "also after a new start"); ok(s._invite(a, {name = "Grief"}, s.now()) == "" and s._join(x, {id = id}.merged(who("Grief")), s.now()) == "" and k.g.barred.is_empty(), "unless they are invited")
	act(a, "remove", {who = "griefer-1"}); k.g.tick(s.now() + 86401.0); ok(k.g.barred.is_empty(), "or after a day")
	for i in 60: s._join(x, {id = id}.merged(who("Grief")), s.now()); act(x, "leave")
	ok(k.g.chat.filter(func(e: Dictionary) -> bool: return e.who == "griefer-1" and e.what == "joined").size() == 1 and k.g.chat.any(func(e: Dictionary) -> bool: return e.text == "hello all"), "coming and going makes one line"); for i in 150: var y := "crowd-%04d" % i; hi(y, "C%d" % i); k.g.act(y, "join", {name = "C%d" % i}, s.now()); k.g.act(y, "leave", {}, s.now())
	ok(k.g.chat.any(func(e: Dictionary) -> bool: return e.text == "hello all") and k.g.chat.size() <= 100, "a crowd does not push out the chat either: %d" % k.g.chat.size()); s._touched(k)


func owner() -> void:
	hi("red-player-1", "Red"); hi("red-player-2", "Red Fox"); ok(order(["ban", "Red", "Fox"]).begins_with("Too many words") and s.banned.is_empty(), "a name without quotes bans nobody"); ok(order(["ban", "Red Fox"]) == "Red Fox is banned." and s.banned.keys() == ["red-player-2"], "with quotes the right one"); ok(order(["rename", "red-player-1", "New", "Name"]).begins_with("Too many") and order(["status", "x"]).begins_with("Too many") and order(["done", "99"]) == "No report 99." and order(["done", "0"]) == "No report 0.", "nothing by accident")
	var l := hi("boss-0001", "Bo"); var m := hi("mate-0001", "Mo"); var o := hi("mate-0002", "Ma"); s._create(l, {name = "Led"}.merged(who("Bo")), s.now()); for q: ClanServer.Conn in [m, o]: s._join(q, {id = l.clan}.merged(who(s.players[q.who].name)), s.now())
	var id := l.clan; var g: GuildState = s.clans[id].g; act(l, "promote", {who = "mate-0002"}); g._send(["boss-0001"], {what = "goal", kind = "quest", minutes = 5.0, at = s.now(), coins = 1}); ok(order(["ban", "boss-0001"]) == "Bo is banned." and g.leads("mate-0002") and g.members.size() == 2 and s.players["boss-0001"].clan == "" and s.players["boss-0001"].mail.size() == 1, "a banned leader leaves the guild to an officer, and keeps what was theirs"); order(["unban", "boss-0001"]); ok(s._join(hi("boss-0001", "Bo"), {id = id}.merged(who("Bo")), s.now()) == "", "and can come back later")
	var z := hi("alone-0001", "Al"); s._create(z, {name = "Alone"}.merged(who("Al")), s.now()); id = z.clan; order(["ban", "alone-0001"]); ok(s.clans.has(id) and s.clans[id].g.entry == "closed", "a guild of one stays, but nobody can join it"); order(["unban", "alone-0001"])
	ok(s.admin._safe("a\u001b[2Jb\u202ec\nd") == "a?[2Jb?c\nd", "nothing in an answer can play tricks with the window")


func reports() -> void:
	var a := hi("teller-01", "Tess"); var k: String = s.clans.keys().filter(func(x: String) -> bool: return s.clans[x].g.name == "Led")[0]; ok(s._report(a, {kind = "clan", id = k, why = "name"}, s.now()) == "", "a report"); var c := hi("clash-001", "r1"); s._create(c, {name = "r1"}.merged(who("r1")), s.now()); order(["rename-clan", "r1", "Clean name"]); ok(s.clans[k].g.name == "Clean name" and s.clans[c.clan].g.name == "r1", "r1 is what report 1 is about, whoever has that name"); ok(s.admin.player(s, "r1") == str(s.admin._reports(s, true)[0].who) and order(["ban", "r7"]) == "No report 7.", "a player too")
	for i in 5: s.admin.keep(s, s.admin._reports(s, true)[0].duplicate().merged({n = s.admin.last + 1}, true))
	ok(s.admin.last == 6 and order(["done", "2"]) == "Report 2 is closed." and order(["done", "2"]).ends_with("already.") and order(["done", "7"]) == "No report 7.", "closed once"); s.admin.most = 100; for i in 2: s.admin.keep(s, s.admin._reports(s, true)[0].duplicate().merged({n = s.admin.last + 1}, true))
	ok(FileAccess.file_exists(dir + "/reports_1.jsonl") and FileAccess.file_exists(dir + "/reports_2.jsonl") and s.admin._reports(s).map(func(r: Dictionary) -> int: return int(r.n)) == [1, 3, 4, 5, 6, 7, 8], "what is open stays open when the file is put aside: %s" % [s.admin._reports(s).map(func(r: Dictionary) -> int: return int(r.n))]); s.admin.most = s.admin.MOST
	s.admin.in_hour = s.admin.AN_HOUR; ok(s._report(c, {kind = "clan", id = k, why = "name"}, s.now()) == "busy" and s.admin.last == 8, "not without end in an hour"); s.admin.in_hour = 0; for i in 8: order(["done", str(i + 1)])
	down(); DirAccess.remove_absolute(dir + "/reports.jsonl"); boot(); ok(s.admin.last == 8, "numbers are never used again")


func crash() -> void:
	var a := hi("keeper-01", "Kai"); s._create(a, {name = "Kept"}.merged(who("Kai")), s.now()); var id := a.clan; s.save(); act(a, "say", {text = "later"}); s.save(); var f := "%s/clans/%s.json" % [dir, id]; ok(FileAccess.file_exists(f + ".bak") and FileAccess.file_exists(f), "a file and its copy"); down(); DirAccess.remove_absolute(f); DirAccess.rename_absolute(dir + "/players.json", dir + "/players.json.bak"); boot()
	ok(s.clans.has(id) and s.players.has("keeper-01") and s.players["keeper-01"].clan == id and s.clans[id].g.name == "Kept", "with only the copies left nothing is lost"); s.clans[id].dirty = true; s.players_dirty = true; down(); ok(FileAccess.file_exists(f) and FileAccess.file_exists(dir + "/players.json"), "and the files are back"); var g := FileAccess.open(f, FileAccess.WRITE); g.store_string("{half"); g.close(); boot(); ok(s.clans.has(id), "a broken file too")
	act(hi("keeper-01", "Kai"), "leave"); s.save(); ok(not FileAccess.file_exists(f) and not FileAccess.file_exists(f + ".bak"), "a guild that has ended leaves nothing"); down(); boot(); ok(not s.clans.has(id), "and does not come back")
	s.save(); s.tcp.stop(); g = FileAccess.open(dir + "/players.json", FileAccess.WRITE); g.store_string("x"); g.close(); g = FileAccess.open(dir + "/players.json.bak", FileAccess.WRITE); g.store_string("x"); g.close(); s = ClanServer.new(); ok(not s.start(18470, dir), "without a readable list of players it does not start")


func letter(x: String, minutes: float) -> int: var g: GuildState = s.clans[s.players[x].clan].g; g._send([x], {what = "raid", n = 0, minutes = minutes, at = s.now()}); g.version += 1; s._touched(s.clans[g.id]); return int(g.mail[x][-1].roll)
func gets(c: ClanServer.Conn) -> Array: s._news(c, true); return s._mail(c.who, s.clans[c.clan]).map(func(m: Dictionary) -> int: return int(m.roll)) if c.clan != "" else s.players[c.who].get("mail", []).map(func(m: Dictionary) -> int: return int(m.roll))
## The server stops between writing the players and the clan: the same chest comes again, and is known.
func crash_and_pay() -> void:
	var a := hi("payer-0001", "Pia"); var b := hi("payer-0002", "Per"); s._create(a, {name = "Payers"}.merged(who("Pia")), s.now()); s._join(b, {id = a.clan}.merged(who("Per")), s.now()); var id := a.clan; var g: GuildState = s.clans[id].g; g.chest.n = 5; g.members["payer-0002"].week_points = 3; g.version += 1; s._touched(s.clans[id]); s.save(); var file := FileAccess.get_file_as_string("%s/clans/%s.json" % [dir, id])
	act(a, "remove", {who = "payer-0002"}); var one := gets(b); ok(one.size() == 1, "removed, with a chest"); s._took("payer-0002", one); ok(gets(b).is_empty(), "taken"); down(); var f := FileAccess.open("%s/clans/%s.json" % [dir, id], FileAccess.WRITE); f.store_string(file); f.close(); boot(); a = hi("payer-0001", "Pia"); b = hi("payer-0002", "Per"); ok(b.clan == id and s.clans[id].g.chests("payer-0002") == 0, "the guild is a little older, but the player has had this chest")
	act(b, "chest"); ok(gets(b).is_empty(), "asked again it gives nothing"); act(a, "remove", {who = "payer-0002"}); ok(gets(b).is_empty() and not s.players["payer-0002"].has("mail"), "nor does leaving")


## Everybody may open the weekly chests, but nobody the same one again in another guild.
func chests_twice() -> void:
	var a := hi("chest-0001", "Una"); var b := hi("chest-0002", "Ugo"); var c := hi("chest-0003", "Ute"); s._create(a, {name = "First Box"}.merged(who("Una")), s.now()); s._create(b, {name = "Other Box"}.merged(who("Ugo")), s.now()); var one := a.clan; var two := b.clan
	s.clans[one].g.chest.n = 10; s.clans[two].g.chest.n = 15
	s._join(c, {id = one}.merged(who("Ute")), s.now()); ok(s.clans[one].g.chests("chest-0003") == 2, "somebody new may open both"); act(c, "chest"); ok(s.clans[one].g.chests("chest-0003") == 0, "opened")
	act(c, "leave"); s._join(c, {id = two}.merged(who("Ute")), s.now()); ok(c.clan == two and s.clans[two].g.chests("chest-0003") == 1, "in another guild only the third is left: %d" % s.clans[two].g.chests("chest-0003"))
	act(c, "leave"); s._create(c, {name = "Third Box"}.merged(who("Ute")), s.now()); var g: GuildState = s.clans[c.clan].g; g.chest.n = 15; ok(g.chests("chest-0003") == 0, "nor in a guild of their own"); g._roll(s.now() + 7.0 * 86400.0); g.chest.n = 15; ok(g.chests("chest-0003") == 3, "but again next week")


## The list of the week: who did most stands first, a guild without points is not in it, and one far behind learns its place.
func ranking() -> void:
	var a := hi("rank-00001", "Ray"); for i in 25: var x := hi("ranker-%04d" % i, "Rex"); s._create(x, {name = "Ranked %d" % i}.merged(who("Rex")), s.now()); s.clans[x.clan].g.chest.n = 200 - i; if i == 3: s.clans[x.clan].g.week -= 1
	s.ranked_at = -INF; s._ranking(a, s.now()); ok(s.ranked[0].name == "Ranked 0" and s.ranked[0].points == 200 and s.ranked[0].place == 1 and s.ranked[3].name == "Ranked 4", "in order, and none that has not played this week"); ok(s.ranked.all(func(x: Dictionary) -> bool: return x.points > 0 and not x.has("renown") and not x.has("notice")), "only those with points, and nothing private")
	var last: Dictionary = s.ranked.filter(func(x: Dictionary) -> bool: return x.name == "Ranked 24")[0]; ok(last.place == 24, "the last has its place"); s.clans[last.id].g.chest.n = 900; s._ranking(a, s.now()); ok(s.ranked[0].name == "Ranked 0", "kept for a moment"); s._ranking(a, s.now() + 30.0); ok(s.ranked[0].name == "Ranked 24", "and then counted again")
	for i in 25: act(s.here["ranker-%04d" % i], "leave")


## A 0.14 game forgets what it has taken when it leaves. What was sent and not confirmed comes once more, not for ever, and what never arrived is not lost.
func older() -> void:
	var a := hi("inn-000001", "Ina"); s._create(a, {name = "The Inn"}.merged(who("Ina")), s.now()); var o := hi("older-0001", "Olaf", 1); var into := func() -> void: s.clans[a.clan].g.barred.clear(); s._join(o, {id = a.clan}.merged(who("Olaf")), s.now())
	into.call(); var r := letter("older-0001", 60.0); ok(gets(o) == [r], "sent"); act(a, "remove", {who = "older-0001"}); into.call(); ok(gets(o) == [r], "it may not have arrived: it comes once more"); act(o, "leave"); for i in 4: into.call(); ok(gets(o).is_empty(), "but only once"); act(o, "leave")
	into.call(); r = letter("older-0001", 61.0); act(o, "leave"); for i in 3: down(); boot(); a = hi("inn-000001", "Ina"); o = hi("older-0001", "Olaf", 1)
	ok(s.players["older-0001"].mail.size() == 1, "what was never sent waits"); into.call(); ok(gets(o) == [r], "and comes"); act(o, "take", {rolls = [r]}); act(o, "leave"); into.call(); ok(gets(o).is_empty() and not s.players["older-0001"].has("again"), "confirmed, it is done")
	r = letter("older-0001", 62.0); gets(o); act(o, "leave"); into.call(); gets(o); s.here.erase("older-0001"); o = hi("older-0001", "Olaf", 2); ok(gets(o) == [r], "with the new game on the way it is still there"); act(o, "take", {rolls = [r]}); act(o, "leave"); ok(gets(o).is_empty(), "and then settled")
	o = hi("older-0002", "Olga", 1); s._join(o, {id = a.clan}.merged(who("Olga")), s.now()); act(a, "mute", {who = "older-0002"}); ok(s._known(o, "muted") == "rank" and s._known(a, "muted") == "muted" and s._known(o, "barred") == "closed" and s._known(o, "slow") == "slow", "reasons an older game has words for"); act(a, "remove", {who = "older-0002"}); ok(s._known(o, "silenced") == "busy", "without a guild too")
	ok(float(s._card(s.clans[a.clan], s.now(), "older-0002").barred) == 86400.0 and not s._card(s.clans[a.clan], s.now(), "payer-0001").has("barred"), "the list says who cannot come back yet")


func asks() -> void:
	var a := hi("door-00001", "Dora"); var x := hi("knock-0001", "Knut"); for i in 5: var y := hi("host-%05d" % i, "Host%d" % i); s._create(y, {name = "Host %d" % i}.merged(who("Host%d" % i)), s.now()); s.clans[y.clan].g.entry = "ask"; ok(s._ask(x, {id = y.clan}.merged(who("Knut")), s.now()) == "", "asked")
	s._create(a, {name = "Door"}.merged(who("Dora")), s.now()); s.clans[a.clan].g.entry = "ask"; ok(s._ask(x, {id = a.clan}.merged(who("Knut")), s.now()) == "asked_many", "five are enough"); s.skew = 15 * 86400.0; ok(s._ask(x, {id = a.clan}.merged(who("Knut")), s.now()) == "" and s.asked["knock-0001"].size() == 1, "after two weeks the old ones are gone, also where nobody plays"); s.skew = 0.0
	var b := hi("door-00002", "Dirk"); var k: ClanServer.Clan = s.clans[a.clan]; k.g.entry = "open"; s._join(b, {id = a.clan}.merged(who("Dirk")), s.now()); act(a, "promote", {who = "door-00002"}); var z := hi("guest-0001", "Gus"); s._invite(a, {name = "Gus"}, s.now()); ok(k.by["guest-0001"].contains("door-00001"), "invited by one"); s._invite(b, {name = "Gus"}, s.now()); ok(k.by["guest-0001"].contains("door-00002") and k.g.invited["guest-0001"].by == "Dirk" and z.clan == "", "and by another")
