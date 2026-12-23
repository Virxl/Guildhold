class_name PageBits
## The pieces the pages and the floating panels are laid out with: a grid of cards that slide to their places, bars, medals and settings.

const BOARD := Color("2a1c15")
const EDGE := Color("55413a")
const GOLD := Color("ecc88f")
const DEEP := Color("150e0b")


static func board(px := 16, py := 14, bg := BOARD, edge := EDGE) -> StyleBoxFlat: return Kit.flat(bg, 5, edge, px, py)
static func box(inner: Control, px := 16, py := 14) -> PanelContainer: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", board(px, py)); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(inner); return p
static func down() -> Control: var c := Kit.gap(); c.size_flags_vertical = Control.SIZE_EXPAND_FILL; return c
static func centred(l: Label) -> Label: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; return l
## Clicks go through everything in here to the card it lies on.
static func through(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for x in c.get_children(): if x is Control and not x is BaseButton: through(x)
## A whole card that can be clicked, with something in it.
static func fill(b: Button, inner: Control, x := 16, y := 14) -> void: var m := Kit.pad(inner, x, y, x, y); m.set_anchors_preset(Control.PRESET_FULL_RECT); b.add_child(m); through(m)


## The line at the foot of a card that can be chosen: a small plate that says what a click does, or a tick on the one you have.
static func mark(word: String, on := false, warm := false) -> Control:
	var h := Kit.row(8); h.alignment = BoxContainer.ALIGNMENT_CENTER; if on: h.add_child(Kit.Tick.new())
	h.add_child(Kit.text(word, 14, Color("231605") if warm else Pal.CREAM, "bold")); var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Kit.flat(Color("f3ad55"), 4, Color("7c5220"), 10, 6) if warm else Kit.flat(Color(1, 1, 1, 0.0) if on else Color("48352a"), 4, Color.TRANSPARENT if on else Color("7d6452"), 10, 6)); p.add_child(h); return p


## Cards in columns, all of one size. When their order changes they slide to their new places.
class Tiles extends Control:
	var cols := 3; var tall := 120.0; var gap := 10.0; var least := 0.0; var order: Array[Control] = []
	func _init(columns: int, height: float, space := 10.0) -> void: cols = columns; tall = height; gap = space; mouse_filter = MOUSE_FILTER_PASS; size_flags_horizontal = SIZE_EXPAND_FILL; resized.connect(_lay.bind(false))
	func put(all: Array[Control], slide := false) -> void:
		for c in order: if is_instance_valid(c) and c not in all: remove_child(c); c.queue_free()
		for c in all: if c.get_parent() == null: add_child(c); c.set_meta("new", true); c.minimum_size_changed.connect(_fit.bind(c), CONNECT_DEFERRED)
		order = all; _lay(slide)
	func _fit(c: Control) -> void: if is_instance_valid(c) and c in order: c.size = Vector2(floorf((size.x - gap * (cols - 1)) / cols), tall)        # words that wrap ask for too much room until they know how wide they are
	func rows() -> int: return ceili(order.size() / float(cols))
	func _lay(slide: bool) -> void:
		var w := (size.x - gap * (cols - 1)) / cols; custom_minimum_size.y = maxf(0.0, rows() * (tall + gap) - gap)
		if w <= 1.0: return
		for i in order.size():
			var c := order[i]; var to := Vector2((i % cols) * (w + gap), floorf(float(i) / cols) * (tall + gap)).round(); c.size = Vector2(floorf(w), tall)
			if c.has_meta("way"): (c.get_meta("way") as Tween).kill(); c.remove_meta("way")
			if slide and not c.has_meta("new") and c.position != to: var t := c.create_tween(); t.tween_property(c, "position", to, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); c.set_meta("way", t)
			else: c.position = to
			c.remove_meta("new")


## A bar with rounded ends that runs to its new value.
class Meter extends Control:
	var v := 0.0; var now_ := 0.0; var c := Color("c9a56a"); var motion := true
	func _init(h := 8.0, col := Color("c9a56a")) -> void: custom_minimum_size = Vector2(0, h); c = col; mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER; set_process(false)
	func put(x: float, at_once := false) -> void:
		x = clampf(x, 0.0, 1.0); if x == v and not at_once: return
		v = x; if at_once or not motion or v < now_: now_ = v
		else: set_process(true)
		queue_redraw()
	func tint(col: Color) -> void: if col != c: c = col; queue_redraw()
	func _process(d: float) -> void: now_ = lerpf(now_, v, 1.0 - exp(-d * 8.0)); if absf(now_ - v) < 0.002: now_ = v; set_process(false)
	func _notification(what: int) -> void: if what == NOTIFICATION_PROCESS: queue_redraw()
	func _draw() -> void: PageBits.bar(self, Rect2(Vector2.ZERO, size), now_, c)
