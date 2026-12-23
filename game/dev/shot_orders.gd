extends Node
## Pictures of the orders tab: check.sh shot_orders --save=user://shot.json     (add --strip for the desktop strip)
var main: Node
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/o%s.png" % (n + ("_strip" if "--strip" in OS.get_cmdline_user_args() else "")))
func show_() -> void:
	if main.panels.visible: main._toggle("company")
	main.panels.tab = 2; main._toggle("company"); await wait(0.6)
## A click on the first button that says this, on its face or in its first line.
func press(says: String) -> void:
	for b: Button in main.panels.find_children("*", "Button", true, false):
		if b.text == says or b.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.begins_with(says)):
			var m := b.get_global_rect().get_center(); for down in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = m; e.global_position = m; get_viewport().push_input(e, true)
			return
	print("FAIL no button says ", says)
func _ready() -> void:
	for f in ["user://shot.json", "user://shot.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	DirAccess.make_dir_recursive_absolute("res://shots"); seed(8); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(1.2); var g: Game = main.game; var o: Variant = g.feature("orders")
	g.clicks = 10; g.crew = 5; g.started -= 2000; g.crew_at = g.now(); g.rules.lv[0] = 9; g.rules.lv[1] = 7; g.rules.lv[2] = 4; g.rules.best = 2; main._people(); await wait(1.0)
	main.panels.tab = 0; main._toggle("company"); await wait(0.6); await snap("1_people"); main._toggle("company"); await show_(); await snap("2_first")
	o.board[0].done = true; await wait(0.6); await snap("3_ready"); o.choosing = 0; main.panels.open("company"); await wait(0.6); await snap("4_choose"); o.choosing = -1; o.hand_in(0, true); main.panels.open("company"); await wait(0.6); await snap("5_after")
	g.crew = 11; g.started -= 9 * 86400.0; g.week_n = 4; g.rules.renewals = 2; for k in 9: g.rules.lv[k] = 46 - k * 4
	g.rules.best = 8; o.handed = 14; o.board = [{}, {}, {}]; o.wait = [0.0, 0.0, 0.0] as Array[float]; o.goodwill.assign([13, 4, 31, 1, 7, 0, 0, 0, 0, 0, 0, 0]); g.boosts(); await wait(1.0); await show_(); await snap("6_full")
	o.board[1].done = true; o.choosing = 1; main.panels.open("company"); await wait(0.6); await snap("7_choose"); o.choosing = -1; o.towns_open = true; main.panels.open("company"); await wait(0.6); await snap("8_towns")
	# the buttons themselves: hand in, choose goodwill, swap
	o.towns_open = false; main.panels.open("company"); await wait(0.3); var had: int = o.handed; press(o.ui.hand_in); await wait(0.3); if o.choosing != 1: print("FAIL hand in opens the choice")
	press("3 trust"); await wait(0.3); if o.handed != had + 1 or o.choosing != -1: print("FAIL the choice is taken")
	var was := str(o.board[0]); press(o.ui.swap); await wait(0.3); if str(o.board[0]) == was or o.swaps > 2.1: print("FAIL swap")
	press(o.ui.towns); await wait(0.3); if not o.towns_open: print("FAIL list of towns")
	press(o.ui.back); await wait(0.3); if o.towns_open: print("FAIL back")
	await snap("9_after"); print("DONE"); get_tree().quit()
