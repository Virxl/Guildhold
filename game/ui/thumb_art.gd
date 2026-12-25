class_name ThumbArt extends ThumbDraw
## The subjects of the card pictures, seen from near by. The businesses are those of the hideout (world/station.gd), drawn again: broader, with more to see, so that they fill a wide picture.
## Ground is y = 0, up is minus, and frame says how far a subject reaches.

const HALLS: Array[String] = ["h_yard", "h_treasury", "h_workshop", "h_tavern", "h_library", "h_vault"]
const CLOTH := Color("d9c7a4")
const PERKS: Array[String] = ["fresh", "first", "start", "quick", "night", "long", "room", "full", "keep", "wide", "deep", "built", "second"]
const FRAMES := {
	h_yard = Rect2(-56, -71, 113, 71), h_treasury = Rect2(-54, -80, 108, 80), h_workshop = Rect2(-55, -71, 107, 71), h_tavern = Rect2(-46, -74, 92, 74), h_library = Rect2(-46, -74, 92, 74), h_vault = Rect2(-49, -75, 98, 75),
	s0 = Rect2(-44, -50, 86, 50), s1 = Rect2(-41, -66, 81, 66), s2 = Rect2(-39, -69, 77, 69), s3 = Rect2(-38, -57, 77, 57), s4 = Rect2(-40, -64, 79, 64), s5 = Rect2(-45, -58, 90, 58), s6 = Rect2(-39, -63, 81, 63), s7 = Rect2(-38, -78, 77, 78), s8 = Rect2(-47, -70, 90, 70), s9 = Rect2(-43, -78, 85, 78),
	s10 = Rect2(-37, -92, 74, 92), s11 = Rect2(-43, -51, 85, 51), s12 = Rect2(-51, -84, 94, 84), s13 = Rect2(-40, -77, 80, 77), s14 = Rect2(-43, -75, 86, 75), s15 = Rect2(-45, -77, 90, 77), s16 = Rect2(-38, -84, 85, 84), s17 = Rect2(-45, -99, 89, 99), s18 = Rect2(-45, -82, 90, 82), s19 = Rect2(-38, -99, 76, 99),
	crowbar = Rect2(-34, -66, 110, 66), luck = Rect2(-28, -64, 62, 64), guns = Rect2(-40, -72, 104, 72), tools = Rect2(-38, -73, 85, 73), horses = Rect2(-50, -65, 101, 65),
	fresh = Rect2(-40, -52, 82, 52), first = Rect2(-32, -65, 66, 65), start = Rect2(-44, -50, 86, 50), quick = Rect2(-46, -70, 78, 70), night = Rect2(-43, -57, 87, 57), long = Rect2(-38, -68, 80, 68), room = Rect2(-49, -67, 98, 67), full = Rect2(-52, -66, 104, 66), keep = Rect2(-32, -61, 78, 61), wide = Rect2(-58, -64, 116, 64), deep = Rect2(-46, -87, 92, 87), built = Rect2(-48, -56, 96, 56), second = Rect2(-49, -63, 97, 63)}
var kind := ""
var frame := Rect2(-30, -60, 60, 60)
var lights: Array = []        # [where, how far, colour, strength], shone over the subject
var behind: Array = []        # smoke
var fire: Array = []          # foot, width, height


# Soft edges are made by drawing everything larger, so each edge here is hard.


func build(what: String) -> ThumbArt:
	var look := clampi(int(what.get_slice("@", 1)), 0, Station.BEST) if what.contains("@") else Station.FULL; kind = what.get_slice("@", 0); frame = FRAMES.get(kind, FRAMES.luck); var E := Pal.EMBER
	if kind == "start": add_child(Station.new().setup(0)); return self
	if kind.length() < 4 and kind.begins_with("s") and kind.substr(1).is_valid_int(): add_child(Station.new().setup(int(kind.substr(1)), look)); var more: float = [0.86 if kind != "s0" else 1.0, 0.92 if kind != "s0" else 1.0, 1.0, 1.22][look]; frame = Rect2(frame.position * more, frame.size * more); return self        # a business is the building that stands in the town
	match kind:
		"crowbar": lights = [[Vector2(-12, -34), 34, Color("ffd06a"), 0.75]]
		"luck": lights = [[Vector2(-9, -36), 13, Color("fff6d0"), 0.9]]
		"tools": lights = [[Vector2(-16, -60), 24, Color("7fd4ff"), 0.9]]
		"night", "start": lights = [[Vector2(0, -36), 40, Color("ffd06a"), 0.18]]
		"fresh": lights = [[Vector2(-24, -42), 14, Color("fff6d0"), 0.8]]
		"long": lights = [[Vector2(-10, -50), 28, Color("ffe08a"), 0.4]]
	if not fire.is_empty(): add_child(Pal.fire(fire[0], fire[1], fire[2]))
	return self


