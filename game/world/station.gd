class_name Station extends Art
## One business of the gang in the hideout. The small ones stand by the road, the big ones rise behind them.

var k := 0
var spin: Node2D
var bob: Node2D
var flick: Array[Node2D] = []
var t := 0.0
var motion := true


func setup(index: int) -> Station:
	k = index; t = index * 1.7; add_child(Pal.shadow(Vector2(1, 0.5), 78, 10))
	match k:
		1: spin = Wheel.new().make(10, 8, Pal.WOOD_L); spin.position = Vector2(-12, -10); add_child(spin); var w := Wheel.new().make(10, 8, Pal.WOOD_L); w.position = Vector2(14, -10); add_child(w); spin = null
		2: add_child(Pal.glow(Vector2(0, -34), 40, Pal.EMBER, 0.42))
		3: add_child(Pal.plume(Vector2(-13, -40), 34, 46)); add_child(Pal.glow(Vector2(-13, -6), 34, Color("ff8a3c"), 0.6)); add_child(Pal.fire(Vector2(-13, 0), 15, 11))
		4: add_child(Pal.plume(Vector2(17, -60), 52, 62)); add_child(Pal.glow(Vector2(-6, -11), 52, Color("ff7a34"), 0.62)); add_child(Pal.fire(Vector2(-6, -4), 16, 16))
		7: _pulse(Vector2(0, -14), 44, Pal.EMBER, 0.32)
		8: _pulse(Vector2(0, -14), 60, Pal.EMBER, 0.50)
		9: _pulse(Vector2(0, -12), 44, Pal.EMBER, 0.32)
		10: _pulse(Vector2(28, -66), 13, Color("ffe9a8"), 0.7)
		11: spin = Wheel.new().make(12, 12, Color("e6d8c0"), true); spin.position = Vector2(29, -58); add_child(spin)
		13: _pulse(Vector2(0, -40), 66, Pal.EMBER, 0.36)
		14: add_child(Pal.glow(Vector2(0, -12), 40, Pal.EMBER, 0.55))
		15: _pulse(Vector2(0, -50), 90, Color("ffb454"), 0.62)
		16: bob = Pump.new(); bob.position = Vector2(-22, -22); add_child(bob)
		17: _pulse(Vector2(0, -20), 60, Pal.EMBER, 0.34)
		18: _pulse(Vector2(0, -30), 60, Pal.EMBER, 0.34)
		19: add_child(Pal.plume(Vector2(-25, -44), 34, 66, Color(0.96, 0.82, 0.74, 0.7))); _pulse(Vector2(-33, -26), 30, Color("ffe9a8"), 0.8); _pulse(Vector2(12, -62), 60, Pal.EMBER, 0.4)
	return self


func _pulse(at: Vector2, r: float, c: Color, s: float) -> void:
	var g := Pal.glow(at, r, c, s); add_child(g); flick.append(g); g.set_meta("s", s)


func _process(d: float) -> void:
	if not motion: return
	t += d
	if spin: spin.rotation += d * 0.8
	if bob: bob.rotation = 0.16 * sin(t * 1.4)
	for g in flick: g.modulate.a = (g.get_meta("s") as float) * ((0.30 + 0.70 * float(fmod(t * 2.0 + sin(t * 3.7), 1.0) > 0.4)) if k == 10 else (0.84 + 0.16 * sin(t * 1.3)))


