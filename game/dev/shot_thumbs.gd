extends Node
## Pictures of all card pictures: wt.sh art check shot_thumbs [sheet] [sizes] [locked] [big=s0,s1] [scale=1.5] [measure] [cards]
var root_: Control
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func val(k: String, or_: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with(k + "="): return a.trim_prefix(k + "=")
	return or_
func clear(z: Vector2i) -> void:
	for c in get_children(): c.queue_free()
	var w := get_window(); w.size = z; var b := ColorRect.new(); b.color = Color("271a13"); b.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(b); root_ = Control.new(); add_child(root_); await get_tree().process_frame
func one(k: String, at: Vector2, z: Vector2, dim := false, name_ := true) -> Thumb:
	var t := Thumb.new(k, z); t.radius = 6; t.put(dim); t.position = at; root_.add_child(t); t.size = z
	if name_: var l := Kit.text(k, 12, Pal.MUTED); l.position = at + Vector2(2, z.y - 1); root_.add_child(l)
	return t
func settle() -> void:
	for i in 300: await get_tree().process_frame; if root_.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is Thumb and (x as Thumb).pic == null).is_empty(): break
	await wait(0.1)
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % n)
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); DirAccess.make_dir_recursive_absolute("res://shots"); var K := float(val("scale", "1")); get_window().content_scale_factor = K; var tag := "" if K == 1.0 else "_%s" % K; var all := Thumb.kinds()
	for dim: bool in [false, true]: if ("sheet" in a and not dim) or ("locked" in a and dim):
		await clear(Vector2i(Vector2(8 * 160 + 10, 5 * 108 + 6) * K)); for i in all.size(): one(all[i], Vector2(10 + (i % 8) * 160, 8 + int(i / 8.0) * 108), Vector2(150, 84), dim)
		await settle(); await snap("t_%s%s" % ["locked" if dim else "sheet", tag])
	if "sizes" in a:
		await clear(Vector2i(Vector2(1330, 1010) * K)); for i in all.size(): one(all[i], Vector2(8 + (i % 18) * 73, 8 + int(i / 18.0) * 84), Vector2(64, 64))
		for i in all.size(): one(all[i], Vector2(8 + (i % 13) * 101, 262 + int(i / 13.0) * 90), Vector2(96, 72), false, false)
		for i in 20: one(all[i * 2 % all.size()], Vector2(8 + (i % 5) * 264, 536 + int(i / 5.0) * 124), Vector2(260, 120), i % 7 == 6, false)
		await settle(); await snap("t_sizes" + tag)
	if val("big", "") != "":
		var ks := val("big", "").split(","); await clear(Vector2i(1500, ceili(ks.size() / 3.0) * 290 + 10)); get_window().content_scale_factor = 1.0
		for i in ks.size(): one(ks[i].trim_suffix("-"), Vector2(8 + (i % 3) * 498, 8 + int(i / 3.0) * 290), Vector2(490, 274), ks[i].ends_with("-"))
		await settle(); await snap("t_big" + val("tag", ""))
	if "cards" in a:        # as on a page: 30 cards with round tops, some under the mouse, some half way to open
		await clear(Vector2i(Vector2(1080, 640) * K)); var t0 := Time.get_ticks_msec(); var worst := 0; var mine: Array[Thumb] = []
		for i in 30: var t := one(all[i], Vector2(12 + (i % 6) * 176, 10 + int(i / 6.0) * 124), Vector2(166, 84), i % 5 == 4, false); t.round_bottom = false; mine.append(t)
		while mine.any(func(t: Thumb) -> bool: return t.pic == null): var b := Time.get_ticks_usec(); await get_tree().process_frame; worst = maxi(worst, Time.get_ticks_usec() - b)
		print("RESULT 30 pictures in %d ms, longest frame %.1f ms, %.1f MB kept" % [Time.get_ticks_msec() - t0, worst / 1000.0, ThumbOven.full / 1048576.0])
		var drawn := [0]; for t in mine: t.draw.connect(func() -> void: drawn[0] += 1)
		await wait(0.5); print("RESULT drawn again while nothing happens: %d, oven at work: %s, pictures left in it: %d" % [drawn[0], ThumbOven.one.is_processing(), ThumbOven.one.get_child_count()])
		for i in 3: mine[6 + i].hot = 1.0
		await snap("t_cards" + tag); for i in [4, 9, 14]: mine[i].put(false)
		mine[2].put(true); while mine[4].before == null: await get_tree().process_frame
		await wait(0.17); await snap("t_cards_fade" + tag); await wait(0.5); await snap("t_cards_open" + tag)
	if "measure" in a:        # how far does each subject reach in truth?
		for k in all:
			var v := SubViewport.new(); v.size = Vector2i(1000, 800); v.transparent_bg = true; v.render_target_update_mode = SubViewport.UPDATE_ONCE; var t := ThumbArt.new().build(k); t.position = Vector2(500, 700); t.scale = Vector2(6, 6); v.add_child(t); add_child(v); await RenderingServer.frame_post_draw
			var img := v.get_texture().get_image(); var u := img.get_used_rect(); var r := Rect2((Vector2(u.position) - Vector2(500, 700)) / 6.0, Vector2(u.size) / 6.0); var f := t.frame; v.queue_free()
			if absf(r.position.x - f.position.x) > 1.0 or absf(r.position.y - f.position.y) > 1.0 or absf(r.end.x - f.end.x) > 1.0 or absf(r.end.y) > 1.6: print("RESULT %s = Rect2(%d, %d, %d, %d) not %s" % [k, floori(r.position.x + 0.3), floori(r.position.y + 0.3), ceili(r.end.x - 0.3) - floori(r.position.x + 0.3), -floori(r.position.y + 0.3), f])
			if r.end.y > 2.6: print("RESULT LOW %s %.1f" % [k, r.end.y])
	print("DONE"); get_tree().quit()
