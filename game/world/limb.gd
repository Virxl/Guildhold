class_name Limb extends Art
## One part of a monster: a body, a head, an arm. It is drawn once, in the measures of the whole monster, and after that only turned round its joint.
## Light always falls from the upper left: every shape has a lit edge, a dark edge and a thin outline.

const INK := Color("17121d")

var make: Callable
var joint := Vector2.ZERO
var flows := false         # a tail or a neck, drawn again as it moves
var t := 0.0


func _draw() -> void: home = Transform2D(0.0, -joint); draw_set_transform_matrix(home); make.call(self)


static func pts(a: Array) -> PackedVector2Array:
	var v := PackedVector2Array(); for i in range(0, a.size(), 2): v.append(Vector2(a[i], a[i + 1]))
	return v


## A round shape through these points.
static func curve(a: Array, n := 6) -> PackedVector2Array:
	var p := pts(a); var v := PackedVector2Array(); var c := p.size()
	for i in c: for j in n: v.append(p[i].cubic_interpolate(p[(i + 1) % c], p[(i - 1 + c) % c], p[(i + 2) % c], float(j) / n))
	return v
static func _moved(v: PackedVector2Array, by: Vector2) -> PackedVector2Array: return Transform2D(0.0, by) * v


func fill(v: PackedVector2Array, c: Color) -> void: if v.size() > 2 and not Geometry2D.triangulate_polygon(v).is_empty(): draw_colored_polygon(v, c)
func rim(v: PackedVector2Array, c := INK, w := 1.45) -> void: var o := v.duplicate(); o.append(v[0]); draw_polyline(o, c, w, true)


## A solid thing: its colour, a dark side low on the right, a lit side high on the left, and an outline.
func solid(v: PackedVector2Array, c: Color, deep := 3.0, light := 0.20, edge := true) -> void:
	fill(v, c)
	for q in Geometry2D.clip_polygons(v, _moved(v, Vector2(-deep * 0.9, -deep * 1.1))): if not Geometry2D.is_polygon_clockwise(q): fill(q, c.darkened(0.30).lerp(Color("2a2348"), 0.12))
	for q in Geometry2D.clip_polygons(v, _moved(v, Vector2(deep * 0.45, deep * 0.6))): if not Geometry2D.is_polygon_clockwise(q): fill(q, c.lightened(light).lerp(Color("ffe9b8"), 0.10))
	if edge: rim(v)
func soft(a: Array, c: Color, deep := 3.0, light := 0.20, edge := true) -> void: solid(curve(a), c, deep, light, edge)
func hard(a: Array, c: Color, deep := 1.6, light := 0.22, edge := true) -> void: solid(pts(a), c, deep, light, edge)
func ball(x: float, y: float, r: float, c: Color, deep := 2.0) -> void:
	var v := PackedVector2Array(); for i in 24: v.append(Vector2(x, y) + Vector2.from_angle(i * TAU / 24.0) * r)
	solid(v, c, deep)


## Points and widths along a bent line, x, y, r, x, y, r and so on: Vector3(x, y, r) for every step.
static func along(a: Array, n := 7) -> Array[Vector3]:
	var p: Array[Vector3] = []; for i in range(0, a.size(), 3): p.append(Vector3(a[i], a[i + 1], a[i + 2]))
	var o: Array[Vector3] = []; var c := p.size()
	for i in c - 1:
		var q0 := p[maxi(0, i - 1)]; var q3 := p[mini(c - 1, i + 2)]
		for j in n: o.append(p[i].cubic_interpolate(p[i + 1], q0, q3, float(j) / n))
	o.append(p[-1]); return o


## An arm, a leg, a neck, a tail. belly paints the inner side: 1 is the right side seen along the line, -1 the left.
func tube(a: Array, c: Color, belly := Color(0, 0, 0, 0), side := 1.0, n := 7) -> void: ribbon(along(a, n), c, belly, side)
func ribbon(p: Array[Vector3], c: Color, belly := Color(0, 0, 0, 0), side := 1.0) -> void:
	var v := PackedVector2Array(); var col := PackedColorArray(); var ix := PackedInt32Array(); var one := PackedVector2Array(); var two := PackedVector2Array(); var lit := c.lightened(0.20).lerp(Color("ffe9b8"), 0.10); var dark := c.darkened(0.30).lerp(Color("2a2348"), 0.12); var sun := Vector2(-0.55, -0.83)
	for i in p.size():
		var at := Vector2(p[i].x, p[i].y); var b := p[mini(i + 1, p.size() - 1)]; var q := p[maxi(i - 1, 0)]; var way := Vector2(b.x - q.x, b.y - q.y).normalized(); var nrm := Vector2(-way.y, way.x); var r := maxf(0.05, p[i].z); var s := nrm.dot(sun)
		var hi := c.lerp(lit if s > 0.0 else dark, absf(s)); var lo := c.lerp(dark if s > 0.0 else lit, absf(s)); var mid := c
		if belly.a > 0.0 and side > 0.0: hi = belly.lerp(belly.darkened(0.25), absf(s))
		elif belly.a > 0.0: lo = belly.lerp(belly.darkened(0.25), absf(s))
		for u: Array in [[1.0, hi], [0.42, hi], [0.42, mid], [-0.36, mid], [-0.36, lo], [-1.0, lo]]: v.append(at + nrm * r * u[0]); col.append(u[1])
		one.append(at + nrm * r); two.append(at - nrm * r)
		if i > 0: for k: int in [0, 2, 4]: var a0 := (i - 1) * 6 + k; var b0 := i * 6 + k; ix.append_array([a0, a0 + 1, b0, a0 + 1, b0 + 1, b0])
	for e: int in [0, p.size() - 1]: if p[e].z > 1.0: draw_circle(Vector2(p[e].x, p[e].y), p[e].z, c)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), ix, v, col); draw_polyline(one, INK, 1.45, true); draw_polyline(two, INK, 1.45, true)


## A spike, horn, claw or tooth: from here to there, so wide at its root, bent a little.
func spike(x0: float, y0: float, x1: float, y1: float, w: float, c: Color, bend := 0.0) -> void:
	var a := Vector2(x0, y0); var b := Vector2(x1, y1); var n := (b - a).normalized().orthogonal(); var m := (a + b) / 2.0 + n * bend; var v := PackedVector2Array([a + n * w]); for i in 5: v.append((a + n * w).bezier_interpolate(m + n * w * 0.7, m + n * w * 0.7, b, (i + 1) / 5.0))
	for i in 5: v.append(b.bezier_interpolate(m - n * w * 0.7, m - n * w * 0.7, a - n * w, (i + 1) / 5.0))
	solid(v, c, w * 0.8, 0.18)


func eye(x: float, y: float, r: float, c: Color, brow := 0.5) -> void:
	var v := PackedVector2Array(); for i in 16: var q := Vector2.from_angle(i * TAU / 16.0) * r; q.y = maxf(q.y, -r * 0.45 + q.x * brow * -0.5); v.append(Vector2(x, y) + q)
	fill(v, INK); var w := PackedVector2Array(); for q in v: w.append(Vector2(x, y) + (q - Vector2(x, y)) * 0.78)
	fill(w, c); draw_circle(Vector2(x - r * 0.22, y + r * 0.12), r * 0.26, INK)


func scratch(a: Array, c: Color, w := 0.8) -> void: draw_polyline(pts(a), c, w, true)
