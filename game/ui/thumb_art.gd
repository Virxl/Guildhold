class_name ThumbArt extends Art
## The subjects of the card pictures, seen from near by. The businesses are those of the hideout (world/station.gd), drawn again: broader, with more to see, so that they fill a wide picture.
## Ground is y = 0, up is minus, and frame says how far a subject reaches.

const PERKS: Array[String] = ["fresh", "first", "start", "quick", "night", "long", "room", "full", "keep", "wide", "deep", "built", "second"]
const IRON := Color("4b4650"); const STEEL := Color("9a949f"); const SHINE := Color("dcd6da"); const DARK := Color("1c1416")
const GOLD := Color("e9b449"); const GOLD_D := Color("a86c22"); const GOLD_L := Color("ffe08a"); const PAPER := Color("ead3a2"); const RED := Color("a8452f"); const CLOTH := Color("d9c7a4")
const FRAMES := {
	s0 = Rect2(-41, -63, 80, 63), s1 = Rect2(-41, -60, 95, 60), s2 = Rect2(-46, -68, 92, 68), s3 = Rect2(-45, -64, 92, 64), s4 = Rect2(-43, -69, 93, 69), s5 = Rect2(-47, -55, 96, 55), s6 = Rect2(-45, -60, 91, 60), s7 = Rect2(-48, -63, 99, 63), s8 = Rect2(-53, -65, 120, 65), s9 = Rect2(-55, -63, 110, 63),
	s10 = Rect2(-55, -72, 111, 72), s11 = Rect2(-57, -72, 109, 72), s12 = Rect2(-55, -67, 115, 67), s13 = Rect2(-47, -75, 98, 75), s14 = Rect2(-52, -72, 105, 72), s15 = Rect2(-51, -76, 103, 76), s16 = Rect2(-51, -80, 101, 80), s17 = Rect2(-50, -76, 100, 76), s18 = Rect2(-56, -77, 113, 77), s19 = Rect2(-48, -70, 100, 70),
	crowbar = Rect2(-36, -72, 93, 72), luck = Rect2(-30, -65, 60, 65), guns = Rect2(-52, -68, 101, 68), tools = Rect2(-36, -69, 82, 69), horses = Rect2(-18, -37, 43, 37),
	fresh = Rect2(-40, -52, 82, 52), first = Rect2(-29, -61, 64, 61), start = Rect2(-36, -59, 72, 59), quick = Rect2(-46, -70, 78, 70), night = Rect2(-43, -57, 87, 57), long = Rect2(-38, -68, 80, 68), room = Rect2(-46, -62, 92, 62), full = Rect2(-30, -63, 60, 63), keep = Rect2(-32, -61, 78, 61), wide = Rect2(-59, -60, 118, 60), deep = Rect2(-36, -76, 80, 76), built = Rect2(-38, -65, 83, 65), second = Rect2(-49, -63, 97, 63)}
var kind := ""
var frame := Rect2(-30, -60, 60, 60)
var lights: Array = []        # [where, how far, colour, strength], shone over the subject
var behind: Array = []        # smoke
var fire: Array = []          # foot, width, height


# Soft edges are made by drawing everything larger, so each edge here is hard.
func line(x1: float, y1: float, x2: float, y2: float, c: Color, w := 2.0) -> void: draw_line(Vector2(x1, y1), Vector2(x2, y2), c, w)
func dot(x: float, y: float, r: float, c: Color) -> void: draw_circle(Vector2(x, y), r, c)
func ring(x: float, y: float, r: float, c: Color, w := 2.0, a := 0.0, b := TAU) -> void: draw_arc(Vector2(x, y), r, a, b, 56, c, w)


func build(what: String) -> ThumbArt:
	kind = what; frame = FRAMES.get(what, FRAMES.luck); var E := Pal.EMBER
	match kind:
		"horses":
			var h := Big.new().make(2, 1.0, Color("a8452f")); h.white = true; h.beat = 0.0; for n in h.get_children(): h.remove_child(n); n.free()
			add_child(h)
		"s2": lights = [[Vector2(0, -37), 40, E, 0.45]]
		"s3": lights = [[Vector2(-15, -4), 26, Color("ff8a3c"), 0.7]]; fire = [Vector2(-15, 0), 16, 13]
		"s4": lights = [[Vector2(-14, -8), 44, Color("ff8a3c"), 0.65]]; fire = [Vector2(-14, 0), 26, 24]; behind = [[Pal.plume(Vector2(4, -66), 40, 34, Color(0.98, 0.88, 0.82, 0.8))]]
		"s7": lights = [[Vector2(-28, -14), 24, E, 0.35], [Vector2(28, -14), 24, E, 0.35]]
		"s8": lights = [[Vector2(0, -12), 34, E, 0.55]]
		"s9": lights = [[Vector2(-26, -20), 24, E, 0.35], [Vector2(26, -20), 24, E, 0.35]]
		"s10": lights = [[Vector2(-23, -13), 20, E, 0.35], [Vector2(18, -13), 20, E, 0.35]]
		"s14": lights = [[Vector2(-12, -26), 28, E, 0.7]]
		"s6": lights = [[Vector2(0, -12), 24, E, 0.22]]
		"s12": lights = [[Vector2(0, -24), 24, E, 0.45]]
		"s13": lights = [[Vector2(-30, -12), 20, E, 0.4], [Vector2(30, -12), 20, E, 0.4], [Vector2(0, -46), 50, E, 0.28]]
		"s15": lights = [[Vector2(0, -67), 22, Color("ffe08a"), 0.45], [Vector2(0, -16), 44, E, 0.40]]
		"s16": lights = [[Vector2(20, -76), 16, Color("ffe9a8"), 0.6]]
		"s17": lights = [[Vector2(0, -20), 46, E, 0.30]]
		"s18": lights = [[Vector2(-26, -14), 24, E, 0.35], [Vector2(26, -14), 24, E, 0.35]]
		"s19": lights = [[Vector2(-46, -33), 18, Color("ffe9a8"), 0.8], [Vector2(26, -30), 34, E, 0.35]]; behind = [[Pal.plume(Vector2(-31, -48), 34, 40, Color(0.98, 0.90, 0.86, 0.9))]]
		"crowbar": lights = [[Vector2(-12, -34), 34, Color("ffd06a"), 0.75]]
		"luck": lights = [[Vector2(-9, -36), 13, Color("fff6d0"), 0.9]]
		"tools": lights = [[Vector2(-15, -62), 20, Color("ffd06a"), 1.0]]
		"night", "start": lights = [[Vector2(0, -36), 40, Color("ffd06a"), 0.18]]
		"fresh": lights = [[Vector2(-24, -42), 14, Color("fff6d0"), 0.8]]
		"long": lights = [[Vector2(-10, -50), 28, Color("ffe08a"), 0.4]]
		"wide": lights = [[Vector2(-30, -12), 30, E, 0.28], [Vector2(28, -12), 30, E, 0.28]]
		"deep": lights = [[Vector2(-10, -30), 44, E, 0.30]]
		"built": lights = [[Vector2(-4, -36), 30, E, 0.25]]
	if not fire.is_empty(): add_child(Pal.fire(fire[0], fire[1], fire[2]))
	return self


# ---- small helpers
func put(x := 0.0, y := 0.0, turn := 0.0, k_ := 1.0, flip := false) -> void: home = Transform2D(turn, Vector2(-k_ if flip else k_, k_), 0.0, Vector2(x, y)); draw_set_transform_matrix(home)
func rr(x: float, y: float, w: float, h: float, r: float, c: Color) -> void:
	var v := PackedVector2Array(); r = minf(r, minf(w, h) / 2.0)
	for q: Array in [[x + w - r, y + r, -PI / 2], [x + w - r, y + h - r, 0.0], [x + r, y + h - r, PI / 2], [x + r, y + r, PI]]: for i in 7: v.append(Vector2(q[0], q[1]) + Vector2.from_angle(q[2] + i * PI / 12.0) * r)
	draw_colored_polygon(v, c)
func path(p: Array, c: Color, w: float) -> void:
	var v := PackedVector2Array(); for i in range(0, p.size(), 2): v.append(Vector2(p[i], p[i + 1]))
	draw_polyline(v, c, w); for q in v: draw_circle(q, w / 2.0, c)
## A word or a sign, its middle at x, y, as high as h.
func word(s: String, x: float, y: float, h: float, c: Color, bold := false) -> void:
	var f := Kit.sans(true) if bold else Kit.serif(); var q := h / 85.0; var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 120).x * q; draw_set_transform_matrix(home * Transform2D(0.0, Vector2(q, q), 0.0, Vector2(x - w / 2.0, y + h / 2.0))); draw_string(f, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 120, c); draw_set_transform_matrix(home)
func glint(x: float, y: float, r: float, c := Color("fffbe6")) -> void:
	var v := PackedVector2Array(); for i in 8: v.append(Vector2(x, y) + Vector2.from_angle(i * PI / 4 - PI / 2) * (r if i % 2 == 0 else r * 0.20))
	draw_colored_polygon(v, c)
func oval(x: float, y: float, rx: float, ry: float, c: Color) -> void:
	var v := PackedVector2Array(); for i in 40: v.append(Vector2(x + cos(i * TAU / 40.0) * rx, y + sin(i * TAU / 40.0) * ry))
	draw_colored_polygon(v, c)
func coin(x: float, y: float, r: float, sign_ := "$") -> void:
	dot(x + r * 0.10, y + r * 0.03, r, Color("7a4a16")); dot(x, y, r, GOLD_D); dot(x, y, r * 0.955, GOLD); ring(x, y, r * 0.80, GOLD_D, r * 0.06); ring(x, y, r * 0.90, GOLD_L, r * 0.075, PI * 0.95, PI * 1.62); dot(x, y, r * 0.755, Color("dfa53c"))
	word(sign_, x + r * 0.03, y + r * 0.05, r * (0.92 if sign_.length() == 1 else 0.70), Color("6f3f12"), sign_.length() > 1); word(sign_, x, y + r * 0.02, r * (0.92 if sign_.length() == 1 else 0.70), Color("8a5318"), sign_.length() > 1)
func pile(x: float, y: float, n: int, r := 6.0) -> void:
	for i in n: var q := x + (0.7 if i % 2 == 0 else -0.5) + sin(i * 2.1) * 0.5; rr(q - r, y - (i + 1) * 3.0, r * 2, 3.2, 1.2, GOLD_D); rr(q - r, y - (i + 1) * 3.0, r * 2, 2.2, 1.0, GOLD if i % 2 == 0 else GOLD.lightened(0.12)); box(q - r + 1.2, y - (i + 1) * 3.0 + 0.3, r * 0.6, 1.5, GOLD_L)
func note(w := 24.0, h := 12.0) -> void: box(-w / 2, -h / 2, w, h, Color("4c6240")); box(-w / 2 + 0.8, -h / 2 + 0.8, w - 1.6, h - 1.6, Color("b7c68e")); draw_rect(Rect2(-w / 2 + 2.2, -h / 2 + 2.2, w - 4.4, h - 4.4), Color("718a56"), false, 0.8); dot(0, 0, h * 0.24, Color("718a56"))
## A sack of money, 30 wide and 34 high.
func sack(x: float, y: float, q: float) -> void:
	put(x, y, 0.0, q); poly([-5, -30, -7.6, -34.5, -2.6, -33, 0.4, -35.4, 3.2, -33, 7.6, -34.2, 5, -30, 4.4, -26.4, 10.4, -21.6, 15, -13.4, 15.4, -6, 12.6, -0.6, 7, 0, -7, 0, -12.6, -0.6, -15.4, -6, -15, -13.4, -10.4, -21.6, -4.4, -26.4], Color("d4b987"))
	poly([4.4, -26.4, 10.4, -21.6, 15, -13.4, 15.4, -6, 12.6, -0.6, 7, 0, 3.4, 0, 9.6, -7, 8.4, -17], Color("ab8d5a")); poly([-4.4, -26.4, -10.4, -21.6, -14, -14.6, -14.4, -8, -11, -12.6, -7.8, -20.6, -2.4, -25.8], Color("efdcb4")); line(-5.4, -28, 5.4, -28, Color("70421f"), 3.2); path([4.6, -27.6, 8, -23.4, 7.4, -20.6], Color("70421f"), 1.4); word("$", 0, -11.4, 14, Color("54300f")); put()
