extends Node
## Where the drawing time goes: godot --path . res://dev/cost.tscn -- --offscreen --save=user://size1.json [--window=2560x1440]
func _ready() -> void:
	var path := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("--save="): path = a.trim_prefix("--save=")
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = path
	for f in [path, path + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	g.start(); g.started -= 9e6; g.week_n = 9; g.rules.life = 1e24; g.rules.insight = 900000; for i in 20: g.rules.lv[i] = 60 - i * 2
	g.rules.best = 19; g.rules.bank = 1e25; for i in 9: g.road.append({n = i, stage = 1 + i % 10, own = 18, shared = 11, tools = 1, twist = "walls", solo = false})
	g.settings.strip = "--strip" in OS.get_cmdline_user_args(); g.save()
	var main: Node = load("res://main.tscn").instantiate(); add_child(main); await get_tree().create_timer(2.0).timeout
	var v := {view = main.view.get_viewport_rid(), sky = main.world.slow[0].get_viewport_rid(), dark = main.world.slow[1].get_viewport_rid(), window = get_viewport().get_viewport_rid()}
	for k in v: RenderingServer.viewport_set_measure_render_time(v[k], true)
	var sum := {}; var cpu := {}; for k in v: sum[k] = 0.0; cpu[k] = 0.0
	var n := 240; var t := Time.get_ticks_usec(); var pt := 0.0
	for i in n:
		await RenderingServer.frame_post_draw; pt += Performance.get_monitor(Performance.TIME_PROCESS)
		for k in v: sum[k] += RenderingServer.viewport_get_measured_render_time_gpu(v[k]); cpu[k] += RenderingServer.viewport_get_measured_render_time_cpu(v[k])
	print("DONE frame %.1f ms, script %.2f ms, draw calls %d" % [(Time.get_ticks_usec() - t) / 1000.0 / n, pt / n * 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)], "  gpu ms ", sum.keys().map(func(k: String) -> String: return "%s %.2f" % [k, sum[k] / n]), "  cpu ms ", cpu.keys().map(func(k: String) -> String: return "%s %.2f" % [k, cpu[k] / n])); get_viewport().get_texture().get_image().save_png("res://shots/cost_%d.png" % get_window().size.x); get_tree().quit()
