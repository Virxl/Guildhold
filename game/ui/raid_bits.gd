class_name RaidBits
## The pieces of the Raid page and of the card after a raid: the wide picture, the stars, the three strengths, the big button and the posters. The picture itself is RaidPic.

const GOLD := Color("e6bf7a")
const DONE := Color("8fae62")        # a bar that is full
const ICONS: Array[String] = ["guns", "tools", "horses"]


## The word is cut off with dots when it is too long for its place.
static func short(l: Label, w := 0.0) -> Label: l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; l.clip_text = true; l.custom_minimum_size.x = w; return l
static func shade(l: Label) -> Label: l.add_theme_color_override("font_shadow_color", Color(0.05, 0.02, 0.02, 0.7)); l.add_theme_constant_override("shadow_offset_x", 0); l.add_theme_constant_override("shadow_offset_y", 1); l.add_theme_constant_override("shadow_outline_size", 4); return l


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


## A bar that slides to where it belongs. Amber while something is missing, green when it is full.
class Track extends Control:
	var v := 0.0; var to := 0.0; var flash := 0.0; var glint := -1.0; var thirds := false
	func _init(h: float) -> void: custom_minimum_size = Vector2(0, h); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_horizontal = SIZE_EXPAND_FILL; size_flags_vertical = SIZE_SHRINK_CENTER; resized.connect(queue_redraw)
	func put(x: float, now: bool) -> void:
		x = clampf(x, 0.0, 1.0); if x == to and (not now or v == x): return
		if x >= 1.0 and to < 1.0 and not now: glint = 0.0
		to = x; if now: v = x
		queue_redraw()
	func _process(d: float) -> void:
		if absf(v - to) < 0.0005 and flash <= 0.0 and glint < 0.0: return
		v = to if absf(v - to) < 0.0015 else lerpf(v, to, 1.0 - exp(-d * 8.0)); flash = maxf(0.0, flash - d * 1.9); if glint >= 0.0 and v > 0.98: glint += d * 1.3; if glint > 1.0: glint = -1.0
		queue_redraw()
	func _draw() -> void:
		var z := size; var r := int(z.y / 2); draw_style_box(Kit.flat(Color("120a08"), r, Color("6a5242")), Rect2(Vector2.ZERO, z)); var w := (z.x - 4) * v
		if w >= 2.0:
			var full := v >= 0.999; var c := (DONE if full else Color("e09c43")).lerp(Color("fff0c8"), flash * 0.75); var b := Rect2(2, 2, maxf(w, z.y - 4), z.y - 4)
			if flash > 0.0: draw_style_box(Kit.flat(Color(1.0, 0.75, 0.38, 0.16 * flash), r + 4), b.grow(5.0 * flash))
			draw_style_box(Kit.flat(c, maxi(1, r - 2)), b); if z.y > 8: var h := maxf(1.5, z.y * 0.14); draw_style_box(Kit.flat(Color(1, 1, 1, 0.26), int(h / 2)), Rect2(2 + r * 0.7, 2 + z.y * 0.10, maxf(0.0, b.size.x - r * 1.4), h)); draw_style_box(Kit.flat(Color(0.25, 0.08, 0.0, 0.16), int(h)), Rect2(2 + r * 0.7, z.y - 2 - z.y * 0.24, maxf(0.0, b.size.x - r * 1.4), z.y * 0.20))
			if not full and b.size.x > 14: draw_style_box(Kit.flat(Color(1.0, 0.93, 0.74, 0.85), 1), Rect2(b.end.x - r * 0.55 - 1.5, 4, 2, z.y - 8))        # its end is bright, so that you see where it is
			if glint >= 0.0: var x := glint * (z.x + 90.0) - 60.0; if x > 16.0 and x < z.x - 40.0: draw_colored_polygon(PackedVector2Array([Vector2(x, 3), Vector2(x + 34, 3), Vector2(x + 22, z.y - 3), Vector2(x - 12, z.y - 3)]), Color(1, 1, 1, 0.45))
		if thirds: for i in range(1, 10): draw_line(Vector2(z.x * i / 10.0, 4), Vector2(z.x * i / 10.0, z.y - 4), Color(0.10, 0.05, 0.03, 0.38), 1.0)


