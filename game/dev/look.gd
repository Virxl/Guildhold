extends Node
## Draws the world into image files: godot --path . res://dev/look.tscn
func _ready() -> void:
	get_window().size = Vector2i(80, 40); DirAccess.make_dir_recursive_absolute("res://shots")
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
	var sets := [["a_start", 2, 0, 0.05, 0], ["b_mid", 8, 4, 0.55, 5], ["c_late", 20, 8, 0.9, 7]]
	for s: Array in sets:
		var v := _view(); var w := World.new(); w.scale = Vector2(2, 2); v.add_child(w); w.setup(1920); w.set_yard(s[1], true); w.set_week(content.weeks[s[2]], s[2], s[3], s[4]); w.set_people(_folk(content))
		for i in 40: w._process(0.1)
		await _save(v, s[0]); v.queue_free()
	for s in 6:
		var v := _view(); var w := World.new(); w.scale = Vector2(2, 2); v.add_child(w); w.setup(1920); w.set_yard(9 + s * 2, true); w.set_people(_folk(content)); w.tower.show_state(["train", "bank", "coach", "bridge", "boat", "mine"][s], 1, 4 + s, true, s)
		w.sky.material.set_shader_parameter("land", float(s % 3)); w.town.setup(W_(w), s, s % 3); w.set_lit(1); w.set_front(2400); w.great.visible = true; w.great.position = Vector2(w.tower_x, w.base) + w.tower.mouth() + Vector2(0, 12); w.great.scale = Vector2(20, 22) / 4.0; w.embers.position = w.great.position - Vector2(0, 12); w.embers.emitting = true; w.embers.preprocess = 2.0; w.halo.position = w.great.position; w.halo.modulate.a = 0.36
		await get_tree().process_frame
		await get_tree().process_frame
		w.town.set_lit(30); w._families()
		for i in 25: w._process(0.1)
		await _save(v, "d_lit_%d" % s); v.queue_free()
	get_tree().quit()
func W_(w: World) -> float: return 1920 - w.town.position.x - 24
func _folk(c: Dictionary) -> Array:
	var a := []; for i in 12: a.append({name = "You" if i == 0 else c.company[i - 1].name, cloak = Pal.CLOAKS[i], flame = Pal.FLAMES[i]})
	return a
func _view() -> SubViewport:
	var v := SubViewport.new(); v.size = Vector2i(3840, 448); v.transparent_bg = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v); return v
func _save(v: SubViewport, n: String) -> void:
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image(); im.resize(1920, 224, Image.INTERPOLATE_BILINEAR); im.save_png("res://shots/%s.png" % n)
