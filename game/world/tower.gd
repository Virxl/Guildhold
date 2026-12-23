class_name Tower extends Art
## This week's target: a train, a bank, a coach, a bridge, a riverboat or a mine. What the gang needs for the job piles up beside it.

const TOPS := {train = 62.0, bank = 82.0, coach = 58.0, bridge = 104.0, boat = 84.0, mine = 106.0}
## Where the safe is, and so where it blows.
const MOUTHS := {train = Vector2(55, -17), bank = Vector2(0, -15), coach = Vector2(2, -26), bridge = Vector2(27, -54), boat = Vector2(6, -22), mine = Vector2(40, -14)}
var shape := "train"
var built := 0.0          # 0 to 1: how much is ready
var grade := 0            # 0 to 10
var finished := false     # blown open
var seed_ := 1.0
var close := false: set = _close        # seen from near by, soft edges would be a blur
func _close(on: bool) -> void: if on != close: close = on; queue_redraw()
func line(x1: float, y1: float, x2: float, y2: float, c: Color, w := 2.0) -> void: draw_line(Vector2(x1, y1), Vector2(x2, y2), c, w, not close)
func dot(x: float, y: float, r: float, c: Color) -> void: draw_circle(Vector2(x, y), r, c, true, -1.0, not close)
func ring(x: float, y: float, r: float, c: Color, w := 2.0, a := 0.0, b := TAU) -> void: draw_arc(Vector2(x, y), r, a, b, 28 if not close else 48, c, w, not close)
var hoist: Hoist
var lamps: Node2D


func _ready() -> void:
	lamps = Node2D.new(); add_child(lamps); hoist = Hoist.new(); add_child(hoist)


func top() -> float: return TOPS.get(shape, 80.0)
func mouth() -> Vector2: return MOUTHS.get(shape, Vector2(0, -20))


func show_state(s: String, progress: float, stage: int, done: bool, n: int) -> void:
	var p := 1.0 if done else snappedf(clampf(progress, 0.0, 1.0), 0.02)
	if s == shape and is_equal_approx(p, built) and stage == grade and done == finished and lamps.get_child_count() > 0: return
	shape = s; built = p; grade = stage; finished = done; seed_ = 20.0 + n
	for c in lamps.get_children(): c.queue_free()
	match shape:
		"train", "bridge": var up := -44.0 if shape == "bridge" else 0.0; var k := 0.62 if shape == "bridge" else 1.0; var ox := 0.0 if shape == "bridge" else 12.0; lamps.add_child(Pal.glow(Vector2(ox - 79 * k, up - 35 * k), 34 * k, Color("ffd98a"), 0.8)); lamps.add_child(Pal.glow(Vector2(ox - 26 * k, up - 32 * k), 22 * k, Pal.EMBER, 0.4))
		"bank": for x: float in [-26, 26]: lamps.add_child(Pal.glow(Vector2(x, -18), 28, Pal.EMBER, 0.40))
		"coach": lamps.add_child(Pal.glow(Vector2(-20, -33), 18, Pal.EMBER, 0.7))
		"boat": for x: float in [-44, -10, 24]: lamps.add_child(Pal.glow(Vector2(x, -44), 26, Pal.EMBER, 0.42))
		"mine": lamps.add_child(Pal.glow(Vector2(-34, -24), 30, Pal.EMBER, 0.4)); lamps.add_child(Pal.glow(Vector2(29, -28), 22, Pal.EMBER, 0.6))
	if done: lamps.add_child(Pal.glow(mouth() + Vector2(0, 4), 40, Color("ffbf4a"), 0.75))
	hoist.kind = shape; hoist.queue_redraw(); queue_redraw()


func _draw() -> void:
	match shape:
		"train": _rails(-86, 150, 0); _train(12, 0, 1.0)
		"bank": _bank()
		"coach": _coach()
		"bridge": _bridge()
		"boat": _boat()
		"mine": _mine()
	if finished: _scorch(mouth())
	_gear()


