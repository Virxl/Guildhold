class_name Kit
## The building blocks of the interface. Few of them, on purpose: dark boards with brass corners, worn paper, and one amber button.

const BRASS := Color("b8945a")
const PAPER := Color("dcc49a")
const PRINT := Color("2c1a0f")        # the ink on paper
const PRINT_2 := Color("5a3e27")      # and the paler ink

static var _serif: SystemFont
static var _sans: SystemFont
static var _bold: SystemFont


static func serif() -> Font:
	if _serif == null: _serif = SystemFont.new(); _serif.font_names = PackedStringArray(["Palatino Linotype", "Book Antiqua", "Palatino", "Georgia", "serif"]); _serif.antialiasing = TextServer.FONT_ANTIALIASING_GRAY; _serif.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER
	return _serif
static func sans(bold := false) -> Font:
	if _sans == null:
		_sans = SystemFont.new(); _bold = SystemFont.new()
		for f: SystemFont in [_sans, _bold]: f.font_names = PackedStringArray(["Segoe UI Variable Text", "Segoe UI", "Noto Sans", "sans-serif"]); f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY; f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER
		_bold.font_weight = 600
	return _bold if bold else _sans


static func text(s: String, size := 14, c := Pal.CREAM, kind := "sans") -> Label:
	var l := Label.new(); l.text = s; l.add_theme_font_override("font", serif() if kind == "serif" else sans(kind == "bold")); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l


static func wrap(s: String, size := 14, c := Pal.CREAM, kind := "sans") -> Label:
	var l := text(s, size, c, kind); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return l


