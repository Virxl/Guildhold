extends Node
## Pictures of the full window: godot --path . res://dev/winshoot.tscn -- --offscreen --save=user://winshoot.json
var main: Node
func _ready() -> void:
	for f in ["user://winshoot.json", "user://winshoot.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	DirAccess.make_dir_recursive_absolute("res://shots"); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await _wait(1.5); await _snap("v1_first")
	var r: Rules = main.game.rules; r.bank = 4000.0; r.life = 4000.0
	for i in 60: main._do("buy", -1)
	main.game.started -= 125.0; await _wait(3.5); await _snap("v2_arrive")
	r.life = 4.0e12; r.tools = 5; r.bank = 5.0e9; main.game.week_n = 5; main.game.week_start = main.game.now() - 4.6 * 86400.0; main.game.week_end = main.game.week_start + 7 * 86400.0; r.effort_week = 88; r.charges = 4.3; r.twist = "gate"
	for i in 5: main.game.road.append({n = i, stage = [3, 5, 6, 7, 8][i], own = 18, shared = 11, tools = 1, twist = "walls", solo = false})
	for i in 200: main._do("buy", -1)
	main._week(); main.vista.set_road(5); await _wait(2.0); await _snap("v3_week5")
	for k in ["yard", "company", "road", "settings"]: main._toggle(k); await _wait(1.2); await _snap("v4_" + k); main.panels.shut()
	main.opener = "yard"; main.panels.open("rebuild"); await _wait(0.6); await _snap("v5_rebuild"); main.panels.shut()
	main._do("skip", 9 * 3600.0); await _wait(0.8); await _snap("v6_away"); main.panels.shut()
	main._do("sunday", null); var t := 0.0
	for at: float in [6.0, 14.0, 21.5, 24.0, 27.0, 32.0, 42.0]: await _wait(at - t); t = at; await _snap("v7_%02d" % int(at))
	print("DONE fps ", Engine.get_frames_per_second()); get_tree().quit()
func _wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % n)
