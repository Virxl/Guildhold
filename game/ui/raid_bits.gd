class_name RaidBits
## The pieces of the Raid panel and of the card after a raid: the picture of a target, its stars, the three strengths and the two buttons.

const GOLD := Color("e6bf7a")
const DONE := Color("8fae62")        # a bar that is full
const ICONS: Array[String] = ["guns", "tools", "horses"]


## The word is cut off with dots when it is too long for its place.
static func short(l: Label, w := 0.0) -> Label: l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; l.clip_text = true; l.custom_minimum_size.x = w; return l
static func shade(l: Label) -> Label: l.add_theme_color_override("font_shadow_color", Color(0.05, 0.02, 0.02, 0.7)); l.add_theme_constant_override("shadow_offset_x", 0); l.add_theme_constant_override("shadow_offset_y", 1); l.add_theme_constant_override("shadow_outline_size", 4); return l


## A target in its own country, in the evening. words is room kept dark on the left for its name. One you have not reached is only a shape.
class Pic extends Control:
	const SKY := {plains = ["5b3148", "f0a55c"], desert = ["7a3330", "f4b266"], mountains = ["3f3a5c", "dd9070"]}
	const FAR := {plains = "6e3b3c", desert = "8a4a38", mountains = "5a4560"}
	const SPAN := {train = Vector2(-86, 98), bank = Vector2(-58, 62), coach = Vector2(-108, 44), bridge = Vector2(-126, 126), boat = Vector2(-96, 106), mine = Vector2(-82, 82)}        # how far each reaches to the left and right
	var floor_ := 14.0; var land := "plains"; var dark := false; var words := 0.0; var seed_ := 1.0; var tower: Tower; var over: Control; var n := 0; var kind := ""; var done := false
	func _init(w: Dictionary, at: int, z: Vector2, robbed := false, unknown := false, left := 0.0) -> void:
		custom_minimum_size = z; clip_contents = true; mouse_filter = MOUSE_FILTER_IGNORE; land = w.land; dark = unknown; words = left; n = at; kind = w.silhouette; done = robbed or unknown; seed_ = 3.0 + at % 12; if z.y < 100.0: floor_ = 8.0
		tower = Tower.new(); add_child(tower); over = Control.new(); over.set_anchors_preset(PRESET_FULL_RECT); over.mouse_filter = MOUSE_FILTER_IGNORE; over.draw.connect(_over); add_child(over); resized.connect(_fit); _fit()
	func _ready() -> void:
		put(0.0); if dark: tower.modulate = Color("1a1013"); tower.hoist.visible = false; tower.lamps.visible = false
	## What the gang has brought so far stands beside it.
	func put(ready_: float) -> void: tower.show_state(kind, ready_, 10 if done else 0, done, n)
	func _fit() -> void:
		var z := size.max(custom_minimum_size); var s: Vector2 = SPAN[kind]; var from := maxf(0.0, words - 46.0); var gear := 0.0 if done else 34.0; var k := minf(1.25, minf((z.x - from - 12.0) / (s.y - s.x + gear), (z.y - floor_ - 9.0) / (Tower.TOPS[kind] + 2.0)))
		tower.scale = Vector2(k, k); tower.position = Vector2(from + (z.x - from) / 2.0 - (s.x + s.y + gear) / 2.0 * k, z.y - floor_)
	func _draw() -> void:
		var z := size; var y := z.y - floor_; var a := Color(SKY[land][0]); var b := Color(SKY[land][1]); var hill := Color(FAR[land]); var soil := Color("6d4027")
		if dark: a = Color("241a22"); b = Color("4c3436"); hill = Color("33242a"); soil = Color("22161a")
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(z.x, 0), Vector2(z.x, y), Vector2(0, y)]), PackedColorArray([a, a, b, b]))
		if not dark: var sun := Vector2(words + (z.x - words) * 0.80, y - z.y * 0.34); draw_circle(sun, z.y * 0.30, Color(1.0, 0.86, 0.55, 0.14), true, -1, true); draw_circle(sun, z.y * 0.17, Color("ffdf9a"), true, -1, true)
		var v := PackedVector2Array([Vector2(0, y)]); var x := 0.0; var i := 0
		while x < z.x + 40.0:
			var h := z.y * (0.12 + 0.16 * Pal.hash1(i * 2.3 + seed_)); var w := z.y * (0.45 + 0.5 * Pal.hash1(i * 4.7 + seed_))
			match land:
				"desert": v.append_array([Vector2(x, y - h * 0.3), Vector2(x + w * 0.12, y - h * 1.5), Vector2(x + w * 0.62, y - h * 1.5), Vector2(x + w * 0.76, y - h * 0.3)])
				"mountains": v.append_array([Vector2(x, y - h * 0.5), Vector2(x + w * 0.5, y - h * 2.0)])
				_: for q in 4: v.append(Vector2(x + w * q / 4.0, y - h * (0.55 + 0.45 * sin(q / 4.0 * PI))))
			x += w; i += 1
		v.append(Vector2(x, y)); draw_colored_polygon(v, hill); draw_rect(Rect2(0, y, z.x, floor_), soil); draw_rect(Rect2(0, y, z.x, 1.2), soil.lightened(0.22))
	func _over() -> void:
		if words > 0.0: var c := Color(0.11, 0.055, 0.045, 0.94); var e := Color(c, 0.0); var z := size; var x := words * 0.62; var x2 := words + 74.0; over.draw_rect(Rect2(0, 0, x, z.y), c); over.draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x2, 0), Vector2(x2, z.y), Vector2(x, z.y)]), PackedColorArray([c, e, e, c]))


