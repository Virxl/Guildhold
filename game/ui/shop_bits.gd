class_name ShopBits
## The smaller pieces of the page Upgrades: the choice of how many to buy, the scrolling, the next rank, and what flies up when you buy.


## "Buy", and how many at a time.
class Many extends HBoxContainer:
	signal chosen
	var list: Array[Button] = []
	func _init() -> void:
		add_theme_constant_override("separation", 10); var l := Kit.text(Shop.words.buy, 14, Pal.MUTED); l.size_flags_vertical = SIZE_SHRINK_CENTER; add_child(l); var frame := PanelContainer.new(); frame.add_theme_stylebox_override("panel", Kit.flat(Pal.DEEP, 7, Pal.LINE, 2, 2)); add_child(frame); var h := Kit.row(2); frame.add_child(h)
		for m: Dictionary in Shop.words.modes:
			var b := Button.new(); b.text = m.name; b.tooltip_text = m.tip; b.set_meta("id", m.id); b.add_theme_font_override("font", Kit.sans(true)); b.add_theme_font_size_override("font_size", 14); b.mouse_default_cursor_shape = CURSOR_POINTING_HAND; b.custom_minimum_size.y = 25; if Phone.on: b.custom_minimum_size = Vector2(48, 38)
			h.add_child(b); list.append(b)
			b.pressed.connect(func() -> void: ShopGoods.mode = m.id; show_it(); chosen.emit())
		show_it()
	func show_it() -> void:
		for b in list:
			var on: bool = b.get_meta("id") == ShopGoods.mode; var none := Color(0, 0, 0, 0)
			for s in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(s, Kit.flat(Pal.HOVER if on else Pal.CARD if s == "hover" else none, 4, Pal.GOLD if on else none, 9, 2))
			var ring := Kit.flat(none, 4, Pal.CREAM, 9, 2); ring.draw_center = false; b.add_theme_stylebox_override("focus", ring)
			for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: b.add_theme_color_override(c, Pal.CREAM if on or c != "font_color" else Pal.FAINT.lightened(0.1))


## The sections, side by side. A click goes to one, and the one you are looking at is lit.
class Jump extends HBoxContainer:
	signal chosen(kind: String)
	var list := {}
	func _init() -> void: add_theme_constant_override("separation", 6)
	func show_these(kinds: Array) -> void:
		if kinds == list.keys(): return
		for c in get_children(): remove_child(c); c.queue_free()
		list.clear(); for k: String in kinds: var b := Button.new(); b.name = k; b.text = Shop.words.heads[k]; b.focus_mode = FOCUS_NONE; b.add_theme_font_override("font", Kit.sans(true)); b.add_theme_font_size_override("font_size", 14); b.mouse_default_cursor_shape = CURSOR_POINTING_HAND; b.custom_minimum_size.y = 27 if not Phone.on else 44; b.pressed.connect(func() -> void: chosen.emit(k)); add_child(b); list[k] = b
	func at(band: Dictionary) -> void:
		for k: String in list:
			var on: bool = k == (list.keys()[0] if band.is_empty() else band.heads[0].kind); var b: Button = list[k]; for s in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(s, Kit.flat(Pal.HOVER if on or s != "normal" else Pal.DEEP, 13, Pal.GOLD if on else Pal.LINE, 12, 2))
			for c in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(c, Pal.CREAM if on or c != "font_color" else Pal.MUTED)


