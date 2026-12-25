class_name Works extends Build
## How a business looks before and after its full look: the first small one, the second, and what the best one has on top. See world/station.gd.

var k := 0
var step := 2                # 0 to 3
const RED := Color("d8493c")
const CREAM := Color("fff3dc")
const STRAW := Color("dcae55")
const NIGHT := Color("2b2440")
const PALE := Color("c9ccd2")
const IRON := Color("3a3f52")


# ---- pieces

## Everything after this is drawn from here, at this size. put() goes back.
func put(x := 0.0, y := 0.0, z := 1.0) -> void: draw_set_transform(Vector2(x, y), 0.0, Vector2.ONE * z)
func edge(x0: float, y0: float, x1: float, y1: float, w := 2.4) -> void: line(x0, y0, x1, y1, Color("c98a24"), w); line(x0, y0 - w * 0.22, x1, y1 - w * 0.22, Color("ffe48c"), w * 0.5)
func knob(x: float, y: float, r: float) -> void: dot(x, y, r, Color("c98a24")); dot(x - r * 0.12, y - r * 0.15, r * 0.80, Color("ffd45e")); dot(x - r * 0.3, y - r * 0.35, r * 0.34, Color("fff6d0"))
func spike(x: float, y: float, h: float) -> void: line(x, y, x, y - h, Color("d9a03a"), 1.8); knob(x, y - h * 0.45, h * 0.24); dot(x, y - h, 1.0, Color("fff0b0"))
func lamp(x: float, y: float, h: float) -> void: line(x, y, x, y - h, IRON, 1.8); box(x - 2.6, y - 1.6, 5.2, 1.8, IRON); lantern(x, y - h)
func lantern(x: float, y: float) -> void: box(x - 3.0, y - 6.8, 6.0, 7.4, IRON); box(x - 2.0, y - 5.8, 4.0, 5.4, Color("ffe08a")); poly([x - 4.0, y - 6.6, x, y - 9.8, x + 4.0, y - 6.6], IRON)
func bale(x: float, y: float, z := 1.0) -> void: oval(x, y - 4.4 * z, 5.4 * z, 4.8 * z, STRAW.darkened(0.12)); ring(x, y - 4.4 * z, 3.4 * z, STRAW.lightened(0.25), 1.0); dot(x, y - 4.4 * z, 1.2 * z, STRAW.darkened(0.3))
func sack(x: float, y: float, z := 1.0, c := Color("cdb184")) -> void: oval(x, y - 4.6 * z, 5.0 * z, 5.0 * z, c); oval(x - 1.4 * z, y - 5.4 * z, 2.8 * z, 3.4 * z, c.lightened(0.22)); poly([x - 2.6 * z, y - 11.6 * z, x + 2.6 * z, y - 11.6 * z, x + 1.4 * z, y - 9.0 * z, x - 1.4 * z, y - 9.0 * z], c.darkened(0.12))
func post(x: float, y: float, h: float, w := 2.6) -> void: box(x - w / 2, y - h, w, h, Pal.WOOD); box(x - w / 2, y - h, w * 0.36, h, Pal.WOOD_L)
func fence(x0: float, x1: float, y: float) -> void:
	for q: float in [3.0, 6.4]: line(x0, y - q, x1, y - q, Pal.WOOD_L, 1.4)
	var n := maxi(1, roundi((x1 - x0) / 8.0)); for i in n + 1: box(lerpf(x0, x1, float(i) / n) - 0.9, y - 8.6, 1.8, 8.6, Pal.WOOD_L.darkened(0.12))
func wheat(x0: float, x1: float, tall := 7.0) -> void:
	for i in int((x1 - x0) / 2.3): var x := x0 + i * 2.3 + Pal.hash1(i * 2.2); var h := tall + 4.0 * Pal.hash1(i * 5.1); var c := Color("f0c24e").darkened(0.20 * Pal.hash1(i * 3.3)); line(x, 2, x + 0.6, 2 - h, c.darkened(0.2), 1.0); line(x + 0.6, 2 - h, x + 1.6, -1.4 - h, c.lightened(0.15), 2.0)
## A pile of coins, one row less with every layer.
func heap(x: float, y: float, rows: int, r := 3.8) -> void:
	for j in rows: for i in rows - j: coin(x + (i - (rows - j - 1) * 0.5) * r * 1.75, y - j * r * 0.95, r)
func bars(x: float, y: float, rows: int) -> void:
	for j in rows:
		for i in rows - j: var a := x + (i - (rows - j - 1) * 0.5) * 8.0; var b := y - j * 4.4; poly([a - 3.8, b, a - 2.6, b - 4.2, a + 2.6, b - 4.2, a + 3.8, b], Color("d9962e")); poly([a - 2.9, b - 2.8, a - 2.6, b - 4.2, a + 2.6, b - 4.2, a + 2.9, b - 2.8], Color("ffe48c"))
func cone(x: float, y: float, w: float, h: float, c := SLATE) -> void: poly([x - w, y, x, y - h, x + w, y], c.darkened(0.08)); poly([x - w, y, x, y - h, x - w * 0.08, y], c.lightened(0.26)); line(x - w, y, x + w, y, c.darkened(0.45), 1.4)
func turret(x: float, y: float, w: float, h: float, s: Color, c := SLATE, top := 18.0) -> void: stones(x - w / 2, y, w, h, s, x + 50.0, 5.0); box(x - w / 2 - 1.4, y - h - 1.0, w + 2.8, 3.0, s.lightened(0.25)); cone(x, y - h, w / 2 + 2.6, top, c)
## A round roof of striped cloth on a dark tent.
func tent(x: float, r: float, y: float, top: float, c: Color) -> void:
	grad(x - r + 2, -y, r * 2 - 4, y, Color("3a3558"), Color("5a4a58"))
	for s: float in [-1.0, 1.0]: poly([x + s * (r - 1), -y, x + s * r * 0.46, -y, x + s * (r - 3), -y * 0.3, x + s * (r - 1), 0], c.darkened(0.10 if s < 0 else 0.32))
	for i in 6: var a := -r - 2 + i * (r * 2 + 4) / 6.0; var e := a + (r * 2 + 4) / 6.0; var cc := (c if i % 2 == 0 else CREAM).darkened(0.05 * i); fan([x + a, -y, x + a * 0.36, -y - (top - y) * 0.5, x, -top, x + e * 0.36, -y - (top - y) * 0.5, x + e, -y], [cc, cc, cc.lightened(0.2), cc, cc]); oval(x + (a + e) / 2, -y - 0.2, (e - a) / 2, 3, cc.darkened(0.14), 0, PI)
	line(x, -top, x, -top - 9, Pal.WOOD, 1.4)
func awning(x0: float, x1: float, y: float, h: float, n: int, c := RED, shift := 3.0) -> void:
	var w := (x1 - x0) / n
	for i in n: var a := x0 + i * w; var u := x0 + shift + i * (x1 - x0 - shift * 2) / n; var uw := (x1 - x0 - shift * 2) / n; var cc := (c if i % 2 == 0 else CREAM).darkened(0.03 * i); poly([a, y, u, y - h, u + uw, y - h, a + w, y], cc); oval(a + w / 2, y - 0.2, w / 2, w * 0.40, cc.darkened(0.12), 0, PI)
