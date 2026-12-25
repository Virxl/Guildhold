extends "res://dev/guildclick.gd"
## The settings with a real mouse: settingsclick.tscn -- --offscreen --save=user://settingsclick.json [--strip] [--window=1280x720]
func hall() -> GuildHall: return null
func slide(key_: String) -> PageBits.Slide: return main.panels.find_children("*", "HSlider", true, false).filter(func(s: Node) -> bool: return s.get_meta("key") == key_ and s.is_visible_in_tree())[0]
func show_(c: Control) -> void:
	var up := c.get_parent(); while up and not up is ScrollContainer: up = up.get_parent()
	if up: (up as ScrollContainer).ensure_control_visible(c); await wait(0.1)
func db(bus: String) -> float: return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))
func row(name_: String, opt: String) -> void:        # the choice in the line with this name
	for l: Label in main.panels.find_children("*", "Label", true, false):
		if l.text == name_ and l.is_visible_in_tree(): for b: Button in l.get_parent().find_children("*", "Button", true, false): if b.text == opt: await show_(b); await click(mid(b)); await wait(0.25); return
	ok(false, "%s has %s" % [name_, opt])
func move(at: Vector2) -> void: var e := InputEventMouseMotion.new(); e.position = at * main.K; e.global_position = e.position; e.button_mask = MOUSE_BUTTON_MASK_LEFT; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
func _ready() -> void:
	for f in ["user://settingsclick.json", "user://settingsclick.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	(load("res://main.gd") as GDScript).set("inside", true); await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.8)
	g = main.game; g.made = true; g.me.name = "Rowan"; g.met.append("grown"); g.feature("events").next = 1e9; for k in 4: g.rules.lv[k] = [22, 14, 9, 3][k]
	g.rules.best = 3; g.boosts(); await wait(0.6); var s := g.settings; var strip: bool = s.strip; if strip: main._toggle("settings")
	else: await click(mid(main.icons.settings))
	await wait(0.5); await fits("sound")
	var a := slide("music_vol"); var y := mid(a).y; var left := a.global_position.x; await press(Vector2(left + a.size.x * 0.9, y), true); await move(Vector2(left + a.size.x * 0.5, y)); ok(absi(s.music_vol - 50) < 4 and is_instance_valid(a) and a.held and says("%d%%" % s.music_vol), "you hear it while you drag: %d" % s.music_vol); var half := db("Music"); await move(Vector2(left - 40, y)); ok(s.music_vol == 0 and db("Music") < -75.0 and db("Effects") > 0.0, "all the way left is silent, and only the music"); await press(Vector2(left - 40, y), false); ok(not a.held and half < 0.0 and half > -10.0, "half way is quieter: %.1f" % half)
	var disk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path)); ok(int(disk.settings.music_vol) == 0, "kept when you let go"); a.grab_focus(); await key(KEY_RIGHT); ok(s.music_vol == 1, "the arrow keys too"); a.release_focus(); var v := slide("volume"); await click(Vector2(v.global_position.x + v.size.x * 0.5, y - 44.0 if false else mid(v).y)); ok(absi(s.volume - 50) < 3 and db("Effects") < 0.0, "the master volume turns down everything"); await row("Mute all sound", "On"); ok(s.mute and db("Effects") < -75.0, "mute"); await key(KEY_M); await wait(0.2); ok(not s.mute and db("Effects") > -20.0, "and M turns it on again"); await row("Mute all sound", "On"); await show_(slide("sound_vol")); await click(mid(slide("sound_vol"))); ok(not s.mute, "moving a slider ends it")
	await row("Chest click sound", "Off"); main.sound.played.clear(); main._click_sound(); ok("stone" not in main.sound.played, "no click sound"); await row("Sound in background", "On"); ok(not s.hush, "background")
	await push("Display"); await wait(0.2); await fits("display"); await row("Screen shake", "Off"); ok(main.world.steady, "it does not shake"); await row("Large numbers", "1.50e6"); ok(Game.fmt(1.5e9) == "1.50e9" and Game.fmt(2500.0) == "2.50 K", "other numbers: " + Game.fmt(1.5e9)); await row("Pop-up messages", "Off"); if main.toasts: var had: int = main.toasts.all.size(); main.note("level", "x"); ok(main.toasts.all.size() == had, "no messages")
	await row("Animations", "Off"); ok(not s.motion, "animations"); await row("Gold numbers on clicks", "Off"); ok(not s.floats, "numbers")
	if not strip:
		main.view.process_mode = PROCESS_MODE_INHERIT        # without a screen the picture sleeps
		var day: Daylight = main.vista.day; day.at = 0.9; day.calm = 0.0; day.show_(); ok(day.lamp > 0.9 and s.daytime and s.weather, "at night the lamps are on"); await row("Time of day", "Off"); await wait(1.8); ok(not s.daytime and day.calm == 1.0 and day.lamp < 0.05 and day.near_tint.color.is_equal_approx(Color.WHITE), "off is always day"); var at := day.at; await wait(0.3); ok(day.at == at, "and the clock stands"); await row("Time of day", "On"); await wait(0.5); ok(day.calm < 1.0 and s.daytime, "on again")
		var sky: Weather = main.vista.weather; main.world.motion = true; day.plain(); sky.next = 0.0; await wait(0.3); ok(sky.kind == "rain" and sky.rain[0].emitting and sky.grey > 0.0, "it starts to rain"); await row("Weather", "Off"); await wait(0.3); ok(not s.weather and sky.kind == "" and not sky.rain[0].emitting, "no weather"); sky.next = 0.0; await wait(0.3); ok(sky.kind == "", "and none comes"); day.calm = 0.0; main.world.set_yard(0); main.world.set_yard(4); await wait(0.6); ok(day.lights.size() == 6 and day.calm > 0.0, "a new town after prestige has its own lights, and a plain day for a moment")
		await row("Frame rate", "120"); ok(s.win_fps == 120, "120"); var k0: float = main.K; for q: Array in [["Large", 2], ["Small", 0]]:
			await row("Size", q[0]); await wait(0.4); ok(s.ui == q[1] and main.panels.kind == "settings", "size " + q[0]); for t in ["Sound", "Display", "Game", "Keys"]: await push(t); await fits("%s, %s" % [t, q[0]])
			for id: String in ["raid", "gear", "goals", "company", "settings"]: if main.icons[id].visible: main._go(id); await wait(0.4); ok(on_screen(main.panels.get_global_rect()), "%s is on the screen, %s" % [id, q[0]])
			await push("Display")
		ok(main.K <= k0, "small is not larger: %.2f, %.2f" % [main.K, k0])
	await push("Keys"); await fits("keys"); ok(says("Sound on or off"), "the keys"); await push("Game"); await fits("game"); await push("Reset settings"); await wait(0.3); ok(s.volume == 100 and s.music_vol == 100 and s.motion and s.floats and s.notes and s.daytime and s.weather and s.short and s.ui == 1 and s.win_fps == 60 and s.strip == strip and not main.world.steady and Game.fmt(1.5e9) == "1.50 B" and g.rules.lv[0] == 22, "all as at first, and nothing lost")
	var old := Game.new(g.content); old.path = g.path; disk = JSON.parse_string(FileAccess.get_file_as_string(g.path)); disk.settings.erase("music_vol"); disk.settings.erase("sound_vol"); disk.settings.music = 1; disk.settings.sounds = 0; var f := FileAccess.open(g.path, FileAccess.WRITE); f.store_string(JSON.stringify(disk)); f.close(); ok(old.load_save() and old.settings.music_vol == 55 and old.settings.sound_vol == 0, "Quiet and Off from before are kept")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
