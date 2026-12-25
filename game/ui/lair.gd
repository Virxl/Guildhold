class_name Lair extends Relief
## The twelve places where the raid bosses live, one for each: far away, the middle with what is special about it, and a strip close to the eye.
## A place is painted once into two meshes. The ground is at 0 and the picture is about 200 tall. b is where the boss stands, e how far it reaches to both sides: behind it the picture stays calm, and what is worth seeing stands left and right of it.
## What moves (flames, smoke, mist, sparks, light on water) is only listed here; Air shows it.

const PLACES: Array[String] = ["_camp", "_cave", "_river", "_gorge", "_graves", "_burned", "_siege", "_cavern", "_harbour", "_hall", "_keep", "_crater"]
const SKY := {0: 0.0, 2: 0.0, 3: 2.0}        # these are out in the open under the sky of the town; the others paint their own
## What lies close to the eye: its colour, and what grows or lies there.
const NEAR: Array = [["1d4a36", "grass"], ["1b151c", "rock"], ["1c4a3d", "reed"], ["2c3644", "rock"], ["1a2a2c", "grass"], ["1d1416", "stump"], ["22131b", "stake"], ["0c1122", "crystal"], ["24343e", "rock"], ["12203a", "ice"], ["0f0f1c", "bone"], ["160b10", "rock"]]
const GOLD := Color("e6b04a")
const WOOD := Color("7d5638")

static var made := {}        # kept, because painting one takes a moment

var h := 300.0; var b := 0.0; var e := 90.0; var small := false; var air: Array = []; var over: Array = []


static func key(n: int, half: float, at: float, wide: float, less: bool) -> Array: return [n % 12, half, snappedf(at, 10.0), snappedf(wide, 10.0), less]


## The land, what is close to the eye, what moves behind the boss and what moves in front of it.
static func of(k: Array) -> Array:
	if made.has(k): return made[k]
	if made.size() > 48: made.clear()
	var l := Lair.new(); l.h = k[1]; l.b = k[2]; l.e = k[3]; l.small = k[4]; l.call(PLACES[k[0]]); l.done(); var back := l.mesh
	l.v = PackedVector3Array(); l.c = PackedColorArray(); l._near(k[0]); l.done(); made[k] = [back, l.mesh, l.air, l.over]; l.free(); return made[k]


# ---- tools

func hash_(x: float) -> float: return Pal.hash1(x)
## The edges of the boss, and further out where there is more room.
func right(more := 0.0, room := 0.0) -> float: return b + e + more + room * maxf(0.0, h - b - e - 70.0)
func left(more := 0.0, room := 0.0) -> float: return b - e - more - room * maxf(0.0, h + b - e - 70.0)


func pg(p: PackedVector2Array, top: Color, low: Color) -> void:
	var y0 := INF; var y1 := -INF; for q in p: y0 = minf(y0, q.y); y1 = maxf(y1, q.y)
	for i in Geometry2D.triangulate_polygon(p): v.append(Vector3(p[i].x, p[i].y, 0)); c.append(top.lerp(low, (p[i].y - y0) / maxf(0.1, y1 - y0)))
func sh(a: Array, top: Color, low := Color(0, 0, 0, 0)) -> void: pg(Limb.pts(a), top, low if low.a > 0.0 else top)
## A thing with a lit edge high on the left and a dark one low on the right. No outline: outlines are for the living.
func thing(a: Array, col: Color, deep := 3.0, round_ := false) -> void:
	var p := Limb.curve(a, 5) if round_ else Limb.pts(a); pg(p, col.lightened(0.05), col.darkened(0.12))
	for q in Geometry2D.clip_polygons(p, Limb._moved(p, Vector2(-deep, -deep * 0.6))): if not Geometry2D.is_polygon_clockwise(q): pg(q, col.darkened(0.24), col.darkened(0.36))
	for q in Geometry2D.clip_polygons(p, Limb._moved(p, Vector2(deep * 0.35, deep * 0.45))): if not Geometry2D.is_polygon_clockwise(q): pg(q, col.lightened(0.24), col.lightened(0.10))
func box(x: float, y: float, w: float, t: float, top: Color, low := Color(0, 0, 0, 0)) -> void: var d := low if low.a > 0.0 else top; quad(Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + t), Vector2(x, y + t), top, top, d, d)
## A band over the whole width.
func band(y0: float, y1: float, top: Color, low: Color) -> void: box(-h, y0, h * 2.0, y1 - y0, top, low)
func sky(stops: Array) -> void: for i in stops.size() - 1: band(stops[i][0], stops[i + 1][0], Color(stops[i][1]), Color(stops[i + 1][1]))
func bar(x0: float, y0: float, x1: float, y1: float, w: float, col: Color, w1 := -1.0) -> void:
	var a := Vector2(x0, y0); var d := Vector2(x1, y1); var n := (d - a).normalized().orthogonal() * 0.5; var u := w if w1 < 0.0 else w1; quad(a + n * w, d + n * u, d - n * u, a - n * w, col, col, col, col)
## An upright post, round to the light.
func post(x: float, y0: float, y1: float, w: float, col: Color) -> void: box(x - w * 0.5, y0, w * 0.34, y1 - y0, col.lightened(0.18), col.lightened(0.06)); box(x - w * 0.16, y0, w * 0.36, y1 - y0, col, col.darkened(0.10)); box(x + w * 0.2, y0, w * 0.3, y1 - y0, col.darkened(0.28), col.darkened(0.36))
func oval(x: float, y: float, rx: float, ry: float, top: Color, low := Color(0, 0, 0, 0)) -> void:
	var d := low if low.a > 0.0 else top; var n := clampi(int(maxf(rx, ry) * 1.4) + 6, 8, 40); var was := Vector2(x + rx, y); var cw := top.lerp(d, 0.5)
	for i in n: var a := (i + 1) * TAU / n; var p := Vector2(x + cos(a) * rx, y + sin(a) * ry); var k := top.lerp(d, 0.5 + 0.5 * sin(a)); tri(Vector2(x, y), was, p, top.lerp(d, 0.5), cw, k); was = p; cw = k
## Light, or mist, that fades to all sides.
func glow(x: float, y: float, rx: float, ry: float, col: Color, a: float) -> void:
	var n := 28; var was := 0.0; var wa := a; var o := Vector2(x, y)
	for s: Array in [[0.25, 0.78], [0.5, 0.42], [0.75, 0.13], [1.0, 0.0]]:
		for i in n:
			var p := Vector2(cos(i * TAU / n) * rx, sin(i * TAU / n) * ry); var q := Vector2(cos((i + 1) * TAU / n) * rx, sin((i + 1) * TAU / n) * ry); var c0 := Color(col, wa); var c1 := Color(col, a * s[1])
			if was == 0.0: tri(o, o + p * s[0], o + q * s[0], c0, c1, c1)
			else: quad(o + p * was, o + q * was, o + q * s[0], o + p * s[0], c0, c0, c1, c1)
		was = s[0]; wa = a * s[1]


static func _noise(at: int, wide: float, ridged: bool) -> FastNoiseLite:
	var z := FastNoiseLite.new(); z.seed = at; z.frequency = wide; z.noise_type = FastNoiseLite.TYPE_SIMPLEX if ridged else FastNoiseLite.TYPE_SIMPLEX_SMOOTH; z.fractal_octaves = 5 if ridged else 3; z.fractal_type = FastNoiseLite.FRACTAL_RIDGED if ridged else FastNoiseLite.FRACTAL_FBM; return z
## Mountains far away, with mist at their feet.
func range_(at: int, tall: float, lit: Color, shade: Color, haze: Color, snow: float) -> void:
	var z := _noise(at, 0.0058, true); peaks(func(x: float) -> float: return -22.0 - tall * (0.42 + 0.66 * z.get_noise_1d(x * 0.62 + 900.0)), -h, h, 4, lit, shade, haze, -22.0 - tall * snow, _noise(at + 30, 0.0044, false), 7.0 if small else 4.0); band(-62, 4, Color(haze, 0.0), Color(haze, 0.6))
## A line of hills. The answer tells how high it is at x.
func hills(at: float, y: float, sway: float, col: Color, foot := 8.0, rim := Color(1, 1, 0.88, 0.4)) -> Callable:
	var top := func(x: float) -> float: return y + sway * (sin(x * 0.011 + at) * 0.6 + sin(x * 0.027 + at * 2.3) * 0.4)
	land(top, -h, h, foot, col.lightened(0.08), col.darkened(0.14), rim, 8.0); return top
func woods(at: float, top: Callable, gap: float, tall: float, lit: Color, dark: Color, pines := false) -> void:
	for i in int(h * 2.0 / gap):
		if hash_(floorf(i / 3.0) * 2.3 + at) < 0.4: continue
		var x := -h + (i + 0.9 * hash_(i * 5.3 + at)) * gap; var t := tall * (0.7 + 0.6 * hash_(i * 9.1 + at)); var y: float = top.call(x) + 2.0
		if pines: pine(Vector2(x, y), t * 1.2, lit, dark)
		elif hash_(i * 1.9 + at) > 0.3: tree(Vector2(x, y), t, lit, dark)
		else: shrub(Vector2(x, y - 2.0), t * 0.24, lit.lerp(dark, 0.4))
func ground(top: Color, low: Color, road := Color(0, 0, 0, 0)) -> void:
	band(0, 26, top, low); band(26, 70, low, low); band(0, 1.2, top.lightened(0.28), top.lightened(0.10))
	if road.a > 0.0: band(3.4, 12.0, road, road.darkened(0.04)); band(12.0, 14.4, road.darkened(0.20), road.darkened(0.16))
	for i in int(h / 5.0): var x := -h + i * 10.0 + 8.0 * hash_(i * 2.3); var y := 4.6 + (6.0 if road.a > 0.0 else 14.0) * hash_(i * 5.1); var q := road if road.a > 0.0 else top.lerp(low, 0.4); box(x, y, 3.0 + 7.0 * hash_(i * 6.1), 1.0, q.darkened(0.16) if i % 2 else q.lightened(0.14))


## A boulder with flat faces.
func rock(x: float, y: float, w: float, t: float, col: Color, s := 1.0) -> void:
	var p := PackedVector2Array(); var n := 7; for i in n: var a := PI + PI * i / (n - 1.0); var k := 0.84 + 0.26 * hash_(s * 3.1 + i * 1.7); p.append(Vector2(x + cos(a) * w * 0.5 * (k if i > 0 and i < n - 1 else 1.0), y + sin(a) * t * k))
	var m := Vector2(x - w * 0.10, y - t * 0.52); var edge := p.duplicate(); edge.append(Vector2(x + w * 0.1, y + t * 0.05))
	for i in edge.size(): var a := edge[i]; var d := edge[(i + 1) % edge.size()]; var out := ((a + d) * 0.5 - m).normalized(); var s_ := out.dot(Vector2(-0.6, -0.8)); var f := col.lightened(0.26 * s_) if s_ > 0.0 else col.darkened(-0.40 * s_); flat(m, a, d, f)