func fruit(x: float, y: float, c: Color) -> void:
	for i in 6: dot(x + 2.2 + (i % 3) * 3.8, y - int(i / 3) * 3.0 + (i % 2) * 0.4, 2.4, c.darkened(0.10 * (i % 3))); dot(x + 1.6 + (i % 3) * 3.8, y - 0.8 - int(i / 3) * 3.0, 0.7, Color(1, 1, 1, 0.6))
func pan(x: float, y: float) -> void: oval(x, y, 7, 5, Color("3b4055")); box(x - 7, y - 4.4, 14, 2.2, Color("5d647d")); oval(x, y - 4.6, 5.6, 1.5, Color("f0a04a"))
func loaf(x: float, y: float, z: float) -> void:
	oval(x, y, 9.6 * z, 5.6 * z, Color("8f5122")); oval(x - 0.4 * z, y - 0.6 * z, 8.6 * z, 4.6 * z, Color("e9a24c")); for i in 3: line(x + (-5.6 + i * 4.2) * z, y + z, x + (-2.4 + i * 4.2) * z, y - 3.4 * z, Color("fbe0a4"), 1.5 * z)
func oven() -> void:
	oval(24, 0, 14, 23, Color("a4573f"), PI, TAU); oval(22.6, 0, 11, 20, Color("d08763"), PI, TAU)
	for y: float in [-5, -10, -15]: line(24 - sqrt(1.0 - y * y / 529.0) * 13, y, 24 + sqrt(1.0 - y * y / 529.0) * 13, y, Color("8a4434"), 0.8)
	arch(24, 0, 14, 13, Color("5b2a22")); arch(24, 0, 10.6, 10.4, Color("ffb347"))
func block(x: float, y: float, w := 12.4, h := 8.2, c := PALE) -> void: box(x, y - h, w, h, c.darkened(0.05)); box(x, y - h, w, 2, c.lightened(0.45)); box(x + w * 0.76, y - h + 2, w * 0.24, h - 2, Color(0.15, 0.20, 0.42, 0.26))
func ledge(x: float, y: float, w: float, h: float, light: float) -> void:
	var s := PALE; grad(x, y, w, h, s.lightened(light + 0.12), s.darkened(0.12)); box(x, y, w, 2.6, s.lightened(0.5)); box(x + w - 7, y + 2.6, 7, h - 2.6, Color(0.15, 0.20, 0.42, 0.24)); var a := x + 8.0
	while a < x + w - 3: line(a, y + 3, a, y + h, s.darkened(0.30), 0.9); a += 9.4
func leaves(x: float, y: float) -> void: dot(x - 5, y, 4, Color("4f9147")); dot(x, y - 1, 4.6, Color("66a94e")); dot(x + 5, y - 0.4, 3, Color("4f9147"))
func stall(x: float, c: Color) -> void: box(x - 9, -22, 18, 22, NIGHT); head(x - 1, -9, c); box(x - 9, -11, 18, 11, Pal.WOOD_L); box(x - 9, -11, 18, 1.4, Pal.WOOD_L.lightened(0.3)); line(x - 9, 0, x + 9, -10, Pal.WOOD, 1.6); draw_rect(Rect2(x - 9.6, -22.6, 19.2, 22.6), BEAM, false, 1.6)
## The head of a horse over a half door.
func head(x: float, y: float, c: Color) -> void:
	poly([x - 6, y, x - 5, y - 8, x - 1, y - 11.6, x + 0.4, y - 13.4, x + 1.6, y - 11, x + 8, y - 5.6, x + 7.4, y - 3, x + 4.6, y - 2.6, x + 1.6, y - 4.6, x + 2, y], c); poly([x - 7.4, y, x - 6.4, y - 8, x - 1.6, y - 12.4, x - 0.6, y - 10.4, x - 3.6, y - 7, x - 4, y], c.darkened(0.5)); dot(x + 2, y - 8.4, 0.9, Color("1a1220")); dot(x + 6.6, y - 4.6, 0.6, Color("1a1220"))
func anvil() -> void: box(1, -5, 9, 6, Color("76503a")); poly([-4, -12, 14, -12, 12, -9, 8.4, -8, 9.4, -4.6, 1.6, -4.6, 2.6, -8, -1, -9.4], Color("3b4258")); box(-4, -12.4, 18, 1.4, Color("aeb8cc")); line(10, -15, 3, -19, Pal.WOOD_L, 1.6); box(8.6, -17.4, 5, 4.4, Color("6b7488"))
func forge(tall := 21.0) -> void:
	var s := Color("9a9dab"); stones(-37, 0, 24, 30, s.darkened(0.08), 8.0); poly([-38, -30, -32, -40, -18, -40, -12, -30], s.darkened(0.2)); poly([-38, -30, -32, -40, -26, -40, -28, -30], s.lightened(0.15)); chimney(-31, -39, 12, tall, s); arch(-25, 0, 17, 21, Color("4a2a2a")); arch(-25, 0, 13, 17, Color("ff9436")); arch(-25, 0, 8, 10, Color("ffe08a"))
func shield(x: float, y: float, z := 1.0) -> void: oval(x, y, 5.6 * z, 6.6 * z, Color("d9dee8")); oval(x, y, 4.2 * z, 5.2 * z, Color("c8443a")); dot(x, y, 1.6 * z, GOLD)
func sword(x: float, y: float, h: float) -> void: line(x, y, x, y - h, Color("dfe6f0"), 2.2); line(x - 3.4, y - h * 0.26, x + 3.4, y - h * 0.26, GOLD, 1.8); line(x, y, x, y - h * 0.24, Color("6b4a33"), 2.0)
func cauldron(x: float, y: float) -> void: oval(x, y - 8, 8.4, 8, IRON); box(x - 8.6, y - 15.4, 17.2, 2.4, Color("5d647d")); oval(x, y - 15.4, 7, 1.8, Color("7bff8a")); line(x - 5, y - 2, x - 6, y + 1, IRON, 2); line(x + 5, y - 2, x + 6, y + 1, IRON, 2)
func bottles(x: float, y: float) -> void:
	for q: Array in [[0.0, "e0453f"], [5.2, "4e8ef0"], [10.0, "5cc85a"], [13.8, "c464e0"]]: dot(x + q[0], y, 2.1, Color(q[1])); box(x + q[0] - 0.7, y - 4.0, 1.4, 3, Color(q[1]).lightened(0.4))
func flask(x: float, y: float, z: float, cap := Color("a8713f")) -> void:
	var g := Color("dff6ff"); poly([x - 2.6 * z, y - 15 * z, x + 2.6 * z, y - 15 * z, x + 2.6 * z, y - 8 * z, x + 9 * z, y + z, x - 9 * z, y + z, x - 2.6 * z, y - 8 * z], g); dot(x, y, 10.4 * z, g); dot(x, y, 8.8 * z, Color("45c95c")); oval(x, y - 5 * z, 7.4 * z, 2 * z, Color("a8ff9e")); dot(x - 3.4 * z, y - 2.6 * z, 2.0 * z, Color("d9ffd2")); dot(x + 2.6 * z, y + 2 * z, 1.3 * z, Color("b6ffae")); dot(x - 0.6 * z, y + 4.4 * z, 1.0 * z, Color("b6ffae")); box(x - 3 * z, y - 17.4 * z, 6 * z, 3.6 * z, cap)