func _scorch(m: Vector2) -> void:
	for i in 9: var a := i * TAU / 9.0 + seed_; var r := 11.0 + 6.0 * Pal.hash1(i * 3.3 + seed_); dot(m.x + cos(a) * r, minf(m.y + sin(a) * r * 0.8, -1.5), 3.2 + 2.4 * Pal.hash1(i * 7.1), Color(0.09, 0.04, 0.04, 0.42))
	for i in 7: line(m.x - 16 + i * 6.5, -1.0, m.x - 12 + i * 6.8, -2.6 - 2.0 * Pal.hash1(i * 1.9), Color("5a3724"), 1.8)


func _rails(a: float, b: float, y: float) -> void:
	var x := a
	while x < b: box(x, y - 0.4, 5.4, 2.8, Color("4c3123")); x += 9.0
	box(a, y - 1.6, b - a, 1.6, Color("6d6568")); box(a, y - 1.6, b - a, 0.5, Color("c9b8ac"))


func _wheel(x: float, y: float, r: float, c: Color) -> void:
	dot(x, y, r, Color("1d1516")); ring(x, y, r - 0.8, c, 1.5)
	for i in 5: line(x - cos(i * PI / 5) * (r - 1), y - sin(i * PI / 5) * (r - 1), x + cos(i * PI / 5) * (r - 1), y + sin(i * PI / 5) * (r - 1), c, 0.9)
	dot(x, y, r * 0.24, Color("d8ae5c"))


## An engine, its tender and the express car with the safe. It faces left.
func _train(ox: float, oy: float, k: float) -> void:
	home = Transform2D(0.0, Vector2(k, k), 0.0, Vector2(ox, oy)); draw_set_transform_matrix(home)
	var iron := Color("2f2a2e"); var lit := Color("57494b"); var brass := Color("d8ae5c"); var red := Color("9a3527"); var car := Color("7d3a2a")
	# cowcatcher, boiler, chimney
	poly([-93, -2.4, -76, -13, -74, -13, -74, -2.4], Color("7a2c20"))
	for i in 5: line(-91 + i * 3.6, -2.6, -75.5, -12.6 + i * 0.4, Color("c2553a"), 0.8)
	box(-78, -13.5, 60, 3.4, Color("4a3a36")); box(-75, -31, 42, 16.4, iron); box(-75, -31, 42, 4.0, lit); box(-75, -29.2, 42, 1.2, Color("8c7670"))
	for x: float in [-66, -55, -44]: box(x, -31, 1.4, 16.4, brass)
	dot(-75, -23, 8.0, Color("231d20")); ring(-75, -23, 7.0, brass, 1.0); dot(-75, -23, 2.0, brass)
	poly([-71, -31, -70.4, -42, -74.5, -51, -61.5, -51, -65.6, -42, -65, -31], iron); poly([-71, -31, -70.4, -42, -74.5, -51, -70.5, -51, -68.5, -42, -68.5, -31], lit); box(-75.5, -53, 15, 2.4, Color("6a5450"))
	box(-83, -39, 7, 8, Color("3a2d2a")); box(-84, -37.6, 3, 5.4, Color("ffe9ac")); poly([-54, -31, -53, -37, -51, -39, -48, -39, -46, -37, -45, -31], brass); poly([-54, -31, -53, -37, -51, -39, -50, -39, -50.6, -31], brass.lightened(0.3)); line(-59, -31, -59, -36, brass, 1.2); poly([-61.4, -34, -60.4, -38, -57.6, -38, -56.6, -34], brass)
	# cab
	box(-34, -40, 19, 28, red); box(-34, -40, 4, 28, red.lightened(0.14)); box(-37, -43, 25, 3.6, Color("4b2219")); box(-37, -43, 25, 1.0, Color("8a4a38")); window(-29.5, -36, 9, 10); box(-34, -20, 19, 1.0, brass)
	# tender
	poly([-12, -24, 7, -24, 6, -9, -11, -9], iron); poly([-12, -24, 7, -24, 6.8, -21.4, -11.8, -21.4], lit)
	for i in 4: dot(-8.4 + i * 4.2, -24.6, 3.0, Color("1a1416")); box(-9, -18, 13, 5.6, red.darkened(0.15)); box(-13, -10, 22, 2.4, Color("4a3a36"))
	for x: float in [-70, -62]: _wheel(x, -5.6, 4.4, Color("a8432f"))
	for x: float in [-47, -29]: _wheel(x, -8.6, 7.6, Color("a8432f"))
	line(-66, -10, -29, -7.6, Color("b9a89c"), 1.6)
	for x: float in [-8, 3]: _wheel(x, -5.0, 4.0, Color("a8432f"))
	# the express car
	box(12, -36, 68, 27, car); box(12, -36, 68, 2.0, car.lightened(0.18)); box(10, -40, 72, 4.4, Color("43221b")); box(10, -40, 72, 1.1, Color("8a5444")); box(16, -42.6, 60, 2.8, Color("552b21"))
	for i in 17: line(16 + i * 4, -33.6, 16 + i * 4, -10, car.darkened(0.16), 0.7)
	box(18, -33, 56, 5.4, Color("2d1a14")); box(18.6, -32.4, 54.8, 4.2, Color("e0b868")); sign_text("EXPRESS", 46, -28.9, 50, 4.4)
	for x: float in [17, 65]: window(x, -24.4, 7.4, 8.2)
	if finished: box(33, -26, 21, 17, Color("170b09")); poly([33, -26, 27, -28, 24, -10, 31, -8], car.darkened(0.3)); safe(38, -9, 12, 13, true)
	else: box(33, -26, 21, 17, car.darkened(0.30)); draw_rect(Rect2(33, -26, 21, 17), car.lightened(0.18), false, 1.0); line(43.5, -26, 43.5, -9, car.lightened(0.10), 0.9); line(34, -10, 43, -25, car.darkened(0.05), 0.9); line(53, -10, 44, -25, car.darkened(0.05), 0.9); box(41.4, -18.6, 4.4, 4.6, brass)
	box(10, -9.4, 72, 2.6, Color("4a3a36"))
	for x: float in [20, 30, 62, 72]: _wheel(x, -4.8, 3.9, Color("8a5444"))
	home = Transform2D.IDENTITY; draw_set_transform_matrix(home)


