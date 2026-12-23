class_name Hud
## What is always on screen in the full window: the raid you work towards, the small jobs, and the sign on the strongbox. All words are in hud.json.

static var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://ui/hud.json"))


static func _bare(b: Button) -> void:
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for s in ["normal", "pressed", "hover", "disabled"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	var ring := Kit.flat(Color(0, 0, 0, 0), 5, Pal.CREAM); ring.draw_center = false; b.add_theme_stylebox_override("focus", ring)
	for s: Signal in [b.mouse_entered, b.mouse_exited]: s.connect(b.queue_redraw)


## The raid you are getting ready for, how far along you are, and what is still missing. When everything is ready it turns into the button that starts it.
class Head extends Button:
	var name_ := ""; var v := 0.0; var right := ""; var line := ""; var go := false; var on := false; var motion := true; var t := 0.0
	func _init() -> void: Hud._bare(self); focus_mode = FOCUS_NONE; size = Vector2(400, 64)
	func put(raid: Raid, open_: bool) -> void:
		var w := Hud.words; var g := raid.game; var short := Raid.FROM_CREW - g.crew; var a: String = g.week_info(raid.target()).tower; var x := raid.share() if raid.open() else 0.0; var r: String = w.percent % int(x * 100.0) if raid.open() else ""; var l := ""
		if not raid.open(): l = w.gang_one if short == 1 else w.gang % short
		elif g.road.is_empty() and not raid.ready():
			l = w.fill
			for b in Raid.BARS: if not raid.met(b) and raid.can_train(b): l = w.can % raid.words.bars[b].name; break
		disabled = not raid.open(); tooltip_text = w.gang_help if disabled else (w.start if raid.ready() else w.open); mouse_default_cursor_shape = CURSOR_ARROW if disabled else CURSOR_POINTING_HAND; size.y = 64.0 if l == "" else 86.0 if raid.open() else 62.0
		x = snappedf(x, 0.004); if a == name_ and x == v and r == right and l == line and go == raid.ready() and on == open_: return
		name_ = a; v = x; right = r; line = l; go = raid.ready(); on = open_; queue_redraw()
	func _process(d: float) -> void: if go and visible and motion: t += d; queue_redraw()
	func _fit(f: Font, s: String, z: int, wide: float) -> int:
		while z > 14 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > wide: z -= 1
		return z
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size); var mid := HORIZONTAL_ALIGNMENT_CENTER; var f := Kit.serif()
		if go:
			var u := 0.5 + 0.5 * sin(t * 2.6) if motion else 0.6
			for i in 4: draw_style_box(Kit.flat(Color(1.0, 0.70, 0.30, 0.05 + 0.055 * u), 10 + i * 4), r.grow(4.0 + i * 5.0))
			draw_style_box(Kit.plate("go", "hover" if is_hovered() else "normal"), r)
			draw_string(Kit.sans(true), Vector2(0, 30), Hud.words.start, mid, size.x, 21, Pal.ON); draw_string(Kit.sans(), Vector2(0, 51), name_, mid, size.x, 15, Pal.ON_2); return
		draw_style_box(Kit.tab(1 if is_hovered() and not disabled else 0), r); var c := Pal.CREAM; var s_: String = Hud.words.next % name_; var z := _fit(f, s_, 20, size.x - 60); draw_string(f, Vector2(0, 26), s_, mid, size.x, z, c)
		if not disabled: draw_polyline(PackedVector2Array([Vector2(size.x - 20, 15), Vector2(size.x - 15, 20), Vector2(size.x - 20, 25)]), Pal.EMBER if is_hovered() else Pal.MUTED, 2.0, true)
		if on: draw_rect(Rect2(8, size.y - 2.5, size.x - 16, 2), Pal.EMBER)
		if right == "": draw_string(Kit.sans(), Vector2(0, 48), line, mid, size.x, 14, Pal.MUTED); return
		var tw := Kit.sans(true).get_string_size("100% ready", HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x; var b := Rect2(16, 41, size.x - tw - 44, 9); draw_style_box(Kit.flat(Pal.DEEP, 4, Pal.LINE), b.grow(1)); if v > 0.0: draw_style_box(Kit.flat(Pal.EMBER, 4), Rect2(b.position, Vector2(maxf(8.0, b.size.x * v), b.size.y)))
		for i in range(1, 10): var x := b.position.x + b.size.x * i / 10.0; draw_line(Vector2(x, b.position.y + 1), Vector2(x, b.end.y - 1), Color(Pal.DEEP, 0.65), 1.0)
		draw_string(Kit.sans(true), Vector2(0, 50), right, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 16, 14, c)
		if line != "": draw_string(Kit.sans(), Vector2(0, 73), line, mid, size.x, 14, Pal.MUTED)


## The small jobs: how many wait and what they pay, or how long until the next one. There is always something about to happen.
class Job extends Button:
	var a := ""; var b := ""; var v := 0.0; var n := 0; var small := false
	func _init(strip := false) -> void: small = strip; Hud._bare(self); size_flags_vertical = SIZE_SHRINK_CENTER; custom_minimum_size = Vector2(212, 32) if small else Vector2(176, 56); tooltip_text = Hud.words.job_help % Rules.JOB_HOLD
	func put(g: Game) -> void:
		var r := g.rules; var c := int(r.charges); var left := (1.0 - fmod(r.charges, 1.0)) * Rules.JOB_HERE / g.job_speed(); var pays := Kit.cash(r.rate() * Rules.JOB_PAYS * r.shift_factor); var w := Hud.words
		var one: String = w.job if c < 2 else w.jobs % c; var two: String = (w.each % pays if c > 1 else "+" + pays) if c > 0 else w.wait % Game.span(ceilf(left)); var x := snappedf(1.0 if c > 0 else fmod(r.charges, 1.0), 0.004)
		if one == a and two == b and x == v and c == n: return
		a = one; b = two; v = x; n = c; mouse_default_cursor_shape = CURSOR_POINTING_HAND if n > 0 else CURSOR_ARROW; queue_redraw()
	func _draw() -> void:
		var yes := n > 0; var s := Kit.tab(1 if yes and is_hovered() else 0); s.frame = Pal.GOLD if yes else Pal.LINE; draw_style_box(s, Rect2(Vector2.ZERO, size)); var rad := 9.0 if small else 15.0; var m := Vector2(rad + 12, size.y / 2)
		draw_circle(m, rad, Pal.DEEP, true, -1, true); draw_arc(m, rad, 0, TAU, 40, Pal.LINE, 2.4, true); draw_arc(m, rad, -PI / 2, -PI / 2 + TAU * v, 48, Pal.EMBER, 2.8, true); var k := rad / 15.0
		if yes: Kit.coin(self, m, 9.0 * k)
		else: draw_line(m, m + Vector2(0, -8) * k, Pal.MUTED, 1.8, true); draw_line(m, m + Vector2(5.4, 3) * k, Pal.MUTED, 1.8, true)
		var x := m.x + rad + 11; var c1 := Pal.CREAM if yes else Pal.MUTED; var c2 := Pal.EMBER if yes else Pal.MUTED
		if small: draw_string(Kit.sans(true), Vector2(x, size.y / 2 + 5), a, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c1); draw_string(Kit.sans(), Vector2(0, size.y / 2 + 5), b, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10, 14, c2); return
		draw_string(Kit.sans(true), Vector2(x, 24), a, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, c1); draw_string(Kit.sans(), Vector2(x, 43), b, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c2)


## The sign over the strongbox: it can always be clicked, and this is what a click earns.
class Tap extends Button:
	var worth := ""; var big := false; var t := 0.0; var motion := true; var tip := 38.0
	func _init() -> void: Hud._bare(self); focus_mode = FOCUS_NONE; size = Vector2(76, 26)
	func put(s: String, first_: bool) -> void:
		if first_: s = Hud.words.tap
		if s == worth and first_ == big: return
		worth = s; big = first_; size = Vector2(44.0 + Kit.sans(true).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18 if big else 14).x, 34 if big else 27); queue_redraw()
	func _process(d: float) -> void: if visible and big and motion: t += d; queue_redraw()
	func _draw() -> void:
		var o := Vector2(0, -3.0 - 3.0 * sin(t * 4.0)) if big else Vector2.ZERO; draw_set_transform(o); var hot := is_hovered() or big; var x := clampf(tip, 12.0, size.x - 12.0); var edge := Pal.EMBER if hot else Pal.GOLD
		draw_style_box(Kit.flat(Color(Pal.PANEL, 0.96), 6, edge), Rect2(Vector2.ZERO, size)); draw_colored_polygon(PackedVector2Array([Vector2(x - 6, size.y - 1), Vector2(x + 6, size.y - 1), Vector2(x, size.y + 6)]), edge); draw_colored_polygon(PackedVector2Array([Vector2(x - 4.4, size.y - 1.4), Vector2(x + 4.4, size.y - 1.4), Vector2(x, size.y + 4.2)]), Pal.PANEL)
		Hud.hand(self, Vector2(17, size.y / 2), 0.95, Pal.CREAM); draw_string(Kit.sans(true), Vector2(31, size.y / 2 + (6 if big else 5)), worth, HORIZONTAL_ALIGNMENT_LEFT, -1, 18 if big else 14, Pal.EMBER if hot else Pal.CREAM)