# ---- small helpers
func _draw() -> void:
	if get_child_count() > 0 and get_child(0) is Station: return
	match kind:
		"h_yard": _yard()
		"h_treasury": _treasury()
		"h_workshop": _workshop()
		"h_tavern": _tavern()
		"h_library": _library()
		"h_vault": _vault()
		"crowbar": _crowbar()
		"luck": _luck()
		"guns": _guns()
		"tools": _tools()
		"horses": _armor()
		"fresh": coin(16, -24, 23); coin(-15, -27, 25, "×2"); glint(-26, -43, 7)
		"first": _notice()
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
func _pane(x: float, y: float, w: float, h: float, trim: Color, c := Pal.EMBER) -> void: box(x - 1.8, y - 1.8, w + 3.6, h + 3.6, trim); window(x, y, w, h, c)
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


func _wheel(x: float, y: float, r: float, c: Color) -> void:
	dot(x, y, r, Color("1d1516")); ring(x, y, r - 0.9, c, 1.7)
	for i in 5: line(x - cos(i * PI / 5) * (r - 1), y - sin(i * PI / 5) * (r - 1), x + cos(i * PI / 5) * (r - 1), y + sin(i * PI / 5) * (r - 1), c, 1.0)
	dot(x, y, r * 0.26, Color("e0b660"))


# ---- clicks and gear
# ---- perks
func _watch() -> void:
	for q: Array in [[-46, -44, 20], [-42, -31, 14], [-45, -18, 19]]: rr(q[0], q[1], q[2], 3.6, 1.8, Color("f6e8cf"))
	ring(4, -64, 4.4, GOLD_D, 2.8); ring(4, -64, 4.2, GOLD_L, 1.0, PI, TAU); rr(0, -61, 8, 7, 1.6, GOLD_D); rr(0.8, -60.4, 5, 6, 1.4, GOLD); dot(5, -27.4, 28, Color("7a4a16")); dot(4, -28, 27.6, GOLD); ring(4, -28, 26.0, GOLD_L, 2.0, PI * 0.9, PI * 1.65); dot(4, -28, 22.6, GOLD_D); dot(4, -28, 21.4, Color("fbf1da"))
	for i in 12: var d := Vector2.from_angle(i * TAU / 12.0); line(4 + d.x * 15.6, -28 + d.y * 15.6, 4 + d.x * 19.4, -28 + d.y * 19.4, Color("3a2418"), 2.6 if i % 3 == 0 else 1.3)
	draw_colored_polygon(PackedVector2Array([Vector2(4, -28), Vector2(4, -48), Vector2(12, -46), Vector2(18, -41.4), Vector2(22, -36)]), Color("e8803a", 0.55)); line(4, -25, 4, -45, Color("2b1a12"), 2.8); line(2, -26.8, 18, -37, Color("b23c28"), 2.8); dot(4, -28, 3.0, Color("2b1a12"))


func _loot() -> void:
	sack(-26, -2, 1.12); sack(27, -2, 1.12); put(-16, -5.4, -0.2);  put(20, -5.0, 0.12);  put(); sack(0, 0, 1.6); pile(-37, 0, 2, 5.4); pile(37, 0, 3, 5.4)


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