## Brick, with stone corners and a clock. The door is the way in.
func _bank() -> void:
	var brick := Color("9c4d38"); var stone := Color("dcc29a"); box(-50, -58, 106, 58, brick.darkened(0.42)); box(-46, -68, 92, 68, brick)
	for r in 17:
		var y := -4.0 * r; line(-46, y, 46, y, brick.darkened(0.16), 0.6)
		for i in 12: var x := -46.0 + i * 8 + (4.0 if r % 2 == 0 else 0.0); if x < 45: line(x, y, x, y - 4, brick.darkened(0.14), 0.5)
	box(22, -68, 24, 68, Color(0.12, 0.03, 0.05, 0.20)); box(-46, -68, 10, 68, Color(1, 0.8, 0.6, 0.07))
	box(-50, -71, 100, 5, stone); box(-50, -71, 100, 1.4, stone.lightened(0.3)); box(-50, -66.4, 100, 1.2, stone.darkened(0.4)); poly([-26, -71, 0, -84, 26, -71], stone); poly([-20, -72, 0, -81.6, 20, -72], brick.darkened(0.1)); dot(0, -75.4, 3.8, Color("f6ead0")); line(0, -75.4, 0, -78, Color("2d1a14"), 0.7); line(0, -75.4, 1.9, -74.8, Color("2d1a14"), 0.7)
	box(-36, -62, 72, 12, Color("2d1a14")); box(-35, -61, 70, 10, Color("ead3a2")); sign_text("BANK", 0, -52.6, 60, 9.0)
	for x: float in [-37, -21, 11, 27]:
		box(x - 1.4, -46.6, 12.8, 16.4, stone.darkened(0.12)); window(x, -45, 10, 13)
		for i in 3: line(x + 2.5 + i * 2.5, -45, x + 2.5 + i * 2.5, -32, Color("2a2022"), 0.7)
	for x: float in [-38, 24]:
		box(x - 1.4, -25.4, 16.8, 18.4, stone.darkened(0.12)); window(x, -24, 14, 15.6)
		for i in 4: line(x + 2.8 + i * 2.8, -24, x + 2.8 + i * 2.8, -8.6, Color("2a2022"), 0.8)
	for x: float in [-17, 12.4]: box(x, -28, 4.6, 28, stone); box(x, -28, 1.4, 28, stone.lightened(0.25)); box(x - 1, -29.6, 6.6, 2.4, stone.lightened(0.1)); box(x - 1, -2.6, 6.6, 2.6, stone.darkened(0.1))
	box(-20, -33, 40, 4, stone); box(-20, -33, 40, 1, stone.lightened(0.3))
	if finished: box(-12, -28, 24, 28, Color("170b09")); poly([-12, -28, -19, -25, -22, 2, -12, 0], Color("5d3826")); safe(-6, -1, 14, 17, true)
	else: box(-12, -28, 24, 28, Color("20120e")); poly([-11, -26.6, -0.6, -26.6, -0.6, 0, -11, 0], Color("6f4129")); poly([0.6, -26.6, 11, -26.6, 11, 0, 0.6, 0], Color("5f3723"))
	for x: float in [-9.4, 2.2]: draw_rect(Rect2(x, -24, 7, 9), Color("3f2418"), false, 0.8); draw_rect(Rect2(x, -12.6, 7, 9.6), Color("3f2418"), false, 0.8)
	box(-24, -2, 48, 2.6, stone.darkened(0.2)); box(-60, -1.4, 122, 1.8, Color("8d6443"))


