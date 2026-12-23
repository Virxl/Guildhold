class_name RankBadge extends Control
## The badge of a rank: 0 an empty shield, 1 to 8 Bronze, Silver, Gold, Platinum, Diamond, Master, Champion, Legend. Each has more on it than the one before.
## Drawn in a square 100 wide with its middle at 0, 0.

const INK := Color("0b1022")
## Metal lit, metal, metal in shadow, field lit, field in shadow, sign.
const LOOKS := [
	["8b98ba", "6a789c", "4d5a7d", "232d4a", "1c2540", "46557d"],
	["ffc08c", "d0834c", "8a4a26", "8f4f2b", "6b3519", "ffd3a6"],
	["ffffff", "c3cde0", "7a87a6", "6d7da2", "4f5d82", "ffffff"],
	["fff3b0", "f6c044", "b0741c", "b4701c", "875012", "fff0a8"],
	["ffffff", "a9e6e0", "4f9a9e", "2f8890", "1f636f", "f2fffc"],
	["ffffff", "9fdcff", "3f86d0", "2a62c8", "1d4496", "dff5ff"],
	["ffe9a6", "f2b83f", "a5661a", "7c3fc4", "552690", "f6e4ff"],
	["fff0b0", "ffbf3c", "b06a16", "c93340", "8c1c30", "fff0c0"],
	["fffbe0", "ffd34f", "c07a18", "2b3aa8", "1a2270", "ffffff"],
]
var rank := 0


func _init(r := 0, z := 48.0) -> void:
	rank = clampi(r, 0, 8); custom_minimum_size = Vector2(z, z); size = custom_minimum_size; mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER; size_flags_horizontal = SIZE_SHRINK_CENTER


func put(r: int) -> void: if clampi(r, 0, 8) != rank: rank = clampi(r, 0, 8); queue_redraw()
func _draw() -> void: paint(self, rank, size / 2.0, minf(size.x, size.y))


## Draws the badge on anything, z wide and high.
static func paint(on: CanvasItem, r: int, m: Vector2, z: float) -> void: var p := Pen.new(); p.on = on; p.m = m; p.k = z / 100.0; p.badge(clampi(r, 0, 8))


