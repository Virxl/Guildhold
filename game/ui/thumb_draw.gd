class_name ThumbDraw extends Art
## The parts the card pictures are made of: walls, roofs, doors, coins, stones, plants. Light comes from the upper left everywhere.
## Soft edges are made by drawing everything larger, so each edge here is hard.

const IRON := Color("464f66"); const STEEL := Color("9aa8c0"); const SHINE := Color("e6edf8"); const DARK := Color("181b2b")
const GOLD := Color("f3b93f"); const GOLD_D := Color("a9691b"); const GOLD_L := Color("ffeb9c"); const PAPER := Color("f3e2b8"); const INKED := Color("5a3a22")
const RED := Color("c8403c"); const BLUE := Color("3f7fd0"); const GREEN := Color("5fa84a"); const PURPLE := Color("8a55d6")
const TIMBER := Color("7a4c2c"); const PLANK := Color("a86f40"); const PLASTER := Color("f2e4c6"); const ROCK := Color("8d98ad"); const ROOF := Color("3b78b8"); const LIT := Color("ffd569")


func line(x1: float, y1: float, x2: float, y2: float, c: Color, w := 2.0) -> void: draw_line(Vector2(x1, y1), Vector2(x2, y2), c, w)
func dot(x: float, y: float, r: float, c: Color) -> void: draw_circle(Vector2(x, y), r, c)
func ring(x: float, y: float, r: float, c: Color, w := 2.0, a := 0.0, b := TAU) -> void: draw_arc(Vector2(x, y), r, a, b, 56, c, w)
func put(x := 0.0, y := 0.0, turn := 0.0, k_ := 1.0, flip := false) -> void: home = Transform2D(turn, Vector2(-k_ if flip else k_, k_), 0.0, Vector2(x, y)); draw_set_transform_matrix(home)
func rr(x: float, y: float, w: float, h: float, r: float, c: Color) -> void:
	var v := PackedVector2Array(); r = minf(r, minf(w, h) / 2.0)
	for q: Array in [[x + w - r, y + r, -PI / 2], [x + w - r, y + h - r, 0.0], [x + r, y + h - r, PI / 2], [x + r, y + r, PI]]: for i in 7: v.append(Vector2(q[0], q[1]) + Vector2.from_angle(q[2] + i * PI / 12.0) * r)
	draw_colored_polygon(v, c)
func path(p: Array, c: Color, w: float) -> void:
	var v := PackedVector2Array(); for i in range(0, p.size(), 2): v.append(Vector2(p[i], p[i + 1]))
	draw_polyline(v, c, w); for q in v: draw_circle(q, w / 2.0, c)
func word(s: String, x: float, y: float, h: float, c: Color, bold := false) -> void:
	var f := Kit.sans(true) if bold else Kit.serif(); var q := h / 85.0; var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 120).x * q; draw_set_transform_matrix(home * Transform2D(0.0, Vector2(q, q), 0.0, Vector2(x - w / 2.0, y + h / 2.0))); draw_string(f, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 120, c); draw_set_transform_matrix(home)
func glint(x: float, y: float, r: float, c := Color("fffbe6")) -> void:
	var v := PackedVector2Array(); for i in 8: v.append(Vector2(x, y) + Vector2.from_angle(i * PI / 4 - PI / 2) * (r if i % 2 == 0 else r * 0.20))
	draw_colored_polygon(v, c)
func oval(x: float, y: float, rx: float, ry: float, c: Color, turn := 0.0) -> void:
	var v := PackedVector2Array(); for i in 40: v.append(Vector2(x, y) + Vector2(cos(i * TAU / 40.0) * rx, sin(i * TAU / 40.0) * ry).rotated(turn))
	draw_colored_polygon(v, c)
## Points along a bow from a to b that hangs (or stands) h away from the straight line.
func bow(ax: float, ay: float, bx: float, by: float, h: float, n := 12) -> Array:
	var out := []; for i in n + 1: var t := float(i) / n; out.append(lerpf(ax, bx, t)); out.append(lerpf(ay, by, t) + h * 4.0 * t * (1.0 - t))
	return out
