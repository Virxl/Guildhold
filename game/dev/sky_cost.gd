extends Node
## How long the sky takes to draw, in milliseconds on this machine: sky_cost.tscn. Compare two versions of the shader with it.
## town: the whole town with 1, 10 and 20 businesses and 7 people, by day and by night: draw calls, triangles and milliseconds of a picture of 1600 by 900. parts: what each part of it costs.
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); if "town" in a or "parts" in a: await _town("parts" in a); get_tree().quit(); return
	var v := Vista.new(); add_child(v); v.setup(0); v.fit(Rect2(0, 0, 1280, 720), Vector2i(1600, 900)); v.set_process(false); var r := v.slow[0].get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(r, true); var all := 0.0
	await get_tree().create_timer(1.0).timeout
	for k in 2:
		if k == 1 and "day" in v: v.get("day").stand(0.9)
		all = 0.0
		for i in 40: v.slow[0].render_target_update_mode = SubViewport.UPDATE_ONCE; await RenderingServer.frame_post_draw; if i > 9: all += RenderingServer.viewport_get_measured_render_time_gpu(r)
		print("DONE %.2f ms" % (all / 30.0))
	get_tree().quit()
func _sum(v: SubViewport, n: int) -> Array:
	var r := v.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(r, true); var gpu := 0.0; var cpu := 0.0
	for i in n + 3: await RenderingServer.frame_post_draw; if i > 2: gpu += RenderingServer.viewport_get_measured_render_time_gpu(r); cpu += RenderingServer.viewport_get_measured_render_time_cpu(r)
	var info := func(k: int) -> int: return RenderingServer.viewport_get_render_info(r, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS, k)
	return [info.call(RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), info.call(RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), gpu / n, cpu / n]
func _town(parts: bool) -> void:
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json")); var folk := []; for i in 7: folk.append({name = "", cloak = Pal.CLOAKS[i], flame = Pal.FLAMES[i]})
	var s := SubViewport.new(); s.size = Vector2i(1600, 900); s.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(s); var v := Vista.new(); s.add_child(v); v.setup(0); v.scale = Vector2.ONE * 1.25; v.fit(Rect2(0, 0, 1280, 720), Vector2i(1600, 900)); v.set_people(folk); v.set_week(c.weeks[0], 0, 0.5, 0); v.set_road(4)
	for q: Array in [[1, 0.36], [10, 0.36], [20, 0.36], [20, 0.735], [20, 0.9]]:
		var lv := PackedInt32Array(); lv.resize(20); lv.fill(60); v.set_yard(q[0], true, lv); v.day.stand(q[1]); await get_tree().create_timer(0.5).timeout; var m := await _sum(s, 24); print("DONE %d businesses, %s: %d calls, %d triangles, %.1f ms gpu, %.2f ms cpu" % [q[0], {0.36: "day", 0.735: "evening", 0.9: "night"}[q[1]], m[0], m[1], m[2], m[3]])
		if parts and q[1] != 0.735:
			for x in v.get_children():
				if x is CanvasItem and x.visible: x.visible = false; var l := await _sum(s, 6); x.visible = true; if m[0] - l[0] > 3 or m[2] - l[2] > 1.0: print("DONE    %d %s: %d calls, %d triangles, %.1f ms" % [x.get_index(), x.get_script().get_global_name() if x.get_script() else x.get_class(), m[0] - l[0], m[1] - l[1], m[2] - l[2]])
	print("DONE")
