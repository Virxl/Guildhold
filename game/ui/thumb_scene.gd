class_name ThumbScene extends Node2D
## One card picture, large: an afternoon sky, hills, the ground, and the subject in the middle. The picture is 100 high.

const GROUND := 86.0           # where the land begins
const FOOT := 91.5             # where the subject stands
const TOP := 8.0
## Sky above, sky at the horizon, the light behind the subject, hills far and near, ground.
const LOOKS := {
	clicks = ["8a5312", "f7cf6a", "fff6c8", "c98f3e", "94602a", "7c5428"],
	raid = ["5a1c33", "e0705a", "ffc99a", "96404c", "652a3d", "5a3440"],
	perks = ["0f4350", "5fc0b0", "e6f7c4", "2f7f80", "1f5a62", "2c5a50"],
	hall = ["3a2a78", "c48ad0", "ffdca4", "6a55a8", "473c86", "4a4a7c"],
}
## Where each business stands, in the order they open: the colours as above, and what the land is like.
const PLACES := [
	[["b8692c", "ffdf9c", "fff4cf", "d0a060", "9a7040", "b08a4a"], "hills"], [["3f97d6", "d8f0e4", "fff6c8", "8fb86a", "c2a040", "d6b044"], "field"], [["cf6f52", "ffd9a4", "fff0cc", "b57a5c", "8a5444", "a98a66"], "town"], [["7596d8", "ffd2bc", "fff0d8", "a58aa6", "6d7a72", "94855c"], "town"], [["6f98b8", "e2e2d2", "fff6e0", "aaa496", "857d70", "a69b8a"], "cliff"],
	[["2f8cd0", "cdeff0", "fff8d0", "5fae84", "3f8a48", "62a844"], "trees"], [["43243a", "e8804a", "ffcf90", "74444a", "4a3038", "5c4640"], "town"], [["242a62", "62b8ae", "d8ffe0", "3f6a86", "28465a", "3c6256"], "trees"], [["22306c", "dc9468", "ffdca0", "4c4c80", "343a68", "4c5c4e"], "hills"], [["2583c6", "ffe8b4", "fff4d0", "c88e66", "a46c4a", "c4a272"], "town"],
	[["281c62", "b070d0", "ffd0f0", "58409a", "3a2c74", "48427a"], "peaks"], [["58a8cc", "dcf6ee", "fffbe0", "7cb4bc", "4f98aa", "3a86a4"], "water"], [["1f6cb4", "b4e4f0", "fff2cc", "5a9cc4", "357ab0", "2868a0"], "water"], [["541a46", "e87288", "ffd8b0", "8a3c60", "5a2648", "70444e"], "town"], [["171e4a", "6468d4", "c8d8ff", "3c3c84", "26265a", "444470"], "cliff"],
	[["b87c3c", "ffe6b8", "fff6dc", "cc9c68", "a8794a", "d2ac70"], "cliff"], [["5c2e14", "f0a844", "ffe8a8", "a06630", "6a421c", "8c6430"], "peaks"], [["34599e", "d8e4f6", "fff6e0", "8aa0cc", "627aa4", "a2a6b4"], "town"], [["32246a", "f0b868", "fff0c0", "765490", "4c3a78", "82725c"], "hills"], [["2f68b8", "f4fbff", "fffbe8", "a4c0e0", "7896ba", "c0ccd8"], "peaks"],
]
var z := Vector2(179, 100)
var land := "hills"
var shut := false
var c: Array[Color] = []
var seed_ := 1.0


static func group(kind_: String) -> String:
	var kind := kind_.get_slice("@", 0)
	if kind.begins_with("s") and kind.substr(1).is_valid_int(): return "early"
	if kind in ["guns", "tools", "horses"]: return "raid"
	if kind.begins_with("h_"): return "hall"
	return "perks" if kind in ThumbArt.PERKS else "clicks"


static func place(kind: String) -> int: return clampi(int(kind.get_slice("@", 0).substr(1)), 0, PLACES.size() - 1) if group(kind) == "early" else -1


## The colours of a kind. Every business has its own.
static func colours(kind: String, dim: bool) -> Array[Color]:
	var g := group(kind); var out: Array[Color] = []
	for i in 6:
		var a := Color(LOOKS[g][i] if g != "early" else PLACES[place(kind)][0][i])
		if dim: var y := a.get_luminance(); a = Color(y, y, y).lerp(a, 0.42) * [0.36, 0.54, 0.62, 0.38, 0.27, 0.25][i]; a.a = 1.0
		out.append(a)
	return out
static func plain(kind: String, dim: bool) -> Color: var a := colours(kind, dim); return a[0].lerp(a[1], 0.5)