## A wall of rock from an uneven edge to the side of the picture: side 1 is the right one. shine is the light that reaches its edge.
func cliff(edge: Callable, side: float, top: Color, low: Color, shine: Color, s := 1.0, y0 := -186.0) -> void:
	var rows := 9 if small else 14; var cols: Array[float] = [0.0, 9.0, 26.0, 56.0, 104.0, 170.0, 260.0, 380.0, 760.0]; var at := func(i: int, j: int) -> Vector2: var y := lerpf(y0, 6.0, float(i) / rows); var k := cols[j]; return Vector2(edge.call(y) + side * k * (1.0 + 0.3 * (hash_(s + i * 3.7 + j * 9.1) - 0.5)), y + (0.0 if i == 0 or i == rows or j == 0 else (hash_(s + i * 5.9 + j * 2.3) - 0.5) * 11.0))
	for i in rows:
		var base := top.lerp(low, float(i) / rows)
		for j in cols.size() - 1:
			if absf(at.call(i, j).x) > h + 60.0 and signf(at.call(i, j).x) == side: break
			var p: Vector2 = at.call(i, j); var q: Vector2 = at.call(i, j + 1); var r: Vector2 = at.call(i + 1, j + 1); var o: Vector2 = at.call(i + 1, j); var near_ := pow(1.0 - minf(1.0, j / 3.0), 1.6); var k := base.darkened(0.05 * j / 2.0)
			var a := k.lerp(shine, near_ * 0.75).darkened((0.05 + 0.10 * near_) * hash_(s + i * 1.3 + j * 4.7)); var d := k.lerp(shine, near_ * 0.45).darkened((0.05 + 0.10 * near_) * hash_(s + i * 2.9 + j * 6.1)); flat(p, q, r, a); flat(p, r, o, d)
## A tooth of stone: it hangs with t above 0 and stands with t below 0.
func tooth(x: float, y: float, w: float, t: float, col: Color) -> void: var tip := Vector2(x + w * 0.08, y + t); var m := Vector2(x - w * 0.08, y); tri(Vector2(x - w * 0.5, y), m, tip, col.lightened(0.16), col.lightened(0.04), col.lightened(0.14)); tri(m, Vector2(x + w * 0.5, y), tip, col.darkened(0.08), col.darkened(0.24), col.darkened(0.10))
func teeth(at: float, y: float, most: float, gap: float, col: Color, calm := 0.0) -> void:
	for i in int(h * 2.0 / gap):
		var x := -h + (i + 0.8 * hash_(at + i * 3.3)) * gap; var k := 0.3 + 0.7 * pow(hash_(at + i * 7.7), 1.6); if absf(x - b) < calm: k *= 0.35
		tooth(x, y, gap * (0.7 + 0.5 * k), most * k, col)
func shard(x: float, y: float, w: float, t: float, lean: float, col: Color) -> void:
	var a := Vector2(x - w * 0.5, y); var d := Vector2(x + w * 0.5, y); var up := Vector2(lean, -t); var m := Vector2(x - w * 0.08, y); var tip := Vector2(x, y) + up; var s := up * 0.76
	quad(a + s, m + s, m, a, col.lightened(0.42), col.lightened(0.25), col.darkened(0.15), col.darkened(0.1)); quad(m + s, d + s, d, m, col, col.darkened(0.12), col.darkened(0.42), col.darkened(0.3)); flat(a + s, m + s, tip, col.lightened(0.6)); flat(m + s, d + s, tip, col.lightened(0.12))
func shards(x: float, y: float, k: float, col: Color) -> void: for q: Array in [[-13, 9, 30, -15], [14, 8, 34, 14], [-5, 11, 50, -6], [7, 9, 42, 7], [-20, 6, 14, -10], [22, 6, 16, 10], [1, 7, 20, 2]]: shard(x + q[0] * k, y, q[1] * k, q[2] * k, q[3] * k, col)
## A bare tree.
func bare(x: float, y: float, t: float, col: Color, s := 1.0) -> void: _branch(Vector2(x, y), -PI / 2 + 0.16 * (hash_(s) - 0.5), t * 0.42, t * 0.085, col, s, 0)
func _branch(p: Vector2, a: float, long: float, w: float, col: Color, s: float, deep: int) -> void:
	var q := p + Vector2.from_angle(a) * long; bar(p.x, p.y, q.x, q.y, w, col, w * 0.62); if deep > (1 if small else 2): return
	for i in 2: _branch(q, a + (0.55 if i else -0.5) * (0.7 + 0.6 * hash_(s + deep * 3.1 + i * 5.7)), long * (0.62 + 0.16 * hash_(s * 2.0 + i + deep)), w * 0.58, col, s + 1.7 + i * 2.9, deep + 1)
## Laid stone: a wall with some of its blocks a little lighter or darker.
func wall(x: float, y: float, w: float, t: float, col: Color, s := 1.0) -> void:
	box(x, y, w, t, col, col.darkened(0.14)); var course := 6.0; var n := int(t / course)
	for i in n: for j in int(w / 11.0) + 1: var z := hash_(s + i * 3.7 + j * 8.3); if z > 0.45: var x0 := x + j * 11.0 + (5.5 if i % 2 else 0.0); var x1 := minf(x0 + 10.2, x + w); if x1 > x0: box(x0, y + i * course + 0.5, x1 - x0, course - 1.0, Color(1, 1, 1, 0.07) if z > 0.72 else Color(0, 0, 0, 0.09))
	box(x, y, minf(3.0, w * 0.1), t, Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.08)); box(x + w * 0.72, y, w * 0.28, t, Color(0.05, 0.05, 0.14, 0.24))
func arch(x: float, y: float, w: float, t: float, top: Color, low: Color, point := false) -> void:
	var p := PackedVector2Array([Vector2(x + w * 0.5, y), Vector2(x - w * 0.5, y)]); var r := w * 0.5; var n := 12
	for i in n + 1: var a := PI + PI * i / n; p.append(Vector2(x + cos(a) * r, y - t + r + sin(a) * r * (1.0 if not point else 1.0 + 0.45 * pow(1.0 - absf(cos(a)), 2.0))))
	pg(p, top, low)
func flag(x: float, y: float, t: float, col: Color, pole := Color("4a3226")) -> void:
	bar(x, y, x, y - t, 2.2, pole); bar(x - 9, y - t + 3, x + 9, y - t + 3, 1.6, pole); var k := t * 0.52; sh([x - 8, y - t + 4, x + 8, y - t + 4, x + 8, y - t + k, x, y - t + k - 7, x - 8, y - t + k], col, col.darkened(0.25)); box(x + 3, y - t + 4, 5, k - 6, Color(0, 0, 0, 0.18)); oval(x, y - t + k * 0.42, 3.4, 3.4, col.darkened(0.55)); tri(Vector2(x - 2, y - t - 1), Vector2(x + 2, y - t - 1), Vector2(x, y - t - 7), GOLD, GOLD, GOLD)
## A web in a corner: threads from a point, and arcs between them.
func web(x: float, y: float, r: float, a0: float, a1: float, col: Color) -> void:
	var n := 5; var w := 1.3 if small else 0.75; var to := func(i: int, k: float) -> Vector2: return Vector2(x, y) + Vector2.from_angle(lerpf(a0, a1, i / (n - 1.0))) * r * k * (0.82 + 0.3 * hash_(i * 2.7 + r))
	for i in n: var p: Vector2 = to.call(i, 1.0); bar(x, y, p.x, p.y, w, Color(col, col.a * 0.8))
	for k: float in [0.26, 0.46, 0.68, 0.90]: for i in n - 1: var p: Vector2 = to.call(i, k); var q: Vector2 = to.call(i + 1, k); var m := ((p + q) * 0.5).lerp(Vector2(x, y), 0.10); bar(p.x, p.y, m.x, m.y, w, col); bar(m.x, m.y, q.x, q.y, w, col)
func tent(x: float, y: float, w: float, t: float, col: Color) -> void:
	for q: float in [-1.0, 1.0]: bar(x + q * w * 0.03, y - t + 4, x - q * w * 0.10, y - t - 9, 2.0, WOOD.darkened(0.3))
	var a := Vector2(x, y - t); sh([x, y - t, x - w * 0.30, y - t * 0.34, x - w * 0.5, y, x + w * 0.12, y], col.lightened(0.16), col); sh([x, y - t, x + w * 0.12, y, x + w * 0.5, y, x + w * 0.27, y - t * 0.36], col.darkened(0.14), col.darkened(0.30))
	sh([x - 1, y - t * 0.66, x - w * 0.16, y, x + w * 0.12, y], Color("20161a"), Color("33211d")); sh([x - 1, y - t * 0.66, x - w * 0.16, y, x - w * 0.22, y], col.lightened(0.30), col.lightened(0.12)); bar(a.x, a.y, x + w * 0.5, y, 1.0, col.darkened(0.42)); bar(a.x, a.y, x - w * 0.5, y, 1.2, col.lightened(0.28)); sh([x + w * 0.22, y - t * 0.30, x + w * 0.33, y - t * 0.24, x + w * 0.30, y - t * 0.10, x + w * 0.20, y - t * 0.14], col.lightened(0.02))
func fire(x: float, y: float, k: float, col := Color("ff9a3c")) -> void:
	for q: Array in [[-9, 0, 7, -5], [9, 0, -7, -5], [-6, 1, 8, 1]]: bar(x + q[0] * k, y + q[1] * k, x + q[2] * k, y + q[3] * k, 3.2 * k, Color("4a2f22"))
	for i in 5: oval(x + (i - 2) * 5.4 * k, y + (1.6 if i in [0, 4] else 3.0) * k, 3.0 * k, 2.0 * k, Color("8a8580"), Color("55504f"))
	air.append(["glow", x, y - 10.0 * k, 58.0 * k, col, 0.55, 7.0]); air.append(["flame", x, y - 2.0 * k, k, col])
func torch(x: float, y: float, t: float, col := Color("ff9a3c")) -> void: post(x, y - t, y, 2.6, Color("4a3226")); box(x - 3, y - t - 2, 6, 4, Color("38292a")); air.append(["glow", x, y - t - 7.0, 34.0, col, 0.55, 8.0]); air.append(["flame", x, y - t - 1.0, 0.62, col])
## Gold in a heap, with a chest in it.
func hoard(x: float, y: float, w: float, t: float) -> void:
	var p := PackedVector2Array(); for i in 21: var u := i / 10.0 - 1.0; p.append(Vector2(x + u * w * 0.5, y - t * pow(1.0 - u * u, 1.2) - 1.2 * hash_(i * 3.7 + x)))
	p.append(Vector2(x + w * 0.5, y + 1)); p.append(Vector2(x - w * 0.5, y + 1)); pg(p, Color("e0a640"), Color("8a5722"))
	for i in mini(130, int(w * t / (60.0 if small else 26.0))): var u := hash_(i * 1.7 + x) * 1.9 - 0.95; var y1 := y - t * pow(1.0 - u * u, 1.2) * sqrt(hash_(i * 4.3)); var k := GOLD.lightened(0.35 * hash_(i * 2.9)).darkened(0.3 * maxf(0.0, u)); oval(x + u * w * 0.5, y1, 2.6, 1.5, Color("6b4018")); oval(x + u * w * 0.5 - 0.2, y1 - 0.5, 2.2, 1.1, k)


# ---- 1: a goblin camp behind a palisade, on a clear day