## A pointing hand, as the mouse pointer shows it. About 16 high.
static func hand(on: CanvasItem, m: Vector2, k: float, c: Color) -> void:
	var v := PackedVector2Array()
	for q: Array in [[-2.6, -8], [-0.6, -8], [-0.6, -2], [1.4, -2.4], [1.6, -1.6], [3.4, -2], [3.8, -1.2], [5.4, -1.2], [6, 0], [5.8, 4.4], [4.6, 8], [-2.2, 8], [-5.8, 2.2], [-5.2, 0.8], [-2.6, 2.6]]: v.append(m + Vector2(q[0], q[1]) * k)
	on.draw_colored_polygon(v, c)
	for x: float in [0.6, 2.6]: on.draw_line(m + Vector2(x, 0.6) * k, m + Vector2(x, 4.2) * k, Pal.PANEL, 0.9 * k)


## Coins that fly from where they were earned to your cash.
class Coins extends Control:
	var all: Array[Dictionary] = []
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE; set_process(false)
	func fly(from: Vector2, to: Vector2, many: int) -> void:
		for i in many: all.append({t = -0.035 * i, a = from + Vector2(randf_range(-26, 26), randf_range(-8, 8)), b = to, up = randf_range(60, 190), side = randf_range(-90, 90)})
		set_process(true)
	func _process(d: float) -> void:
		for c in all: c.t += d / 0.75
		all.assign(all.filter(func(c: Dictionary) -> bool: return c.t < 1.0)); queue_redraw(); if all.is_empty(): set_process(false)
	func _draw() -> void:
		for c in all:
			if c.t < 0.0: continue
			var u: float = c.t * c.t * (3.0 - 2.0 * c.t); var p: Vector2 = (c.a as Vector2).lerp(c.b, u) + Vector2(c.side * sin(PI * u), -c.up * sin(PI * u) * (1.0 - u)); var squeeze := absf(cos(c.t * 11.0)) * 0.75 + 0.25
			draw_set_transform(p, 0.0, Vector2(squeeze, 1.0)); Kit.coin(self, Vector2.ZERO, 7.5); draw_set_transform(Vector2.ZERO)


