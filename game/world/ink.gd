class_name Ink
## Collects everything a still thing draws into one list of triangles with a colour at every corner, so that a whole building is one draw instead of some hundreds.
## Lines and round shapes get a thin soft edge. Art uses it: see begin() and lay() there.

const SOFT := 0.55                       # how wide a soft edge is, in the units of the drawing
var v := PackedVector2Array()
var c := PackedColorArray()
var at := Transform2D.IDENTITY
var turned := false


func _corners(p: PackedVector2Array) -> void: v.append_array(at * p if turned else p)
func turn(m: Transform2D) -> void: at = m; turned = m != Transform2D.IDENTITY
func rect(x: float, y: float, w: float, h: float, a: Color, b: Color) -> void:
	var p := Vector2(x, y); var q := Vector2(x + w, y); var r := Vector2(x + w, y + h); var s := Vector2(x, y + h)
	_corners(PackedVector2Array([p, q, r, p, r, s])); c.append_array(PackedColorArray([a, a, b, a, b, b]))
func poly(p: PackedVector2Array, col: Color) -> void:
	var t := PackedVector2Array(); var n := p.size()
	if n == 3: t = p
	else: for i in Geometry2D.triangulate_polygon(p): t.append(p[i])
	_corners(t); var k := c.size(); c.resize(k + t.size()); for i in range(k, c.size()): c[i] = col
func shades(p: PackedVector2Array, cols: PackedColorArray) -> void:
	if cols.size() == 1: poly(p, cols[0]); return
	var t := PackedVector2Array(); for i in Geometry2D.triangulate_polygon(p): t.append(p[i]); c.append(cols[i])
	_corners(t)


## A line of width w through these points, with soft sides.
func path(p: PackedVector2Array, col: Color, w: float, soft := true) -> void:
	var n := p.size(); if n < 2: return
	var closed := n > 3 and p[0].is_equal_approx(p[-1]); var out := PackedVector2Array(); var last := Vector2.ZERO
	for i in n:        # which way is sideways at each point
		var a := (p[i] - p[i - 1]).normalized() if i > 0 else Vector2.ZERO; var b := (p[i + 1] - p[i]).normalized() if i < n - 1 else Vector2.ZERO
		if closed and i == 0: a = (p[0] - p[-2]).normalized()
		if closed and i == n - 1: b = (p[1] - p[0]).normalized()
		var m := a + b; if m.length_squared() < 0.0001: m = a if a != Vector2.ZERO else last
		m = m.normalized(); last = m; var side := m.orthogonal(); var on := a if a != Vector2.ZERO else b; out.append(side / clampf(absf(m.dot(on)), 0.5, 1.0))
	var h := w * 0.5; var z := Color(col, 0.0); var t := PackedVector2Array(); var k := PackedColorArray()
	for i in n - 1:
		var a := p[i]; var b := p[i + 1]; var u := out[i]; var q := out[i + 1]
		if not soft: t.append_array([a - u * h, a + u * h, b + q * h, a - u * h, b + q * h, b - q * h]); k.append_array([col, col, col, col, col, col]); continue
		if w <= 1.3:        # a thin one is only soft
			var g := h + SOFT * 0.75
			for s: float in [-g, g]: t.append_array([a, b, b + q * s, a, b + q * s, a + u * s]); k.append_array([col, col, z, col, z, z])
		else:
			var e := h - SOFT * 0.3; var g := h + SOFT * 0.7; t.append_array([a - u * e, a + u * e, b + q * e, a - u * e, b + q * e, b - q * e]); k.append_array([col, col, col, col, col, col])
			for s: float in [-1.0, 1.0]: t.append_array([a + u * e * s, b + q * e * s, b + q * g * s, a + u * e * s, b + q * g * s, a + u * g * s]); k.append_array([col, col, z, col, z, z])
	_corners(t); c.append_array(k)


func disc(o: Vector2, r: float, col: Color, soft := true) -> void:
	var n := clampi(int(7.0 + r * 1.6), 8, 30); var t := PackedVector2Array(); var k := PackedColorArray(); var z := Color(col, 0.0); var e := maxf(r - SOFT * 0.3, r * 0.6) if soft else r; var g := r + SOFT * 0.7; var a := Vector2.RIGHT
	for i in n:
		var b := Vector2.from_angle((i + 1) * TAU / n); t.append_array([o, o + a * e, o + b * e]); k.append_array([col, col, col])
		if soft: t.append_array([o + a * e, o + b * e, o + b * g, o + a * e, o + b * g, o + a * g]); k.append_array([col, col, z, col, z, z])
		a = b
	_corners(t); c.append_array(k)


func lay(on: CanvasItem) -> void:
	if v.size() > 0: RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), PackedInt32Array(), v, c)
	v = PackedVector2Array(); c = PackedColorArray()