func _spokes(x: float, r: float) -> void:
	for i in 6: line(x - cos(i * PI / 6) * r, -r - sin(i * PI / 6) * r, x + cos(i * PI / 6) * r, -r + sin(i * PI / 6) * r, Color("d8ae5c"), 1.3)
	ring(x, -r, r - 0.6, Color("e4bd6c"), 2.4); ring(x, -r, r + 0.5, Color("3a2a26"), 1.0); dot(x, -r, 2.4, Color("7a2c20"))


## A stagecoach and four horses, stopped where the road is narrow.
func _coach() -> void:
	for q: Array in [[74, 58, "8a5442"], [96, 40, "7a4838"]]: var c := Color(q[2]); poly([q[0] - 34, 0, q[0] - 26, -q[1] * 0.5, q[0] - 12, -q[1] * 0.9, q[0] + 6, -q[1], q[0] + 22, -q[1] * 0.7, q[0] + 38, 0], c); poly([q[0] - 34, 0, q[0] - 26, -q[1] * 0.5, q[0] - 12, -q[1] * 0.9, q[0] + 6, -q[1], q[0] - 4, -q[1] * 0.55, q[0] - 10, 0], c.lightened(0.16)); line(q[0] - 20, -q[1] * 0.4, q[0] + 24, -q[1] * 0.36, c.darkened(0.16), 1.2)
	cactus(62, 0, 40, Color("5d6b45"))
	var red := Color("a03a28")
	for q: Array in [[-54, -3, 0.98, "6a4230"], [-84, -3, 0.96, "3d2c28"]]: horse(q[0], q[1], q[2], Color(q[3]), -1, false)
	for q: Array in [[-48, 0, 1.04, "8f5c3a"], [-79, 0, 1.02, "5b3626"]]: horse(q[0], q[1], q[2], Color(q[3]), -1, false)
	line(-24, -14, -92, -16, Color("4b2d1c"), 1.2); line(-20, -34, -72, -28, Color("2f1d14"), 0.7); line(-20, -34, -101, -27, Color("2f1d14"), 0.7)
	poly([-20, -16, -24, -27, -20, -44, 25, -44, 29, -27, 24, -14, -10, -12], red); poly([-20, -16, -24, -27, -20, -44, -12, -44, -15, -27, -12, -13], red.lightened(0.14)); poly([14, -44, 25, -44, 29, -27, 24, -14, 16, -13.4, 19, -27], red.darkened(0.2)); line(-23, -28, 28, -28, Color("e4bd6c"), 1.0)
	box(-23, -46, 51, 2.8, Color("4b2219")); box(-14, -52, 16, 6, Color("6b4630")); box(-14, -52, 16, 1.4, Color("9b6f48")); box(5, -50.4, 13, 4.4, Color("8a5a38")); line(-20, -49, 25, -49, Color("d8ae5c"), 0.8)
	window(-17, -40, 8.4, 10); window(14, -40, 8.4, 10); sign_text("STAGE LINE", 2, -22.4, 30, 4.0, Color("f0d08a"))
	if finished: box(-4.6, -41, 14, 25, Color("170b09")); poly([-4.6, -41, -11, -43, -12, -14, -4.6, -16], red.darkened(0.25)); safe(-2, -16.4, 9, 9, true)
	else: draw_rect(Rect2(-4.6, -41, 14, 25), Color("e4bd6c"), false, 0.9); window(-2.4, -39, 9.6, 9.4)
	poly([-24, -30, -34, -30, -35, -26, -24, -20], Color("5b321d")); box(-33, -37, 9, 7, Color("5b321d")); poly([24, -34, 35, -32, 34, -18, 24, -16], Color("4b2d1c")); box(-22, -13.6, 46, 2.4, Color("4b2d1c")); box(-23, -35, 3, 4, Color("ffe9ac")); _spokes(-14, 8.0); _spokes(20, 11.0)