# ---- the six buildings of the guild hall
## A straw man with a helmet and a shield, a target and practice swords.
func _yard() -> void:
	grass(-56, 112); line(-46, 0, -34, -44, TIMBER, 3.4); line(-20, 0, -31, -44, PLANK, 3.4)
	for q: Array in [[19.6, Color("8a5a2e")], [18.4, Color("f7f0de")], [14.6, RED], [10.6, Color("f7f0de")], [6.8, BLUE], [3.0, GOLD_L]]: dot(-33, -34, q[0], q[1])
	ring(-33, -34, 17.2, Color.WHITE, 1.4, PI * 0.95, PI * 1.6); put(-26, -40, 0.95); line(0, 0, 0, -24, PLANK, 1.8); poly([0, -21, -3.4, -27, 0, -25.4], RED); poly([0, -21, 3.4, -27, 0, -25.4], RED.darkened(0.25)); put()
	for x: float in [32.0, 53.0]: board(x - 1.8, -36, 3.6, 36)
	board(29, -31, 28, 3.4); board(29, -12, 28, 3.4); for i in 3: put(35.4 + i * 7.6, -36, PI); sword(33, 4.0)
	put(); box(-2.4, -20, 4.8, 20, TIMBER); poly([-12, 0, -2, -8, 2, -8, 12, 0], TIMBER.darkened(0.2)); put(1, -45, -0.10); rr(-22, -3, 44, 6, 2.6, Color("d8a848")); for x: float in [-22, 18]: rr(x, -4, 4, 8, 1, TIMBER)
	put(); poly([-9, -51, 9, -51, 13, -38, 11, -18, -11, -18, -13, -38], Color("e9bf62")); poly([-9, -51, -3, -51, -5, -18, -11, -18, -13, -38], Color("ffe29a")); poly([5, -51, 9, -51, 13, -38, 11, -18, 6, -18], Color("b8852f")); box(-12.6, -36, 25.2, 4, TIMBER); for i in 5: poly([-10 + i * 4.4, -19, -6 + i * 4.4, -19, -8.4 + i * 4.4, -13], Color("e9bf62") if i % 2 == 0 else Color("b8852f"))
	dot(0, -58, 8.6, Color("f0cd7c")); arch(0, -57, 20, 14, STEEL); poly([-10, -57, -3, -57, -3, -70, -7, -67, -9.4, -63], SHINE); box(-10.6, -59, 21.2, 3.0, GOLD); poly([-1.4, -70, 1.4, -70, 1.4, -56, -1.4, -56], GOLD_L); dot(-3.4, -54, 1.2, DARK); dot(3.4, -54, 1.2, DARK)
	put(12, -32, 0.12, 0.27); _shield(BLUE); put()


## The shield of a knight, 60 wide and 72 high, its middle at 0, 0.
func _shield(c: Color, sign_ := "cross") -> void:
	var h := func(q: float, way: float) -> Array:
		var v := [0.0, -35.0 * q]; v.append_array([way * 12.0 * q, -29.0 * q, way * 30.0 * q, -30.0 * q, way * 30.0 * q, -4.0 * q, way * 27.0 * q, 10.0 * q, way * 18.0 * q, 24.0 * q, 0.0, 37.0 * q]); return v
	poly(h.call(1.0, -1.0), Color("fff3c4")); poly(h.call(1.0, 1.0), Color("d99a2c")); poly(h.call(0.87, -1.0), GOLD_D); poly(h.call(0.87, 1.0), GOLD_L); poly(h.call(0.82, -1.0), c.lightened(0.20)); poly(h.call(0.82, 1.0), c.darkened(0.16))
	match sign_:
		"cross": poly([-3.6, -26, 3.6, -26, 3.6, 25, 0, 29, -3.6, 25], Color("fff6dc")); poly([-24, -11, 24, -11, 24, -3.8, -24, -3.8], Color("fff6dc"))
		"star": draw_colored_polygon(Kit.star(Vector2(0, -2), 17, 0.45), Color("fff0b4"))
		"tick": path([-13, -2, -4, 9, 14, -13], Color("ffffff"), 7.0)
		"crown": crown(0, -2, 13)


## A round tower full of gold.
func _treasury() -> void:
	for x: float in [-40, 40]: stones(x - 11, 0, 22, 44, ROCK.lightened(0.06)); cone(x, -43, 27, 20); arch(x, -24, 5, 11, DARK); banner(x, -40, 0.1, 0.1, BLUE)
	stones(-30, 0, 60, 48, Color("a4aec0"), 8.0); box(-33, -51, 66, 5, Color("c7d0de")); box(-33, -51, 66, 1.6, Color.WHITE); box(-33, -46.6, 66, 1.2, Color("5f6a84"))
	var v := [-28.0, -51.0]; for i in 17: var a := PI + i * PI / 16.0; v.append(cos(a) * 28); v.append(-51 + sin(a) * 22)
	v.append_array([28.0, -51.0]); fade(v, GOLD_L, GOLD_D.lightened(0.12)); for q: Array in [[-0.62, 1.4], [0.0, 1.4], [0.62, 1.4]]: path(bow(q[0] * 28, -51, 0, -73, 0.0, 2), GOLD_D, 1.1)
	path([-24, -58, -18, -66, -10, -70.6], Color("fffbe0"), 2.0); line(0, -72, 0, -78, GOLD_D, 1.8); dot(0, -78, 2.4, GOLD_L); arch(0, 0, 34, 38, Color("dfe6f0")); arch(0, 0, 28, 35, Color("5a2f12")); fade([-14, 0, -14, -20, 14, -20, 14, 0], Color("ffb93e"), Color("ffe48a")); heap(0, 0, 25, 19, 3.0, 4.2); gem(-8, -10, 3.6, Color("ff4d5e")); gem(9, -6, 3.4, Color("4fc3ff")); coin(20, -6, 6); coin(-22, -5, 5)