## A revolver, 72 long and 36 high, pointing right.
func revolver(grip := Color("7a4527")) -> void:
	ring(-11, -0.5, 5.6, IRON.darkened(0.2), 1.7, 0.0, PI); path([-12, -1.5, -13.4, 2.8], IRON.darkened(0.2), 1.6)
	poly([-22, -11, -16.4, -1.4, -18.6, 2, -21, 9, -23.4, 17, -35, 15, -33.4, 6, -29.4, -3, -28, -9.6], grip); poly([-22, -11, -24.6, -4, -28.4, 5, -31, 15.6, -35, 15, -33.4, 6, -29.4, -3, -28, -9.6], grip.lightened(0.2)); poly([-23.4, 17, -23, 14.4, -34.6, 12.4, -35, 15], Color("c9973f")); dot(-24.4, 2.4, 1.2, Color("d8ae5c"))
	box(-1, -7.6, 25, 3.0, IRON.darkened(0.1)); poly([-2, -14, 35, -13.4, 35, -7.0, -2, -7.0], IRON); poly([-2, -14, 35, -13.4, 35, -11.4, -2, -11.6], STEEL); box(32.6, -13.8, 3.2, 7.2, IRON.lightened(0.1)); poly([30.6, -13.4, 32.4, -16.8, 34, -16.8, 34, -13.4], IRON)
	poly([-22, -12, -18, -16.4, -1, -16.2, -1, -3, -6, -1, -16.6, -1, -22, -5], IRON.lightened(0.06)); poly([-22, -12, -18, -16.4, -1, -16.2, -1, -14.6, -17.4, -14.6, -21, -11], SHINE.darkened(0.1)); rr(-15.4, -14.8, 13, 11.4, 1.6, IRON.darkened(0.35)); rr(-14.6, -14.2, 11.6, 10.2, 1.4, STEEL.darkened(0.12)); box(-14.2, -13.2, 11, 1.6, SHINE)
	for i in 3: rr(-12.8, -11.0 + i * 2.6 + (0.2 if i == 1 else 0.0), 7.6, 1.5, 0.7, IRON.darkened(0.3))
	poly([-21, -12, -26.6, -17, -25.4, -20, -21.6, -18.6, -17.6, -14.8], IRON.darkened(0.1)); poly([-26.6, -17, -25.4, -20, -21.6, -18.6, -23, -17], STEEL)


func _draw() -> void:
	match kind:
		"s13": _hotel()
		"s15": _hall()
		"s16": _derrick()
		"s17": _savings()
		"s18": _land()
		"s19": _railroad()
		"s0": _chest()
		"s1": _wagon()
		"s2": _cards()
		"s3": _still()
		"s4": _smelter()
		"s5": _corral()
		"s6": _press()
		"s7": _gunsmith()
		"s8": _saloon()
		"s9": _store()
		"s10": _telegraph()
		"s11": _ranch()
		"s12": _freight()
		"s14": _mine()
		"crowbar": _crowbar()
		"luck": _luck()
		"guns": _guns()
		"tools": _tools()
		"horses": pass
		"fresh": coin(16, -24, 23); coin(-15, -27, 25, "×2"); glint(-26, -43, 7)
		"first": _notice()
		"start": _bag()
		"quick": _watch()
		"night": _loot()
		"long": _click()
		"room": _board()
		"full": _crossed()
		"keep": _padlock()
		"wide": _street()
		"deep": _tall()
		"built": _moving()
		"second": _plans()
		_:
			coin(0, -31, 29); glint(-14, -48, 9)


# ---- businesses
## The front of a wooden house without its doors and windows.
func _shell(w: float, h: float, col: Color) -> void:
	var a := -w / 2; var b := w / 2; var trim := col.lightened(0.30); var dark := col.darkened(0.42)
	poly([b, -h * 0.72, b + 8, -h * 0.66, b + 8, 0, b, 0], dark); box(a, -h, w, h, col); var y := -h + 4.0
	while y < -1.0: line(a, y, b, y, col.darkened(0.15), 0.7); y += 4.0
	box(a, -h, w * 0.14, h, Color(1, 0.88, 0.68, 0.10)); box(b - w * 0.18, -h, w * 0.18, h, Color(0.12, 0.03, 0.05, 0.18))
	poly([a + w * 0.16, -h - 2.4, a + w * 0.26, -h - 8, b - w * 0.26, -h - 8, b - w * 0.16, -h - 2.4], col.lightened(0.10)); line(a + w * 0.25, -h - 8.2, b - w * 0.25, -h - 8.2, trim, 1.8); box(a - 2.4, -h - 3, w + 4.8, 4, trim); box(a - 1, -h + 1, w + 2, 1.1, dark)
func _sign(s: String, x: float, y: float, w: float, h: float, size_: float, ink := Color("4a1f16"), paper := PAPER) -> void: box(x - w / 2 - 1, y - 1, w + 2, h + 2, Color("2d1a14")); box(x - w / 2, y, w, h, paper); box(x - w / 2, y, w, 1.0, paper.lightened(0.4)); word(s, x, y + h / 2, size_, ink)
func _pane(x: float, y: float, w: float, h: float, trim: Color, c := Pal.EMBER) -> void: box(x - 1.8, y - 1.8, w + 3.6, h + 3.6, trim); window(x, y, w, h, c)
func _porch(w: float, y: float, col: Color, trim: Color, posts: Array) -> void:
	poly([-w / 2 - 4, y, -w / 2, y - 6, w / 2, y - 6, w / 2 + 4, y], col); poly([-w / 2 - 4, y, -w / 2, y - 6, -w * 0.2, y - 6, -w * 0.21, y], col.lightened(0.13)); box(-w / 2 - 4, y - 0.4, w + 8, 1.9, trim)
	for x: float in posts: box(x - 1.1, y + 1.4, 2.2, -y - 1.4, trim.darkened(0.08)); box(x - 1.1, y + 1.4, 0.8, -y - 1.4, trim.lightened(0.35))
	box(-w / 2 - 5, -2.2, w + 10, 2.4, Color("a87a50")); box(-w / 2 - 5, -2.2, w + 10, 0.8, Color("d0a070"))
## Batwing doors with light behind them.
func _wings(x: float, w: float, h: float) -> void: box(x - w / 2 - 1.4, -h - 1.4, w + 2.8, h + 1.4, Color("3a2115")); box(x - w / 2, -h, w, h, Color("ffbe62")); poly([x - w / 2, -h * 0.80, x - 0.5, -h * 0.90, x - 0.5, -h * 0.24, x - w / 2, -h * 0.18], Color("8a4a2c")); poly([x + 0.5, -h * 0.90, x + w / 2, -h * 0.80, x + w / 2, -h * 0.18, x + 0.5, -h * 0.24], Color("7a3f26")); for i in 3: line(x - w / 2 + 1.4, -h * (0.36 + 0.14 * i), x - 1.6, -h * (0.37 + 0.15 * i), Color("4a2415"), 0.9); line(x + 1.6, -h * (0.37 + 0.15 * i), x + w / 2 - 1.4, -h * (0.36 + 0.14 * i), Color("4a2415"), 0.9)
func _spoked(x: float, r: float, n := 10) -> void:
	dot(x, -r, r, Color("2a1a12")); ring(x, -r, r - 1.5, Color("c99a5e"), 2.6); ring(x, -r, r - 0.9, Color("ecc88e"), 0.9, PI * 0.9, PI * 1.6)
	for i in n: var d := Vector2.from_angle(i * TAU / n + 0.15); line(x + d.x * 2, -r + d.y * 2, x + d.x * (r - 2.4), -r + d.y * (r - 2.4), Color("b98a5c"), 1.7)
	dot(x, -r, r * 0.24, Color("e4bd6c")); dot(x, -r, r * 0.11, Color("5b321d"))
## A bar of steel along x: flat at the tip (0), a hook at the far end.
func _prybar(l: float, w := 5.2) -> void:
	var o := Vector2(l - 9, -7.4); var v := PackedVector2Array([Vector2(13, 0)]); for i in 17: v.append(o + Vector2.from_angle(PI / 2 - i * PI * 0.90 / 16.0) * 7.4)
	for q: Array in [[0.9, Color("1a171c")], [0.0, Color("566f84")]]:
		var g: float = q[0]; var c: Color = q[1]; draw_polyline(v, c, w + g * 2.0); var e := v[v.size() - 1]; var h := w / 2.0 + g
		poly([-3.6 - g, 3.2 + g * 0.4, 2, 1.4 - g, 13.2, -h, 13.2, h, 3, 4.0 + g], c); poly([e.x + 0.6, e.y - h, e.x + 0.4, e.y + h, e.x - 5.0, e.y + h + 1.6, e.x - 9.6 - g, e.y + 5.4 + g * 1.4, e.x - 6.4 - g * 0.6, e.y - h + 2.0], c)
	line(2, 2.0, 13, -w * 0.24, Color("c3dcea"), w * 0.26); line(13, -w * 0.24, l - 9, -w * 0.24, Color("c3dcea"), w * 0.26); draw_arc(o, 7.4 - w * 0.24, PI / 2, -PI * 0.42, 24, Color("c3dcea"), w * 0.26)
func _box_front(w: Color) -> void:        # the lower half of a strongbox, 56 wide
	box(-34, -28, 56, 28, w); box(-34, -28, 56, 3, w.lightened(0.2)); for i in 3: line(-34, -7.0 * (i + 1), 22, -7.0 * (i + 1), w.darkened(0.28), 0.9)
	for x: float in [-29, 11]: box(x, -28, 6.4, 28, IRON); box(x, -28, 1.7, 28, STEEL); dot(x + 3.6, -23, 1.1, SHINE); dot(x + 3.6, -5, 1.1, SHINE)
	box(-35, -1.6, 58, 1.6, w.darkened(0.5))
func _lock() -> void: rr(-13, -25, 14, 15, 2.0, GOLD_D); rr(-13, -25, 13, 14, 2.0, GOLD); rr(-12, -24.4, 11, 2.2, 1.0, GOLD_L); dot(-6.4, -18.6, 2.3, DARK); poly([-7.6, -18, -5.2, -18, -4.4, -12.6, -8.4, -12.6], DARK)
func _lid(w: Color) -> void:
	poly([0, 0, 1.6, -9.6, 6, -14, 50, -14, 54.4, -9.6, 56, 0], w.lightened(0.12)); poly([1.6, -9.6, 6, -14, 50, -14, 54.4, -9.6], w.lightened(0.32)); box(0, -3, 56, 3, w.darkened(0.15))
	for x: float in [5, 45]: poly([x, 0, x, -9.6, x + 1.4, -14, x + 5.4, -14, x + 6.4, -9.6, x + 6.4, 0], IRON); poly([x, 0, x, -9.6, x + 1.4, -14, x + 3, -14, x + 1.7, -9.6, x + 1.7, 0], STEEL)


## The strongbox of the first click, and the bar that opens it.
func _chest() -> void:
	var w := Color("b87843"); put(-6); _box_front(w); put(-40, -28); _lid(w); put(-6); _lock(); put(); crate(17, 0, 20, 17, Color("a87a50")); put(27, -17, 0.0, 0.46); _box_front(Color("8f5a34")); put(27 - 34 * 0.46, -17 - 28 * 0.46, 0.0, 0.46); _lid(Color("8f5a34")); put(27, -17, 0.0, 0.46); _lock(); put(); for i in 5: dot(-40 + i * 5.6, -2.2, 3.0, GOLD if i % 2 == 0 else GOLD_L)