## A shape whose colour runs from a (its top) to b (its foot).
func fade(p: Array, a: Color, b: Color) -> void:
	var v := PackedVector2Array(); var top := INF; var low := -INF
	for i in range(0, p.size(), 2): v.append(Vector2(p[i], p[i + 1])); top = minf(top, p[i + 1]); low = maxf(low, p[i + 1])
	var c := PackedColorArray(); for q in v: c.append(a.lerp(b, (q.y - top) / maxf(0.01, low - top)))
	draw_polygon(v, c)


# ---- gold and stones
func coin(x: float, y: float, r: float, sign_ := "") -> void:
	dot(x + r * 0.13, y + r * 0.04, r, Color("7d4a12")); dot(x, y, r, GOLD_D); dot(x, y, r * 0.955, GOLD); ring(x, y, r * 0.90, GOLD_L, r * 0.085, PI * 0.90, PI * 1.66); ring(x, y, r * 0.78, GOLD_D, r * 0.07); dot(x, y, r * 0.745, Color("e8a62f"))
	if sign_ != "": word(sign_, x + r * 0.04, y + r * 0.06, r * 0.72, Color("7a4510"), true); word(sign_, x, y + r * 0.02, r * 0.72, Color("fff0b4"), true)
	else: crown(x + r * 0.05, y + r * 0.07, r * 0.46, Color("8f5614"), Color("8f5614")); crown(x, y, r * 0.46)
func crown(x: float, y: float, r: float, a := Color("fff0ae"), b := Color("ffd865")) -> void:
	fade([x - r, y + r * 0.72, x - r * 1.14, y - r * 0.55, x - r * 0.52, y, x, y - r * 0.92, x + r * 0.52, y, x + r * 1.14, y - r * 0.55, x + r, y + r * 0.72], a, b)
	for q: Array in [[-1.14, -0.60], [0.0, -1.0], [1.14, -0.60]]: dot(x + q[0] * r, y + q[1] * r, r * 0.19, a)
func pile(x: float, y: float, n: int, r := 6.0) -> void:
	for i in n: var q := x + (0.7 if i % 2 == 0 else -0.5) + sin(i * 2.1) * 0.5; rr(q - r, y - (i + 1) * 3.0, r * 2, 3.2, 1.2, GOLD_D); rr(q - r, y - (i + 1) * 3.0, r * 2, 2.2, 1.0, GOLD if i % 2 == 0 else GOLD.lightened(0.12)); box(q - r + 1.2, y - (i + 1) * 3.0 + 0.3, r * 0.6, 1.5, GOLD_L)
## Loose coins between x - w and x + w, heaped h high.
func heap(x: float, y: float, w: float, h: float, seed_ := 1.0, r := 3.6) -> void:
	var v := [x - w, y]; for i in 13: var t := i / 12.0; v.append(x - w + 2.0 * w * t); v.append(y - h * pow(sin(t * PI), 0.8))
	v.append(x + w); v.append(y); fade(v, GOLD, GOLD_D); var n := int(w * h / 7.0)
	for i in n:
		var t := Pal.hash1(seed_ + i * 3.7); var top := h * pow(sin((0.06 + 0.88 * t) * PI), 0.8); var px := x - w + 2.0 * w * (0.06 + 0.88 * t); var py := y - top * float(i) / n; if py > y - r * 0.5: py = y - r * 0.5
		oval(px + 0.4, py + 0.8, r, r * 0.62, GOLD_D); oval(px, py, r, r * 0.62, GOLD if i % 3 != 0 else GOLD.lightened(0.18)); oval(px - r * 0.12, py - r * 0.05, r * 0.62, r * 0.34, GOLD_L if i % 2 == 0 else Color("ffd96a"))
