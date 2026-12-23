extends Node2D
## All twelve bosses side by side, and one of them at moments of its moves: check shot_beasts [moves=dragon]
func _ready() -> void:
	var only := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("moves="): only = a.trim_prefix("moves=")
	get_window().size = Vector2i(1920, 1000); get_window().position = Vector2i(20000, 0); DirAccess.make_dir_recursive_absolute("res://shots"); var kinds := ["goblin", "spider", "serpent", "troll", "skeleton", "dragon"]; var bg := ColorRect.new(); bg.size = Vector2(1920, 1000); bg.color = Color("9cc4e0"); add_child(bg)
	for r in 2:
		var f := ColorRect.new(); f.position = Vector2(0, 440 + r * 490); f.size = Vector2(1920, 60); f.color = Color("6f9a4c"); add_child(f)
		if only == "": for i in 6: var b := Monster.new().make(kinds[i], r == 1); var h := Node2D.new(); h.add_child(b); h.scale = Vector2.ONE * 2.0; h.position = Vector2(130 + i * 318, 460 + r * 490); add_child(h); b.t = i * 1.3; b.step(0.1)
		else:
			for i in 6: var b := Monster.new().make(only, r == 1); var h := Node2D.new(); h.add_child(b); h.scale = Vector2.ONE * 2.0; h.position = Vector2(190 + i * 310, 460 + r * 490); add_child(h); var m: Array = [["strike", 0.38], ["strike", 0.6], ["roar", 0.7], ["breath", 1.0], ["fall", 0.9], ["fall", 1.7]][i]; b.do(m[0]); b.step(m[1])
	await get_tree().create_timer(0.4).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/beasts%s.png" % ("_" + only if only else "")); print("DONE"); get_tree().quit()