## The wide picture on top: the target, its stars, what the next one brings, and how ready you are.
class Hero extends Control:
	var raid: Raid; var n := 0; var more := true; var pic: RaidPic; var bar: Track; var num: Label; var cash: Label; var tick: Control; var line: Control; var hot := 0.0; var was := false; var t := 0.0
	func _init(r: Raid, at: int, z: Vector2) -> void:
		raid = r; n = at; custom_minimum_size = z; clip_contents = true; var u: Dictionary = raid.words.ui; var w := raid.game.week_info(n); var got := raid.stars_of(n); more = got < Raid.STARS; var small := z.y < 250.0; var under := (38.0 if small else 50.0) if more else 0.0
		pic = RaidPic.new(w, n, z, not more, false, 350.0 if not small else 432.0, under, raid.game.members().slice(0, maxi(1, raid.game.crew + 1)) if more else []); pic.set_anchors_preset(PRESET_FULL_RECT); add_child(pic); if pic.posse: pic.posse.moves = raid.game.settings.motion
		var name_ := Kit.text(w.tower, 36 if not small else 27, Pal.CREAM, "serif"); var v := Kit.col(0); v.position = Vector2(24, 18 if not small else 10); v.mouse_filter = MOUSE_FILTER_IGNORE; add_child(v); v.add_child(RaidBits.shade(Kit.text(w.town, 16 if not small else 14, Pal.MUTED))); v.add_child(RaidBits.shade(name_)); v.add_child(Kit.gap(0, 8 if not small else 3))
		var h := Kit.row(12); h.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(h); h.add_child(Stars.new(got, 13.0 if not small else 9.0, more)); h.add_child(RaidBits.shade(Kit.text(u.for_star[got] if more else u.all_stars, 16 if not small else 14, Pal.CREAM))); v.add_child(Kit.gap(0, 14 if not small else 5))
		if more:
			var a := Kit.row(9); a.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(a); a.add_child(Kit.Bundle.new(0.78 if not small else 0.55)); cash = RaidBits.shade(Kit.text("", 25 if not small else 17, Pal.EMBER, "bold")); a.add_child(cash)
			var b := a if small else Kit.row(9); if small: a.add_child(Kit.gap(4))
			else: b.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(Kit.gap(0, 3)); v.add_child(b)
			var i := RaidBits.one_star(25.0 if not small else 18.0); if not small: i.custom_minimum_size.x = 34.0
			b.add_child(i)
			b.add_child(RaidBits.shade(Kit.text(u.income % roundi(Rules.TOOL_BONUS * 100), 17 if not small else 15, Pal.CREAM, "bold")))
			line = Kit.row(14); line.mouse_filter = MOUSE_FILTER_IGNORE; add_child(line); num = Kit.text("", 22 if not small else 17, Pal.CREAM, "bold"); num.custom_minimum_size.x = 126 if not small else 100; tick = Kit.Tick.new(); tick.modulate = Pal.GOOD; tick.visible = false; line.add_child(tick); line.add_child(num); bar = Track.new(24.0 if not small else 18.0); bar.thirds = true; line.add_child(bar)
			line.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); line.offset_left = 24; line.offset_right = -24; line.offset_top = -under; line.offset_bottom = -2
		var rim := Control.new(); rim.set_anchors_preset(PRESET_FULL_RECT); rim.mouse_filter = MOUSE_FILTER_IGNORE; add_child(rim); rim.draw.connect(_rim.bind(rim)); refresh(true)
	func _rim(c: Control) -> void: var s := Kit.flat(Color(0, 0, 0, 0), 0, Color("7a5f48") if not was else Color("d9a45c")); s.draw_center = false; c.draw_style_box(s, Rect2(Vector2.ZERO, c.size)); var m := Rect2(1, 1, c.size.x - 2, 1); c.draw_rect(m, Color(1.0, 0.86, 0.66, 0.22))
	func refresh(first := false) -> void:
		if not more: return
		var u: Dictionary = raid.words.ui; var x := raid.share(n); var ok := raid.ready(n); var s: String = u.all_ready if ok else u.percent % mini(99, int(x * 100.0)); cash.text = u.cash % Kit.cash(raid.pay(n)); bar.put(x, first or not raid.game.settings.motion); pic.put(x)
		if num.text != s: num.text = s
		if ok != was or first: was = ok; tick.visible = ok; num.custom_minimum_size.x = (96 if ok else 126) if custom_minimum_size.y >= 250.0 else (74 if ok else 100); num.add_theme_color_override("font_color", Pal.GOOD if ok else Pal.CREAM); (get_child(get_child_count() - 1) as Control).queue_redraw()
	## Something was bought: the bar lights up as it grows.
	func pop() -> void: if raid.game.settings.motion: bar.flash = 1.0