func _workshop() -> void:
	stones(-20, 0, 66, 10); timbers(-20, -9, 66, 26, 4); gable(13, -34, 66, 30); cog(13, -43, 10.5, GOLD); arch(13, 0, 30, 28, TIMBER.darkened(0.3)); arch(13, 0, 26, 26, Color("ffc05a")); rr(2, -15, 22, 4, 1, TIMBER); box(4, -11, 3, 11, TIMBER); box(19, -11, 3, 11, TIMBER); put(17, -15.6, 0.0, 0.26); poly([-14, 0, -8, -12, -16, -20, -30, -24, 18, -24, 18, -18, 8, -12, 12, 0], IRON); put(6.4, -15, 0.3, 0.32); hammer(); put(); pane(38.4, -15, 7, 9)
	board(-54, -19, 40, 5, PLANK); for x: float in [-51, -21]: board(x, -14, 5, 14, PLANK.darkened(0.12))
	put(-45, -19, 0.28, 1.0); hammer(33); put(-23, -20.4, -0.45); poly([0, 0, 26, -3.4, 27, -9.6, 0, -9.0], SHINE); poly([0, 0, 26, -3.4, 26.2, -5.4, 0, -3.0], STEEL); for i in 8: poly([i * 3.2, -0.6 - i * 0.4, i * 3.2 + 1.7, 2.0 - i * 0.4, i * 3.2 + 3.2, -1.0 - i * 0.4], STEEL); rr(-9, -10.6, 11, 12, 3.0, Color("b5562f")); rr(-6.4, -7.6, 5.4, 6, 2.4, Color("5b2a18")); put(); cog(-12, -5.8, 6, STEEL)


## Two mugs on a barrel.
func _tavern() -> void:
	rr(-32, -24, 64, 24, 4, Color("8a5330")); rr(-32, -24, 18, 24, 4, Color("b97a46")); rr(18, -24, 14, 24, 4, Color("643619")); for i in 5: line(-20 + i * 10, -22, -21 + i * 10.4, 0, Color("5b321b"), 1.0)
	box(-33, -17, 66, 4.4, IRON); box(-33, -17, 18, 4.4, STEEL); box(-33, -4.6, 66, 4.0, IRON); box(-33, -4.6, 18, 4.0, STEEL); oval(0, -24.6, 35, 6.4, Color("5b321b")); oval(0, -26, 35, 6.4, Color("c98c52")); oval(-3, -26.6, 28, 4.4, Color("dfa869"))
	put(-14, -26, -0.13); mug(0, 0, 1.10, true); put(14, -26, 0.13); mug(0, 0, 1.10); put(); for q: Array in [[-3.0, -64.0, 2.4], [5.0, -69.0, 2.0], [0.0, -72.0, 1.4], [-8.0, -68.0, 1.4]]: dot(q[0], q[1], q[2], Color("fffdf2"))