static func flat(bg: Color, radius := 8, border := Color.TRANSPARENT, px := 0, py := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = bg; s.set_corner_radius_all(radius); s.anti_aliasing_size = 0.6
	if border.a > 0: s.set_border_width_all(1); s.border_color = border
	s.content_margin_left = px; s.content_margin_right = px; s.content_margin_top = py; s.content_margin_bottom = py; return s


## An amount of cash: "$1.2k". A price is rounded up, so that it is never more than it says.
static func cash(x: float) -> String: return "$" + Game.fmt(x)
static func cost(x: float) -> String: return "$" + Game.price(x)


## kind: "go" (amber, the one main action), "soft" (outlined), "quiet" (text only); "print" and "note" are the same two on paper
static func button(s: String, kind := "soft", size := 14) -> Button:
	var b := Button.new(); b.text = s; b.focus_mode = Control.FOCUS_ALL; b.add_theme_font_override("font", sans(true)); b.add_theme_font_size_override("font_size", size); b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	paint(b, kind); return b


static func paint(b: Button, kind: String) -> void:
	var bg := Color("f3ad55"); var fg := Color("26170a"); var edge := Color("7c5220"); var hover := Color("ffc478"); var paper := kind in ["print", "note"]
	match kind:
		"soft": bg = Color("48352a"); fg = Pal.CREAM; edge = Color("7d6452"); hover = Color("5c4536")
		"quiet": bg = Color(1, 1, 1, 0); fg = Pal.MUTED; edge = Color.TRANSPARENT; hover = Color(1, 1, 1, 0.06)
		"wait": bg = Color(1, 1, 1, 0.025); fg = Pal.FAINT; edge = Color.TRANSPARENT; hover = Color(1, 1, 1, 0.03)
		"print": bg = Color("5e2a1b"); fg = Color("fbecd0"); edge = Color("38150c"); hover = Color("763825")
		"note": bg = Color(1, 1, 1, 0); fg = PRINT_2; edge = Color.TRANSPARENT; hover = Color(0.17, 0.10, 0.05, 0.10)
	b.add_theme_stylebox_override("normal", flat(bg, 4, edge, 14, 6)); b.add_theme_stylebox_override("hover", flat(hover, 4, edge, 14, 6)); b.add_theme_stylebox_override("pressed", flat(bg.darkened(0.12), 4, edge, 14, 6)); b.add_theme_stylebox_override("disabled", flat(Color("31251f"), 4, Color("493931"), 14, 6))
	if kind in ["go", "print", "soft"]:        # a little thickness, like a plate of metal or a board
		for n in ["normal", "hover"]: var p: StyleBoxFlat = b.get_theme_stylebox(n); p.border_width_bottom = 3 if kind != "soft" else 2
	var ring := flat(Color(0, 0, 0, 0), 4, PRINT if paper else Pal.CREAM); ring.draw_center = false; ring.set_border_width_all(2); ring.set_expand_margin_all(3.0 if kind in ["go", "print"] else 0.0); b.add_theme_stylebox_override("focus", ring)
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: b.add_theme_color_override(n, fg if kind != "quiet" or n == "font_color" else Pal.CREAM)
	b.add_theme_color_override("font_disabled_color", Pal.FAINT)


## Dark boards in a thin frame. The grain is so faint that it never gets in the way of a word.
class Wood extends StyleBox:
	var bg := Color("271a13", 0.97); var frame := Color("6f5643"); var shade := 16; var grain := true
	func _draw(ci: RID, r: Rect2) -> void:
		var s := Kit.flat(bg, 4, frame); s.shadow_color = Color(0.03, 0.01, 0.01, 0.42); s.shadow_size = shade; s.shadow_offset = Vector2(0, 4); s.draw(ci, r)
		if not grain: return
		var y := 11.0; var i := 0
		while y < r.size.y - 8.0:
			var a := 5.0 + 90.0 * Pal.hash1(i * 7.3); var b := r.size.x - 5.0 - 120.0 * Pal.hash1(i * 3.9); var v := PackedVector2Array(); var h := Pal.hash1(i * 5.1); var x := a
			while x < b: v.append(r.position + Vector2(x, y + 1.7 * sin(x * 0.013 + h * 9.0) + 0.8 * sin(x * 0.041 + i))); x += 14.0
			if v.size() > 2: RenderingServer.canvas_item_add_polyline(ci, v, PackedColorArray([Color(1.0, 0.80, 0.60, 0.030) if i % 3 > 0 else Color(0.05, 0.02, 0.0, 0.15)]), 1.0 + h, true)
			y += 7.0 + 15.0 * Pal.hash1(i * 2.7); i += 1
		RenderingServer.canvas_item_add_line(ci, r.position + Vector2(4, 1.6), r.position + Vector2(r.size.x - 4, 1.6), Color(1.0, 0.84, 0.64, 0.16), 1.0)        # light on the top edge


## A sheet of worn paper: a print of a finished job, or a character on the first screen.
class Sheet extends StyleBox:
	var c := Kit.PAPER; var edge := Color("8d6c44"); var seed_ := 1.0; var shade := 12
	func _draw(ci: RID, r: Rect2) -> void:
		var s := Kit.flat(Color(c, 1.0), 2); s.shadow_color = Color(0.03, 0.01, 0.01, 0.45); s.shadow_size = shade; s.shadow_offset = Vector2(0, 4); s.draw(ci, r.grow(-1.5))
		var v := PackedVector2Array(); var n := 0        # the edge is not quite straight
		for side in 4:
			var from: Vector2 = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)][side]; var to: Vector2 = [Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position][side]
			var many := maxi(2, int(from.distance_to(to) / 17.0)); var inward: Vector2 = [Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2.RIGHT][side]
			for i in many: v.append(from.lerp(to, float(i) / many) + inward * (1.7 * Pal.hash1(n * 3.7 + seed_) + (1.2 if i == 0 else 0.0))); n += 1
		RenderingServer.canvas_item_add_polygon(ci, v, PackedColorArray([c]))
		for i in 8: var w := Kit.flat(Color(0, 0, 0, 0), 2, Color(edge, 0.068)); w.draw_center = false; w.set_border_width_all(int((1.5 + i * 1.5) * clampf(minf(r.size.x, r.size.y) / 260.0, 0.34, 1.0) + 0.5)); w.draw(ci, r.grow(-1.5))        # browned at the rim
		v.append(v[0]); RenderingServer.canvas_item_add_polyline(ci, v, PackedColorArray([Color(edge.darkened(0.25), 0.75)]), 1.0, true)
		for i in int(r.size.x * r.size.y / 4200.0): RenderingServer.canvas_item_add_circle(ci, r.position + r.size * Vector2(0.03 + 0.94 * Pal.hash1(i * 1.7 + seed_), 0.03 + 0.94 * Pal.hash1(i * 4.3 + seed_)), 0.5 + 0.7 * Pal.hash1(i * 6.1), Color(edge.darkened(0.2), 0.30))


## The look of everything that lies on top of the picture. over is for something you can click, under the mouse.
static func panel(over := false) -> Wood:
	var s := Wood.new()
	if over: s.bg = Color("382720", 0.98); s.frame = BRASS
	return s