func _camp() -> void:
	range_(11, 74.0, Color("c2d6f0"), Color("8fabd8"), Color("d6e6f7"), 0.9); woods(3.0, hills(1.0, -24, 5, Color("a4c886")), 13.0, 15.0, Color("7fb166"), Color("5b8f58"))
	for q: Array in [[right(66, 0.25), 1.0], [left(110, 0.30), 0.86]]:        # lookouts behind the stakes
		var x: float = q[0]; var k: float = q[1]; var w := Color("96704e").lerp(Color("c6d6d8"), 0.22); for d: float in [-1, 1]: bar(x + d * 15 * k, -8, x + d * 9 * k, -78 * k, 3.4, w.darkened(0.12 if d > 0 else 0.0))
		bar(x - 13 * k, -26, x + 11 * k, -58 * k, 2.0, w.darkened(0.2)); bar(x + 13 * k, -26, x - 11 * k, -58 * k, 2.0, w.darkened(0.1)); box(x - 17 * k, -84 * k, 34 * k, 7 * k, w.lightened(0.1), w.darkened(0.1)); for i in 5: box(x - 16 * k + i * 7.4 * k, -96 * k, 2.6 * k, 13 * k, w)
		for d: float in [-1, 1]: bar(x + d * 13 * k, -84 * k, x + d * 13 * k, -112 * k, 2.0, w)
		sh([x - 21 * k, -109 * k, x - 4 * k, -128 * k, x + 21 * k, -109 * k], Color("c79a5a"), Color("a0743f")); sh([x - 4 * k, -128 * k, x + 21 * k, -109 * k, x + 4 * k, -109 * k], Color("8f6638"))
	var y := -8.0; var logs := Color("a07a54").lerp(Color("d0dcd6"), 0.24); band(-32, -26, logs.darkened(0.36), logs.darkened(0.42))
	for i in int(h * 2.0 / 8.0) + 1: var x := -h + i * 8.0; var t := 37.0 + 7.0 * hash_(i * 1.7); var k := logs.darkened(0.08 * hash_(i * 4.1)); post(x + 4, y - t, y + 4, 8.2, k); tri(Vector2(x - 0.1, y - t), Vector2(x + 4, y - t - 8), Vector2(x + 3, y - t), k.lightened(0.24), k.lightened(0.24), k.lightened(0.2)); tri(Vector2(x + 3, y - t), Vector2(x + 4, y - t - 8), Vector2(x + 8.1, y - t), k.darkened(0.12), k.darkened(0.05), k.darkened(0.24))
	band(-30, -27.4, logs.darkened(0.05), logs.darkened(0.2)); hills(2.0, -8, 2, Color("7fb45c")); tent(left(46, 0.06), -2, 62, 50, Color("c0a47c")); if not small: tent(left(130, 0.30), -3, 54, 42, Color("b59a78"))
	tent(right(62, 0.10), 0, 78, 64, Color("b98a5c")); if h - b - e > 130.0: tent(right(118, 0.42), -2, 60, 48, Color("a3906e"))
	ground(Color("86bd55"), Color("3f7f43"), Color("d9bd88")); fire(right(17, 0.03), 2, 1.0); air.append(["smoke", right(17, 0.03), -22.0, 6.0, 16.0, 90.0, Color("f0f0ee"), 0.34, 5])


# ---- 2: a cave, and the day outside

func _cave() -> void:
	var stone := Color("5a4a54"); band(-186, 0, Color("241c28"), Color("41343d")); cliff(func(y: float) -> float: return left(-14.0) + 7.0 * sin(y * 0.05), -1.0, Color("332833"), Color("56464d"), Color("a98f7c"), 4.0); cliff(func(y: float) -> float: return right(-14.0) + 8.0 * sin(y * 0.06 + 2.0), 1.0, Color("332833"), Color("5c4a50"), Color("bfa084"), 9.0)
	var hole := func(k: float) -> PackedVector2Array:
		var p := PackedVector2Array(); for i in 25: var a := PI + PI * i / 24.0; p.append(Vector2(b + cos(a) * (e + 4.0) * k * (0.96 + 0.09 * hash_(i * 3.3)), minf(-3.0, -6.0 + sin(a) * 150.0 * k * (0.95 + 0.10 * hash_(i * 5.1)))))
		return p
	pg(hole.call(1.09), Color("4a3b43"), Color("7d6458")); pg(hole.call(1.03), Color("a58a74"), Color("d2b48c")); var day: PackedVector2Array = hole.call(0.98); pg(day, Color("a9d3ea"), Color("f7efcd"))
	for q: Array in [[-52.0, Color("bcd6cf"), 9.0, 0.6], [-34.0, Color("a5c894"), 6.0, 2.0], [-18.0, Color("8bb56d"), 4.0, 4.0]]:        # hills outside
		var p := PackedVector2Array([Vector2(b + e + 40, 0), Vector2(b - e - 40, 0)]); for i in 21: var x := b - e - 40.0 + (e + 40.0) * i / 10.0; p.append(Vector2(x, q[0] + q[2] * sin(x * 0.03 + q[3])))
		for z in Geometry2D.intersect_polygons(p, day): pg(z, (q[1] as Color).lightened(0.1), q[1])
	for i in 6: var x := b - e * 0.86 + i * e * 0.35; if i != 2: tree(Vector2(x, -21 + 3.0 * hash_(i * 2.0)), 24.0 + 10.0 * hash_(i * 3.0), Color("8fbb74"), Color("5f9160"))
	glow(b, -70, e * 1.25, 130, Color("fff3cf"), 0.42); teeth(2.0, -186, 58, 21, Color("4a3c46"), e * 0.8); teeth(7.0, -186, 34, 13, Color("30262f"))
	ground(Color("7a6358"), Color("3c2f35")); glow(b, 4, e * 1.5, 16, Color("ffeabc"), 0.55)        # daylight on the floor
	for q: Array in [[right(16), -2, 30, 24], [right(48), 1, 46, 36], [left(18), -1, 26, 18], [left(60), 1, 40, 26], [left(150, 0.3), 0, 60, 42]]: rock(q[0], q[1], q[2], q[3], stone, q[2])
	glow(left(40), -44, 250, 96, Color("ffdcae"), 0.24); var thread := Color("f4efe6", 0.62); web(minf(h, right(66)), -178, 104, PI * 0.52, PI * 0.98, thread); web(maxf(-h, left(66)), -178, 92, 0.05, PI * 0.46, thread); if not small: web(right(30), -178, 60, 0.35, 2.2, Color(thread, 0.4))
	for q: Array in [[right(34, 0.1), 66.0, 1.0], [left(34, 0.05), 84.0, 0.8]]: bar(q[0], -186, q[0], -186 + q[1], 0.9, thread); for i in 3: oval(q[0], -178 + q[1] + 11 * q[2], (7.0 - i * 1.7) * q[2], (15.0 - i * 3.0) * q[2], Color("b9ad9f").lightened(i * 0.12), Color("85786f").lightened(i * 0.12))        # somebody was here before
	air.append(["motes", b - e, b + e, -150.0, -6.0, Color("fff6d6"), 16, 3.0, -4.0, 2.2])


# ---- 3: a river in the morning, and the old bridge over it

func _river() -> void:
	range_(25, 66.0, Color("cfdef2"), Color("a3bde0"), Color("eaf0ee"), 0.9); woods(8.0, hills(4.0, -40, 6, Color("b2d293"), 0.0), 14.0, 16.0, Color("8fbd74"), Color("6a9d66"))
	band(-30, 2, Color("b9e0e6"), Color("3f8ba6")); band(-31.5, -29, Color("7fa764"), Color("5c8a55"))
	for i in int(h * 2.0 / 11.0): var y := -27.0 + 24.0 * hash_(i * 3.1); var w := 8.0 + 22.0 * hash_(i * 1.3); box(-h + i * 11.0, y, w, 0.9, Color(1, 1, 1, 0.30) if i % 3 else Color("2f7590", 0.35))
	# the bridge goes from behind the serpent to the right bank
	var x0 := right(-34.0); var wide := 74.0; var n := int((h + 80.0 - x0) / wide) + 1; var stone := Color("c0b49c").lerp(Color("dfe8e6"), 0.10); var deck := func(x: float) -> float: return -66.0 - 10.0 * sin(clampf((x - x0) / 230.0, 0.0, 1.0) * PI)
	for i in n:
		var m := x0 + (i + 0.5) * wide; var r := wide * 0.40; var under := func(x: float) -> float: var u := (x - m) / r; return -20.0 - 32.0 * sqrt(maxf(0.0, 1.0 - u * u)) if absf(u) < 1.0 else -14.0
		for j in 19:
			var a := x0 + i * wide + j * wide / 18.0; var d := a + wide / 18.0; if j == 18: break
			quad(Vector2(a, deck.call(a)), Vector2(d, deck.call(d)), Vector2(d, under.call(d)), Vector2(a, under.call(a)), stone, stone, stone.darkened(0.16), stone.darkened(0.16))
			var ya: float = under.call(a); var yd: float = under.call(d); if ya < -15.0 or yd < -15.0: quad(Vector2(a, ya), Vector2(d, yd), Vector2(d + 3, yd + 5), Vector2(a + 3, ya + 5), stone.darkened(0.40), stone.darkened(0.40), stone.darkened(0.52), stone.darkened(0.52)); quad(Vector2(a, ya - 5), Vector2(d, yd - 5), Vector2(d, yd), Vector2(a, ya), stone.lightened(0.14), stone.lightened(0.14), stone.lightened(0.04), stone.lightened(0.04))        # the ring of the arch
		for j in 16: var z := hash_(i * 5.0 + j * 2.7); var a := x0 + i * wide + z * (wide - 12.0); box(a, deck.call(a) + 5 + 7.0 * (j % 2), 9.0, 4.6, Color(0, 0, 0, 0.07) if j % 3 else Color(1, 1, 1, 0.10))
		sh([m + wide * 0.5 - 9, -22, m + wide * 0.5, -40, m + wide * 0.5 + 9, -22, m + wide * 0.5 + 8, -10, m + wide * 0.5 - 8, -10], stone.lightened(0.05), stone.darkened(0.30)); box(m + wide * 0.5 - 12, -12, 24, 9, Color(stone.darkened(0.5), 0.40), Color(stone.darkened(0.5), 0.0))
	var x := x0
	while x < h: var y: float = deck.call(x); var y1: float = deck.call(x + 9.0); quad(Vector2(x, y - 7), Vector2(x + 9, y1 - 7), Vector2(x + 9, y1), Vector2(x, y), stone.lightened(0.10), stone.lightened(0.10), stone.darkened(0.08), stone.darkened(0.08)); quad(Vector2(x, y - 9), Vector2(x + 9, y1 - 9), Vector2(x + 9, y1 - 6.4), Vector2(x, y - 6.4), stone.lightened(0.34), stone.lightened(0.34), stone.lightened(0.22), stone.lightened(0.22)); quad(Vector2(x, y), Vector2(x + 9, y1), Vector2(x + 9, y1 + 1.8), Vector2(x, y + 1.8), stone.darkened(0.30), stone.darkened(0.30), stone.darkened(0.30), stone.darkened(0.30)); x += 9.0
	rock(x0 - 3, -14, 26, 60, stone.darkened(0.05), 5.0); rock(x0 - 14, -12, 18, 14, stone.darkened(0.12), 2.0)        # where it starts: a broken end
	tree(Vector2(left(52, 0.44), 0), 92, Color("7fb25a"), Color("47803f")); if not small: tree(Vector2(left(110, 0.62), -1), 74, Color("86b662"), Color("50874a"))
	ground(Color("93c25d"), Color("467f45"), Color("d8c794")); for i in int(h / 9.0): reed(-h + i * 18.0 + 10.0 * hash_(i * 1.9), 1.5, 15.0 + 13.0 * hash_(i * 2.7), Color("6f9f4c"), i)
	air.append(["glints", -h, h, -26.0, -6.0, Color("ffffff"), int(h / 13.0)])
