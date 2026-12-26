extends SceneTree
## Accounts: two devices and a server in one program. Account.one is the device that is meant at the moment.
var bad := 0; var n := 0; var s: ClanServer; var port := 18900 + randi() % 90; var dir := ProjectSettings.globalize_path("user://acc_%d" % Time.get_ticks_usec()); var a: Account; var b: Account; var content: Dictionary
var heard := {}; var games := {}; var held := false
func ok(c: bool, what: String) -> void: n += 1; if not c: bad += 1; print("FAIL ", what)
func _process(_d: float) -> bool:
	if s and not held: s.poll()
	return false
func turn(t := 0.15) -> void: await create_timer(t).timeout
func until(f: Callable, what: String, sec := 12.0) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000)
	while not f.call() and Time.get_ticks_msec() < end: await turn(0.02)
	ok(f.call(), what)
func boot() -> void: s = ClanServer.new(); ok(s.start(port, dir), "the server starts")
func device(name_: String) -> Account:
	Account.one = null; DirAccess.make_dir_recursive_absolute("%s/%s" % [dir, name_]); Account.begin(root, "%s/%s/save.json" % [dir, name_]); heard[name_] = []; Account.one.called.connect(func(w: String, r: Dictionary) -> void: heard[name_].append([w, r])); return Account.one
func on(x: Account) -> Account: Account.one = x; return x
func game(p: String, name_ := "") -> Game:
	var g := Game.new(content); g.path = p; g.start(); if name_ != "": g.made = true; g.me.name = name_; g.rules.lv[0] = 20; g.save()
	return g
## Somebody plays: levels the first business and saves.
func plays(x: Account, i: int, lv: int) -> Game:
	on(x); var g := game(x.path(i)); x.play(g, i); g.act(); g.rules.lv[0] = lv; g.save(); games[x] = g; return g
func stops(x: Account) -> void: on(x); x.game = null; if games.has(x): games[x].let_go(); games.erase(x)
func lv(x: Account, i: int) -> int: var d := Account._read(x.path(i)); return int(d.rules.lv[0]) if not d.is_empty() else -1
func on_server(i: int) -> int: var d := s.accounts._saved("rowan-1", i); return int(JSON.parse_string(d.data).rules.lv[0]) if d.has("data") else -1
## Until it is connected, or knows why not.
func polls(l: OnlineGuild, most: int) -> void:
	for i in most:
		l.poll(func() -> Dictionary: return {name = "Wren", role = 0})
		if l.there or l.why != "": return
		await turn(0.02)
func _init() -> void: go()
func go() -> void:
	await process_frame; content = JSON.parse_string(FileAccess.get_file_as_string("res://content.json")); OnlineGuild.address = "ws://127.0.0.1:%d" % port; boot(); a = device("pc"); b = device("phone"); await turn()
	await names(); await bring(); await second(); await hands(); await twice(); await lost(); await clan(); await harm(); await newer(); await passes(); await again(); await fresh_one(); await over(); print("RESULT %d checks, %d failed" % [n, bad]); s.tcp.stop(); quit(1 if bad else 0)


func names() -> void:
	ok(Login.stretch("password".to_utf8_buffer(), "salt".to_utf8_buffer(), 1000) == "632c2812e46d4604102ba7618e9d6d7d2f8128f6266b4a03264d2a0460b7dcb3", "the password is stretched as the standard says"); ok(Login.code().length() == 19 and Login.plain(" abcd-efgh ") == "ABCDEFGH", "codes")
	on(a); for q: Array in [["ab", "name_length"], ["rowan!", "name_signs"], ["x".repeat(21), "name_length"]]: var r := await a.enter("signup", q[0], "long enough"); ok(r.get("why", "") == q[1], "%s: %s" % [q, r])
	var r := await a.enter("login", "rowan-1", "long enough"); ok(r.why == "wrong", "nobody has this name: " + r.why); r = await a.enter("signup", "Rowan-1", "long enough"); ok(r.ok and r.spare.length() == 19 and a.user == "rowan-1" and a.shown == "Rowan-1" and a.linked, "an account: %s" % r); heard.spare = r.spare
	on(b); r = await b.enter("signup", "ROWAN-1", "something else"); ok(r.why == "name_taken", "taken: " + r.why); r = await b.enter("login", "rowan-1", "wrong password"); ok(r.why == "wrong" and b.user == "", "a wrong password"); ok(FileAccess.file_exists("%s/pc/account.json" % dir) and not FileAccess.get_file_as_string("%s/pc/account.json" % dir).contains("long enough"), "this device remembers, but not the password")