func _wagon() -> void:
	var top := PackedVector2Array([Vector2(-37, -25)]); for i in 21: var a := PI + i * PI / 20.0; top.append(Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.62) * 37.0, -27 - pow(absf(sin(a)), 0.72) * 32.0))
	top.append(Vector2(37, -25)); draw_colored_polygon(top, Color("ecdab6")); var c := Color("c2a77c")
	poly([37, -25, 36.4, -35, 34.6, -43, 29, -52.0, 22, -56.0, 25, -46, 26, -25], c); poly([-37, -25, -36.4, -35, -34.6, -43, -29, -52.0, -22, -56.0, -28, -42, -29, -25], Color("fff3d6"))
	for x: float in [-18, -3, 12]: path([x, -25, x * 1.06, -42, x * 0.98, -58.6], c, 1.5)
	poly([30, -26, 31, -38, 34, -45, 36.4, -38, 36.6, -26], Color("5a3a28"))
	poly([-41, -29, 41, -29, 36, -13, -36, -13], Color("8d5836")); poly([-41, -29, 41, -29, 40, -25.6, -40, -25.6], Color("c28a58")); line(-38, -20.4, 38, -20.4, Color("5b321d"), 1.1); path([36, -14, 52, -6], Color("a8744a"), 3.0)
	put(8, -10, 0.0, 1.0); barrel(0, 0, 0.95, Color("9b6640")); put(); _spoked(-22, 14.4, 12); _spoked(25, 11.4)


## A card table under canvas.
func _cards() -> void:
	for x: float in [-41, 38]: box(x, -56, 3.4, 56, Color("7a5439")); box(x, -56, 1.2, 56, Color("b98a5c"))
	poly([-46, -52, -30, -68, 30, -68, 46, -52], Color("d9c096")); poly([-46, -52, -30, -68, -6, -68, -10, -52], Color("f1e2c0"))
	for i in 9: var x := -46.0 + i * 10.22; var red := i % 2 == 0; var c := Color("b04a33") if red else Color("f1e2c0"); poly([x, -52, x + 10.22, -52, x + 10.22, -47.6, x + 5.1, -43.6, x, -47.6], c); if red: poly([x, -52, x + 10.22, -52, lerpf(-30, 30, (i + 1) / 9.0), -68, lerpf(-30, 30, i / 9.0), -68], c)
	line(0, -48, 0, -41, DARK, 1.2); rr(-3.4, -41, 6.8, 7.6, 1.4, Color("5b4326")); rr(-2.2, -39.8, 4.4, 5.4, 1.0, Color("fff0bd"))
	poly([-7, 0, -4, -14, 4, -14, 7, 0], Color("5b321d")); oval(0, -14.5, 33, 7.8, Color("3f2316")); oval(0, -17.6, 33, 7.8, Color("9b6640")); oval(0, -18.4, 30.4, 6.6, Color("3f7a55")); oval(-4, -19.4, 22, 4.2, Color("4f9068"))
	for i in 3:
		put(-1 + (i - 1) * 9.4, -21.4 + absf(i - 1) * 1.4, (i - 1) * 0.24); rr(-7, -13, 14, 19, 1.6, Color("6b4a2c")); rr(-6.4, -12.4, 12.8, 17.8, 1.4, Color("fbf1da")); var red := i == 1
		if red: poly([0, -8.6, 4, -3, 0, 2.6, -4, -3], Color("c0392b"))
		else: Kit.emblem(self, "spade", Vector2(0, -3.2), 0.36, Color("241a1c"))
	put(); for q: Array in [[-23.0, 5, Color("c2553a")], [23.0, 4, Color("e4bd6c")]]: for i in q[1]: rr(q[0] - 5, -19.6 - i * 2.4, 10, 2.8, 1.3, (q[2] as Color).darkened(0.4)); rr(q[0] - 5, -19.8 - i * 2.4, 10, 2.0, 1.0, q[2] if i % 2 == 0 else Color("f6ead0"))
	barrel(-31, 1, 1.0); barrel(31, 1, 1.0)


func _still() -> void:
	var cu := Color("c4713f"); box(-32, -12, 34, 12, Color("6b4c40")); box(-32, -12, 34, 1.8, Color("9a7462")); for i in 3: line(-24 + i * 10, -12, -24 + i * 10, 0, Color("3f2a24"), 0.9)
	poly([-25, 0, -25, -7, -21, -10.4, -9, -10.4, -5, -7, -5, 0], Color("1b0f0c"))
	var bulb := PackedVector2Array(); for i in 25: var a := PI * 0.86 + i * PI * 1.28 / 24.0; bulb.append(Vector2(-15 + cos(a) * 19, -26 + sin(a) * 15.6))
	bulb.append(Vector2(-3, -12)); bulb.append(Vector2(-27, -12)); draw_colored_polygon(bulb, cu); poly([-31, -21, -32.6, -28, -30, -35, -24, -40, -20, -41, -25, -33, -26, -24, -24, -13, -27, -13], Color("f0a870")); poly([-3, -12, 1, -18, 3.6, -26, 1, -34, -4, -39, -2, -30, -4, -20, -8, -12], cu.darkened(0.28))
	box(-32.4, -25, 35, 2.0, cu.darkened(0.35)); for i in 6: dot(-29 + i * 5.6, -24, 0.8, Color("ffd2a0"))
	poly([-22, -40, -18, -50, -12, -50, -8, -40], cu.darkened(0.1)); poly([-22, -40, -18, -50, -16, -50, -18, -40], Color("f0a870")); var pipe: Array = [-15, -50, -13, -57, -7, -60.6, 0, -60, 16, -54.6, 20, -50, 20.6, -40]; path(pipe, Color("6b3418"), 5.6); path(pipe, Color("dd8a50"), 4.0); path([-14, -55, -7.6, -61, 0, -60.8, 14, -55.8], Color("ffc890"), 1.2)
	put(20, 0, 0.0, 2.3); barrel(0, 0, 1.0, Color("93613c")); put()
	for i in 4: rr(10, -41.4 + i * 3.6, 21, 3.6, 1.8, Color("6b3418")); rr(10.4, -41.2 + i * 3.6, 20.2, 2.4, 1.2, Color("e2935a"))
	path([31, -9, 37, -8, 37, -5], Color("dd8a50"), 2.2)
	for q: Array in [[40.0, 1.15], [-39.0, 1.0]]: put(q[0], 0, 0.0, q[1]); poly([-5.6, 0, -6.2, -8, -4, -11.4, -1.8, -13, -1.8, -16, 1.8, -16, 1.8, -13, 4, -11.4, 6.2, -8, 5.6, 0], Color("dcc7a4")); poly([-6.2, -8, -4, -11.4, -1.8, -13, -1.8, -16, 1.8, -16, 1.8, -13, 4, -11.4, 6.2, -8], Color("8a5a3c")); box(-2, -18, 4, 2.6, Color("c79a62")); word("X" if q[0] < 0 else "XX", 0, -4, 5.0, Color("5b321d")); put()


func _ingot(x: float, y: float, w: float, c: Color) -> void: poly([x, y, x + w * 0.14, y - w * 0.40, x + w * 0.86, y - w * 0.40, x + w, y], c); poly([x + w * 0.14, y - w * 0.40, x + w * 0.86, y - w * 0.40, x + w * 0.80, y - w * 0.27, x + w * 0.20, y - w * 0.27], c.lightened(0.5)); poly([x + w * 0.86, y - w * 0.40, x + w, y, x + w * 0.88, y, x + w * 0.78, y - w * 0.30], c.darkened(0.25))
func _smelter() -> void:
	masonry(4, 0, 19, 14, 66, 7.0, Color("ab6850")); box(-5, -69, 18, 4, Color("6b4036")); box(-5, -69, 18, 1.3, Color("b98468")); masonry(-13, 0, 56, 50, 34, 9.0, Color("9a6350"))
	poly([-43, -33, -35, -45, 9, -45, 17, -33], Color("5f3830")); poly([-43, -33, -35, -45, -20, -45, -26, -33], Color("7d4b40")); line(-35, -45, 9, -45, Color("b07a66"), 1.8); box(-43, -33.6, 60, 2.2, Color("40241e"))
	poly([-31, 0, -31, -15, -26, -23, -18, -26.4, -10, -26.4, -2, -23, 3, -15, 3, 0], Color("6b4438")); poly([-27, 0, -27, -14, -23, -20, -17, -22.6, -11, -22.6, -5, -20, -1, -14, -1, 0], Color("2a0f08")); poly([-25, 0, -25, -8, -20, -13, -8, -13, -3, -8, -3, 0], Color("e0592a")); poly([-22, 0, -22, -5, -18, -9, -10, -9, -6, -5, -6, 0], Color("ffb347"))
	for i in 3: _ingot(15 + i * 11.4, 0, 12, GOLD if i != 1 else Color("c9ccd6"))
	for i in 2: _ingot(20.7 + i * 11.4, -4.8, 12, Color("c9ccd6") if i == 0 else GOLD)
	_ingot(26.4, -9.6, 12, GOLD)


func _corral() -> void:
	horse(-22, -5, 1.36, Color("54382f"), 1, false); horse(14, -1, 1.42, Color("bd7843"), 1, false)
	var L := Color("a87c54")
	for y: float in [-18.0, -8.6]: line(-46, y, 48, y + 1, Color("3f2618"), 4.6); line(-46, y, 48, y + 1, L, 3.2); line(-46, y - 1.1, 48, y - 0.1, L.lightened(0.35), 0.9)
	for x: float in [-44, -14.6, 14.6, 44]: box(x - 2.5, -23.6, 5, 23.6, Color("3f2618")); box(x - 1.8, -23, 3.6, 23, L); box(x - 1.8, -23, 1.2, 23, L.lightened(0.35))
	poly([19, 0, 22, -8, 38, -8, 41, 0], Color("d8b060")); poly([22, -8, 38, -8, 38.6, -6, 21.4, -6], Color("f3d58c")); line(20.6, -4, 39.4, -4, Color("8a6b45"), 1.2)


## A printing press; the new notes dry on a line.
func _press() -> void:
	for x: float in [-45, 41]: box(x, -60, 4, 60, Color("6b4a33")); box(x, -60, 1.4, 60, Color("a87c54"))
	line(-43, -57, 43, -57, CLOTH, 1.2)
	for i in 4: put(-31 + i * 20.6, -50, [0.03, -0.03, 0.02, -0.02][i]); box(-9, -6.6, 18, 13.2, Color("4c6240")); box(-8.2, -5.8, 16.4, 11.6, Color("c4d19c")); draw_rect(Rect2(-6.8, -4.4, 13.6, 8.8), Color("7e9862"), false, 0.9); word("$", 0, 0, 6.4, Color("4c6240")); box(-6.4, -8.4, 1.8, 3.4, Pal.WOOD_L); box(4.6, -8.4, 1.8, 3.4, Pal.WOOD_L)
	put(); var ir := Color("453d44")
	for x: float in [-21, 14]: box(x, -40, 7, 34, ir); box(x, -40, 2.2, 34, STEEL)
	box(-25, -42, 50, 6.4, ir); box(-25, -42, 50, 2.0, STEEL); box(-3, -36, 6, 13, STEEL.darkened(0.2)); for i in 4: line(-3, -34 + i * 3, 3, -35.4 + i * 3, ir, 1.0)
	path([0, -29, 28, -35], SHINE, 2.8); dot(30, -35.4, 3.6, RED); dot(29, -36.4, 1.2, Color("ffb79e")); box(-13, -24, 26, 5.4, ir.lightened(0.12)); box(-13, -24, 26, 1.7, STEEL)
	box(-28, -10, 56, 6.4, Color("8a5a38")); box(-28, -10, 56, 2.0, Color("c28a58")); for x: float in [-25, 20]: box(x, -4, 5, 4, Color("5b321d"))
	box(-11, -14, 22, 4, Color("f1e9c4")); box(-11, -14, 22, 1.2, Color.WHITE)
	for i in 4: box(28.6, -4.6 - i * 4.2, 17, 4.0, Color("8ea56c").lightened(0.10 * (i % 2))); box(28.6, -4.6 - i * 4.2, 17, 1.2, Color("d3dfae")); box(34.6, -4.6 - i * 4.2, 4.6, 4.0, Color("f2e6c4"))