## A cut stone, 2 r wide.
func gem(x: float, y: float, r: float, c: Color) -> void:
	poly([x - r * 0.62, y - r * 0.72, x + r * 0.62, y - r * 0.72, x + r, y - r * 0.18, x, y + r, x - r, y - r * 0.18], c); poly([x - r * 0.62, y - r * 0.72, x + r * 0.62, y - r * 0.72, x + r * 0.3, y - r * 0.18, x - r * 0.3, y - r * 0.18], c.lightened(0.65)); poly([x - r * 0.62, y - r * 0.72, x - r * 0.3, y - r * 0.18, x - r, y - r * 0.18], c.lightened(0.4))
	poly([x - r * 0.3, y - r * 0.18, x + r * 0.3, y - r * 0.18, x, y + r], c.lightened(0.28)); poly([x + r * 0.3, y - r * 0.18, x + r, y - r * 0.18, x, y + r], c.darkened(0.28))
## A crystal that grows out of the ground at x, y.
func crystal(x: float, y: float, w: float, h: float, turn: float, c: Color) -> void:
	var o := home; draw_set_transform_matrix(o * Transform2D(turn, Vector2(x, y))); var t := h * 0.76
	fade([-w, 0, -w, -t, -w * 0.15, -h, -w * 0.15, 0], c.lightened(0.55), c.lightened(0.10)); fade([-w * 0.15, 0, -w * 0.15, -h, w * 0.35, -t * 0.92, w * 0.35, 0], c.lightened(0.25), c); fade([w * 0.35, 0, w * 0.35, -t * 0.92, -w * 0.15, -h, w, -t, w, 0], c.darkened(0.08), c.darkened(0.38)); line(-w * 0.62, -t * 0.86, -w * 0.62, -t * 0.40, Color(1, 1, 1, 0.75), w * 0.16); draw_set_transform_matrix(o)
func sack(x: float, y: float, q: float, col := Color("d9b888")) -> void:
	put(x, y, 0.0, q); poly([-5, -30, -7.6, -34.5, -2.6, -33, 0.4, -35.4, 3.2, -33, 7.6, -34.2, 5, -30, 4.4, -26.4, 10.4, -21.6, 15, -13.4, 15.4, -6, 12.6, -0.6, 7, 0, -7, 0, -12.6, -0.6, -15.4, -6, -15, -13.4, -10.4, -21.6, -4.4, -26.4], col)
	poly([4.4, -26.4, 10.4, -21.6, 15, -13.4, 15.4, -6, 12.6, -0.6, 7, 0, 3.4, 0, 9.6, -7, 8.4, -17], col.darkened(0.24)); poly([-4.4, -26.4, -10.4, -21.6, -14, -14.6, -14.4, -8, -11, -12.6, -7.8, -20.6, -2.4, -25.8], col.lightened(0.42)); line(-5.4, -28, 5.4, -28, RED, 3.2); path([4.6, -27.6, 8, -23.4, 7.4, -20.6], RED, 1.6); coin(0, -11.6, 7.4); put()


# ---- building
## A wall of cut stone. x is its left side, y its foot.
func stones(x: float, y: float, w: float, h: float, c := ROCK, big := 7.0) -> void:
	box(x, y - h, w, h, c); var n := maxi(1, roundi(h / big)); var hh := h / n
	for r in n:
		var cx := x - (big * 0.9 if r % 2 == 1 else 0.0); var i := 0
		while cx < x + w:
			var bw := big * (1.5 + 0.6 * Pal.hash1(r * 7.3 + i * 3.1 + w)); var a := maxf(cx, x); var b := minf(cx + bw, x + w); if b - a > 1.2: var g := Pal.hash1(r * 5.1 + i * 9.7 + h); box(a + 0.35, y - (r + 1) * hh + 0.35, b - a - 0.7, hh - 0.7, c.lightened(0.05 + 0.13 * g) if g > 0.45 else c.darkened(0.10 * (1.0 - g))); box(a + 0.35, y - (r + 1) * hh + 0.35, b - a - 0.7, 0.8, c.lightened(0.34))
			cx += bw; i += 1
	box(x, y - h, minf(3.0, w * 0.14), h, Color(1, 1, 1, 0.20)); box(x + w * 0.80, y - h, w * 0.20, h, Color(0.06, 0.07, 0.20, 0.24))