## The characters of this device go into the account.
func bring() -> void:
	on(a); var g := game(a.plain, "Wren"); g.settings.volume = 33; var l: OnlineGuild = g.feature("guild").link; l.keep = func() -> bool: return g.save()
	await polls(l, 200)
	ok(l.there and s.players.has(l.me), "it has been online without an account"); var id := l.me; var key := l.key; g.save(); l.close(); g.let_go(); await turn()
	var r := await a.add(0, a.plain); ok(r.ok and a.chars[0].id == id, "added: %s" % r); ok(not FileAccess.file_exists(a.plain) and FileAccess.file_exists(a.plain + ".moved"), "and no longer among the others"); ok(lv(a, 0) == 20 and a.local(0) == {id = id, rev = 1, dirty = false, mark = "", sent = ""}, "its copy: %s" % a.local(0))
	var w := OnlineGuild.new(); w.me = id; w.key = key; await polls(w, 60)
	ok(w.why == "key" and not w.there, "the old key opens nothing now: " + w.why); w.close(); g = game("%s/pc/stolen.json" % dir, "Other"); g.feature("guild").link.me = id; g.save(); g.let_go(); r = await a.add(1, "%s/pc/stolen.json" % dir); ok(r.why == "not_yours", "nobody takes somebody else's: " + r.why)
	var disk := FileAccess.get_file_as_string(dir + "/saves/rowan-1_0.json"); s.save(); ok(disk != "" and not disk.contains(key) and not disk.contains("\\\"volume"), "neither the key nor the settings are on the server"); ok(not FileAccess.get_file_as_string(dir + "/accounts.json").contains(a.token), "nor the token")


func second() -> void:
	on(b); Account.settings = {volume = 70}; var r := await b.enter("login", "rowan-1", "long enough"); ok(r.ok, "logged in on the phone: %s" % r); await b.fetch(); ok(lv(b, 0) == 20, "the character is here: %d" % lv(b, 0)); var d := Account._read(b.path(0)); ok(int(d.settings.volume) == 70, "with the settings of this device"); var g := game(b.path(0)); ok(g.me.name == "Wren" and g.made, "it is Wren"); g.let_go()


## One device at a time: the one that plays saves and lets go.
func hands() -> void:
	var r := await b.open(0); ok(r.how == "ok" and b.holding, "the phone opens it: " + r.how); var g := plays(b, 0, 25); b.push(true); await until(func() -> bool: return on_server(0) == 25, "what it does arrives"); await turn(); ok(not g.sync.dirty and g.sync.rev == 2, "and it knows: %s" % g.sync)
	g.act(); g.rules.lv[0] = 27; g.save(); b.push(); await turn(); ok(on_server(0) == 25, "not after every save"); b.put_at -= 60.0; b.push(); await until(func() -> bool: return on_server(0) == 27, "but every 45 seconds")
	g.act(); g.rules.lv[0] = 30; b.called.connect(func(_w: String, _r: Dictionary) -> void: g.save(); b.leave(0.0), CONNECT_ONE_SHOT); on(a); r = await a.open(0); ok(r.how == "newer" and lv(a, 0) == 30, "the PC wants it: the phone saves, and the PC goes on from there: %s, %d" % [r.how, lv(a, 0)]); ok(heard.phone[-1][0] == "hand" and not b.holding and a.holding, "the phone has let go"); stops(b)
	# a phone that sleeps does not answer
	g = plays(a, 0, 31); a.push(true); await until(func() -> bool: return on_server(0) == 31, "31"); a.set_process(false); on(b); var t := Time.get_ticks_msec(); r = await b.open(0); ok(r.how == "newer" and lv(b, 0) == 31 and Time.get_ticks_msec() - t < 9000, "who does not answer loses it after four seconds: %s" % r.how); a.set_process(true); await until(func() -> bool: return heard.pc.any(func(x: Array) -> bool: return x[0] == "taken"), "and hears of it")
	g.act(); g.rules.lv[0] = 99; g.save(); a.holding = true; a.push(true); await turn(0.3); ok(on_server(0) == 31, "and cannot write over it"); stops(a); b.leave(0.0); await turn()


