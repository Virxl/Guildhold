class_name ThumbScene extends Node2D
## One card picture, large: an afternoon sky, hills, the ground, and the subject in the middle. The picture is 100 high.

const GROUND := 86.0           # where the land begins
const FOOT := 91.5             # where the subject stands
const TOP := 8.0
## Sky above, sky at the horizon, the light behind the subject, hills far and near, ground.
const LOOKS := {
	early = ["2f7fc4", "bfe6f2", "fff3c4", "6fae9a", "4f9a52", "5f9a45"],
	mid = ["2a5fae", "a9cdf0", "ffe9c0", "6489b8", "3f7f6a", "4c8450"],
	late = ["2b2f7e", "a583d8", "ffcfae", "5b56a6", "39427f", "43567a"],
	clicks = ["8a5312", "f7cf6a", "fff6c8", "c98f3e", "94602a", "7c5428"],
	raid = ["5a1c33", "e0705a", "ffc99a", "96404c", "652a3d", "5a3440"],
	perks = ["0f4350", "5fc0b0", "e6f7c4", "2f7f80", "1f5a62", "2c5a50"],
	hall = ["3a2a78", "c48ad0", "ffdca4", "6a55a8", "473c86", "4a4a7c"],
}
var z := Vector2(179, 100)
var shut := false
var c: Array[Color] = []
var seed_ := 1.0


static func group(kind_: String) -> String:
	var kind := kind_.get_slice("@", 0)
	if kind.begins_with("s") and kind.substr(1).is_valid_int(): return "early"
	if kind in ["guns", "tools", "horses"]: return "raid"
	if kind.begins_with("h_"): return "hall"
	return "perks" if kind in ThumbArt.PERKS else "clicks"


## The colours of a kind. The businesses go from a clear day to a violet evening.
static func colours(kind: String, dim: bool) -> Array[Color]:
	var g := group(kind); var out: Array[Color] = []
	for i in 6:
		var a := Color(LOOKS[g][i])
		if g == "early": var u := float(kind.get_slice("@", 0).substr(1)) / 19.0 * 2.0; a = Color(LOOKS.early[i]).lerp(Color(LOOKS.mid[i]), minf(u, 1.0)).lerp(Color(LOOKS.late[i]), maxf(u - 1.0, 0.0))
		if dim: var y := a.get_luminance(); a = Color(y, y, y).lerp(a, 0.42) * [0.36, 0.54, 0.62, 0.38, 0.27, 0.25][i]; a.a = 1.0
		out.append(a)
	return out
static func plain(kind: String, dim: bool) -> Color: var a := colours(kind, dim); return a[0].lerp(a[1], 0.5)


func make(kind: String, px: Vector2, dim: bool) -> ThumbScene:
	var u := px.y / 100.0; scale = Vector2(u, u); z = px / u; shut = dim; c = colours(kind, dim); seed_ = 1.0 + float(absi(kind.get_slice("@", 0).hash()) % 97)
	var art := ThumbArt.new().build(kind); var f := art.frame; var k := minf((z.x - 2.0 * minf(9.0, z.x * 0.055)) / f.size.x, (FOOT - TOP) / f.size.y);
	var tall := f.size.y * k; var foot := minf(FOOT, FOOT - ((FOOT - TOP) - tall) * 0.10); var at := Vector2(z.x / 2.0 - (f.position.x + f.size.x / 2.0) * k, foot - f.end.y * k); var mid := Vector2(z.x / 2.0, foot - tall * 0.55)
	var sky := Sprite2D.new(); sky.texture = soft(); sky.position = mid; sky.scale = Vector2(maxf(1.25, z.x / 120.0), 1.0) * 62.0 / 64.0; sky.modulate = Color(c[2], 0.72 if not dim else 0.55); add_child(sky)
	var land := Land.new(); land.s = self; add_child(land)
	var sh := Sprite2D.new(); sh.texture = Pal.glow_tex(); sh.position = Vector2(z.x / 2.0, foot); sh.scale = Vector2(f.size.x * k * 1.35, 15.0) / 92.0; sh.modulate = Color(0.06, 0.02, 0.03, 0.85); add_child(sh)
	for q: Array in art.behind:
		var smoke: Sprite2D = q[0]
		if dim: smoke.free()
		else: smoke.position = at + smoke.position * k; smoke.scale *= k; add_child(smoke)
	var g := CanvasGroup.new(); g.fit_margin = 6.0; g.clear_margin = 6.0; var m := ShaderMaterial.new(); m.shader = preload("res://shaders/thumb_thing.gdshader"); m.set_shader_parameter("unit", u); m.set_shader_parameter("locked", float(dim)); m.set_shader_parameter("light", Color("fff4d0") if not dim else c[1].lightened(0.5)); g.material = m
	add_child(g); art.position = at; art.scale = Vector2(k, k); g.add_child(art)
	if not dim: for q: Array in art.lights: _glow(self, at + q[0] * k, q[1] * k, q[2], q[3])
	var front := Front.new(); front.s = self; add_child(front); return self