func reed(x: float, y: float, t: float, col: Color, s: float) -> void:
	if absf(x - b) < e * 0.86 or hash_(floorf(s / 3.0) * 1.7) < 0.45: return
	for i in 4: var a := (hash_(s * 2.1 + i) - 0.5) * 0.5 * t; bar(x + i * 2.6, y, x + i * 2.6 + a, y - t * (0.7 + 0.4 * hash_(s + i * 3.0)), 1.6, col.darkened(0.12 * (i % 3)), 0.4)
	bar(x + 4, y, x + 5, y - t * 1.05, 1.0, col.darkened(0.2)); bar(x + 5, y - t * 0.92, x + 5.3, y - t * 1.24, 3.0, Color("7a4f30"), 2.4)


# ---- 4: a gorge, and the bridge that broke

func _gorge() -> void:
	band(-120, 4, Color("dfe9ef", 0.0), Color("e6eef0", 0.95)); range_(31, 128.0, Color("dbe6ee"), Color("aebfd2"), Color("e6eef2"), 0.5)
	cliff(func(y: float) -> float: return left(-34.0, 0.42) - 14.0 + 0.10 * y + 6.0 * sin(y * 0.09), -1.0, Color("bfb3a2"), Color("d8d0c0"), Color("dcd2be"), 3.0, -140.0); cliff(func(y: float) -> float: return right(-30.0, 0.42) + 10.0 - 0.10 * y + 6.0 * sin(y * 0.07), 1.0, Color("c2b6a5"), Color("dad2c2"), Color("ece2cc"), 6.0, -150.0); band(-70, 2, Color("e6eef0", 0.0), Color("e6eef0", 0.75))
	var stone := Color("9a9184"); var xl := left(20.0, 0.40); var xr := right(18.0, 0.30)
	for q: Array in [[xl, -1.0], [xr, 1.0]]:        # what is left of the bridge
		var x: float = q[0]; var s: float = q[1]; var y := -104.0; var to := x - s * (34.0 if small else 46.0); sh([x + s * 40, y, to, y - 1, to + s * 3, y + 7, to - s * 4, y + 10, to + s * 6, y + 17, x + s * 6, y + 26, x, y + 46, x + s * 40, y + 46], stone.lightened(0.10), stone.darkened(0.24)); for i in 4: box(x - s * (6 + i * 9) - 4, y + 4 + 3.0 * (i % 2), 7.4, 4, Color(0, 0, 0, 0.10))
		var a := minf(x + s * 40, to); var d := maxf(x + s * 40, to); box(a, y - 9, d - a - (7.0 if s > 0 else 12.0), 9, stone.lightened(0.14), stone.darkened(0.05)); box(a, y - 11, d - a - (7.0 if s > 0 else 12.0), 2.6, stone.lightened(0.36)); box(a, y, d - a, 1.8, stone.darkened(0.34))
	cliff(func(y: float) -> float: return xl - 8.0 + 0.16 * y * float(y < -60.0) + 7.0 * sin(y * 0.08 + 1.0), -1.0, Color("8a7258"), Color("ab9578"), Color("bda585"), 11.0); cliff(func(y: float) -> float: return xr + 8.0 - 0.12 * y * float(y < -70.0) + 7.0 * sin(y * 0.07), 1.0, Color("937a5f"), Color("b39c7e"), Color("e6cfa6"), 17.0)
	for q: Array in [[xl, -1.0, 2.0], [xr, 1.0, 5.0]]: for i in 4: var y := -150.0 + i * 38.0; var x: float = q[0] + q[1] * (12.0 + 30.0 * hash_(q[2] + i)); shrub(Vector2(x, y), 5.0 + 4.0 * hash_(i + q[2] * 2.0), Color("7d9a62"))
	pine(Vector2(xr + 46, -2), 60, Color("6f9479"), Color("4a6e62")); if not small: pine(Vector2(xl - 60, -2), 52, Color("6b8f78"), Color("466a60"))
	band(-30, 2, Color("d9e2e2", 0.0), Color("d9e2e2", 0.55)); ground(Color("a9ad98"), Color("5d655f"), Color("cfc8b2"))
	for q: Array in [[right(10), 1, 32, 22], [right(38, 0.06), 3, 54, 42], [right(86, 0.2), 2, 40, 26], [left(12), 1, 26, 16], [left(52, 0.05), 2, 44, 30], [left(110, 0.3), 0, 60, 30]]: rock(q[0], q[1], q[2], q[3], Color("a08a6e"), q[2] * 0.7)
	sh([right(24), 3, right(20), -8, right(39), -14, right(44), -2], stone.lightened(0.12), stone.darkened(0.15)); air.append(["mist", -20.0, Color("f2f6f6"), 0.20])


# ---- 5: a graveyard after sunset

func _graves() -> void:
	sky([[-186, "2b4458"], [-120, "4c7480"], [-60, "9fae94"], [-22, "e0cf96"], [4, "d6c088"]]); glow(b - e * 0.4, -26, 220, 70, Color("fff0b4"), 0.5)
	for q: Array in [[-60, -140, 90], [70, -122, 120], [200, -148, 100], [-230, -128, 120]]: glow(b + q[0], q[1], q[2], 7, Color("dfd8b0"), 0.34)
	var far := Color("6d8878"); var top := hills(2.0, -28, 7, far.lerp(Color("d6c890"), 0.25), 4.0, Color(1, 0.95, 0.7, 0.25))
	for i in int(h * 2.0 / 34.0): var x := -h + (i + hash_(i * 3.0)) * 34.0; if absf(x - b) > e * 0.8 and hash_(i * 1.7) > 0.45: bare(x, top.call(x) + 2.0, 40.0 + 18.0 * hash_(i * 2.0), Color("5f7a70"), i * 1.3)
	var x1 := left(70, 0.24); box(x1 - 14, -62, 28, 36, Color("60786f")); sh([x1 - 17, -62, x1, -82, x1 + 17, -62], Color("536a66")); box(x1 + 14, -78, 10, 52, Color("5a7069")); sh([x1 + 12, -78, x1 + 19, -98, x1 + 26, -78], Color("4d6460")); box(x1 - 3, -50, 6, 12, Color("f2d98c"))        # a chapel far off
	hills(5.0, -11, 3, Color("52705c"), 4.0, Color(1, 0.95, 0.7, 0.2)); var iron := Color("2f4147")
	for i in int(h * 2.0 / 7.0): var x := -h + i * 7.0; bar(x, -6, x, -31, 1.1, iron); tri(Vector2(x - 1.6, -31), Vector2(x + 1.6, -31), Vector2(x, -36), iron, iron, iron)
	band(-27, -25.6, iron, iron); band(-12, -10.6, iron, iron)
	_crypt(right(44, 0.12), -1, 1.0, Color("93a093")); if h - b - e > 160.0: _crypt(right(150, 0.10), -3, 0.8, Color("7f9088"))
	_crypt(left(56, 0.10), -4, 0.78, Color("8a9b90")); if not small: _crypt(left(200, 0.24), -4, 0.86, Color("7f9088"))
	ground(Color("5f7d56"), Color("2c4640"), Color("98906c")); var stone := Color("a9b0a2")
	for i in int(h / 11.0): var x := -h + (i + 0.7 * hash_(i * 2.9)) * 22.0; if absf(x - b) > e * 0.92 and hash_(i * 4.7) > 0.3: _tomb(x, 1.5, 0.7 + 0.45 * hash_(i * 1.1), stone.darkened(0.16 * hash_(i * 6.0)), i)
	bare(right(98, 0.2), 1, 112, Color("33423f"), 3.0); bare(left(104, 0.15), 0, 96, Color("3a4b47"), 7.0); air.append(["mist", -10.0, Color("dfe6cf"), 0.24]); air.append(["glow", right(44, 0.12), -22.0, 40.0, Color("8ff0c4"), 0.32, 1.6])
func _tomb(x: float, y: float, k: float, col: Color, i: int) -> void:
	oval(x + 2, y, 9 * k, 1.8, Color("47623f"))
	match i % 4:
		0, 2: thing([x - 6 * k, y, x - 6.6 * k, y - 15 * k, x - 4 * k, y - 20 * k, x, y - 21.6 * k, x + 4 * k, y - 20 * k, x + 6 * k, y - 15 * k, x + 6 * k, y], col, 1.6); box(x - 3 * k, y - 14 * k, 6 * k, 1.2, col.darkened(0.3)); box(x - 2 * k, y - 11 * k, 4 * k, 1.2, col.darkened(0.3))
		1: thing([x - 2 * k, y, x - 2 * k, y - 14 * k, x - 7 * k, y - 14 * k, x - 7 * k, y - 18.4 * k, x - 2 * k, y - 18.4 * k, x - 2 * k, y - 25 * k, x + 2 * k, y - 25 * k, x + 2 * k, y - 18.4 * k, x + 7 * k, y - 18.4 * k, x + 7 * k, y - 14 * k, x + 2 * k, y - 14 * k, x + 2 * k, y], col, 1.0)
		_: thing([x - 5 * k, y, x - 9 * k, y - 16 * k, x - 1 * k, y - 20 * k, x + 5 * k, y - 16 * k, x + 7 * k, y], col.darkened(0.08), 1.6)
func _crypt(x: float, y: float, k: float, col: Color) -> void:
	box(x - 40 * k, y - 5 * k, 80 * k, 7 * k, col.lightened(0.10), col.darkened(0.2)); box(x - 36 * k, y - 10 * k, 72 * k, 5 * k, col.lightened(0.16), col.darkened(0.08)); wall(x - 32 * k, y - 62 * k, 64 * k, 52 * k, col.darkened(0.10), x)
	arch(x, y - 10 * k, 24 * k, 38 * k, Color("16272a"), Color("24443e")); for q: float in [-26, -16, 16, 26]: post(x + q * k, y - 60 * k, y - 10 * k, 7 * k, col.lightened(0.10)); box(x + (q - 5) * k, y - 62 * k, 10 * k, 4 * k, col.lightened(0.18))
	box(x - 38 * k, y - 70 * k, 76 * k, 8 * k, col.lightened(0.14), col.darkened(0.04)); sh([x - 40 * k, y - 70 * k, x, y - 92 * k, x + 40 * k, y - 70 * k], col.lightened(0.12), col.darkened(0.05)); sh([x - 26 * k, y - 73 * k, x, y - 87 * k, x + 26 * k, y - 73 * k], col.darkened(0.22)); bar(x, y - 92 * k, x, y - 108 * k, 2.6 * k, col.lightened(0.1)); bar(x - 5 * k, y - 102 * k, x + 5 * k, y - 102 * k, 2.6 * k, col.lightened(0.1)); oval(x, y - 78 * k, 3.6 * k, 3.6 * k, col.lightened(0.2))


# ---- 6: a hill burned by the dragon, and its hoard

