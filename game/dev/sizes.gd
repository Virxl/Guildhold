extends Node
## Late game at one size: godot --path . res://dev/sizes.tscn -- --offscreen --save=user://size0.json --k=0
func _ready() -> void:
	var k := 1; var path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--k="): k = int(a.trim_prefix("--k="))
		if a.begins_with("--save="): path = a.trim_prefix("--save=")
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = path
	for f in [path, path + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	g.start(); g.started -= 9e6; g.settings.size = k; g.settings.strip = true; g.week_n = [5, 14, 3][k]; g.rules.insight = 900000; g.rules.tools = 9; g.rules.twist = "walls"; g.rules.life = 1e24
	for i in 20: g.rules.lv[i] = 60 - i * 2
	g.rules.best = 19; g.rules.bank = 1e25; g.week_start = g.now() - 6 * 86400.0; g.week_end = g.week_start + 7 * 86400.0; g.rules.effort_week = 120; g.rules.charges = 5
	for i in 14: g.road.append({n = i, stage = 1 + i % 10, own = 18, shared = 11, tools = 1, twist = "walls", solo = false})
	g.save()
	var main: Node = load("res://main.tscn").instantiate(); add_child(main); await get_tree().create_timer(5.0).timeout
	await snap("s%d_strip" % k); main._toggle("yard"); await get_tree().create_timer(0.5).timeout; await snap("s%d_yard" % k); main._toggle("road"); await get_tree().create_timer(0.5).timeout; await snap("s%d_road" % k); main.panels.shut()
	main._do("watch", [1, 2, 4][k]); await get_tree().create_timer(16.5).timeout; await snap("s%d_lit" % k); print("DONE", k); get_tree().quit()
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % n)