## A plastered wall between timbers.
func timbers(x: float, y: float, w: float, h: float, bays := 3, c := PLASTER, t := TIMBER) -> void:
	box(x, y - h, w, h, c); box(x + w * 0.82, y - h, w * 0.18, h, Color(0.20, 0.10, 0.25, 0.20)); var b := w / bays
	for i in bays: if i % 2 == 0: line(x + i * b + 1.0, y - 1, x + (i + 1) * b - 1.0, y - h + 1, t, 2.0)
	for i in bays + 1: box(x + i * b - 1.3, y - h, 2.6, h, t); box(x + i * b - 1.3, y - h, 0.8, h, t.lightened(0.28))
	for q: float in [y - h, y - 2.6]: box(x - 1.3, q, w + 2.6, 2.6, t); box(x - 1.3, q, w + 2.6, 0.8, t.lightened(0.3))
## A roof seen from the front: its eaves from x to x + w at y, in from the sides at the ridge.
func roof(x: float, y: float, w: float, h: float, in_: float, c := ROOF, rows := 4) -> void:
	fade([x, y, x + in_, y - h, x + w - in_, y - h, x + w, y], c.lightened(0.14), c.darkened(0.06))
	for r in rows:
		var a := float(r) / rows; var ya := y - h * a; var xa := x + in_ * a; var wa := w - 2.0 * in_ * a; if r > 0: line(xa, ya, xa + wa, ya, c.darkened(0.34), 1.0); line(xa, ya + 0.9, xa + wa, ya + 0.9, c.lightened(0.26), 0.7)
		var n := int(w / 6.5); for i in n: var u := (i + (0.5 if r % 2 == 0 else 0.0)) / n; if u > 0.02 and u < 0.98: line(xa + wa * u, ya, lerpf(xa + wa * u, x + w / 2, in_ / w * 0.6 / rows), ya - h / rows, c.darkened(0.22), 0.7)
	poly([x + w * 0.80, y, x + w - in_ - (w - 2 * in_) * 0.16, y - h, x + w - in_, y - h, x + w, y], Color(0.04, 0.05, 0.20, 0.24)); box(x + in_ - 1.2, y - h - 1.6, w - 2 * in_ + 2.4, 2.6, c.lightened(0.34)); box(x - 1.4, y - 1.0, w + 2.8, 2.8, c.darkened(0.42)); box(x - 1.4, y - 1.0, w + 2.8, 0.9, c.lightened(0.4))
## A house front with a pointed roof: xc its middle, y where the roof begins.
func gable(xc: float, y: float, w: float, h: float, wall := PLASTER, c := ROOF, t := TIMBER) -> void:
	poly([xc - w / 2, y, xc, y - h, xc + w / 2, y], wall); poly([xc, y - h, xc + w / 2, y, xc + w * 0.22, y], Color(0.20, 0.10, 0.25, 0.18)); line(xc, y, xc, y - h, t, 2.4); line(xc - w * 0.26, y - h * 0.42, xc + w * 0.26, y - h * 0.42, t, 2.2); box(xc - w / 2, y - 1.6, w, 2.6, t); box(xc - w / 2, y - 1.6, w, 0.8, t.lightened(0.3))
	for q: float in [-1.0, 1.0]: var e := c.lightened(0.18) if q < 0 else c.darkened(0.20); poly([xc, y - h - 6.0, xc + q * (w / 2 + 6.0), y + 2.0, xc + q * (w / 2 + 2.4), y + 4.6, xc, y - h + 1.4], e); line(xc, y - h - 5.4, xc + q * (w / 2 + 5.6), y + 1.8, e.lightened(0.38), 1.2)