## Scrolls softly to where it is going.
class Roll extends ScrollContainer:
	var to := 0.0; var at := 0.0; var motion := true
	func _init() -> void: horizontal_scroll_mode = SCROLL_MODE_DISABLED; follow_focus = false; set_process(false)
	func _ready() -> void: get_v_scroll_bar().gui_input.connect(func(_e: InputEvent) -> void: (func() -> void: if not is_processing(): to = scroll_vertical; at = to).call_deferred())
	func most() -> float: return maxf(0.0, get_v_scroll_bar().max_value - get_v_scroll_bar().page)
	func go(y: float, soft := true) -> void:
		to = clampf(y, 0.0, most())
		if not soft or not motion: at = to; scroll_vertical = roundi(to); set_process(false); return
		if not is_processing(): at = scroll_vertical
		set_process(true)
	func _gui_input(e: InputEvent) -> void:
		if not e is InputEventMouseButton or e.button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: return
		if e.pressed: go((to if is_processing() else float(scroll_vertical)) + (86.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -86.0) * (e.factor if e.factor > 0.0 else 1.0))
		accept_event()
	func _process(d: float) -> void:
		at = lerpf(at, to, 1.0 - exp(-d * 16.0)); if absf(at - to) < 0.6: at = to; set_process(false)
		scroll_vertical = roundi(at)


## Wide, on top of everything else: the next rank. Low and quiet while you still need gold, large and lit when you can prestige.
class Move extends Button:
	const TALL := 72.0; const LOW := 50.0
	var line := ""; var title := ""; var part := 0.0; var ready_ := false; var motion := true; var badge := RankBadge.new(1, 58.0); var t := 0.0
	func _init() -> void:
		mouse_default_cursor_shape = CURSOR_POINTING_HAND; name = "card_move"; clip_contents = false; for s in ["normal", "pressed", "hover", "focus"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
		for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: s.connect(queue_redraw)
		add_child(badge); set_process(false)
	func fit(yes: bool, w: float) -> void: ready_ = yes; size = Vector2(w, TALL if yes else LOW); var z := 60.0 if yes else 42.0; badge.custom_minimum_size = Vector2(z, z); badge.size = Vector2(z, z); badge.position = Vector2(14 if yes else 12, (size.y - z) / 2); set_process(yes and motion); queue_redraw()
	func put(g: Game) -> void:
		var w: Dictionary = Hud.words.prestige; var give := g.prestige_gain(); var next: String = PrestigePage.rank_name(g, give.rank); var a: String = (w.card if ready_ else w.card_next) % next; var b: String = w.card_line % [PrestigePage.times(give.times), PrestigePage.rank_(g, give.rank).title] if ready_ else PrestigePage.more(g)
		var x := snappedf(g.prestige_share(), 0.002); badge.put(give.rank); if a == title and b == line and x == part: return
		title = a; line = b; part = x; queue_redraw()
	func _process(d: float) -> void: t += d; if is_visible_in_tree(): queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size); var over := is_hovered(); var y := size.y / 2
		if ready_:
			var u := 0.5 + 0.5 * sin(t * 2.4); for i in 3: draw_style_box(Kit.flat(Color(1.0, 0.78, 0.36, 0.05 + 0.05 * u), 9 + i * 3), r.grow(1.0 + i * 2.5))
			var go: String = Hud.words.prestige.go; var tw := ShopCard.wide(go, true, 16) + (50.0 if size.x > 640.0 else 32.0); var most := size.x - 88 - tw - 28.0; var a := line; while a.contains(" and ") and ShopCard.wide(a, false, 15) > most: a = a.left(a.rfind(" and "))
			var s := Kit.Plate.new(); s.shade = 0; s.radius = 8; s.bg = Color("33457f") if over else Color("2a3a6e"); s.frame = Pal.EMBER; s.up = Color(1.0, 0.86, 0.55, 0.16); draw_style_box(s, r); draw_string(Kit.serif(), Vector2(88, 31), title, HORIZONTAL_ALIGNMENT_LEFT, most, 22, Pal.CREAM); draw_string(Kit.sans(), Vector2(88, 54), a, HORIZONTAL_ALIGNMENT_LEFT, most, 15, Pal.GOLD_L)
			var b := Rect2(size.x - tw - 16, y - 20, tw, 40); draw_style_box(Kit.plate("go", "hover" if over else "normal"), b); draw_string(Kit.sans(true), Vector2(b.position.x, y + 6), go, HORIZONTAL_ALIGNMENT_CENTER, tw, 16, Pal.ON)
		else:
			var s := Kit.Plate.new(); s.shade = 0; s.radius = 8; s.bg = Color("202c50") if over else Color("18213c"); s.frame = Pal.GOLD if over else Pal.GOLD_D; s.up = Color(0.62, 0.76, 1.0, 0.07); draw_style_box(s, r)
			if size.x < 640.0:        # two lines where there is less room
				draw_string(Kit.serif(), Vector2(66, 24), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Pal.CREAM); draw_string(Kit.sans(), Vector2(66, 23), line, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 66 - 14, 14, Pal.MUTED); PageBits.bar(self, Rect2(66, 32, size.x - 66 - 14, 9), part, Pal.GOLD); _ring(r); return
			draw_string(Kit.serif(), Vector2(66, y + 7), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Pal.CREAM); var x := 66.0 + Kit.serif().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 26.0
			var tw := ShopCard.wide(line, false, 15); draw_string(Kit.sans(), Vector2(size.x - 40 - tw, y + 5), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Pal.MUTED); PageBits.bar(self, Rect2(x, y - 4, size.x - 40 - tw - 20 - x, 9), part, Pal.GOLD); draw_polyline(PackedVector2Array([Vector2(size.x - 23, y - 5), Vector2(size.x - 18, y), Vector2(size.x - 23, y + 5)]), Pal.CREAM if over else Pal.MUTED, 2.0, true)
		_ring(r)
	func _ring(r: Rect2) -> void: if has_focus(true): var s := Kit.flat(Color(0, 0, 0, 0), 9, Pal.CREAM); s.draw_center = false; s.set_border_width_all(2); s.set_expand_margin_all(3.0); draw_style_box(s, r)


