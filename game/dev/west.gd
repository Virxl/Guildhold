extends Node
## Pictures of the scene without the interface: the six targets, every station, and a job from start to end.
func _ready() -> void:
	get_window().size = Vector2i(1280, 720); get_window().position = Vector2i(20000, 0); DirAccess.make_dir_recursive_absolute("res://shots"); var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
	var only := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("--only="): only = a.substr(7)
	var v := Vista.new(); add_child(v); v.setup(0); v.fit(Rect2(0, 0, 1280, 720), Vector2i(1280, 720)); var folk := []
	for i in 12: folk.append({name = "", cloak = Pal.CLOAKS[i], flame = Pal.FLAMES[i]})
	v.set_yard(20, true); v.set_people(folk); v.banner.show_mark(Pal.CLOAKS[2], "rope"); var k := 0
	for w: int in [0, 1, 2, 3, 4, 5, 8]:
		v.set_yard([20, 14, 9, 5, 20, 16, 12][k], true); v.set_road(w * 2); v.set_week(c.weeks[w], w, [0.1, 0.4, 0.55, 0.7, 0.9, 0.95, 0.9][k], w); k += 1
		if only != "" and only != str(w): continue
		await wait(0.4); await snap("w%d" % w)
	if only == "job" or only == "":
		v.set_yard(8, true); v.set_week(c.weeks[0], 0, 1.0, 6); v.play_lighting(c.weeks[0], 0, 6); v.hurry(); var at := 0.0
		for s: float in [0.6, 2.0, 4.0, 4.35, 4.7, 5.4, 7.0]: await wait(s - at); at = s; await snap("job%d" % int(s * 10))
	print("DONE"); get_tree().quit()
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % n)