func mug(x: float, y: float, c := Color("e8a63e")) -> void: oval(x + 4, y + 5, 4.6, 5.6, Color("7d4a28")); box(x, y, 7.6, 9, c); box(x - 0.6, y - 2, 8.8, 3.4, Color("fff6e0")); ring(x + 8, y + 4.6, 2.6, c, 1.6, -PI / 2, PI / 2)
func fish(x: float, y: float, z := 1.0, c := Color("cfdce8")) -> void: poly([x, y, x + 2.6 * z, y + 5 * z, x + 1.6 * z, y + 12 * z, x + 2.8 * z, y + 16 * z, x - 2.8 * z, y + 16 * z, x - 1.6 * z, y + 12 * z, x - 2.6 * z, y + 5 * z], c); poly([x, y, x + 2.6 * z, y + 5 * z, x + 1.6 * z, y + 12 * z, x, y + 13 * z], Color("8ea6bd"))
func pond(a: float, b: float, c: Color) -> void:
	fan([a, 0, a + 6, -5, b - 6, -5, b, 0, b - 5, 4, a + 5, 4], [c, c.lightened(0.25), c.lightened(0.18), c, c.darkened(0.18), c.darkened(0.18)]); for i in 6: var x := a + 6 + i * (b - a - 18) / 6.0; line(x, -2.6 + (i % 3) * 2.2, x + 7 + 3 * (i % 2), -2.6 + (i % 3) * 2.2, Color(1, 1, 1, 0.55), 0.9)
func mask(x: float, y: float, c: Color, way: float) -> void: oval(x, y, 6, 7, NIGHT); oval(x, y - 0.4, 5, 6, c); dot(x - 1.9, y - 2, 0.9, NIGHT); dot(x + 1.9, y - 2, 0.9, NIGHT); ring(x, y + (2.8 if way < 0 else 0.4), 2.4, NIGHT, 1.0, 0.3 if way > 0 else PI + 0.3, PI - 0.3 if way > 0 else TAU - 0.3)
## The mouth of a mine between two posts, and a cart on rails in it.
func mouth(x: float, w: float, h: float) -> void: arch(x, 0, w, h, Color("1f1722")); box(x - w / 2 - 1.4, -h + 2, 3.4, h - 2, Pal.WOOD_L); box(x + w / 2 - 2.4, -h + 2, 3.4, h - 2, Pal.WOOD); box(x - w / 2 - 4, -h - 1, w + 8, 4.4, Pal.WOOD_L.lightened(0.15)); box(x - w / 2 - 4, -h + 2.6, w + 8, 1, Pal.WOOD_D)
func tub(x: float, w: float) -> void: line(x - w * 0.95, 1.4, x + w * 0.95, 1.4, Color("6b7488"), 1.4); poly([x - w / 2, -12, x + w / 2, -12, x + w * 0.36, -2.6, x - w * 0.36, -2.6], Color("5a4a48")); box(x - w / 2 - 1, -13, w + 2, 2, Color("8b7a70")); dot(x - w * 0.26, -1.4, 2.4, NIGHT); dot(x + w * 0.26, -1.4, 2.4, NIGHT)
func nuggets(x: float, y: float) -> void:
	for q: Array in [[-7, 1.4, 3.4], [-1, 0, 4.2], [5.4, 1, 3.6], [-4, -2, 3], [2, -3, 2.8]]: dot(x + q[0], y + q[1], q[2], Color("d9962e")); dot(x + q[0] - 0.6, y + q[1] - 0.8, q[2] * 0.7, Color("ffd95e"))
func veins(list: Array) -> void:
	for q: Array in list: line(q[0], q[1], q[2], q[3], Color("ffcf4a"), 2.8); line(q[0], q[1] - 0.6, q[2], q[3] - 0.6, Color("fff0b0"), 1.0)
## The wooden tower over a shaft: half as wide at the top.
func derrick(x: float, foot: float, h: float) -> void:
	for s: float in [-1.0, 1.0]: line(x + s * foot, 0, x + s * foot * 0.3, -h, Pal.WOOD_L if s < 0 else Pal.WOOD, 3.2)
	var n := maxi(2, roundi(h / 18.0))
	for i in n: var a := foot * (1.0 - 0.7 * i / n); var b := foot * (1.0 - 0.7 * (i + 1) / n); var y := -h * i / n; var y2 := -h * (i + 1) / n; line(x - a, y, x + b, y2, Pal.WOOD.darkened(0.15), 1.4); line(x + a, y, x - b, y2, Pal.WOOD.darkened(0.15), 1.4); line(x - b, y2, x + b, y2, Pal.WOOD_L, 2)
func pillar(x: float, y: float, h: float, s := Color("f4eee2")) -> void: box(x + 6, y - h, 3, h, Color(0.12, 0.15, 0.36, 0.24)); grad(x, y - h, 6.6, h, s, s.darkened(0.08)); box(x + 4.2, y - h, 2.4, h, Color(0.12, 0.15, 0.36, 0.16)); box(x, y - h, 1.6, h, Color.WHITE); box(x - 1.6, y - h - 2, 9.8, 3, s); box(x - 1.6, y - 2.6, 9.8, 2.8, s.darkened(0.06))
func nest(x: float, y: float, w: float) -> void:
	for i in 26: var a := x - w + i * w * 0.079; var b := y - 2.6 * Pal.hash1(i * 3.0); line(a, b + 1, a + 5.0 * (Pal.hash1(i * 5.0) - 0.2), b - 5, STRAW.darkened(0.15 + 0.35 * Pal.hash1(i * 7.0)), 1.6); line(a - 3, b, a + 5, b - 1.6, Color("d9ad68").darkened(0.30 * Pal.hash1(i * 9.0)), 1.6)
## One floor of the arena, seen a little from above: from y down to foot, with arches in it.
func tier(r: float, y: float, foot: float, n: int, gap := -1) -> void:
	var s := Color("e6cb9c"); var v := PackedVector2Array(); var col := PackedColorArray(); for i in 13: var u := i / 12.0; v.append(Vector2(-r + r * 2 * u, y + 8 * sin(u * PI))); col.append(s.lightened(0.28 - 0.1 * u).darkened(0.36 * u))
	for i in 13: var u := 1.0 - i / 12.0; v.append(Vector2(-r + r * 2 * u, foot + 6 * sin(u * PI))); col.append(s.darkened(0.12 + 0.36 * u))
	draw_polygon(v, col); var h := foot - y
	for i in n:
		if i == gap: continue
		var a := (i - (n - 1) * 0.5) * 3.08 / n; var x := sin(a) * (r - 2); var w := 60.0 / n * cos(a) + 1.0; var b := foot + 1.0 + 7.0 * cos(a) - h * 0.10; arch(x, b, w, h * 0.66, Color("5b4358")); line(x + w / 2 + 0.6, b - h * 0.5, x + w / 2 + 0.6, b, s.lightened(0.3), 0.9)
	rim(r, y)
func rim(r: float, y: float, c := Color("e6cb9c")) -> void:
	var p := PackedVector2Array(); for i in 13: p.append(Vector2(-r - 1 + (r * 2 + 2) * i / 12.0, y + 0.6 + 8 * sin(i / 12.0 * PI)))
	draw_polyline(p, c.lightened(0.42), 2.6, true); for i in p.size(): p[i].y += 2.0
	draw_polyline(p, c.darkened(0.40), 1.0, true)