func _gunsmith() -> void:
	var c := Color("8f6552"); var trim := Color("e0c7a2"); _shell(86, 54, c); box(-37, -52, 74, 17.6, Color("2d1a14")); box(-36, -51, 72, 15.6, PAPER); box(-36, -51, 72, 1.2, PAPER.lightened(0.5)); put(-18.6, -42.6, 0.0, 0.42); revolver(); put(); word("GUNS", 15.6, -43, 8.2, Color("4a1f16"))
	_porch(86, -25, Color("8a4a36"), trim, [-45, -14, 14, 45])
	for x: float in [-38, 19.0]: _pane(x, -20, 19, 13, trim, Color("ffcf86"))
	for i in 4: line(-34.6 + i * 4.6, -8, -34.6 + i * 4.6, -18, Color("3a2115"), 1.4); line(-34.6 + i * 4.6, -8, -34.6 + i * 4.6, -11, Color("8a5230"), 2.2)
	put(28.6, -11.6, 0.0, 0.22); revolver(); put(); box(-8.4, -20, 16.8, 20, Color("2b170f")); box(-7, -18.6, 14, 18.6, Color("7a4c2e")); window(-4.6, -16.6, 9.2, 7.4); dot(4.6, -6.4, 1.0, GOLD)


func _saloon() -> void:
	var c := Color("b25c3c"); var trim := Color("f0d2a4"); _shell(82, 56, c); _sign("SALOON", 0, -54, 68, 12.4, 8.8, Color("7a1f16"), Color("f6dca8"))
	for x: float in [-35, -8, 19]: _pane(x, -37.6, 16, 6.6, trim)
	_porch(82, -23.6, Color("7a3a2c"), trim, [-43, -14, 14, 43]); _wings(0, 20, 20.6)
	for x: float in [-36, 19.6]: _pane(x, -18.6, 16, 11.6, trim)
	# a mug on a post
	box(45.4, -46, 3.2, 46, Color("5b321d")); box(45.4, -46, 1.2, 46, Color("a87c54")); box(42, -46, 16, 2.4, Color("5b321d")); put(52, -30); for x: float in [-4, 4]: line(x, -14, x, -9, IRON, 1.0)
	ring(8, -1, 4.6, Color("6b3f14"), 4.2); ring(8, -1, 4.6, Color("f0d9a0"), 2.2); rr(-8.6, -9, 16, 18, 2.2, Color("6b3f14")); rr(-7.6, -8, 14, 16, 1.6, Color("eda636")); box(-5.4, -5, 2.4, 11, Color("ffd98a")); box(0.4, -5, 2.4, 11, Color("ffd98a")); for q: Array in [[-5.6, -9.6, 3.6], [-0.6, -11, 4.2], [4.6, -9.6, 3.4]]: dot(q[0], q[1], q[2], Color("fff6e0"))
	rr(-8.6, -10, 16, 4.4, 2.0, Color("fff6e0")); put(); put(-45, 0, 0.0, 1.4); barrel(0, 0, 1.0); put()


func _store() -> void:
	var c := Color("8f9058"); var trim := Color("f0e2ba"); _shell(86, 54, c); _sign("GENERAL STORE", 0, -52, 78, 11.0, 5.9)
	for x: float in [-37, 14.6]: box(x - 1.6, -31, 25.6, 24, trim); box(x, -29.4, 22.4, 20.8, Color("ffc56a")); box(x, -18.6, 22.4, 1.5, Color("7a5439")); box(x, -9.6, 22.4, 1.2, Color("7a5439"))
	for i in 4: var x := -35.4 + i * 5.4; rr(x, -17, 4, 7.4, 1.0, [Color("5f8078"), Color("b04a33"), Color("c9a14e"), Color("6b7f4a")][i]); box(x + 0.6, -18, 2.8, 1.4, Color("5b321d"))
	for i in 3: poly([16.4 + i * 7, -9.6, 16 + i * 7, -14, 18 + i * 7, -17, 20.6 + i * 7, -17, 22.4 + i * 7, -14, 22 + i * 7, -9.6], Color("e6d3ae").darkened(0.10 * (i % 2)))
	box(-8.6, -22, 17.2, 22, Color("2b170f")); box(-7, -20.6, 14, 20.6, Color("7a4c2e")); window(-4.8, -18.4, 9.6, 8.4); dot(4.8, -7.4, 1.0, GOLD); box(-48, -2.2, 96, 2.4, Color("a87a50")); box(-48, -2.2, 96, 0.8, Color("d0a070"))
	for i in 12: var a := -43.0 + i * 7.17; var d := -48.0 + i * 8.0; poly([a, -36, a + 7.17, -36, d + 8, -26, d + 8, -23.6, d + 4, -21.4, d, -23.6, d, -26], Color("b04a33") if i % 2 == 0 else Color("f6ead0"))
	put(-47, 0, 0.0, 1.35); barrel(0, 0, 1.0); for q: Array in [[-3, -12.6], [1.4, -12.8], [3.6, -12.2], [-0.8, -14.4]]: dot(q[0], q[1], 2.1, Color("c0392b"))
	put(); crate(37, 0, 17, 14, Color("a87a50")); for i in 4: dot(40.4 + i * 3.6, -14.6, 2.3, Color("d9a441") if i % 2 == 0 else Color("c98a2e"))


func _telegraph() -> void:
	var c := Color("6f8a7c"); var trim := Color("e6dcb8"); put(-3)
	_shell(64, 46, c); _sign("TELEGRAPH", 0, -44, 58, 11, 6.0); _porch(64, -23, Color("7a4634"), trim, [-34, -10.6, 10.6, 34])
	for x: float in [-27, 14.0]: _pane(x, -18.6, 13, 12, trim)
	box(-7, -19, 14, 19, Color("2b170f")); box(-5.6, -17.6, 11.2, 17.6, Color("7a4c2e")); window(-3.6, -15.6, 7.2, 7); put()
	for q: Array in [[-44.0, 66.0], [45.0, 72.0]]:
		var x: float = q[0]; var h: float = q[1]; box(x - 1.9, -h, 3.8, h, Color("5b321d")); box(x - 1.9, -h, 1.4, h, Color("a87c54"))
		for j in 2: var y := -h + 5 + j * 8.6; box(x - 11, y, 22, 2.8, Color("7a5439")); box(x - 11, y, 22, 1.0, Color("c28a58")); for u: float in [-9, 9]: rr(x + u - 1.9, y - 4.6, 3.8, 4.8, 1.6, Color("9fd8d0")); box(x + u - 1.0, y - 4.0, 1.0, 3.0, Color("e8fffa"))
	for j in 2:
		for u: float in [-9, 9]: var v := PackedVector2Array(); for i in 17: var t_ := i / 16.0; v.append(Vector2(lerpf(-44 + u, 45 + u, t_), lerpf(-66 + 1.4 + j * 8.6, -72 + 1.4 + j * 8.6, t_) + 6.4 * sin(t_ * PI) * (0.4 if j == 1 else 1.0))); if i == 16: draw_polyline(v, Color("241519"), 0.9)


func _cow(x: float, y: float, q: float, col: Color) -> void:
	put(x, y, 0.0, q); var d := col.darkened(0.35); for u: float in [-9.4, 9.4]: box(u - 1.4, -9, 3, 9, d)
	poly([-13, -18, -6, -19.6, 8, -19, 14, -18.4, 15.6, -14, 14.6, -8, 6, -6.4, -8, -6.4, -13, -9], col); poly([-13, -18, -6, -19.6, 8, -19, 14, -18.4, 13, -16.6, -12, -16], col.lightened(0.2)); for u: float in [-11.4, 11.0]: box(u - 1.6, -10, 3.4, 10, col); box(u - 1.6, -1.8, 3.4, 1.8, DARK)
	path([14.8, -17, 17.6, -12, 17, -6], d, 1.4); dot(17, -5, 1.5, DARK); poly([-1, -19.2, 6, -19.1, 7, -14, 3, -11.6, -1.6, -13.6], Color("f0e2ca")); rr(4.4, -7.4, 5, 3.2, 1.5, Color("e8a493"))
	poly([-10, -19, -14, -23, -20, -22.6, -24.6, -16, -24.4, -12.6, -20.6, -11.8, -15, -13, -9, -11], col); poly([-19.6, -22.6, -16.6, -22.6, -20, -12, -24.4, -12.6, -24.6, -16], Color("f0e2ca")); rr(-25.4, -15.6, 4.4, 4.2, 1.7, Color("d99b88")); dot(-18.6, -18.6, 0.9, DARK); path([-20, -22.6, -23.4, -24, -24.6, -28], Color("fbf1da"), 1.9); path([-14.6, -23, -11.6, -25, -11.4, -28.6], Color("fbf1da"), 1.9); poly([-14.4, -22.4, -9.6, -22.6, -11.6, -19.8], d); put()
func _ranch() -> void:
	# the wind pump
	for s: float in [-1, 1]: line(38 + s * 9, 0, 38 + s * 2, -56, Color("7a5439") if s > 0 else Color("b98a5c"), 2.8)
	for i in 3: var y := -14.0 - i * 14; var a := 9.0 + 7.0 * y / 56.0; line(38 - a, y, 38 + a, y, Color("7a5439"), 1.8); line(38 - a, y, 38 + a - 1.6, y - 14, Color("5b321d"), 1.2)
	poly([38, -59.4, 51, -63, 51, -54, 38, -57.4], RED); for i in 12: var d := Vector2.from_angle(i * TAU / 12); var e := Vector2.from_angle(i * TAU / 12 + 0.36); draw_colored_polygon(PackedVector2Array([Vector2(38, -58.4) + d * 4, Vector2(38, -58.4) + d * 13.6, Vector2(38, -58.4) + e * 13.6, Vector2(38, -58.4) + e * 4]), Color("f0e2ca").darkened(0.16 * (i % 2)))
	ring(38, -58.4, 8.6, Color("8a7a68"), 1.2); dot(38, -58.4, 3.4, IRON)
	var c := Color("a8432f"); poly([-28, 0, -28, -36, -19, -54, 0, -64, 19, -54, 28, -36, 28, 0], c); for i in 10: line(-22.4 + i * 5.6, -46, -22.4 + i * 5.6, 0, c.darkened(0.18), 0.9)
	poly([-28, 0, -28, -36, -24, -44, -21, -44, -21, 0], c.lightened(0.12)); poly([18, 0, 18, -54, 28, -36, 28, 0], Color(0.1, 0.02, 0.04, 0.18)); poly([-32.4, -34, -21, -57, 0, -68.6, 21, -57, 32.4, -34, 27.6, -33, 18, -52.6, 0, -62.6, -18, -52.6, -27.6, -33], Color("f0e2c2"))
	box(-7, -52, 14, 11, Color("f0e2c2")); box(-5.4, -50.4, 10.8, 9.4, Color("2a1512")); box(-5.4, -44, 10.8, 3, Color("e3b85e")); box(-15, -28, 30, 28, Color("f0e2c2")); box(-13, -26, 26, 26, Color("6b2a1c")); line(-13, 0, 13, -26, Color("f0e2c2"), 2.2); line(-13, -26, 13, 0, Color("f0e2c2"), 2.2); line(0, -26, 0, 0, Color("f0e2c2"), 1.4)
	_cow(-30, 0, 1.06, Color("7d4226"))


