class_name Mount extends Art
## A horse that gallops, stops and rears. Drawn again every frame it moves; about 34 long, like Art.horse, with its feet at 0.

const PIVOT := Vector2(-9.5, -13.5)        # it rears on its hind legs
const COATS: Array[Color] = [Color("7a4a30"), Color("4a332c"), Color("a8703f"), Color("8c7768"), Color("5b3626"), Color("c09566"), Color("68453a"), Color("3a2a28"), Color("93573a"), Color("b8a08a"), Color("6a4230"), Color("7d6250")]
var col := Color.WHITE
var cloth := Color("3f6ea3")
var white := false         # white socks and a blaze
var rider: Person
var size_ := 1.0
var beat := 0.0            # steps, 1 for a whole one
var run := 0.0             # 0 stands, 1 gallops
var rear := 0.0            # 0 to 1
var sacks := 0
var t := 0.0
# where it goes, in the measures of the world
var goal := 0.0
var v := 0.0
var fast := 300.0
var brake := 420.0


func make(i: int, size__: float, blanket: Color) -> Mount:
	col = COATS[i % COATS.size()]; white = i % 3 == 0; size_ = size__; cloth = blanket; t = i * 1.7; beat = Pal.hash1(i * 3.3); scale = Vector2.ONE * size_; add_child(Pal.shadow(Vector2(0, 0.4), 52, 9)); return self


## Somebody in the saddle, or nobody.
func seat(p: Person, their: float) -> void:
	rider = p
	if p: p.scale = Vector2.ONE * their / size_; _sit()


func go(x: float, speed := 0.0) -> void: goal = x; if speed > 0.0: fast = speed


func step(d: float) -> void:
	var left := goal - position.x; v = move_toward(v, minf(fast, sqrt(2.0 * brake * absf(left))) if absf(left) > 1.0 else 0.0, 760.0 * d)
	if v > 1.0: position.x += signf(left) * minf(v * d, absf(left)); if absf(left) > 1.0: scale.x = size_ * signf(left)
	t += d; beat += d * v / size_ / 58.0; run = lerpf(run, clampf(v / size_ / 105.0, 0.0, 1.0), 1.0 - exp(-9.0 * d)); _sit(); queue_redraw()


func _hold() -> Transform2D:
	var a := cos(beat * TAU) * 0.075 * run - rear * 0.82; return Transform2D(a, PIVOT + Vector2(0, -absf(sin(beat * TAU)) * 2.4 * run + 1.2 * rear)) * Transform2D(0.0, -PIVOT)
func _sit() -> void: if rider: var h := _hold(); rider.position = h * Vector2(-0.6, -18.4); rider.rotation = h.get_rotation() * 0.55 + (0.12 * run)


func _leg(at: Vector2, a: float, b: float, c: Color, wide := 1.0) -> void:
	var k := at + Vector2(sin(a), cos(a)) * 7.0; var f := k + Vector2(sin(a - b), cos(a - b)) * 6.0; var n := Vector2(cos(a), -sin(a)); var q := Vector2(cos(a - b), -sin(a - b)); var e := f + Vector2(sin(a - b), cos(a - b)) * 1.5
	draw_colored_polygon(PackedVector2Array([at - n * 2.5 * wide, at + n * 2.5 * wide, k + n * 1.35, k - n * 1.35]), c); draw_colored_polygon(PackedVector2Array([k - q * 1.35, k + q * 1.35, f + q * 0.95, f - q * 0.95]), c)
	if white: draw_colored_polygon(PackedVector2Array([k.lerp(f, 0.4) - q * 1.15, k.lerp(f, 0.4) + q * 1.15, f + q, f - q]), Color("d9c8b2") if wide >= 1.0 else Color("a08f80"))
	draw_colored_polygon(PackedVector2Array([f - q, f + q, e + q * 1.7, e - q * 1.1]), Color("241815"))