func _glow(on: Node, at: Vector2, r: float, col: Color, s: float) -> void: on.add_child(Pal.glow(at, r, col, s))
static var _soft: GradientTexture2D
## The sky behind the subject: a wide light without a bright middle.
static func soft() -> GradientTexture2D:
	if _soft == null:
		var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0]); g.colors = PackedColorArray([Color(1, 1, 1, 0.80), Color(1, 1, 1, 0.66), Color(1, 1, 1, 0.34), Color(1, 1, 1, 0.09), Color(1, 1, 1, 0)])
		_soft = GradientTexture2D.new(); _soft.gradient = g; _soft.fill = GradientTexture2D.FILL_RADIAL; _soft.fill_from = Vector2(0.5, 0.5); _soft.fill_to = Vector2(1.0, 0.5); _soft.width = 128; _soft.height = 128
	return _soft
func _draw() -> void:
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(z.x, 0), Vector2(z.x, 52), Vector2(0, 52)]), PackedColorArray([c[0], c[0], c[0].lerp(c[1], 0.62), c[0].lerp(c[1], 0.62)]))
	draw_polygon(PackedVector2Array([Vector2(0, 52), Vector2(z.x, 52), Vector2(z.x, 90), Vector2(0, 90)]), PackedColorArray([c[0].lerp(c[1], 0.62), c[0].lerp(c[1], 0.62), c[1], c[1]]))


## Hills and the ground, in front of the light.
class Land extends Node2D:
	var s: ThumbScene
	func _hills(y: float, h: float, step: float, flat: bool, q: float, col: Color, low: Color) -> void:
		var v := PackedVector2Array(); var x := -step * Pal.hash1(q); var i := 0
		while x < s.z.x + step:
			var a := y - h * (0.45 + 0.55 * Pal.hash1(q + i * 3.7)); var w := step * (0.7 + 0.6 * Pal.hash1(q + i * 5.3))
			if flat: v.append_array([Vector2(x, y - h * 0.18), Vector2(x + w * 0.14, a), Vector2(x + w * 0.62, a - 0.6), Vector2(x + w * 0.80, y - h * 0.18)])
			else: for n in 6: v.append(Vector2(x + w * n / 6.0, y - (y - a) * (0.35 + 0.65 * pow(sin(n / 6.0 * PI), 1.3))))
			x += w; i += 1
		for n in v.size() - 1: draw_polygon(PackedVector2Array([v[n], v[n + 1], Vector2(v[n + 1].x, 90), Vector2(v[n].x, 90)]), PackedColorArray([col, col, low, low]))
	func _draw() -> void:
		var c := s.c; var z := s.z; var g := ThumbScene.GROUND; var haze := c[3].lerp(c[1], 0.45)
		_hills(g, 40.0, 44.0, false, s.seed_, c[3].lerp(c[1], 0.12), haze); _hills(g + 1.0, 17.0, 36.0, false, s.seed_ * 1.7, c[4], c[4].lerp(c[3], 0.4))
		draw_polygon(PackedVector2Array([Vector2(0, g), Vector2(z.x, g), Vector2(z.x, 100), Vector2(0, 100)]), PackedColorArray([c[5].lightened(0.12), c[5].lightened(0.12), c[5].darkened(0.5), c[5].darkened(0.5)])); draw_rect(Rect2(0, g, z.x, 0.9), Color(c[2], 0.35))
		for i in 9: var x := z.x * Pal.hash1(i * 2.9 + s.seed_); var y := g + 3.0 + 8.0 * Pal.hash1(i * 7.7); draw_rect(Rect2(x, y, 4.0 + 7.0 * Pal.hash1(i * 1.3), 0.8), Color(c[5].darkened(0.4), 0.6))


## A few blades of grass before it, and a darker rim.
class Front extends Node2D:
	var s: ThumbScene
	func _draw() -> void:
		var z := s.z; var col := s.c[5].darkened(0.62)
		for i in int(z.x / 13.0):
			var x := z.x * Pal.hash1(i * 4.1 + s.seed_ * 0.7); if absf(x / z.x - 0.5) < 0.30: continue
			for n in 3: draw_colored_polygon(PackedVector2Array([Vector2(x + n * 1.7 - 0.7, 100), Vector2(x + n * 1.7 + 0.7, 100), Vector2(x + (n - 1) * 3.2 + 1.7, 95.5 - 3.5 * Pal.hash1(i + n * 2.3))]), col)
		var e := Color(0.05, 0.02, 0.03, 0.24); var n := Color(e, 0.0)
		for q: Array in [[Vector2(0, 0), Vector2(0, 100), Vector2(16, 100), Vector2(16, 0)], [Vector2(z.x, 0), Vector2(z.x, 100), Vector2(z.x - 16, 100), Vector2(z.x - 16, 0)], [Vector2(0, 0), Vector2(z.x, 0), Vector2(z.x, 16), Vector2(0, 16)]]: draw_polygon(PackedVector2Array(q), PackedColorArray([e, e, n, n]))