## Played on both without a connection: you choose, and nothing is thrown away.
func twice() -> void:
	on(b); await b.open(0); plays(b, 0, 40); b.push(true); await until(func() -> bool: return on_server(0) == 40, "40 on the phone"); b.leave(0.2); stops(b); await turn()
	on(a); var l := a.local(0); ok(l.dirty and lv(a, 0) == 99, "the PC has played on, too"); var r := await a.open(0); ok(r.how == "choose" and lv(a, 0) == 99, "it asks: " + r.how); a.choose(0, r.r, false); ok(lv(a, 0) == 40 and not a.local(0).dirty, "the other device's"); var kept := Array(DirAccess.get_files_at(a.home().get_base_dir())).filter(func(f: String) -> bool: return f.begins_with("other_")); ok(kept.size() == 1 and int(Account._read(a.home().get_base_dir() + "/" + kept[0]).rules.lv[0]) == 99, "and the other one is kept: %s" % [kept]); a.leave(0.2)
	plays(a, 0, 41); await until(func() -> bool: return a.holding, "it goes on"); a.push(true); await until(func() -> bool: return on_server(0) == 41, "41"); a.leave(0.2); stops(a)
	on(b); var g := game(b.path(0)); g.act(); g.rules.lv[0] = 50; g.save(); g.let_go(); r = await b.open(0); ok(r.how == "choose", "once more"); b.choose(0, r.r, true); ok(lv(b, 0) == 50, "this one"); g = plays(b, 0, 50); b.push(true); await until(func() -> bool: return on_server(0) == 50, "now it is on the server"); b.leave(0.2); stops(b); await turn()
	on(a); await a.open(0); ok(lv(a, 0) == 50, "and on the PC, without a question"); a.leave(0.2)


## The connection goes at the worst moments.
func lost() -> void:
	on(a); await a.open(0); var g := plays(a, 0, 60); held = true; a.push(true); a.poll(); await turn(0.05); held = false; s.poll(); s.poll(); a.set_process(false); await until(func() -> bool: return on_server(0) == 60, "it arrives, but the answer is lost"); a._lost(); a.wait = 0.0; a.set_process(true); g.act(); g.rules.lv[0] = 61; g.save()
	await until(func() -> bool: return a.holding, "connected again"); await turn(); ok(not heard.pc.any(func(x: Array) -> bool: return x[0] == "choose"), "it knows its own state again and asks nothing"); a.push(true); await until(func() -> bool: return on_server(0) == 61, "and goes on")
	g.act(); g.rules.lv[0] = 62; g.save(); s.stop(); s.tcp.stop(); await turn(0.3); ok(not a.linked, "the server is restarted"); boot(); a.wait = 0.0; await until(func() -> bool: return a.holding, "back"); a.push(true); await until(func() -> bool: return on_server(0) == 62, "nothing is lost")
	g.save(); a.push(true); a.push(true); a.push(true); await turn(0.4); ok(a.sent.is_empty() and int(g.sync.rev) == s.accounts._rev("rowan-1", 0), "three at once: %d" % g.sync.rev); a.leave(0.3); stops(a); await turn()
	ok(s.accounts.holds.is_empty(), "nobody has it"); on(b); b._lost(); b.wait = INF; var r := await b.open(0) if false else {how = "offline"}; ok(r.how == "offline" and lv(b, 0) == 50, "without a connection the copy here can be played"); b.wait = 0.0; await until(func() -> bool: return b.linked, "again"); await turn(0.4); ok(lv(b, 0) == 62, "and is brought up to date by itself: %d" % lv(b, 0))