# ---- level 1: the business as it starts

func first() -> void:
	var W := Pal.WOOD; var L := Pal.WOOD_L; var s := Color("b9b2a6")
	match k:
		1:        # a hut, a fence and a strip of wheat
			wall(-34, 0, 26, 15, PLASTER, 2); roof(-38, -4, -14, 15, 6, 5, STRAW); door(-21, 0, 8, 11, L)
			fence(0, 32, -1); post(16, 0, 21, 1.8); line(8, -16, 24, -16, W, 1.6); poly([11, -18, 21, -18, 20, -8, 12, -8], Color("5b79a8")); dot(16, -21.4, 3.4, STRAW.lightened(0.2)); poly([11, -23, 21, -23, 18, -28, 14, -28], W); wheat(-2, 34, 4.0)
		2:        # a board on two barrels under a piece of canvas
			for x: float in [-21, 21]: post(x, 0, 33 if x < 0 else 38)
			poly([-26, -30, 26, -36, 22, -43, -20, -38], Color("cbb287")); poly([-26, -30, 0, -33, 1, -40.4, -20, -38], Color("e2cda4")); line(-26, -30, 26, -36, Color("9c855c"), 1.2)
			barrel(-12, 0, 0.95); barrel(12, 0, 0.95); box(-22, -14.4, 44, 3, L.lightened(0.3)); fruit(-15, -16.6, Color("e2463b")); loaf(8, -17.6, 0.62)
		3:        # only an oven and a table
			post(-32, 0, 30); post(4, 0, 30); roof(-36, 8, -28, 11, 5, 5, STRAW); chimney(20, -14, 8, 16, Color("c07a5e")); oven()
			box(-30, -12, 32, 2.6, L.lightened(0.25)); for x: float in [-27, -2]: box(x, -10, 2, 10, W)
			for i in 3: loaf(-23 + i * 9, -15, 0.45)
			sack(-14, 0, 0.8)
		4:        # a rock and somebody's pick
			rock([-32, 0, -28, -16, -17, -27, -6, -23, 4, -10, 12, 0], PALE, 0.6); leaves(-17, -27); block(10, 0); block(24, 0, 10, 7); line(-2, 0, 13, -22, L, 2.0); poly([5, -23, 13, -24.6, 21, -17, 13, -21], Color("5d647d"))
		5:        # one open stall and a rail
			post(-32, 0, 26); wall(-31, 0, 30, 21, Color("c08a58"), 1); stall(-16, Color("8f5c3a")); roof(-36, 4, -21, 13, 6, 5, STRAW); fence(6, 34, 0); bale(13, 1, 1.1); bale(23, 1, 0.9)
		6:        # a hearth in the open and an anvil on a stump
			put(4, 0, 0.78); forge(9.0); put(); post(2, 0, 27); post(33, 0, 23); poly([-4, -26, 37, -21, 35, -26, -2, -32], Color("7d6450")); poly([-4, -26, 16, -23.6, 16, -29, -2, -32], Color("9b8068")); put(11, 0, 1.0); anvil(); put()
		7:        # a small violet tent and a cauldron
			var v := Color("7a63c4"); poly([-8, 0, 8, -36, 32, 0], v.darkened(0.12)); poly([-8, 0, 8, -36, 10, 0], v.lightened(0.18)); poly([4, 0, 8.4, -23, 15, 0], NIGHT); line(8, -36, 8, -41, W, 1.6); for q: Array in [[-1, -8], [22, -9], [14, -20]]: dot(q[0], q[1], 1.6, Color("ffe08a"))
			cauldron(-22, 0); box(20, -8, 18, 2.4, L.lightened(0.2)); box(22, -6, 1.8, 6, W); box(34, -6, 1.8, 6, W); bottles(22.6, -10)
		8:        # one room and a mug on the wall
			stones(-26, 0, 46, 5, s, 6.0); wall(-26, -4, 46, 18, PLASTER, 4); roof(-31, 25, -21, 16, 8, 8, STRAW); chimney(8, -32, 7, 10); door(-3, 0, 10, 16, Color("a5562f")); pane(-20, -17, 8, 7); pane(8, -17, 8, 7); arm(-26, -20, -1.0); line(-34, -20, -34, -16, IRON, 1); mug(-38, -13); barrel(27, 1, 0.8)
		9:        # one tent and two crates
			tent(-4, 18, 23, 41, Color("4fa05a")); box(-15, -9, 22, 9, L); box(-17, -11, 26, 2.4, L.lightened(0.35)); for i in 3: poly([-13 + i * 7, -11, -12 + i * 7, -16, -7.8 + i * 7, -16, -6.8 + i * 7, -11], [RED, Color("e9b84a"), Color("4e8ef0")][i])
			crate(18, 1, 12, 9, Color("b98553")); for i in 3: dot(21 + i * 3.2, -9, 2, Color("e2463b"))
		10:        # a low tower with a crooked hat
			var c := Color("c6c3d6"); var v := Color("5a62c8"); stones(-12, 0, 26, 30, c, 4.0); fan([-18, -28, -8, -36, -2, -47, 9, -54, 7, -45, 12, -37, 20, -28], [v, v.lightened(0.25), v.lightened(0.4), v.lightened(0.4), v, v.darkened(0.15), v.darkened(0.3)]); poly([9, -54, 7, -45, 12, -37, 20, -28, 6, -28, 2, -40], Color(0.05, 0.03, 0.30, 0.28)); line(-18, -28, 20, -28, v.darkened(0.4), 1.6)
			door(1, 0, 9, 16, Color("5a3f94")); box(-32, -10, 16, 2.4, L.lightened(0.2)); box(-30, -8, 2, 8, W); box(-20, -8, 2, 8, W); poly([-29, -10, -28, -14, -19, -14, -18, -10], Color("f7efdc")); line(-23.6, -14, -23.6, -10, Color("b8a988"), 0.8)
		11:        # a plank over the water and one boat
			pond(-36, 38, Color("4a9fd6")); for x: float in [6, 18, 30]: line(x, 1, x, -9, Pal.WOOD_D, 2.2)
			box(0, -10, 38, 3, L.lightened(0.15)); post(31, -9, 20, 2.0); line(22, -28, 33, -28, W, 1.6); fish(25, -27, 0.75); crate(8, -10, 10, 8, Color("b98553"))
		12:        # a wooden landing and a small boat
			pond(-40, 40, Color("3d8fcf")); for x: float in [18, 28, 38]: line(x, 2, x, -10, Pal.WOOD_D, 2.4)
			box(14, -11, 28, 3, L.lightened(0.15)); crate(22, -11, 10, 8); post(38, -10, 16, 2.0)
		13:        # boards, two poles and a curtain
			box(-34, -8, 68, 8, W); box(-36, -10, 72, 2.8, L.lightened(0.25)); for i in 9: box(-32 + i * 8, -7, 0.8, 7, Pal.WOOD_D)
			for x: float in [-29, 29]: post(x, -9, 33)
			line(-31, -40, 31, -40, L, 2.2); for i in 10: var c := Color("d23b3b").darkened(0.14 * (i % 2) + 0.012 * i); poly([-27 + i * 5.4, -39, -21.6 + i * 5.4, -39, -21.6 + i * 5.4, -11 - (i % 2), -27 + i * 5.4, -11 - (i % 2)], c)
			mask(-7, -26, Color("fff6e0"), 1.0); mask(7, -26, Color("ffd45e"), -1.0)
		14:        # the first hole in the hill
			gem(20, -10, 5, 22, 4, Color("e567d8")); rock([-34, 0, -29, -18, -16, -31, 0, -34, 16, -25, 28, -10, 32, 0], Color("7d7f98"), 0.62); gem(-24, -3, 4.4, 17, -3, Color("3fc4ee")); mouth(0, 20, 20); tub(2, 15); gem(0, -12.6, 2.4, 6, 0, Color("3fc4ee")); gem(4, -12.6, 2.0, 5, 1, Color("e567d8"))
		15:        # a ring of planks round some sand
			oval(0, -14, 36, 8, Color("8a6845")); oval(0, -13, 34, 6.6, Color("d8b77c")); for x: float in [-11, 11]: line(x, -13, x, -27, W, 2.0); line(x - 5, -22, x + 5, -22, W, 1.6); dot(x, -29, 3.2, STRAW); box(x - 3, -24, 6, 7, RED if x < 0 else Color("4e8ef0"))
			for i in 13: var u := i / 12.0; var x := -36 + 72 * u; var y := -14 + 13 * sin(u * PI); box(x - 2.7, y - 7, 5.4, 9 + 1.5 * sin(u * PI), L.darkened(0.06 + 0.22 * u + 0.08 * (i % 2)))
			for i in 12: var u := i / 12.0; var e := (i + 1) / 12.0; line(-36 + 72 * u, -19 + 13 * sin(u * PI), -36 + 72 * e, -19 + 13 * sin(e * PI), L.lightened(0.25), 1.6)
		16:        # a hill, a hole and a cart
			rock([-34, 0, -31, -17, -20, -30, -6, -33, 8, -22, 18, -8, 22, 0], Color("a88a6c"), 0.66); veins([[-26, -18, -20, -24], [2, -20, 8, -14]]); mouth(-7, 20, 20); tub(24, 16); nuggets(24, -14); line(-10, 1.4, 30, 1.4, Color("6b7488"), 1.4)
		17:        # a stone house with a coin over the door
			var w := Color("e4ddd0"); box(-28, -3, 56, 3, w.darkened(0.08)); stones(-24, -2, 48, 26, w, 3.0, 5.0); poly([-28, -28, 0, -45, 28, -28], SLATE.darkened(0.12)); poly([-28, -28, 0, -45, 0, -41, -21, -28], SLATE.lightened(0.28)); poly([-19, -29, 0, -40, 19, -29], w); coin(0, -33, 4.6); door(0, -2, 13, 20, Color("8a5530")); pane(-18, -18, 7, 8); pane(11, -18, 7, 8)
		18:        # a stone house with a round window, and the first coins
			var w := Color("cfc9c0"); stones(-25, 0, 50, 32, w, 5.0, 5.0); for i in 6: box(-25 + i * 8.9, -37, 5.4, 5.4, w.lightened(0.08).darkened(0.03 * i))
			door(0, 0, 13, 17, Color("8a5530")); dot(0, -24, 5.8, Color("6b6f86")); coin(0, -24, 4.6); pane(-19, -21, 6, 8); pane(13, -21, 6, 8); heap(31, 1, 2, 3.6)
		19:        # a low rock with a nest on it
			rock([-28, 0, -23, -12, -17, -24, 16, -24, 21, -11, 28, 0], Color("a3a4b0"), 0.60); oval(-21, -10, 5, 2.4, Color("6aa84c")); oval(20, -9, 5, 2.4, Color("6aa84c")); nest(0, -25, 17); post(33, 0, 18, 2); crate(26, 1, 11, 7); for i in 4: line(-6, -4 - i * 5.4, 4, -4 - i * 5.4, L, 1.6)
			line(-6, 0, -6, -24, L, 1.6); line(4, 0, 4, -24, L, 1.6)