func _freight() -> void:
	var c := Color("a37a52"); var trim := Color("ead0a0"); _shell(74, 58, c); _sign("FREIGHT", 0, -56, 62, 12.4, 8.6)
	box(-24, -36, 48, 36, trim.darkened(0.12)); box(-22, -34, 44, 34, Color("2b170f")); box(-22, -34, 44, 34, Color(1.0, 0.65, 0.3, 0.22)); poly([-22, -34, -10, -34, -10, 0, -22, 0], Color("7a5439")); poly([10, -34, 22, -34, 22, 0, 10, 0], Color("6b4831"))
	for x: float in [-22, 10]: line(x + 1, -1, x + 11, -33, Color("b08a60"), 1.8); line(x + 1, -33, x + 11, -1, Color("b08a60"), 1.8)
	line(0, -34, 0, -27, DARK, 1.4); ring(0, -24.4, 2.6, SHINE, 1.6, -PI / 2, PI * 0.85); crate(-8, 0, 16, 13, Color("c08e5c")); crate(-6, -13, 12, 8, Color("a87a50"))
	crate(-54, 0, 21, 17, Color("b08254")); crate(-51, -17, 16, 13, Color("c99a66")); put(-31, 0, 0.0, 1.3); barrel(0, 0, 1.0); put()
	# a loaded hand cart
	crate(26, -8, 18, 15, Color("c08e5c")); crate(44, -8, 13, 11, Color("a87a50")); crate(29, -23, 13, 10, Color("b08254")); box(24, -9, 36, 3.0, Color("7a4c2e")); box(24, -9, 36, 1.0, Color("c28a58")); for x: float in [31, 52]: _spoked(x, 5.6, 6)


func _mine() -> void:
	var r_ := Color("8f5a4c"); poly([-52, 0, -49, -20, -40, -30, -36, -46, -24, -54, -16, -68, -2, -72, 10, -64, 22, -62, 31, -46, 42, -36, 45, -20, 53, 0], r_); poly([-52, 0, -49, -20, -40, -30, -36, -46, -24, -54, -16, -68, -2, -72, -9, -56, -20, -46, -24, -30, -35, -20, -34, 0], r_.lightened(0.20)); poly([22, -62, 31, -46, 42, -36, 45, -20, 53, 0, 30, 0, 32, -22, 22, -38, 16, -52], r_.darkened(0.26)); poly([-2, -72, 10, -64, 4, -54, -9, -56], r_.lightened(0.32))
	for q: Array in [[-6, -50, 7, -46], [12, -44, 20, -48], [-31, -38, -25, -42], [36, -12, 44, -14], [-44, -12, -38, -16]]: line(q[0], q[1], q[2], q[3], r_.darkened(0.38), 1.4)
	for q: Array in [[-33, -26], [27, -30], [2, -58]]: poly([q[0] - 3, q[1], q[0], q[1] - 3.4, q[0] + 3.4, q[1] - 0.6, q[0] + 0.6, q[1] + 2.6], Color("dfe6f2")); poly([q[0] - 3, q[1], q[0], q[1] - 3.4, q[0] + 0.6, q[1] + 2.6], Color.WHITE)
	var w := Color("a8744a"); box(-22, -36, 40, 36, Color("120809")); poly([-22, -36, -14, -30, -14, 0, -22, 0], Color("3a2018")); box(-28, -42, 52, 7.4, Color("4a2817")); box(-27.4, -41.4, 50.8, 5.8, w); box(-27.4, -41.4, 50.8, 2, w.lightened(0.35)); for x: float in [-26, 15]: box(x - 0.6, -36, 8.2, 36, Color("4a2817")); box(x, -36, 7, 36, w.darkened(0.08)); box(x, -36, 2.2, 36, w.lightened(0.28))
	line(-12, -35, -12, -30, DARK, 1.0); rr(-15, -30, 6, 7, 1.2, Color("5b4326")); rr(-13.8, -29, 3.6, 5, 0.8, Color("fff0bd")); box(-16, -1.4, 66, 1.8, STEEL)
	# the cart
	for q: Array in [[4, -20, 6], [12, -23.4, 7], [21, -23, 7.4], [30, -20.6, 6.2]]: var x: float = q[0]; var y: float = q[1]; var s: float = q[2]; poly([x - s, y + s * 0.6, x - s * 0.7, y - s * 0.5, x, y - s, x + s * 0.8, y - s * 0.5, x + s, y + s * 0.6], Color("b4bccc")); poly([x - s, y + s * 0.6, x - s * 0.7, y - s * 0.5, x, y - s, x - s * 0.1, y + s * 0.2], Color("f4f8ff"))
	poly([-4, -19, 38, -19, 33, -5, 1, -5], Color("3a3338")); poly([-4, -19, 38, -19, 37, -15.6, -3, -15.6], STEEL); poly([-4, -19, 3, -19, 6, -5, 1, -5], Color("6a6068")); for x: float in [8, 17, 26]: line(x, -15, x + 0.6, -5.4, Color("5c5259"), 1.4)
	for x: float in [7, 27]: dot(x, -4.6, 4.6, DARK); ring(x, -4.6, 3.6, STEEL, 1.4); dot(x, -4.6, 1.2, STEEL)
	glint(12, -29, 5.4); glint(28, -26, 3.6)
	put(-38, 0, 0.30); box(-1.6, -30, 3.2, 30, Color("4a2817")); box(-1.0, -30, 2.0, 30, Color("c28a58")); poly([-14, -25, -8, -30.6, 0, -33, 8, -30.6, 14, -25, 7, -27.6, 0, -28.6, -7, -27.6], SHINE.darkened(0.1)); put()





func _hotel() -> void:
	var c := Color("b38a5e"); var trim := Color("e6d3ae"); _shell(86, 66, c)
	box(-35, -64.4, 70, 11.4, Color("2d1a14")); box(-34, -63.4, 68, 9.4, PAPER); word("HOTEL", 0, -58.6, 7.4, Color("4a1f16"))
	for x: float in [-35.4, -18.6, 9.6, 26.4]: box(x - 1.8, -49.4, 12.6, 15.4, trim); window(x, -47.6, 9, 11.8); box(x - 2.4, -50.8, 13.8, 1.8, trim)
	box(-6, -48.6, 12, 18, trim); window(-4.4, -47, 8.8, 16)
	box(-46, -31, 92, 3, trim.darkened(0.06)); box(-46, -28.2, 92, 1.4, c.darkened(0.45)); box(-46, -38.6, 92, 1.4, trim)
	for i in 24: box(-45.6 + i * 3.94, -38.6, 1.1, 8, trim.darkened(0.04))
	for x: float in [-45, -17, 15, 43]: box(x - 0.2, -28, 2.4, 28, trim); box(x - 0.2, -28, 0.9, 28, trim.lightened(0.4))
	for x: float in [-36, 23]: box(x - 1.4, -21.4, 15.8, 15.6, trim.darkened(0.12)); window(x, -20, 13, 12.6)
	box(-9, -21, 18, 21, Color("20120e")); poly([-8, -20, -0.5, -20, -0.5, 0, -8, 0], Color("7a3f2a")); poly([0.5, -20, 8, -20, 8, 0, 0.5, 0], Color("6a3524")); window(-6.4, -18, 4.4, 7); window(2.0, -18, 4.4, 7); box(-47, -2.2, 94, 2.4, Color("a87a50")); box(-47, -2.2, 94, 0.8, Color("d0a070"))


func _hall() -> void:
	var c := Color("9a3f38"); var g := Color("e9bf66"); _shell(88, 60, c); poly([-30, -61, -22, -76, 22, -76, 30, -61], c.lightened(0.05)); poly([-30, -61, -22, -76, 22, -76, 30, -61, 27, -61, 20, -73.6, -20, -73.6, -27, -61], g)
	draw_colored_polygon(Kit.star(Vector2(0, -67), 9.4, 0.42), Color("ffdf86")); draw_colored_polygon(Kit.star(Vector2(0, -67), 5.4, 0.42), Color("fff6d2"))
	box(-40, -57.6, 80, 13.6, Color("2d120f")); box(-39, -56.6, 78, 11.6, Color("f1d79a")); word("LUCKY STAR", 0, -50.8, 7.6, Color("7a1f16"))
	for i in 21: dot(-40 + i * 4.0, -59.2, 1.25, Color("ffeeb0")); dot(-40 + i * 4.0, -42.4, 1.25, Color("ffeeb0"))
	for x: float in [-37, -23, 12, 26]: box(x - 1.6, -39.6, 14.2, 11.6, g.darkened(0.25)); window(x, -38.4, 11, 9.4, Color("ffc763"))
	window(-6, -39, 12, 10, Color("ffc763"))
	poly([-51, -21.5, -46, -27.4, 46, -27.4, 51, -21.5], Color("5e2420"))
	for i in 12: poly([-51 + i * 8.5, -21.5, -46 + i * 7.67, -27.4, -46 + (i + 0.5) * 7.67, -27.4, -51 + (i + 0.5) * 8.5, -21.5], g)
	for i in 21: dot(-49 + i * 4.9, -20.6, 1.1, Color("ffeeb0"))
	for x: float in [-49, -16, 14, 47]: box(x, -20, 2.2, 20, g.darkened(0.18)); box(x, -20, 0.8, 20, g.lightened(0.3))
	for x: float in [-41, 24]: box(x - 1, -18, 18, 13.6, g.darkened(0.3)); window(x, -17, 16, 11.6, Color("ffc763"))
	box(-10, -18.5, 20, 18.5, Color("ffb85a")); poly([-9, -15, -0.6, -16, -0.6, -3.6, -9, -2.6], Color("8a4a2c")); poly([0.6, -16, 9, -15, 9, -2.6, 0.6, -3.6], Color("7a3f26")); box(-51, -2, 102, 2.2, Color("a87a50"))


## The pump in front, and the derrick with oil spraying from the top.
func _derrick() -> void:
	var x0 := 22.0; var w := Color("8a6040"); var w2 := Color("b98a5c"); var hh := 72.0
	for i in 5: var a := i / 5.0; var b := (i + 1) / 5.0; var ha := lerpf(20, 6, a); var hb := lerpf(20, 6, b); line(x0 - ha, -hh * a, x0 + hb, -hh * b, w.darkened(0.3), 1.7); line(x0 + ha, -hh * a, x0 - hb, -hh * b, w.darkened(0.3), 1.7); line(x0 - hb, -hh * b, x0 + hb, -hh * b, w, 2.4)
	line(x0 - 20, 0, x0 - 6, -hh, w2, 3.8); line(x0 + 20, 0, x0 + 6, -hh, w, 3.8); box(x0 - 9, -hh - 3.4, 18, 4.2, w2); line(x0, -hh, x0, 0, DARK, 2.0); box(x0 - 3, -9, 6, 9, IRON); box(x0 - 5, -10.4, 10, 2.4, STEEL)
	poly([x0 - 1.6, -hh - 3, x0 + 1.6, -hh - 3, x0 + 2.6, -hh - 7.6, x0 - 2.6, -hh - 7.6], Color("ffe9ac"))
	# the pump: a post, a beam and its head
	poly([-34, 0, -26.6, -30, -22.4, -30, -15, 0, -18.6, 0, -24.4, -23, -30.4, 0], w2); line(-31, -11, -18, -11, w, 2.4); put(-24.4, -31, -0.13); box(-22, -3.4, 41, 6.4, RED); box(-22, -3.4, 41, 1.8, RED.lightened(0.25)); poly([-20, -9, -25, -7, -27, 0, -25, 8, -20, 11, -18.6, 0], RED); poly([-20, -9, -25, -7, -27, 0, -24.6, 0, -22.6, -6], RED.lightened(0.25)); rr(13, -6, 10, 13, 2.0, IRON); box(14, -5, 2, 11, STEEL); dot(0, 0, 3.4, GOLD); put()
	line(-49, -20, -49, 0, DARK, 1.6); box(-51, -6, 5, 6, IRON); barrel(-6, 0, 1.15, Color("55585f")); barrel(6.4, 0, 1.0, Color("4a4d54"))
	poly([32, 1, 36, -1.4, 46, -1.4, 50, 1], Color("0f0b0d")); poly([-46, 1, -40, -1.4, -30, -1.4, -24, 1], Color("0f0b0d"))