## Three stars: filled when won. aim is the one the next raid here is for.
class Stars extends Control:
	var won := 0; var aim := -1; var r := 9.0; var grow := 1.0; var rays := 0.0
	func _init(have: int, radius := 9.0, for_next := false) -> void: won = have; r = radius; aim = have if for_next else -1; custom_minimum_size = Vector2(r * 6.0 + r * 0.55 * 2, r * 2.0 + 2.0); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func at(i: int) -> Vector2: return Vector2(size.x / 2 + (i - 1) * r * 2.55, size.y / 2 + r * 0.08)
	func _draw() -> void:
		for i in 3:
			var last := i == won - 1; var k := grow if last else 1.0; var v := Kit.star(at(i), r, 0.46); var ring := v.duplicate(); ring.append(v[0])
			if i < won and last and grow < 1.0: draw_polyline(ring, Color("7d6452"), 1.4, true)
			if i < won and k > 0.01:
				if last and rays > 0.0: for q in 10: var d := Vector2.from_angle(q * TAU / 10 + 0.3); draw_line(at(i) + d * r * (1.2 + (1.0 - rays) * 0.5), at(i) + d * r * (1.35 + (1.0 - rays) * 0.6), Color(Pal.EMBER, rays), 2.0, true)
				v = Kit.star(at(i), r * k, 0.46); ring = v.duplicate(); ring.append(v[0]); draw_colored_polygon(v, GOLD); draw_polyline(ring, GOLD.lightened(0.25), 1.2, true)
			elif i == aim: draw_colored_polygon(v, Color(Pal.EMBER, 0.16)); draw_polyline(ring, Pal.EMBER, 1.8, true)
			elif i >= won: draw_polyline(ring, Color("7d6452"), 1.4, true)
	func _set_grow(x: float) -> void: grow = x; queue_redraw()
	func _set_rays(x: float) -> void: rays = x; queue_redraw()
	func pop() -> void: _set_grow(0.0); var t := create_tween(); t.tween_method(_set_grow, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.parallel().tween_method(_set_rays, 1.0, 0.0, 0.9).set_delay(0.12)


## What each strength is: a revolver, a crowbar and a hammer, a horse.
class Sign extends Control:
	var kind := ""; var c := Pal.CREAM; var k := 1.0
	func _init(what: String, z := 38.0, col := Pal.CREAM) -> void: kind = what; c = col; k = z / 38.0; custom_minimum_size = Vector2(z, z); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func tint(x: Color) -> void: if x != c: c = x; queue_redraw()
	func _p(a: Array) -> PackedVector2Array:
		var v := PackedVector2Array(); for i in range(0, a.size(), 2): v.append(Vector2(a[i], a[i + 1]))
		return v
	func _shape(a: Array, col: Color) -> void: var v := _p(a); draw_colored_polygon(v, col); v.append(v[0]); draw_polyline(v, col, 0.8, true)
	func _draw() -> void:
		draw_set_transform(size / 2, 0.0, Vector2(k, k)); var d := c.darkened(0.55)
		match kind:
			"guns":
				_shape([-17, -8.4, 5, -8.4, 5, -4.0, -17, -4.0], c); _shape([-17, -10.6, -14.6, -10.6, -14.2, -8, -17, -8], c); _shape([-2, -9.8, 9.6, -9.8, 9.6, 0.8, -2, 0.8], c); _shape([9, -8.6, 12.6, -11.6, 14.6, -10.6, 13, -7, 13.8, -3, 17, 9.6, 15.6, 12.2, 9.4, 12.6, 8.4, 11, 7.6, 1.6, 9, 0], c)
				for x: float in [0.6, 3.8, 7.0]: draw_line(Vector2(x, -7.8), Vector2(x, -1.2), d, 1.3, true)
				draw_arc(Vector2(3.6, 3.0), 4.2, -0.2, PI, 14, c, 1.7, true); draw_line(Vector2(3.4, 0.6), Vector2(2.6, 4.4), c, 1.5, true)
			"tools":
				draw_polyline(_p([-12.6, 13.6, 7.4, -7.2, 9.8, -11.6, 13.6, -13.4]), c, 3.4, true); draw_line(Vector2(-12.6, 13.6), Vector2(-15.4, 12.8), c, 3.0, true)        # the crowbar
				draw_line(Vector2(13.4, 13.6), Vector2(-5.4, -6.0), d, 6.0, true); draw_line(Vector2(13.4, 13.6), Vector2(-5.4, -6.0), c, 3.4, true); _shape([-13.6, -3.2, -4.0, -13.2, 0.8, -9.0, -9.0, 1.2], c); _shape([-3.4, -13.8, 2.8, -15.6, 3.4, -13.8, 0.6, -9.4], c)
			"horses":
				_shape([-9.6, 15, -10.8, 6.4, -7.8, -1.2, -3.6, -7.2, 0.4, -10.8, 1.2, -15.4, 4.2, -11.8, 8.2, -9.6, 11.2, -5.0, 15.2, 1.8, 15.0, 5.2, 11.6, 7.0, 8.4, 5.0, 4.6, 3.6, 3.6, 7.0, 6.6, 15], c); _shape([-1.0, -10.4, -8.6, -6.6, -13.0, 0.4, -14.4, 8.6, -12.6, 12.6, -10.8, 5.4, -7.6, -1.6, -3.4, -7.4], c.darkened(0.30)); draw_circle(Vector2(6.0, -4.6), 1.3, d, true, -1, true); draw_line(Vector2(8.8, -8.6), Vector2(5.0, 3.4), d, 1.2, true); draw_circle(Vector2(13.0, 2.6), 0.8, d, true, -1, true)


## Buys strength: what you get on the left, what it costs on the right. While you cannot pay, a thin line shows how near you are.
class Buy extends Button:
	var a := ""; var b := ""; var can := false; var near := 0.0
	func _init() -> void: custom_minimum_size = Vector2(178, 44); size_flags_vertical = SIZE_SHRINK_CENTER; mouse_default_cursor_shape = CURSOR_POINTING_HAND; Kit.paint(self, "wait")
	func put(word: String, price: String, ok: bool, share: float) -> void:
		share = snappedf(clampf(share, 0.0, 1.0), 0.01)
		if word == a and price == b and ok == can and share == near: return
		if ok != can: Kit.paint(self, "go" if ok else "wait")
		a = word; b = price; can = ok; near = share; queue_redraw()
	func _draw() -> void:
		var c := Color("231605") if can else Pal.MUTED; var y := size.y / 2 + 5; draw_string(Kit.sans(true), Vector2(14, y), a, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, c); draw_string(Kit.sans(true), Vector2(0, y), b, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 14, 15, c)
		if not can: var s := Kit.flat(Color(0, 0, 0, 0), 4, Color("5b4637")); s.draw_center = false; draw_style_box(s, Rect2(Vector2.ZERO, size)); draw_rect(Rect2(4, size.y - 4, (size.x - 8) * near, 2), Color("d9b36c"))


## One of the three strengths: what it is, how much you have, and the button that gets you more. Without the button it only tells.
class Bar extends HBoxContainer:
	var raid: Raid; var b := 0; var n := 0; var slim := false; var many := 1
	var sign_: Sign; var num: Label; var track: Control; var buy: Buy; var full: Control; var share := 0.0; var to := 0.0; var flash := 0.0
	func _init(r: Raid, bar: int, target: int, only_tell := false) -> void:
		raid = r; b = bar; n = target; slim = only_tell; add_theme_constant_override("separation", 14 if not slim else 9); mouse_filter = MOUSE_FILTER_PASS; size_flags_horizontal = SIZE_EXPAND_FILL
		var w: Dictionary = raid.words.bars[b]; sign_ = Sign.new(ICONS[b], 40.0 if not slim else 28.0); add_child(sign_)
		var v := Kit.col(5); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.size_flags_vertical = SIZE_SHRINK_CENTER; v.mouse_filter = MOUSE_FILTER_IGNORE; add_child(v); var h := Kit.row(8); h.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(h)
		h.add_child(Kit.text(w.name, 17 if not slim else 14, Pal.CREAM, "bold"))
		if not slim: var use := Kit.text(w.use, 14, Pal.MUTED); var low := Kit.pad(use, 0, 0, 0, 1); low.mouse_filter = MOUSE_FILTER_IGNORE; low.size_flags_vertical = SIZE_SHRINK_END; h.add_child(low)
		h.add_child(Kit.push()); num = Kit.text("", 16 if not slim else 14, Pal.CREAM, "bold"); num.size_flags_vertical = SIZE_SHRINK_END; h.add_child(num)
		track = Control.new(); track.custom_minimum_size = Vector2(0, 14 if not slim else 6); track.mouse_filter = MOUSE_FILTER_IGNORE; track.draw.connect(_track); track.resized.connect(track.queue_redraw); v.add_child(track)
		if slim: return
		var place := Control.new(); place.custom_minimum_size = Vector2(178, 44); place.size_flags_vertical = SIZE_SHRINK_CENTER; place.mouse_filter = MOUSE_FILTER_IGNORE; add_child(place); buy = Buy.new(); place.add_child(buy)
		full = Kit.row(8); full.alignment = BoxContainer.ALIGNMENT_CENTER; full.size = place.custom_minimum_size; full.mouse_filter = MOUSE_FILTER_IGNORE; full.pivot_offset = full.size / 2; var t := Kit.Tick.new(); t.modulate = Pal.GOOD; full.add_child(t); full.add_child(Kit.text(raid.words.ui.full, 16, Pal.GOOD, "bold")); place.add_child(full)
	func motion() -> bool: return raid.game.settings.motion
	func refresh(first := false) -> void:
		var have := raid.have(b); var need := raid.need(n, b); var ok := have >= need; num.text = "%d / %d" % [have, need]; num.add_theme_color_override("font_color", Pal.GOOD if ok else Pal.CREAM); sign_.tint(Pal.GOOD if ok else Pal.CREAM); to = minf(1.0, have / float(need))
		if first or not motion(): share = to; track.queue_redraw()
		var u: Dictionary = raid.words.ui; tooltip_text = "\n".join([u.from_training % raid.lv[b], u.from_gang % raid.gang(b), u.from_you % raid.yours(b), u.from_who % [raid.game.role_name(b), Raid.LEVELS_EACH]])
		if slim: return
		if ok and not full.visible and not first and motion(): full.scale = Vector2.ONE * 0.6; create_tween().tween_property(full, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		buy.visible = not ok; full.visible = ok; many = raid.buy_count(b); var cost := raid.cost(b, many); buy.put(u.buy % [many, raid.words.bars[b].one if many == 1 else raid.words.bars[b].name], Kit.cost(cost), raid.can_train(b, many), raid.game.rules.bank / maxf(cost, 0.01))
	## What was just bought: the bar slides on and the number jumps.
	func pop(count: int) -> void:
		if not motion(): return
		flash = 1.0; num.pivot_offset = num.size / 2; num.scale = Vector2.ONE * 1.35; num.create_tween().tween_property(num, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var l := RaidBits.shade(Kit.text("+%d" % count, 20, Color("ffe2ac"), "bold")); track.add_child(l); l.position = Vector2(track.size.x - num.size.x - 46.0, -14); var t := l.create_tween().set_parallel(); t.tween_property(l, "position:y", -34.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); t.tween_property(l, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN); t.chain().tween_callback(l.queue_free)
	func _process(d: float) -> void:
		if absf(share - to) < 0.0005 and flash <= 0.0: return
		share = to if absf(share - to) < 0.002 else lerpf(share, to, 1.0 - exp(-d * 9.0)); flash = maxf(0.0, flash - d * 1.8); track.queue_redraw()
	func _track() -> void:
		var z := track.size; var r := int(z.y / 2); track.draw_style_box(Kit.flat(Color("150d0a"), r, Color("55413a")), Rect2(Vector2.ZERO, z)); var w := (z.x - 4) * share
		if w < 2.0: return
		var ok := to >= 1.0; var c := (DONE if ok else Color("d29a4c")).lerp(Color("fff0c8"), flash * 0.7); track.draw_style_box(Kit.flat(c, maxi(1, r - 2)), Rect2(2, 2, maxf(w, z.y - 4), z.y - 4))
		if z.y > 8: track.draw_rect(Rect2(6, 3.5, maxf(0.0, w - 9), 2), Color(1, 1, 1, 0.20))


## The one big button. It glows when everything is ready, and until then says what is not.
class Go extends Button:
	var word := ""; var why := ""; var t := 0.0; var moves := true
	func _init(s: String) -> void:
		word = s; custom_minimum_size = Vector2(0, 58); disabled = true
		for q in ["normal", "hover", "pressed", "disabled"]: add_theme_stylebox_override(q, StyleBoxEmpty.new())
		var ring := Kit.flat(Color(0, 0, 0, 0), 5, Pal.CREAM); ring.draw_center = false; ring.set_border_width_all(2); ring.set_expand_margin_all(3.0); add_theme_stylebox_override("focus", ring); mouse_entered.connect(queue_redraw); mouse_exited.connect(queue_redraw)
	func put(ok: bool, line: String, motion: bool) -> void:
		if ok != disabled and line == why and moves == motion: return
		disabled = not ok; why = line; moves = motion; mouse_default_cursor_shape = CURSOR_POINTING_HAND if ok else CURSOR_ARROW; queue_redraw()
	func _process(d: float) -> void: if not disabled and moves: t += d; queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size); var m := size.x / 2
		if disabled: draw_style_box(Kit.flat(Color("1d1410"), 5, Color("4a3930")), r); draw_string(Kit.sans(true), Vector2(0, 25), word, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Pal.FAINT); draw_string(Kit.sans(), Vector2(0, 46), why, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Pal.MUTED); return
		var g := 0.5 - 0.5 * cos(t * 2.6) if moves else 0.6; var s := Kit.flat(Color("ffc478") if is_hovered() else Color("f3ad55").lerp(Color("ffbe6a"), g), 5, Color("7c5220")); s.border_width_bottom = 3; s.shadow_color = Color(1.0, 0.68, 0.28, 0.20 + 0.22 * g); s.shadow_size = int(9 + 7 * g)
		draw_style_box(s, r); draw_rect(Rect2(5, 1, size.x - 10, 1), Color(1, 0.95, 0.82, 0.7)); var w := Kit.sans(true).get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x; draw_string(Kit.sans(true), Vector2(0, size.y / 2 + 7), word, HORIZONTAL_ALIGNMENT_CENTER, size.x, 21, Color("231605"))
		for x: float in [-1, 1]: draw_colored_polygon(Kit.star(Vector2(m + x * (w / 2 + 24), size.y / 2), 7.0), Color("7c4a14"))


## One of the two words at the top of the panel.
class Tab extends Button:
	var on := false; var mark := false
	func _init(s: String, active: bool) -> void:
		on = active; text = s; mouse_default_cursor_shape = CURSOR_POINTING_HAND; add_theme_font_override("font", Kit.serif()); add_theme_font_size_override("font_size", 22)
		for n in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(n, Kit.flat(Color(0, 0, 0, 0), 0, Color.TRANSPARENT, 0, 4))
		for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: add_theme_color_override(n, Pal.CREAM if on or n == "font_hover_color" else Pal.FAINT)
	func put(m: bool) -> void: if m != mark: mark = m; queue_redraw()
	func _draw() -> void:
		if on: draw_rect(Rect2(0, size.y - 2, size.x, 2), Pal.EMBER)
		elif has_focus(true): draw_rect(Rect2(0, size.y - 2, size.x, 2), Pal.CREAM)
		if mark: draw_circle(Vector2(size.x + 9, 11), 3, Pal.EMBER, true, -1, true)


## A target in the list: its picture, its name and its stars.
class Cell extends Button:
	var hint: Label
	func _init(w: Dictionary, n: int, stars: int, name_: String, known: bool, next: bool, wide: float) -> void:
		custom_minimum_size = Vector2(wide, 112); Kit.card(self, next); mouse_default_cursor_shape = CURSOR_POINTING_HAND if known else CURSOR_ARROW; disabled = not known; add_theme_stylebox_override("disabled", Kit.flat(Color("1f1512"), 4, Color("3f2f27")))
		var v := Kit.col(0); v.set_anchors_preset(PRESET_FULL_RECT); v.mouse_filter = MOUSE_FILTER_IGNORE; var pic := Pic.new(w, n, Vector2(wide - 2, 62), known and not next, not known); v.add_child(pic); add_child(Kit.pad(v, 1, 1, 1, 1)); (get_child(0) as Control).set_anchors_preset(PRESET_FULL_RECT); (get_child(0) as Control).mouse_filter = MOUSE_FILTER_IGNORE
		var l := RaidBits.short(Kit.text(name_, 14, Pal.CREAM if known else Pal.FAINT, "bold")); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(Kit.gap(0, 3)); v.add_child(l); var s := Stars.new(stars, 6.5); if not known: s.modulate.a = 0.5
		var h := Kit.row(8); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.mouse_filter = MOUSE_FILTER_IGNORE; h.custom_minimum_size.y = 20; h.add_child(s); hint = Kit.text("", 13, Pal.EMBER, "bold"); hint.visible = false; h.add_child(hint); v.add_child(h)
	func put(s: String) -> void: hint.visible = s != ""; hint.text = s