static func tab(over: int) -> Wood: var s := Wood.new(); s.shade = 8; s.grain = false; s.bg = Color("33231b", 0.95) if over == 0 else Color("48342a", 0.97); s.frame = Color("6f5643") if over == 0 else BRASS; return s


## A choice made of a whole card.
static func card(b: Button, on: bool) -> void:
	var edge := Color("d3b277") if on else Color("5b4637"); b.add_theme_stylebox_override("normal", flat(Color("402e22") if on else Color("33241b"), 4, edge)); b.add_theme_stylebox_override("hover", flat(Color("573f30") if on else Color("423025"), 4, edge if on else Color("8f7459"))); b.add_theme_stylebox_override("pressed", flat(Color("2b1f1a"), 5, edge)); var ring := flat(Color(0, 0, 0, 0), 5, Pal.CREAM); ring.draw_center = false; b.add_theme_stylebox_override("focus", ring)


static func tips() -> Theme:
	var t := Theme.new(); t.set_stylebox("panel", "TooltipPanel", flat(Color("1e1511"), 6, Pal.LINE, 10, 5)); t.set_font("font", "TooltipLabel", sans()); t.set_font_size("font_size", "TooltipLabel", 12); t.set_color("font_color", "TooltipLabel", Pal.CREAM); return t


## A plain text button that lines up with the text around it.
static func link(s: String) -> Button:
	var b := button(s, "quiet"); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for n in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(n, flat(Color(1, 1, 1, 0), 6, Color.TRANSPARENT, 0, 4))
	return b


