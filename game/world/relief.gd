class_name Relief extends MeshInstance2D
## Land built from triangles with a colour at every corner, so a whole mountain range costs one draw.

var v := PackedVector3Array()
var c := PackedColorArray()
var strata := 0.0          # above 0: bands of rock instead of snow


func tri(a: Vector2, b: Vector2, d: Vector2, ca: Color, cb: Color, cd: Color) -> void:
	v.append(Vector3(a.x, a.y, 0)); v.append(Vector3(b.x, b.y, 0)); v.append(Vector3(d.x, d.y, 0)); c.append(ca); c.append(cb); c.append(cd)
func quad(a: Vector2, b: Vector2, d: Vector2, e: Vector2, ca: Color, cb: Color, cd: Color, ce: Color) -> void: tri(a, b, d, ca, cb, cd); tri(a, d, e, ca, cd, ce)
func flat(a: Vector2, b: Vector2, d: Vector2, col: Color) -> void: tri(a, b, d, col, col, col)


func done() -> Relief:
	var m := ArrayMesh.new(); var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_COLOR] = c
	if v.size() > 0: m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh = m; return self


## Rolling land from x0 to x1. top(x) gives the skyline.
func land(top: Callable, x0: float, x1: float, foot: float, high: Color, low: Color, rim := Color(0, 0, 0, 0), step := 6.0) -> void:
	var x := x0
	while x < x1:
		var a := Vector2(x, top.call(x)); var b := Vector2(x + step, top.call(x + step)); quad(a, b, Vector2(b.x, foot), Vector2(a.x, foot), high, high, low, low)
		if rim.a > 0:
			var up := clampf(0.55 + (a.y - b.y) / step * 1.3, 0.0, 1.0); var r := Color(rim, rim.a * up); var z := Color(rim, 0.0); quad(a, b, b + Vector2(0, 5), a + Vector2(0, 5), r, r, z, z)
		x += step


## Peaks with a moonlit side, a dark side and snow.
func peaks(top: Callable, x0: float, x1: float, foot: float, light: Color, shade: Color, haze: Color, snow_above: float, noise: FastNoiseLite, step := 7.0) -> void:
	var x := x0
	while x < x1:
		var a := Vector2(x, top.call(x)); var b := Vector2(x + step, top.call(x + step)); var rows := 7; var pa := a; var pb := b
		var ca := haze; var cb := haze
		for i in rows + 1:
			var u := float(i) / rows; var qa := Vector2(a.x, lerpf(a.y, foot, u)); var qb := Vector2(b.x, lerpf(b.y, foot, u))
			var na := _face(qa, top, foot, light, shade, haze, snow_above, noise); var nb := _face(qb, top, foot, light, shade, haze, snow_above, noise)
			if i > 0: quad(pa, pb, qb, qa, ca, cb, nb, na)
			pa = qa; pb = qb; ca = na; cb = nb
		x += step


func _face(p: Vector2, top: Callable, foot: float, light: Color, shade: Color, haze: Color, snow_above: float, n: FastNoiseLite) -> Color:
	var ridge: float = top.call(p.x); var lean: float = (top.call(p.x + 9.0) - top.call(p.x - 9.0)) / 18.0 + n.get_noise_2d(p.x * 3.1, p.y * 2.0) * 1.5
	var col := shade.lerp(light, smoothstep(-0.55, 0.75, -lean)); var snow := smoothstep(26.0, -26.0, p.y - snow_above + n.get_noise_2d(p.x * 5.0, p.y * 5.0) * 60.0)
	if strata > 0.0: col = col.darkened(strata * (0.5 + 0.5 * sin((p.y + n.get_noise_1d(p.x * 0.8) * 16.0) * 0.42)) * smoothstep(0.0, 10.0, p.y - ridge)).lightened(0.16 * smoothstep(7.0, 0.0, p.y - ridge)); snow = 0.0
	col = col.lerp(Color("f6d3c0").lerp(shade, 0.30 if -lean > 0.0 else 0.62), snow * 0.85); return col.lerp(haze, pow(clampf((p.y - ridge) / maxf(1.0, foot - ridge), 0, 1), 0.85))


## A round shrub: three soft lumps.
func shrub(at: Vector2, r: float, col: Color) -> void:
	for q: Array in [[-0.8, 0.0, 0.75, -0.10], [0.8, 0.0, 0.70, -0.18], [0.0, -0.45, 1.0, 0.0], [-0.3, -0.75, 0.5, 0.08]]:
		var o := at + Vector2(q[0], q[1]) * r; var w: Color = col.lightened(q[3]) if q[3] > 0 else col.darkened(-q[3])
		for i in 12: flat(o, o + Vector2.from_angle(i * TAU / 12) * r * q[2], o + Vector2.from_angle((i + 1) * TAU / 12) * r * q[2], w)


## A conifer in four tiers, lit from the left.
func pine(at: Vector2, h: float, lit: Color, dark: Color) -> void:
	var w := h * 0.23; flat(at + Vector2(-h * 0.025, 0), at + Vector2(h * 0.025, 0), at + Vector2(0, -h * 0.4), dark.darkened(0.3))
	for i in 4:
		var u := i / 4.0; var y0 := -h * (0.10 + u * 0.70); var ww := w * (1.0 - u * 0.74); var tip := at + Vector2(0, y0 - h * (0.40 - 0.05 * i)); var mid := at + Vector2(0, y0 + h * 0.02)
		flat(at + Vector2(-ww, y0 + h * 0.035), mid, tip, lit); flat(mid, at + Vector2(ww, y0 + h * 0.035), tip, dark)


## A tall cactus with two arms.
func cactus(at: Vector2, h: float, lit: Color, dark: Color) -> void:
	var w := h * 0.075
	for q: Array in [[0.0, 0.0, 1.0, 1.0], [-0.24, 0.42, 0.74, 0.8], [0.25, 0.32, 0.66, 0.8]]:
		var x: float = at.x + q[0] * h; var a: float = at.y - q[1] * h; var b: float = at.y - q[2] * h; var r: float = w * q[3]
		if q[0] != 0.0: quad(Vector2(at.x, a - w * 0.7), Vector2(x, a - w * 0.7), Vector2(x, a + w * 0.7), Vector2(at.x, a + w * 0.7), dark, dark, dark, dark)
		quad(Vector2(x - r, b), Vector2(x, b), Vector2(x, a), Vector2(x - r, a), lit, lit, lit, lit); quad(Vector2(x, b), Vector2(x + r, b), Vector2(x + r, a), Vector2(x, a), dark, dark, dark, dark)
		for i in 6: flat(Vector2(x, b), Vector2(x, b) + Vector2.from_angle(PI + i * PI / 6) * r, Vector2(x, b) + Vector2.from_angle(PI + (i + 1) * PI / 6) * r, lit if i < 3 else dark)
