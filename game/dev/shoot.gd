extends Node
## Pictures of the real game: godot --path . res://dev/shoot.tscn -- --offscreen --save=user://shoot.json
var main: Node
func _ready() -> void:
	for f in ["user://shoot.json", "user://shoot.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	DirAccess.make_dir_recursive_absolute("res://shots"); await _boot()
	await _wait(1.0); await _snap("u1_first"); main._toggle("road"); await _wait(0.4); await _snap("u1_road_empty"); main.panels.shut()
	main.game.rules.bank = 4000.0; main.game.rules.life = 4000.0
	for i in 60: main._do("buy", -1)
	main.game.started -= 125.0; await _wait(5.0); await _snap("u2_company_arrives")
	var r: Rules = main.game.rules; r.life = 4.0e12; r.tools = 5; r.bank = 5.0e9; main.game.week_n = 5; main.game.week_start = main.game.now() - 4.6 * 86400.0; main.game.week_end = main.game.week_start + 7 * 86400.0; r.effort_week = 88; r.charges = 4.3; r.twist = "gate"
	for i in 5: main.game.road.append({n = i, stage = [3, 5, 6, 7, 8][i], own = 18, shared = 11, tools = 1, twist = "walls", solo = false})
	for i in 200: main._do("buy", -1)
	main._week(); await _wait(4.0); await _snap("u3_strip")
	for k in ["yard", "company", "road", "settings"]: main._toggle(k); await _wait(0.8); await _snap("u4_" + k); main.panels.shut()
	main.opener = "yard"; main.panels.open("rebuild"); await _wait(0.6); await _snap("u5_rebuild"); main.panels.shut()
	main._do("skip", 9 * 3600.0); await _wait(0.6); await _snap("u6_away"); main.panels.shut()
	main._do("sunday", null)
	for i in 9: await _wait([2.5, 2.5, 2.5, 2.0, 2.0, 2.0, 2.0, 2.5, 4.5][i]); await _snap("u7_lit_%d" % i)
	main.panels.shut(); await _wait(2.2); await _snap("u8_next_week")
	print("DONE fps ", Engine.get_frames_per_second()); get_tree().quit()
func _boot() -> void: main = load("res://main.tscn").instantiate(); add_child(main); await get_tree().process_frame
func _wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % n)
