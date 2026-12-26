extends "res://dev/winhands.gd"
## Is rude to a town with everything in it: windows of any size, every key, a very fast mouse, and things that end while their page is open.
## godot --headless res://dev/careclick.tscn -- --offscreen --save=user://careclick.json --part=1
var P := "user://careclick.json"
const KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_SPACE, KEY_ENTER, KEY_ESCAPE, KEY_TAB, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_E, KEY_M, KEY_HOME, KEY_END, KEY_PAGEDOWN, KEY_BACKSPACE, KEY_F1, KEY_A]
var part := ""        # --part=1 to 5: all of it takes longer than one run may
var rng := RandomNumberGenerator.new()
func hit(k: Key, down: bool, echo := false) -> void: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down; e.echo = echo; Input.parse_input_event(e)
func dab(at: Vector2) -> void:
	var v := InputEventMouseMotion.new(); v.position = at * main.K; v.global_position = v.position; Input.parse_input_event(v)
	for down in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at * main.K; e.global_position = e.position; Input.parse_input_event(e)
func sound_(what: String) -> void:
	var f := FileAccess.open("user://careclick_at.txt", FileAccess.READ_WRITE if FileAccess.file_exists("user://careclick_at.txt") else FileAccess.WRITE); f.seek_end(); f.store_line("%d ms: %s, %d checks, %d failed" % [Time.get_ticks_msec(), what, n, bad]); f.close()        # so that a run that was stopped says how far it came
	var r: Rules = main.game.rules; ok(is_finite(r.bank) and r.bank >= 0.0 and is_finite(r.life) and is_finite(main.W) and is_finite(main.K) and main.W > 0.0 and main.seen.size.x > 1.0 and is_finite(main.seen.position.x), what + ": the game is sound")
func town(name_: String) -> Game:
	for f in [P, P + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = P; g.start(); g.begin({name = name_, company = "", role = 1, skin = 6, hair = 2, tint = 0, hat = 4, beard = 0, cloak = 4, flame = 7}); g.met.append("grown")
	for q: Dictionary in g.first.goals: g.met.append(q.id)
	for i in 12: g.rules.lv[i] = 60
	g.rules.best = 11; g.rules.life = 1e13; g.rules.bank = 1e12; (g.feature("guild") as Guild).create("Iron Wolves", 1, 1); g.road.append({n = 0, star = 1, cash = 100.0, bags = 0, at = g.now(), first = true, part = 1.0, drops = []}); g.week_n = 1; ok(g.save(), "ready"); return g
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--part="): part = a.trim_prefix("--part=")
	for a in OS.get_cmdline_user_args(): if a.begins_with("--save="): P = a.trim_prefix("--save=")
	rng.seed = 3; town("Wŵŵŵ مرحبا 王王"); await get_tree().process_frame; main = load("res://main.tscn").instantiate(); main.slot = -1; main.inside = true; get_parent().add_child(main); get_tree().current_scene = main; await wait(1.2); var g: Game = main.game; var w: Window = main.get_window(); g.feature("events").next = 1e9; ok(g.loaded, "loaded")
	if part in ["", "1"]: await windows(w)
	if part in ["", "2"]: await mouse()
	if part in ["", "3"]: await endings()
	if part in ["", "4"]: await won()
	if part in ["", "5"]: await around()
	await wait(0.5); print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)


func windows(w: Window) -> void:
	for z: Vector2i in [Vector2i(320, 200), Vector2i(65, 65), Vector2i(960, 560), Vector2i(200, 2000), Vector2i(3840, 2160), Vector2i(7680, 1080), Vector2i(1280, 720)]:
		w.size = z
		for k: String in ["yard", "company", "raid", "gear", "goals", "settings"]: main._go(k); if k in ["raid", "settings"]: main._do("set", ["ui", 0 if k == "raid" else 2])
		await get_tree().process_frame
		sound_("window %s" % z)
	for i in 25: w.size = Vector2i(rng.randi_range(300, 2600), rng.randi_range(200, 1500)); await get_tree().process_frame
	w.size = Vector2i(1280, 720); main._do("set", ["ui", 1]); main._close_page(); await wait(0.6); await shape("after many sizes")
	# every key, then all at once, then held down
	for k in KEYS: await key(k)
	for i in 240: hit(KEYS[rng.randi() % KEYS.size()], rng.randf() < 0.6, rng.randf() < 0.3); if i % 3 == 0: await get_tree().process_frame
	for k in KEYS: hit(k, false)
	await wait(0.3); sound_("many keys")


