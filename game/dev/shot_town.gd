extends Node
## Pictures of the guild town alone: check shot_town [sheet] [lands] [strip]. sheet: the 20 businesses large. lands: the picture as the main page shows it, and the whole view.
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); get_window().size = Vector2i(80, 40); DirAccess.make_dir_recursive_absolute("res://shots"); var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json")); var folk := []
	for i in 7: folk.append({name = "", cloak = Pal.CLOAKS[i], flame = Pal.FLAMES[i]})
	if "sheet" in a:
		for part in 2:
			var v := _view(Vector2i(1500, 1000)); var bg := ColorRect.new(); bg.color = Color("8fbf6a"); bg.size = Vector2(1500, 1000); v.add_child(bg)
			for i in 10: var s := Station.new().setup(part * 10 + i); s.position = Vector2(150 + (i % 5) * 300, 440 + int(i / 5) * 500); s.scale = Vector2.ONE * (3.2 if part == 0 else 3.0); v.add_child(s); for q in 20: s._process(0.1)
			await _save(v, "t_sheet%d" % part)
	if "lands" in a:
		for q: Array in [["t_plains", 0, 20, true], ["t_desert", 1, 11, true], ["t_mount", 2, 15, true], ["t_whole", 0, 8, false], ["t_first", 0, 1, true]]:
			var z := Vector2i(1584, 396) if q[3] else Vector2i(1600, 900); var seen := Rect2(-16, 343, 1196, 299) if q[3] else Rect2(0, 0, 1280, 720)
			var v := _view(z); var w := Vista.new(); v.add_child(w); w.setup(0); var k := Vector2(z) / seen.size; w.scale = k; w.position = -seen.position * k; w.fit(seen, z); w.set_yard(q[2], true); w.set_people(folk.slice(0, 1 if q[2] == 1 else 7)); w.banner.show_mark(Pal.CLOAKS[0], "loaf")
			var wk: Dictionary = c.weeks[0].duplicate(); wk.land = ["plains", "desert", "mountains"][q[1]]; w.set_week(wk, q[1], 0.5, 0); w.set_road(4); await _save(v, q[0])
	if "strip" in a:
		var v := _view(Vector2i(1920, 224)); var w := World.new(); v.add_child(w); w.setup(1920); w.set_yard(20, true); w.set_week(c.weeks[0], 0, 0.5, 0); w.set_people(folk); await _save(v, "t_strip")
	print("DONE"); get_tree().quit()
func _view(z: Vector2i) -> SubViewport: var v := SubViewport.new(); v.size = z; v.transparent_bg = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v); return v
func _save(v: SubViewport, n: String) -> void: await get_tree().create_timer(0.8).timeout; await RenderingServer.frame_post_draw; v.get_texture().get_image().save_png("res://shots/%s.png" % n); v.queue_free()