func _savings() -> void:
	var st := Color("e2caa2"); var wall := Color("a67f66"); masonry(0, 0, 90, 90, 48, 17.0, wall); box(-48, -53, 96, 5.6, st); box(-48, -53, 96, 1.4, st.lightened(0.35)); box(-48, -47.6, 96, 1.2, st.darkened(0.4))
	poly([-48, -53, 0, -76, 48, -53], st); poly([-37, -54.6, 0, -72, 37, -54.6], Color("8f6d58")); coin(0, -60.4, 6.0)
	box(-39, -46, 78, 9.6, Color("2d1a14")); word("SAVINGS BANK", 0, -41.2, 6.0, Color("f0d08a"))
	for x: float in [-31.0, 19.0]: box(x - 1.6, -31.6, 15.2, 24.6, st.darkened(0.25)); window(x, -30, 12, 21.4); for i in 3: line(x + 3 + i * 3, -30, x + 3 + i * 3, -8.6, Color("2a2022"), 0.8)
	for x: float in [-44, -17.6, 10.6, 37]:
		box(x, -35, 7, 33, st); box(x, -35, 2.4, 33, st.lightened(0.32)); box(x + 5.2, -35, 1.8, 33, st.darkened(0.22)); box(x - 1.8, -37, 10.6, 3.2, st.lightened(0.14)); box(x - 1.8, -5, 10.6, 3.4, st.darkened(0.06))
	box(-9, -28, 18, 28, Color("2b170f")); poly([-8, -27, -0.5, -27, -0.5, 0, -8, 0], Color("7a4a2c")); poly([0.5, -27, 8, -27, 8, 0, 0.5, 0], Color("6a3f26"))
	for x: float in [-6.6, 1.9]: draw_rect(Rect2(x, -24.6, 4.8, 8.6), Color("44281a"), false, 0.9); draw_rect(Rect2(x, -13.6, 4.8, 10), Color("44281a"), false, 0.9)
	dot(-1.8, -14.6, 0.9, GOLD); dot(1.8, -14.6, 0.9, GOLD); box(-50, -2.4, 100, 2.4, st.darkened(0.16)); box(-50, -2.4, 100, 0.8, st.lightened(0.2))


func _land() -> void:
	var c := Color("6f838c"); var trim := Color("e6dcc0"); _shell(86, 58, c); _sign("LAND OFFICE", 0, -56, 74, 10.4, 6.8); _porch(86, -22, Color("7a4634"), trim, [-45, -13, 13, 45]); box(-8.4, -18, 16.8, 18, Color("2b170f")); box(-7, -16.8, 14, 16.8, Color("7a4c2e")); window(-4.6, -14.8, 9.2, 6.6)
	for x: float in [-37, 19]: _pane(x, -17.2, 18, 11, trim)
	box(-34, -43.4, 68, 14.6, Color("4b2d1c")); box(-32.6, -42, 65.2, 11.8, Color("f1e2b8")); poly([-32.6, -36, -20, -40, -8, -35, 0, -36.4, 2, -30.2, -32.6, -30.2], Color("a9bd85")); path([-32, -33, -22, -36.4, -12, -32.4, 2, -38, 12, -34], Color("6f9fb5"), 1.6); draw_rect(Rect2(8, -40.6, 9, 8), Color("8a5a38"), false, 1.0); draw_rect(Rect2(17, -40.6, 9, 8), Color("8a5a38"), false, 1.0); poly([21.4, -33, 18.6, -37.4, 21.4, -40, 24.2, -37.4], RED)
	line(33, -58, 33, -77, Pal.WOOD_L, 2.2); poly([33.6, -77, 51, -71.6, 33.6, -65], RED); poly([33.6, -77, 51, -71.6, 33.6, -71.6], RED.lightened(0.2))
	for x: float in [-54, -47, 55]: poly([x - 1.4, 0, x - 1.4, -13, x, -15, x + 1.4, -13, x + 1.4, 0], CLOTH); box(x - 1.4, -13, 2.8, 4, RED)


## A station with its clock, and the engine before it.
func _railroad() -> void:
	var br := Color("ab5b3e"); box(-6, -46, 56, 46, br)
	for i in 11: line(-6, -4.2 * i, 50, -4.2 * i, br.darkened(0.2), 0.6)
	poly([-13, -44, -3, -56, 47, -56, 57 - 5, -44], Color("55302a")); poly([-13, -44, -3, -56, 10, -56, 3, -44], Color("6e4036")); line(-3, -56, 47, -56, Color("a0634c"), 1.8); masonry(34, -40, 20, 20, 20, 3.0, Color("bc7050")); poly([21, -58, 34, -70, 47, -58], Color("55302a")); poly([21, -58, 34, -70, 34, -58], Color("6e4036")); dot(34, -50, 7.4, GOLD); dot(34, -50, 6.2, Color("f8edd6")); line(34, -50, 34, -54.6, DARK, 1.1); line(34, -50, 37.4, -49, DARK, 1.1)
	for x: float in [26.0, 38.0]: box(x - 1.2, -30.4, 10.4, 17, CLOTH); window(x, -29.2, 8, 14.6)
	box(20, -2.4, 32, 2.4, Color("a87a50")); box(-48, -1.4, 100, 1.4, Color("9c9296"))
	# the engine, facing left
	var iron := Color("37323a"); var lit := Color("6d656e"); var brass := Color("e0b660"); poly([-49, -2, -36, -11.4, -33, -11.4, -33, -2], Color("a8432f"))
	for i in 4: line(-46.6 + i * 3.4, -2.2, -34, -11 + i * 0.4, Color("dd6b4a"), 0.9)
	box(-37, -13.4, 54, 3.6, Color("574844")); rr(-36, -30.4, 34, 17.6, 2.0, iron); box(-35, -30, 33, 4.2, lit); box(-35, -27.8, 33, 1.2, Color("a39aa2"))
	for x: float in [-28, -19, -10]: box(x, -30.4, 1.6, 17.6, brass)
	dot(-36, -21.6, 8.6, Color("29242a")); ring(-36, -21.6, 7.6, brass, 1.3); dot(-36, -21.6, 2.4, brass)
	poly([-33.4, -30, -32.8, -39, -37, -47, -25, -47, -29.2, -39, -28.6, -30], iron); poly([-33.4, -30, -32.8, -39, -37, -47, -33, -47, -31, -39, -31, -30], lit); box(-38, -49.4, 14, 2.8, Color("7c6660")); box(-46.4, -37.6, 7.4, 8, Color("3a2d2a")); box(-47.6, -36.4, 3.4, 5.6, Color("fff0bd")); poly([-20, -30, -19, -36, -16.6, -38, -13.6, -38, -11.2, -36, -10.2, -30], brass); poly([-20, -30, -19, -36, -16.6, -38, -15.4, -38, -16.6, -30], brass.lightened(0.4))
	box(-3, -37, 20, 26, Color("a83c2b")); box(-3, -37, 4, 26, Color("c9553f")); box(-6.6, -40.4, 27, 3.8, Color("55281f")); box(-6.6, -40.4, 27, 1.2, Color("a0634c")); window(2, -33.4, 10.4, 10.4); box(-3, -18.4, 20, 1.2, brass)
	for x: float in [-31, -21.6]: _wheel(x, -4.8, 4.6, Color("c04e38"))
	for x: float in [-8.4, 9]: _wheel(x, -8.4, 8.2, Color("c04e38"))
	line(-27, -9, 9, -6.6, Color("cfc0b4"), 1.8)
func _wheel(x: float, y: float, r: float, c: Color) -> void:
	dot(x, y, r, Color("1d1516")); ring(x, y, r - 0.9, c, 1.7)
	for i in 5: line(x - cos(i * PI / 5) * (r - 1), y - sin(i * PI / 5) * (r - 1), x + cos(i * PI / 5) * (r - 1), y + sin(i * PI / 5) * (r - 1), c, 1.0)
	dot(x, y, r * 0.26, Color("e0b660"))


# ---- clicks and gear
## A strongbox, its lid forced up by the crowbar.
func _crowbar() -> void:
	var w := Color("b0703e"); _box_front(w); poly([-34, -28, 22, -28, 21, -38, -35, -30], Color("3a1c10")); poly([-32, -28.4, 20.6, -28.4, 19.6, -36, -33, -29.6], Color("ffcf62"))
	for i in 7: dot(-26 + i * 7.2, -29.0 - i * 0.35, 3.3, GOLD if i % 2 == 0 else GOLD_L)
	put(-35, -30, -0.19); _lid(w); put(); _lock(); put(6, -30.0, -0.50); _prybar(58, 6.4); put()


## A horseshoe with a gold coin in it.
func _luck() -> void:
	var pts := func(g: float) -> PackedVector2Array:
		var v := PackedVector2Array()
		for i in 41: var a := lerpf(-0.30, PI + 0.30, i / 40.0); v.append(Vector2(cos(a) * (23.4 + g), -29 + sin(a) * (24.0 + g)))
		return v
	var full_: PackedVector2Array = pts.call(0.0); full_.insert(0, Vector2(15.4, -59.4)); full_.append(Vector2(-15.4, -59.4)); draw_polyline(full_, Color("3f4752"), 13.0)
	draw_polyline(full_, Color("8593a3"), 10.6); var hi: PackedVector2Array = pts.call(3.4); draw_polyline(hi.slice(14), Color("d6e0ea"), 2.0)
	for s: float in [-1, 1]: poly([15.4 * s - 8, -64.4, 15.4 * s + 8, -64.4, 15.4 * s + 7.4, -57, 15.4 * s - 7.4, -57], Color("3f4752")); poly([15.4 * s - 6.6, -63.2, 15.4 * s + 6.6, -63.2, 15.4 * s + 6.2, -58, 15.4 * s - 6.2, -58], Color("a7b4c2"))
	for i in 7: if i != 3: var a := lerpf(0.02, PI - 0.02, i / 6.0); var m := Vector2(cos(a) * 23.6, -29 + sin(a) * 24.2); put(m.x, m.y, a); box(-1.4, -2.2, 2.8, 4.4, Color("2a2f38")); put()
	coin(0, -36, 16.4); glint(-9, -46, 8)


func _guns() -> void:
	# the rifle
	put(0, -46, -0.30); var wood := Color("8a5230"); poly([-52, -3, -52, 10, -47, 10.6, -28, 4, -18, 3.4, -18, -3.4, -27, -3.4], wood); poly([-52, -3, -27, -3.4, -18, -3.4, -18, -1.4, -27, -1.2, -52, 0.4], wood.lightened(0.24)); box(-53.4, -3.4, 2.4, 14, Color("c9973f"))
	poly([-19, -4.6, 2, -4.6, 2, 3.8, -17, 3.8], Color("c9973f")); poly([-19, -4.6, 2, -4.6, 2, -2.6, -19, -2.6], Color("f0cd7c")); ring(-14, 4.6, 5.0, IRON, 1.6, 0.0, PI); path([-21, 4, -22, 8, -17, 9.4], IRON, 1.6); box(2, -3.4, 24, 6.4, wood); box(2, -3.4, 24, 1.8, wood.lightened(0.24)); box(26, -3.6, 1.8, 6.8, Color("c9973f"))
	box(2, -5.0, 50, 2.9, IRON); box(2, -5.0, 50, 1.1, STEEL); box(27, -1.6, 21, 2.7, IRON.darkened(0.12)); box(49, -7.6, 1.5, 3, IRON); put()
	put(4, -17, 0.0, 1.0); revolver(); put()


