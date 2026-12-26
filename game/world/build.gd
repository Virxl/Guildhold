class_name Build extends Art
## The pieces every house of the guild town is made of. The sun stands to the left: left sides are bright, right sides lie in blue shade.

const PLASTER := Color("f0dfbd")
const BEAM := Color("6d472e")
const SHADE := Color(0.10, 0.13, 0.34, 0.17)
const SLATE := Color("4a82bd")
const GOLD := Color("f6c04a")
const GLOW := Color("ffd98a")
static var guild := Color("c8443a")          # the colour of every flag and banner in town


static func dye(c: Color) -> void: guild = c.lightened(0.10); guild.s = minf(1.0, guild.s * 1.25)

## A box that goes from one colour at the top to another at the foot.
func grad(x: float, y: float, w: float, h: float, a: Color, b: Color) -> void:
	if ink: ink.rect(x, y, w, h, a, b)
	else: draw_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)]), PackedColorArray([a, a, b, b]))
func fan(p: Array, c: Array) -> void:
	var v := PackedVector2Array(); for i in range(0, p.size(), 2): v.append(Vector2(p[i], p[i + 1]))
	shades(v, PackedColorArray(c))
func oval(x: float, y: float, rx: float, ry: float, c: Color, a := 0.0, b := TAU) -> void:
	var v := PackedVector2Array(); for i in 21: var q := a + (b - a) * i / 20.0; v.append(Vector2(x + cos(q) * rx, y + sin(q) * ry))
	flat_(v.slice(0, 20) if b - a >= TAU else v, c)


## A plastered wall between beams, x is its left side and y its foot.
func wall(x: float, y: float, w: float, h: float, c := PLASTER, beams := 2, wood := BEAM) -> void:
	grad(x, y - h, w, h, c.lightened(0.10), c.darkened(0.10)); box(x + w * 0.70, y - h, w * 0.30, h, SHADE)
	if beams > 0:
		box(x, y - h, w, 2.0, wood); box(x, y - 2.0, w, 2.0, wood.darkened(0.15)); box(x, y - h, 2.0, h, wood.lightened(0.12)); box(x + w - 2.0, y - h, 2.0, h, wood.darkened(0.22))
		for i in range(1, beams): box(x + w * i / beams - 1.0, y - h, 2.0, h, wood)


## Rough stones at the foot of a wall, or a whole wall of them.
func stones(x: float, y: float, w: float, h: float, c := Color("b9b2a6"), s := 1.0, course := 4.4) -> void:
	box(x, y - h, w, h, c.darkened(0.30)); var rows := maxi(1, roundi(h / course)); var hh := h / rows
	for r in rows:
		var q := x - (3.4 if r % 2 else 0.0); var i := 0
		while q < x + w:
			var bw := 6.0 + 4.0 * Pal.hash1(s + r * 5.7 + i * 2.3); var a := maxf(q, x); var b := minf(q + bw - 0.7, x + w)
			if b - a > 0.6: box(a, y - (r + 1) * hh + 0.35, b - a, hh - 0.7, c.lightened(0.16 * (1.0 - (a - x) / w)).darkened(0.16 * Pal.hash1(s * 3.0 + r * 3.1 + i * 7.7)))
			q += bw; i += 1
	box(x + w * 0.70, y - h, w * 0.30, h, SHADE)


## A roof seen from its long side: eaves from x0 to x1 at height y, h high, narrower at the ridge by l and r.
func roof(x0: float, x1: float, y: float, h: float, l: float, r: float, c := SLATE) -> void:
	box(x0 + 3, y, x1 - x0 - 6, 3.0, Color(0.10, 0.09, 0.25, 0.30))
	fan([x0, y, x0 + l, y - h, x1 - r, y - h, x1, y], [c.darkened(0.06), c.lightened(0.26), c.lightened(0.04), c.darkened(0.30)])
	var n := maxi(2, roundi(h / 4.2))
	for i in range(1, n):
		var u := float(i) / n; var a := x0 + l * u; var b := x1 - r * u; line(a, y - h * u, b, y - h * u, c.darkened(0.30), 0.8); var q := a + (2.5 if i % 2 else 5.0)
		while q < b - 1.0: line(q, y - h * u, q, y - h * (u - 1.0 / n) - 0.6, c.darkened(0.22), 0.7); q += 5.0
	line(x0 + l - 1, y - h, x1 - r + 1, y - h, c.lightened(0.42), 1.8); line(x0, y, x1, y, c.darkened(0.45), 1.8)


## The front of a house under a pointed roof.
func gable(x0: float, x1: float, y: float, h: float, c := SLATE, face := PLASTER, t := 4.0) -> void:
	var m := (x0 + x1) / 2; fan([x0 + 2, y, m, y - h + 1, x1 - 2, y], [face.darkened(0.03), face.lightened(0.1), face.darkened(0.18)])
	poly([m, y - h + t * 1.4, x1 - 3, y, m + 1, y], SHADE)
	poly([x0 - 2, y + 2, x0 + 2.5, y + 2, m, y - h + t * 1.3, m, y - h - 1.5], c.lightened(0.24)); poly([x1 + 2, y + 2, x1 - 2.5, y + 2, m, y - h + t * 1.3, m, y - h - 1.5], c.darkened(0.16))
	line(x0 - 2, y + 2, m, y - h - 1.5, c.lightened(0.45), 1.0)


