class_name Art extends Node2D
## Small drawing helpers. Shapes are drawn once and cached by the engine, so still things cost nothing.

var home := Transform2D.IDENTITY        # where drawing goes back to after a sign or a building
var unit := 1.0            # size of a stone: smaller when the thing is shown large

## Between begin() and lay() everything below goes into one mesh. A thing that never needs more overrides _paint() in place of _draw().
var ink: Ink
func begin() -> void: ink = Ink.new()
func lay() -> void: ink.lay(self); ink = null
func _paint() -> void: pass
func _draw() -> void: begin(); _paint(); lay()
func flat_(v: PackedVector2Array, c: Color) -> void:
	if ink: ink.poly(v, c)
	else: draw_colored_polygon(v, c)
func shades(v: PackedVector2Array, c: PackedColorArray) -> void:
	if ink: ink.shades(v, c)
	else: draw_polygon(v, c)
func band_(v: PackedVector2Array, c: Color, w: float, soft := true) -> void:
	if ink: ink.path(v, c, w, soft)
	else: draw_polyline(v, c, w, soft)
func turn_to(at := Vector2.ZERO, a := 0.0, z := Vector2.ONE) -> void:
	if ink: ink.turn(Transform2D(a, z, 0.0, at))
	else: draw_set_transform(at, a, z)
func box(x: float, y: float, w: float, h: float, c: Color) -> void:
	if ink: ink.rect(x, y, w, h, c, c)
	else: draw_rect(Rect2(x, y, w, h), c)
func frame_(x: float, y: float, w: float, h: float, c: Color, t := 1.0) -> void: band_(PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h), Vector2(x, y)]), c, t, false)
func poly(p: Array, c: Color) -> void:
	var v := PackedVector2Array()
	for i in range(0, p.size(), 2): v.append(Vector2(p[i], p[i + 1]))
	flat_(v, c)
func line(x1: float, y1: float, x2: float, y2: float, c: Color, w := 2.0) -> void:
	if ink: ink.path(PackedVector2Array([Vector2(x1, y1), Vector2(x2, y2)]), c, w)
	else: draw_line(Vector2(x1, y1), Vector2(x2, y2), c, w, true)
func dot(x: float, y: float, r: float, c: Color) -> void:
	if ink: ink.disc(Vector2(x, y), r, c)
	else: draw_circle(Vector2(x, y), r, c, true, -1.0, true)
func ring(x: float, y: float, r: float, c: Color, w := 2.0, a := 0.0, b := TAU) -> void:
	if ink == null: draw_arc(Vector2(x, y), r, a, b, 28, c, w, true); return
	var n := clampi(int(absf(b - a) * (2.5 + r * 0.25)), 5, 28); var v := PackedVector2Array(); for i in n + 1: v.append(Vector2(x, y) + Vector2.from_angle(lerpf(a, b, float(i) / n)) * r)
	ink.path(v, c, w)

