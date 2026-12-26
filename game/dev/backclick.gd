extends "res://dev/guildclick.gd"
## The app on a phone: the back button, saving when another app comes in front, and which settings there are. backclick.tscn -- --offscreen --phone --save=user://backclick.json --window=1600x720
func hall() -> GuildHall: return null
func back() -> void: main.notification(NOTIFICATION_WM_GO_BACK_REQUEST); await wait(0.35)
func _ready() -> void:
	for f in ["user://backclick.json", "user://backclick.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	(load("res://main.gd") as GDScript).set("inside", true); await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.8)
	g = main.game; g.made = true; g.me.name = "Rowan"; g.met.append("grown"); g.feature("events").next = 1e9; for k in 4: g.rules.lv[k] = [22, 14, 9, 3][k]
	g.rules.best = 3; g.boosts(); await wait(0.6)
	ok(Phone.on, "it plays a phone"); ok(ProjectSettings.get_setting("application/config/quit_on_go_back") == false, "Android does not close the game by itself"); ok(Kit.sans() is FontFile, "with its own letters")
	for id: String in ["raid", "gear", "goals", "company", "settings"]: main._go(id); await wait(0.3); ok(main.opener == id, "open " + id); await back(); ok(main.opener == "yard" and main.asked == false, "back closes " + id)
	main._go("company"); await wait(0.3); main.panels.open("rebuild"); await wait(0.2); await back(); await back()
	main.panels.open("class"); await wait(0.3); if main.pop.visible: await back(); ok(not main.pop.visible, "back closes a window in the middle")
	while main._shuts(): await back()
	var at: int = main.backed; await back(); ok(main.backed != at and main.toasts.all.any(func(t: Toasts.Toast) -> bool: return t.title == Hud.words.phone.back), "then it says that a second press quits"); main.backed = -9000
	g.rules.bank = 123456.0; main.notification(NOTIFICATION_APPLICATION_PAUSED); var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path)); ok(absf(float(d.rules.bank) - g.rules.bank) < 5000.0, "saved when another app comes in front")
	g.last_seen -= 7200.0; g.last_touch -= 7200.0; await wait(0.5); ok(main.over().visible and main.over().kind == "away", "two hours later it says what you earned"); await back(); ok(not main.over().visible, "and back closes that")
	main._go("settings"); await wait(0.3); ok(not says("Keys"), "no page of keys"); await push("Display"); await wait(0.3); ok(not says("Full screen") and not says("Desktop strip") and says("Size"), "only what a phone has"); await push("Game"); await wait(0.3); ok(not says("Open save folder") and says(Hud.words.phone.saves), "no folder"); await push("Sound"); await wait(0.2); ok(not says("Sound in background"), "a phone is silent in the background")
	for i in 4: if main._shuts(): await back()
	await back(); var armed: int = main.backed; ok(armed > 0, "the first press warns"); main._go("goals"); await wait(0.3); await back(); ok(main.opener == "yard" and main.backed < 0, "opening and closing a page starts that over"); await back(); ok(main.backed > armed and not main.asked, "so it warns again")
	main.notification(NOTIFICATION_APPLICATION_PAUSED); ok(main.backed < 0, "also after another app")
	var was: String = g.path; g.path = "user://no_such_folder/x.json"; main.notification(NOTIFICATION_APPLICATION_PAUSED); ok(main.unsaved, "it could not be saved"); g.path = was; main.notification(NOTIFICATION_APPLICATION_RESUMED); ok(not main.unsaved, "and is saved when you are back")
	var line := LineEdit.new(); main.add_child(line); line.grab_focus(); main._go("company"); line.grab_focus(); await back(); ok(not line.has_focus() and main.opener == "company", "back closes the keyboard first"); await back(); ok(main.opener == "yard", "then the page"); line.queue_free()
	main._doze(); main.last_input = -100000; main._doze(); ok(Engine.max_fps == 10, "few pictures while nobody touches it: %d" % Engine.max_fps)
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