## A trestle over a dry river, and the payroll train stopped on it.
func _bridge() -> void:
	var a := Color("7a5236"); var b := Color("59392a"); poly([-140, 0, -118, -43, -104, -43, -92, -26, -80, 0], Color("8a5442")); poly([-140, 0, -118, -43, -112, -43, -116, -20, -118, 0], Color("a8694f")); poly([80, 0, 92, -28, 104, -43, 122, -43, 144, 0], Color("6f4236"))
	for i in 7:
		var x := -84.0 + i * 28; line(x, -43, x - 7, 0, a if i % 2 == 0 else a.lightened(0.05), 3.2); line(x, -43, x + 7, 0, b, 3.2); line(x - 3, -28, x + 3, -28, a, 2.0); line(x - 5, -13, x + 5, -13, a, 2.0)
		if i < 6: line(x + 2, -40, x + 24, -3, b, 1.5); line(x + 26, -40, x + 4, -3, b.lightened(0.06), 1.5)
	box(-120, -43, 240, 4.4, a.lightened(0.12)); box(-120, -39, 240, 1.2, b.darkened(0.2)); _rails(-120, 120, -43.6); _train(0, -44, 0.62)


## A river steamer with two chimneys and a wheel at the back.
func _boat() -> void:
	var white := Color("eadcc2"); var w2 := white.darkened(0.2); poly([-94, -9, 150, -9, 150, 6, -98, 6], Color("4d5a62"))
	for i in 21: line(-90 + i * 11.4, -6 + (i % 4) * 2.9, -82 + i * 11.4, -6 + (i % 4) * 2.9, Color("e8a877", 0.6), 0.9)
	for x: float in [-46, -34]: box(x, -88, 5, 34, Color("2f2a2e")); box(x, -88, 1.6, 34, Color("5f5352")); poly([x - 2, -88, x - 0.4, -92, x + 5.4, -92, x + 7, -88], Color("2f2a2e")); box(x, -72, 5, 1.6, Color("d8ae5c"))
	dot(84, -19, 20, Color("4b2219"))
	for i in 8: var v := Vector2.from_angle(i * TAU / 8 + 0.2); line(84, -19, 84 + v.x * 19, -19 + v.y * 19, Color("c2553a"), 2.0); var e := Vector2(84, -19) + v * 17.5; line(e.x - v.y * 5, e.y + v.x * 5, e.x + v.y * 5, e.y - v.x * 5, Color("e07a52"), 2.4)
	ring(84, -19, 18.5, Color("a8432f"), 1.6); poly([-84, -14, -70, -5, 78, -5, 82, -14], Color("7a2c20")); poly([-84, -14, -70, -5, -40, -5, -46, -14], Color("a8432f")); box(-84, -16, 168, 2.6, white)
	for r in 2:
		var y := -16.0 - r * 21; var l := -62.0 + r * 10; var w := 130.0 - r * 26; box(l, y - 18, w, 18, white.darkened(0.06 * r)); box(l + w * 0.7, y - 18, w * 0.3, 18, Color(0.3, 0.12, 0.10, 0.18))
		for i in int(w / 13): if r == 1 or i < 4 or i > 6: window(l + 5 + i * 13, y - 14, 5.4, 8)
		box(l - 7, y - 20.4, w + 14, 2.6, Color("a8432f"))
		for i in int((w + 14) / 9.6) + 1: box(l - 7 + i * 9.6, y - 18, 0.9, 18, w2); box(l - 7, y - 6, w + 14, 0.9, w2)
		for i in int((w + 12) / 3): line(l - 6 + i * 3.0, y - 6, l - 6 + i * 3.0, y, Color(w2, 0.8), 0.5)
	box(-22, -72, 32, 14, white); window(-18, -69, 7, 7); window(-8, -69, 7, 7); window(2, -69, 6, 7); box(-26, -74.6, 40, 3, Color("a8432f")); line(60, -58, 60, -80, w2, 1.0); poly([60, -80, 74, -77, 60, -73], Color("a8432f"))
	box(12, -34, 44, 6, Color("2d1a14")); box(12.7, -33.4, 42.6, 4.8, Color("ead3a2")); sign_text("RIVER QUEEN", 34, -29.4, 40, 4.8)
	if finished: box(-3, -34, 18, 18, Color("170b09")); poly([-3, -34, -10, -36, -11, -15, -3, -16], w2); safe(0, -16.4, 12, 12, true)
	else: box(-3, -34, 14, 18, Color("7a4a34")); draw_rect(Rect2(-3, -34, 14, 18), Color("4b2d1c"), false, 0.9); line(4, -34, 4, -16, Color("4b2d1c"), 0.8)