static func bar(on: CanvasItem, r: Rect2, v: float, c: Color) -> void:
	var rad := int(r.size.y / 2.0); on.draw_style_box(Kit.flat(DEEP, rad, Color("6f5643")), r)
	if v > 0.0: on.draw_style_box(Kit.flat(c, rad), Rect2(r.position + Vector2(1, 1), Vector2(maxf(r.size.y - 2.0, (r.size.x - 2.0) * v), r.size.y - 2.0)))


## One choice out of a few, side by side in one frame.
class Choice extends PanelContainer:
	func _init(names: Array, on: int, act: Callable) -> void:
		add_theme_stylebox_override("panel", Kit.flat(PageBits.DEEP, 5, Color("6f5643"), 3, 3)); size_flags_vertical = SIZE_SHRINK_CENTER; var h := Kit.row(2); add_child(h)
		for i in names.size():
			var b := Kit.button(names[i], "soft" if i == on else "quiet", 14); b.custom_minimum_size = Vector2(58, 32); h.add_child(b); b.pressed.connect(func() -> void: act.call(i))
			for s in ["normal", "hover", "pressed"]: var z := Kit.flat(Color("5a4232") if i == on else Color(1, 1, 1, 0.07 if s == "hover" else 0.0), 4, Color("c9a56a") if i == on else Color.TRANSPARENT, 12, 4); b.add_theme_stylebox_override(s, z)


## A round dark plate with a sign on it.
class Medal extends Control:
	var kind := ""; var c := PageBits.GOLD; var plate := true
	func _init(what: String, z := 46.0, col := PageBits.GOLD, disc := true) -> void:
		kind = what; c = col; plate = disc; custom_minimum_size = Vector2(z, z); size = custom_minimum_size; mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER; size_flags_horizontal = SIZE_SHRINK_CENTER
		if what in ["guns", "tools", "horses"]: var s := RaidBits.Sign.new(what, z * (0.62 if disc else 1.0), col); add_child(s); s.position = (custom_minimum_size - s.custom_minimum_size) / 2; s.size = s.custom_minimum_size
	func tint(col: Color) -> void:
		if col == c: return
		c = col; queue_redraw(); if get_child_count() > 0: (get_child(0) as RaidBits.Sign).tint(col)
	func _draw() -> void:
		var m := size / 2; var r := size.x / 2 - 1.0
		if plate: draw_circle(m, r, PageBits.DEEP, true, -1, true); draw_circle(m + Vector2(0, r * 0.12), r * 0.86, Color("33231b"), true, -1, true); draw_arc(m, r, 0, TAU, 48, c.lerp(Color("6f5643"), 0.55), 1.6, true)
		if get_child_count() > 0: return
		if kind.begins_with("e:"): Kit.emblem(self, kind.trim_prefix("e:"), m, size.x / (54.0 if plate else 32.0), c)
		else: PageBits.glyph(self, kind, m, size.x / (54.0 if plate else 34.0), c)


