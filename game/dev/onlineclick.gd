extends "res://dev/guildclick.gd"
## The Clan page with the clan server behind it and a second player, with a real mouse: godot --headless res://dev/onlineclick.tscn -- --offscreen --save=user://onlineclick.json
var s: ClanServer; var ben: OnlineGuild; var on := false
func _process(_d: float) -> void:
	if s: s.poll()
	if on: ben.poll(func() -> Dictionary: return {name = "Ben", role = 1, look = {skin = 1}, room = 0, power = [30, 30, 30], worn = [0, 0, 0], can = []})
func till(f: Callable, what: String) -> void:
	for i in 60:
		if f.call(): break
		await wait(0.1)
	ok(f.call(), what)
func boot(port: int) -> void: s = ClanServer.new(); ok(s.start(port, "user://onlineclick"), "the server")
func gone(dir: String) -> void:
	for f in DirAccess.get_files_at(dir): DirAccess.remove_absolute(dir + "/" + f)
func _ready() -> void:
	for f in ["user://onlineclick.json", "user://onlineclick.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	gone("user://onlineclick/clans"); gone("user://onlineclick"); var port := 18999; OnlineGuild.address = "ws://127.0.0.1:%d" % port
	(load("res://main.gd") as GDScript).set("inside", true); await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.8)
	g = main.game; gl = g.feature("guild"); g.made = true; g.me.name = "Rowan"; g.me.role = 0; g.clicks = 40; g.met.append("grown"); g.feature("events").next = 1e9; for k in 4: g.rules.lv[k] = [22, 14, 9, 3][k]
	g.rules.best = 3; g.boosts(); main.world.set_yard(main._owned(), true); main._people(); main._week(); await wait(1.0)
	# the server is not there yet
	await click(mid(main.icons.company)); await wait(0.4); ok(page().tab == "find" and says("No connection to other clans"), "without the server it says so"); await fits("no connection"); await push("Create your own clan"); await click(mid(form().go)); await wait(0.5); ok(gl.has() and not (gl.link as OnlineGuild).remote, "a clan on this PC")
	await turn("members"); ok(but("Move this clan online") == null, "which cannot move yet"); boot(port); ben = OnlineGuild.new(); ben.me = "player-Ben"; on = true; (gl.link as OnlineGuild).wait = 0.0
	await till(func() -> bool: return gl.link.online() and ben.there, "connected"); await till(func() -> bool: return but("Move this clan online") != null, "now it can"); await fits("moving"); await push("Move this clan online"); await till(func() -> bool: return (gl.link as OnlineGuild).remote, "it is online"); await till(func() -> bool: return page().told.text == "Your clan is online.", "and says so: " + page().told.text); ok(but("Move this clan online") == null and says("Other players can find your clan"), "nothing left to move"); await fits("online, alone")
	# inviting
	var send := func(n_: String) -> void: var f: LineEdit = page().find_children("*", "LineEdit", true, false).filter(func(x: LineEdit) -> bool: return x.is_visible_in_tree())[0]; await click(mid(f)); f.text = n_; await key(KEY_ENTER)
	await push("Invite a player"); await wait(0.3); await send.call("Nobody Here"); await till(func() -> bool: return page().told.text == "No player has that name.", "nobody by that name: " + page().told.text); await push("Invite a player"); await wait(0.3); await send.call("ben"); await till(func() -> bool: return ben.called.size() == 1, "Ben has the invitation"); ok(page().told.text == "Invitation sent.", "said: " + page().told.text)
	ben.join(ben.called[0].id, {name = "Ben", role = 1}, 0); await till(func() -> bool: return st().members.size() == 2 and says("Ben"), "Ben is on the list"); await fits("two members"); await turn("chat"); ben.send("say", {text = "Hello Rowan"}, ben.now(g.now())); await till(func() -> bool: return says("Hello Rowan"), "Ben's message comes"); var talk := page().body as GuildChat; await click(mid(talk.field)); await write("Hi Ben"); await key(KEY_ENTER); await till(func() -> bool: return ben.guild.chat[-1].text == "Hi Ben", "and the answer goes"); await fits("the chat of two")
	# the server is gone for a while
	s.stop(); s.tcp.stop(); s = null; await till(func() -> bool: return page().told.text == "No connection. Trying again…", "it says that there is no connection: " + page().told.text); await click(mid(talk.field)); await write("lost"); await key(KEY_ENTER); await wait(0.2); ok(talk.field.text == "lost" and page().told.text == "No connection to the clan server.", "what you wrote stays: %s, %s" % [talk.field.text, page().told.text]); await fits("no connection in a clan")
	boot(port); (gl.link as OnlineGuild).wait = 0.0; ben.wait = 0.0; await till(func() -> bool: return gl.link.online(), "back"); await wait(5.2); ok(page().told.text == "", "and no longer says so: " + page().told.text)
	main._go("settings"); await wait(0.3); await push("Game"); ok(says("Clan server: connected"), "the settings say so too"); await fits("settings, online"); main._go("company"); await wait(0.4)
	# out, and looking for one
	ben.send("leave", {}, 0.0); await till(func() -> bool: return st().members.size() == 1, "Ben has left"); ben.create({name = "Ben", role = 1}, "Silver Oak", 1, 1, 0); await till(func() -> bool: return ben.has(), "with a clan of his own"); gl.act("leave", {}); await till(func() -> bool: return page().tab == "find" and says("Silver Oak"), "Rowan finds it"); await fits("finding"); await push("Join"); await till(func() -> bool: return gl.has() and st().name == "Silver Oak" and home() != null, "and joins with one click")
	print("RESULT %d checks, %d failed" % [n, bad]); s.stop(); get_tree().quit(1 if bad else 0)