func _tools() -> void:
	# three sticks of dynamite, tied, with a burning fuse
	path([-15, -45, -16, -53, -20, -57, -17, -61], Color("d9c08c"), 1.8)
	for q: Array in [[-34, -42, 0.9], [-8.6, -42, 0.8], [-21.6, -46, 1.0]]:
		var x: float = q[0]; var c := Color("c23f2a").darkened(1.0 - q[2]); rr(x - 1.0, q[1] - 0.8, 15, -q[1] + 0.8, 2.4, Color("4a130e")); rr(x, q[1], 13, -q[1], 2.0, c); box(x + 2, q[1] + 1, 2.6, -q[1] - 2, c.lightened(0.28)); box(x + 10, q[1] + 1, 3, -q[1] - 2, c.darkened(0.25)); rr(x, q[1], 13, 3.4, 1.6, Color("e9b48a"))
	for y: float in [-33.0, -13.0]: box(-35.4, y, 41, 5.4, Color("3a2115")); box(-35.4, y, 41, 2.0, Color("7a5230"))
	glint(-16, -62, 6.6, Color("ffe08a")); glint(-16, -62, 3.6)
	# a hand drill, leaning
	put(25, -33, 0.24); var w := Color("a5673a"); rr(-10, -35, 20, 9, 3.4, w.darkened(0.3)); rr(-9.4, -34.6, 18.8, 7.4, 3.0, w); rr(-8, -34, 15, 2.2, 1.0, w.lightened(0.35)); box(-2.6, -27, 5.2, 32, IRON); box(-2.6, -27, 1.6, 32, STEEL)
	dot(0, -10, 11.4, Color("2f2b33")); dot(0, -10, 10.2, Color("c9973f")); ring(0, -10, 8.2, Color("7a5420"), 1.4)
	for i in 16: var d := Vector2.from_angle(i * TAU / 16.0); line(d.x * 10, -10 + d.y * 10, d.x * 12.4, -10 + d.y * 12.4, Color("c9973f"), 1.8)
	for i in 4: var d := Vector2.from_angle(i * PI / 2 + 0.5); line(0, -10, d.x * 8, -10 + d.y * 8, Color("7a5420"), 1.8)
	path([0, -10, 12, -18], SHINE, 2.6); dot(0, -10, 3.0, IRON); rr(9.4, -28.4, 5.6, 11, 2.4, w); rr(10, -28, 2, 10, 1, w.lightened(0.35))
	poly([-4.6, 4, 4.6, 4, 3.4, 13, -3.4, 13], IRON); poly([-4.6, 4, -2, 4, -1.6, 13, -3.4, 13], STEEL); poly([-1.9, 13, 1.9, 13, 1.7, 30, 0, 34, -1.7, 30], STEEL)
	for i in 4: line(-1.8, 17 + i * 3.8, 1.8, 14.6 + i * 3.8, IRON.darkened(0.2), 1.2)
	put()


# ---- perks
func _notice() -> void:
	put(-3, -31, -0.05); box(-24, -29, 48, 59, Color("6b4a2c")); poly([-24, -29, 24, -29, 24, 24, 20, 28.6, 14, 27, 8, 29.4, 0, 27.6, -8, 29.6, -16, 27.6, -24, 29], Color("efdcae")); box(-24, -29, 48, 1.4, Color("fff2cf")); word("JOB", 0, -18.6, 11, Color("54300f")); line(-17, -9.4, 17, -9.4, Color("9a7646"), 1.4)
	for i in 4: line(-17, -3.6 + i * 6.0, [17, 12, 15, 2][i], -3.6 + i * 6.0, Color("b59562"), 2.2)
	dot(0.6, -26.6, 2.5, Color("4a130e")); dot(0, -27.2, 2.3, Color("c9503a")); put(); coin(17, -16.6, 16.0)


func _bag() -> void:
	for q: Array in [[-19, -40, -0.42], [18, -41, 0.36], [-6, -45, -0.10], [8, -43.6, 0.16]]: put(q[0], q[1], q[2]); note(17, 26); put()
	ring(0, -40, 15.6, Color("4a2817"), 4.4, PI, TAU); ring(0, -40, 15.0, Color("9a6238"), 1.6, PI, TAU)
	var c := Color("9c3a34"); poly([-30, -40, 30, -40, 36, -8, 34, 0, -34, 0, -36, -8], c); poly([-30, -40, -22, -40, -27, 0, -34, 0, -36, -8], c.lightened(0.14)); poly([24, -40, 30, -40, 36, -8, 34, 0, 26, 0], c.darkened(0.25))
	for r in 3:
		for i in 5: var x := -23.0 + i * 11.6 + (5.8 if r % 2 == 1 else 0.0); var y := -31.0 + r * 11.0; if x < 26: poly([x, y - 4.4, x + 3.6, y, x, y + 4.4, x - 3.6, y], Color("e3b563") if (i + r) % 2 == 0 else Color("4f7f74"))
	box(-32, -43, 64, 6.4, Color("4a2817")); box(-32, -43, 64, 2.2, Color("a56d42")); rr(-6, -45, 12, 11, 2.0, GOLD_D); rr(-5.4, -44.6, 10.4, 9.4, 1.8, GOLD); dot(0, -40.4, 1.7, DARK)
	for x: float in [-24, 18]: box(x, -38, 6, 38, Color("5b321d")); box(x, -38, 1.8, 38, Color("8d5836")); rr(x - 1, -20, 8, 7, 1.4, GOLD); box(x + 1.4, -18, 3.2, 3, Color("5b321d"))
	for x: float in [-34.4, 27.4]: poly([x, 0, x, -9, x + 7, -7, x + 7, 0], Color("5b321d"))


func _watch() -> void:
	for q: Array in [[-46, -44, 20], [-42, -31, 14], [-45, -18, 19]]: rr(q[0], q[1], q[2], 3.6, 1.8, Color("f6e8cf"))
	ring(4, -64, 4.4, GOLD_D, 2.8); ring(4, -64, 4.2, GOLD_L, 1.0, PI, TAU); rr(0, -61, 8, 7, 1.6, GOLD_D); rr(0.8, -60.4, 5, 6, 1.4, GOLD); dot(5, -27.4, 28, Color("7a4a16")); dot(4, -28, 27.6, GOLD); ring(4, -28, 26.0, GOLD_L, 2.0, PI * 0.9, PI * 1.65); dot(4, -28, 22.6, GOLD_D); dot(4, -28, 21.4, Color("fbf1da"))
	for i in 12: var d := Vector2.from_angle(i * TAU / 12.0); line(4 + d.x * 15.6, -28 + d.y * 15.6, 4 + d.x * 19.4, -28 + d.y * 19.4, Color("3a2418"), 2.6 if i % 3 == 0 else 1.3)
	draw_colored_polygon(PackedVector2Array([Vector2(4, -28), Vector2(4, -48), Vector2(12, -46), Vector2(18, -41.4), Vector2(22, -36)]), Color("e8803a", 0.55)); line(4, -25, 4, -45, Color("2b1a12"), 2.8); line(2, -26.8, 18, -37, Color("b23c28"), 2.8); dot(4, -28, 3.0, Color("2b1a12"))


func _loot() -> void:
	sack(-26, -2, 1.12); sack(27, -2, 1.12); put(-16, -5.4, -0.2); note(22, 11); put(20, -5.0, 0.12); note(22, 11); put(); sack(0, 0, 1.6); pile(-37, 0, 2, 5.4); pile(37, 0, 3, 5.4)


## A hand that clicks on a coin.
func _click() -> void:
	put(0, -14); coin(-14, -30, 23.6)
	for i in 7: var a := lerpf(-PI * 0.94, -0.10, i / 6.0); var d := Vector2.from_angle(a); if i > 1: line(4 + d.x * 11, -33 + d.y * 11, 4 + d.x * 18, -33 + d.y * 18, Color("fff3c8"), 2.8)
	put(5, -45, -0.24); var o := Color("2a1610"); var s := Color("f0c79c"); var s2 := Color("cf9a6e")
	for g: float in [1.7, 0.0]:
		var a := o if g > 0 else s; rr(-4.6 - g, -g, 9.2 + g * 2, 26 + g * 2, 4.6 + g, a); rr(4 - g, 12 - g, 9 + g * 2, 16 + g * 2, 4.4 + g, a); rr(12.4 - g, 14 - g, 8.6 + g * 2, 15 + g * 2, 4.2 + g, a); rr(20.4 - g, 16.6 - g, 7.6 + g * 2, 13 + g * 2, 3.8 + g, a)
		draw_colored_polygon(PackedVector2Array([Vector2(-4.6 - g, 16), Vector2(28 + g, 21), Vector2(28 + g, 30), Vector2(23 + g, 38 + g), Vector2(1 - g, 38 + g), Vector2(-6 - g, 30)]), a); draw_colored_polygon(PackedVector2Array([Vector2(-4, 14 - g), Vector2(-9.6, 14.6 - g), Vector2(-14 - g, 18), Vector2(-12 - g, 23 + g), Vector2(-4, 33 + g), Vector2(3, 34)]), a)
	for x: float in [4.2, 12.6, 20.6]: line(x, 18, x, 25, o, 1.3)
	poly([20, 38, 23, 38, 28, 30, 28, 22, 25, 27], s2); rr(-2.6, 1.6, 5.2, 5.4, 2.4, Color("ffe6cc")); rr(-3.4, 35.4, 31, 9.4, 2.0, o); rr(-2, 36.8, 28.2, 6.6, 1.4, Color("4b6d80")); rr(-2, 36.8, 28.2, 2.0, 1.0, Color("86aabb")); put()


## A board with room for one more job.
func _board() -> void:
	var w := Color("8a5c3a")
	for x: float in [-40, 34]: box(x, -62, 6, 62, w.darkened(0.25)); box(x, -62, 2, 62, w)
	box(-46, -60, 92, 48, Color("4b2d1c")); box(-43.4, -57.4, 86.8, 42.8, w)
	for i in 3: line(-43.4, -46.6 + i * 10.7, 43.4, -46.6 + i * 10.7, w.darkened(0.25), 1.0)
	box(-46, -60, 92, 2.6, Color("b07a4e"))
	for i in 6:
		var x := -29.0 + (i % 3) * 29.0; var y := -46.8 + int(i / 3.0) * 21.4
		if i == 5:
			for q in 4: var a: Vector2 = [Vector2(-10.6, -8.6), Vector2(10.6, -8.6), Vector2(10.6, 8.6), Vector2(-10.6, 8.6)][q]; var b: Vector2 = [Vector2(10.6, -8.6), Vector2(10.6, 8.6), Vector2(-10.6, 8.6), Vector2(-10.6, -8.6)][q]; for n in 4: var p1 := a.lerp(b, (n + 0.12) / 4.0); var p2 := a.lerp(b, (n + 0.80) / 4.0); line(x + p1.x, y + p1.y, x + p2.x, y + p2.y, Color("ffd58a"), 1.6)
			box(x - 5.4, y - 1.3, 10.8, 2.6, Color("ffd58a")); box(x - 1.3, y - 5.4, 2.6, 10.8, Color("ffd58a")); continue
		put(x, y, [-0.06, 0.05, -0.03, 0.06, -0.05][i]); box(-10.4, -8.4, 22, 18.4, Color("3a2115")); box(-11, -9, 22, 18, Color("f1dfb2")); word("$", -6, -1.4, 9.0, Color("7a4a24"))
		for n in 3: line(-0.6, -4 + n * 4.0, [8, 8, 5][n], -4 + n * 4.0, Color("b08f5c"), 1.5)
		dot(0, -7.6, 1.7, Color("c9503a")); put()