func make(kind: String, px: Vector2, dim: bool) -> ThumbScene:
	var u := px.y / 100.0; scale = Vector2(u, u); z = px / u; shut = dim; c = colours(kind, dim); land = PLACES[place(kind)][1] if group(kind) == "early" else "hills"; seed_ = 1.0 + float(absi(kind.get_slice("@", 0).hash()) % 97)
	var art := ThumbArt.new().build(kind); var f := art.frame; var k := minf((z.x - 2.0 * minf(9.0, z.x * 0.055)) / f.size.x, (FOOT - TOP) / f.size.y);
	var tall := f.size.y * k; var foot := minf(FOOT, FOOT - ((FOOT - TOP) - tall) * 0.10); var at := Vector2(z.x / 2.0 - (f.position.x + f.size.x / 2.0) * k, foot - f.end.y * k); var mid := Vector2(z.x / 2.0, foot - tall * 0.55)
	var sky := Sprite2D.new(); sky.texture = soft(); sky.position = mid; sky.scale = Vector2(maxf(1.25, z.x / 120.0), 1.0) * 62.0 / 64.0; sky.modulate = Color(c[2], 0.72 if not dim else 0.55); add_child(sky)
	var ground := Land.new(); ground.s = self; add_child(ground)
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
	## Mountains with snow on them.
	func _peaks(y: float, h: float, step: float, q: float, col: Color, low: Color) -> void:
		var x := -step * Pal.hash1(q); var i := 0
		while x < s.z.x + step:
			var a := h * (0.55 + 0.45 * Pal.hash1(q + i * 3.7)); var w := step * (0.9 + 0.5 * Pal.hash1(q + i * 5.3)); var top := Vector2(x + w * 0.5, y - a); draw_polygon(PackedVector2Array([Vector2(x - w * 0.25, y), top, Vector2(x + w * 1.25, y)]), PackedColorArray([low, col, low])); draw_colored_polygon(PackedVector2Array([top, Vector2(top.x + w * 0.75, y), Vector2(top.x + w * 0.16, y)]), Color(0, 0, 0.08, 0.14))
			var n := a * 0.26; var e := w * 0.75 * 0.26; draw_colored_polygon(PackedVector2Array([top, top + Vector2(e, n), top + Vector2(e * 0.35, n * 0.72), top + Vector2(-e * 0.1, n * 1.1), top + Vector2(-e * 0.5, n * 0.75), top + Vector2(-e, n)]), col.lerp(Color.WHITE, 0.55)); x += w * 0.8; i += 1
	## Houses of a town, only their shapes, with a few lit windows.
	func _roofs(y: float, q: float, col: Color, low: Color) -> void:
		var x := -10.0 * Pal.hash1(q); var i := 0
		while x < s.z.x:
			var w := 15.0 + 13.0 * Pal.hash1(q + i * 5.3); var h := 15.0 + 20.0 * Pal.hash1(q + i * 3.7); var r := 7.0 + 6.0 * Pal.hash1(q + i * 2.1); draw_polygon(PackedVector2Array([Vector2(x, y), Vector2(x, y - h), Vector2(x + w * 0.5, y - h - r), Vector2(x + w, y - h), Vector2(x + w, y)]), PackedColorArray([low, col, col, col, low])); draw_line(Vector2(x - 1.5, y - h + 1.0), Vector2(x + w * 0.5, y - h - r), col.darkened(0.22), 1.6, true)
			for n in 2: draw_rect(Rect2(x + w * (0.22 + 0.36 * n), y - h + 4.0, 2.6, 3.8), Color(s.c[2], 0.75 if Pal.hash1(q + i * 7.1 + n) > 0.4 else 0.12))
			x += w + 1.0; i += 1
	func _pines(y: float, q: float, col: Color, low: Color) -> void:
		for i in int(s.z.x / 8.0) + 2:
			var x := i * 8.0 + 6.0 * Pal.hash1(q + i * 5.3); var h := 20.0 + 18.0 * Pal.hash1(q + i * 3.7); var a := col.lerp(low, Pal.hash1(q + i * 1.9)); for n in 3: var t := y - h + n * h * 0.24; var w := (3.6 + n * 2.0) * h / 28.0; draw_colored_polygon(PackedVector2Array([Vector2(x, t), Vector2(x + w, t + h * 0.42), Vector2(x - w, t + h * 0.42)]), a.darkened(0.05 * n))
	## Light on the water.
	func _shine(a: float, b: float) -> void: for i in 16: var y := lerpf(a, b, Pal.hash1(i * 3.1)); var w := lerpf(5.0, 20.0, (y - a) / (b - a)) * (0.6 + Pal.hash1(i * 1.7)); draw_rect(Rect2(s.z.x * Pal.hash1(i * 5.9 + s.seed_), y, w, 0.9), Color(s.c[2], 0.42))
	func _draw() -> void:
		var c := s.c; var z := s.z; var g := ThumbScene.GROUND; var haze := c[3].lerp(c[1], 0.45)
		var far := c[3].lerp(c[1], 0.12); var near := c[4].lerp(c[3], 0.4)
		match s.land:
			"cliff": _hills(g, 58.0, 52.0, true, s.seed_, far, haze); _hills(g + 1.0, 30.0, 30.0, true, s.seed_ * 1.7, c[4], near)
			"peaks": _peaks(g, 66.0, 58.0, s.seed_, far, haze); _hills(g + 1.0, 15.0, 36.0, false, s.seed_ * 1.7, c[4], near)
			"town": _hills(g, 30.0, 60.0, false, s.seed_, far, haze); _roofs(g + 1.0, s.seed_ * 1.7, c[4], near)
			"trees": _hills(g, 34.0, 50.0, false, s.seed_, far, haze); _pines(g + 1.0, s.seed_ * 1.7, c[4], near)
			"water": _hills(g - 24.0, 18.0, 70.0, false, s.seed_, far, far); draw_polygon(PackedVector2Array([Vector2(0, g - 24.0), Vector2(z.x, g - 24.0), Vector2(z.x, g + 1.0), Vector2(0, g + 1.0)]), PackedColorArray([c[3], c[3], c[4], c[4]])); _shine(g - 22.0, g - 2.0)
			"field": _hills(g, 26.0, 60.0, false, s.seed_, far, haze); _hills(g + 1.0, 14.0, 70.0, false, s.seed_ * 1.7, c[4].lightened(0.08), c[4])
			_: _hills(g, 40.0, 44.0, false, s.seed_, far, haze); _hills(g + 1.0, 17.0, 36.0, false, s.seed_ * 1.7, c[4], near)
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