## One page in the menu: its picture, its name, and how things stand there.
class Row extends Button:
	var kind := ""; var word := ""; var status := ""; var on := false; var mark := false; var lit := false; var icon_: Kit.Icon
	func _init(k: String, w: String, tip: String) -> void:
		kind = k; word = w; tooltip_text = tip; Hud._bare(self); custom_minimum_size = Vector2(0, 46); focus_mode = FOCUS_NONE
		icon_ = Kit.Icon.new(k, ""); icon_.mouse_filter = MOUSE_FILTER_IGNORE; icon_.position = Vector2(12, 7); add_child(icon_)
	func say(s: String, hot := false) -> void: if s != status or hot != lit: status = s; lit = hot; queue_redraw()
	func _draw() -> void:
		var over := is_hovered(); icon_.main = on or over; icon_.queue_redraw()
		if on or over: draw_style_box(Kit.flat(Color(Pal.HOVER, 1.0 if on else 0.55), 7, Color(Pal.GOLD, 0.45) if on else Color.TRANSPARENT), Rect2(7, 2, size.x - 14, size.y - 4))
		if on: draw_style_box(Kit.flat(Pal.EMBER, 1), Rect2(7, 11, 3, size.y - 22))
		draw_string(Kit.sans(true), Vector2(60, size.y / 2 + 6), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Pal.CREAM if on or over else Pal.MUTED); var x := size.x - 14.0
		if mark: draw_circle(Vector2(x - 4, size.y / 2), 4.5, Pal.EMBER, true, -1, true); x -= 16.0
		if status != "": draw_string(Kit.sans(lit), Vector2(0, size.y / 2 + 5), status, HORIZONTAL_ALIGNMENT_RIGHT, x, 14, Pal.EMBER if lit else Pal.MUTED)