# ---- the second look

func second() -> void:
	var W := Pal.WOOD; var L := Pal.WOOD_L; var s := Color("b9b2a6")
	match k:
		1:        # a small mill beside the hut
			wall(-34, 0, 26, 15, PLASTER, 2); roof(-38, -4, -14, 15, 6, 5, STRAW); door(-21, 0, 8, 11, L)
			put(2, 0, 0.8); mill(); put(); wheat(-36, 36, 5.0)
		2:        # a straight striped roof over a counter
			for x: float in [-26, 26]: post(x, 0, 38)
			box(-25, -36, 50, 22, Color(0.13, 0.10, 0.28, 0.42)); awning(-32, 32, -34, 13, 8); line(-29, -47.4, 29, -47.4, Color("ffd778"), 1.6)
			grad(-28, -14, 56, 14, L.lightened(0.12), W); box(-30, -16, 60, 3, L.lightened(0.35)); for i in 7: box(-28 + i * 8.6, -12, 0.8, 12, Pal.WOOD_D)
			fruit(-25, -18, Color("e2463b")); fruit(-10, -18, Color("7fbf45")); pan(18, -19)
		3:        # a thatched house, the oven beside it
			stones(-32, 0, 38, 5, s, 2.0, 3.0); wall(-32, -4, 38, 16, Color("f6e3bd"), 3); roof(-36, 10, -19, 17, 8, 8, STRAW); door(-23, 0, 9, 15, Color("c2643a")); pane(-11, -16, 13, 7); chimney(20, -14, 8.4, 22, Color("c07a5e")); oven(); loaf(-13, -28, 0.8)
		4:        # the first two steps cut, and blocks on a sledge
			ledge(-34, -31, 28, 15, 0.22); ledge(-37, -16, 44, 16, 0.05); leaves(-24, -34)
			for q: Array in [[14, -36, 10], [36, -34, 0]]: line(q[0], 0, 25, -38, W, 2.4)
			line(25, 0, 25, -38, L, 2.0); line(25, -36, 25, -20, IRON, 1.0); block(19, -11.6, 12, 8); block(12, 0); block(26, 0)
		5:        # a low house with two horses in it
			stones(-35, 0, 60, 5, s, 5.0, 2.5); wall(-35, -4, 60, 19, Color("c08a58"), 1); stall(-22, Color("8f5c3a")); stall(2, Color("e0d3c0")); roof(-39, 29, -22, 15, 8, 8, Color("a8744a")); bale(33, 1, 1.1); bale(-37, 1, 0.8); ring(-10, -29, 3.0, Color("e8d9b0"), 1.6, -PI * 1.25, PI * 0.25)
		6:        # the hearth has a wooden shop beside it
			wall(-12, 0, 44, 22, Color("a9794f"), 1); for i in 8: box(-8 + i * 5.2, -20, 0.8, 18, Color("85593a"))
			roof(-16, 37, -21, 13, 7, 7, Color("7d6450")); put(-4, 0, 0.9); forge(12.0); put(); box(-4, -18, 22, 18, NIGHT); grad(-4, -17.4, 22, 17, Color(1.0, 0.5, 0.2, 0.35), Color(1.0, 0.5, 0.2, 0.08)); put(1, 0, 0.92); anvil(); put(); shield(26, -11, 0.9)
		7:        # a narrow house with a pointed roof
			var v := Color("7a63c4"); stones(-12, 0, 32, 6, Color("a9a6b4"), 2.0, 3.5); wall(-12, -5, 32, 20, PLASTER.darkened(0.06), 2); fan([-18, -24, 0, -50, 4, -56, 8, -50, 26, -24], [v.darkened(0.05), v.lightened(0.3), v.lightened(0.35), v, v.darkened(0.3)]); poly([4, -56, 8, -50, 26, -24, 9, -24], Color(0.10, 0.06, 0.30, 0.24)); line(-18, -24, 26, -24, v.darkened(0.45), 2); dot(4, -35, 4.4, BEAM); dot(4, -35, 3.2, Color("b8ff9a"))
			pane(-9, -20, 14, 10, Color("ffe7a0")); bottles(-6.6, -12); door(13, 0, 8, 15, Color("5f4aa3")); arm(20, -27, 1.0); flask(31, -15, 0.55); cauldron(-26, 0)
		8:        # stone below, rooms under the roof
			stones(-30, 0, 54, 19, Color("c3baab"), 6.0); roof(-35, 29, -18, 24, 11, 11, Color("a8744a")); chimney(12, -36, 8, 14); for x: float in [-24, 0]: gable(x, x + 19, -19, 18, Color("a8744a"), PLASTER, 3.0); pane(x + 6.4, -27, 6, 6)
			door(-3, 0, 11, 16, Color("a5562f")); pane(-24, -14, 9, 8); pane(10, -14, 9, 8); arm(-30, -20, -0.8); mug(-40, -15); barrel(30, 1, 0.85)
		9:        # two tents
			tent(-20, 17, 26, 46, Color("4fa05a")); tent(16, 20, 31, 56, Color("3f7fc4")); box(-2, -10, 32, 10, L); box(-4, -12, 36, 2.6, L.lightened(0.35)); for i in 4: poly([-1 + i * 7.4, -12, i * 7.4, -18, 4.4 + i * 7.4, -18, 5.4 + i * 7.4, -12], [Color("c8443a"), Color("e9b84a"), Color("4e8ef0"), Color("9a5fc4")][i])
			crate(-32, 1, 12, 9, Color("b98553")); for i in 3: dot(-29 + i * 3.2, -9, 2, Color("e2463b"))
			barrel(-12, 1, 0.8)
		10:        # the tower is up, the top room is lit
			var c := Color("c6c3d6"); var v := Color("5a62c8"); fan([-12, 0, -8, -12, -8, -40, 9.4, -40, 9.4, -12, 14, 0], [c.darkened(0.1), c.lightened(0.2), c.lightened(0.25), c, c.darkened(0.12), c.darkened(0.2)]); poly([5, 0, 5, -40, 9.4, -40, 9.4, -12, 14, 0], Color(0.10, 0.08, 0.36, 0.24)); for i in 6: line(-8 + (i % 2) * 5, -7 - i * 5, -2 + (i % 2) * 6, -7 - i * 5, c.darkened(0.22), 0.9)
			box(-12, -49, 25.6, 10, c.lightened(0.08)); box(6, -49, 7.6, 10, SHADE); for x: float in [-7, 1, 9]: arch(x, -40, 4.6, 8, NIGHT); arch(x, -40, 3.4, 7, Color("d9b0ff"))
			fan([-18, -48, -8, -55, -2, -65, 8, -71, 6, -63, 11, -55, 20, -48], [v, v.lightened(0.25), v.lightened(0.4), v.lightened(0.4), v, v.darkened(0.15), v.darkened(0.3)]); poly([8, -71, 6, -63, 11, -55, 20, -48, 6, -48, 2, -59], Color(0.05, 0.03, 0.30, 0.28)); line(-18, -48, 20, -48, v.darkened(0.4), 1.8); door(1, 0, 9, 16, Color("5a3f94"))
			stones(-34, 0, 20, 13, c, 3.0); roof(-37, -12, -12, 9, 5, 5, v); pane(-27, -10, 6, 6, Color("d9c2ff"))
		11:        # a small hut on posts
			pond(-40, 40, Color("4a9fd6")); for x: float in [4, 15, 26, 36]: line(x, 1, x, -11, Pal.WOOD_D, 2.2)
			wall(8, -11, 26, 15, Color("b9a184"), 2, W); roof(4, 38, -25, 13, 6, 6, STRAW); door(15, -11, 7, 11, Color("4f7690")); pane(23, -21, 7, 6); box(-2, -12, 42, 3, L.lightened(0.15)); box(-2, -9, 42, 1.4, Pal.WOOD_D)
			line(-30, 0, -30, -27, W, 2.2); line(-10, 0, -10, -27, W, 2.2); line(-32, -26, -8, -26, L, 1.8); fish(-25, -25, 0.8); fish(-16, -25, 0.8)
		12:        # a stone quay and a ship with one mast
			pond(-42, 42, Color("3d8fcf")); stones(20, 2, 22, 11, s, 7.0); box(19, -11, 24, 2.2, Color("e0d8c8")); crate(29, -11, 11, 9); barrel(24, -11, 0.7); post(40, -10, 22, 2.0); lantern(40, -30)
		13:        # a wooden house with a lit stage
			box(-36, -3, 72, 3, Color("d8cdbb")); wall(-33, -2, 66, 34, Color("c08a58"), 5); poly([-39, -35, 0, -56, 39, -35], Color("8a5a3c")); poly([-39, -35, 0, -56, 0, -52, -31, -35], Color("b98a60")); poly([-27, -36.4, 0, -50.6, 27, -36.4], PLASTER); poly([0, -50.6, 27, -36.4, 4, -36.4], SHADE)
			arch(0, -3, 42, 31, L.lightened(0.2)); arch(0, -3, 38, 29, Color("4a1420")); fan([-14, -3, -14, -19, 0, -26, 14, -19, 14, -3], [Color("ffcf7a"), Color("c8743a"), Color("8a3a34"), Color("c8743a"), Color("ffcf7a")]); for w: float in [-1.0, 1.0]: poly([0, -32, w * 12, -30, w * 18, -24, w * 19, -3, w * 10, -3, w * 12, -12, w * 9, -20], Color("d23b3b").darkened(0.0 if w < 0 else 0.16)); line(w * 10, -13, w * 18.4, -10, GOLD, 1.4)
			box(-20, -5, 40, 3, L); mask(-6, -42, Color("fff6e0"), 1.0); mask(6, -42, Color("ffd45e"), -1.0)
		14:        # a deeper hole, and the crystals show
			gem(-14, -28, 5.6, 26, -4, Color("3fc4ee")); gem(20, -22, 6, 28, 4, Color("e567d8")); rock([-39, 0, -35, -21, -23, -36, -8, -43, 7, -39, 20, -31, 32, -19, 38, 0], Color("7d7f98"), 0.62); gem(-29, -4, 4.6, 19, -4, Color("56d8c8")); gem(12, -26, 2.6, 11, 2, Color("3fc4ee")); mouth(0, 23, 23); dot(-8, -17, 1.6, Color("ffe9ac")); tub(1, 18); gem(-3.4, -12.6, 2.4, 6.4, -1, Color("3fc4ee")); gem(2, -12.6, 2.8, 8, 0, Color("e567d8")); gem(6.4, -12.6, 2.2, 5.4, 1, Color("7ce06a"))
		15:        # a low wall of stone round the sand
			oval(0, -26, 40, 8.6, Color("e6cb9c").darkened(0.42)); oval(0, -24, 36, 6.4, Color("caa56c")); tier(40, -26, -4, 7, 3); gate(); for x: float in [-29, 29]: line(x, -24, x, -47, W, 1.6)
		16:        # a winding tower over the shaft
			rock([-39, 0, -36, -20, -26, -37, -12, -44, 1, -37, 11, -22, 18, 0], Color("a88a6c"), 0.66); veins([[-31, -22, -26, -29], [-18, -37, -11, -35], [0, -28, 6, -21]]); derrick(24, 13, 46); mouth(-11, 21, 22); tub(-6, 20); nuggets(-5, -14.6)
		17:        # two columns before the door
			var w := Color("ece5d8"); for i in 2: box(-33 + i * 2.4, -3 - i * 3, 66 - i * 4.8, 3, w.darkened(0.05 + 0.05 * i)); box(-33 + i * 2.4, -3 - i * 3, 66 - i * 4.8, 0.9, Color.WHITE)
			stones(-26, -6, 52, 34, Color("a9b4cc"), 3.0, 5.0); box(-7, -30, 14, 24, Color("6a4a2c")); box(-6, -29, 12, 23, Color("a8713f")); line(0, -29, 0, -6, Color("6a4a2c"), 1.2); for x: float in [-24, -15, 8, 17]: pillar(x, -6, 34, w)
			box(-31, -46, 62, 6, w); box(-31, -46, 62, 1.2, Color.WHITE); poly([-35, -46, 0, -66, 35, -46], SLATE.darkened(0.12)); poly([-35, -46, 0, -66, 0, -62, -28, -46], SLATE.lightened(0.28)); poly([-26, -47, 0, -61, 26, -47], w.darkened(0.04)); coin(0, -52, 5.4)
		18:        # a tower at each side
			var w := Color("d6d0c6"); stones(-26, 0, 52, 36, w, 5.0, 5.0); for i in 6: box(-24 + i * 8.8, -41, 5.4, 5.4, w.lightened(0.08).darkened(0.03 * i))
			for x: float in [-29, 29]: turret(x, 0, 15, 42, w.lightened(0.05) if x < 0 else w.darkened(0.12)); pane(x - 2.2, -34, 4.4, 7)
			door(0, 0, 15, 19, Color("8a5530")); dot(0, -28, 8.0, Color("6b6f86")); coin(0, -28, 6.4); for q: Array in [[14, 3], [22, 5]]: for i in q[1]: oval(q[0], 0.4 - i * 2.2, 4.6, 1.9, Color("b87420")); oval(q[0], -0.4 - i * 2.2, 4.4, 1.6, Color("ffd45e"))
		19:        # a taller rock, with a door in it
			rock([-30, 0, -25, -13, -19, -26, -19, -40, 18, -40, 18, -24, 24, -11, 31, 0], Color("a3a4b0"), 0.60); line(-13, -36, -10, -20, Color("a3a4b0").darkened(0.24), 1.2); for q: Array in [[-22, -12], [18, -23]]: oval(q[0], q[1], 6, 2.6, Color("6aa84c"))
			box(-26, -44, 52, 3.6, L.lightened(0.15)); box(-26, -40.4, 52, 1.4, Pal.WOOD_D); line(-19, -26, -25, -41, W, 2.0); line(18, -26, 25, -41, W, 2.0); nest(0, -45, 18); arch(0, 0, 13, 17, Color("6d6a7c")); arch(0, 0, 10, 14.6, Color("8a5530"))