## The headframe over the shaft, the company office, and the shed where the silver waits.
func _mine() -> void:
	poly([-120, 0, -96, -34, -62, -56, -30, -74, 8, -70, 40, -54, 78, -40, 112, 0], Color("8a5442")); poly([-120, 0, -96, -34, -62, -56, -30, -74, -36, -44, -58, -22, -66, 0], Color("a2654c")); line(-80, -30, 60, -36, Color("754636"), 1.4); line(-60, -48, 40, -50, Color("754636"), 1.2)
	var a := Color("7a5236"); var b := Color("59392a")
	for q: Array in [[-10, -4], [16, 4]]: line(q[0], 0, q[1], -98, a, 3.4)
	line(-44, 0, -4, -96, b, 3.4)
	for i in 4: var y := -18.0 - i * 21; var u := -y / 98.0; line(-10 + u * 6, y, 16 - u * 12, y, a, 2.2); line(-10 + u * 6, y, 16 - (u + 0.2) * 12, y - 20, b, 1.4)
	box(-9, -101, 20, 4, a.lightened(0.14)); ring(1, -98, 8.0, Color("2f2a2e"), 2.4)
	for i in 4: line(1 - cos(i * PI / 4) * 7, -98 - sin(i * PI / 4) * 7, 1 + cos(i * PI / 4) * 7, -98 + sin(i * PI / 4) * 7, Color("4a3a36"), 1.0); line(8, -98, 5, 0, Color("241a1a"), 0.8); line(-6, -100, -46, -28, Color("241a1a"), 0.8)
	home = Transform2D(0.0, Vector2(-46, 0)); draw_set_transform_matrix(home); shopfront(38, 40, Color("8f6446"), "MINING CO.", true, false); home = Transform2D.IDENTITY; draw_set_transform_matrix(home)
	var shed := Color("7d5a44"); box(22, -34, 44, 34, shed)
	for i in 11: line(22 + i * 4, -34, 22 + i * 4, 0, shed.darkened(0.16), 0.7); poly([18, -34, 44, -47, 70, -34], Color("5a3329")); poly([18, -34, 44, -47, 44, -43, 25, -34], Color("7d4a3a")); box(27, -31, 34, 5.4, Color("ead3a2")); sign_text("SILVER", 44, -26.8, 30, 4.8)
	if finished: box(32, -24, 18, 24, Color("170b09")); poly([32, -24, 25, -26, 23, 2, 32, 0], shed.darkened(0.3)); safe(35, -0.6, 12, 14, true)
	else: box(32, -24, 18, 24, shed.darkened(0.34)); line(33, -1, 49, -23, shed.darkened(0.1), 1.0); line(49, -1, 33, -23, shed.darkened(0.1), 1.0); draw_rect(Rect2(32, -24, 18, 24), shed.lightened(0.14), false, 1.0)
	box(66, -1.4, 60, 1.4, Color("9b8c86")); poly([78, -14, 100, -14, 97, -4, 81, -4], Color("4a3f42")); poly([79, -14, 84, -19, 92, -18, 99, -14], Color("c4bcc4"))
	for x: float in [83, 95]: dot(x, -3, 2.8, Color("231d20"))