class Pen:
	var on: CanvasItem; var m := Vector2.ZERO; var k := 1.0; var c: Array[Color] = []

	func pts(a: Array, o := Vector2.ZERO, q := 1.0, flip := false) -> PackedVector2Array:
		var v := PackedVector2Array(); for i in range(0, a.size(), 2): v.append(o + Vector2(-a[i] if flip else a[i], a[i + 1]) * q)
		return v
	## A shape with soft edges. Its colour runs from a at the top to b at its foot.
	func shape(v: PackedVector2Array, a: Color, b: Color) -> void:
		var top := INF; var low := -INF; for q in v: top = minf(top, q.y); low = maxf(low, q.y)
		var s := PackedVector2Array(); var cc := PackedColorArray(); for q in v: s.append(m + q * k); cc.append(a.lerp(b, (q.y - top) / maxf(0.01, low - top)))
		on.draw_polygon(s, cc); s.append(s[0]); cc.append(cc[0]); on.draw_polyline_colors(s, cc, 0.7, true)
	func rim(v: PackedVector2Array, w: float, col := RankBadge.INK) -> void:
		var s := PackedVector2Array(); for q in v: s.append(m + q * k)
		s.append(s[0]); s.append(s[1]); on.draw_polyline(s, col, maxf(w * k, 1.0), true)
	func line(a: Array, w: float, col: Color) -> void: on.draw_polyline(_at(pts(a)), col, w * k, true)
	func _at(v: PackedVector2Array) -> PackedVector2Array:
		var s := PackedVector2Array(); for q in v: s.append(m + q * k)
		return s
	func dot(p: Vector2, r: float, col: Color) -> void: on.draw_circle(m + p * k, r * k, col, true, -1.0, true)

	## The right half of a shield from its top point to its foot, about 72 wide and 90 high.
	func half(o: Vector2, q: float, way := 1.0) -> PackedVector2Array:
		var v := PackedVector2Array(); for i in 7: v.append(_curve(Vector2(0, -44), Vector2(13, -35), Vector2(36, -37), i / 6.0))
		for i in 13: v.append(_curve(Vector2(37, -10), Vector2(37, 26), Vector2(0, 46), i / 12.0))
		var s := PackedVector2Array(); for p in v: s.append(o + p * Vector2(q * way, q))
		return s
	func _curve(a: Vector2, b: Vector2, d: Vector2, t: float) -> Vector2: return a.lerp(b, t).lerp(b.lerp(d, t), t)
	func whole(o: Vector2, q: float) -> PackedVector2Array:
		var v := half(o, q); var l := half(o, q, -1.0); for i in range(l.size() - 2, 0, -1): v.append(l[i])
		return v

	func shield(o: Vector2, q: float) -> void:
		rim(whole(o, q), 6.0 * q + 2.0)
		shape(half(o, q, -1.0), c[0], c[1]); shape(half(o, q), c[1], c[2]); shape(half(o, q * 0.80, -1.0), c[2], c[0]); shape(half(o, q * 0.80), c[2].darkened(0.25), c[1])
		shape(half(o, q * 0.74, -1.0), c[3].lightened(0.16), c[3]); shape(half(o, q * 0.74), c[3], c[4])

	## One wing: feathers from a common root, the upper ones longest.
	func wing(o: Vector2, many: int, long: float, up: float, a: Color, b: Color) -> void:
		for way: float in [-1.0, 1.0]:
			for pass_ in 2:
				for i in many:
					var u := float(i) / maxf(1.0, many - 1.0); var ang := lerpf(up, 0.42, u); var l := long * lerpf(1.0, 0.56, u); var w := long * 0.115 + 1.6; var d := Vector2(cos(ang), sin(ang)); var n := Vector2(-d.y, d.x); var s := o + Vector2(0, 5.0 * i)
					var v := PackedVector2Array()
					for q: Vector2 in [Vector2(0, -0.7), Vector2(0.45, -1.15), Vector2(0.82, -1.0), Vector2(1.0, -0.35), Vector2(0.93, 0.5), Vector2(0.6, 1.0), Vector2(0, 0.8)]: var p := s + d * l * q.x + n * w * q.y; v.append(Vector2(p.x * way, p.y))
					if pass_ == 0: rim(v, 4.6)
					else: shape(v, a if way < 0 else a.lerp(b, 0.25), b if way < 0 else b.darkened(0.16)); if k > 0.4: rim(v, 0.9, Color(RankBadge.INK, 0.55))

	func star(o: Vector2, r: float, col: Color) -> void:
		var v := PackedVector2Array(); for i in 10: v.append(o + Vector2.from_angle(-PI / 2 + i * TAU / 10) * (r if i % 2 == 0 else r * 0.46))
		rim(v, 2.6, Color(c[4].darkened(0.45), 0.9)); shape(v, col.lightened(0.3), col)

	## A cut stone.
	func gem(o: Vector2, r: float, col: Color) -> void:
		var v := pts([-0.62, -0.72, 0.62, -0.72, 1.0, -0.18, 0, 1.0, -1.0, -0.18], o, r); rim(v, 3.2); shape(v, col, col.darkened(0.25))
		shape(pts([-0.62, -0.72, -0.3, -0.18, -1.0, -0.18], o, r), col.lightened(0.55), col.lightened(0.4)); shape(pts([-0.62, -0.72, 0.62, -0.72, 0.3, -0.18, -0.3, -0.18], o, r), col.lightened(0.85), col.lightened(0.6)); shape(pts([0.62, -0.72, 1.0, -0.18, 0.3, -0.18], o, r), col.lightened(0.2), col)
		shape(pts([-1.0, -0.18, -0.3, -0.18, 0, 1.0], o, r), col.lightened(0.25), col); shape(pts([-0.3, -0.18, 0.3, -0.18, 0, 1.0], o, r), col.lightened(0.5), col.lightened(0.1)); shape(pts([0.3, -0.18, 1.0, -0.18, 0, 1.0], o, r), col.darkened(0.15), col.darkened(0.35))

	func crown(o: Vector2, r: float, gems := 0) -> void:
		var v := pts([-1.0, 0.55, -1.16, -0.55, -0.55, -0.02, 0, -0.95, 0.55, -0.02, 1.16, -0.55, 1.0, 0.55], o, r); rim(v, 4.2)
		shape(v, Color("fff3b0"), Color("eda92c")); shape(pts([0, -0.95, 0.55, -0.02, 1.16, -0.55, 1.0, 0.55, 0, 0.55], o, r), Color("ffd45c"), Color("c47c1a")); shape(pts([-1.0, 0.55, -1.03, 0.2, 1.03, 0.2, 1.0, 0.55], o, r), Color("fff0a8"), Color("d8911f"))
		for q: Vector2 in [Vector2(-1.16, -0.62), Vector2(0, -1.02), Vector2(1.16, -0.62)]: dot(o + q * r, r * 0.20, Color("fff6c8"))
		if gems > 0: for i in 3: dot(o + Vector2((i - 1) * 0.55, 0.36) * r, r * 0.13, [Color("4fc3ff"), Color("ff5a5a"), Color("4fc3ff")][i])

	func sword(o: Vector2, ang: float, l: float) -> void:
		for way: float in [-1.0, 1.0]:
			var d := Vector2(sin(ang), -cos(ang)); var n := Vector2(-d.y, d.x); var f := func(a: Array) -> PackedVector2Array:
				var v := PackedVector2Array(); for i in range(0, a.size(), 2): var p: Vector2 = o + d * l * a[i] + n * a[i + 1]; v.append(Vector2(p.x * way, p.y))
				return v
			var blade: PackedVector2Array = f.call([-0.5, -3.0, 0.88, -3.0, 1.0, 0.0, 0.88, 3.0, -0.5, 3.0]); rim(blade, 3.6); shape(blade, Color.WHITE, Color("a9b8d6")); shape(f.call([-0.5, 0.2, 0.98, 0.2, 0.88, 3.0, -0.5, 3.0]), Color("b4c1dc"), Color("7f8eb0"))
			var guard: PackedVector2Array = f.call([-0.56, -9.5, -0.44, -9.5, -0.44, 9.5, -0.56, 9.5]); rim(guard, 3.2); shape(guard, Color("ffe28a"), Color("d08a22")); var hilt: PackedVector2Array = f.call([-0.86, -2.2, -0.56, -2.2, -0.56, 2.2, -0.86, 2.2]); rim(hilt, 3.0); shape(hilt, Color("7a4a2c"), Color("5a3018")); var e: PackedVector2Array = f.call([-0.90, 0.0]); dot(e[0], 4.8, RankBadge.INK); dot(e[0], 3.5, Color("ffc94a"))

	func laurel(o: Vector2, r: float, a: Color, b: Color) -> void:
		for way: float in [-1.0, 1.0]:
			for i in 7:
				var t := lerpf(1.34, -0.34, i / 6.0); var p := o + Vector2(cos(t) * r, sin(t) * r); var out := t - 1.05; for side: float in [0.0, 1.0]:
					var g := out + side * 1.0; var d := Vector2(cos(g), sin(g)); var n := Vector2(-d.y, d.x); var v := PackedVector2Array(); for q: Vector2 in [Vector2(0, 0), Vector2(0.45, -0.32), Vector2(1, 0), Vector2(0.45, 0.32)]: var w := p + (d * q.x + n * q.y) * r * 0.27; v.append(Vector2(w.x * way, w.y))
					rim(v, 2.4); shape(v, a, b)

	func rays(o: Vector2, r: float, many: int, col: Color) -> void:
		var v := PackedVector2Array(); for i in many * 2: v.append(o + Vector2.from_angle(-PI / 2 + i * PI / many) * (r * (1.0 if i % 4 == 0 else 0.84) if i % 2 == 0 else r * 0.62))
		rim(v, 3.0); shape(v, col.lightened(0.35), col)

	func badge(r: int) -> void:
		for h: String in RankBadge.LOOKS[r]: c.append(Color(h))
		match r:
			0:
				var o := Vector2(0, 0); shape(whole(o, 0.98), c[1], c[2]); shape(whole(o, 0.84), c[3], c[4]); rim(whole(o, 0.66), 2.4, Color(c[5], 0.75))
			1: shield(Vector2(0, 0), 0.96); chevron(Vector2(0, 2), 1.0)
			2: shield(Vector2(0, 0), 0.98); chevron(Vector2(0, -8), 0.94); chevron(Vector2(0, 10), 0.94)
			3:
				for x: float in [-35.0, 35.0]: dot(Vector2(x, -37), 8.4, RankBadge.INK); dot(Vector2(x, -37), 6.4, c[1]); dot(Vector2(x - 1.6, -39), 2.4, c[0])
				shield(Vector2(0, 0), 0.98); star(Vector2(0, -3), 22.0, c[5])
			4: wing(Vector2(16, -8), 3, 33.0, -0.78, Color("ffffff"), Color("8fcfd0")); shield(Vector2(0, 2), 0.80); star(Vector2(0, -1), 18.0, c[5])
			5: wing(Vector2(14, -6), 4, 37.0, -0.95, Color("ffffff"), Color("7fbdf2")); shield(Vector2(0, 5), 0.76); gem(Vector2(0, 3), 18.0, Color("4fc0ff"))
			6: wing(Vector2(14, -2), 5, 39.0, -1.02, Color("f3e2ff"), Color("a878e8")); shield(Vector2(0, 9), 0.72); crown(Vector2(0, -34), 13.5); gem(Vector2(0, 9), 16.0, Color("c878ff"))
			7: sword(Vector2(0, 6), 0.80, 56.0); wing(Vector2(14, 2), 5, 38.0, -0.72, Color("fff2c0"), Color("eaa030")); shield(Vector2(0, 9), 0.70); crown(Vector2(0, -34), 15.0, 1); star(Vector2(0, 6), 17.0, c[5])
			8: rays(Vector2(0, 0), 50.0, 16, Color("ffb52e")); wing(Vector2(12, 0), 6, 40.0, -1.0, Color("ffffff"), Color("ffe08a")); laurel(Vector2(0, 10), 33.0, Color("fff0a0"), Color("e0a02a")); shield(Vector2(0, 9), 0.66); crown(Vector2(0, -32), 16.5, 1); gem(Vector2(0, 8), 16.5, Color("ff5a4a"))
	func chevron(o: Vector2, q: float) -> void: var v := pts([-20, 6, 0, -9, 20, 6, 20, 16, 0, 1, -20, 16], o, q); rim(v, 2.6, Color(c[4].darkened(0.45), 0.9)); shape(v, c[5].lightened(0.2), c[1])
