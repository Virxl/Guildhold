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


## Peaks with a sunlit side, a dark side and snow.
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
	col = col.lerp(Color("f7fbff").lerp(shade, 0.30 if -lean > 0.0 else 0.62), snow * 0.85); return col.lerp(haze, pow(clampf((p.y - ridge) / maxf(1.0, foot - ridge), 0, 1), 0.85))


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


## A leafy tree: a trunk and a round crown, bright where the sun meets it.
func tree(at: Vector2, h: float, lit: Color, dark: Color) -> void:
	var w := h * 0.045; quad(at + Vector2(-w * 1.5, 1), at + Vector2(w * 1.5, 1), at + Vector2(w * 0.7, -h * 0.5), at + Vector2(-w * 0.7, -h * 0.5), Color("5b4030"), Color("453028"), Color("453028"), Color("5b4030"))
	for q: Array in [[0.17, 0.44, 0.21, 0.0], [-0.19, 0.46, 0.21, 0.25], [0.12, 0.70, 0.22, 0.30], [-0.03, 0.62, 0.27, 0.45], [-0.12, 0.76, 0.17, 0.85], [-0.22, 0.54, 0.11, 0.9], [0.05, 0.82, 0.11, 1.0]]:
		var o := at + Vector2(q[0], -q[1]) * h; var r: float = q[2] * h; var c0 := dark.lerp(lit, q[3]); var hi := c0.lerp(lit, 0.55); var lo := c0.lerp(dark, 0.6)
		for i in 10:
			var a := i * TAU / 10; var b := (i + 1) * TAU / 10; tri(o, o + Vector2.from_angle(a) * r, o + Vector2.from_angle(b) * r, c0, hi if sin(a) - 0.0 + cos(a) < 0.0 else lo, hi if sin(b) + cos(b) < 0.0 else lo)


## A strip of field that follows the lie of the land.
func field(top: Callable, xa: float, xb: float, d0: float, d1: float, col: Color, slant := 14.0) -> void:
	var n := 10; var e := Color(col, 0.0)
	for i in n:
		var a := lerpf(xa, xb, float(i) / n); var b := lerpf(xa, xb, (i + 1.0) / n); var ca := col if i > 0 else e; var cb := col if i < n - 1 else e
		quad(Vector2(a, top.call(a) + d0), Vector2(b, top.call(b) + d0), Vector2(b + slant, top.call(b) + d1), Vector2(a + slant, top.call(a) + d1), ca, cb, cb, ca)


## A slim cypress.
func cactus(at: Vector2, h: float, lit: Color, dark: Color) -> void:
	var w := h * 0.13; quad(at + Vector2(-w * 0.2, 1), at + Vector2(w * 0.2, 1), at + Vector2(w * 0.2, -h * 0.14), at + Vector2(-w * 0.2, -h * 0.14), dark.darkened(0.4), dark.darkened(0.4), dark.darkened(0.4), dark.darkened(0.4))
	var m := at + Vector2(0, -h * 0.34); var p := [Vector2(0, -h), Vector2(w * 0.62, -h * 0.66), Vector2(w, -h * 0.32), Vector2(w * 0.7, -h * 0.10), Vector2(-w * 0.7, -h * 0.10), Vector2(-w, -h * 0.32), Vector2(-w * 0.62, -h * 0.66)]
	for i in 7: flat(m, at + p[i], at + p[(i + 1) % 7], dark if i < 3 else lit)