## Small signs, drawn in a box 32 wide and 32 high.
static func glyph(on: CanvasItem, kind: String, m: Vector2, k: float, c: Color) -> void:
	on.draw_set_transform(m, 0.0, Vector2(k, k)); var d := Color("2a1b12"); var c2 := c.darkened(0.32)
	var p := func(a: Array) -> PackedVector2Array:
		var v := PackedVector2Array(); for i in range(0, a.size(), 2): v.append(Vector2(a[i], a[i + 1]))
		return v
	var shop := func(o: Vector2, z: float) -> void:
		on.draw_set_transform(m + o * k, 0.0, Vector2(k, k) * z); on.draw_rect(Rect2(-11, -4, 22, 15), c); on.draw_rect(Rect2(2, 1, 6, 10), d); on.draw_rect(Rect2(-8, 1, 7, 5), d)
		on.draw_colored_polygon(p.call([-11, -12, 11, -12, 14, -3, -14, -3]), c2); for i in 3: var x := -9.4 + i * 9.4; on.draw_colored_polygon(p.call([x * 0.85 - 1.8, -12, x * 0.85 + 1.8, -12, x * 1.08 + 2.3, -3, x * 1.08 - 2.3, -3]), c)
		on.draw_set_transform(m, 0.0, Vector2(k, k))
	match kind:
		"open": shop.call(Vector2.ZERO, 1.0)
		"level": for i in 3: on.draw_polyline(p.call([-10, 10.5 - i * 8, 0, 1.5 - i * 8, 10, 10.5 - i * 8]), c if i == 2 else c.darkened(0.18 * (2 - i)), 3.8, true)
		"upgrades": on.draw_line(Vector2(-10, 12), Vector2(3, -3), c2, 4.4, true); on.draw_colored_polygon(p.call([-7, -6, 1, -13.5, 6.5, -12, 13, -4.5, 9.5, -1, 5.5, -3.5, 0.5, 2]), c)
		"jobs": on.draw_circle(Vector2.ZERO, 13, c, true, -1, true); on.draw_arc(Vector2.ZERO, 10, 0, TAU, 40, c2, 1.5, true); on.draw_string(Kit.sans(true), Vector2(-14, 6.6), "$", HORIZONTAL_ALIGNMENT_CENTER, 28, 18, d)
		"clicks":
			Hud.hand(on, Vector2(0, 2.5), 1.35, c)
			for a: float in [-2.5, -1.95, -1.4]: on.draw_line(Vector2(-2.2, -7) + Vector2.from_angle(a) * 4.6, Vector2(-2.2, -7) + Vector2.from_angle(a) * 8.6, c, 1.8, true)
		"crowbar": on.draw_polyline(p.call([-11, 13, 5.5, -7, 8, -10.5, 11.5, -10.5, 13, -7.5, 11.5, -4]), c2, 6.0, true); on.draw_polyline(p.call([-11, 13, 5.5, -7, 8, -10.5, 11.5, -10.5, 13, -7.5, 11.5, -4]), c, 3.8, true); on.draw_line(Vector2(-13.5, 11), Vector2(-8.5, 15), c, 3.0, true)
		"luck": on.draw_set_transform(Vector2.ZERO); Kit.emblem(on, "horseshoe", m, k * 1.08, c)
		"cash": on.draw_rect(Rect2(-11, -11, 26, 15), c2); on.draw_rect(Rect2(-15, -6.5, 26, 15.5), c); on.draw_rect(Rect2(-13, -4.5, 22, 11.5), c2, false, 1.2); on.draw_circle(Vector2(-2, 1.2), 3.8, d, true, -1, true)
		"stars": on.draw_colored_polygon(Kit.star(Vector2(0, 1), 14.5), c)
		"three": for o: Vector2 in [Vector2(0, -6.5), Vector2(-8.6, 6.5), Vector2(8.6, 6.5)]: on.draw_colored_polygon(Kit.star(o, 8.2), c)
		"bags":
			on.draw_colored_polygon(p.call([-4, -6, 4, -6, 9.5, 0, 12, 7, 9.5, 12, 4, 13.5, -4, 13.5, -9.5, 12, -12, 7, -9.5, 0]), c); on.draw_colored_polygon(p.call([-3.6, -7, 3.6, -7, 6.5, -13, 2, -11.4, -2, -13, -6.5, -12]), c2); on.draw_line(Vector2(-4.4, -6.6), Vector2(4.4, -6.6), d, 1.8, true); on.draw_string(Kit.sans(true), Vector2(-14, 9.6), "$", HORIZONTAL_ALIGNMENT_CENTER, 28, 15, d)
		"gang": on.draw_circle(Vector2(0, -1.4), 5.2, c, true, -1, true); on.draw_colored_polygon(p.call([-12, 13.5, -10.5, 8.4, -6, 5.6, 6, 5.6, 10.5, 8.4, 12, 13.5]), c); on.draw_rect(Rect2(-10.5, -6.6, 21, 2.8), c2); on.draw_colored_polygon(p.call([-5.6, -6, -4.6, -13, 0, -11.6, 4.6, -13, 5.6, -6]), c2)
		"moves":
			on.draw_colored_polygon(p.call([-14, 1, -14.5, -8, -9, -12, 0, -10.6, 9, -12, 14.5, -8, 14, 1]), c); on.draw_line(Vector2(-4.6, -11), Vector2(-4.6, 1), c2, 1.4); on.draw_line(Vector2(4.6, -11), Vector2(4.6, 1), c2, 1.4); on.draw_rect(Rect2(-13, 1.6, 26, 4), c2)
			for x: float in [-8, 8]: on.draw_circle(Vector2(x, 9), 5.4, d, true, -1, true); on.draw_arc(Vector2(x, 9), 4.4, 0, TAU, 28, c, 1.9, true); on.draw_circle(Vector2(x, 9), 1.3, c, true, -1, true)
		"small": shop.call(Vector2(-7.6, 5.4), 0.62); shop.call(Vector2(7.6, 5.4), 0.62); shop.call(Vector2(0, -7.0), 0.62)
		"best": shop.call(Vector2(0, 4.6), 0.86); on.draw_colored_polygon(Kit.star(Vector2(0, -10), 7.4), c)
		"tag": on.draw_colored_polygon(p.call([-13, -2, -2, -13, 11, -13, 13, -11, 13, 2, 2, 13]), c); on.draw_circle(Vector2(7.6, -7.6), 2.4, d, true, -1, true); on.draw_set_transform(m, PI / 4, Vector2(k, k)); on.draw_string(Kit.sans(true), Vector2(-14, 6), "$", HORIZONTAL_ALIGNMENT_CENTER, 26, 16, d)
	on.draw_set_transform(Vector2.ZERO)