func _burned() -> void:
	sky([[-186, "5a4a4a"], [-130, "8c6f60"], [-70, "d0a274"], [-24, "f6d79c"], [4, "e8bd80"]]); oval(left(4, 0.05), -122, 15, 15, Color("fff0c8"), Color("ffe1a0")); glow(left(4, 0.05), -122, 80, 62, Color("ffe9b8"), 0.55)
	for q: Array in [[-1.0, 40.0, 0.2, 46.0], [1.0, 70.0, 0.4, 60.0], [-1.0, 170.0, 0.4, 70.0], [1.0, 10.0, 0.0, 40.0]]:        # smoke a long way off
		var x := left(q[1], q[2]) if q[0] < 0.0 else right(q[1], q[2]); for i in 7: glow(x + i * i * 2.2, -40.0 - i * 22.0, 12.0 + i * q[3] * 0.16, 18.0 + i * 3.0, Color("4e4140"), 0.40 - i * 0.03)
	var top := hills(3.0, -34, 9, Color("a3785c"), 4.0, Color(1, 0.8, 0.5, 0.3)); for i in int(h * 2.0 / 17.0): var x := -h + (i + hash_(i * 3.0)) * 17.0; if hash_(i * 1.7) > 0.35: bar(x, top.call(x) + 2, x + 3.0 * (hash_(i * 2.0) - 0.5), top.call(x) - 9.0 - 14.0 * hash_(i * 5.0), 2.4, Color("7a5748"), 0.8)
	hills(6.5, -15, 6, Color("5d4440"), 4.0, Color(1, 0.62, 0.3, 0.45)); var c0 := Color("40302f")
	for q: Array in [[left(48, 0.08), 86.0, 4.0], [right(110, 0.2), 98.0, 8.0], [left(190, 0.2), 70.0, 2.0], [right(26, 0.0), 58.0, 6.0]]: bare(q[0], -3, q[1], c0, q[2])
	var x := left(108, 0.22); wall(x - 6, -60, 14, 60, Color("7d6a60"), 3.0); box(x - 8, -64, 18, 5, Color("8f7a6d")); for i in 4: bar(x + 12 + i * 13, 0, x + 12 + i * 13, -34.0 + 8.0 * hash_(i * 2.0), 3.4, c0)
	bar(x + 8, -32, x + 54, -24, 3.0, c0); bar(x + 10, -32, x + 28, -52, 3.0, c0); bar(x + 28, -52, x + 40, -34, 3.0, c0)        # a house that stood here
	ground(Color("5b4542"), Color("2a1f22")); hoard(right(40, 0.08), 2, 108, 42); if not small: hoard(right(128, 0.3), 3, 70, 22); hoard(left(14), 3, 44, 11)
	var g := right(26, 0.08); thing([g - 14, -20, g - 12, -36, g + 12, -39, g + 15, -23], Color("7d4a30"), 3.0); thing([g - 13, -36, g - 9, -44, g + 8, -47, g + 13, -39], Color("8c5636"), 2.4); bar(g - 13, -28, g + 14, -31, 2.0, GOLD); box(g - 2, -36, 5, 6, GOLD)
	bar(right(62, 0.08), -34, right(72, 0.08), -66, 2.6, Color("cfd6e0"), 1.4); bar(right(59, 0.08), -44, right(71, 0.08), -40, 2.4, GOLD); bar(right(61.6, 0.08), -33, right(63.4, 0.08), -39, 2.4, Color("6b2f2a"))
	for i in int(h / 9.0): var u := -h + (i + hash_(i * 1.3)) * 18.0; if hash_(i * 3.9) > 0.45: var y := 5.0 + 13.0 * hash_(i * 7.1); glow(u, y, 12, 3.4, Color("ff7a30"), 0.55); box(u - 3, y - 0.6, 6, 1.2, Color("ffd07a", 0.9))
	air.append(["smoke", left(48, 0.08), -40.0, 8.0, 26.0, 110.0, Color("54453f"), 0.30, 6]); air.append(["smoke", right(98, 0.16), -20.0, 8.0, 30.0, 130.0, Color("54453f"), 0.34, 6]); air.append(["glow", right(40, 0.08), -26.0, 72.0, Color("ffc860"), 0.26, 1.4]); over.append(["motes", -h, h, -120.0, 10.0, Color("ff9a48"), 14, 9.0, -11.0, 2.4])


# ---- 7: the camp of an army, at sundown

func _siege() -> void:
	sky([[-186, "3d2c4c"], [-130, "7a3b4c"], [-74, "d0603f"], [-26, "fcb45c"], [4, "f0a04e"]]); glow(b, -30, 230, 84, Color("ffdc8c"), 0.60)
	for q: Array in [[-40, -146, 120], [110, -128, 130], [-210, -132, 120], [230, -150, 90]]: glow(b + q[0], q[1], q[2], 8, Color("ff9a6a"), 0.40)
	var top := hills(1.0, -26, 6, Color("a14f42"), 4.0, Color(1, 0.8, 0.4, 0.4))
	for i in int(h * 2.0 / 26.0): var x := -h + (i + 0.6 * hash_(i * 3.0)) * 26.0; var y: float = top.call(x) + 3.0; var t := 15.0 + 9.0 * hash_(i * 1.9); sh([x - t * 0.8, y, x, y - t, x + t * 0.8, y], Color("8c4240"), Color("7a3639")); if i % 3 == 0: bar(x, y - t, x, y - t - 12, 1.0, Color("6d3038")); tri(Vector2(x, y - t - 12), Vector2(x + 9, y - t - 9), Vector2(x, y - t - 6), Color("6d3038"), Color("6d3038"), Color("6d3038"))
	hills(4.0, -11, 3, Color("6d3a38"), 4.0, Color(1, 0.7, 0.35, 0.35)); for i in int(h * 2.0 / 5.0): var x := -h + i * 5.0; if hash_(floorf(i / 6.0) * 1.9) > 0.45: bar(x, -6, x + 2, -30.0 - 9.0 * hash_(i * 2.7), 0.9, Color("4d2a30"))        # their spears
	_tower(left(74, 0.10), -3, 0.84, Color("7d4c40")); if not small: _tower(left(230, 0.22), -3, 0.74, Color("84483f"))
	_tower(right(50, 0.12), 0, 1.08, Color("7a5138")); if h - b - e > 170.0: _tower(right(170, 0.12), -3, 0.8, Color("84483f"))
	ground(Color("7c5244"), Color("38232a"), Color("a9745a")); for q: Array in [[right(8), 66.0], [right(100, 0.1), 74.0], [left(22), 62.0], [left(132, 0.2), 70.0]]: flag(q[0], 1, q[1], Color("a3242e"))
	for q: Array in [[right(24), 34.0], [left(44, 0.04), 32.0]]: torch(q[0], 2, q[1])
	air.append(["smoke", left(160, 0.3), -40.0, 7.0, 26.0, 100.0, Color("4a2c38"), 0.34, 5]); over.append(["motes", -h, h, -110.0, 10.0, Color("ffb45a"), 10, 8.0, -9.0, 2.0])
## A tower on wheels, made to climb a wall from.
func _tower(x: float, y: float, k: float, col: Color) -> void:
	var w := 27.0 * k; var t := 128.0 * k; for d: float in [-1, 1]: oval(x + d * w * 0.72, y - 5 * k, 9 * k, 9 * k, col.darkened(0.55))
	sh([x - w, y - 8 * k, x - w * 0.8, y - t, x + w * 0.8, y - t, x + w, y - 8 * k], col.lightened(0.02), col.darkened(0.30)); var n := 11
	for i in n: var u := i / float(n); var ww := lerpf(w, w * 0.8, u); var yy := y - 8 * k - u * (t - 8 * k); box(x - ww, yy - 1.4, ww * 2, 1.4, col.darkened(0.42)); if i % 2: box(x - ww, yy - 9 * k, ww * 2, 8 * k, Color(1, 0.8, 0.6, 0.06))
	sh([x + w * 0.4, y - 8 * k, x + w * 0.32, y - t, x + w * 0.8, y - t, x + w, y - 8 * k], Color(0.10, 0.03, 0.10, 0.34)); bar(x - w, y - 8 * k, x - w * 0.8, y - t, 3.4 * k, col.lightened(0.24)); bar(x + w, y - 8 * k, x + w * 0.8, y - t, 3.4 * k, col.darkened(0.45))
	for i in 3: var yy := y - (30.0 + i * 32.0) * k; box(x - w * 0.95, yy, w * 1.9, 3.6 * k, col.lightened(0.10)); arch(x - w * 0.18, yy - 5 * k, 9 * k, 15 * k, Color("2b161c"), Color("1f1018"))
	for d: float in [-0.80, -0.27, 0.26]: box(x + d * w, y - t - 9 * k, w * 0.40, 10 * k, col.lightened(0.06)); box(x + d * w, y - t - 9 * k, w * 0.40, 1.6 * k, col.lightened(0.30))
	sh([x - w * 0.8, y - t * 0.80, x - w * 1.9, y - t * 0.98, x - w * 1.9, y - t * 0.94, x - w * 0.8, y - t * 0.75], col.lightened(0.16), col.darkened(0.1)); bar(x - w * 1.8, y - t * 0.96, x - w * 0.7, y - t - 4 * k, 1.0, col.darkened(0.5))        # the bridge it lets down
	for d: float in [-1, 1]: oval(x + d * w * 0.72, y - 6 * k, 10 * k, 10 * k, col.darkened(0.25), col.darkened(0.45)); oval(x + d * w * 0.72, y - 6 * k, 3 * k, 3 * k, col.lightened(0.1))
	sh([x - 7 * k, y - t * 0.72, x + 7 * k, y - t * 0.72, x + 7 * k, y - t * 0.44, x, y - t * 0.49, x - 7 * k, y - t * 0.44], Color("a3242e"), Color("6d1a28"))


# ---- 8: a cavern far below

func _cavern() -> void:
	sky([[-186, "0f1428"], [-110, "24365c"], [-50, "3f6488"], [0, "3a5878"]]); glow(b, -74, e * 1.5 + 30.0, 120, Color("bdf0f4"), 0.66)
	for i in int(h * 2.0 / 46.0) + 1:        # pillars far away
		var x := -h + (i + 0.6 * hash_(i * 2.3)) * 46.0; if absf(x - b) < e * 0.75: continue
		var w := 9.0 + 9.0 * hash_(i * 3.7); var k := Color("35527a").lerp(Color("4f7c9c"), hash_(i * 1.9)); sh([x - w * 1.6, -186, x - w * 0.6, -120, x - w * 0.45, -70, x - w * 1.3, 2, x + w * 1.3, 2, x + w * 0.45, -70, x + w * 0.6, -120, x + w * 1.6, -186], k.darkened(0.25), k)
	teeth(3.0, -186, 78, 24, Color("2f456c"), e); band(-40, 2, Color("6fa3b4", 0.0), Color("6fa3b4", 0.42))
	cliff(func(y: float) -> float: return left(44, 0.34) + 10.0 * sin(y * 0.05), -1.0, Color("151b34"), Color("28335a"), Color("5b86a4"), 5.0); cliff(func(y: float) -> float: return right(46, 0.34) + 9.0 * sin(y * 0.06 + 1.0), 1.0, Color("151b34"), Color("2a355c"), Color("7ab0c4"), 12.0); teeth(8.0, -186, 46, 15, Color("161c36"))
	ground(Color("3a4c72"), Color("141a30")); glow(b, 5, e * 1.6, 15, Color("a8e8f0"), 0.45); var ice := Color("8fdde6")
	shards(right(30, 0.05), 2, 1.25, ice); shards(left(42, 0.05), 1, 1.0, Color("a5dff0")); if not small: shards(left(180, 0.3), 1, 1.3, Color("7cc4dc")); shards(right(120, 0.35), 2, 0.9, ice)
	for q: Array in [[right(66, 0.12), 1.0], [left(84, 0.14), 0.86], [right(10), 0.55], [left(12), 0.5]]: _eggs(q[0], 3, q[1])
	var thread := Color("dfeaf4", 0.55); web(minf(h, right(70, 0.2)), -180, 120, PI * 0.52, PI * 0.98, thread); web(maxf(-h, left(70, 0.2)), -180, 108, 0.05, PI * 0.46, thread)
	for q: Array in [[right(22, 0.06), 70.0, 0.8], [left(28, 0.05), 56.0, 0.9], [left(140, 0.2), 80.0, 0.7]]: bar(q[0], -186, q[0], -186 + q[1], 1.0, thread); _egg(q[0], -186 + q[1] + 15 * q[2], 13 * q[2], 17 * q[2])
	air.append(["glow", right(30, 0.05), -30.0, 80.0, Color("6fe0ee"), 0.40, 1.1]); air.append(["glow", left(42, 0.05), -24.0, 66.0, Color("6fd0ee"), 0.34, 0.9]); over.append(["motes", -h, h, -130.0, 0.0, Color("c8f6ff"), 12, 2.0, -3.0, 2.2])