func mill(cap := SLATE) -> void:
	fan([1, 0, 6, -43, 22, -43, 28, 0], [PLASTER, PLASTER.lightened(0.2), PLASTER.darkened(0.10), PLASTER.darkened(0.18)]); poly([18, 0, 17, -43, 22, -43, 28, 0], SHADE); stones(1, 0, 27, 6, Color("b9b2a6"), 3.0, 3.0)
	poly([4, -42, 6.6, -51, 14, -56, 21.4, -51, 24, -42], cap.darkened(0.05)); poly([4, -42, 6.6, -51, 14, -56, 12, -42], cap.lightened(0.24)); door(14, -5, 7, 11); pane(11.4, -31, 5.4, 6.4)
func gate() -> void:
	arch(0, 2, 20, 26, Color("e6cb9c").lightened(0.3)); arch(0, 2, 15, 22, Color("3a2438")); for i in 4: line(-4.8 + i * 3.2, -17, -4.8 + i * 3.2, 1, Color("8d93a8"), 0.9)
	line(-7, -8, 7, -8, Color("8d93a8"), 0.9)


# ---- the best look: what stands behind the full one, and before it

func behind() -> void:
	match k:
		0:        # a stone step with a gold edge, and gold up both sides
			for q: Array in [[-42, 3.4, 84], [-37, -1.6, 74]]: box(q[0], q[1] - 5, q[2], 5, Color("cfc8bd")); box(q[0], q[1] - 5, q[2], 1.6, Color("fff6e4")); edge(q[0], q[1] - 0.6, q[0] + q[2], q[1] - 0.6, 1.6)
			heap(-31, -7, 4, 3.8); heap(26, -7, 5, 3.8)
		1: put(-33, 0, 0.92); mill(Color("e9a93a")); put()
		2: for x: float in [-38, 38]: lamp(x, 1, 44)
		4:        # a wall of white marble behind the old cut, and a second crane on it
			var m := Color("f3eee4"); grad(-43, -62, 44, 62, m.lightened(0.3), m.darkened(0.16)); box(-43, -62, 44, 2.6, Color.WHITE); box(-7, -59.4, 8, 59.4, SHADE); for x: float in [-32, -20]: line(x, -59, x, -46, m.darkened(0.22), 0.9)
			line(-38, -61, -38, -74, Pal.WOOD, 2.6); line(-39, -73, -16, -69.6, Pal.WOOD, 2.2); line(-38, -65, -27, -71, Pal.WOOD, 1.4); line(-17, -69.6, -17, -65, IRON, 1.0)
		6: turret(27, 0, 20, 48, Color("9a9dab"), Color("55647f"), 20.0); pane(24, -42, 6, 8)
		7: var v := Color("7a63c4"); wall(-38, 0, 22, 40, PLASTER.darkened(0.06), 2); cone(-27, -39, 14, 24, v); pane(-31, -34, 8, 10, Color("ffe7a0")); spike(-27, -62, 8)
		8: turret(32, 0, 19, 53, Color("d3cabb"), SLATE, 17.0); spike(32, -69, 6); for y: float in [-49, -34]: pane(29, y, 6, 8)
		9: for q: Array in [[-17, 14, 42, 63, "c8443a"], [18, 14, 42, 63, "8a5fc4"]]: tent(q[0], q[1], q[2], q[3], Color(q[4]))
		10:
			var c := Color("c6c3d6"); stones(20, 0, 19, 46, c, 6.0, 5.0); box(8, -40, 14, 3, c.lightened(0.3)); box(8, -37, 14, 1.4, c.darkened(0.3)); line(12, -37, 20, -28, c.darkened(0.2), 2.0); box(18, -48, 23, 3.4, c.lightened(0.25)); cone(29.5, -47, 14, 24, Color("5a62c8")); edge(16, -47, 43, -47); spike(29.5, -70, 7); pane(26.4, -41, 6, 9, Color("d9c2ff"), Color("5d5a78")); pane(26.4, -22, 6, 9, Color("d9c2ff"), Color("5d5a78"))
		11:
			for i in 6: var a := 8.0 - i * 0.6; poly([-27 - a, -3 - i * 9.4, -27 + a, -3 - i * 9.4, -27 + a - 0.6, -12.4 - i * 9.4, -27 - a + 0.6, -12.4 - i * 9.4], (RED if i % 2 else CREAM)); poly([-27 + a * 0.3, -3 - i * 9.4, -27 + a, -3 - i * 9.4, -27 + a - 0.6, -12.4 - i * 9.4, -27 + a * 0.3, -12.4 - i * 9.4], SHADE)
			box(-34, -61, 14, 2.4, IRON); box(-31.4, -69, 8.8, 8, Color("ffe9a0")); line(-27, -69, -27, -61, IRON, 0.9); cone(-27, -68.6, 7, 10, RED); spike(-27, -77, 5)
		12: turret(33, -8, 17, 44, Color("d3cabb"), SLATE, 18.0); spike(33, -69, 7); pane(30, -46, 6, 8)
		13: for x: float in [-34, 34]: turret(x, 0, 15, 62, Color("eadcc2"), Color("3b74b4"), 20.0); spike(x, -81, 7); pane(x - 2.4, -56, 4.8, 8)
		14: gem(6, -40, 8, 47, 2, Color("8f7cf5")); gem(-30, -26, 6, 40, -8, Color("7ce0f0")); gem(33, -20, 6, 40, 7, Color("ff9ae0"))
		15: for x: float in [-41, 41]: turret(x * 0.93, 0, 12, 87, Color("e6cb9c"), Color("c98a24"), 16.0)
		16: rock([-42, 0, -40, -34, -30, -58, -16, -70, -2, -60, 8, -34, 14, 0], Color("957859"), 0.6); veins([[-34, -46, -29, -53], [-21, -64, -13, -62], [-6, -56, 0, -47]])
		17: box(-22, -86, 44, 14, Color("e8e1d4")); for i in 5: arch(-16 + i * 8, -72, 5, 11, Color("7f8cab")); box(-24, -88, 48, 3, Color.WHITE); edge(-24, -85, 24, -85); oval(0, -88, 20, 20, Color("c98a24"), PI, TAU); oval(-3, -88, 15.6, 18, Color("ffcf4e"), PI, TAU); oval(-7, -90, 6, 12, Color("fff0a8"), PI, TAU); box(-2.4, -112, 4.8, 6, Color("ffe48c"))
		18: stones(-20, 0, 40, 66, Color("e6e0d6"), 9.0, 5.0)
		19: turret(-31, 0, 15, 40, Color("c3bfc8"), Color("4a82bd"), 16.0); turret(31, 0, 15, 40, Color("a9a5b2"), Color("4a82bd"), 16.0)