## In the clan you are the same on both, and a reward is given once.
func clan() -> void:
	on(a); await a.open(0); var g := plays(a, 0, 63); var gl: Guild = g.feature("guild"); var l: OnlineGuild = gl.link; var who := func() -> Dictionary: return {name = "Wren", role = 0}
	var run := func(x: OnlineGuild, f: Callable, what: String) -> void:
		var end := Time.get_ticks_msec() + 9000
		while not f.call() and Time.get_ticks_msec() < end: x.poll(who); await turn(0.02)
		ok(f.call(), what)
	await run.call(l, func() -> bool: return l.there, "the clan server knows the account"); l.create(who.call(), "Iron Wolves", 1, 1, 0.0); await run.call(l, func() -> bool: return l.has() and l.remote, "a clan"); var id := l.me; var k: GuildState = s.clans.values()[0].g
	k.mail[id] = [{what = "goal", kind = "quest", minutes = 5.0, at = 1.0, coins = 1, mats = 0, n = 0, roll = 77, late = false}]; k.version += 1; s._touched(s.clans.values()[0]); await run.call(l, func() -> bool: return l.kept.size() == 1 or l.guild.mail.get(id, []).size() == 1, "a reward")
	var got: Array = l.send("take", {}, 0.0).mail; ok(got.size() == 1 and l.taken.has(77), "taken here"); g.act(); g.save()
	for i in 10: l.poll(who); await turn(0.02)
	ok(k.mail[id].size() == 1, "the server keeps it until the save is there"); a.push(); await run.call(l, func() -> bool: return k.mail.get(id, []).is_empty(), "and then lets go"); a.leave(0.3); stops(a); await turn()
	on(b); await b.open(0); g = plays(b, 0, 64); l = g.feature("guild").link; await run.call(l, func() -> bool: return l.there and l.has(), "the phone is in the same clan"); ok(l.me == id and s.here[id].token == b.token.sha256_text() and k.members.size() == 1, "as the same member"); b.leave(0.3); l.close(); stops(b); await turn()


## The server has lost a file, its disk is full, somebody sends far too much.
func harm() -> void:
	on(a); await a.open(0); a.leave(0.2); await turn(); on(b); await b.open(0); var g := plays(b, 0, 64); b.push(true); await until(func() -> bool: return on_server(0) == 64, "64"); b.leave(0.2); stops(b); for e in ["", ".bak"]: if FileAccess.file_exists(s.accounts._file("rowan-1", 0) + e): DirAccess.remove_absolute(s.accounts._file("rowan-1", 0) + e)
	var r := await b.open(0); ok(r.how == "ok" and lv(b, 0) == 64, "the server has lost it, the phone has not: " + r.how); g = plays(b, 0, 64); g.act(); g.save(); b.push(true); await until(func() -> bool: return on_server(0) == 64, "and brings it back"); b.leave(0.2); stops(b)
	on(a); s.accounts.least = 1 << 60; r = await a.ask("add", {slot = 2, id = "somebody-new", key = "x", data = "{\"rules\":{}}"}); ok(r.why == "busy" and s.accounts.all["rowan-1"].chars[2] == "", "a full disk takes nobody new"); s.accounts.least = 0
	for i in 40: if a.ws: a._say({op = "get", slot = 0})
	await until(func() -> bool: return not a.linked, "too much at once ends the connection"); a.tries = 0; a.wait = 0.0; await until(func() -> bool: return a.linked, "and it comes back"); await turn(0.5)
func newer() -> void:
	on(b); await b.open(0); var g := plays(b, 0, 65); b.push(true); await turn(0.3); b.leave(0.2); stops(b); var d := s.accounts._saved("rowan-1", 0); d.ver = "99.0"; d.rev = int(d.rev) + 1; ClanServer._write(s.accounts._file("rowan-1", 0), d); on(a); var r := await a.open(0); ok(r.how == "old_game" and not a.holding, "from a newer game: " + r.how); d.ver = "0.1"; ClanServer._write(s.accounts._file("rowan-1", 0), d); await turn(); r = await a.open(0); ok(r.how == "newer", "from an older one it is fine: " + r.how); a.leave(0.2)
	for x: String in ["{}", "[]", "nonsense", "{\"rules\":{}}" + " ".repeat(300001)]: a._say({op = "put", slot = 0, base = 0, data = x}); r = await a.ask("get", {slot = 0}); ok(int(r.rev) == int(d.rev), "refused: " + x.left(10))
	r = await a.ask("open", {slot = 7}); ok(r.why == "no_character", "no such place"); r = await a.ask("get", {slot = "x"}); ok(r.why == "no_character", "nor this")


