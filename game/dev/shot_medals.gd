extends Node
## Every goal has a sign: check.sh shot_medals. A sign that draws nothing fails.
func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/goals.json")); var kinds: Array = data.tracks.map(func(t: Dictionary) -> String: return t.id); var bg := ColorRect.new(); bg.color = Color("271a13"); bg.size = Vector2(1200, 200); add_child(bg)
	for i in kinds.size(): var m := PageBits.Medal.new(kinds[i], 60.0); m.position = Vector2(10 + (i % 16) * 70, 20); add_child(m); m.size = m.custom_minimum_size
	await get_tree().create_timer(0.6).timeout; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.save_png("res://shots/medals.png"); var bad := 0; var f := im.get_width() / get_viewport().get_visible_rect().size.x
	for i in kinds.size():
		var lit := 0; for x in range(12, 48): for y in range(12, 48): if im.get_pixelv(Vector2i(Vector2(10 + (i % 16) * 70 + x, 20 + y) * f)).get_luminance() > 0.4: lit += 1
		if lit < 60: bad += 1; print("FAIL %s has no sign" % kinds[i])
	print("RESULT %d signs, %d missing" % [kinds.size(), bad]); get_tree().quit()