func _egg(x: float, y: float, rx: float, ry: float) -> void: oval(x, y, rx, ry, Color("d8dbe0"), Color("7f88a6")); oval(x - rx * 0.12, y - ry * 0.10, rx * 0.74, ry * 0.76, Color("f4efe4"), Color("b3b6c6")); oval(x - rx * 0.3, y - ry * 0.4, rx * 0.26, ry * 0.2, Color(1, 1, 1, 0.8)); oval(x + rx * 0.12, y + ry * 0.12, rx * 0.30, ry * 0.32, Color("7a3b52", 0.35))
func _eggs(x: float, y: float, k: float) -> void:
	for q: Array in [[-15, -13, 10, 13], [14, -13, 10, 14], [0, -26, 10, 13], [-1, -12, 12, 14], [25, -8, 7, 9], [-26, -8, 7, 9]]: _egg(x + q[0] * k, y + q[1] * k, q[2] * k, q[3] * k)
	for q: Array in [[-34, 0, -6, -34], [34, 0, 8, -34], [-30, -2, 14, -28], [30, -3, -12, -28]]: bar(x + q[0] * k, y + q[1] * k, x + q[2] * k, y + q[3] * k, 0.9, Color("eef2f6", 0.7))


# ---- 9: a harbour in the cold north

func _harbour() -> void:
	sky([[-186, "566878"], [-120, "8799a2"], [-60, "bccac9"], [-28, "dfe4da"], [4, "c9d3cf"]])
	for q: Array in [[-90, -168, 170, 24], [120, -160, 170, 28], [-260, -150, 150, 22], [270, -140, 130, 18], [10, -138, 150, 9]]: glow(b + q[0], q[1], q[2], q[3], Color("45566a"), 0.55)
	hills(2.0, -42, 13, Color("a9b9bc"), -30.0, Color(1, 1, 1, 0.5)); hills(6.0, -36, 7, Color("93a6ab"), -28.0, Color(1, 1, 1, 0.3)); band(-34, 4, Color("8fa9ae"), Color("3c5f6d"))
	for i in int(h * 2.0 / 9.0): var y := -32.0 + 28.0 * hash_(i * 3.1); var w := 6.0 + 24.0 * hash_(i * 1.3) * (y + 40.0) / 36.0; box(-h + i * 9.0, y, w, 1.0, Color("e6eeea", 0.38) if i % 3 else Color("2f4f5d", 0.35))
	var x := left(92, 0.24); sh([x - 30, -28, x - 20, -38, x + 18, -39, x + 32, -28], Color("70828a"), Color("586a74")); sh([x - 8, -37, x - 5, -92, x + 5, -92, x + 8, -37], Color("dfe3df"), Color("a7b3b5")); sh([x - 7, -56, x - 6, -70, x + 6, -70, x + 7, -56], Color("a3525a")); box(x - 7, -95, 14, 3.4, Color("4d5a64")); box(x - 4, -104, 8, 9, Color("ffe9a8")); sh([x - 7, -104, x, -113, x + 7, -104], Color("5c4650")); sh([x, -37, x + 4, -92, x + 5, -92, x + 8, -37], Color(0.1, 0.15, 0.25, 0.25))
	air.append(["glow", x, -100.0, 52.0, Color("ffe9a8"), 0.55, 1.2]); _wreck(right(62, 0.12), -3)
	if h - b - e > 250.0: _mast(right(210, 0.0), -8, 84, -10)
	var deck := Color("8a7a6c"); var x1 := left(20, 0.0); for i in int((h + x1) / 26.0) + 1: post(x1 - i * 26.0, -22, 4, 5.4, deck.darkened(0.25)); box(x1 - i * 26.0 - 3.6, -24, 7.2, 2.6, Color("f2f6f6"))
	box(-h, -13, h + x1 + 5, 4.4, deck.lightened(0.16), deck.darkened(0.12)); box(-h, -8.6, h + x1 + 5, 3, deck.darkened(0.45))
	ground(Color("8d999c"), Color("414f5a"))        # wet stone, with snow in the joints
	for i in int(h / 13.0): var u := -h + i * 26.0; bar(u, 3, u - 5, 13, 1.0, Color("56646c"))
	band(12.4, 13.6, Color("56646c"), Color("56646c")); for i in int(h / 12.0): if hash_(i * 2.9) > 0.35: glow(-h + (i + hash_(i * 1.7)) * 24.0, 2.0 + 8.0 * hash_(i * 4.3), 20, 2.6, Color("f6fafa"), 0.9)
	for q: Array in [[right(10), 1.4], [left(30), 1.2]]: post(q[0], -12 * q[1], 2, 8, Color("4a5058")); oval(q[0], -12 * q[1], 5.4, 2.6, Color("727a82")); oval(q[0], -13.4 * q[1], 4.6, 1.6, Color("f0f4f4"))
	air.append(["glints", -h, h, -30.0, -8.0, Color("ffffff"), int(h / 15.0)]); air.append(["mist", -26.0, Color("e6ecea"), 0.26]); over.append(["motes", -h, h, -176.0, 14.0, Color("ffffff"), 26, -7.0, 13.0, 2.6])
func _mast(x: float, y: float, t: float, lean: float) -> void: bar(x, y, x + lean, y - t, 4.4, Color("5b4a42"), 2.6); bar(x - 18 + lean * 0.7, y - t * 0.72, x + 18 + lean * 0.7, y - t * 0.80, 2.4, Color("5b4a42"))
## A ship thrown against the quay.
func _wreck(x: float, y: float) -> void:
	var w := Color("6e5145"); var d := w.darkened(0.45); _mast(x + 14, y - 34, 104, 16)
	sh([x + 4, y - 112, x + 46, y - 124, x + 43, y - 94, x + 50, y - 78, x + 36, y - 82, x + 33, y - 62, x + 22, y - 80, x + 12, y - 72, x + 11, y - 92], Color("e6e2d4"), Color("aeb2ae")); sh([x + 34, y - 120.6, x + 46, y - 124, x + 43, y - 94, x + 50, y - 78, x + 40, y - 80.4], Color(0.2, 0.25, 0.35, 0.22)); for q: Array in [[-34, -40, 26, -128], [58, -52, 29, -128]]: bar(x + q[0], y + q[1], x + q[2], y + q[3], 0.9, Color("4b4650"))
	sh([x - 58, y - 66, x - 46, y - 34, x - 34, y - 6, x - 22, y + 4, x + 62, y + 4, x + 70, y - 30, x + 78, y - 58, x + 54, y - 46, x + 6, y - 36, x - 34, y - 46], w.lightened(0.12), w.darkened(0.28))
	for i in 4: var u := 0.18 + i * 0.22; bar(x - lerpf(55, 26, u), y - lerpf(62, 0, u), x + lerpf(76, 62, u), y - lerpf(54, 0, u) + 4, 1.1, d)
	sh([x + 6, y - 30, x + 12, y - 12, x + 6, y - 4, x + 18, y + 4, x + 36, y + 4, x + 42, y - 14, x + 36, y - 20, x + 38, y - 33, x + 26, y - 28, x + 20, y - 34], Color("2a2026"), Color("1c181f")); for i in 3: bar(x + 14 + i * 9, y - 30, x + 16 + i * 8, y + 3, 2.2, w.darkened(0.15))        # the hole, and its ribs
	sh([x - 58, y - 66, x - 34, y - 46, x + 6, y - 36, x + 54, y - 46, x + 78, y - 58, x + 78, y - 53, x + 54, y - 41, x + 6, y - 31, x - 35, y - 41, x - 56, y - 60], w.lightened(0.34), w.lightened(0.14)); bar(x - 54, y - 62, x - 88, y - 82, 4.0, w.lightened(0.10), 1.6)
	for q: Array in [[-50, -57, 16], [18, -39, 20], [56, -49, 14]]: glow(x + q[0], y + q[1], q[2], 3.0, Color("ffffff"), 0.9)


# ---- 10: a hall of ice and rock

func _hall() -> void:
	sky([[-186, "121c36"], [-100, "1f3560"], [0, "335684"]]); var gap := maxf(96.0, e * 1.18); var pale := Color("dff3fa")
	for i in range(-5, 6):        # tall windows; the boss stands before the widest
		var x := b + i * gap; if absf(x) > h + 60.0: continue
		var w := e * 1.25 if i == 0 else 40.0; var t := 172.0 if i == 0 else 128.0; arch(x, -16, w + 16.0, t + 9.0, Color("1f355a"), Color("35587f"), true); arch(x, -18, w, t, Color("9fcbe4") if i else Color("b9def0"), pale, true)
		if i: bar(x, -18, x, -142, 2.4, Color("35587f")); bar(x - 20, -70, x + 20, -70, 2.4, Color("35587f")); bar(x - 20, -106, x + 20, -106, 2.0, Color("35587f"))
		else: for d: float in [-0.27, 0.27]: bar(x + d * w, -18, x + d * w, -172, 2.0, Color("8db9d4"))
		sh([x - w * 0.5, -18, x + w * 0.5, -18, x + w * 0.5 - 34, 4, x - w * 0.5 - 50, 4], Color(pale, 0.34), Color(pale, 0.10))
	glow(b, -70, e * 1.3, 120, Color("eefaff"), 0.42); band(-20, 1, Color("5b86aa"), Color("345a80")); band(-20, -18, Color("a8d2e6"), Color("7fb0cc")); band(-10, -8.6, Color("94c4dc"), Color("6a9bba"))        # steps
	_seat(right(48, 0.10), -8); var ice := Color("6d9cc0"); teeth(4.0, -186, 74, 17, Color("9ccbe4"), e * 0.9)
	for q: Array in [[left(20, 0.02), 20.0], [right(4, 0.0), 18.0], [left(128, 0.16), 24.0], [right(112, 0.24), 24.0], [left(250, 0.24), 26.0]]: _pillar(q[0], q[1], ice)
	teeth(9.0, -186, 40, 12, Color("5c8cb4")); ground(Color("6fa0c2"), Color("24406a")); var mat := right(48, 0.10) + 40.0 + h; box(-h, 3.4, mat, 8, Color("6d2c42"), Color("4c2038")); box(-h, 3.4, mat, 1.0, Color("c39a52")); box(-h, 10.6, mat, 1.0, Color("8a6a3e"))
	for q: Array in [[left(54, 0.06), 1.0], [right(96, 0.16), 1.0], [left(190, 0.2), 0.9]]: var x: float = q[0]; bar(x - 8, 2, x, -22, 2.2, Color("22304c")); bar(x + 8, 2, x, -22, 2.2, Color("22304c")); sh([x - 11, -30, x + 11, -30, x + 6, -21, x - 6, -21], Color("3b4d70"), Color("22304c")); box(x - 12, -32, 24, 2.6, Color("6d84a8")); air.append(["glow", x, -40.0, 56.0, Color("6fc8ff"), 0.55, 5.0]); air.append(["flame", x, -30.0, 0.95, Color("59b8ff")])
	for q: Array in [[left(6), 26, 16], [right(24), 34, 20], [left(92, 0.1), 40, 26]]: rock(q[0], 4, q[1], q[2], Color("9cc4dc"), q[1])
	over.append(["motes", -h, h, -170.0, 6.0, Color("ffffff"), 14, 2.0, 5.0, 2.2])