static func row(gap := 8) -> HBoxContainer: var h := HBoxContainer.new(); h.add_theme_constant_override("separation", gap); return h
static func col(gap := 8) -> VBoxContainer: var v := VBoxContainer.new(); v.add_theme_constant_override("separation", gap); return v
static func gap(w := 0, h := 0) -> Control: var c := Control.new(); c.custom_minimum_size = Vector2(w, h); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
static func push() -> Control: var c := gap(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return c
static func rule() -> ColorRect: var r := ColorRect.new(); r.color = Pal.LINE; r.custom_minimum_size = Vector2(0, 1); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; return r
static func pad(c: Control, l: int, t: int, r: int, b: int) -> MarginContainer:
	var m := MarginContainer.new(); m.add_theme_constant_override("margin_left", l); m.add_theme_constant_override("margin_top", t); m.add_theme_constant_override("margin_right", r); m.add_theme_constant_override("margin_bottom", b); m.add_child(c); return m


## A button with a word on the left and its price on the right, so prices line up down a list.
class Buy extends Button:
	var a := ""; var b := ""; var kind := ""
	func _init() -> void: custom_minimum_size = Vector2(162, 40); size_flags_vertical = SIZE_SHRINK_CENTER; mouse_default_cursor_shape = CURSOR_POINTING_HAND; put("", "", "wait")
	func put(word: String, cost: String, k: String) -> void:
		if word == a and cost == b and k == kind: return
		if k != kind: Kit.paint(self, k); kind = k
		a = word; b = cost; queue_redraw()
	func _draw() -> void:
		var c := Color("231605") if kind == "go" else (Pal.CREAM if kind == "soft" else Pal.FAINT); var y := size.y / 2 + 5
		draw_string(Kit.sans(), Vector2(13, y), a, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c); draw_string(Kit.sans(true), Vector2(0, y), b, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 13, 14, c)


## A small tick, so a choice is never shown by colour alone.
class Tick extends Control:
	func _init() -> void: custom_minimum_size = Vector2(16, 14); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func _draw() -> void: draw_polyline(PackedVector2Array([Vector2(2, 7), Vector2(6, 11), Vector2(14, 2)]), Pal.CREAM, 2.0, true)


## A thin progress line.
class Thin extends Control:
	var v := 0.0; var c := Pal.EMBER; var back := Pal.LINE
	func _init(h := 3.0, col := Pal.EMBER) -> void: custom_minimum_size = Vector2(0, h); c = col; mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func put(x: float) -> void:
		x = clampf(x, 0, 1)
		if absf(x - v) > 0.002: v = x; queue_redraw()
	func _draw() -> void: draw_rect(Rect2(Vector2.ZERO, size), back); draw_rect(Rect2(0, 0, size.x * v, size.y), c)


## Five points, the first one straight up.
static func star(m: Vector2, r: float, inner := 0.42) -> PackedVector2Array:
	var v := PackedVector2Array()
	for i in 10: v.append(m + Vector2.from_angle(-PI / 2 + i * TAU / 10) * (r if i % 2 == 0 else r * inner))
	return v


## A member's scarf, in their colour.
class Dot extends Control:
	var c := Color.WHITE; var z := 1.0
	func _init(col: Color, big := 1.0) -> void: c = col; z = big; custom_minimum_size = Vector2(12, 14) * z; mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func _draw() -> void:
		draw_set_transform(size / 2 + Vector2(0, 1), 0.0, Vector2(z, z)); draw_colored_polygon(PackedVector2Array([Vector2(-6, -4.6), Vector2(6, -4.6), Vector2(5.4, -1.6), Vector2(1.6, 2.2), Vector2(0, 6), Vector2(-1.6, 2.2), Vector2(-5.4, -1.6)]), c.lerp(Color("b98a5a"), 0.12)); draw_colored_polygon(PackedVector2Array([Vector2(-6, -4.6), Vector2(6, -4.6), Vector2(5.7, -2.9), Vector2(-5.7, -2.9)]), c.darkened(0.28))


## The small line icons on the bar.
class Icon extends Button:
	var kind := ""; var on := false; var mark := false; var word := ""; var main := false        # main is for the one that matters most
	func _init(k: String, tip: String) -> void:
		kind = k; tooltip_text = tip; custom_minimum_size = Vector2(38, 32); size_flags_vertical = SIZE_SHRINK_CENTER; mouse_default_cursor_shape = CURSOR_POINTING_HAND
		var none := StyleBoxEmpty.new()
		for s in ["normal", "pressed"]: add_theme_stylebox_override(s, none)
		add_theme_stylebox_override("hover", Kit.flat(Color(1, 1, 1, 0.07), 8)); var ring := Kit.flat(Color(0, 0, 0, 0), 8, Pal.CREAM); ring.draw_center = false; add_theme_stylebox_override("focus", ring)
		mouse_entered.connect(queue_redraw); mouse_exited.connect(queue_redraw)
	func _draw() -> void:
		var c := Pal.EMBER if on or main else (Pal.CREAM if is_hovered() else Pal.MUTED); var o := size / 2 - Vector2(0, 11 if word != "" else 0); var w := 1.7; var big := 1.25 if word != "" else 1.0
		if word != "": draw_string(Kit.sans(true), Vector2(0, size.y - 11), word, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Pal.EMBER if on else Pal.CREAM)
		draw_set_transform(o - o * big, 0.0, Vector2(big, big))
		match kind:
			"raid":        # three sticks of dynamite with a lit fuse
				var gap_ := Color("33231b") if word != "" else Pal.INK
				for x: float in [-5.4, 5.4, 0.0]: var top := -4.6 if x == 0.0 else -2.4; draw_style_box(Kit.flat(gap_, 2), Rect2(o + Vector2(x - 3.4, top - 1), Vector2(6.8, 12.6))); draw_style_box(Kit.flat(c, 2), Rect2(o + Vector2(x - 2.4, top), Vector2(4.8, 9.4 - top)))
				draw_line(o + Vector2(-8.6, 3.0), o + Vector2(8.6, 3.0), gap_, 3.6); draw_line(o + Vector2(-8.6, 3.0), o + Vector2(8.6, 3.0), c.darkened(0.15), 1.6); draw_polyline(PackedVector2Array([o + Vector2(0, -4.6), o + Vector2(0.4, -7.0), o + Vector2(2.6, -8.2), o + Vector2(5.4, -8.0)]), c, 1.5, true)
				for i in 6: draw_line(o + Vector2(7.6, -8.4) + Vector2.from_angle(i * TAU / 6 + 0.3) * 1.4, o + Vector2(7.6, -8.4) + Vector2.from_angle(i * TAU / 6 + 0.3) * 3.6, c, 1.1, true)
			"yard":        # the strongbox
				var b := Rect2(o + Vector2(-9, -1), Vector2(18, 9)); draw_rect(b, c, false, w); draw_polyline(PackedVector2Array([o + Vector2(-9, -1), o + Vector2(-8.2, -5.4), o + Vector2(-6, -7.6), o + Vector2(6, -7.6), o + Vector2(8.2, -5.4), o + Vector2(9, -1)]), c, w, true); draw_rect(Rect2(o + Vector2(-2.2, -3), Vector2(4.4, 5.6)), c)
			"company":        # three of them, in hats
				for x: float in [-8.0, 8.0, 0.0]:
					var m := o + Vector2(x, 1.4 if x != 0 else -1.0)
					if x == 0: draw_circle(m + Vector2(0, -1), 7.0, Color("33231b") if word != "" else Pal.INK, true, -1, true)
					draw_circle(m + Vector2(0, -2.6), 2.5, c, true, -1, true); draw_line(m + Vector2(-4.4, -4.6), m + Vector2(4.4, -4.6), c, 1.5, true); draw_rect(Rect2(m + Vector2(-2, -7.6), Vector2(4, 3)), c); draw_arc(m + Vector2(0, 7.4), 4.4, PI, TAU, 10, c, w, true)
			"raid":        # a wanted poster, curling up at the bottom
				draw_polyline(PackedVector2Array([o + Vector2(-6.5, 6), o + Vector2(-6.5, -9), o + Vector2(6.5, -9), o + Vector2(6.5, 6)]), c, w, true); draw_line(o + Vector2(-8.2, 7), o + Vector2(8.2, 7), c, 3.4, true)
				draw_circle(o + Vector2(0, -2.2), 2.1, c, true, -1, true); draw_line(o + Vector2(-3.6, -3.6), o + Vector2(3.6, -3.6), c, 1.5, true); draw_line(o + Vector2(-3.4, 2.6), o + Vector2(3.4, 2.6), c, 1.4, true)
			"goals":        # a badge with a tick
				draw_circle(o + Vector2(0, -2), 7.4, c, false, w, true); draw_polyline(PackedVector2Array([o + Vector2(-3.2, -2), o + Vector2(-0.8, 0.6), o + Vector2(3.6, -4.6)]), c, w, true); draw_polyline(PackedVector2Array([o + Vector2(-4.2, 4.6), o + Vector2(-5.6, 9.6), o + Vector2(-0.4, 7.4)]), c, w, true); draw_polyline(PackedVector2Array([o + Vector2(4.2, 4.6), o + Vector2(5.6, 9.6), o + Vector2(0.4, 7.4)]), c, w, true)
			"settings":
				for i in 3: var y := -5.0 + i * 5; draw_line(o + Vector2(-8, y), o + Vector2(8, y), c, 1.5, true); draw_circle(o + Vector2([3, -4, 1][i], y), 2.6, Pal.INK); draw_circle(o + Vector2([3, -4, 1][i], y), 2.2, c, true, -1, true)
			"fold": draw_polyline(PackedVector2Array([o + Vector2(-5, -2), o + Vector2(0, 3), o + Vector2(5, -2)] if not on else [o + Vector2(-5, 2), o + Vector2(0, -3), o + Vector2(5, 2)]), c if not on else Pal.MUTED, w, true)
			"close": draw_line(o + Vector2(-4, -4), o + Vector2(4, 4), c, w, true); draw_line(o + Vector2(4, -4), o + Vector2(-4, 4), c, w, true)
		draw_set_transform(Vector2.ZERO)
		if on and kind != "fold": draw_rect(Rect2(o.x - 9, size.y - 2, 18, 2) if word == "" else Rect2(0, 10, 2, size.y - 20), Pal.EMBER)
		if mark: draw_circle(o + Vector2(12, -9) if word == "" else Vector2(size.x - 14, 14), 3 if word == "" else 4, Pal.EMBER, true, -1, true)


## The suggested buy. It fills with amber as cash comes in, so waiting is visible.
class Pill extends Button:
	var v := 0.0; var a := ""; var b := ""; var cost := ""; var ready_ := false; var fs := 14
	func _init() -> void:
		custom_minimum_size = Vector2(376, 32); size_flags_vertical = SIZE_SHRINK_CENTER; mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for s in ["normal", "pressed", "hover"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
		var ring := Kit.flat(Color(0, 0, 0, 0), 5, Pal.CREAM); ring.draw_center = false; add_theme_stylebox_override("focus", ring); mouse_entered.connect(queue_redraw); mouse_exited.connect(queue_redraw)
	func put(name_: String, what: String, price: String, share: float, can: bool) -> void:
		share = snappedf(clampf(share, 0, 1), 0.004)
		if name_ == a and what == b and price == cost and share == v and can == ready_: return
		a = name_; b = what; cost = price; v = share; ready_ = can; queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size); var rad := 5; var px := 16.0 + (fs - 13) * 3.0; draw_style_box(Kit.flat(Color(Color("31241e"), 1.0 if fs == 14 else 0.94), rad, Color("6f5643")), r)
		if ready_: draw_style_box(Kit.flat(Pal.EMBER.lightened(0.18) if is_hovered() else Color("f3ad55"), rad, Color("7c5220")), r); draw_rect(Rect2(rad, 1, size.x - rad * 2, 1), Color(1, 0.93, 0.78, 0.6)); draw_rect(Rect2(rad, size.y - 3, size.x - rad * 2, 2), Color("b87a34"))
		else: draw_rect(Rect2(rad, size.y - 4, (size.x - rad * 2) * v, 2), Pal.EMBER)
		var c1 := Color("231605") if ready_ else Pal.CREAM; var c2 := Color("5a3a10") if ready_ else Pal.MUTED; var y := size.y / 2 + fs * 0.35
		draw_string(Kit.sans(true), Vector2(px, y), a, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c1); var x := px + Kit.sans(true).get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 8
		draw_string(Kit.sans(), Vector2(x, y), b, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c2); draw_string(Kit.sans(true), Vector2(0, y), cost, HORIZONTAL_ALIGNMENT_RIGHT, size.x - px, fs, c1)


## The brass corners of a panel, each held by a screw. Lies over its content and takes no clicks.
class Trim extends Control:
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE; resized.connect(queue_redraw)
	func _draw() -> void:
		draw_rect(Rect2(Vector2(5.5, 5.5), size - Vector2(11, 11)), Color("7a5f48", 0.30), false, 1.0)
		for sx in [0, 1]:
			for sy in [0, 1]:
				draw_set_transform(Vector2(size.x * sx, size.y * sy), 0.0, Vector2(1 - 2 * sx, 1 - 2 * sy)); var v := PackedVector2Array([Vector2(1.5, 0), Vector2(23, 0), Vector2(20, 5), Vector2(9.5, 6.5), Vector2(6.5, 9.5), Vector2(5, 20), Vector2(0, 23), Vector2(0, 1.5)])
				draw_colored_polygon(v, Kit.BRASS.darkened(0.12 + 0.10 * sy)); v.append(v[0]); draw_polyline(v, Color("4a3318"), 1.0, true); draw_line(Vector2(2, 1.3), Vector2(20, 1.3), Color("e9cf95", 0.75 - 0.45 * sy), 1.0); draw_circle(Vector2(5, 5), 1.7, Color("5c4122"), true, -1, true); draw_circle(Vector2(5, 5) + Vector2(-0.3, -0.3), 1.0, Color("dfc48a"), true, -1, true)
		draw_set_transform(Vector2.ZERO)


## Twelve small stars in a row, one for each rider. lit of them are filled.
class Flourish extends Control:
	var lit := 12
	func _init(w: float, n := 12) -> void: custom_minimum_size = Vector2(w, 16); mouse_filter = MOUSE_FILTER_IGNORE; lit = n
	func _draw() -> void:
		for i in 12:
			var m := Vector2(8 + i * (size.x - 16) / 11.0, size.y / 2 + 0.5); var v := Kit.star(m, 5.6)
			if i < lit: draw_colored_polygon(v, Color("e6bf7a"))
			else: v.append(v[0]); draw_polyline(v, Color("c4a878", 0.85), 1.0, true)


## A few boards for somebody to stand on.
class Ledge extends Control:
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		for r in 2:
			var h := size.y * (0.56 if r == 0 else 0.44); var y := 0.0 if r == 0 else size.y * 0.56; var c := Color("9a6d45").darkened(0.30 * r); draw_rect(Rect2(0, y, size.x, h), c); draw_rect(Rect2(0, y, size.x, 1.4), c.lightened(0.24)); draw_rect(Rect2(0, y + h - 1.2, size.x, 1.2), c.darkened(0.45))
			var x := 26.0 + 40.0 * r; var i := 0
			while x < size.x - 10.0: draw_rect(Rect2(x, y, 1.2, h), c.darkened(0.45)); draw_circle(Vector2(x - 4, y + h / 2), 0.9, c.darkened(0.5), true, -1, true); draw_circle(Vector2(x + 5, y + h / 2), 0.9, c.darkened(0.5), true, -1, true); x += 62.0 + 34.0 * Pal.hash1(i * 3.1 + r); i += 1


## A small arrow to step through choices.
class Arrow extends Button:
	var d := 1
	func _init(way: int) -> void: d = way; custom_minimum_size = Vector2(34, 32); mouse_default_cursor_shape = CURSOR_POINTING_HAND; Kit.card(self, false); tooltip_text = "Next" if way > 0 else "Previous"
	func _draw() -> void: var m := size / 2; draw_polyline(PackedVector2Array([m + Vector2(-2.5 * d, -5), m + Vector2(3 * d, 0), m + Vector2(-2.5 * d, 5)]), Pal.CREAM if is_hovered() else Color("d4c6bf"), 1.9, true)


## The mark of what somebody did before. Drawn in a box 32 wide and 32 high.
static func emblem(on: CanvasItem, kind: String, m: Vector2, k: float, c: Color) -> void:
	var p := func(a: Array) -> PackedVector2Array:
		var v := PackedVector2Array(); for i in range(0, a.size(), 2): v.append(m + Vector2(a[i], a[i + 1]) * k)
		return v
	var w := 1.9 * k; var dark := c.darkened(0.55)
	match kind:
		"spade":
			on.draw_colored_polygon(p.call([0, -13, 3.2, -8.6, 7.8, -4.2, 10.6, -0.4, 11, 3.2, 9, 6.2, 5.6, 7, 2.6, 5.6, 1.4, 4.2, 1.8, 8.6, 4.6, 13, -4.6, 13, -1.8, 8.6, -1.4, 4.2, -2.6, 5.6, -5.6, 7, -9, 6.2, -11, 3.2, -10.6, -0.4, -7.8, -4.2, -3.2, -8.6]), c)
		"horseshoe":
			var v := PackedVector2Array(); for i in 25: v.append(m + (Vector2(0, -1.4) + Vector2.from_angle(lerpf(PI * 0.80, PI * 2.20, i / 24.0)) * Vector2(9.0, 10.2)) * k)
			on.draw_polyline(v, c, 5.0 * k, true)
			for x: float in [-1, 1]: on.draw_line(m + Vector2(9.6 * x, 4.6) * k, m + Vector2(6.2 * x, 11.4) * k, c, 5.0 * k, true); on.draw_line(m + Vector2(8.4 * x, 12) * k, m + Vector2(3.8 * x, 11) * k, c, 3.0 * k, true)
			for a: float in [0.93, 1.17, 1.36, 1.64, 1.83, 2.07]: on.draw_circle(m + (Vector2(0, -1.4) + Vector2.from_angle(PI * a) * Vector2(9.0, 10.2)) * k, 1.05 * k, dark, true, -1, true)
		"pick":
			on.draw_line(m + Vector2(-9.5, 12.5) * k, m + Vector2(4.2, -5.4) * k, c, 3.2 * k, true)
			on.draw_colored_polygon(p.call([-9.4, -9.4, -3.6, -11.6, 2.6, -10.8, 8.2, -7.0, 11.8, -1.6, 12.8, 5.0, 9.8, 0.6, 6.2, -3.2, 1.6, -6.4, -3.8, -8.4]), c); on.draw_line(m + Vector2(1.6, -3.2) * k, m + Vector2(6.8, -9.4) * k, c, 4.6 * k)
		"star":
			on.draw_colored_polygon(Kit.star(m + Vector2(0, 0.8) * k, 13.0 * k, 0.44), c)
			for i in 5: on.draw_circle(m + (Vector2(0, 0.8) + Vector2.from_angle(-PI / 2 + i * TAU / 5) * 12.6) * k, 1.9 * k, c, true, -1, true)
			if k > 0.8: on.draw_arc(m + Vector2(0, 0.8) * k, 3.4 * k, 0, TAU, 20, dark, w * 0.7, true)
		"rope":
			for i in 3: on.draw_arc(m + Vector2(-1.0 + i * 0.7, 1.4 - i * 0.9) * k, (10.4 - i * 3.1) * k, 0, TAU, 40, c if i != 1 else c.darkened(0.22), 2.3 * k, true)
			on.draw_polyline(p.call([6.6, 8.4, 9.6, 10.6, 12.4, 13.4]), c, 2.5 * k, true); on.draw_line(m + Vector2(5.0, -10.6) * k, m + Vector2(9.8, -6.6) * k, dark, 2.2 * k, true)
		"bottle":
			on.draw_colored_polygon(p.call([-2.2, -13, 2.2, -13, 2.2, -5.6, 5.4, -2.4, 5.8, -0.6, 5.8, 12, 4.8, 13, -4.8, 13, -5.8, 12, -5.8, -0.6, -5.4, -2.4, -2.2, -5.6]), c); on.draw_line(m + Vector2(-2.8, -11.4) * k, m + Vector2(2.8, -11.4) * k, dark, 1.2 * k); on.draw_colored_polygon(p.call([-4.2, 1.8, 4.2, 1.8, 4.2, 8.6, -4.2, 8.6]), dark); on.draw_colored_polygon(Kit.star(m + Vector2(0, 5.2) * k, 2.6 * k), c)


## An emblem as a thing of its own.
class Mark extends Control:
	var kind := ""; var c := Color.WHITE; var k := 1.0
	func _init(what: String, col: Color, z := 24.0) -> void: kind = what; c = col; k = z / 32.0; custom_minimum_size = Vector2(z, z); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func _draw() -> void: Kit.emblem(self, kind, size / 2, k, c)


## A stack of banknotes with a paper band: what cash looks like.
class Bundle extends Control:
	var z := 1.0
	func _init(big := 1.0) -> void: z = big; custom_minimum_size = Vector2(44, 34) * z; mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(z, z)); var q := func(a: Array) -> PackedVector2Array: return PackedVector2Array([Vector2(a[0], a[1]), Vector2(a[2], a[3]), Vector2(a[4], a[5]), Vector2(a[6], a[7])])
		draw_colored_polygon(PackedVector2Array([Vector2(0, 11), Vector2(14, 1), Vector2(44, 9), Vector2(44, 21), Vector2(30, 33), Vector2(0, 24)]), Color("1d1812"))
		draw_colored_polygon(q.call([1, 12, 29.5, 20, 29.5, 31.5, 1, 23]), Color("8f9c6c")); draw_colored_polygon(q.call([29.5, 20, 43, 9.6, 43, 20.6, 29.5, 31.5]), Color("66744c"))
		for i in 5: var y := 2.0 + i * 2.05; draw_line(Vector2(1, 12 + y), Vector2(29.5, 20 + y), Color("55623f"), 0.8, true); draw_line(Vector2(29.5, 20 + y), Vector2(43, 9.6 + y), Color("45512f"), 0.8, true)
		draw_colored_polygon(q.call([1, 12, 14.2, 2, 43, 9.6, 29.5, 20]), Color("c5cf9b")); var rim: PackedVector2Array = q.call([4.4, 11.6, 14.6, 3.9, 39.6, 10.4, 29.2, 18.2]); rim.append(rim[0]); draw_polyline(rim, Color("76855a"), 0.9, true)
		draw_colored_polygon(q.call([10.6, 14.8, 24.0, 4.6, 32.0, 6.7, 18.6, 17.0]), Color("f2e3bd")); draw_colored_polygon(q.call([10.6, 14.8, 18.6, 17.0, 18.6, 28.2, 10.6, 25.9]), Color("d8c08c")); draw_circle(Vector2(21.3, 10.8), 2.0, Color("a5452f"), true, -1, true)