## Shelves and an open book on a stand.
func _library() -> void:
	board(-44, -72, 88, 72, Color("8a5732")); box(-40, -68, 80, 64, Color("4a2a18")); box(-46, -74, 92, 5, Color("b97a46")); box(-46, -74, 92, 1.6, Color("e0a868")); var c := [RED, BLUE, GREEN, Color("e0a030"), PURPLE, Color("2f9a9a"), Color("d8653a")]
	for r in 3:
		var y := -49.0 + r * 21.4; var x := -38.6; var i := r * 3
		while x < 36.0: var w := 4.6 + 2.4 * Pal.hash1(i * 3.3 + r); var h := 12.6 + 4.6 * Pal.hash1(i * 5.9 + r); book(x, y, w, h, c[(i * 3 + r) % 7]); x += w + 0.5; i += 1
		board(-41, y, 82, 3.2, Color("a86c3e"))
	box(-3.4, -20, 6.8, 20, GOLD_D); box(-3.4, -20, 2.4, 20, GOLD_L); poly([-15, 0, -4, -6, 4, -6, 15, 0], GOLD_D); poly([-15, 0, -4, -6, 0, -6, -5, 0], GOLD)
	poly([-33, -20, 0, -15, 33, -20, 31, -45, 0, -39, -31, -45], Color("8c2f3a")); poly([-30, -22.4, -15, -24.4, 0, -18.4, 0, -42, -14, -47.6, -29, -46], Color("fffaf0")); poly([30, -22.4, 15, -24.4, 0, -18.4, 0, -42, 14, -47.6, 29, -46], Color("eedfbc")); line(0, -42, 0, -18.4, Color("b99a68"), 1.2)
	for i in 4: line(-25, -41.4 + i * 4.8, -5, -38.6 + i * 4.8, Color("9a86a8"), 1.5); if i != 1: line(25, -41.4 + i * 4.8, 5, -38.6 + i * 4.8, Color("9a86a8"), 1.5)


## The round steel door of the vault.
func _vault() -> void:
	stones(-46, 0, 92, 72, Color("76839c"), 9.0); box(-49, -75, 98, 6, Color("a9b5c9")); box(-49, -75, 98, 1.8, Color("dce4f0")); dot(1, -35, 34, Color("28304a")); dot(0, -36, 33, Color("5d6a86")); ring(0, -36, 30.6, Color("dfe7f3"), 2.6, PI * 0.86, PI * 1.7); ring(0, -36, 30.6, Color("39425e"), 2.6, -PI * 0.3, PI * 0.8)
	for i in 12: var d := Vector2.from_angle(i * TAU / 12) * 27.0; dot(d.x + 0.5, -36 + d.y + 0.6, 2.5, Color("333c56")); dot(d.x, -36 + d.y, 2.3, GOLD); dot(d.x - 0.7, -36.7 + d.y, 0.9, GOLD_L)
	dot(0, -36, 22.4, Color("343d58")); dot(0, -36, 21.4, Color("aab6cc")); poly([-21, -36, -15, -51, 0, -57.4, 6, -56.4, -18, -26], Color("d3dcea")); ring(0, -36, 14.8, GOLD_D, 4.4); ring(-0.4, -36.5, 14.8, GOLD, 3.0); ring(-0.4, -36.5, 15.6, GOLD_L, 1.0, PI * 0.9, PI * 1.6)
	for i in 5: var d := Vector2.from_angle(-PI / 2 + i * TAU / 5); line(0, -36, d.x * 21, -36 + d.y * 21, GOLD_D, 4.4); line(0, -36, d.x * 21, -36 + d.y * 21, GOLD, 2.6); dot(d.x * 21, -36 + d.y * 21, 3.5, GOLD_D); dot(d.x * 21 - 0.4, -36.5 + d.y * 21, 2.6, GOLD_L)
	dot(0, -36, 6.6, GOLD_D); dot(-0.4, -36.5, 5.5, GOLD); dot(-1.4, -37.6, 2.2, GOLD_L); for y: float in [-54.0, -28.0]: rr(28, y, 14, 10, 2, IRON); rr(28, y, 14, 4, 2, STEEL)
	pile(-40, 0, 5, 6.4); pile(-27, 0, 3, 6.4); pile(39, 0, 4, 6.4); coin(26, -6, 6)


# ---- clicks and raids
func _pick(l: float, hook: float) -> void:
	rr(-3.4, -4, 6.8, 26, 2.6, Color("5f3718")); rr(-3.4, -4, 2.6, 26, 1.3, Color("b57a45")); rr(-4.0, -5.4, 8.0, 3.4, 1.2, GOLD); path([0, -5, 0, -l, hook, -l - 5], IRON, 4.0); path([-0.5, -5, -0.5, -l, hook, -l - 5.4], SHINE, 2.0)
