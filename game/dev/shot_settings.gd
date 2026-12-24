extends Node
## Pictures of the settings and the credits: shot_settings.tscn -- --offscreen --save=user://shot_settings.json [--strip]
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void: await wait(0.8); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://%s.png" % n); print("SHOT ", ProjectSettings.globalize_path("user://%s.png" % n))
func _ready() -> void:
	(load("res://main.gd") as GDScript).set("inside", true); var main: Node = load("res://main.tscn").instantiate(); add_child(main); await wait(1.0); main.game.made = true; main.game.me.name = "Wren"
	main._toggle("settings"); for k: String in Panels.PARTS: main.panels.part = k; main.panels.open("settings"); await snap("settings_" + k)
	 main.panels.open("credits"); await snap("credits"); get_tree().quit()
