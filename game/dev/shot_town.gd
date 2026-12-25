extends Node
## Pictures of the guild town alone: check shot_town [sheet] [lands] [strip] [steps] [mixed] [rise] [measure] [only=1,5]. sheet: the 20 businesses large. lands: the picture as the main page shows it, and the whole view.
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
	if "steps" in a:        # every business at its four looks, large and as large as in the town. only=1,5: just these
		var ks: Array = range(20); for x in a: if x.begins_with("only="): ks = Array(x.trim_prefix("only=").split(",")).map(func(s: String) -> int: return int(s))
		for part in ceili(ks.size() / 5.0):
			var mine := ks.slice(part * 5, part * 5 + 5); var v := _view(Vector2i(1560, 300 * mine.size())); _ground(v)
			for i in mine.size(): for n in 4: _one(v, mine[i], n, Vector2(150 + n * 240, 282 + i * 300), 2.3); _one(v, mine[i], n, Vector2(1050 + n * 130, 270 + i * 300), [1.55, 1.45, 1.22, 1.16][mine[i] / 5])
			await _save(v, "t_steps%d" % part)
	if "mixed" in a:        # the whole town as levels go: far businesses are behind. And all of them at each look
		for q: Array in [["t_mix_first", 0], ["t_mix_early", 1], ["t_mix_late", 2], ["t_all0", 3], ["t_all1", 4], ["t_all2", 5], ["t_all3", 6]]:
			var lv := PackedInt32Array(); for i in 20: lv.append([[3, 1], [30 - i * 3, 9], [55 - i * 2, 20], [1, 20], [10, 20], [25, 20], [50, 20]][q[1]][0])
			var z := Vector2i(1600, 900); var v := _view(z); var w := Vista.new(); v.add_child(w); w.setup(0); w.scale = Vector2.ONE * 1.25; w.fit(Rect2(0, 0, 1280, 720), z); w.set_yard([4, 9, 20, 20, 20, 20, 20][q[1]], true, lv); w.set_people(folk); w.set_week(c.weeks[0], 0, 0.5, 0); w.set_road(4); await _save(v, q[0])
	if "strip" in a:
		var v := _view(Vector2i(1920, 224)); var w := World.new(); v.add_child(w); w.setup(1920); var lv := PackedInt32Array(); lv.resize(20); lv.fill(50); w.set_yard(20, true, lv); w.set_week(c.weeks[0], 0, 0.5, 0); w.set_people(folk); await _save(v, "t_strip3")
	if "measure" in a:        # does every look stay in its place? How far it reaches from its foot, without glow and smoke
		for k in 20:
			for n in 4:
				var v := _view(Vector2i(480, 480)); v.render_target_update_mode = SubViewport.UPDATE_ONCE; var s := _one(v, k, n, Vector2(240, 440), 3.0); for x in s.get_children(): if x is Sprite2D or x is Station.Twinkle: x.visible = false
				await RenderingServer.frame_post_draw; var u := v.get_texture().get_image().get_used_rect(); var l := (u.position.x - 240) / 3.0; var r := (u.end.x - 240) / 3.0; var h := (440 - u.position.y) / 3.0; v.queue_free()
				if l < -51.5 or r > 48.0 or h > [76.0, 82.0, 94.0, 125.0][k / 5]: print("FAIL business %d look %d reaches %.0f to %.0f, %.0f high" % [k, n, l, r, h])
	if "rise" in a:        # the moment a business changes
		var v := _view(Vector2i(1500, 260)); _ground(v); var all: Array[Station] = []
		for i in 5: var s := _one(v, 1, 1, Vector2(150 + i * 300, 230), 2.4); all.append(s)
		await get_tree().process_frame
		for i in 5: get_tree().create_timer(0.05 + 0.13 * i).timeout.connect(func() -> void: all[4 - i].grow(2))
		await get_tree().create_timer(0.62).timeout; await RenderingServer.frame_post_draw; v.get_texture().get_image().save_png("res://shots/t_rise.png")
	print("DONE"); get_tree().quit()
func _ground(v: SubViewport) -> void: var bg := ColorRect.new(); bg.color = Color("8fbf6a"); bg.size = v.size; v.add_child(bg)
func _one(v: SubViewport, k: int, look: int, at: Vector2, z: float) -> Station:
	var s := Station.new().setup(k, look); s.position = at; s.scale = Vector2.ONE * z; s.full = s.scale; v.add_child(s); for q in 20: s._process(0.1)
	return s
func _view(z: Vector2i) -> SubViewport: var v := SubViewport.new(); v.size = z; v.transparent_bg = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v); return v
func _save(v: SubViewport, n: String) -> void: await get_tree().create_timer(0.8).timeout; await RenderingServer.frame_post_draw; v.get_texture().get_image().save_png("res://shots/%s.png" % n); v.queue_free()
