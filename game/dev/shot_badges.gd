extends Node
## Rank badges, signs and medals at their real sizes on the navy of the pages: wt.sh icons check shot_badges
func _ready() -> void:
	get_window().size = Vector2i(1500, 620); DirAccess.make_dir_recursive_absolute("res://shots"); var b := ColorRect.new(); b.color = Color("1a2138"); b.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(b)
	for i in 9:
		var x := 8.0; for z: float in [160.0]: var r := RankBadge.new(i, z); r.position = Vector2(x + i * 165, 8); add_child(r)
		for q: Array in [[0.0, 24.0], [34.0, 48.0], [92.0, 34.0]]: var r := RankBadge.new(i, q[1]); r.position = Vector2(x + i * 165 + q[0], 180); add_child(r)
	await get_tree().create_timer(0.4).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/badges.png"); print("DONE"); get_tree().quit()