## Somebody's face, small, like a photograph in a frame of their own colour. There is room for the widest hat.
class Face extends Control:
	func _init(m: Dictionary, z := 44.0) -> void:
		custom_minimum_size = Vector2(z, z); mouse_filter = MOUSE_FILTER_IGNORE; clip_contents = true; size_flags_vertical = SIZE_SHRINK_CENTER; var k := z / 20.6; var p := Person.Portrait.new(Vector2(z, z), k, Vector2(z * 0.485, 33.6 * k)); add_child(p); p.show_person(Person.new().setup(m.name, m.cloak, m.flame, m.get("i", 0), m.get("look", {}))); p.who.lamp.visible = false; var c: Color = m.flame; var frame := Control.new(); frame.set_anchors_preset(PRESET_FULL_RECT); frame.mouse_filter = MOUSE_FILTER_IGNORE; add_child(frame)
		draw.connect(func() -> void: draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([Color("8a6a4e"), Color("8a6a4e"), Color("c29a6c"), Color("c29a6c")])))
		frame.draw.connect(func() -> void: frame.draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Color("2a1b12"), false, 2.0); frame.draw_rect(Rect2(Vector2(0.75, 0.75), size - Vector2(1.5, 1.5)), c.lerp(Color("a29690"), 0.35), false, 1.5))
