extends Node
## Where the drawing time goes, at 1920x1080: cost.tscn -- --offscreen --save=user://mine.json [title]
var main: Node
func measure(v: Viewport, n := 14) -> float:
	var r := v.get_viewport_rid(); var all := 0.0; RenderingServer.viewport_set_measure_render_time(r, true)
	for i in n + 4:
		if v is SubViewport: (v as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if i >= 4: all += RenderingServer.viewport_get_measured_render_time_gpu(r)
	return all / n
func _ready() -> void:
	var title := "title" in OS.get_cmdline_user_args(); (load("res://main.gd") as GDScript).set("inside", not title); main = load("res://main.tscn").instantiate(); add_child(main); await get_tree().create_timer(2.0).timeout
	if not title: main.over().shut(false)
	await get_tree().create_timer(0.7).timeout; print("DONE window ", get_window().size, " root ", snappedf(await measure(get_tree().root), 0.1), " ms a frame")
	for v: SubViewport in get_tree().root.find_children("*", "SubViewport", true, false): var mode := v.render_target_update_mode; if v.size.x > 200 or mode > 1: print("DONE sub ", v.get_path().get_concatenated_names().right(70), " ", v.size, " mode ", mode, " ", snappedf(await measure(v, 5), 0.1), " ms"); v.render_target_update_mode = mode
	var w: Node = main.world; var info := func(v: Viewport) -> Array: return [RenderingServer.viewport_get_render_info(v.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(v.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)]
	print("DONE calls and primitives: town ", info.call(main.view), " window ", info.call(get_tree().root))
	for q: Array in [[main.view, w], [get_tree().root, main]]:
		var base := await measure(q[0], 8); var full: Array = info.call(q[0])
		for c in q[1].get_children():
			if not c is CanvasItem or not c.visible: continue
			c.visible = false; var m := await measure(q[0], 4); var less: Array = info.call(q[0]); c.visible = true
			if absf(base - m) > base * 0.04 or full[0] - less[0] > 30: print("DONE without ", c.get_index(), " ", (c.get_script() as Script).get_global_name() if c.get_script() else c.get_class(), ": ", snappedf(base - m, 0.1), " of ", snappedf(base, 0.1), " ms, calls ", full[0] - less[0], ", primitives ", full[1] - less[1])
	print("DONE"); get_tree().quit()