func _draw() -> void:
	var W := Pal.WOOD; var D := Pal.WOOD_D; var L := Pal.WOOD_L
	match k:
		0:        # the first thing you touch, so the brightest thing in the hideout
			box(-34, -20, 40, 20, Color("a9713f")); box(-34, -20, 40, 2, Color("e0a862")); poly([-36, -20, -32, -29, 4, -29, 8, -20], Color("c98a4e")); poly([-36, -20, -32, -29, -8, -29, -9, -20], Color("e3a964"))
			for x: float in [-30.0, -3.0]: box(x, -28.6, 4.6, 28.6, Color("4a4146")); box(x, -28.6, 1.2, 28.6, Color("857980"))
			box(-19, -23, 10, 9, Color("f2cd76")); dot(-14, -19.6, 1.5, Color("3a241a")); box(-14.6, -19.4, 1.2, 3.4, Color("3a241a")); draw_rect(Rect2(-34, -20, 40, 20), Color("4b2d1c"), false, 1.0)
			crate(10, 0, 18, 13, Color("a87a50")); crate(13, -13, 13, 9, Color("bd8c5c")); line(10, -2, 31, -34, Color("8f8589"), 2.6); line(30.4, -33.4, 35.4, -33.6, Color("8f8589"), 2.6); line(10.6, -2.6, 30.6, -33, Color("d6ccd0"), 0.8)
		1:        # a covered wagon
			poly([-28, -12, 28, -12, 31, -24, -31, -24], Color("8a5a38")); line(-31, -24, 31, -24, L.lightened(0.1), 2); line(-30, -18, 30, -18, D, 1)
			var v := PackedVector2Array([Vector2(-30, -24)])
			for i in 13: var a := PI + i * PI / 12; v.append(Vector2(cos(a) * (33.0 if i in [0, 12] else 31.0), -28 + sin(a) * 25)); 
			v.append(Vector2(30, -24)); draw_colored_polygon(v, Color("e6d3b0"))
			for x: float in [-17, 0, 17]: draw_arc(Vector2(x * 0.96, -26), 22.0, PI * 1.24, PI * 1.76, 8, Color("b89f78"), 1.0, true); line(x, -47 + absf(x) * 0.24, x, -24, Color("c9b28c"), 0.9)
			poly([17, -24, 20, -44, 28, -38, 30, -24], Color("c4ad86")); line(28, -14, 40, -9, L, 2.2)
		2:        # a card table under canvas
			line(-30, 0, -30, -36, W, 2.6); line(30, 0, 30, -36, W, 2.6); poly([-37, -33, 0, -56, 37, -33], Color("d9c096")); poly([-37, -33, 0, -56, 0, -47, -26, -33], Color("eddcb8"))
			for i in 7: poly([-37 + i * 10.6, -33.4, -26.6 + i * 10.6, -33.4, -31.6 + i * 10.6, -28.6], Color("a8452f") if i % 2 == 0 else Color("e6d3b0"))
			box(-4, -13, 8, 13, D); poly([-24, -15, -18, -19, 18, -19, 24, -15], Color("4f7a4c")); box(-24, -15, 48, 3, Color("6b4630"))
			for q: Array in [[-12, 0.2], [-4, -0.2], [6, 0.1]]: poly([q[0], -17, q[0] + 4, -18.4, q[0] + 7, -16.6, q[0] + 3, -15.6], Color("f6ead0"))
			for i in 3: box(12 + i * 0.2, -20.4 - i * 1.3, 5, 1.2, [Color("c2553a"), Color("e4bd6c"), Color("c2553a")][i]); barrel(-27, 0, 0.8); barrel(28, 0, 0.8); line(0, -46, 0, -38, D, 1.0); box(-2.2, -38, 4.4, 5, Color("ffe9ac"))
		3:        # a copper still
			box(-24, -9, 22, 9, Color("5c4238")); box(-18, -7, 10, 7, Color("1b0f0c")); poly([-24, -9, -26, -22, -20, -32, -6, -32, 0, -22, -2, -9], Color("b9693c")); poly([-24, -9, -26, -22, -20, -32, -15, -32, -19, -20, -17, -9], Color("e39a62")); poly([-19, -32, -15, -40, -11, -40, -7, -32], Color("a85c34")); draw_polyline(PackedVector2Array([Vector2(-13, -40), Vector2(-8, -45), Vector2(8, -42), Vector2(12, -30)]), Color("d98a52"), 2.6, true)
			barrel(12, 0, 1.5)
			for i in 4: line(6, -20 - i * 2.6, 18, -21 - i * 2.6, Color("d98a52"), 1.3); line(17, -7, 24, -5, Color("d98a52"), 1.8)
			for i in 3: poly([23 + i * 5, 0, 23 + i * 5, -5, 24.4 + i * 5, -8, 26 + i * 5, -8, 27.4 + i * 5, -5, 27.4 + i * 5, 0], Color("cbb79c").darkened(0.08 * i))
		4:        # a smelter
			masonry(17, 0, 17, 13, 60, 7.0, Color("a0604a")); masonry(-6, 0, 44, 40, 26, 9.0, Color("8a5846")); poly([-34, -24, -27, -40, 14, -40, 16, -24], Color("5a3329")); line(-27, -40, 14, -40, Color("935843"), 2); poly([-17, 0, -17, -14, -6, -20, 5, -14, 5, 0], Color("1d0f0c"))
			for i in 3: for j in 3 - i: poly([22 + j * 6 + i * 3, -i * 4.0, 23 + j * 6 + i * 3, -3.6 - i * 4.0, 26.6 + j * 6 + i * 3, -3.6 - i * 4.0, 27.6 + j * 6 + i * 3, -i * 4.0], Color("ddd4d0").darkened(0.10 * ((i + j) % 2)))
		5:        # horses behind a fence
			horse(-14, -4, 1.02, Color("8f5c3a"), 1, false); horse(15, -5, 0.98, Color("4b342c"), -1, false)
			for x: float in [-37, -13, 12, 36]: box(x - 1.4, -21, 2.8, 21, L); box(x - 1.4, -21, 0.9, 21, L.lightened(0.2))
			for y: float in [-17.0, -9.0]: line(-38, y, 37, y + 1, L.darkened(0.1), 2.4); line(-38, y - 0.7, 37, y + 0.3, L.lightened(0.16), 0.7)
			poly([19, 0, 22, -7, 32, -7, 35, 0], Color("d8b060")); line(21, -4, 33, -4, Color("8a6b45"), 1.0)
		6:        # a printing press, notes drying on a line
			line(-34, 0, -34, -44, W, 2.4); line(35, 0, 35, -44, W, 2.4); line(-34, -42, 35, -42, Color("d9c08c"), 0.9)
			for i in 5: box(-29 + i * 12.6, -41.6, 9, 5.6, Color("cbd6a4")); box(-27 + i * 12.6, -40.4, 5, 3.2, Color("7e9862"))
			box(-20, -8, 38, 4, W)
			for x: float in [-18, 13]: box(x, -4, 3, 4, D)
			for x: float in [-13, 8]: box(x, -34, 4, 27, Color("3a3032")); box(x, -34, 1.2, 27, Color("7a6a68"))
			box(-15, -37, 29, 4.4, Color("3a3032")); box(-15, -37, 29, 1.2, Color("7a6a68")); line(-0.6, -34, -0.6, -22, Color("b9a89c"), 3); box(-8, -22, 15, 3.4, Color("57494b")); line(0, -28, 22, -32, Color("b9a89c"), 1.8); dot(22, -32, 2, Color("a8452f")); box(-9, -11, 17, 3, Color("e6e2b8"))
			for i in 3: box(21, -3.4 - i * 3.2, 12, 2.8, Color("b9cc8e").darkened(0.08 * i)); box(25, -3.4 - i * 3.2, 3, 2.8, Color("f2e6c4"))
		7: shopfront(56, 44, Color("7f5a4a"), "GUNS")
		8: shopfront(62, 54, Color("a4573a"), "SALOON")
		9: shopfront(58, 46, Color("8c7a50"), "STORE"); barrel(-31, 0, 0.9); crate(24, 0, 11, 9)
		10:
			shopfront(48, 50, Color("6f7a68"), "TELEGRAPH"); line(28, 0, 28, -64, W, 2.6)
			for y: float in [-61.0, -54.0]:
				line(19, y, 37, y, L, 2.0)
				for x: float in [21, 35]: dot(x, y - 2.4, 1.6, Color("cfe0d0"))
			draw_polyline(PackedVector2Array([Vector2(21, -63), Vector2(0, -58), Vector2(-38, -60)]), Color("2a1a16"), 0.9, true)
		11:        # barn and wind pump
			line(23, 0, 28, -58, L, 2.0); line(36, 0, 30, -58, W, 2.0)
			for y: float in [-14.0, -28.0, -42.0]: line(23.5 - y * 0.08, y, 35.6 + y * 0.10, y, W, 1.4)
			poly([31, -60, 41, -63, 41, -54], Color("a8452f")); var barn := Color("93402e"); poly([-36, 0, -36, -34, -26, -52, -8, -62, 10, -52, 18, -34, 18, 0], barn)
			for i in 9: line(-33 + i * 6, -34, -33 + i * 6, 0, barn.darkened(0.14), 0.8)
			poly([-39, -32, -28, -54, -8, -66, 12, -54, 22, -32, 18, -32, 10, -51, -8, -61, -26, -51, -36, -32], Color("d9c7a4")); box(-20, -26, 23, 26, Color("5a2519")); line(-20, 0, 3, -26, Color("d9c7a4"), 1.6); line(-20, -26, 3, 0, Color("d9c7a4"), 1.6); draw_rect(Rect2(-20, -26, 23, 26), Color("d9c7a4"), false, 1.6); box(-13, -48, 10, 9, Color("2a1512")); box(-13, -41, 10, 2.4, Color("d8b060"))
		12:        # a freight yard: a warehouse and a loaded wagon
			shopfront(70, 56, Color("8a6a4c"), "FREIGHT", true, false); box(-18, -26, 36, 26, Color("3b241b")); box(-16, -24, 15, 24, Color("6b4a33")); box(1, -24, 15, 24, Color("5d3f2c")); line(-16, -2, -1, -23, Color("8a6a4c"), 1.4); line(1, -2, 16, -23, Color("8a6a4c"), 1.4)
			crate(-36, 0, 13, 11); crate(-34, -11, 10, 8, Color("bd8c5c")); crate(21, 0, 16, 13, Color("a87a50")); barrel(17, 0, 0.8); crate(24, -13, 9, 7)
		13:
			shopfront(66, 84, Color("a58058"), "HOTEL"); box(-36, -28, 72, 2.4, Color("d9c7a4")); box(-36, -34.6, 72, 1.2, Color("d9c7a4"))
			for i in 13: box(-35.4 + i * 5.9, -34.6, 1.0, 7, Color("d9c7a4"))
			for x: float in [-12, 6]: window(x, -50.4, 6.8, 9.4)
		14:        # a mine in the hill
			poly([-40, 0, -34, -32, -18, -58, 2, -72, 20, -56, 34, -28, 40, 0], Color("8a5442")); poly([-40, 0, -34, -32, -18, -58, 2, -72, -4, -40, -14, -18, -16, 0], Color("a8694f")); line(-26, -40, 24, -44, Color("754636"), 1.2); line(-32, -22, -16, -23, Color("754636"), 1.2)
			box(-15, -28, 30, 28, Color("170b09")); box(-18, -31, 36, 5, L.lightened(0.1)); box(-18, -28, 5, 28, L); box(13, -28, 5, 28, W); line(-9, 0, -6, -10, Color("8f8589"), 1); line(9, 0, 6, -10, Color("8f8589"), 1); poly([-11, -13, 11, -13, 8, -3, -8, -3], Color("4a3f42")); poly([-10, -13, -5, -18, 3, -17, 10, -13], Color("d8cfd2")); dot(-5, -2.4, 2.4, Color("2a2022")); dot(5, -2.4, 2.4, Color("2a2022")); dot(-20, -24, 2, Color("ffe9ac"))
		15:        # the gambling hall, all lamps
			shopfront(72, 92, Color("8a3a34"), "LUCKY STAR"); box(-39, -30, 78, 2.6, Color("e4bd6c"))
			for i in 14: dot(-37 + i * 5.7, -32.6, 1.3, Color("ffe08a"))
			for i in 15: dot(-35 + i * 5, -95.4, 1.3, Color("ffe08a"))
			for x: float in [-9.6, 3]: window(x, -55, 6.8, 9.4)
			for x: float in [-26, -9.6, 3, 19]: window(x, -73, 6.8, 9.4)
			var s := PackedVector2Array()
			for i in 10: s.append(Vector2(0, -108) + Vector2.from_angle(-PI / 2 + i * PI / 5) * (9.0 if i % 2 == 0 else 3.8)); 
			draw_colored_polygon(s, Color("ffd36a"))
		16:        # an oil derrick and its pump
			for s: float in [-1.0, 1.0]: line(12 + s * 19, 0, 12 + s * 5, -106, L if s < 0 else W, 3)
			for i in 5: var y := -20.0 * i; var a := 19.0 - 14.0 * -y / 106.0; var b := 19.0 - 14.0 * (20 - y) / 106.0; line(12 - a, y, 12 + b, y - 20, D, 1.4); line(12 + a, y, 12 - b, y - 20, D, 1.4); line(12 - b, y - 20, 12 + b, y - 20, W, 2)
			box(4, -110, 16, 4, L); line(12, -106, 12, 0, Color("241a1a"), 1.4); poly([-27, 0, -23, -22, -21, -22, -17, 0], W); poly([26, 0, 26, -15, 40, -15, 40, 0], Color("4a3f42")); box(26, -15, 14, 1.6, Color("8f8589")); barrel(-34, 0, 0.9, Color("3f3436")); poly([-10, 1, -2, -1.6, 22, -1.6, 28, 1], Color("1a1012"))
		17:        # a bank of your own
			var st := Color("dcc29a"); masonry(0, 0, 70, 70, 62, 17.0, Color("b08c72")); box(-39, -66, 78, 5, st); poly([-39, -66, 0, -88, 39, -66], st); poly([-30, -67.4, 0, -84, 30, -67.4], Color("a07c62")); box(-30, -61, 60, 10, Color("2d1a14")); sign_text("SAVINGS BANK", 0, -53.4, 54, 7.0, Color("f0d08a"))
			for x: float in [-32, -17, 11, 26]: box(x, -48, 6, 46, st); box(x, -48, 2, 46, st.lightened(0.24)); box(x - 1.4, -50.4, 8.8, 3, st.lightened(0.1))
			box(-8, -30, 16, 30, Color("4b2d1c")); line(0, -30, 0, 0, Color("2d1a14"), 1.0); window(-23, -36, 8, 18); window(15, -36, 8, 18); box(-41, -3, 82, 3, st.darkened(0.2)); dot(0, -74, 4.4, Color("e4bd6c")); 
		18:        # the land office, with maps and stakes
			shopfront(68, 78, Color("5f6e74"), "LAND OFFICE"); box(-12, -49, 24, 13, Color("4b2d1c")); box(-11, -48, 22, 11, Color("ead3a2")); draw_polyline(PackedVector2Array([Vector2(-8, -40), Vector2(-3, -45), Vector2(3, -41), Vector2(8, -46)]), Color("a8452f"), 1.2, true); line(30, -78, 30, -104, W, 2); poly([30, -104, 47, -99, 30, -93], Color("a8452f"))
		19:        # your own line: a station and an engine
			box(-14, -56, 54, 56, Color("a4573a"))
			for i in 13: line(-14, -4.2 * i, 40, -4.2 * i, Color("8c4830"), 0.7); poly([-20, -54, -8, -72, 34, -72, 46, -54], Color("4b2a22")); line(-8, -72, 34, -72, Color("935843"), 2); masonry(13, -56, 20, 20, 34, 3.0, Color("b06a4c")); poly([0, -90, 13, -106, 26, -90], Color("4b2a22")); dot(13, -78, 7, Color("f6ead0")); ring(13, -78, 7, Color("e4bd6c"), 1.4); line(13, -78, 13, -83, Color("2d1a14"), 1); line(13, -78, 16.6, -77, Color("2d1a14"), 1)
			for x: float in [-9, 6, 21]: window(x, -48, 9, 13)
			box(-22, -30, 66, 3, Color("d9c7a4")); box(-42, -1.6, 84, 1.6, Color("8f8589")); box(-28, -23, 34, 12, Color("2f2a2e")); box(-28, -23, 34, 3, Color("57494b")); poly([-25, -23, -24.6, -32, -28, -38, -19, -38, -22, -32, -21.6, -23], Color("2f2a2e")); dot(-28, -17, 6, Color("231d20")); ring(-28, -17, 5.2, Color("d8ae5c"), 1); poly([-42, -2, -30, -10, -28, -2], Color("a8432f")); box(6, -32, 18, 26, Color("9a3527")); box(3, -34, 24, 3, Color("4b2219")); window(10, -28, 9, 9); box(-34, -29, 5, 6, Color("ffe9ac"))
			for x: float in [-21, -8, 14]: dot(x, -5.4, 5.4, Color("1d1516")); ring(x, -5.4, 4.6, Color("a8432f"), 1.4)
			line(-21, -5, 14, -5, Color("b9a89c"), 1.2)


