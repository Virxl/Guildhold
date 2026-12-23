extends Node
## Every hair, hat and beard at the size of the character screen: godot --path . res://dev/faces.tscn -- --offscreen
func _ready() -> void:
	get_window().size = Vector2i(1600, 900); get_window().position = Vector2i(20000, 0); var v := SubViewport.new(); v.size = Vector2i(3200, 1800); v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	var b := ColorRect.new(); b.color = Color("1b2740"); b.size = v.size; v.add_child(b)
	for i in 21:
		var p := Person.new().setup("", Pal.CLOAKS[i % 12], Pal.FLAMES[(i * 5) % 12], i, Person.look_of(i) if i < 12 else {skin = i % 7, hair = (i - 12) % 7, tint = i % 8, hat = 0 if i < 17 else i - 16, beard = i % 3}); p.scale = Vector2.ONE * 18.5; p.position = Vector2(230 + (i % 7) * 450, 560 + (i / 7) * 600); v.add_child(p)
	await get_tree().create_timer(0.6).timeout; await RenderingServer.frame_post_draw; var m: Image = v.get_texture().get_image(); m.resize(1600, 900, Image.INTERPOLATE_LANCZOS); m.save_png("res://shots/faces.png"); print("DONE"); get_tree().quit()