static func one_star(z := 20.0) -> Control: var c := Control.new(); c.custom_minimum_size = Vector2(z, z); c.size_flags_vertical = Control.SIZE_SHRINK_CENTER; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.draw.connect(func() -> void: c.draw_colored_polygon(Kit.star(c.size / 2 + Vector2(0, 1), z * 0.46, 0.46), GOLD)); return c


## Buys strength: what you get on the left, what it costs on the right. While you cannot pay, a thin line shows how near you are. Held down, it goes on buying.
class Buy extends Button:
	signal bought
	var a := ""; var b := ""; var can := false; var near := 0.0; var held := -1.0
	func _init(h := 46.0) -> void: custom_minimum_size = Vector2(120, h); size_flags_horizontal = SIZE_EXPAND_FILL; mouse_default_cursor_shape = CURSOR_POINTING_HAND; Kit.paint(self, "wait"); button_down.connect(func() -> void: held = 0.0; bought.emit()); button_up.connect(func() -> void: held = -1.0)
	func put(word: String, price: String, ok: bool, share: float) -> void:
		share = snappedf(clampf(share, 0.0, 1.0), 0.01)
		if word == a and price == b and ok == can and share == near: return
		if ok != can: Kit.paint(self, "go" if ok else "wait")
		a = word; b = price; can = ok; near = share; queue_redraw()
	func _process(d: float) -> void:
		if held < 0.0: return
		if not is_visible_in_tree(): held = -1.0; return
		held += d; if held > 0.42: held -= 0.11; bought.emit()
	func _draw() -> void:
		var c := Color("231605") if can else Pal.MUTED; var y := size.y / 2 + 5.5; draw_string(Kit.sans(true), Vector2(14, y), a, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c); draw_string(Kit.sans(true), Vector2(0, y), b, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 14, 16, c)
		if not can: var s := Kit.flat(Color(0, 0, 0, 0), 4, Color("6a5242")); s.draw_center = false; draw_style_box(s, Rect2(Vector2.ZERO, size)); draw_rect(Rect2(4, size.y - 5, size.x - 8, 2), Color("120a08")); draw_rect(Rect2(4, size.y - 5, (size.x - 8) * near, 2), Color("d9b36c"))


## How much stronger you are after so many more purchases. The rules decide what one of them is worth.
static func gain(raid: Raid, b: int, many: int) -> int: var x := raid.have(b); raid.lv[b] += many; var y := raid.have(b); raid.lv[b] -= many; return y - x
static func bought(raid: Raid, b: int) -> int: return raid.have(b) - raid.gang(b) - raid.yours(b)


## Where a strength comes from, for the tooltip.
static func source(raid: Raid, b: int) -> String: var u: Dictionary = raid.words.ui; return "\n".join([u.from_training % bought(raid, b), u.from_gang % raid.gang(b), u.from_you % raid.yours(b), u.from_who % [raid.game.role_name(b), Raid.LEVELS_EACH]])