func _crossed() -> void:
	put(4, -30, -0.60, 1.0); revolver(); put(-4, -30, 0.60, 1.0, true); revolver(); put(0, -3)
	draw_colored_polygon(Kit.star(Vector2(0, -28), 19.0, 0.46), Color("6b3f14")); draw_colored_polygon(Kit.star(Vector2(0, -28.4), 17.2, 0.46), GOLD)
	for i in 5: var a := -PI / 2 + i * TAU / 5; var d := Vector2.from_angle(a) * 17.6; dot(d.x, -28.4 + d.y, 2.8, GOLD); var n := Vector2.from_angle(a + 0.0) * 17.2; var h := Vector2.from_angle(a - TAU / 10.0) * 7.9; draw_colored_polygon(PackedVector2Array([Vector2(0, -28.4), Vector2(n.x, n.y - 28.4), Vector2(h.x, h.y - 28.4)]), GOLD_L)
	dot(0, -28.4, 5.4, GOLD_D); dot(0, -28.4, 4.4, GOLD_L)


func _padlock() -> void:
	ring(-6, -42, 14.4, Color("3f4752"), 9.4, PI, TAU); box(-25.1, -42, 9.4, 14, Color("3f4752")); box(3.7, -42, 9.4, 14, Color("3f4752")); ring(-6, -42, 14.4, Color("93a1b1"), 6.8, PI, TAU); box(-23.8, -42, 6.8, 13, Color("93a1b1")); box(5, -42, 6.8, 13, Color("93a1b1")); ring(-6, -42, 16.2, Color("dfe8f0"), 1.8, PI, PI * 1.6); box(-23, -42, 1.8, 13, Color("dfe8f0"))
	rr(-32, -33, 52, 33, 5, Color("7a4a16")); rr(-31.4, -32.6, 50.4, 31.4, 4.6, GOLD); rr(-29.4, -30.8, 46, 3.6, 1.8, GOLD_L); rr(-29.4, -30.8, 4, 27.6, 2.0, Color("f7cf74")); rr(14, -30, 4, 27, 2, GOLD_D); dot(-6, -19.6, 5.4, Color("2b1710")); poly([-8.4, -18, -3.6, -18, -1.6, -6.6, -10.4, -6.6], Color("2b1710"))
	for q: Array in [[-26, -27], [14, -27], [-26, -5.6], [14, -5.6]]: dot(q[0], q[1], 1.7, GOLD_D)
	# its key, leaning beside it
	put(30, 0, 0.20); ring(0, -34, 6.4, Color("3f4752"), 5.0); ring(0, -34, 6.4, Color("b7c3cf"), 2.9); box(-2.2, -28.4, 4.4, 28.4, Color("3f4752")); box(-1.3, -28.4, 2.6, 28, Color("b7c3cf")); box(-8.4, -8.6, 7, 3.4, Color("93a1b1")); box(-8.4, -3.4, 7, 3.0, Color("93a1b1")); put()


## A house front: x is its middle.
func _front(x: float, y: float, w: float, h: float, c: Color, rows := 1, door := true) -> void:
	var a := x - w / 2; var trim := c.lightened(0.38); box(a, y - h, w, h, c); var q := y - h + 3.4
	while q < y - 1: line(a, q, a + w, q, c.darkened(0.14), 0.7); q += 3.4
	box(a, y - h, w * 0.16, h, Color(1, 0.9, 0.7, 0.10)); box(a + w * 0.8, y - h, w * 0.2, h, Color(0.1, 0.02, 0.04, 0.20)); box(a - 1.6, y - h - 2, w + 3.2, 3.6, trim); poly([a + w * 0.18, y - h - 1.8, a + w * 0.28, y - h - 6.4, a + w * 0.72, y - h - 6.4, a + w * 0.82, y - h - 1.8], c.lightened(0.12)); line(a + w * 0.27, y - h - 6.6, a + w * 0.73, y - h - 6.6, trim, 1.6)
	for r in rows: for u: float in [0.26, 0.74]: var yy := y - h + 6.0 + r * 13.0; box(a + w * u - 4.6, yy - 1.2, 9.2, 10.4, trim.darkened(0.1)); window(a + w * u - 3.4, yy, 6.8, 8.0)
	if door: poly([a - 2.6, y - 15.4, a, y - 19.4, a + w, y - 19.4, a + w + 2.6, y - 15.4], Color("8d4c38")); box(a - 2.6, y - 15.6, w + 5.2, 1.4, trim); box(x - 4, y - 13, 8, 13, Color("2b170f")); box(x - 3, y - 12, 6, 12, Color("8a5a38")); for u: float in [0.18, 0.82]: window(a + w * u - 2.6, y - 11.6, 5.2, 7)


func _street() -> void:
	_front(-43, 0, 26, 36, Color("a4573a")); _front(-14.4, 0, 27, 49, Color("a38a56"), 2); _front(14.6, 0, 27, 38, Color("5f8078")); _front(43, 0, 26, 52, Color("8f5a68"), 2)
	box(-58, -2, 116, 2.2, Color("a87a50"))


## One large house beside a small one, and an arrow up.
func _tall() -> void:
	var c := Color("a5573f"); box(-32, -66, 44, 66, c)
	for i in 16: line(-32, -4.1 * i, 12, -4.1 * i, c.darkened(0.16), 0.6)
	box(-32, -66, 7, 66, Color(1, 0.9, 0.7, 0.10)); box(3, -66, 9, 66, Color(0.1, 0.02, 0.04, 0.22)); box(-35, -70, 50, 5, CLOTH); box(-35, -70, 50, 1.4, CLOTH.lightened(0.4)); poly([-22, -70, -10, -76, 2, -70], CLOTH); box(-34, -47.4, 48, 2.2, CLOTH.darkened(0.08)); box(-34, -24.6, 48, 2.2, CLOTH.darkened(0.08))
	for r in 3: for i in 3: if r < 2 or i != 1: var x := -28.0 + i * 13.6; var y := -61.4 + r * 21.6 + (2.0 if r == 2 else 0.0); box(x - 1.3, y - 1.3, 11.4, 13.6, CLOTH.darkened(0.12)); window(x, y, 8.8, 11)
	box(-16.4, -17, 12.8, 17, Color("2b170f")); box(-15, -15.6, 4.6, 15.6, Color("8a5a38")); box(-9.6, -15.6, 4.6, 15.6, Color("7a4c2e")); box(-36, -2, 52, 2.2, CLOTH.darkened(0.25)); _front(29, 0, 22, 20, Color("7f8a62"), 0)
	poly([31, -66, 44, -50, 36, -50, 36, -34, 26, -34, 26, -50, 18, -50], Color("6b3f14")); poly([31, -63.4, 40.4, -51.6, 34.4, -51.6, 34.4, -35.6, 27.6, -35.6, 27.6, -51.6, 21.6, -51.6], Color("ffc95c")); poly([31, -63.4, 31, -58, 26.6, -51.6, 21.6, -51.6], Color("ffe9a8"))


## A house on a wagon.
func _moving() -> void:
	_front(-4, -15, 54, 42, Color("a4573a"), 1, false); box(-13, -43, 18, 27.6, CLOTH.darkened(0.1)); box(-11, -41, 14, 26, Color("5b321d")); box(-9.4, -39, 10.8, 10, Pal.EMBER); line(-4, -39, -4, -29, Color("2b170f"), 1.0); dot(0.6, -26, 1.1, GOLD)
	path([-31, -16, -14, -52], Color("d9c08c"), 1.6); path([23, -16, 6, -52], Color("d9c08c"), 1.6)
	box(-38, -16, 68, 4.6, Color("7a4c2e")); box(-38, -16, 68, 1.5, Color("b98a5c")); path([30, -13, 43, -6], Color("8a5a38"), 2.8)
	for x: float in [-24, 17]:
		dot(x, -10, 10.4, Color("2a1a12")); dot(x, -10, 8.0, Color("6e4a3a")); ring(x, -10, 8.8, Color("e4bd6c"), 2.4)
		for i in 4: line(x - cos(i * PI / 4 + 0.2) * 8, -10 - sin(i * PI / 4 + 0.2) * 8, x + cos(i * PI / 4 + 0.2) * 8, -10 + sin(i * PI / 4 + 0.2) * 8, Color("e4bd6c"), 1.6)
		dot(x, -10, 2.6, Color("a8452f"))


## Two plans, side by side.
func _plans() -> void:
	for i in 2:
		put([-20.0, 21.0][i], [-31.0, -28.0][i], [-0.10, 0.09][i]); box(-22, -25, 46, 53, Color(0.10, 0.03, 0.03, 0.5)); box(-24, -27, 46, 53, Color("f1dfb2")); draw_rect(Rect2(-21.4, -24.4, 40.8, 47.8), Color("c4a56e"), false, 1.0)
		for y: float in [-28.6, 23.4]: rr(-26, y - 1.6, 50, 6.4, 3.0, Color("9a7646")); rr(-25.4, y - 1.2, 48.8, 4.8, 2.4, Color("d9bf8a")); rr(-25, y - 0.8, 48, 1.5, 0.7, Color("fff2cf"))
		if i == 0:        # a house
			var c := Color("3f6d86"); box(-13, -4, 24, 17, Color(c, 0.22)); draw_rect(Rect2(-13, -4, 24, 17), c, false, 2.0); path([-16, -4, -1, -17, 14, -4], c, 2.0); draw_rect(Rect2(-4, 3, 7, 10), c, false, 1.7); draw_rect(Rect2(-10.6, 1, 4, 4.4), c, false, 1.4); draw_rect(Rect2(5.4, 1, 4, 4.4), c, false, 1.4)
		else:             # a way over the hills
			var c := Color("a8452f"); poly([-18, 0, -9, -15, -4, -8, 3, -18, 16, 0], Color("b9a878")); for n in 5: var p := Vector2(-14, 15).lerp(Vector2(8, 5), n / 4.0) + Vector2(0, sin(n * 1.6) * 3.0); dot(p.x, p.y, 1.7, c)
			line(9, 1, 16, 8, c, 2.8); line(16, 1, 9, 8, c, 2.8)
		put()


## The horse of the raids, standing, seen from near by.
class Big extends Mount:
	func line(x1: float, y1: float, x2: float, y2: float, c: Color, w := 2.0) -> void: draw_line(Vector2(x1, y1), Vector2(x2, y2), c, w)
	func _draw() -> void:
		super(); var l := Color("6b3a20"); poly([-6.4, -21, -6.8, -26.8, -5.2, -28, -3.4, -25.6, -1.4, -24.4, 1.4, -24.4, 2.8, -25.8, 2.6, -28.6, 5.4, -29.2, 5.6, -27.6, 4.8, -26.6, 6, -21.4, 3.8, -17, -3.8, -17], l); poly([-6.8, -26.8, -5.2, -28, -3.4, -25.6, -1.4, -24.4, 1.4, -24.4, 2.8, -25.8, 2.7, -24, 1.2, -22.8, -2, -22.8, -4.6, -24.4], l.lightened(0.28))
		line(0.4, -18, 0.4, -9.6, Color("3a2115"), 1.2); draw_rect(Rect2(-1.2, -9.8, 3.2, 2.8), Color("c9973f"), false, 0.8); draw_circle(Vector2(-9.6, -24.4), 2.7, Color("4a3a2c")); draw_circle(Vector2(-9.6, -24.4), 2.2, Color("c9a56c")); draw_circle(Vector2(-9.6, -24.4), 1.1, Color("8a6b45"))
