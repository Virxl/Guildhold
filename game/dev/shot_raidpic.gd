extends Control
## All twelve targets as they look on the Raid page: check shot_raidpic
func _ready() -> void:
	get_window().size = Vector2i(2040, 1160); get_window().position = Vector2i(20000, 0); DirAccess.make_dir_recursive_absolute("res://shots"); var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json")); var g := Game.new(c); g.me.role = 1
	for page in 2:
		var g2 := GridContainer.new(); g2.columns = 2; add_child(g2)
		for i in 6: var n := page * 6 + i; var p := RaidPic.new(c.weeks[n], n, Vector2(1008, 268), n == 7, false, 360.0, 50.0, g.members()); g2.add_child(p); p.put([0.1, 0.4, 0.6, 0.9, 1.0, 1.0][i])
		await get_tree().create_timer(0.8).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/pic_%d.png" % page); g2.queue_free()
	var g3 := GridContainer.new(); g3.columns = 4; add_child(g3); for n in 12: g3.add_child(RaidPic.new(c.weeks[n], n, Vector2(243, 130), n < 2, n > 7))
	await get_tree().create_timer(0.8).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/pic_small.png"); print("DONE"); get_tree().quit()