## The menu on the left: who you are, your cash, and the pages.
class Side extends Control:
	var game: Game; var cash: Label; var rate: Label; var purse: Control; var rows := Kit.col(0); var who := Control.new(); var was := ""; var badge := PrestigePage.Mine.new()
	func setup(g: Game) -> void:
		game = g; mouse_filter = MOUSE_FILTER_STOP; who.mouse_filter = MOUSE_FILTER_IGNORE; add_child(who); add_child(badge); badge.position = Vector2(170, 17); badge.visible = false
		purse = Kit.row(10); purse.position = Vector2(14, 82); add_child(purse); purse.add_child(Kit.Bundle.new(0.8)); var v := Kit.col(-3); purse.add_child(v); cash = Kit.text("0", 28, Pal.CREAM, "serif"); rate = Kit.text("", 14, Pal.EMBER, "bold"); v.add_child(cash); v.add_child(rate)
		rows.position = Vector2(0, 164); add_child(rows); resized.connect(func() -> void: rows.size.x = size.x - 1.0); rows.size.x = 223.0
	func put(g: Game) -> void:
		var raid: Raid = g.feature("raid"); (rows.get_child(1) as Row).say("" if not raid.open() else "Ready" if raid.ready() else "%d%%" % int(raid.share() * 100.0), raid.ready()); (rows.get_child(2) as Row).say("%d" % (g.crew + 1))
		var done: int = (g.feature("goals") as Goals).list().filter(func(x: Dictionary) -> bool: return x.done).size(); (rows.get_child(3) as Row).say("%d done" % done if done > 0 else "", done > 0)
		badge.put(g); var key := "%s %s" % [g.me, badge.visible]; if key == was: return
		was = key; for c in who.get_children(): who.remove_child(c); c.queue_free()
		var m: Dictionary = g.members()[0]; m.i = 0; var h := Kit.row(10); h.position = Vector2(14, 14); who.add_child(h); h.add_child(Kit.Face.new(m, 52)); var v := Kit.col(0); v.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(v); var name_: String = str(g.me.name) if g.me.name != "" else "You"; var room := 90.0 if badge.visible else 138.0; var z := 17; while z > 13 and Kit.sans(true).get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > room: z -= 1
		var l := Kit.text(name_, z, Pal.CREAM, "bold"); l.custom_minimum_size.x = room; l.clip_text = true; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; v.add_child(l); v.add_child(Kit.text(g.role_name(g.me.role), 14, Pal.MUTED))
	func _draw() -> void:
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([Color("1f2b50"), Color("1b2546"), Color("0e1529"), Color("101830")])); draw_rect(Rect2(size.x - 2, 0, 1, size.y), Color(Pal.GOLD, 0.75)); draw_rect(Rect2(size.x - 1, 0, 1, size.y), Pal.INK)
		draw_polygon(PackedVector2Array([Vector2(14, 156), Vector2(size.x / 2, 156), Vector2(size.x / 2, 157), Vector2(14, 157)]), PackedColorArray([Color(Pal.GOLD, 0), Color(Pal.GOLD, 0.8), Color(Pal.GOLD, 0.8), Color(Pal.GOLD, 0)])); draw_polygon(PackedVector2Array([Vector2(size.x / 2, 156), Vector2(size.x - 16, 156), Vector2(size.x - 16, 157), Vector2(size.x / 2, 157)]), PackedColorArray([Color(Pal.GOLD, 0.8), Color(Pal.GOLD, 0), Color(Pal.GOLD, 0), Color(Pal.GOLD, 0.8)]))