## The pointed roof of a tower.
func cone(xc: float, y: float, w: float, h: float, c := ROOF, tip := true) -> void:
	fade([xc - w / 2, y, xc, y - h, xc + w * 0.12, y + w * 0.06], c.lightened(0.22), c); fade([xc, y - h, xc + w * 0.12, y + w * 0.06, xc + w / 2, y], c, c.darkened(0.34)); for i in 3: var a := 0.26 + i * 0.22; path(bow(xc - w / 2 * a, y - h * (1 - a), xc + w / 2 * a, y - h * (1 - a), w * 0.05 * a), c.darkened(0.32), 0.9)
	path(bow(xc - w / 2, y, xc + w / 2, y, w * 0.045), c.lightened(0.38), 1.6); if tip: line(xc, y - h + 1, xc, y - h - 5, GOLD_D, 1.6); dot(xc, y - h - 5, 1.9, GOLD)
func arch(xc: float, y: float, w: float, h: float, c: Color) -> void:
	var v := [xc - w / 2, y]; for i in 13: var a := PI + i * PI / 12.0; v.append(xc + cos(a) * w / 2); v.append(y - h + w / 2 + sin(a) * w / 2)
	v.append(xc + w / 2); v.append(y); poly(v, c)
func door(xc: float, y: float, w: float, h: float, c := Color("8f5a30"), frame_ := Color("b9c3d4")) -> void:
	arch(xc, y, w + 4.4, h + 2.6, frame_); arch(xc, y, w + 1.0, h + 0.6, DARK); arch(xc, y, w, h, c); for i in 3: line(xc - w / 4 + i * w / 4, y, xc - w / 4 + i * w / 4, y - h + 1.4, c.darkened(0.32), 0.8)
	for q: float in [0.28, 0.66]: box(xc - w / 2, y - h * q, w, 1.7, IRON); dot(xc + w * 0.28, y - h * 0.46, 1.1, GOLD_L)
func pane(xc: float, y: float, w: float, h: float, frame_ := TIMBER, round_ := false, c := LIT) -> void:
	if round_: arch(xc, y, w + 3.4, h + 2.0, frame_); arch(xc, y, w, h, c); arch(xc, y, w, h * 0.45, c.darkened(0.16))
	else: box(xc - w / 2 - 1.6, y - h - 1.6, w + 3.2, h + 3.2, frame_); box(xc - w / 2, y - h, w, h, c); box(xc - w / 2, y - h * 0.4, w, h * 0.4, c.darkened(0.16)); poly([xc - w / 2, y - h, xc + w * 0.1, y - h, xc - w / 2, y - h * 0.3], c.lightened(0.4))
	line(xc, y, xc, y - h, frame_, 1.1); line(xc - w / 2, y - h * 0.48, xc + w / 2, y - h * 0.48, frame_, 1.1); box(xc - w / 2 - 2.4, y + 0.6, w + 4.8, 1.6, frame_.lightened(0.25))
func flag(x: float, y: float, h: float, c: Color, w := 13.0, way := 1.0) -> void:
	line(x, y, x, y - h, Color("5b3a22"), 1.7); dot(x, y - h - 0.6, 1.5, GOLD); poly([x, y - h + 1, x + way * w * 0.5, y - h + 2.4, x + way * w, y - h + 1.4, x + way * w * 0.74, y - h + 4.8, x + way * w, y - h + 8.2, x + way * w * 0.5, y - h + 9.2, x, y - h + 8.0], c); poly([x, y - h + 1, x + way * w * 0.5, y - h + 2.4, x + way * w, y - h + 1.4, x + way * w * 0.9, y - h + 3, x + way * w * 0.5, y - h + 4.2, x, y - h + 3], c.lightened(0.3))
func banner(x: float, y: float, w: float, h: float, c: Color, sign_ := "") -> void:
	line(x - w / 2 - 1.4, y, x + w / 2 + 1.4, y, GOLD_D, 1.8); poly([x - w / 2, y, x + w / 2, y, x + w / 2, y + h, x, y + h - w * 0.32, x - w / 2, y + h], c); poly([x + w * 0.2, y, x + w / 2, y, x + w / 2, y + h, x + w * 0.2, y + h - w * 0.2], c.darkened(0.2)); box(x - w / 2, y, w, 1.6, GOLD)
	match sign_:
		"star": draw_colored_polygon(Kit.star(Vector2(x, y + h * 0.42), w * 0.30, 0.45), GOLD_L)
		"crown": crown(x, y + h * 0.42, w * 0.26)
