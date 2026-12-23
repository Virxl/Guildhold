extends Node
## Pictures of the story in the full window: godot --path . res://dev/story.tscn -- --offscreen --save=user://storyshoot.json [--strip]
var main: Node
func _ready() -> void:
	for f in ["user://storyshoot.json", "user://storyshoot.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	main = load("res://main.tscn").instantiate(); add_child(main); await _wait(0.4); var g: Game = main.game; var tag := "t" if main.big else "ts"
	g.started -= 9e5; g.rules.bank = 9e6; g.rules.life = 9e6; for i in 60: main._do("buy", -1)
	await _wait(0.8); await _snap(tag + "1_found"); g.week_start = g.now() - 3 * 86400.0; g.week_end = g.now() + 4 * 86400.0; g.rules.effort_week = 50; await _wait(0.5); main._toggle("company"); await _wait(0.9); await _snap(tag + "2_ask"); main._do("pattern", [0, "b"])
	g.week_start = g.now() - 5.5 * 86400.0; g.week_end = g.now() + 1.5 * 86400.0; await _wait(0.9); await _snap(tag + "3_reply"); main.panels.shut(); main._toggle("yard"); await _wait(0.6); await _snap(tag + "4_yard"); main.panels.shut()
	for i in 11: g.road.append({n = i, stage = 3 + i % 7, own = 18, shared = 11, tools = 1, twist = "walls", solo = false})
	g.week_n = 11; main._do("sunday", null); await _wait(0.5); main.world.tw.custom_step(90); await _wait(0.8); await _snap(tag + "5_end"); main.panels.shut(); await _wait(2.2); main._toggle("road"); await _wait(0.8); await _snap(tag + "6_road")
	main.panels.shut(); await _wait(0.8); await _snap(tag + "7_again"); print("DONE"); get_tree().quit()
func _wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % n)