func _pillar(x: float, w: float, col: Color) -> void:
	sh([x - w * 0.5, -186, x + w * 0.5, -186, x + w * 0.5, 0, x - w * 0.5, 0], col.darkened(0.30), col); box(x - w * 0.5, -186, w * 0.22, 186, col.lightened(0.10), col.lightened(0.36)); box(x + w * 0.16, -186, w * 0.34, 186, Color(0.04, 0.10, 0.24, 0.30)); box(x - w * 0.12, -186, w * 0.08, 186, Color(1, 1, 1, 0.10))
	for i in 6: var y := -160.0 + i * 27.0; bar(x - w * 0.5, y, x + w * 0.5, y + 6.0 * (hash_(x + i) - 0.5), 1.0, Color(0.05, 0.12, 0.26, 0.28))
	box(x - w * 0.72, -7, w * 1.44, 9, col.lightened(0.20), col.darkened(0.12)); box(x - w * 0.62, -12, w * 1.24, 5, col.lightened(0.06)); for i in 4: tooth(x - w * 0.4 + i * w * 0.27, 0, w * 0.24, -20.0 - 16.0 * hash_(x + i * 2.0), Color("c8e8f6"))
func _seat(x: float, y: float) -> void:
	var s := Color("6a7f9e"); for q: Array in [[-24, 0, 118], [24, 0, 118], [-13, 0, 138], [13, 0, 138], [0, 0, 156]]: shard(x + q[0], y, 14, q[2], q[0] * 0.18, Color("7fa8c6"))
	thing([x - 25, y, x - 25, y - 94, x - 14, y - 104, x + 14, y - 104, x + 25, y - 94, x + 25, y], s, 4.0); box(x - 16, y - 90, 32, 50, Color("7c3040"), Color("55203a")); box(x - 18, y - 92, 36, 2.4, GOLD); box(x - 18, y - 92, 2.2, 54, GOLD); box(x + 15.8, y - 92, 2.2, 54, GOLD.darkened(0.2)); thing([x - 34, y, x - 34, y - 34, x + 34, y - 34, x + 34, y], s.darkened(0.06), 4.0); box(x - 28, y - 38, 56, 5, Color("eef6fa"), Color("c0d4e2"))
	for d: float in [-1, 1]: thing([x + d * 38 - 6, y, x + d * 38 - 6, y - 50, x + d * 38 + 6, y - 50, x + d * 38 + 6, y], s.lightened(0.10), 2.4); oval(x + d * 38, y - 54, 6, 6, GOLD, GOLD.darkened(0.35))


# ---- 11: a ruined keep at night

func _keep() -> void:
	sky([[-186, "0c1026"], [-120, "262a52"], [-50, "5a567e"], [4, "8a82a0"]]); for i in int(h / 7.0): var x := -h + hash_(i * 3.1) * h * 2.0; var y := -180.0 + 100.0 * hash_(i * 1.7); box(x, y, 1.3, 1.3, Color(1, 1, 1, 0.25 + 0.5 * hash_(i * 5.3)))
	var m := Vector2(b - e * 0.10, -106); glow(m.x, m.y, 190, 150, Color("cfc8ea"), 0.62); oval(m.x, m.y, 56, 56, Color("fbf7e6"), Color("dcd6d8")); for q: Array in [[-20, -16, 11], [16, 8, 14], [-12, 22, 8], [22, -24, 7]]: oval(m.x + q[0], m.y + q[1], q[2], q[2] * 0.9, Color("c9c2cc", 0.55))
	for q: Array in [[-70, -88, 80], [60, -124, 70], [150, -150, 110], [-190, -140, 120]]: glow(b + q[0], q[1], q[2], 6, Color("4b4670"), 0.62)
	hills(3.0, -30, 9, Color("5c5880"), 4.0, Color(0.9, 0.88, 1, 0.3)); var far := Color("4a4668")
	for q: Array in [[left(16, 0.10), 26.0, 84.0], [right(6, 0.12), 22.0, 70.0], [left(180, 0.2), 30.0, 100.0]]: _ruin(q[0], -12, q[1], q[2], far, q[2])
	glow(b, -34, e * 1.7, 46, Color("cfc8e2"), 0.55); var x0 := right(18, 0.10); var near_ := Color("302d47"); wall(x0 + 40, -58, h * 2.0, 60, near_.lightened(0.03), 4.0); for i in int(h / 9.0): if hash_(i * 2.3) > 0.34: box(x0 + 42 + i * 18.0, -67, 10, 10, near_.lightened(0.07), near_.lightened(0.03))
	_ruin(x0 + 22, 0, 52, 146, near_, 3.0); _ruin(x0 + 128, 0, 44, 112, near_.lightened(0.04), 8.0)
	var x1 := left(60, 0.14); wall(-h - 10, -44, h + x1 - 6, 46, near_.lightened(0.06), 6.0); for i in int((h + x1) / 18.0): if hash_(i * 3.7) > 0.4: box(-h + i * 18.0, -53, 10, 10, near_.lightened(0.09))
	_ruin(x1, 0, 46, 122, near_.lightened(0.03), 5.0); if not small: _ruin(x1 - 150, 0, 40, 94, near_.lightened(0.05), 11.0)
	bare(right(4), 1, 74, Color("232036"), 9.0); ground(Color("4b4864"), Color("1c1b2c"), Color("6a6680")); glow(b, 6, e * 1.5, 14, Color("d6d0ec"), 0.30)
	for q: Array in [[right(36, 0.04), 1.0], [left(30, 0.06), -0.9], [left(150, 0.3), 1.0]]:        # old bones
		for i in 4: var x: float = q[0] + i * 9.0 * signf(q[1]); var t := (30.0 - absf(i - 1.4) * 6.0) * absf(q[1]); for j in 4: var u0 := j / 4.0; var u1 := (j + 1) / 4.0; bar(x + sin(u0 * 2.4) * t * 0.36, 4 - u0 * t, x + sin(u1 * 2.4) * t * 0.36, 4 - u1 * t, lerpf(3.4, 1.0, u0), Color("cfc9c4").darkened(0.12 * (3 - j)), lerpf(3.4, 1.0, u1))
	air.append(["mist", -14.0, Color("b8b0d8"), 0.26]); for q: Array in [[x0 + 22, -92.0], [x1, -76.0]]: air.append(["glow", q[0], q[1], 32.0, Color("b06aff"), 0.70, 1.8])
	over.append(["motes", -h, h, -110.0, 4.0, Color("c79cff"), 9, 3.0, -5.0, 2.2])
## A tower with its top broken off.
func _ruin(x: float, y: float, w: float, t: float, col: Color, s: float) -> void:
	wall(x - w * 0.5, y - t * 0.86, w, t * 0.86, col, s); var a := PackedVector2Array([Vector2(x + w * 0.56, y - t * 0.86), Vector2(x - w * 0.56, y - t * 0.86)]); for i in 8: var u := i / 7.0; a.append(Vector2(x - w * 0.56 + u * w * 1.12, y - t * (0.90 + 0.16 * hash_(s + i * 2.7) * (1.25 - u))))
	pg(a, col.lightened(0.10), col); box(x - w * 0.56, y - t * 0.87, w * 1.12, 2.6, col.lightened(0.16)); arch(x, y - t * 0.58, w * 0.20, t * 0.12, Color("c08aff"), Color("7a48c8")); arch(x - w * 0.04, y - t * 0.24, w * 0.16, t * 0.09, Color("15132a"), Color("15132a")); bar(x + w * 0.1, y - t * 0.84, x + w * 0.24, y - t * 0.62, 1.4, col.darkened(0.45)); bar(x + w * 0.24, y - t * 0.62, x + w * 0.12, y - t * 0.46, 1.2, col.darkened(0.45))


# ---- 12: the crater of a volcano

