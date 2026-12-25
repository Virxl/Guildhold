extends Node
## How long the sky takes to draw, in milliseconds on this machine: sky_cost.tscn. Compare two versions of the shader with it.
func _ready() -> void:
	var v := Vista.new(); add_child(v); v.setup(0); v.fit(Rect2(0, 0, 1280, 720), Vector2i(1600, 900)); v.set_process(false); var r := v.slow[0].get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(r, true); var all := 0.0
	await get_tree().create_timer(1.0).timeout
	for k in 2:
		if k == 1 and "day" in v: v.get("day").stand(0.9)
		all = 0.0
		for i in 40: v.slow[0].render_target_update_mode = SubViewport.UPDATE_ONCE; await RenderingServer.frame_post_draw; if i > 9: all += RenderingServer.viewport_get_measured_render_time_gpu(r)
		print("DONE %.2f ms" % (all / 30.0))
	get_tree().quit()