## Coursed stone. The left side catches the moon. rows_shown limits how much is built.
func masonry(cx: float, foot: float, w_bottom: float, w_top: float, h: float, seed_: float, tint := Pal.STONE, shown := 1.0) -> void:
	var course := 7.0 * unit
	var rows := int(ceil(h / course))
	for r in rows:
		if r >= rows * shown: break
		var k := float(r) / rows
		var w := lerpf(w_bottom, w_top, k)
		var y := foot - (r + 1) * course
		var hh := course if r < rows - 1 else h - (rows - 1) * course
		if r == rows - 1: y = foot - h
		box(cx - w / 2, y, w, hh, tint.darkened(0.42) if unit > 0.8 else tint.darkened(0.33).lerp(Color("514f60"), 0.5))
		var x := cx - w / 2 + (0.0 if r % 2 == 0 else -6.0 * unit)
		var i := 0
		while x < cx + w / 2:
			var bw := ((10.0 + 5.0 * Pal.hash1(seed_ + r * 13.7 + i * 3.1)) if unit > 0.8 else (8.0 + 12.0 * Pal.hash1(seed_ + r * 13.7 + i * 3.1))) * unit
			var a := maxf(x, cx - w / 2); var b := minf(x + bw - 0.9 * unit, cx + w / 2)
			if b - a > 1.0:
				var u := clampf((a - cx + w / 2) / w, 0, 1)
				var c := tint.lightened(0.20 * (1.0 - u) ** 2).darkened(0.34 * u * u + 0.11 * Pal.hash1(seed_ * 2.0 + r * 5.3 + i * 7.9))
				if unit < 0.8: c = c.lightened(0.10 * Pal.hash1(seed_ + r * 2.9 + i * 11.3))
				box(a, y + 0.45 * unit, b - a, hh - 0.9 * unit, c)
				if unit < 0.8: box(a, y + 0.45 * unit, b - a, 0.45, Color(1, 1, 1, 0.10 * (1.0 - u)))
			x += bw; i += 1
		if unit < 0.8:        # seen large, a wall needs a lit side and a dark side
			box(cx - w / 2, y, w * 0.10, hh, Color(0.86, 0.90, 1.0, 0.10)); box(cx - w / 2 + w * 0.10, y, w * 0.12, hh, Color(0.86, 0.90, 1.0, 0.05)); box(cx + w * 0.22, y, w * 0.14, hh, Color(0.14, 0.145, 0.23, 0.16)); box(cx + w * 0.36, y, w * 0.14, hh, Color(0.14, 0.145, 0.23, 0.34))

func window(x: float, y: float, w: float, h: float, c := Pal.EMBER) -> void:
	box(x - 1, y - 1, w + 2, h + 2, Color("171a28"))
	box(x, y, w, h, c); box(x, y + h * 0.55, w, h * 0.45, c.darkened(0.22))
	line(x + w / 2, y, x + w / 2, y + h, Color("171a28"), 1.0)


## A horse seen from the side, facing right (way 1) or left (way -1). at is the ground between its feet; it is about 34 long.
func horse(x: float, y: float, k: float, col: Color, way := 1, saddle := true) -> void:
	var p := func(a: Array) -> Array:
		var o := []
		for i in range(0, a.size(), 2): o.append(x + a[i] * k * way); o.append(y + a[i + 1] * k)
		return o
	var dark := col.darkened(0.32); var mane := col.darkened(0.55)
	for q: Array in [[-10, -4], [10, -4]]: poly(p.call([q[0] - 1.6, -13, q[0] + 2.0, -13, q[0] + 1.2, -1, q[0] + 1.6, 0, q[0] - 1.0, 0, q[0] - 0.8, -6]), dark)
	poly(p.call([-14, -20, -16, -17, -18, -8, -16.5, -5, -15, -9, -13.4, -16]), mane)
	poly(p.call([-14, -20, -10, -22.6, -2, -21.4, 6, -22.4, 11, -21, 13, -16, 10, -11.6, 0, -10.6, -9, -11.4, -14, -14.5]), col)
	for q: Array in [[-13, 0], [7, 0]]: poly(p.call([q[0] - 1.0, -14, q[0] + 3.2, -13, q[0] + 2.0, -1.2, q[0] + 2.6, 0, q[0] - 0.4, 0, q[0] - 0.2, -6]), col.darkened(0.10))
	poly(p.call([6, -21, 13, -31, 17, -33.6, 17.6, -30, 13.6, -17, 9, -14]), col); poly(p.call([14.4, -32, 17.2, -34, 24.4, -27.4, 24.0, -25, 21.4, -24.8, 16.0, -28]), col); poly(p.call([15.6, -33, 16.2, -36.4, 17.8, -33.4]), col)
	poly(p.call([4, -21.6, 11, -31.6, 15.4, -34.6, 16.2, -32.4, 12.4, -28, 8, -20]), mane); poly(p.call([-13.4, -20, -10, -22.4, 4, -21.8, 2, -19.6, -10, -19]), col.lightened(0.14))
	dot(x + 18.6 * k * way, y - 30.4 * k, 0.7 * k, Color("140c0a"))
	if saddle: poly(p.call([-5, -21.6, -4, -25, -2, -23.2, 2.6, -23.2, 4.2, -25.8, 5, -21.6, 3.4, -15.6, -3.6, -15.6]), Color("5b321d")); poly(p.call([-6, -21.4, 6, -21.6, 5.4, -20, -5.4, -19.8]), Color("a8452f")); line(x + 22.6 * k * way, y - 26 * k, x + 4 * k * way, y - 22 * k, Color("2f1d14"), 0.8 * k)


