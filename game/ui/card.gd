class_name StationCard
## The step you are on, and what somebody has to say.


## The step you are on, in one line and one line of help. Clicking it shows you where.
class Plaque extends Button:
	var title := ""; var help := ""; var v := 0.0; var done := false
	func _init() -> void: custom_minimum_size = Vector2(540, 74); focus_mode = FOCUS_NONE; mouse_default_cursor_shape = CURSOR_POINTING_HAND; size_flags_vertical = SIZE_SHRINK_CENTER; add_theme_stylebox_override("normal", Kit.panel()); add_theme_stylebox_override("hover", Kit.panel(true)); add_theme_stylebox_override("pressed", Kit.panel()); var ring := Kit.flat(Color(0, 0, 0, 0), 6, Pal.CREAM); ring.draw_center = false; add_theme_stylebox_override("focus", ring); add_child(Kit.Trim.new()); (get_child(0) as Control).set_anchors_preset(PRESET_FULL_RECT)
	func put(a: String, b: String, share: float, met: bool) -> void:
		share = snappedf(clampf(share, 0, 1), 0.004)
		if a == title and b == help and share == v and met == done: return
		title = a; help = b; v = share; done = met; queue_redraw()
	func _draw() -> void:
		var m := Vector2(34, 35); draw_circle(m, 15.5, Color("1f1510"), true, -1, true); draw_arc(m, 15.5, 0, TAU, 40, Color("6f5643"), 2.4, true)
		if done: draw_arc(m, 15.5, 0, TAU, 40, Pal.GOOD, 2.6, true); draw_polyline(PackedVector2Array([m + Vector2(-6, 0.5), m + Vector2(-1.5, 5), m + Vector2(7, -5)]), Pal.GOOD, 2.6, true)
		else:
			if v > 0.0: draw_arc(m, 15.5, -PI / 2, -PI / 2 + TAU * v, 40, Pal.EMBER, 2.8, true)
			draw_colored_polygon(Kit.star(m + Vector2(0, 0.6), 8.6), Pal.EMBER)
		draw_string(Kit.serif(), Vector2(64, 32), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 80, 21, Pal.GOOD if done else Pal.CREAM); draw_string(Kit.sans(), Vector2(64, 54), help, HORIZONTAL_ALIGNMENT_LEFT, size.x - 80, 15, Pal.CREAM.darkened(0.08))


## Somebody has something to say: their face, their name and one line.
class Speech extends PanelContainer:
	var until := 0.0
	func _init() -> void: visible = false; mouse_filter = MOUSE_FILTER_STOP; add_theme_stylebox_override("panel", Kit.panel()); custom_minimum_size.x = 200
	func say(m: Dictionary, line_: String) -> void:
		for c in get_children(): remove_child(c); c.queue_free()
		var all := Kit.col(7); add_child(Kit.pad(all, 12, 11, 12, 12)); var h := Kit.row(9); all.add_child(h); h.add_child(Kit.Face.new(m, 42)); var v := Kit.col(-1); v.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(v); v.add_child(Kit.text(m.name, 14, Pal.CREAM, "bold")); v.add_child(Kit.text(str(m.get("trade", "")), 14, Pal.MUTED)); var l := Kit.wrap(line_, 15, Pal.CREAM, "serif"); l.custom_minimum_size.x = 176; all.add_child(l)
		visible = true; reset_size(); modulate.a = 0.0; create_tween().tween_property(self, "modulate:a", 1.0, 0.3); until = Time.get_ticks_msec() / 1000.0 + 14.0
	func _process(_d: float) -> void: if visible and Time.get_ticks_msec() / 1000.0 > until: visible = false
	func _gui_input(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed: visible = false; accept_event()