## What the gang has brought so far. Each thing appears when enough of the work is done.
func _gear() -> void:
	if finished: return
	var x0 := {train = 100.0, bank = 62.0, coach = 36.0, bridge = 84.0, boat = 96.0, mine = 68.0}[shape] as float
	if built >= 0.12: crate(x0 - 4, 6, 15, 10); sign_text("TNT", x0 + 3.5, 1.4, 11, 5.0, Color("7a1f14"))
	if built >= 0.30: barrel(x0 + 18, 6.5, 0.95); line(x0 + 18, -5, x0 + 23, -9, Color("d9c08c"), 0.9)
	if built >= 0.48:
		crate(x0 - 1, -4, 11, 7.6, Color("a87a50"))
		for i in 3: box(x0 + 1.4 + i * 2.6, -15.4, 1.8, 4.2, Color("b23c28"))
	if built >= 0.64: ring(x0 + 32, 3.4, 4.2, Color("d9c08c"), 1.5); ring(x0 + 32, 2.6, 4.0, Color("b99c66"), 1.3); line(x0 + 36, 3, x0 + 41, 6, Color("d9c08c"), 1.2)
	if built >= 0.80: line(x0 + 34, 5, x0 + 34, -9, Pal.WOOD_L, 2.0); line(x0 + 58, 5, x0 + 58, -9, Pal.WOOD_L, 2.0); line(x0 + 32, -8, x0 + 60, -8, Pal.WOOD_L, 2.0); horse(x0 + 48, 7, 0.96, Color("7a4a30"), -1)


## The smoke of the engine or the works: the only thing about the target that moves all week.
class Hoist extends Node2D:
	var motion := true
	var kind := "": set = _set_kind
	func _set_kind(k: String) -> void:
		if k == kind: return
		kind = k
		for c in get_children(): c.queue_free()
		var at: Array = {train = [Vector2(-56, -49), 58, 96], bridge = [Vector2(-42, -75), 38, 64], boat = [Vector2(-38, -90), 46, 80], mine = [Vector2(-34, -44), 26, 46]}.get(k, [])
		if not at.is_empty(): add_child(Pal.plume(at[0], at[1], at[2], Color(0.99, 0.90, 0.84, 0.95)))