## A wooden building with a tall square front, a porch and a painted sign.
func shopfront(w: float, h: float, col: Color, sign_: String, lit_ := true, porch := true) -> void:
	var a := -w / 2; var b := w / 2; var trim := col.lightened(0.24); var dark := col.darkened(0.34)
	box(a + 2, -h * 0.72, w + 5, h * 0.72, dark.darkened(0.15)); poly([b, -h * 0.72, b + 8, -h * 0.66, b + 7, 0, b, 0], dark.darkened(0.25))
	box(a, -h, w, h, col); var y := -h + 3.4
	while y < -1.0: line(a, y, b, y, col.darkened(0.13), 0.7); y += 3.4
	box(a, -h, w * 0.2, h, Color(1, 0.86, 0.66, 0.07)); box(b - w * 0.24, -h, w * 0.24, h, Color(0.12, 0.03, 0.05, 0.16))
	box(a - 2, -h - 2.6, w + 4, 3.4, trim); box(a - 1, -h + 0.8, w + 2, 1.0, dark); poly([a + w * 0.2, -h - 2.4, a + w * 0.3, -h - 7.4, b - w * 0.3, -h - 7.4, b - w * 0.2, -h - 2.4], col.lightened(0.07)); line(a + w * 0.29, -h - 7.8, b - w * 0.29, -h - 7.8, trim, 1.6)
	var sy := -h + 5.0; box(a + w * 0.10, sy, w * 0.80, 9.4, Color("2d1a14")); box(a + w * 0.10 + 0.8, sy + 0.8, w * 0.80 - 1.6, 7.8, Color("ead3a2")); sign_text(sign_, 0, sy + 7.6, w * 0.80 - 4)
	if h > 58: for x: float in [-0.26, 0.26]: window(x * w - 3.4, -h * 0.60, 6.8, 9.4, Pal.EMBER if lit_ else Color("3a2620"))
	for x: float in [-0.32, 0.32]: window(x * w - 4.4, -15.5, 8.8, 9.0, Pal.EMBER if lit_ else Color("3a2620"))
	box(-5, -17, 10, 17, Color("20120e")); poly([-5, -12.5, -0.5, -13.5, -0.5, -4, -5, -3], Color("8a5a38")); poly([0.5, -13.5, 5, -12.5, 5, -3, 0.5, -4], Color("754a2e"))
	if porch:
		poly([a - 4, -19.6, a, -24.4, b, -24.4, b + 4, -19.6], Color("7a4634")); poly([a - 4, -19.6, a, -24.4, a + w * 0.3, -24.4, a + w * 0.28, -19.6], Color("935843")); box(a - 4, -19.8, w + 8, 1.6, trim)
		for x: float in [a - 2, -8.4, 8.4, b + 2]: box(x - 0.9, -18.4, 1.8, 18.4, trim.darkened(0.12))
		box(a - 5, -2.2, w + 10, 2.4, Color("8d6443")); box(a - 5, -2.2, w + 10, 0.7, Color("b98a60"))