func _crowbar() -> void:
	ring(-6, -44, 17, IRON, 9.0, PI, TAU); ring(-6.6, -44.6, 17, STEEL, 6.0, PI, TAU); ring(-7.4, -45.4, 18, SHINE, 1.6, PI * 1.08, PI * 1.5); for x: float in [-23, 11]: box(x - 4, -45, 8, 8, STEEL)
	rr(-32, -40, 52, 40, 6, GOLD_D); rr(-32, -40, 50.6, 38, 6, GOLD); rr(-30, -38.6, 46, 3, 1.5, GOLD_L); box(-32, -10, 51, 3, GOLD_D); dot(-6, -23, 6.4, DARK); poly([-8.6, -21, -3.4, -21, -1.4, -8, -10.6, -8], DARK)
	put(38, -18, -0.78); _pick(41, 5); put(43, -26, -0.42); _pick(40, -5); put(); glint(-24, -33, 6)
func _luck() -> void:
	path([2, 0, 5, -14, 0, -31], Color("2f7a35"), 4.4)
	for i in 4:
		put(0, -34, PI / 4 + i * PI / 2); var c := Color("4fb04c") if i in [0, 3] else Color("3c963f"); dot(-7.4, -19, 9.6, c.darkened(0.3)); dot(7.4, -19, 9.6, c.darkened(0.3)); poly([-16, -15, 16, -15, 0, 0], c.darkened(0.3)); dot(-7, -19, 8.4, c); dot(7, -19, 8.4, c); poly([-14.4, -15.4, 14.4, -15.4, 0, -1.4], c); line(0, -3, 0, -18, c.lightened(0.4), 1.4); dot(-8.6, -21, 2.8, c.lightened(0.3))
	put(); coin(21, -13, 12); glint(-17, -55, 6)
func _guns() -> void:
	put(-10, -34); ring(-14, 0, 34, Color("5f3718"), 6.4, -1.16, 1.16); ring(-14.6, -0.6, 34, Color("c98a4c"), 3.4, -1.12, 1.12); line(-0.6, -31, -0.6, 31, Color("f2ead6"), 1.2); rr(17, -7, 6, 14, 2, Color("3b2415"))
	put(25, -10, -0.62); sword(62, 8.4); put(-32, -14, 0.98); line(0, 0, 0, -56, PLANK, 2.4); poly([0, -64, -4.6, -53, 4.6, -53], SHINE); for q: float in [2.0, -3.0, -8.0]: poly([0, q - 3, -5, q + 3, -5, q + 7, 0, q + 2, 5, q + 7, 5, q + 3], RED); put()
func _tools() -> void:
	put(-6, 0, -0.17); rr(-2.6, -52, 5.2, 52, 2, TIMBER); rr(-2.6, -52, 2, 52, 1, PLANK.lightened(0.2)); for y: float in [-20, -26]: box(-3.4, y, 6.8, 2.4, GOLD)
	path([-3, -50, -10, -56, -9, -66], GOLD_D, 4.0); path([3, -50, 10, -56, 9, -66], GOLD_D, 4.0); path([-3, -50, -10, -56, -9, -66], GOLD, 2.2); path([3, -50, 10, -56, 9, -66], GOLD, 2.2); dot(0, -62, 8.6, Color("2a78c8")); dot(-0.8, -62.8, 7.2, Color("63c0ff")); dot(-3, -65, 2.6, Color("eafaff")); put()
	poly([4, -4, 25, -9, 25, -37, 4, -32], Color("4a2f8a")); poly([46, -4, 25, -9, 25, -37, 46, -32], Color("38246e")); poly([6, -8, 25, -12, 25, -38, 6, -34], Color("fff7e2")); poly([44, -8, 25, -12, 25, -38, 44, -34], Color("e6d6b2")); line(25, -11, 25, -38, INKED, 1.2)
	draw_colored_polygon(Kit.star(Vector2(15.5, -23), 6.0, 0.45), PURPLE); for i in 4: line(29, -31 + i * 5, 40, -28.6 + i * 5, Color("9a7ac8"), 1.3)
	glint(14, -56, 5, Color("c9f0ff")); glint(-34, -48, 4, Color("c9f0ff"))