func board(x: float, y: float, w: float, h: float, c := PLANK) -> void: box(x, y, w, h, c); box(x, y, w, minf(1.6, h * 0.3), c.lightened(0.32)); box(x, y + h * 0.82, w, h * 0.18, c.darkened(0.26))
func grass(x: float, w: float, c := GREEN) -> void: rr(x, -2.6, w, 4.6, 2.2, c.darkened(0.28)); rr(x, -2.8, w, 3.0, 1.4, c); for i in int(w / 5.0): var q := x + 2.5 + i * 5.0 + Pal.hash1(i + w) * 2.0; poly([q - 1.0, -2, q + 1.0, -2, q + 0.4, -5.6 - 1.4 * Pal.hash1(i * 3.3 + w)], c.lightened(0.18))
func tree(x: float, y: float, k: float, c := GREEN) -> void: box(x - 1.6 * k, y - 9 * k, 3.2 * k, 9 * k, TIMBER); for q: Array in [[-5.0, -13.0, 6.0, 0.16], [5.0, -13.0, 6.0, 0.30], [0.0, -19.0, 7.4, 0.0], [0.0, -11.6, 6.0, 0.18]]: dot(x + q[0] * k, y + q[1] * k, q[2] * k, c.darkened(q[3])); if q[3] < 0.2: dot(x + (q[0] - 1.6) * k, y + (q[1] - 1.8) * k, q[2] * k * 0.56, c.lightened(0.20))
func water(x: float, y: float, w: float, h: float) -> void:
	fade([x, y, x + w, y, x + w, y + h, x, y + h], Color("58b4e6"), Color("23629f")); var n := int(w / 9.0); for r in 2: for i in n: var q := x + (i + 0.5 * (r % 2)) * w / n + 1.0; path(bow(q, y + 1.6 + r * h * 0.45, q + 6.0, y + 1.6 + r * h * 0.45, 1.4, 5), Color("c6ecff") if r == 0 else Color("86cdf2"), 1.1)


# ---- things people hold
## A sword along minus y: its point at the top, its hilt at 0, 0.
func sword(l: float, w := 5.0) -> void:
	poly([-w / 2 - 0.2, 0, -w / 2, -l * 0.90, 0, -l, 0, 0], SHINE); poly([0, 0, 0, -l, w / 2, -l * 0.90, w / 2 + 0.2, 0], STEEL.darkened(0.08)); line(0, -2, 0, -l * 0.86, STEEL.darkened(0.3), 0.8); rr(-w * 1.7, -2.0, w * 3.4, 4.0, 1.8, GOLD_D); rr(-w * 1.7, -2.0, w * 3.4, 2.6, 1.3, GOLD); rr(-1.7, 2, 3.4, 11, 1.0, Color("7a3a28")); for i in 3: line(-1.7, 5 + i * 3.0, 1.7, 3.6 + i * 3.0, Color("c98a4a"), 0.9)
	dot(0, 14.6, 3.0, GOLD_D); dot(-0.4, 14.2, 2.3, GOLD)