## Everything that flies up from a card. It draws all of it itself, and rests when there is nothing.
class Fly extends Control:
	var words: Array[Dictionary] = []        # small lines that rise
	var suns: Array[Dictionary] = []         # rays, sparks and a large word
	var light := Control.new()               # what shines is added to what lies under it
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE; set_process(false); light.mouse_filter = MOUSE_FILTER_IGNORE; light.show_behind_parent = true; var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; light.material = m; light.draw.connect(func() -> void: for e in suns: _rays(e)); add_child(light)
	## A purchase soon after another on the same card adds to the same line, so that quick clicking stays readable.
	func rise(id: String, at: Vector2, x: float, say: String, room: Vector2) -> void:
		var e := {id = id, at = at, x = x, say = say, t = 0.0, room = room, s = ""}
		for o in words: if o.id == id: if o.t < 0.55 and o.say == say and x > 0.0: e.x += o.x; e.t = minf(o.t, 0.10)
		words.assign(words.filter(func(o: Dictionary) -> bool: return o.id != id)); e.s = say % Kit.cash(e.x) if e.x > 0.0 else say; words.append(e); if words.size() > 8: words.pop_front()
		set_process(true); queue_redraw()
	func shine(at: Vector2, z: Vector2, word: String, line: String, strong: float) -> void:
		var bits := []; for i in int(28 * strong): var a := randf() * TAU; bits.append({p = Vector2(cos(a) * z.x * 0.44, sin(a) * z.y * 0.42), v = Vector2(cos(a), sin(a) * 0.8 - 0.35) * randf_range(60, 210) * strong, r = randf_range(1.4, 3.6), c = [Pal.GOLD_L, Pal.EMBER, Color("fff4d2")][i % 3], life = randf_range(0.55, 1.0)})
		suns.append({at = at, z = z, word = word, line = line, t = 0.0, strong = strong, bits = bits, turn = randf() * TAU}); if suns.size() > 4: suns.pop_front()
		set_process(true); queue_redraw()
	func _process(d: float) -> void:
		for e in words: e.t += d
		for e in suns: e.t += d
		words.assign(words.filter(func(e: Dictionary) -> bool: return e.t < 1.15)); suns.assign(suns.filter(func(e: Dictionary) -> bool: return e.t < 1.6)); queue_redraw(); light.queue_redraw()
		if words.is_empty() and suns.is_empty(): set_process(false)
	func _draw() -> void:
		for e in suns: _word(e)
		for e in words:
			var u: float = e.t / 1.15; var a := clampf(e.t / 0.08, 0.0, 1.0) * clampf((1.0 - u) / 0.35, 0.0, 1.0); var tw := ShopCard.wide(e.s, true, 17); var x := clampf(e.at.x - tw / 2.0, e.room.x, maxf(e.room.x, e.room.y - tw)); _line(Vector2(x, e.at.y - 34.0 * (1.0 - pow(1.0 - u, 3.0))), e.s, tw, a)
	func _line(p: Vector2, s: String, tw: float, a: float) -> void: draw_style_box(Kit.flat(Color(0.04, 0.06, 0.13, 0.86 * a), 7), Rect2(p.x - 9, p.y - 18, tw + 18, 25)); draw_string(Kit.sans(true), p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.86, 0.95, 0.66, a))
	func _rays(e: Dictionary) -> void:
		var t: float = e.t; var k: float = e.strong; var fade := clampf(1.0 - t / 1.05, 0.0, 1.0); var m: Vector2 = e.at; var z: Vector2 = e.z; var out := 1.0 - pow(1.0 - minf(1.0, t / 0.45), 3.0); if fade <= 0.0: return
		for i in 14:
			var a: float = e.turn + i * TAU / 14.0 + t * 0.5; var r1 := (185.0 if i % 2 == 0 else 130.0) * k * (0.35 + 0.65 * out); var w := 0.075
			light.draw_polygon(PackedVector2Array([m, m + Vector2.from_angle(a - w) * r1, m + Vector2.from_angle(a + w) * r1]), PackedColorArray([Color(1.0, 0.72, 0.34, 0.62 * fade), Color(1.0, 0.55, 0.18, 0.0), Color(1.0, 0.55, 0.18, 0.0)]))
		var s := Kit.flat(Color(0, 0, 0, 0), 8, Color(1.0, 0.76, 0.40, 0.9 * fade)); s.draw_center = false; s.set_border_width_all(3); light.draw_style_box(s, Rect2(m - z / 2.0, z).grow(16.0 * k * out)); light.draw_texture_rect(Pal.glow_tex(), Rect2(m - Vector2(170, 130) * k, Vector2(340, 260) * k), false, Color(1.0, 0.60, 0.24, 0.65 * fade))
	func _word(e: Dictionary) -> void:
		var t: float = e.t; var m: Vector2 = e.at
		for b: Dictionary in e.bits:
			var u: float = t / b.life; if u >= 1.0: continue
			var p: Vector2 = m + b.p + b.v * t * (1.0 - 0.35 * u) + Vector2(0, 190.0 * t * t); draw_circle(p, b.r * (1.0 - u * 0.6), Color(b.c, 1.0 - u * u), true, -1, true)
		if e.word == "": return
		var pop := 0.55 + 0.45 * clampf(t / 0.16, 0.0, 1.0) + 0.16 * sin(clampf(t / 0.32, 0.0, 1.0) * PI); var a := clampf((1.6 - t) / 0.35, 0.0, 1.0); var fs := 40 if e.word.length() < 6 else 25; var tw := Kit.serif().get_string_size(e.word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; var y := -30.0 - 8.0 * minf(1.0, t)
		draw_set_transform(m + Vector2(0, y), 0.0, Vector2(pop, pop)); draw_string_outline(Kit.serif(), Vector2(-tw / 2, 0), e.word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 12, Color(0.04, 0.06, 0.14, 0.95 * a)); draw_string(Kit.serif(), Vector2(-tw / 2, 0), e.word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.86, 0.56, a)); draw_set_transform(Vector2.ZERO)
		if e.line != "": var lw := ShopCard.wide(e.line, true, 17); _line((m + Vector2(-lw / 2, y + 30.0)).round(), e.line, lw, a * clampf((t - 0.12) / 0.12, 0.0, 1.0))
