extends Node
## Pictures of the painted scene alone: godot --path . res://dev/view.tscn -- --offscreen
func _ready() -> void:
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json")); get_window().position = Vector2i(20000, 0); var made := []
	for shot: Array in [["w1", 2, 0, 0.05, 0], ["w2", 9, 5, 0.6, 0], ["w3", 20, 10, 0.85, 0], ["w4", 12, 6, 1.0, 7]]:
		var v := SubViewport.new(); v.size = Vector2i(2400, 1350); v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v); var w := Vista.new(); w.scale = Vector2.ONE * 1.875; v.add_child(w); w.setup(0); w.fit(Rect2(0, 0, 1280, 720), Vector2i(1600, 900)); w.set_road(shot[2])
		var who := []; for i in (12 if shot[1] > 3 else 1): who.append({name = "", cloak = Pal.CLOAKS[i], flame = Pal.FLAMES[i]})
		w.set_yard(shot[1], true); w.set_people(who); w.set_week(c.weeks[shot[2] % 12], shot[2], shot[3], 0); if shot[4] > 0: w.play_lighting(c.weeks[shot[2] % 12], shot[2], shot[4])
		made.append([shot[0], v, w])
	await get_tree().create_timer(6.0).timeout; for m: Array in made: if m[0] != "w4": await _snap(m); m[1].queue_free()
	await get_tree().create_timer(14.0).timeout; await _snap(made[3]); print("DONE"); get_tree().quit()
func _snap(m: Array) -> void: await RenderingServer.frame_post_draw; var i: Image = m[1].get_texture().get_image(); i.resize(1600, 900, Image.INTERPOLATE_LANCZOS); i.save_png("res://shots/%s.png" % m[0])