func _armor() -> void:
	put(-15, -34); poly([-20, -25, -9, -29, 0, -22, 9, -29, 20, -25, 24, -8, 18, 12, 21, 32, -21, 32, -18, 12, -24, -8], STEEL); poly([0, -22, 9, -29, 20, -25, 24, -8, 18, 12, 21, 32, 0, 32], STEEL.darkened(0.22)); poly([-20, -25, -9, -29, -5, -25, -14, -18, -16, -4, -21, -6], SHINE)
	path([-10, -27, 0, -20, 10, -27], GOLD, 3.0); line(0, -19, 0, 14, IRON, 1.4); path([-18, 13, 0, 18, 18, 13], GOLD_D, 3.6); path([-18, 12.4, 0, 17.4, 18, 12.4], GOLD, 2.0); for x: float in [-10, 10]: line(x, 18, x * 1.1, 32, IRON, 1.0)
	for q: float in [-1.0, 1.0]: oval(q * 24, -20, 9.4, 8.4, IRON, q * 0.3); oval(q * 24 - 0.8, -21, 8.2, 7.2, STEEL if q > 0 else SHINE, q * 0.3); path(bow(q * 24 - 7, -16, q * 24 + 7, -16, 3.0), GOLD, 1.8)
	put(27, -30, 0.10, 0.78); _shield(BLUE); put()


# ---- perks
func _notice() -> void:
	put(-5, -30, -0.05); fade([-22, -29, 22, -29, 22, 29, -22, 29], Color("fbefcf"), Color("dfc48c")); rr(-25, -33, 50, 7, 3.4, Color("c9a467")); rr(-25, -33, 50, 3, 1.5, Color("fff3d0")); rr(-25, 26, 50, 7, 3.4, Color("b48c50"))
	word("QUEST", 0, -17, 10, INKED, true); for i in 4: box(-16, -7 + i * 6, 32 if i < 3 else 18, 1.8, Color("a98a5c")); put(); dot(20, -13, 11.4, Color("8e2622")); dot(19.4, -13.6, 9.6, RED); draw_colored_polygon(Kit.star(Vector2(19.4, -13.6), 6.4, 0.45), Color("ffc9b8"))
func _board() -> void:
	for x: float in [-38, 34]: board(x, -52, 5, 52, TIMBER)
	board(-44, -56, 88, 44, PLANK); for x: float in [-44, 41]: box(x, -56, 3, 44, TIMBER); roof(-48, -56, 96, 10, 6, ROOF, 2)
	for i in 5: put(-27 + (i % 3) * 27, -43 + int(i / 3.0) * 20, 0.06 * (1 if i % 2 == 0 else -1)); box(-9, -8, 18, 16, Color("8a5a30")); box(-9.6, -8.8, 18, 16, PAPER); word("!", 0, -1, 10, RED, true); dot(0, -8, 1.6, RED)
	put(); ring(27, -23, 7.4, GOLD_L, 1.8); line(23, -23, 31, -23, GOLD_L, 2.2); line(27, -27, 27, -19, GOLD_L, 2.2)
func _crossed() -> void: put(-27, -8, 0.80); sword(74, 7.4); put(27, -8, -0.80); sword(74, 7.4); put(0, -33, 0.0, 0.76); _shield(RED, "crown"); put()
func _home(x: float, w: float, h: float, c: Color) -> void: timbers(x - w / 2, 0, w, h, 2); gable(x, -h, w, w * 0.62, PLASTER, c); door(x, 0, w * 0.26, h * 0.62); pane(x, -h - 3, 5, 6)
func _street() -> void: grass(-58, 116); _home(-38, 28, 24, ROOF); _home(38, 28, 24, Color("5a8f4c")); _home(0, 36, 34, RED.darkened(0.1))
func _tall() -> void:
	grass(-46, 92); stones(-24, 0, 30, 56); box(-28, -60, 38, 5, Color("c7d0de")); for i in 4: box(-28 + i * 10.4, -65, 6.4, 6, Color("a4aec0")); cone(-9, -63, 30, 17); door(-9, 0, 11, 17); for y: float in [-24, -42]: pane(-9, y, 6, 8, IRON, true)
	poly([28, -58, 43, -40, 34, -40, 34, -18, 22, -18, 22, -40, 13, -40], GOLD_D); poly([28, -55, 39.6, -41.4, 32.6, -41.4, 32.6, -19.4, 23.4, -19.4, 23.4, -41.4, 16.4, -41.4], GOLD_L)
func _moving() -> void:
	grass(-48, 96); _home(-20, 34, 27, ROOF); _home(20, 34, 27, ROOF); put(0, -17, 0.0, 0.56); _shield(GREEN, "tick"); put()