func mouse() -> void:
	var g: Game = main.game
	# a mouse that clicks everywhere, forty times on every page
	for k: String in ["yard", "company", "raid", "gear", "goals", "settings"]:
		main._go(k); await wait(0.1)
		for i in 40:
			if not is_instance_valid(main) or not main.is_inside_tree(): main = get_tree().current_scene; await wait(0.5); g = main.game
			var at := Vector2(rng.randf() * main.W, 60.0 + rng.randf() * (main._tall() - 60.0)); var on := get_viewport().gui_get_hovered_control(); if on is LinkButton or on is Button and (on as Button).text in ["Open save folder", "Save folder", "Quit", "Open folder"]: continue
			dab(at); if i % 4 == 0: await get_tree().process_frame
		sound_("clicks on " + k)
	await wait(0.5); main = get_tree().current_scene; g = main.game
	while not main.big: main._do("set", ["strip", false]); await settled(); main = get_tree().current_scene; g = main.game
	for i in 80:
		if main.watching.is_empty(): break
		if main.world.show_: main.world.show_.finish()
		if main.pop.visible: main.pop.shut()
		await wait(0.1)
	main.pop.shut(); main._close_page(); await wait(0.3)


func endings() -> void:
	var g: Game = main.game
	# the clan is gone while its page is open, on every tab
	var guild: Guild = g.feature("guild")
	for t: String in ["home", "hall", "members", "chat", "shop", "log", "find"]:
		if not guild.has(): guild.create("Iron Wolves", 1, 1)
		main._go("company"); await wait(0.15); var p: Array = main.panels.find_children("*", "GuildPage", true, false); if p.is_empty(): ok(false, "the guild page"); continue
		if p[-1].words is Dictionary and p[-1].words.has(t): await click(mid(p[-1].words[t])); await wait(0.1)
		guild.link.guild = null; guild.link.changed.emit(); await wait(0.4); sound_("no guild on " + t)
	if not guild.has(): guild.create("Iron Wolves", 1, 1)
	# a prestige with a page open, and keys during it
	for k: String in ["company", "gear", "yard"]:
		main._go(k); await wait(0.1); g.rules.life = maxf(g.rules.life, g.prestige_need() * 1.01); g.rules.bank = 1e14; main._do("rebuild", null); await get_tree().process_frame; for i in 6: await key(KEYS[i])
		await key(KEY_ESCAPE); await wait(0.4); main.pop.shut(); sound_("prestige on " + k)


func won() -> void:
	var g: Game = main.game; var guild: Guild = g.feature("guild")
	# a raid is won while another page is open
	var raid: Raid = g.feature("raid"); main._go("gear"); await wait(0.1); guild.state().raid_week = -1; ok(raid.start(raid.target()), "a raid"); for b in 3: if raid.phase() == "prepare": raid.state()._bring(guild.link.me, b, 9999, g.now())
	raid.state().raid.hp = 1.0; main._go("gear"); main._do("attack", null); await wait(0.2); ok(not main.watching.is_empty(), "won with the equipment open"); for i in 60: hit(KEYS[rng.randi() % KEYS.size()], i % 2 == 0); dab(Vector2(rng.randf() * main.W, rng.randf() * main._tall())); await get_tree().process_frame
	for i in 100:
		if main.watching.is_empty(): break
		if main.world.show_: main.world.show_.finish()
		if main.pop.visible: main.pop.shut()
		await wait(0.1)
	ok(main.watching.is_empty(), "and back in the town"); await wait(1.0); main.pop.shut()
	sound_("a raid won")


func around() -> void:
	var g: Game = main.game
	# the strip and back, quickly, and leaving for the title in the middle of something
	for i in 3: main._do("set", ["strip", true]); await settled(); main = get_tree().current_scene; for k in KEYS: await key(k); main = get_tree().current_scene; if not main.big: main._do("set", ["strip", false]); await settled(); main = get_tree().current_scene
	ok(main.big, "back in the window"); g = main.game; main._go("raid"); main._do("shifts", null); main._gather(); main._do("leave", null); await settled(); main = get_tree().current_scene; ok(main.front != null and not main.inside, "at the title")
	for i in 40: dab(Vector2(rng.randf() * main.W, rng.randf_range(0.0, 0.75) * main._tall())); if i % 3 == 0: await get_tree().process_frame
