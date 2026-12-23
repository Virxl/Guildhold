extends Node
## Pictures of the title, making yourself, and the first minutes: check.sh firsthour --save=user://firsthour.json
var main: Node
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/f%s.png" % n)
func _ready() -> void:
	for f in ["user://firsthour.json", "user://firsthour.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(1.6); await snap("1_title")
	seed(4); main.front.open("maker"); await wait(1.3); main.front.name_edit.text = "Rowan"; main.front.who.name = "Rowan"; main.front._dress(); await wait(0.5); await snap("2_maker")
	main.front._set_out(); await wait(1.8); await snap("3_opening"); main.front._say_next(); await wait(4.2); await snap("3b_dark"); main.front._leave(); await wait(3.2); await snap("4_first"); var g: Game = main.game
	g.clicks = 10; g.rules.bank = 14; await wait(3.2); main._lead(); await wait(0.5); await snap("5_pick"); g.feature("clicks").buy("crowbar", 1)
	g.rules.lv[0] = 5; g.rules.bank = 150; await wait(5.5); main._point_card("s1"); await wait(0.5); await snap("6_plot"); g.rules.bank = 5000; main._do("buy", [1, 1]); g.rules.lv[1] = 4; g.crew_at -= 100; await wait(3.0); await snap("7_arrival")
	g.crew = 6; main._people(); g.rules.lv[1] = 9; main._do("buy", [2, 1]); g.rules.lv[2] = 5; g.rules.bank = 3000; await wait(4.0); main._toggle("yard"); await wait(0.8); await snap("8_yard"); main._toggle("company"); await wait(1.2); await snap("9_company"); print("DONE"); get_tree().quit()
