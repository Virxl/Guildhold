class_name StationCard
## The step you are on, and what somebody has to say.


## The step you are on, in one line and one line of help. Clicking it shows you where.
class Plaque extends Button:
	var title := ""; var help := ""; var v := 0.0; var done := false
	var later := Kit.button(Hud.words.goals.later, "soft", 14)        # for a step nobody has to do now
	func _init() -> void: custom_minimum_size = Vector2(540, 74); focus_mode = FOCUS_NONE; mouse_default_cursor_shape = CURSOR_POINTING_HAND; size_flags_vertical = SIZE_SHRINK_CENTER; add_theme_stylebox_override("normal", Kit.panel()); add_theme_stylebox_override("hover", Kit.panel(true)); add_theme_stylebox_override("pressed", Kit.panel()); var ring := Kit.flat(Color(0, 0, 0, 0), 6, Pal.CREAM); ring.draw_center = false; add_theme_stylebox_override("focus", ring); add_child(Kit.Trim.new()); (get_child(0) as Control).set_anchors_preset(PRESET_FULL_RECT); later.visible = false; later.focus_mode = FOCUS_NONE; add_child(later); resized.connect(_fit)
	func _fit() -> void: later.size = Vector2(70, 34); later.position = Vector2(size.x - 84.0, 20)
	func wait(yes: bool) -> void: if yes != later.visible: later.visible = yes; _fit(); queue_redraw()
	func put(a: String, b: String, share: float, met: bool) -> void:
		share = snappedf(clampf(share, 0, 1), 0.004)
		if a == title and b == help and share == v and met == done: return
		title = a; help = b; v = share; done = met; queue_redraw()
	func _draw() -> void:
		if Phone.on: _narrow(); return
		var m := Vector2(34, 35); draw_circle(m, 15.5, Pal.DEEP, true, -1, true); draw_arc(m, 15.5, 0, TAU, 40, Pal.LINE, 2.4, true)
		if done: draw_arc(m, 15.5, 0, TAU, 40, Pal.GOOD, 2.6, true); draw_polyline(PackedVector2Array([m + Vector2(-6, 0.5), m + Vector2(-1.5, 5), m + Vector2(7, -5)]), Pal.GOOD, 2.6, true)
		else:
			if v > 0.0: draw_arc(m, 15.5, -PI / 2, -PI / 2 + TAU * v, 40, Pal.EMBER, 2.8, true)
			draw_colored_polygon(Kit.star(m + Vector2(0, 0.6), 8.6), Pal.EMBER)
		draw_string(Kit.serif(), Vector2(64, 32), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - (164 if later.visible else 80), 21, Pal.GOOD if done else Pal.CREAM); draw_string(Kit.sans(), Vector2(64, 54), help, HORIZONTAL_ALIGNMENT_LEFT, size.x - (164 if later.visible else 80), 15, Pal.CREAM.darkened(0.08))
	## On a phone it is only as wide as the town beside the upgrades, so the help has two lines.
	func _narrow() -> void:
		var m := Vector2(26, 27); var x := 50.0; var w := size.x - x - (92.0 if later.visible else 14.0); draw_circle(m, 14.0, Pal.DEEP, true, -1, true); draw_arc(m, 14.0, 0, TAU, 40, Pal.GOOD if done else Pal.LINE, 2.4, true)
		if done: draw_polyline(PackedVector2Array([m + Vector2(-6, 0.5), m + Vector2(-1.5, 5), m + Vector2(7, -5)]), Pal.GOOD, 2.6, true)
		else:
			if v > 0.0: draw_arc(m, 14.0, -PI / 2, -PI / 2 + TAU * v, 40, Pal.EMBER, 2.8, true)
			draw_colored_polygon(Kit.star(m + Vector2(0, 0.6), 7.8), Pal.EMBER)
		var z := 19; while z > 15 and Kit.serif().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > w: z -= 1
		draw_string(Kit.serif(), Vector2(x, 24), title, HORIZONTAL_ALIGNMENT_LEFT, w, z, Pal.GOOD if done else Pal.CREAM); draw_multiline_string(Kit.sans(), Vector2(x, 44), help, HORIZONTAL_ALIGNMENT_LEFT, w, 14, 2, Pal.CREAM.darkened(0.08))