func before() -> void:
	match k:
		0: heap(-32, 5, 3, 3.6); heap(29, 5, 3, 3.6); gem(-22, 4.4, 3.0, 8.0, -0.8, Color("ff5d6e")); gem(18.6, 4.4, 3.0, 8.0, 0.8, Color("4fb4ff")); gem(37.4, 4.8, 2.2, 5.6, 0.6, Color("7ce06a"))
		1: bale(37, 2, 1.0); sack(-37, 2, 0.9); sack(-30, 3, 0.75, Color("e2cda4"))
		2: edge(-36, -17, 36, -17, 2.2); for i in 3: coin(-9 + i * 9.0, -7.6, 3.4); barrel(-38, 2, 0.75); sack(39, 2, 0.75)
		3: sack(-38, 2, 0.8); sack(-32, 3, 0.7, Color("e2cda4"))
		4:        # a finished gate of marble
			for x: float in [8, 32]: pillar(x, 0, 25)
			box(4, -31, 38, 4.6, Color("f4eee2")); box(4, -31, 38, 1.2, Color.WHITE); edge(4, -26.4, 42, -26.4, 1.8); poly([4, -31, 23, -41, 42, -31], Color("e9e2d4")); poly([4, -31, 23, -41, 23, -38.6, 9, -31], Color.WHITE); coin(23, -34.0, 2.8)
		5: edge(-33, -42.6, -14, -42.6, 2.6); edge(14, -42.6, 33, -42.6, 2.6)
		6: edge(-12, -44.4, 16, -44.4, 2.4); put(5, -33, 1.0); draw_set_transform(Vector2(5, -33), 0.8, Vector2.ONE); sword(0, 11, 23); draw_set_transform(Vector2(5, -33), -0.8, Vector2.ONE); sword(0, 11, 23); put(); shield(5, -33, 1.1)
		8: edge(-33, -61.4, 33, -61.4, 2.6); lantern(-9.6, -9); lantern(9.6, -9); for x: float in [-28, 20]: box(x - 1, -6, 12, 3.4, Pal.WOOD); for i in 4: dot(x + 0.8 + i * 2.8, -7, 1.9, [Color("ff7a8c"), Color("ffd45e")][i % 2])
		9:
			for q: Array in [[-25, 56], [26, 56], [0, 70]]: spike(q[0], -q[1] + 1.6, 6.0)
			sack(-20, 2, 0.8); sack(-13, 3, 0.7, Color("e2cda4")); barrel(38, 2, 0.8); poly([4, 3, 5, -4, 13, -4, 14, 3], Color("c89a3a")); fruit(3.4, -5.6, Color("f5a332"))
		13: edge(-39, -46.6, 39, -46.6, 2.4); for i: int in [0, 1, 3, 4]: var a := -0.9 + i * 0.45; edge(sin(a) * 34, -43 - cos(a) * 26, sin(a) * 27, -47, 1.8)
		14: edge(-17, -28, 17, -28, 2.2); gem(-25, 2, 3.0, 9, -1, Color("e567d8")); gem(-31, 2.4, 2.6, 7, -1, Color("ffd45e")); gem(25, 2, 3.0, 10, 1, Color("3fc4ee")); gem(31, 2.4, 2.6, 7, 1, Color("7ce06a"))
		15: rim(42, -76.4, GOLD); rim(42, -53.0, GOLD); rim(42, -28.0, GOLD)
		16: edge(27, -24.4, 42, -24.4, 2.0); bars(33, 3, 3); heap(-34, 3, 3, 3.6)
		17: for x: float in [-32, -17, 11, 26]: box(x - 1.6, -54, 9.8, 3, Color("f6c04a")); box(x - 1.6, -54, 9.8, 1, Color("fff0b0")); box(x - 1.6, -11.6, 9.8, 2.6, Color("d9a03a"))
		18: bars(-22, 2, 4); heap(33, 2, 4, 3.6)
		19: knob(0, -19.6, 2.4); edge(-37, -52, 37, -52, 2.0); lamp(-16, 1, 15); lamp(16, 1, 15)