func _draw() -> void:
	var h := _hold(); var dark := col.darkened(0.34); var hair := col.darkened(0.58); var ph := beat * TAU
	# the legs reach out and gather; when it rears, the front ones paw the air
	for q: Array in [[8.0, 1.55, true, true], [-11.4, 0.35, false, true], [-10.0, -0.25, false, false], [9.6, 0.85 + PI * 0.75, true, false]]:
		var fore: bool = q[2]; var u: float = ph + q[1]; var a := (sin(u) * (0.95 if fore else 0.85) + (0.08 if fore else -0.05)) * run + (0.0 if fore else 0.16) * (1.0 - run); var b := (maxf(0.0, cos(u)) * (1.7 if fore else 1.35) + 0.08) * run + (0.0 if fore else 0.34) * (1.0 - run)
		if fore and rear > 0.0: a = lerpf(a, 1.25 + 0.35 * sin(t * 11.0 + q[1] * 2.0), rear); b = lerpf(b, 1.75 + 0.3 * sin(t * 11.0 + q[1]), rear)
		elif rear > 0.0: a = lerpf(a, 0.20 if q[3] else -0.06, rear); b = lerpf(b, 0.36, rear)
		_leg(h * Vector2(q[0], -13.6), a, b, dark if q[3] else col.darkened(0.12), 0.94 if q[3] else 1.0)
	draw_set_transform_matrix(h); home = h
	# tail
	var root := Vector2(-14.2, -20.2); var a0 := lerpf(0.12, 1.25, run) + 0.5 * rear; var l := PackedVector2Array(); var r := PackedVector2Array(); var at := root
	for i in 6: var u := i / 5.0; var a := -a0 * (1.0 - 0.25 * u) + 0.22 * sin(t * (3.0 + 9.0 * run) - i * 1.1) * (0.4 + run) * u; var dir := Vector2(sin(a), cos(a)); var n: Vector2 = Vector2(dir.y, -dir.x) * [0.9, 1.9, 2.4, 2.1, 1.4, 0.2][i]; l.append(at + n); r.insert(0, at - n); at += dir * 3.5
	l.append_array(r); draw_colored_polygon(l, hair)
	# body, darker below
	poly([-15.4, -17.4, -14.4, -20.6, -11.6, -22.7, -8, -22.8, -3, -21.6, 2, -21.5, 6.6, -22.7, 10, -22.2, 13, -18.6, 12.6, -14.2, 9.4, -11.2, 3, -10.4, -3, -10.8, -8, -12, -12.6, -12.6, -15, -14.6], col); poly([-15, -14.8, -8, -14.4, 2, -13.2, 12.7, -15.4, 12.4, -13.8, 9.4, -11.2, 3, -10.4, -3, -10.8, -8, -12, -12.6, -12.6], col.darkened(0.18)); poly([-14.4, -20.6, -11.6, -22.7, -8, -22.8, -3, -21.6, -4, -19.6, -11, -19.6], col.lightened(0.13))
	# neck and head: low and stretched at full gallop
	var nk := h * Transform2D(0.34 * run - 0.42 * rear + 0.05 * sin(t * 1.3) * (1.0 - run) + 0.07 * sin(ph) * run, Vector2(9, -18)) * Transform2D(0.0, Vector2(-9, 18)); draw_set_transform_matrix(nk)
	poly([4.6, -21.8, 9, -27.4, 13, -31.6, 17, -33.8, 17.8, -30, 15.4, -23, 13.4, -16.6, 9, -13.6], col); poly([15.4, -23, 17.8, -30, 15.8, -29, 12.2, -20, 11, -14.6, 13.4, -16.6], col.darkened(0.14)); poly([14.2, -32, 17.2, -34.2, 20.6, -31.6, 24.8, -27.4, 24.6, -25.2, 21.6, -24.4, 16.6, -27.6], col); poly([22.4, -29.6, 24.8, -27.4, 24.6, -25.2, 21.6, -24.4, 21.4, -27], col.darkened(0.22)); poly([15.4, -33, 16.0, -36.8, 17.8, -33.6], col); poly([13.6, -32.6, 14.2, -35.8, 15.8, -33.0], dark)
	if white: poly([17.6, -33.6, 20.6, -31.4, 23.4, -28.6, 22.2, -28.8, 19.4, -31.0], Color("e9dcc8"))
	draw_circle(Vector2(18.9, -30.2), 0.75, Color("140c0a"), true, -1.0, true); line(21.0, -25.0, 19.0, -31.8, Color("2f1d14"), 0.7); line(21.6, -26.0, 6.5, -24.0, Color("2f1d14"), 0.7)
	for i in 6: var u := i / 5.0; var b := Vector2(lerpf(5.4, 15.6, u), lerpf(-22.4, -34.6, u) - 1.6 * sin(u * PI)); var tip := b + Vector2(-3.0 - 4.6 * run, 4.4 - 5.2 * run + 1.5 * sin(t * (2.0 + 11.0 * run) + i)); draw_colored_polygon(PackedVector2Array([b + Vector2(1.9, -1.6), b + Vector2(0.8, 2.0), tip]), hair)
	draw_polyline(PackedVector2Array([Vector2(16.2, -34.4), Vector2(20.8, -31.8), Vector2(24.8, -27.7)]), Color("f2b274", 0.75), 0.55, true)
	draw_set_transform_matrix(h); draw_polyline(PackedVector2Array([Vector2(-15.5, -17.6), Vector2(-14.5, -20.8), Vector2(-11.6, -22.9), Vector2(-8, -23)]), Color("f2b274", 0.85), 0.6, true)
	# blanket, saddle, girth, and the loot behind it
	poly([-6.6, -22.3, 5.8, -22.2, 5.2, -15.2, -6.2, -15.4], cloth.darkened(0.08)); line(-6.2, -16.4, 5.3, -16.2, cloth.lightened(0.3), 0.8); poly([-4.8, -22, -5.4, -25.4, -2.6, -23.6, 2.2, -23.6, 4.4, -26.6, 5, -22, 3.0, -17.4, -3.0, -17.4], Color("5b321d")); line(0.4, -17.4, 0.4, -10.8, Color("3a2115"), 1.1)
	for i in mini(sacks, 2): _sack(-8.6 - i * 0.6, -13.6 - i * 7.0 + 0.5 * sin(ph) * run, 0.86)
	home = Transform2D.IDENTITY; draw_set_transform_matrix(home)


func _sack(x: float, y: float, k: float) -> void:
	var p := func(a: Array) -> Array:
		for i in range(0, a.size(), 2): a[i] = x + a[i] * k; a[i + 1] = y + a[i + 1] * k
		return a
	poly(p.call([-5.4, 2, -6.4, -2, -4.4, -6.2, -1.6, -7.6, -2.6, -10, 2.6, -10, 1.6, -7.6, 4.4, -6.2, 6.4, -2, 5.4, 2]), Color("cdb488")); poly(p.call([1.6, -7.6, 4.4, -6.2, 6.4, -2, 5.4, 2, 1.8, 2, 2.8, -3]), Color("a88e62")); line(x - 1.9 * k, y - 7.6 * k, x + 1.9 * k, y - 7.6 * k, Color("6b4a2c"), 0.9)