## One of the three strengths as a card: what it is for, how much you have, where it comes from, and the button that gets you more.
class Card extends PanelContainer:
	var raid: Raid; var b := 0; var n := 0; var many := 1; var share := 0.0; var small := false
	var thumb: Thumb; var num: Label; var from: Label; var track: Track; var buy: Buy; var full: Control; var have := 0.0; var glow := 0.0; var was := false; var asks := 0
	func _init(r: Raid, bar: int, target: int, tall: float) -> void:
		raid = r; b = bar; n = target; small = tall < 180.0; custom_minimum_size = Vector2(0, tall); size_flags_horizontal = SIZE_EXPAND_FILL; mouse_filter = MOUSE_FILTER_PASS; var w: Dictionary = raid.words.bars[b]
		var v := Kit.col(0); v.mouse_filter = MOUSE_FILTER_IGNORE; add_child(Kit.pad(v, 13, 13 if not small else 9, 13, 13 if not small else 9)); (get_child(0) as Control).mouse_filter = MOUSE_FILTER_IGNORE; var h := Kit.row(12); h.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(h)
		var frame := PanelContainer.new(); frame.mouse_filter = MOUSE_FILTER_IGNORE; frame.add_theme_stylebox_override("panel", Kit.flat(Color("1d1410"), 3, Color("5b4637"), 1, 1)); thumb = Thumb.new(ICONS[b], Vector2(88, 66) if not small else Vector2(64, 48)); thumb.radius = 2.0; frame.add_child(thumb); h.add_child(frame)
		var t := Kit.col(0); t.mouse_filter = MOUSE_FILTER_IGNORE; t.size_flags_horizontal = SIZE_EXPAND_FILL; t.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(t); t.add_child(Kit.text(w.name, 20 if not small else 17, Pal.CREAM, "bold")); t.add_child(RaidBits.short(Kit.text(w.use, 14, Pal.MUTED)))
		num = Kit.text("", 24 if not small else 19, Pal.CREAM, "bold"); num.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(num); v.add_child(_space()); track = Track.new(16.0 if not small else 12.0); v.add_child(track)
		from = RaidBits.short(Kit.text("", 14, Pal.MUTED)); if not small: v.add_child(Kit.gap(0, 5)); v.add_child(from)
		v.add_child(_space()); var place := Control.new(); place.custom_minimum_size = Vector2(0, 46 if not small else 38); place.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(place); buy = Buy.new(place.custom_minimum_size.y); buy.set_anchors_preset(PRESET_FULL_RECT); place.add_child(buy)
		full = Kit.row(9); full.alignment = BoxContainer.ALIGNMENT_CENTER; full.set_anchors_preset(PRESET_FULL_RECT); full.mouse_filter = MOUSE_FILTER_IGNORE; full.resized.connect(func() -> void: full.pivot_offset = full.size / 2); var k := Kit.Tick.new(); k.modulate = Pal.GOOD; full.add_child(k); full.add_child(Kit.text(raid.words.ui.full, 18, Pal.GOOD, "bold")); place.add_child(full)
	func _space() -> Control: var c := Kit.gap(); c.size_flags_vertical = SIZE_EXPAND_FILL; return c
	func motion() -> bool: return raid.game.settings.motion
	func _look() -> void:
		var s := Kit.flat(Color("33241b") if not was else Color("2a2d1d"), 5, (Color("5b4637") if not was else Color("6f8a4e")).lerp(Color("ffdb9a"), glow)); s.bg_color = s.bg_color.lerp(Color("6a4a2c"), glow * 0.45); s.shadow_color = Color(0.03, 0.01, 0.01, 0.35); s.shadow_size = 5; s.shadow_offset = Vector2(0, 2); add_theme_stylebox_override("panel", s)
	func refresh(first := false) -> void:
		var x := raid.have(b); asks = raid.need(n, b); var ok := x >= asks; var now := first or not motion(); share = minf(1.0, x / float(asks)); if now: have = x
		track.put(share, now); _count(); var u: Dictionary = raid.words.ui; var f: String = u.source % [RaidBits.bought(raid, b), raid.gang(b)] + (u.source_you % raid.yours(b) if raid.yours(b) > 0 else ""); if f != from.text: from.text = f
		tooltip_text = RaidBits.source(raid, b)
		if ok != was or first:
			was = ok; buy.visible = not ok; full.visible = ok; num.add_theme_color_override("font_color", Pal.GOOD if ok else Pal.CREAM); _look()
			if ok and not now: full.scale = Vector2.ONE * 0.5; full.create_tween().tween_property(full, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if ok: return
		many = raid.buy_count(b); var cost := raid.cost(b, many); var more := RaidBits.gain(raid, b, many); buy.put(u.buy % [more, raid.words.bars[b].one if more == 1 else raid.words.bars[b].name], Kit.cost(cost), raid.can_train(b, many), raid.game.rules.bank / maxf(cost, 0.01))
	func _count() -> void: var s := "%d / %d" % [roundi(have), asks]; if s != num.text: num.text = s; num.add_theme_font_size_override("font_size", (24 if s.length() < 9 else 20) if not small else (19 if s.length() < 9 else 17))
	## What was just bought: the card lights up, the number jumps and the bar slides on.
	func pop(count: int) -> void:
		if not motion(): return
		track.flash = 1.0; glow = 1.0; num.pivot_offset = num.size * Vector2(1.0, 0.5); num.scale = Vector2.ONE * 1.28; num.create_tween().tween_property(num, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		thumb.pivot_offset = thumb.size / 2; thumb.scale = Vector2.ONE * 1.09; thumb.create_tween().tween_property(thumb, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var l := RaidBits.shade(Kit.text("+%d" % count, 24, Color("ffe2ac"), "bold")); l.top_level = false; track.add_child(l); l.position = Vector2(clampf(track.size.x * share - 12.0, 0.0, track.size.x - 50.0), -26); var t := l.create_tween().set_parallel(); t.tween_property(l, "position:y", -58.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); t.tween_property(l, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); t.chain().tween_callback(l.queue_free)
	func _process(d: float) -> void:
		if glow > 0.0: glow = maxf(0.0, glow - d * 2.6); _look()
		thumb.hot = maxf(glow, 0.6 if buy.can and buy.is_hovered() and not was else 0.0)
		var to := float(raid.have(b)); if have == to: return
		have = to if absf(have - to) < 0.3 else lerpf(have, to, 1.0 - exp(-d * 11.0)); _count()


## A strength in one line, without a button: for a target you are only looking at.
class Tell extends HBoxContainer:
	var raid: Raid; var b := 0; var n := 0; var sign_: Sign; var num: Label; var track: Track
	func _init(r: Raid, bar: int, target: int) -> void:
		raid = r; b = bar; n = target; add_theme_constant_override("separation", 12); mouse_filter = MOUSE_FILTER_PASS; size_flags_horizontal = SIZE_EXPAND_FILL; size_flags_vertical = SIZE_EXPAND_FILL; sign_ = Sign.new(ICONS[b], 34.0); add_child(sign_)
		var v := Kit.col(6); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.size_flags_vertical = SIZE_SHRINK_CENTER; v.mouse_filter = MOUSE_FILTER_IGNORE; add_child(v); var h := Kit.row(8); h.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(h); h.add_child(Kit.text(raid.words.bars[b].name, 16, Pal.CREAM, "bold")); h.add_child(Kit.push()); num = Kit.text("", 16, Pal.CREAM, "bold"); h.add_child(num); track = Track.new(12.0); v.add_child(track)
	func refresh(first := false) -> void:
		var x := raid.have(b); var need := raid.need(n, b); var ok := x >= need; num.text = "%d / %d" % [x, need]; num.add_theme_color_override("font_color", Pal.GOOD if ok else Pal.CREAM); sign_.tint(Pal.GOOD if ok else Pal.CREAM); track.put(x / float(need), first or not raid.game.settings.motion); tooltip_text = RaidBits.source(raid, b)


## The one big button. It glows when everything is ready, and until then says what is still missing.
class Go extends Button:
	var word := ""; var why := ""; var t := 0.0; var moves := true; var lit := 0.0
	func _init(s: String, h := 64.0) -> void:
		word = s; custom_minimum_size = Vector2(0, h); disabled = true; size_flags_horizontal = SIZE_EXPAND_FILL; resized.connect(func() -> void: pivot_offset = size / 2)
		for q in ["normal", "hover", "pressed", "disabled"]: add_theme_stylebox_override(q, StyleBoxEmpty.new())
		var ring := Kit.flat(Color(0, 0, 0, 0), 6, Pal.CREAM); ring.draw_center = false; ring.set_border_width_all(2); ring.set_expand_margin_all(3.0); add_theme_stylebox_override("focus", ring); mouse_entered.connect(queue_redraw); mouse_exited.connect(queue_redraw)
	func put(ok: bool, line: String, motion: bool, first := false) -> void:
		if ok != disabled and line == why and moves == motion: return
		if ok and disabled and motion and not first: t = 0.0; lit = 1.0; scale = Vector2(1.03, 1.12); create_tween().tween_property(self, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		disabled = not ok; why = line; moves = motion; mouse_default_cursor_shape = CURSOR_POINTING_HAND if ok else CURSOR_ARROW; queue_redraw()
	func _process(d: float) -> void: if not disabled and moves: t += d; lit = maxf(0.0, lit - d * 1.6); queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size); var m := size.x / 2; var mid := HORIZONTAL_ALIGNMENT_CENTER
		if disabled: draw_style_box(Kit.flat(Color("1d1410"), 5, Color("55413a")), r); draw_string(Kit.sans(true), Vector2(0, size.y / 2 - 5), word, mid, size.x, 18, Pal.FAINT); draw_string(Kit.sans(true), Vector2(0, size.y / 2 + 18), why, mid, size.x, 16, Pal.CREAM); return
		var g := 0.5 - 0.5 * cos(t * 2.8) if moves else 0.6
		for i in 4: draw_style_box(Kit.flat(Color(1.0, 0.68, 0.28, 0.045 + 0.05 * g), 8 + i * 3), r.grow(2.0 + i * 3.4))
		var s := Kit.flat((Color("ffcb84") if is_hovered() else Color("f3ad55").lerp(Color("ffbe6a"), g)).lerp(Color("fff4d8"), lit), 6, Color("7c5220")); s.border_width_bottom = 4; draw_style_box(s, r)
		if moves:        # a light runs over it now and then
			var x := fmod(t, 3.4) / 0.9 * (size.x + 160.0) - 110.0
			if x < size.x - 60.0: draw_colored_polygon(PackedVector2Array([Vector2(maxf(4, x + 26), 2), Vector2(maxf(5, x + 76), 2), Vector2(maxf(5, x + 50), size.y - 5), Vector2(maxf(4, x), size.y - 5)]), Color(1, 1, 1, 0.20))
		draw_rect(Rect2(6, 1, size.x - 12, 1.4), Color(1, 0.95, 0.82, 0.75)); var z := 27 if size.y > 56.0 else 22; var w := Kit.sans(true).get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; draw_string(Kit.sans(true), Vector2(0, size.y / 2 + z * 0.33), word, mid, size.x, z, Color("231605"))
		for x: float in [-1, 1]: draw_colored_polygon(Kit.star(Vector2(m + x * (w / 2 + 30), size.y / 2), z * 0.36), Color("7c4a14")); draw_colored_polygon(Kit.star(Vector2(m + x * (w / 2 + 56), size.y / 2), z * 0.24), Color("7c4a14", 0.7))


## Somebody of the gang asks you something, in one quiet line under the button. Without a question it says what to do.
class Ask extends PanelContainer:
	signal chose(c: String)
	var game: Game; var how := ""; var key := []; var box: HBoxContainer; var small := false
	func _init(g: Game, hint: String, tall: float) -> void: game = g; how = hint; small = tall < 70.0; custom_minimum_size = Vector2(0, tall); add_theme_stylebox_override("panel", Kit.flat(Color("241812"), 5, Color("46352b"), 13, 8 if not small else 5)); box = Kit.row(14); box.set_anchors_preset(PRESET_FULL_RECT); var hold := Control.new(); hold.mouse_filter = MOUSE_FILTER_IGNORE; hold.add_child(box); add_child(hold)        # what is in it never makes the page taller
	func put(p: Dictionary) -> void:
		var now := [p.get("id", -1), p.get("pick", ""), p.is_empty()]
		if now == key: return
		var first := key.is_empty(); key = now; for c in box.get_children(): box.remove_child(c); c.queue_free()
		if p.is_empty(): var l := Kit.text(how, 16, Pal.CREAM); l.size_flags_horizontal = SIZE_EXPAND_FILL; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.size_flags_vertical = SIZE_SHRINK_CENTER; box.add_child(l); return
		game.page_seen = maxi(game.page_seen, int(p.id)); var m := game.members(); var who: String = p.who; var z := 50.0 if not small else 42.0
		for i in 11: if game.content.company[i].name == p.who: var me: Dictionary = m[i + 1]; me.i = i + 1; who = "%s, %s" % [p.who, str(game.content.company[i].trade).to_lower()]; box.add_child(Kit.Face.new(me, z)); break
		var v := Kit.col(0); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.size_flags_vertical = SIZE_SHRINK_CENTER; box.add_child(v); v.add_child(Kit.text(who, 14, Pal.MUTED)); var said := Kit.wrap(p.says, 15, Pal.CREAM if p.reply == "" else Pal.MUTED, "serif"); said.add_theme_constant_override("line_spacing", -2); v.add_child(said)
		if p.reply != "": v.add_child(Kit.wrap(p.reply, 15, Pal.CREAM, "serif"))
		if p.options.size() == 2:
			for i in 2:
				var c: String = ["a", "b"][i]; var b := Kit.button(p.options[i], "soft", 15); b.custom_minimum_size = Vector2(116, 40); b.size_flags_vertical = SIZE_SHRINK_CENTER; b.pressed.connect(func() -> void: chose.emit(c)); box.add_child(b)
				if p.pick == c: var s := Kit.flat(Color("5c4536"), 4, Color("d3b277"), 14, 6); s.set_border_width_all(2); b.add_theme_stylebox_override("normal", s); b.text = "✓  " + b.text        # chosen, and still yours to change
				elif p.pick != "": Kit.paint(b, "quiet")
		if not first and game.settings.motion: v.modulate.a = 0.0; v.create_tween().tween_property(v, "modulate:a", 1.0, 0.3)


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


## A target as a poster: its picture, its name, its stars, and how near the next star is. One you have not reached is a dark shape.
class Cell extends Button:
	var hint: Label; var known := false; var next := false; var all := false
	func _init(w: Dictionary, n: int, stars: int, name_: String, reached: bool, is_next: bool, z: Vector2) -> void:
		known = reached; next = is_next; all = stars >= Raid.STARS; custom_minimum_size = z; mouse_default_cursor_shape = CURSOR_POINTING_HAND if known else CURSOR_ARROW; disabled = not known; clip_contents = true; Kit.card(self, false); add_theme_stylebox_override("disabled", Kit.flat(Color("1b1210"), 4, Color("33261f"))); var small := z.y < 160.0; var low := 60.0 if not small else 46.0
		var pic := RaidPic.new(w, n, Vector2(z.x - 2, z.y - low), all, not known); pic.position = Vector2.ONE; add_child(pic); pic.put(0.0)
		var v := Kit.col(1 if not small else -3); v.mouse_filter = MOUSE_FILTER_IGNORE; v.position = Vector2(12, z.y - low + (6 if not small else 2)); v.size = Vector2(z.x - 24, low - 8); add_child(v); v.add_child(RaidBits.short(Kit.text(name_, 17 if not small else 15, Pal.CREAM if known else Pal.FAINT, "bold")))
		var h := Kit.row(8); h.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(h); var s := Stars.new(stars, 7.5 if not small else 6.5, next); if not known: s.modulate.a = 0.55
		h.add_child(s); h.add_child(Kit.push()); hint = Kit.text("", 14, Pal.MUTED, "bold"); h.add_child(hint); var rim := Control.new(); rim.set_anchors_preset(PRESET_FULL_RECT); rim.mouse_filter = MOUSE_FILTER_IGNORE; rim.draw.connect(_rim.bind(rim)); add_child(rim)
		for q: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: q.connect(rim.queue_redraw)
	func put(s: String, hot := false) -> void: if s != hint.text: hint.text = s; hint.add_theme_color_override("font_color", Pal.EMBER if hot else (GOLD if all else Pal.MUTED))
	func _rim(c: Control) -> void:
		var over := is_hovered() and known; var s := Kit.flat(Color(0, 0, 0, 0), 4, Pal.CREAM if has_focus(true) else Pal.EMBER if next else (Color("b8945a") if all else (Color("a58a6c") if over else Color("5b4637"))) if known else Color("33261f")); s.draw_center = false; s.set_border_width_all(2 if next or over or has_focus(true) else 1); c.draw_style_box(s, Rect2(Vector2.ZERO, c.size))
		if over: c.draw_rect(Rect2(Vector2.ONE, c.size - Vector2(2, 2)), Color(1.0, 0.85, 0.6, 0.05))