## Painted letters, as large as the board allows.
func sign_text(s: String, cx: float, y: float, w: float, size_ := 7.4, c := Color("4a1f16")) -> void:
	if s == "": return
	if ink: ink.lay(self)        # words are drawn by themselves, over what is there so far
	var f := Kit.serif(); var long := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x / 40.0; var k := minf(size_, w / long) / 40.0
	draw_set_transform_matrix(home * Transform2D(0.0, Vector2.ONE * k, 0.0, Vector2(cx - long * 20.0 * k, y - (size_ - k * 40.0) * 0.35))); draw_string(f, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, c); draw_set_transform_matrix(home)


func cactus(x: float, y: float, h: float, col: Color) -> void:
	var w := h * 0.075; var lit := col.lightened(0.16)
	for q: Array in [[0.0, 0.0, 1.0], [-0.24, 0.42, 0.74], [0.25, 0.32, 0.66]]:
		var px: float = x + q[0] * h; if q[0] != 0.0: line(x, y - q[1] * h, px, y - q[1] * h, col, w * 1.6); dot(px, y - q[1] * h, w * 0.8, col)
		var ww: float = w if q[0] == 0.0 else w * 0.8; box(px - ww, y - q[2] * h, ww * 2, (q[2] - q[1]) * h, col); dot(px, y - q[2] * h, ww, col); line(px - ww * 0.55, y - q[2] * h, px - ww * 0.55, y - q[1] * h, lit, ww * 0.5)


func barrel(x: float, y: float, k: float, col := Color("8a5a38")) -> void:
	poly([x - 4.6 * k, y, x - 5.6 * k, y - 6 * k, x - 4.6 * k, y - 12 * k, x + 4.6 * k, y - 12 * k, x + 5.6 * k, y - 6 * k, x + 4.6 * k, y], col); poly([x - 4.6 * k, y, x - 5.6 * k, y - 6 * k, x - 4.6 * k, y - 12 * k, x - 1.6 * k, y - 12 * k, x - 2.2 * k, y], col.lightened(0.16))
	for q: float in [2.4, 9.4]: line(x - 5.2 * k, y - q * k, x + 5.2 * k, y - q * k, Color("33241f"), 1.1 * k)


func crate(x: float, y: float, w: float, h: float, col := Color("9b6f48")) -> void: box(x, y - h, w, h, col); box(x, y - h, w, h * 0.2, col.lightened(0.18)); line(x + 1, y - 1, x + w - 1, y - h + 1, col.darkened(0.3), 1.0); frame_(x, y - h, w, h, col.darkened(0.42), 0.9)


## An iron safe. open_ shows what is in it.
func safe(x: float, y: float, w: float, h: float, open_ := false) -> void:
	box(x, y - h, w, h, Color("39363c")); box(x, y - h, w, 1.6, Color("6b646a")); box(x, y - h, 1.6, h, Color("5a5459"))
	if open_:
		box(x + 2.4, y - h + 2.6, w - 4.8, h - 4.6, Color("170d0b")); for i in 3: for j in 3 - i: box(x + 3.4 + i * w * 0.13 + j * w * 0.27, y - 3.2 - i * 2.9, w * 0.24, 2.5, Color("ffce5c").darkened(0.08 * j))
		poly([x, y - h + 1, x - w * 0.42, y - h - 1.4, x - w * 0.42, y + 1.6, x, y - 0.6], Color("4b474e")); dot(x - w * 0.22, y - h * 0.5, 1.6, Color("b9a27a"))
	else: frame_(x + 2.4, y - h + 2.6, w - 4.8, h - 4.8, Color("57525a"), 1.0); dot(x + w * 0.5, y - h * 0.54, w * 0.16, Color("c9a35e")); dot(x + w * 0.5, y - h * 0.54, w * 0.07, Color("39363c")); line(x + w * 0.76, y - h * 0.7, x + w * 0.76, y - h * 0.36, Color("b9a27a"), 1.4)