## A window with a warm room behind it.
var panes := {}               # where they are: at night they shine, see world/daylight.gd
func pane(x: float, y: float, w: float, h: float, c := GLOW, frame := BEAM) -> void:
	panes[Rect2(x, y, w, h)] = true
	box(x - 1.2, y - 1.2, w + 2.4, h + 2.4, frame.darkened(0.25)); grad(x, y, w, h, c, c.lerp(Color("f08a3c"), 0.45)); line(x + w / 2, y, x + w / 2, y + h, frame.darkened(0.25), 0.9); line(x, y + h * 0.5, x + w, y + h * 0.5, frame.darkened(0.25), 0.8); box(x - 2, y + h + 1, w + 4, 1.4, frame.lightened(0.25))
func arch(x: float, y: float, w: float, h: float, c: Color) -> void: box(x - w / 2, y - h + w / 2, w, h - w / 2, c); oval(x, y - h + w / 2, w / 2, w / 2, c, PI, TAU)
func door(x: float, y: float, w: float, h: float, c := Color("8a5530"), edge := Color("8f8a86")) -> void:
	arch(x, y, w + 3.4, h + 1.8, edge); arch(x, y, w, h, c); box(x - w / 2, y - h + w / 2, w * 0.24, h - w / 2, c.lightened(0.14)); line(x, y - h, x, y, c.darkened(0.35), 0.8); dot(x + w * 0.22, y - h * 0.42, 0.9, GOLD)
func chimney(x: float, y: float, w: float, h: float, c := Color("a89c92")) -> void: stones(x, y, w, h, c, x, 3.4); box(x - 1.2, y - h - 2, w + 2.4, 2.6, c.lightened(0.2)); box(x + w * 0.5, y - h - 2, w * 0.5 + 1.2, 2.6, SHADE)
## A board on an iron arm.
func arm(x: float, y: float, way := 1.0) -> void: line(x, y, x + 13 * way, y, Color("3a3f52"), 1.4); line(x, y + 4, x + 5 * way, y, Color("3a3f52"), 1.0)
func coin(x: float, y: float, r: float) -> void: oval(x, y, r, r * 0.86, Color("a86a1c")); oval(x - r * 0.06, y - r * 0.10, r * 0.88, r * 0.74, Color("ffd45e")); oval(x - r * 0.14, y - r * 0.18, r * 0.46, r * 0.36, Color("fff0b0"))
## Rock with one bright and one dark side. p runs from the left foot over the top to the right foot.
func rock(p: Array, c: Color, split := 0.5) -> void:
	poly(p, c); var n := p.size() / 2; var top := 0; for i in n: if p[i * 2 + 1] < p[top * 2 + 1]: top = i
	var foot: float = lerpf(p[0], p[n * 2 - 2], split); var v := [p[top * 2], p[top * 2 + 1]]; for i in range(top + 1, n): v.append(p[i * 2]); v.append(p[i * 2 + 1])
	v.append(foot); v.append(p[1]); v.append(lerpf(foot, p[top * 2], 0.5) + 4); v.append(lerpf(p[1], p[top * 2 + 1], 0.5)); poly(v, c.darkened(0.26))
	for i in top: line(p[i * 2], p[i * 2 + 1], p[i * 2 + 2], p[i * 2 + 3], c.lightened(0.25), 1.2)
func gem(x: float, y: float, w: float, h: float, lean: float, c: Color) -> void:
	poly([x - w, y, x - w * 0.9 + lean * 0.7, y - h * 0.72, x + lean, y - h, x + w * 0.9 + lean * 0.7, y - h * 0.72, x + w, y], c); poly([x - w, y, x - w * 0.9 + lean * 0.7, y - h * 0.72, x + lean, y - h, x - w * 0.1 + lean * 0.6, y - h * 0.66, x - w * 0.2, y], c.lightened(0.45)); poly([x + w * 0.4, y, x + w * 0.4 + lean * 0.6, y - h * 0.66, x + lean, y - h, x + w * 0.9 + lean * 0.7, y - h * 0.72, x + w, y], c.darkened(0.28))


## Cloth in the guild's colour. It only leans to and fro, so it is never drawn again.
class Flag extends Node2D:
	var long := 16.0; var tall := 9.0; var hang := false; var beat := 0.0
	func make(at: Vector2, l: float, h: float, hang_ := false) -> Flag: position = at; long = l; tall = h; hang = hang_; beat = at.x * 0.7 + at.y; add_to_group("cloth"); self_modulate = Build.guild; return self
	func wave(t: float) -> void:
		if hang: skew = 0.05 * sin(t * 1.3 + beat)
		else: rotation = 0.07 * sin(t * 2.1 + beat); skew = 0.16 * sin(t * 2.9 + beat); scale.x = 0.95 + 0.07 * sin(t * 3.7 + beat)
	func _draw() -> void:
		var a := Color.WHITE; var b := Color(0.80, 0.78, 0.86); var g := Color(1.6, 1.5, 0.9)
		if hang:
			draw_colored_polygon(PackedVector2Array([Vector2(-long / 2, 0), Vector2(long / 2, 0), Vector2(long / 2, tall * 0.84), Vector2(0, tall), Vector2(-long / 2, tall * 0.84)]), a); draw_rect(Rect2(long * 0.16, 0, long * 0.34, tall * 0.84), Color(0.72, 0.70, 0.80)); draw_rect(Rect2(-long / 2, 0, long, 1.4), g); draw_circle(Vector2(0, tall * 0.42), long * 0.20, g, true, -1, true)
		else: draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(long * 0.5, 1.2), Vector2(long, 0.4), Vector2(long * 0.80, tall * 0.5), Vector2(long, tall * 0.9), Vector2(long * 0.5, tall + 1.0), Vector2(0, tall)]), PackedColorArray([a, b, a, b, b, a, a]))