## A round-bottomed bottle; its middle is at x, y.
func flask(x: float, y: float, r: float, c: Color, full := 0.62) -> void:
	var gl := Color("dff2ff"); rr(x - r * 0.30, y - r * 1.75, r * 0.60, r * 1.1, 0.6, gl.darkened(0.12)); dot(x, y, r, gl); var v := []; var a := asin(1.0 - 2.0 * full) if full < 1.0 else -PI / 2
	for i in 25: var t := lerpf(a, PI - a, i / 24.0); v.append(x + cos(t) * r * 0.86); v.append(y + sin(t) * r * 0.86)
	fade(v, c.lightened(0.18), c.darkened(0.22)); oval(x, y + sin(a) * r * 0.86, cos(a) * r * 0.86, r * 0.13, c.lightened(0.5)); ring(x, y, r * 0.93, Color(0.25, 0.40, 0.62, 0.55), r * 0.09, -0.4, PI * 0.7); ring(x, y, r * 0.70, Color(1, 1, 1, 0.85), r * 0.15, PI * 0.96, PI * 1.32); for q: Array in [[0.25, 0.42, 0.13], [-0.12, 0.10, 0.09], [0.34, 0.02, 0.07]]: dot(x + q[0] * r, y + q[1] * r, q[2] * r, c.lightened(0.62))
	rr(x - r * 0.42, y - r * 1.72, r * 0.84, r * 0.24, r * 0.1, gl); rr(x - r * 0.28, y - r * 2.10, r * 0.56, r * 0.46, r * 0.1, Color("a9713f")); box(x - r * 0.28, y - r * 2.06, r * 0.18, r * 0.38, Color("d79f66"))
func mug(x: float, y: float, k: float, flip := false) -> void:
	var o := home; draw_set_transform_matrix(o * Transform2D(0.0, Vector2(-k if flip else k, k), 0.0, Vector2(x, y))); ring(12, -12, 6.4, Color("5f3718"), 5.0); ring(12, -12, 6.4, Color("b57a45"), 2.8)
	poly([-11, -24, 11, -24, 12, 0, -12, 0], Color("b5763f")); poly([-11, -24, -5, -24, -5.6, 0, -12, 0], Color("dba064")); poly([6, -24, 11, -24, 12, 0, 6.6, 0], Color("8a5228")); for q: float in [-19.0, -5.0]: box(-12, q, 24, 3.0, IRON); box(-12, q, 7, 3.0, STEEL)
	for q: Array in [[-8.0, -25.0, 5.0], [-1.0, -28.0, 6.4], [7.0, -25.6, 5.2]]: dot(q[0], q[1], q[2], Color("e9dcc0")); dot(q[0] - 0.8, q[1] - 0.9, q[2] * 0.84, Color("fffdf2"))
	rr(-12, -25.6, 24, 5.0, 2.4, Color("fff8e4")); rr(-9.6, -22.6, 4.4, 7.4, 2.2, Color("fff8e4")); draw_set_transform_matrix(o)
func hammer(l := 34.0) -> void: rr(-2.0, -l, 4.0, l, 1.4, TIMBER); box(-2.0, -l + 2, 1.4, l - 3, PLANK.lightened(0.2)); poly([-11, -l - 5, 8, -l - 5, 11, -l - 1, 11, -l + 5, -11, -l + 5], IRON.lightened(0.12)); poly([-11, -l - 5, 8, -l - 5, 10, -l - 2.4, -11, -l - 2.4], SHINE); box(-11, -l - 5, 4.0, 10, STEEL)
func cog(x: float, y: float, r: float, c: Color, n := 8) -> void:
	for s: Array in [[0.7, c.darkened(0.45)], [0.0, c]]:
		var v := []; for i in n * 4: var a := (i - 1.5) * TAU / (n * 4); var q := r if i % 4 < 2 else r * 0.76; v.append(x + s[0] + cos(a) * q); v.append(y + s[0] + sin(a) * q)
		poly(v, s[1])
	ring(x, y, r * 0.60, c.lightened(0.42), r * 0.10, PI * 0.8, PI * 1.75); dot(x, y, r * 0.34, c.darkened(0.5)); ring(x, y, r * 0.36, c.lightened(0.3), r * 0.08)
func book(x: float, y: float, w: float, h: float, c: Color) -> void: rr(x, y - h, w, h, 0.9, c); box(x + 0.4, y - h, w * 0.24, h, c.lightened(0.32)); box(x + w * 0.76, y - h, w * 0.24, h, c.darkened(0.24)); for q: float in [0.16, 0.78]: box(x, y - h * (1.0 - q), w, 1.3, GOLD)