## A wheel, or the head of a wind pump.
class Wheel extends Art:
	var r := 20.0; var n := 8; var c := Color.WHITE; var paddles := false
	func make(radius: float, spokes: int, col: Color, pad := false) -> Wheel: r = radius; n = spokes; c = col; paddles = pad; return self
	func _draw() -> void:
		if paddles:
			for i in n: var v := Vector2.from_angle(i * TAU / n); var w := Vector2.from_angle(i * TAU / n + 0.32); draw_colored_polygon(PackedVector2Array([v * 4, v * r, w * r, w * 4]), c.darkened(0.18 * (i % 2)))
			ring(0, 0, r * 0.62, c.darkened(0.45), 1.0); dot(0, 0, 3, c.darkened(0.5)); return
		for i in n: line(0, 0, cos(i * TAU / n) * r, sin(i * TAU / n) * r, c.darkened(0.3), 1.8)
		ring(0, 0, r, c, 3.0); ring(0, 0, r - 5, c.darkened(0.25), 1.6); dot(0, 0, 3, c)


## The nodding beam of an oil pump.
class Pump extends Art:
	func _draw() -> void: line(-16, 0, 17, 0, Color("a8452f"), 4.0); poly([-20, -7, -14, -5, -14, 5, -20, 7, -23, 0], Color("a8452f")); box(12, -4, 8, 10, Color("4a3f42")); line(-20, 5, -20, 21, Color("241a1a"), 1.0); dot(0, 0, 2.4, Color("e4bd6c"))