func _crater() -> void:
	sky([[-186, "170b14"], [-126, "4a1a20"], [-74, "a83a22"], [-34, "ff9a3c"], [4, "ffc85a"]]); glow(b, -58, e * 1.7 + 40.0, 118, Color("ffd878"), 0.78)
	for q: Array in [[-90, -164, 150, 26], [100, -158, 160, 30], [-250, -140, 130, 26], [260, -140, 130, 26]]: glow(b + q[0], q[1], q[2], q[3], Color("241018"), 0.75)
	var z := _noise(7, 0.012, true); var rim := func(x: float) -> float: return -44.0 - 34.0 * smoothstep(e * 0.5, e * 2.6, absf(x - b)) - 16.0 * z.get_noise_1d(x)
	land(rim, -h, h, -22, Color("7a2c22"), Color("d0562a"), Color(1, 0.75, 0.35, 0.45), 6.0)
	for q: Array in [[right(92, 0.24), 7.0], [left(120, 0.32), 6.0]]: var x: float = q[0]; var y: float = rim.call(x) + 3.0; var w: float = q[1]; sh([x - w * 0.5, y, x + w * 0.4, y, x + w * 0.9, -22, x - w, -22], Color("fff0a0"), Color("ffb03c")); glow(x, -30, 26, 20, Color("ffd060"), 0.6)        # lava runs down
	band(-24, 3, Color("ffe07a"), Color("f0662a")); for i in int(h * 2.0 / 12.0): var x := -h + i * 12.0 + 8.0 * hash_(i); var y := -21.0 + 20.0 * hash_(i * 3.7); var w := 8.0 + 20.0 * hash_(i * 2.1); sh([x, y, x + w * 0.4, y - 1.6, x + w, y, x + w * 0.5, y + 1.8], Color("a83320", 0.75) if i % 2 else Color("fff2b0", 0.7))
	cliff(func(y: float) -> float: return left(40, 0.36) + 0.22 * minf(0.0, y + 60.0) + 9.0 * sin(y * 0.07), -1.0, Color("1d1218"), Color("3a2024"), Color("c25028"), 6.0); cliff(func(y: float) -> float: return right(38, 0.32) - 0.20 * minf(0.0, y + 60.0) + 9.0 * sin(y * 0.06 + 1.0), 1.0, Color("20131a"), Color("3a2024"), Color("e06a30"), 14.0)
	var x2 := right(66, 0.42); var run := func(y: float) -> float: return x2 + 6.0 * sin(y * 0.045) + 2.0 * sin(y * 0.13)
	for i in 6: glow(run.call(-160.0 + i * 30.0), -160 + i * 30, 26, 30, Color("ff6a20"), 0.34)
	for i in 36:
		var y := -186.0 + i * 5.2; var y1 := y + 5.2; var w := 1.8 + i * 0.09; var a := Vector2(run.call(y), y); var d := Vector2(run.call(y1), y1)
		for q: Array in [[1.0, Color("ff9a34")], [0.45, Color("ffeea8")]]: var u := Vector2(w * q[0], 0); quad(a - u, a + u, d + u, d - u, q[1], q[1], q[1], q[1])
	glow(x2, 0, 34, 12, Color("ffc050"), 0.7)
	ground(Color("3d2629"), Color("150c11")); band(0, 1.6, Color("ffb050"), Color("a84a28")); glow(b, 4, e * 1.6, 11, Color("ff9a3c"), 0.42)
	for i in int(h / 21.0) + 1:        # the ground is cracked, and it glows from below
		var x := -h + (i + 0.5 * hash_(i * 1.9)) * 42.0; var y := 5.0 + 6.0 * hash_(i * 2.3); glow(x + 16, y + 1, 24, 6, Color("ff6a20"), 0.42)
		for k in 5:
			var d := x + 5.0 + 6.0 * hash_(i * 2.0 + k); var y1 := y + 4.2 * (hash_(i * 3.0 + k * 1.7) - 0.45); bar(x, y, d, y1, 1.7 - 0.2 * k, Color("ffd070").lerp(Color("ff7a28"), k / 4.0)); if k in [1, 3]: bar(d, y1, d + 3.4 * (k - 2), y1 + 4.4, 1.0, Color("ff7a28"), 0.3)
			x = d; y = y1
	for q: Array in [[right(8), 24, 18], [right(40, 0.06), 46, 40], [left(12), 24, 16], [left(50, 0.06), 44, 34], [left(150, 0.3), 50, 28]]: rock(q[0], 4, q[1], q[2], Color("4a2c2e"), q[1]); glow(q[0] - q[1] * 0.2, 3, q[1] * 0.6, 5, Color("ff7a30"), 0.45)
	air.append(["glow", b, -26.0, e * 1.5, Color("ff8a30"), 0.34, 1.3]); air.append(["glow", x2, -60.0, 60.0, Color("ff7a2a"), 0.36, 2.1]); air.append(["smoke", left(70, 0.2), -60.0, 12.0, 34.0, 120.0, Color("2a1820"), 0.42, 6]); over.append(["motes", -h, h, -170.0, 12.0, Color("ffb04a"), 26, 6.0, -17.0, 2.6])


# ---- close to the eye. Here 0 is the lower edge of the picture

func _near(n: int) -> void:
	var col := Color(NEAR[n][0]); var what: String = NEAR[n][1]; var edge := func(x: float) -> float: return -5.0 - 1.8 * sin(x * 0.035 + n) - 5.0 * maxf(smoothstep(b + e + 50.0, b + e + 220.0, x), smoothstep(110.0 - h, 10.0 - h, x))
	land(edge, -h, h, 8, col.lightened(0.07), col.darkened(0.2), Color(1, 1, 0.9, 0.14), 9.0); var gap := {grass = 9.0, reed = 13.0}.get(what, 34.0) as float
	for i in int(h * 2.0 / gap):
		var x := -h + (i + 0.7 * hash_(i * 1.3)) * gap; var y: float = edge.call(x) + 1.5; var out := maxf(smoothstep(b + e + 20.0, b + e + 150.0, x), smoothstep(80.0 - h, 10.0 - h, x)); var k := hash_(i * 2.9 + n); if hash_(floorf(i / 4.0) * 3.1 + n) < 0.35 and what in ["grass", "reed"]: continue
		match what:        # low before the fighters, higher at the sides
			"grass": flat(Vector2(x - 1.2, y), Vector2(x + 1.2, y), Vector2(x + 6.0 * (hash_(i * 4.1) - 0.45), y - 3.0 - 6.0 * k - 5.0 * out * k), col.lightened(0.05))
			"reed": for j in 3: bar(x + j * 2.4, y, x + j * 2.4 + 5.0 * (hash_(i + j * 2.0) - 0.4), y - 3.0 - 4.0 * k - 28.0 * out * hash_(i * 1.7 + j), 1.8, col.lightened(0.03 * j), 0.4)
			"rock": if k > 0.4: rock(x, y + 2, 14.0 + 40.0 * out * k, 3.0 + 3.0 * k + 18.0 * out * k, col.lightened(0.09), i)
			"stump": if k > 0.45 and out > 0.1: bar(x, y + 2, x + 4.0 * (k - 0.6), y - 3.0 - 24.0 * out * k, 6.0, col.lightened(0.06), 3.0); rock(x + 13, y + 2, 16, 5, col.lightened(0.05), i)
			"stake": if k > 0.3 and out > 0.4: bar(x, y + 3, x + 7, y - 5.0 - 22.0 * out * k, 5.0, col.lightened(0.10), 0.6)
			"crystal": if k > 0.45 and out > 0.1: shard(x, y + 3, 7, 6.0 + 26.0 * out * k, 3.0 * (k - 0.5) * 6.0, col.lightened(0.20)); shard(x + 6, y + 3, 5, 5.0 + 14.0 * out * k, 5, col.lightened(0.13))
			"ice": if k > 0.4 and out > 0.1: tooth(x, y + 3, 10, -(6.0 + 20.0 * out * k), col.lightened(0.24)); tooth(x + 8, y + 3, 7, -(4.0 + 11.0 * out * k), col.lightened(0.16))
			"bone": if k > 0.4: rock(x, y + 2, 22, 4.0 + 8.0 * out, col.lightened(0.07), i); bar(x + 12, y + 2, x + 17, y - 3.0 - 16.0 * out * k, 3.0, col.lightened(0.18), 0.8)


## Everything that moves in a place. A still picture takes one look at it; a living one calls step().
class Air extends Node2D:
	var all: Array = []; var t := 4.0
	func put(items: Array, less := false) -> void:
		for q in get_children(): remove_child(q); q.queue_free()
		all.clear(); var soft := Pal.glow_tex(); var cloud := _cloud(); var add := CanvasItemMaterial.new(); add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		for d: Array in items:
			var nodes: Array = []
			match d[0]:
				"glow": nodes.append(Pal.glow(Vector2(d[1], d[2]), d[3], d[4], d[5]))
				"flame": var f := Flame.new(); f.col = d[4]; f.position = Vector2(d[1], d[2]); nodes.append(f)
				"smoke": for i in int(d[8]): nodes.append(_soft(cloud, d[6]))
				"mist": for i in 5: nodes.append(_soft(cloud, d[2]))
				"motes": for i in (int(d[6]) if not less else int(d[6]) / 2): var s := _soft(soft, d[5]); s.scale = Vector2.ONE * d[9] * (0.7 + 0.8 * Pal.hash1(i * 3.7)) / 64.0; nodes.append(s); if (d[5] as Color).b < 0.6: s.material = add
				"glints": for i in int(d[6]): var s := _soft(soft, d[5]); s.scale = Vector2(5.0 + 9.0 * Pal.hash1(i * 2.7), 0.9) / 64.0; nodes.append(s)
			for q: Node2D in nodes: add_child(q)
			all.append([d, nodes])
		step(0.0)
	static var _puff: GradientTexture2D
	static func _cloud() -> Texture2D:
		if _puff == null: var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0]); g.colors = PackedColorArray([Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.17), Color(1, 1, 1, 0)]); _puff = GradientTexture2D.new(); _puff.gradient = g; _puff.fill = GradientTexture2D.FILL_RADIAL; _puff.fill_from = Vector2(0.5, 0.5); _puff.fill_to = Vector2(1.0, 0.5); _puff.width = 128; _puff.height = 128
		return _puff
	func _soft(tex: Texture2D, col: Color) -> Sprite2D: var s := Sprite2D.new(); s.texture = tex; s.modulate = col; return s
	func step(by: float) -> void:
		t += by
		for q: Array in all:
			var d: Array = q[0]; var nodes: Array = q[1]
			match d[0]:
				"glow": nodes[0].modulate.a = d[5] * (0.86 + 0.10 * sin(t * d[6] + d[1]) + 0.06 * sin(t * d[6] * 2.7))
				"flame": var f: Node2D = nodes[0]; var p: float = t + d[1]; f.scale = Vector2(1.0 + 0.07 * sin(p * 9.1), 1.0 + 0.13 * sin(p * 7.3) + 0.06 * sin(p * 17.0)) * d[3]; f.skew = 0.10 * sin(p * 5.1) + 0.04 * sin(p * 11.0)
				"smoke":
					for i in nodes.size(): var u := fposmod(t * 0.075 + float(i) / nodes.size(), 1.0); var s: Sprite2D = nodes[i]; s.position = Vector2(d[1] + u * u * 34.0 + 4.0 * sin(t * 0.7 + i * 2.0) * u, d[2] - u * d[5]); s.scale = Vector2.ONE * lerpf(d[3], d[4], u) * 1.5 / 64.0; s.modulate.a = d[7] * 1.3 * sin(PI * pow(u, 0.6))
				"mist": for i in nodes.size(): var s: Sprite2D = nodes[i]; s.position = Vector2((i - 2) * 150.0 + 46.0 * sin(t * 0.11 + i * 1.9), d[1] + 5.0 * sin(i * 2.3)); s.scale = Vector2(170.0, 20.0) / 64.0; s.modulate.a = d[3] * (0.8 + 0.3 * sin(t * 0.23 + i * 2.6))
				"motes": var w: float = d[2] - d[1]; var y: float = d[4] - d[3]; for i in nodes.size(): var u := fposmod(Pal.hash1(i * 5.3) + t * d[8] * (0.7 + 0.6 * Pal.hash1(i * 1.9)) / y, 1.0); var s: Sprite2D = nodes[i]; s.position = Vector2(d[1] + fposmod(Pal.hash1(i * 2.1) * w + t * d[7] + 6.0 * sin(t * 0.8 + i), w), d[3] + u * y); s.modulate.a = minf(1.0, 1.7 * sin(PI * u))
				"glints": var w: float = d[2] - d[1]; for i in nodes.size(): var s: Sprite2D = nodes[i]; s.position = Vector2(d[1] + fposmod(Pal.hash1(i * 3.9) * w + t * 1.4, w), lerpf(d[3], d[4], Pal.hash1(i * 7.7))); s.modulate.a = pow(maxf(0.0, sin(t * (0.7 + 0.8 * Pal.hash1(i * 1.3)) + i * 2.1)), 2.0)


## A flame about 24 tall. It is drawn once and then only bent.
class Flame extends Art:
	var col := Color("ff9a3c")
	func _draw() -> void:
		for q: Array in [[1.0, col.darkened(0.12)], [0.68, col.lerp(Color("fff0a0"), 0.55) if col.r > 0.9 else col.lightened(0.45)], [0.36, Color("fffbe6")]]:
			var k: float = q[0]; draw_colored_polygon(Limb.curve([0, 1, -6.4 * k, -2 * k, -8 * k, -9 * k, -4.6 * k, -15 * k, -1.4 * k, -26 * k, 3.4 * k, -17 * k, 7.6 * k, -11 * k, 6.4 * k, -2 * k], 5), q[1])
