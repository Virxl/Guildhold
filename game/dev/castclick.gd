extends "res://dev/winhands.gd"
## Makes, plays, switches and deletes characters with a real mouse: godot --path . res://dev/castclick.tscn -- --offscreen --save=user://castclick.json
## Three characters at most, each with a yard of their own; deleting asks first.
func again() -> void: await click(mid(main.icons.settings)); await wait(0.3); await click(mid(find("Game"))); await wait(0.3); await click(mid(find("Change character"))); await wait(1.3); main = get_tree().current_scene
func buttons(t: String) -> Array: return main.front.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == t)
func said(t: String) -> bool: return main.front.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains(t))
func characters() -> void:
	for k: String in ["Bryn", "Cass"]:
		await click(mid(find("Create"))); await wait(0.9); main.front.name_edit.text = k; main.front.name_edit.text_changed.emit(k); await click(mid(main.front.go)); await wait(1.3); await key(KEY_ESCAPE); await wait(1.6)
		ok(main.front == null and main.game.me.name == k and main.game.rules.lv[1] == 0, k + " starts from nothing"); main.game.rules.bank = 111.0; await again(); ok(main.front != null and said(k) and said("Wren"), "both are on the list")
	ok(find("Create") == null and buttons("Play").size() == 3 and said("3 of 3"), "three is the most"); for b: Control in main.front.find_children("*", "Button", true, false): ok(on_screen(b.get_global_rect()), "%s is on screen" % (b as Button).text)
	var there: Array = Game.characters(main.base, main.game.content).map(func(x: Game) -> String: return x.me.name); ok(there == ["Wren", "Bryn", "Cass"], "each has a file: %s" % [there])
	for k: String in ["Bryn", "Cass"]:
		var spot := -1.0; for l: Label in main.front.find_children("*", "Label", true, false): if l.text == k: spot = l.get_global_rect().position.x
		var del: Button = buttons("Delete").filter(func(b: Button) -> bool: return b.global_position.x > spot and b.global_position.x < spot + 300)[0]; await click(mid(del)); await wait(0.2); ok(said("Delete %s?" % k), "it asks about " + k)
		await click(mid(buttons("Cancel")[0])); await wait(0.2); ok(main.game != null and said(k) and buttons("Cancel").is_empty(), "and you can say no"); await click(mid(del)); await wait(0.2); await click(mid(buttons("Delete")[-1])); await wait(1.4); main = get_tree().current_scene; ok(not said(k) and find("Create") != null and FileAccess.file_exists(Game.slot_path(main.base, 1 if k == "Bryn" else 2) + ".deleted"), k + " is gone, and set aside")
	await click(mid(find("Play"))); await wait(1.6)
func _ready() -> void:
	for i in 3: for e in ["", ".bak", ".deleted"]: var f: String = Game.slot_path("user://castclick.json", i) + e; if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(1.0)
	await click(mid(find("Create"))); await wait(0.9); main.front.name_edit.text = "Wren"; main.front.name_edit.text_changed.emit("Wren"); await click(mid(main.front.go)); await wait(1.3); await key(KEY_ESCAPE); await wait(1.6); main.game.rules.lv[0] = 4; main.game.settings.music_vol = 55; await again()
	await characters(); ok(main.front == null and main.game.me.name == "Wren" and main.game.rules.lv[0] == 4, "the first one is as you left them"); ok(main.game.settings.music_vol == 55, "settings are the same for everybody")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