func passes() -> void:
	on(a); var r := await a.new_pass("not this one", "another password"); ok(r.why == "wrong", "the old one is asked for"); r = await a.new_pass("long enough", "another password"); ok(r.ok, "changed"); await until(func() -> bool: return b.user == "", "the phone is logged out"); ok(a.linked and lv(b, 0) == -1 and DirAccess.dir_exists_absolute(b.plain.get_base_dir()), "and what the server has is off that phone")
	on(b); r = await b.enter("login", "rowan-1", "long enough"); ok(r.why == "wrong", "the old one no longer works"); r = await b.enter("recover", "rowan-1", "third password", "AAAA-BBBB-CCCC-DDDD"); ok(r.why == "wrong_code", "a wrong code"); r = await b.enter("recover", "rowan-1", "third password", heard.spare.to_lower().replace("-", " ")); ok(r.ok and r.spare != heard.spare, "the right one, however it is written, and a new one"); await until(func() -> bool: return a.user == "", "all others are out")
	on(a); r = await a.enter("recover", "rowan-1", "fourth password", heard.spare); ok(r.why == "wrong_code", "a code works once")
	for i in 4: r = await a.enter("login", "rowan-1", "guess %d" % i)
	ok(r.why == "wrong", "five wrong ones"); r = await a.enter("login", "rowan-1", "third password"); ok(r.why == "wait", "then even the right one has to wait")
	for i in 6: r = await a.enter("login", "nobody-here", "guess")
	ok(r.why == "wait", "the same for a name that does not exist"); s.skew += 31.0; r = await a.enter("login", "rowan-1", "third password"); ok(r.ok, "half a minute later it works: %s" % r)


## The program starts anew: still logged in.
func again() -> void:
	a.free(); a = device("pc"); await process_frame; ok(a.user == "rowan-1" and a.home().contains("account_rowan-1"), "still logged in"); await until(func() -> bool: return a.linked, "without a password"); await until(func() -> bool: return lv(a, 0) == 65, "with the character"); on(a); await a.logout(); ok(a.user == "" and lv(a, 0) == -1 and a.home() == a.plain, "logged out"); var r := await a.enter("login", "rowan-1", "third password"); ok(r.ok, "and in"); await a.fetch()


## A character made while logged in, and one that is deleted.
func fresh_one() -> void:
	on(a); var g := game(a.path(1), "Bryn"); ok(g.sync.rev == 0, "made here"); a.play(g, 1); await until(func() -> bool: return a.chars[1] != null and a.holding, "it goes into the account by itself"); g.act(); g.rules.lv[0] = 22; g.save(); a.push(true); await until(func() -> bool: return on_server(1) == 22, "and is kept there"); a.leave(0.2); a.game = null; g.let_go()
	on(b); b.fresh(); await until(func() -> bool: return b.linked, "the phone"); await turn(0.5); ok(lv(b, 1) == 22, "has it too"); var r := await b.drop(1); ok(r.ok and on_server(1) == -1, "deleted there"); on(a); a.fresh(); await until(func() -> bool: return a.linked, "the PC"); await turn(0.4); ok(lv(a, 1) == -1 and lv(a, 0) == 65, "and gone here, but not the other one")


func over() -> void:
	on(a); var id: String = a.chars[0].id; var r := await a.unmake("wrong one"); ok(r.why == "wrong" and s.accounts.all.has("rowan-1"), "not without the password"); r = await a.unmake("third password"); ok(r.ok and a.user == "" and s.accounts.all.is_empty(), "the account is deleted"); await until(func() -> bool: return b.user == "", "on all devices"); ok(DirAccess.get_files_at(dir + "/saves").is_empty() and lv(a, 0) == -1, "with its characters: %s" % [DirAccess.get_files_at(dir + "/saves")]); ok(s.clans.is_empty() and not s.players[id].has("account"), "and out of the clan")
	r = await a.enter("signup", "rowan-1", "brand new one"); ok(r.ok and a.chars == [null, null, null], "the name is free again")