## The hideout at sunrise, and the gang glad to see you.
class Homecoming extends Control:
	func _init(g: Game, z: Vector2) -> void:
		custom_minimum_size = z; clip_contents = true; mouse_filter = MOUSE_FILTER_IGNORE; var all := g.members(); var who: Array = range(1, mini(g.crew, 6) + 1); var mid: int = who.size() / 2; who.insert(mid, 0); var step := minf(62.0, (z.x - 120.0) / who.size())
		for i in who.size():
			var m: Dictionary = all[who[i]]; var h := z.y - 8.0; var k := 2.35 + (0.22 if who[i] == 0 else 0.0); var p := Person.Portrait.new(Vector2(84, h), k, Vector2(42, h - 8.0)); add_child(p); p.show_person(Person.new().setup(m.name, m.cloak, m.flame, who[i], m.get("look", {}))); p.who.lamp.visible = false; p.size = Vector2(84, h); p.position = Vector2(z.x / 2 + (i - (who.size() - 1) / 2.0) * step - 42.0, 4.0 + (3.0 if who[i] == 0 else 0.0)); if i > mid: p.flip_h = true
	func _draw() -> void:
		var z := size; var g := z.y - 24.0; var a := Color("5a3150"); var b := Color("f2a860"); draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(z.x, 0), Vector2(z.x, g), Vector2(0, g)]), PackedColorArray([a, a, b, b])); var sun := Vector2(z.x * 0.5, g - 26.0)
		draw_texture_rect(Pal.glow_tex(), Rect2(sun - Vector2(250, 170), Vector2(500, 340)), false, Color(1.0, 0.86, 0.55, 0.62)); draw_circle(sun, 36, Color("ffe3a4"), true, -1, true)
		for layer in 2:
			var v := PackedVector2Array([Vector2(0, g)]); var x := -20.0; var i := 0; var c := Color("a75f49") if layer == 0 else Color("74402f")
			while x < z.x + 60.0: var h := (30.0 + 44.0 * Pal.hash1(i * 2.3 + layer * 9.0 + 1.0)) * (1.0 - layer * 0.42); var w := 60.0 + 70.0 * Pal.hash1(i * 4.7 + layer * 5.0); v.append_array([Vector2(x, g - h * 0.25), Vector2(x + w * 0.14, g - h), Vector2(x + w * 0.60, g - h), Vector2(x + w * 0.74, g - h * 0.25)]); x += w; i += 1
			v.append(Vector2(z.x + 80.0, g)); draw_colored_polygon(v, c)
		draw_rect(Rect2(0, g, z.x, z.y - g), Color("9a683f")); draw_rect(Rect2(0, g, z.x, 2), Color("c98a55"))
