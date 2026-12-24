extends Node
## A save, just as it opens: check shot_save --save=user://real_a.json name=a [--window=1280x720]
func _ready() -> void:
	var name_ := "a"; for x in OS.get_cmdline_user_args(): if x.begins_with("name="): name_ = x.trim_prefix("name=")
	(load("res://main.gd") as GDScript).set("inside", true); var main: Node = load("res://main.tscn").instantiate(); add_child(main)
	for t: Array in [[2.5, "open"], [0.1, "raid"], [0.1, "company"]]:
		await get_tree().create_timer(t[0]).timeout
		if t[1] != "open": (main.over() as Control).hide() if main.over() != main.panels else null; main._toggle(t[1]); await get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/save_%s_%s.png" % [name_, t[1]])
	print("RESULT rate %s lv %s gold in all %s" % [main.game.rules.rate(), Array(main.game.rules.lv).slice(0, 7), main.game.rules.life]); get_tree().quit()
