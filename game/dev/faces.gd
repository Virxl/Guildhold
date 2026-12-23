extends Node
## Every class, hat, hair and beard large, small as on a page, and in every pose: check faces
func _ready() -> void:
	get_window().size = Vector2i(1600, 900); get_window().position = Vector2i(20000, 0); DirAccess.make_dir_recursive_absolute("res://shots"); var v := _sheet(Vector2i(3200, 1800), Color("8fb2c9"))
	for i in 27:
		var p := Person.new().setup("", Pal.CLOAKS[i % 12], Pal.FLAMES[(i * 5) % 12], i, Person.look_of(i) if i < 12 else {skin = i % 7, hair = (i - 12) % 7, tint = i % 8, hat = (i - 12) % 5, beard = i % 3, role = (i - 12) / 5}); p.scale = Vector2.ONE * 13.0; p.position = Vector2(190 + (i % 9) * 350, 570 + (i / 9) * 590); v.add_child(p); if i < 12: p.armed()
	await _save(v, "faces", Vector2i(1600, 900)); v.queue_free()
	var bg := ColorRect.new(); bg.color = Pal.PANEL; bg.size = Vector2(1600, 900); add_child(bg)
	for i in 24:
		var m := {name = "", cloak = Pal.CLOAKS[i % 12], flame = Pal.FLAMES[i % 12], i = i}
		if i >= 12: m.look = {skin = i % 7, hair = i % 7, tint = i % 8, hat = i % 5, beard = i % 3}        # as an old save has them, without a class
		for z: float in [100.0, 56.0, 42.0]: var f := Kit.Face.new(m, z); bg.add_child(f); f.position = Vector2(20 + (i % 12) * 130, {100.0: 20, 56.0: 130, 42.0: 196}[z] + (i / 12) * 240); f.size = Vector2(z, z)
	for i in 24: var p := Person.new().setup("", Pal.CLOAKS[i % 12], Pal.FLAMES[i % 12], i); p.scale = Vector2.ONE * 1.6; p.position = Vector2(40 + i * 40, 560); bg.add_child(p)
	var x := 60.0
	for q: Array in [["sword", "strike", 0], ["bow", "shoot", 3], ["staff", "cast", 1], ["shield", "block", 2], ["shield", "strike", 10]]:
		for u: float in [0.1, 0.38, 0.52, 0.7]: var p := Person.new().setup("", Pal.CLOAKS[q[2]], Pal.FLAMES[q[2]], q[2]); p.scale = Vector2.ONE * 4.0; p.position = Vector2(x, 740); bg.add_child(p); p.hold(q[0]); p.pose(q[1], u * 1.1); x += 76.0
	x = 60.0
	for k: String in ["stand", "run", "cheer", "kneel", "duck", "flee", "give", "up", "haul"]: var p := Person.new().setup("", Pal.CLOAKS[int(x / 80) % 12], Pal.EMBER, int(x / 80)); p.scale = Vector2.ONE * 4.0; p.position = Vector2(x, 885); bg.add_child(p); p.pose(k, 0.35); x += 90.0
	await get_tree().create_timer(0.8).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/faces_small.png"); print("DONE"); get_tree().quit()
func _sheet(z: Vector2i, c: Color) -> SubViewport:
	var v := SubViewport.new(); v.size = z; v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v); var b := ColorRect.new(); b.color = c; b.size = z; v.add_child(b); return v
func _save(v: SubViewport, n: String, z: Vector2i) -> void:
	await get_tree().create_timer(0.6).timeout; await RenderingServer.frame_post_draw; var m: Image = v.get_texture().get_image(); m.resize(z.x, z.y, Image.INTERPOLATE_LANCZOS); m.save_png("res://shots/%s.png" % n)
