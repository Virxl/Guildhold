class_name Station extends Build
## One business of the guild in its town. The small ones stand by the road, the big ones rise behind them.

var k := 0
var spin: Node2D
var bob: Node2D
var flick: Array[Node2D] = []
var flags: Array[Flag] = []
var t := 0.0
var motion := true
var lid: Lid                 # of the treasure chest
var pop := 0.0               # how far a click has thrown the lid open


func setup(index: int) -> Station:
	k = index; t = index * 1.7; add_child(Pal.shadow(Vector2(5, 0.5), 88, 12, 0.5))
	match k:
		0:
			var halo := Pal.glow(Vector2(-4, -26), 64, Color("ffc53d"), 0.42); halo.show_behind_parent = true; add_child(halo); halo.set_meta("s", 0.42); flick.append(halo)
			lid = Lid.new(); lid.position = Vector2(-4, -30); add_child(lid); _pulse(Vector2(-4, -26), 34, Color("ffcf4a"), 0.80)
			for q: Array in [[-23, -31, 5.0], [15, -27, 4.0], [27, -7, 3.6]]: var s := Twinkle.new(); s.r = q[2]; s.position = Vector2(q[0], q[1]); s.beat = q[0]; add_child(s); flick.append(s)
		1: spin = Sails.new(); spin.position = Vector2(14, -43); add_child(spin)
		2: _smoke(Vector2(26, -25), 20, 30, 0.6); _flag(Vector2(0, -61), 13, 7)
		3: _smoke(Vector2(25, -46), 26, 40); _pulse(Vector2(24, -7), 24, Color("ff8a3c"), 0.6); add_child(Pal.fire(Vector2(24, -2), 10, 9))
		4: bob = Load.new(); bob.position = Vector2(-7, -56); add_child(bob)
		5: _flag(Vector2(0, -56), 15, 8)
		6: _smoke(Vector2(-25, -60), 30, 46, 0.62); _pulse(Vector2(-25, -9), 34, Color("ff7a34"), 0.75); add_child(Pal.fire(Vector2(-25, -3), 13, 14))
		7: _pulse(Vector2(27, -27), 25, Color("7dff8a"), 0.55); _pulse(Vector2(-2, -44), 15, Color("9dffa0"), 0.45); add_child(Pal.plume(Vector2(-29, -14), 20, 34, Color(0.62, 1.0, 0.66, 0.65)))
		8: _smoke(Vector2(23, -65), 24, 36); _pulse(Vector2(0, -12), 46, Pal.EMBER, 0.30)
		9: _flag(Vector2(0, -68), 15, 8); _flag(Vector2(-25, -48), 10, 6); _flag(Vector2(26, -48), 10, 6)
		10: bob = Crystal.new(); bob.position = Vector2(25, -66); add_child(bob); _pulse(Vector2(25, -66), 24, Color("8fc9ff"), 0.7); _pulse(Vector2(1, -57), 32, Color("b48cff"), 0.75)
		11: bob = Boat.new(); bob.position = Vector2(-20, 1); add_child(bob); move_child(bob, 1)
		12: bob = Ship.new(); bob.position = Vector2(-9, -3); add_child(bob); var f := Flag.new().make(Vector2(-1, -78), 14, 6); bob.add_child(f); flags.append(f)
		13: _pulse(Vector2(0, -14), 44, Color("ffcf7a"), 0.42); _flag(Vector2(0, -75), 13, 7)
		14: _pulse(Vector2(-16, -52), 34, Color("5fe0ff"), 0.55); _pulse(Vector2(22, -46), 30, Color("ff8af0"), 0.50); _pulse(Vector2(0, -10), 24, Pal.EMBER, 0.5)
		15:
			for x: float in [-31.0, 0.0, 31.0]: _flag(Vector2(x, -75 if x == 0.0 else -70), 13, 7)
			for x: float in [-17.0, 17.0]: _flag(Vector2(x, -43), 9, 24, true)
		16: spin = Wheel.new().make(10, 8, Color("d9a14e")); spin.position = Vector2(20, -72); add_child(spin); _pulse(Vector2(-14, -12), 30, Color("ffc53d"), 0.55)
		17: _pulse(Vector2(0, -16), 34, Pal.EMBER, 0.34); _flag(Vector2(0, -98), 16, 8)
		18: spin = Token.new(); spin.position = Vector2(0, -34); add_child(spin); _pulse(Vector2(0, -34), 28, Color("ffd45e"), 0.42); _flag(Vector2(-33, -80), 11, 6); _flag(Vector2(33, -80), 11, 6)
		19: bob = Griffin.new(); bob.position = Vector2(0, -61); add_child(bob); _flag(Vector2(0, -47), 14, 26, true)
	return self


func _pulse(at: Vector2, r: float, c: Color, s: float) -> void:
	var g := Pal.glow(at, r, c, s); add_child(g); flick.append(g); g.set_meta("s", s)
func _smoke(at: Vector2, w: float, h: float, a := 0.5) -> void: add_child(Pal.plume(at, w, h, Color(0.97, 0.97, 1.0, a)))
func _flag(at: Vector2, l: float, h: float, hang := false) -> void: var f := Flag.new().make(at, l, h, hang); add_child(f); flags.append(f)


## The chest was clicked.
func kick() -> void: if motion: pop = 1.0


func _process(d: float) -> void:
	if not motion: return
	t += d
	for f in flags: f.wave(t)
	for g in flick:
		if g is Twinkle: g.scale = Vector2.ONE * maxf(0.0, sin(t * 1.7 + (g as Twinkle).beat)); g.rotation = t * 0.25
		else: g.modulate.a = (g.get_meta("s") as float) * (0.84 + 0.16 * sin(t * 1.3)) * (1.0 + pop * 0.6)
	match k:
		0: pop = move_toward(pop, 0.0, d * 3.2); var u := pop * pop * (3.0 - 2.0 * pop); lid.position.y = -30.0 - 0.7 * sin(t * 1.8) - 9.0 * u; lid.rotation = -0.13 * u
		1: spin.rotation += d * 0.55
		4: bob.rotation = 0.05 * sin(t * 0.9)
		10: bob.position.y = -66.0 + 2.6 * sin(t * 1.2)
		11, 12: bob.rotation = 0.026 * sin(t * 0.9); bob.position.y = (1.0 if k == 11 else -3.0) + 0.7 * sin(t * 1.3)
		16: spin.rotation += d * 0.8
		18: spin.scale.x = cos(t * 0.9)
		19: (bob as Griffin).beat(t)


func _draw() -> void:
	var W := Pal.WOOD; var D := Pal.WOOD_D; var L := Pal.WOOD_L; var dark := Color("2b2440")
	match k:
		0:        # the first thing you touch, so the brightest thing in town
			var o := Color("3a1d12"); var red := Color("a9562a"); var gold := Color("ffcb4d")
			box(-32, -36, 56, 16, Color("5a2414")); box(-31, -31, 54, 12, Color("ffd45e")); box(-29, -30, 50, 4, Color("fffbe0"))
			for q: Array in [[-24, -23, 5], [-15, -25, 5.5], [-5, -24, 5], [5, -26, 5.5], [14, -23, 5]]: coin(q[0], q[1], q[2])
			box(-33, -23, 58, 24, o); grad(-31.6, -21.6, 55.2, 21.2, red.lightened(0.18), red.darkened(0.20))
			for y: float in [-14.4, -7.4]: line(-31, y, 23, y, red.darkened(0.42), 1.0); line(-31, y + 1, 23, y + 1, red.lightened(0.20), 0.6)
			grad(8, -21.6, 15.6, 21.2, Color(0.15, 0.05, 0.25, 0.05), Color(0.15, 0.05, 0.25, 0.30))
			for x: float in [-32.4, -18.0, 6.0, 19.6]: grad(x, -22.4, 5.0, 22.6, gold.lightened(0.25), gold.darkened(0.28)); box(x, -22.4, 1.1, 22.6, Color("fff0b4"))
			grad(-33, -23.4, 58, 3.4, Color("ffe48c"), gold.darkened(0.12)); box(-32.4, -2.4, 56.8, 2.6, gold.darkened(0.22))
			box(-12, -21, 16, 15, o); grad(-11, -20.4, 14, 13.4, Color("ffe48c"), gold.darkened(0.15)); dot(-4, -15.4, 2.3, o); poly([-5, -15, -3, -15, -2.2, -9.4, -5.8, -9.4], o)
			for q: Array in [[-37, -1.4, 4], [-30, 0, 4.4], [29, -1.2, 4.4], [35, 0.4, 4], [31, -4.4, 4], [24.6, 0.8, 4.2], [-22, 1.4, 3.6]]: coin(q[0], q[1], q[2])
			gem(38, 1.6, 2.6, 6.0, 0.6, Color("4fb4ff")); gem(-41, 1.6, 2.4, 5.4, -0.4, Color("ff5d6e"))
		1:        # a windmill, a thatched barn and ripe wheat
			var straw := Color("dcae55"); wall(-36, 0, 30, 17, PLASTER, 3); roof(-40, -3, -16, 17, 7, 6, straw); box(-26, -12, 11, 12, D); poly([-26, 0, -26, -12, -20.6, -12], W); poly([-15, 0, -15, -12, -20.4, 0], W.lightened(0.1))
			fan([1, 0, 6, -43, 22, -43, 28, 0], [PLASTER, PLASTER.lightened(0.2), PLASTER.darkened(0.10), PLASTER.darkened(0.18)]); poly([18, 0, 17, -43, 22, -43, 28, 0], SHADE); stones(1, 0, 27, 6, Color("b9b2a6"), 3.0, 3.0)
			poly([4, -42, 6.6, -51, 14, -56, 21.4, -51, 24, -42], SLATE.darkened(0.05)); poly([4, -42, 6.6, -51, 14, -56, 12, -42], SLATE.lightened(0.24)); door(14, -5, 7, 11); pane(11.4, -31, 5.4, 6.4)
			for i in 34: var x := -38.0 + i * 2.3 + Pal.hash1(i * 2.2); var h := 7.0 + 4.0 * Pal.hash1(i * 5.1); var c := Color("f0c24e").darkened(0.20 * Pal.hash1(i * 3.3)); line(x, 2, x + 0.6, 2 - h, c.darkened(0.2), 1.0); line(x + 0.6, 2 - h, x + 1.6, -1.4 - h, c.lightened(0.15), 2.0)
		2:        # one round roof of cloth over a counter
			for x: float in [-31, 29]: box(x, -40, 2.6, 40, W); box(x, -40, 0.9, 40, L)
			box(-29, -36, 58, 24, Color(0.13, 0.10, 0.28, 0.42)); var red := Color("d8493c"); var cr := Color("fff3dc")
			for i in 8: var a := -38.0 + i * 9.5; var u := -9.0 + i * 2.25; var c := red if i % 2 == 0 else cr; c = c.darkened(0.03 * i); poly([a, -36, u, -59, u + 2.25, -59, a + 9.5, -36], c); oval(a + 4.75, -36.2, 4.75, 4.4, c.darkened(0.12), 0, PI)
			line(0, -58, 0, -68, W, 1.6); line(-9, -59, 9, -59, Color("ffd778"), 1.6)
			grad(-34, -15, 68, 15, L.lightened(0.12), W); box(-36, -17, 72, 3, L.lightened(0.35)); for i in 8: box(-34 + i * 8.6, -13, 0.8, 13, D)
			for q: Array in [[-31, "e2463b"], [-17, "f5a332"], [-3, "7fbf45"]]:
				for i in 6: dot(q[0] + 2.2 + (i % 3) * 3.8, -19 - int(i / 3) * 3.0 + (i % 2) * 0.4, 2.4, Color(q[1]).darkened(0.10 * (i % 3))); dot(q[0] + 1.6 + (i % 3) * 3.8, -19.8 - int(i / 3) * 3.0, 0.7, Color(1, 1, 1, 0.6))
			for i in 3: oval(14.0, -19 - i * 2.6, 4.6 - i * 0.6, 2.2, Color("d6924a").lightened(0.08 * i))
			oval(26, -20, 7, 5, Color("3b4055")); box(19, -24.4, 14, 2.2, Color("5d647d")); oval(26, -24.6, 5.6, 1.5, Color("f0a04a"))
		3:        # a pointed house with a loaf over the door, and the oven beside it
			stones(-32, 0, 44, 6, Color("b9b2a6"), 2.0, 3.0); wall(-32, -5, 44, 21, Color("f6e3bd"), 3); gable(-35, 15, -26, 28, SLATE, Color("f6e3bd"))
			oval(-10, -35, 9.6, 5.6, Color("8f5122")); oval(-10.4, -35.6, 8.6, 4.6, Color("e9a24c")); for i in 3: line(-15.6 + i * 4.2, -34, -12.4 + i * 4.2, -38.4, Color("fbe0a4"), 1.5)
			door(-22, 0, 10, 18, Color("c2643a")); pane(-9, -20, 17, 9); box(-11, -9, 21, 2, L.lightened(0.2)); for i in 4: oval(-7.4 + i * 5, -10.6, 2.5, 1.9, Color("dd984a").lightened(0.1 * (i % 2)))
			chimney(20, -14, 9, 32, Color("c07a5e")); oval(24, 0, 14, 23, Color("a4573f"), PI, TAU); oval(22.6, 0, 11, 20, Color("d08763"), PI, TAU)
			for y: float in [-5, -10, -15]: line(24 - sqrt(1.0 - y * y / 529.0) * 13, y, 24 + sqrt(1.0 - y * y / 529.0) * 13, y, Color("8a4434"), 0.8)
			arch(24, 0, 14, 13, Color("5b2a22")); arch(24, 0, 10.6, 10.4, Color("ffb347"))
		4:        # a cut cliff of pale stone and a crane
			var s := Color("c9ccd2"); fan([-39, 0, -36, -48, -8, -52, 2, -34, 14, 0], [s.darkened(0.2), s.lightened(0.2), s.lightened(0.05), s.darkened(0.15), s.darkened(0.30)])
			for q: Array in [[-36, -48, 28, 15, 0.22], [-37, -33, 36, 16, 0.10], [-38, -17, 49, 17, 0.0]]:
				grad(q[0], q[1], q[2], q[3], s.lightened(q[4] + 0.12), s.darkened(0.12)); box(q[0], q[1], q[2], 2.6, s.lightened(0.5)); box(q[0] + q[2] - 7, q[1] + 2.6, 7, q[3] - 2.6, Color(0.15, 0.20, 0.42, 0.24)); var x: float = q[0] + 8.0
				while x < q[0] + q[2] - 3: line(x, q[1] + 3, x, q[1] + q[3], s.darkened(0.30), 0.9); x += 9.4
			dot(-30, -51, 4, Color("4f9147")); dot(-25, -52, 4.6, Color("66a94e")); dot(-20, -51.4, 3, Color("4f9147"))
			line(24, 0, 24, -62, W, 3.6); line(23, 0, 23, -62, L, 1.2); line(26, -60, -10, -56, W, 3.0); line(24, -61.4, -9, -57.4, L, 1.0); line(24, -34, 2, -56, W, 2.0); line(24, 0, 34, -26, W, 2.0); line(25, -60, 35, -26, Color("4b4a5a"), 0.9); box(28, -31, 10, 8, s.darkened(0.25))
			for q: Array in [[13, 0], [26, 0], [19, -8.4]]: box(q[0], q[1] - 8.2, 12.4, 8.2, s.darkened(0.05)); box(q[0], q[1] - 8.2, 12.4, 2, s.lightened(0.45)); box(q[0] + 9.4, q[1] - 6.2, 3, 6.2, Color(0.15, 0.20, 0.42, 0.26))
		5:        # a long low house, horses looking out
			stones(-37, 0, 74, 5, Color("b9b2a6"), 5.0, 2.5); wall(-37, -4, 74, 20, Color("c08a58"), 1); for i in 14: box(-34 + i * 5.2, -22, 0.8, 18, Color("96673f"))
			for q: Array in [[-24, "8f5c3a", 1], [2, "e0d3c0", 1]]: box(q[0] - 9, -22, 18, 22, dark); _head(q[0] - 1, -9, Color(q[1])); box(q[0] - 9, -11, 18, 11, L); box(q[0] - 9, -11, 18, 1.4, L.lightened(0.3)); line(q[0] - 9, 0, q[0] + 9, -10, W, 1.6); draw_rect(Rect2(q[0] - 9.6, -22.6, 19.2, 22.6), BEAM, false, 1.6)
			roof(-41, 41, -23, 20, 9, 9, SLATE.darkened(0.04)); gable(-10, 10, -30, 17, SLATE.darkened(0.04), Color("f0dfbd"), 3.0); ring(0, -34.4, 3.6, Color("7b5a34"), 1.8, -PI * 1.25, PI * 0.25); line(0, -46, 0, -57, W, 1.4)
			horse(26, 1, 0.98, Color("5a3a2c"), -1, true)
			oval(-37, 1, 7, 8, Color("e2b552"), PI, TAU); line(-42, -3, -32, -4, Color("b58836"), 0.9)
		6:        # a stone house, a tall chimney and the forge under it
			var s := Color("9a9dab"); stones(-14, 0, 50, 25, s, 4.0); roof(-20, 41, -24, 20, 9, 8, Color("55647f"))
			stones(-37, 0, 24, 30, s.darkened(0.08), 8.0); poly([-38, -30, -32, -40, -18, -40, -12, -30], s.darkened(0.2)); poly([-38, -30, -32, -40, -26, -40, -28, -30], s.lightened(0.15)); chimney(-31, -39, 12, 21, s); arch(-25, 0, 17, 21, Color("4a2a2a")); arch(-25, 0, 13, 17, Color("ff9436")); arch(-25, 0, 8, 10, Color("ffe08a"))
			box(-6, -20, 24, 20, dark); box(-8, -22, 28, 2.6, BEAM); box(-8, -22, 2.4, 22, BEAM); box(18, -22, 2.4, 22, BEAM); grad(-6, -19.4, 24, 19, Color(1.0, 0.5, 0.2, 0.35), Color(1.0, 0.5, 0.2, 0.08))
			oval(28, -12, 5.6, 6.6, Color("d9dee8")); oval(28, -12, 4.2, 5.2, Color("c8443a")); dot(28, -12, 1.6, GOLD)
			box(1, -5, 9, 6, Color("76503a")); poly([-4, -12, 14, -12, 12, -9, 8.4, -8, 9.4, -4.6, 1.6, -4.6, 2.6, -8, -1, -9.4], Color("3b4258")); box(-4, -12.4, 18, 1.4, Color("aeb8cc")); line(10, -15, 3, -19, L, 1.6); box(8.6, -17.4, 5, 4.4, Color("6b7488"))
		7:        # a narrow crooked house with a steep hat, and a big green flask
			var v := Color("7a63c4"); stones(-20, 0, 34, 7, Color("a9a6b4"), 2.0, 3.5); poly([-19, -6, -22, -34, 17, -34, 14, -6], PLASTER.darkened(0.06)); poly([6, -6, 7, -34, 17, -34, 14, -6], SHADE); line(-19, -6, -22, -34, BEAM, 2); line(14, -6, 17, -34, BEAM.darkened(0.2), 2); line(-22, -34, 17, -34, BEAM, 2.4)
			fan([-27, -32, -13, -50, -6, -70, -1, -77, 3, -66, 12, -48, 22, -32], [v.darkened(0.05), v.lightened(0.2), v.lightened(0.35), v.lightened(0.35), v, v.darkened(0.1), v.darkened(0.3)]); poly([-1, -77, 3, -66, 12, -48, 22, -32, 5, -32, 1, -52], Color(0.10, 0.06, 0.30, 0.26))
			for q: Array in [[-24, 19, -36.6], [-20, 15.6, -42], [-15, 12, -47.6], [-10, 8, -56]]: line(q[0], q[2], q[1], q[2], v.darkened(0.28), 0.9)
			line(-27, -31.4, 22, -31.4, v.darkened(0.45), 2); dot(-2, -44, 6, BEAM); dot(-2, -44, 4.6, Color("b8ff9a")); line(-6, -44, 2, -44, BEAM, 1); line(-2, -48, -2, -40, BEAM, 1); pane(-17, -26, 18, 13, Color("ffe7a0")); for q: Array in [[-14.6, "e0453f"], [-9.4, "4e8ef0"], [-4.6, "5cc85a"], [-0.8, "c464e0"]]: dot(q[0], -15.4, 2.1, Color(q[1])); box(q[0] - 0.7, -19.4, 1.4, 3, Color(q[1]).lightened(0.4))
			door(7.4, 0, 8.4, 17, Color("5f4aa3")); line(15, -42, 30, -42, Color("3a3f52"), 1.8); line(27, -42, 27, -38, Color("3a3f52"), 1.0); poly([24.4, -40, 29.6, -40, 29.6, -33, 36, -24, 18, -24, 24.4, -33], Color("dff6ff")); dot(27, -25, 10.4, Color("dff6ff")); dot(27, -25, 8.8, Color("45c95c")); oval(27, -30, 7.4, 2, Color("a8ff9e")); dot(23.6, -27.6, 2.0, Color("d9ffd2")); dot(29.6, -23, 1.3, Color("b6ffae")); dot(26.4, -20.6, 1.0, Color("b6ffae")); box(24, -42.4, 6, 3.6, Color("a8713f"))
			oval(-29, -8, 8.4, 8, Color("3a3f52")); box(-37.6, -15.4, 17.2, 2.4, Color("5d647d")); oval(-29, -15.4, 7, 1.8, Color("7bff8a")); line(-34, -2, -35, 1, Color("3a3f52"), 2); line(-24, -2, -23, 1, Color("3a3f52"), 2)
		8:        # two floors under a broad roof, every window lit
			stones(-34, 0, 68, 20, Color("c3baab"), 6.0); wall(-37, -19, 74, 19, PLASTER, 6); roof(-42, 42, -37, 24, 10, 10); chimney(18, -52, 9, 15); gable(-13, 11, -42, 22, SLATE, PLASTER, 3.4); pane(-4.4, -50, 7, 7)
			for x: float in [-33, -20.6, -8.4, 4.0, 16.2, 28.4]: pane(x + 0.6, -32, 5.4, 8)
			for x: float in [-29, 19]: pane(x, -15, 10, 8)
			door(0, 0, 12, 17, Color("a5562f")); box(-10, -20.6, 20, 2.4, SLATE.lightened(0.1))
			line(-31, -21, -31, -18, Color("3a3f52"), 1); arm(-36, -24, -0.5); oval(-41, -15, 4.6, 5.6, Color("7d4a28")); box(-45, -20, 7.6, 9, Color("e8a63e")); box(-45.6, -22, 8.8, 3.4, Color("fff6e0")); ring(-37, -15.4, 2.6, Color("e8a63e"), 1.6, -PI / 2, PI / 2)
			barrel(26, 1, 0.8); barrel(34, 1, 0.8, Color("9b6640"))
		9:        # three tents and what is sold under them
			for q: Array in [[-25, 15, 27, 47, "4fa05a"], [26, 14, 27, 47, "ef9a3a"], [0, 21, 34, 67, "3f7fc4"]]:
				var x: float = q[0]; var r: float = q[1]; var y: float = q[2]; var top: float = q[3]; var c := Color(q[4]); var cr := Color("fff3dc"); grad(x - r + 2, -y, r * 2 - 4, y, Color("3a3558"), Color("5a4a58"))
				for s: float in [-1.0, 1.0]: poly([x + s * (r - 1), -y, x + s * r * 0.46, -y, x + s * (r - 3), -y * 0.3, x + s * (r - 1), 0], c.darkened(0.10 if s < 0 else 0.32))
				for i in 6: var a := -r - 2 + i * (r * 2 + 4) / 6.0; var e := a + (r * 2 + 4) / 6.0; var cc := (c if i % 2 == 0 else cr).darkened(0.05 * i); fan([x + a, -y, x + a * 0.36, -y - (top - y) * 0.5, x, -top, x + e * 0.36, -y - (top - y) * 0.5, x + e, -y], [cc, cc, cc.lightened(0.2), cc, cc]); oval(x + (a + e) / 2, -y - 0.2, (e - a) / 2, 3, cc.darkened(0.14), 0, PI)
				line(x, -top, x, -top - 9, W, 1.4)
			box(-15, -10, 30, 10, L); box(-17, -12, 34, 2.6, L.lightened(0.35)); for i in 4: poly([-14 + i * 7.4, -12, -13 + i * 7.4, -18, -8.6 + i * 7.4, -18, -7.6 + i * 7.4, -12], [Color("c8443a"), Color("e9b84a"), Color("4e8ef0"), Color("9a5fc4")][i])
			crate(-36, 1, 12, 9, Color("b98553")); crate(24, 1, 12, 9, Color("b98553")); barrel(20, 1, 0.75)
			for i in 3: dot(-33 + i * 3.2, -9, 2, Color("e2463b")); dot(27 + i * 3.2, -9, 2, Color("7fbf45"))
		10:        # a slim tower with a bent hat, light in the top room
			var s := Color("c6c3d6"); var v := Color("5a62c8"); stones(-34, 0, 25, 17, s, 3.0); oval(-21.5, -16, 13.5, 13, Color("3f7fc4"), PI, TAU); oval(-24, -17, 8, 9, Color("7db7ee"), PI, TAU); box(-36, -17.6, 29, 2.4, GOLD); line(-22, -25, -32, -36, Color("4b4a5a"), 4.4); line(-22.8, -26, -32.8, -37, Color("d9b45e"), 1.4); pane(-25, -11, 7, 7, Color("d9c2ff"))
			fan([-13, 0, -8.6, -14, -8.6, -52, 10, -52, 10, -14, 15, 0], [s.darkened(0.1), s.lightened(0.2), s.lightened(0.25), s, s.darkened(0.12), s.darkened(0.2)]); poly([5, 0, 5, -52, 10, -52, 10, -14, 15, 0], Color(0.10, 0.08, 0.36, 0.24))
			for i in 9: line(-9 + (i % 2) * 5, -7 - i * 5, -2 + (i % 2) * 6, -7 - i * 5, s.darkened(0.22), 0.9)
			poly([-15, -54, -9, -48, 10.6, -48, 16.6, -54], s.darkened(0.3)); box(-15, -65, 31.6, 12, s.lightened(0.08)); box(7, -65, 9.6, 12, SHADE); for x: float in [-11.4, -2, 7.4]: arch(x + 2.4, -54, 5.6, 10, dark); arch(x + 2.4, -54, 4.2, 8.8, Color("d9b0ff"))
			fan([-21, -63, -10, -71, -3, -82, 8, -89, 6, -80, 12, -71, 23, -63], [v, v.lightened(0.25), v.lightened(0.4), v.lightened(0.4), v, v.darkened(0.15), v.darkened(0.3)]); poly([8, -89, 6, -80, 12, -71, 23, -63, 7, -63, 2, -76], Color(0.05, 0.03, 0.30, 0.28)); line(-21, -63, 23, -63, GOLD, 2); dot(8, -89, 1.8, Color("ffe08a"))
			door(1, 0, 9, 16, Color("5a3f94")); pane(-1.4, -38, 5, 8, Color("d9c2ff"), Color("5d5a78"))
		11:        # water, a hut on posts, a pier, the catch on a line
			_pond(-42, 42, Color("4a9fd6")); for x: float in [2, 13, 24, 34]: line(x, 1, x, -13, D, 2.4)
			wall(4, -13, 32, 19, Color("b9c7cf"), 3, Color("5b6b7c")); for i in 5: line(6, -16 - i * 3.4, 34, -16 - i * 3.4, Color("8fa1ad"), 0.8)
			roof(-1, 41, -31, 18, 7, 7); pane(22, -27, 9, 8); door(12, -13, 8, 14, Color("4f7690")); box(-4, -13.6, 44, 3, L.lightened(0.15)); box(-4, -10.6, 44, 1.6, D)
			poly([12, -42, 18, -47, 27, -46, 32, -42, 27, -38, 18, -37.6], Color("e9eef5")); poly([14, -42, 8, -47, 8.6, -37], Color("e9eef5")); poly([13, -41.6, 18, -39, 27, -39, 32, -42, 27, -38, 18, -37.6], Color("9fb1c4")); dot(27.6, -43, 1.0, dark)
			line(-38, 0, -38, -35, W, 2.4); line(-9, 0, -9, -35, W, 2.4); line(-40, -33, -7, -33, L, 2.0)
			for i in 4: var x := -33.6 + i * 6.8; poly([x, -32, x + 2.6, -27, x + 1.6, -20, x + 2.8, -16, x - 2.8, -16, x - 1.6, -20, x - 2.6, -27], Color("cfdce8").darkened(0.05 * i)); poly([x, -32, x + 2.6, -27, x + 1.6, -20, x, -19], Color("8ea6bd"))
		12:        # a ship under sail beside the quay
			_pond(-43, 43, Color("3d8fcf")); stones(20, 2, 22, 12, Color("b9b2a6"), 7.0); box(19, -12, 24, 2.2, Color("e0d8c8")); crate(31, -12, 11, 9); crate(33, -21, 8, 7, Color("bd8c5c")); barrel(26, -12, 0.75)
			line(38, -10, 38, -52, W, 3); line(39, -50, 20, -56, W, 2.4); line(38, -34, 25, -54, W, 1.6); line(21, -55, 21, -34, Color("4b4a5a"), 1.0); crate(16.6, -26, 9, 8, Color("c99a66"))
		13:        # a round front, red curtains, a lit stage
			var s := Color("f3e6cf"); stones(-38, 0, 76, 4, Color("d8cdbb"), 2.0, 4.0); stones(-36, -4, 72, 40, Color("dccdb2"), 9.0, 5.0)
			oval(0, -43, 36, 27, Color("3b74b4"), PI, TAU); oval(-5, -43, 28, 24, Color("5f9cdb"), PI, TAU); oval(5, -43, 26, 21, Color("3b74b4"), PI, TAU); for a: float in [-0.75, -0.35, 0.35, 0.75]: line(sin(a) * 34, -43 - cos(a) * 25, sin(a) * 26, -43, Color("2f5f98"), 1.0)
			box(-39, -46, 78, 5, s); box(-39, -46, 78, 1.4, Color("fffaf0")); box(-39, -41.4, 78, 1.4, GOLD); line(0, -70, 0, -76, W, 1.4)
			arch(0, -4, 50, 38, GOLD); arch(0, -4, 46, 35.6, Color("4a1420")); fan([-17, -4, -17, -24, 0, -32, 17, -24, 17, -4], [Color("ffcf7a"), Color("c8743a"), Color("8a3a34"), Color("c8743a"), Color("ffcf7a")])
			for w: float in [-1.0, 1.0]:
				poly([0, -39, w * 13, -37, w * 21, -30, w * 23, -4, w * 12, -4, w * 14, -14, w * 11, -24], Color("d23b3b").darkened(0.0 if w < 0 else 0.16)); for i in 3: line(w * (15 + i * 2.6), -32 + i, w * (15.4 + i * 2.8), -4, Color("8e2230"), 1.0); line(w * 12.4, -16, w * 22, -13, GOLD, 1.6); box(w * 31 - 3, -41, 6, 37, s.darkened(0.0 if w < 0 else 0.12)); box(w * 31 - 3, -41, 1.8, 37, Color("fffaf0")); box(w * 31 - 4.4, -7, 8.8, 3, s.darkened(0.1))
			box(-24, -6, 48, 3, L); for i in 7: dot(-18 + i * 6, -6.6, 1.3, Color("fff3b8"))
			for q: Array in [[-7, "fff6e0", 1.0], [7, "ffd45e", -1.0]]: oval(q[0], -51, 6, 7, dark); oval(q[0], -51.4, 5, 6, Color(q[1])); dot(q[0] - 1.9, -53, 0.9, dark); dot(q[0] + 1.9, -53, 0.9, dark); ring(q[0], -49.6 + (1.4 if q[2] < 0 else -1.0), 2.4, dark, 1.0, 0.3 if q[2] > 0 else PI + 0.3, PI - 0.3 if q[2] > 0 else TAU - 0.3)
		14:        # a dark hill grown through with crystals
			var c := Color("7d7f98"); gem(-19, -34, 7, 40, -5, Color("3fc4ee")); gem(-7, -40, 5, 28, 1, Color("6f8cf5")); gem(22, -30, 7, 36, 5, Color("e567d8")); rock([-42, 0, -38, -24, -25, -42, -10, -50, 6, -46, 20, -38, 34, -24, 42, 0], c, 0.62)
			gem(-32, -4, 5, 22, -4, Color("56d8c8")); gem(33, -4, 5.4, 24, 4, Color("9a72f2")); gem(13, -30, 3, 13, 2, Color("3fc4ee")); gem(-15, -33, 3, 12, -1, Color("e567d8"))
			arch(0, 0, 26, 26, Color("1d1830")); for x: float in [-13.6, 10.6]: box(x, -24, 3.4, 24, L if x < 0 else W)
			box(-17, -27, 34, 4.4, L.lightened(0.15)); box(-17, -23.4, 34, 1, D); dot(-9, -19, 1.8, Color("ffe9ac"))
			line(-20, 1.4, 20, 1.4, Color("6b7488"), 1.4); poly([-10, -12, 10, -12, 7.4, -2.6, -7.4, -2.6], Color("5a4a48")); box(-11, -13, 22, 2, Color("8b7a70")); gem(-5, -12.6, 2.6, 7, -1, Color("3fc4ee")); gem(0.6, -12.6, 3, 9, 0, Color("e567d8")); gem(5.8, -12.6, 2.4, 6, 1, Color("7ce06a")); dot(-5, -1.4, 2.4, dark); dot(5, -1.4, 2.4, dark)
		15:        # a ring of arches with flags round the top
			var s := Color("e6cb9c"); oval(0, -53, 42, 9, s.darkened(0.42)); oval(0, -51, 38, 6.6, Color("caa56c")); for i in 3: ring(0, -53 + i, 40 - i * 3.0, s.darkened(0.25), 0.8, 0, 0)
			var v := PackedVector2Array(); var col := PackedColorArray(); for i in 13: var u := i / 12.0; v.append(Vector2(-42 + 84 * u, -53 + 8 * sin(u * PI))); col.append(s.lightened(0.28 - 0.1 * u).darkened(0.36 * u))
			for i in 13: var u := 1.0 - i / 12.0; v.append(Vector2(-42 + 84 * u, -5 + 6 * sin(u * PI))); col.append(s.darkened(0.12 + 0.36 * u))
			draw_polygon(v, col)
			for r in 2:
				for i in 7:
					if r == 1 and i == 3: continue
					var a := (i - 3) * 0.44; var x := sin(a) * 40; var w := 8.6 * cos(a) + 1.0; var y: float = [-29.0, -4.0][r] + 7.0 * cos(a); arch(x, y, w, 16, Color("5b4358")); line(x + w / 2 + 0.6, y - 12, x + w / 2 + 0.6, y, s.lightened(0.3), 0.9)
			for y: float in [-52.4, -27.0]:
				var p := PackedVector2Array(); for i in 13: p.append(Vector2(-43 + 86 * i / 12.0, y + 8 * sin(i / 12.0 * PI)))
				draw_polyline(p, s.lightened(0.42), 2.6, true); for i in p.size(): p[i].y += 2.0
				draw_polyline(p, s.darkened(0.40), 1.0, true)
			arch(0, 2, 20, 26, s.lightened(0.3)); arch(0, 2, 15, 22, Color("3a2438")); for i in 4: line(-4.8 + i * 3.2, -17, -4.8 + i * 3.2, 1, Color("8d93a8"), 0.9); line(-7, -8, 7, -8, Color("8d93a8"), 0.9)
			for w: float in [-1.0, 1.0]: line(w * 7, -27, w * -7, -41, Color("eef3fa"), 2.2); line(w * 8, -29.6, w * 4, -26, GOLD, 1.8)
			for x: float in [-31.0, 0.0, 31.0]: line(x, -50 if x != 0.0 else -46, x, -76 if x == 0.0 else -71, W, 1.6)
		16:        # a winding tower over a hill with gold in it
			var c := Color("a88a6c"); rock([-42, 0, -39, -22, -29, -42, -14, -52, 0, -44, 10, -26, 18, 0], c, 0.66)
			for q: Array in [[-34, -26, -28, -34], [-28, -34, -22, -33], [-20, -45, -12, -41], [-4, -36, 2, -28], [-36, -10, -31, -15]]: line(q[0], q[1], q[2], q[3], Color("ffcf4a"), 2.8); line(q[0], q[1] - 0.6, q[2], q[3] - 0.6, Color("fff0b0"), 1.0)
			arch(-14, 0, 22, 26, Color("2a1a18")); for x: float in [-26, -5]: box(x, -22, 3.2, 22, L if x < -20 else W)
			box(-29, -25, 30, 4.4, L.lightened(0.15)); box(-29, -21.4, 30, 1, D)
			for s: float in [-1.0, 1.0]: line(20 + s * 17, 0, 20 + s * 5, -72, L if s < 0 else W, 3.2)
			for i in 4: var y := -16.0 * i; var a := 17.0 - 12.0 * -y / 72.0; var b := 17.0 - 12.0 * (16 - y) / 72.0; line(20 - a, y, 20 + b, y - 16, W.darkened(0.15), 1.4); line(20 + a, y, 20 - b, y - 16, W.darkened(0.15), 1.4); line(20 - b, y - 16, 20 + b, y - 16, L, 2)
			line(26, -66, 40, 0, Color("4b4a5a"), 1.0); wall(26, 0, 17, 15, Color("c08a58"), 1); roof(23, 46, -14, 10, 4, 4)
			line(-30, 1.6, 18, 1.6, Color("6b7488"), 1.4); poly([-16, -13, 6, -13, 3.4, -2.6, -13.4, -2.6], Color("5a4a48")); box(-17, -14, 24, 2, Color("8b7a70")); for q: Array in [[-12, -14.6, 3.4], [-6, -16, 4.2], [0.4, -15, 3.6], [-9, -18, 3], [-3, -19, 2.8]]: dot(q[0], q[1], q[2], Color("d9962e")); dot(q[0] - 0.6, q[1] - 0.8, q[2] * 0.7, Color("ffd95e"))
			dot(-11, -1.4, 2.4, dark); dot(1, -1.4, 2.4, dark)
		17:        # a temple of white stone with a gold coin in the gable
			var s := Color("f4eee2"); for i in 3: box(-42 + i * 2.4, -3 - i * 3, 84 - i * 4.8, 3, s.darkened(0.05 + 0.05 * (i % 2))); box(-42 + i * 2.4, -3 - i * 3, 84 - i * 4.8, 0.9, Color.WHITE)
			grad(-34, -54, 68, 45, Color("a9b4cc"), Color("8390ae")); box(-9, -40, 18, 31, Color("6a4a2c")); box(-8, -39, 16, 30, Color("e0a63e")); box(-8, -39, 7.4, 30, Color("f8cf6a")); line(0, -39, 0, -9, Color("6a4a2c"), 1.2); dot(-2, -23, 1.1, Color("6a4a2c")); dot(2, -23, 1.1, Color("6a4a2c"))
			for x: float in [-32, -17, 11, 26]: box(x + 6, -52, 3, 43, Color(0.12, 0.15, 0.36, 0.24)); grad(x, -52, 6.6, 43, s, s.darkened(0.08)); box(x + 4.2, -52, 2.4, 43, Color(0.12, 0.15, 0.36, 0.16)); box(x, -52, 1.6, 43, Color.WHITE); box(x - 1.6, -54, 9.8, 3, s); box(x - 1.6, -11.6, 9.8, 2.8, s.darkened(0.06))
			box(-40, -61, 80, 7.4, s); box(-40, -61, 80, 1.4, Color.WHITE); box(-40, -55, 80, 1.4, GOLD); poly([-44, -61, 0, -86, 44, -61], SLATE.darkened(0.12)); poly([-44, -61, 0, -86, 0, -82, -36, -61], SLATE.lightened(0.28)); poly([-34, -62, 0, -80.4, 34, -62], s.darkened(0.05)); poly([0, -80.4, 34, -62, 4, -62], SHADE); coin(0, -68.4, 6.8); line(0, -86, 0, -99, Color("8b93a8"), 1.6)
			for x: float in [-38, 36]: box(x - 1.4, -15, 5, 3, GOLD); dot(x + 1, -17, 2.6, Color("fff0b0"))
		18:        # a strong house with a golden dome and round towers
			var s := Color("dcd6cc"); oval(0, -48, 19, 20, Color("c98a24"), PI, TAU); oval(-3, -48, 14.6, 18, Color("ffcf4e"), PI, TAU); oval(-6, -50, 6, 12, Color("fff0a8"), PI, TAU); box(-20, -50, 40, 3, Color("fff0b0"))
			poly([-6, -67, -7.4, -76, -3.4, -71.4, 0, -79, 3.4, -71.4, 7.4, -76, 6, -67], Color("ffd45e")); dot(0, -79.6, 1.5, Color("e2463b"))
			stones(-31, 0, 62, 46, s, 5.0, 5.0); for i in 7: box(-29 + i * 8.8, -51, 5.4, 5.4, s.lightened(0.08).darkened(0.03 * i))
			for x: float in [-33, 33]: stones(x - 8.6, 0, 17.2, 56, s.lightened(0.06) if x < 0 else s.darkened(0.12), x, 5.0); poly([x - 11, -55, x, -74, x + 11, -55], SLATE); poly([x - 11, -55, x, -74, x - 1, -55], SLATE.lightened(0.28)); pane(x - 2.4, -46, 4.8, 8); line(x, -73, x, -81, W, 1.3)
			door(0, 0, 17, 21, Color("8a5530")); for y: float in [-6, -12]: line(-8, y, 8, y, Color("e9b84a"), 1.4)
			dot(0, -34, 11.6, Color("6b6f86")); dot(0, -34, 10, dark)
			for q: Array in [[14, 5], [22, 8], [30, 4]]: for i in q[1]: oval(q[0], 0.4 - i * 2.2, 4.6, 1.9, Color("b87420")); oval(q[0], -0.4 - i * 2.2, 4.4, 1.6, Color("ffd45e"))
			for i in 3: poly([-28 + i * 7, 1, -27 + i * 7, -3.4, -22.4 + i * 7, -3.4, -21.4 + i * 7, 1], Color("ffc53d").darkened(0.06 * i))
		19:        # a pillar of rock with a nest on it
			var c := Color("a3a4b0"); rock([-31, 0, -25, -14, -20, -30, -21, -50, 20, -50, 18, -28, 25, -12, 32, 0], c, 0.60); line(-14, -46, -10, -26, c.darkened(0.24), 1.2); line(-10, -26, -14, -8, c.darkened(0.24), 1.2); line(12, -40, 15, -20, c.darkened(0.40), 1.2)
			for q: Array in [[-24, -13], [-20, -30], [18, -28]]: oval(q[0], q[1], 6, 2.6, Color("6aa84c"))
			line(-22, -34, -33, -53, W, 2.4); line(20, -34, 33, -53, D, 2.4); box(-37, -56, 74, 4, L.lightened(0.15)); box(-37, -52, 74, 1.6, D); for x: float in [-35, 34]: line(x, -56, x, -65, W, 2)
			line(-35, -63.6, -22, -63.6, L, 1.4); line(22, -63.6, 34, -63.6, L, 1.4)
			for i in 26: var x := -19.0 + i * 1.5; var y := -57.0 - 2.6 * Pal.hash1(i * 3.0); line(x, y + 1, x + 5.0 * (Pal.hash1(i * 5.0) - 0.2), y - 5, Color("b98a4c").darkened(0.35 * Pal.hash1(i * 7.0)), 1.6); line(x - 3, y, x + 5, y - 1.6, Color("d9ad68").darkened(0.30 * Pal.hash1(i * 9.0)), 1.6)
			arch(0, 0, 13, 17, Color("6d6a7c")); arch(0, 0, 10, 14.6, Color("ffcf7a")); arch(0, 0, 5, 12, Color("8a5530"))


## The head of a horse over a half door.
func _head(x: float, y: float, c: Color) -> void:
	poly([x - 6, y, x - 5, y - 8, x - 1, y - 11.6, x + 0.4, y - 13.4, x + 1.6, y - 11, x + 8, y - 5.6, x + 7.4, y - 3, x + 4.6, y - 2.6, x + 1.6, y - 4.6, x + 2, y], c); poly([x - 7.4, y, x - 6.4, y - 8, x - 1.6, y - 12.4, x - 0.6, y - 10.4, x - 3.6, y - 7, x - 4, y], c.darkened(0.5)); dot(x + 2, y - 8.4, 0.9, Color("1a1220")); dot(x + 6.6, y - 4.6, 0.6, Color("1a1220"))


func _pond(a: float, b: float, c: Color) -> void:
	fan([a, 0, a + 6, -5, b - 6, -5, b, 0, b - 5, 4, a + 5, 4], [c, c.lightened(0.25), c.lightened(0.18), c, c.darkened(0.18), c.darkened(0.18)]); for i in 6: var x := a + 6 + i * (b - a - 18) / 6.0; line(x, -2.6 + (i % 3) * 2.2, x + 7 + 3 * (i % 2), -2.6 + (i % 3) * 2.2, Color(1, 1, 1, 0.55), 0.9)


## A wheel with spokes, or a grindstone without any.
class Wheel extends Art:
	var r := 20.0; var n := 8; var c := Color.WHITE; var paddles := false
	func make(radius: float, spokes: int, col: Color, pad := false) -> Wheel: r = radius; n = spokes; c = col; paddles = pad; return self
	func _draw() -> void:
		for i in n: line(0, 0, cos(i * TAU / n) * r, sin(i * TAU / n) * r, c.darkened(0.3), 1.8)
		ring(0, 0, r, c, 3.0); ring(0, 0, r - 5, c.darkened(0.25), 1.6); dot(0, 0, 3, c)


## The lid of the chest: gold-bound wood, light falling out under it.
class Lid extends Build:
	func _draw() -> void:
		var o := Color("3a1d12"); var red := Color("b4602f"); var gold := Color("ffcb4d")
		var shape := func(g: float) -> PackedVector2Array: return PackedVector2Array([Vector2(-31 - g, 0 + g), Vector2(-31 - g, -7), Vector2(-28 - g * 0.8, -14 - g * 0.6), Vector2(-21, -18.6 - g), Vector2(21, -18.6 - g), Vector2(28 + g * 0.8, -14 - g * 0.6), Vector2(31 + g, -7), Vector2(31 + g, 0 + g)])
		draw_colored_polygon(shape.call(1.4), o); draw_polygon(shape.call(-0.2), PackedColorArray([red.darkened(0.1), red, red.lightened(0.25), red.lightened(0.42), red.lightened(0.30), red, red.darkened(0.15), red.darkened(0.25)]))
		for y: float in [-6.4, -12.6]: line(-29.6, y, 29.6, y, red.darkened(0.40), 1.0)
		for x: float in [-24.0, 0.0, 24.0]: var h := 18.4 if x == 0.0 else 15.8; grad(x - 2.6, -h, 5.2, h, Color("ffe9a0"), gold.darkened(0.2)); box(x - 2.6, -h, 1.1, h, Color("fff5cc"))
		grad(-32, -3.4, 64, 4.4, Color("ffe9a0"), gold.darkened(0.18)); poly([-5, -5, 5, -5, 5, 1, 0, 5, -5, 1], gold.darkened(0.35)); poly([-4, -4.4, 4, -4.4, 4, 0.6, 0, 3.8, -4, 0.6], Color("ffe48c"))


class Twinkle extends Node2D:
	var r := 5.0; var beat := 0.0
	func _draw() -> void: for w: float in [1.0, 0.45]: draw_colored_polygon(PackedVector2Array([Vector2(0, -r * w), Vector2(r * 0.18, -r * 0.18), Vector2(r * w, 0), Vector2(r * 0.18, r * 0.18), Vector2(0, r * w), Vector2(-r * 0.18, r * 0.18), Vector2(-r * w, 0), Vector2(-r * 0.18, -r * 0.18)]), Color("fffbe2"))


class Sails extends Build:
	func _draw() -> void:
		for i in 4:
			draw_set_transform(Vector2.ZERO, i * PI / 2 + 0.4); line(0, 0, 0, -23, Color("6b4a33"), 1.8); poly([1, -5, 7, -5, 7, -22, 1, -22], Color("fff6e4").darkened(0.05 * i)); for y: float in [-9.0, -13.4, -17.8]: line(1, y, 7, y, Color("a58a68"), 0.7)
			draw_rect(Rect2(1, -22, 6, 17), Color("8a6845"), false, 0.8)
		draw_set_transform(Vector2.ZERO); dot(0, 0, 2.6, Color("6b4a33")); dot(-0.5, -0.5, 1.2, Color("c9a06a"))


## The block on the rope of the crane.
class Load extends Build:
	func _draw() -> void: line(0, 0, 0, 16, Color("4b4a5a"), 1.2); line(0, 15, -6, 20, Color("4b4a5a"), 1.0); line(0, 15, 6, 20, Color("4b4a5a"), 1.0); box(-7, 20, 14, 9.6, Color("c3c8d2")); box(-7, 20, 14, 2.4, Color("f3f5f9")); box(3.4, 22.4, 3.6, 7.2, Color(0.15, 0.20, 0.42, 0.28))


class Crystal extends Build:
	func _draw() -> void: poly([0, -11, 5, -2, 0, 9, -5, -2], Color("6fb4ff")); poly([0, -11, 0, 9, -5, -2], Color("d2ecff")); poly([0, -2, 5, -2, 0, 9], Color("4a7fe0")); for q: Array in [[-9, 5, 2.4], [9, -8, 2.0]]: poly([q[0], q[1] - q[2] * 1.8, q[0] + q[2], q[1], q[0], q[1] + q[2] * 1.8, q[0] - q[2], q[1]], Color("a8d4ff"))


class Token extends Build:
	func _draw() -> void: dot(0, 0, 9.4, Color("b87420")); dot(0, 0, 8.4, Color("ffd45e")); ring(0, 0, 6.2, Color("c98a24"), 1.0); poly([-4.4, 3, -5, -3.4, -2.2, -0.6, 0, -4.8, 2.2, -0.6, 5, -3.4, 4.4, 3], Color("b87420"))


class Boat extends Build:
	func _draw() -> void: line(3, -6, 14, -25, Color("6b4a33"), 1.2); line(14, -25, 16, -4, Color(1, 1, 1, 0.7), 0.6); poly([-15, -7, 13, -7, 9, 1.6, -11, 1.6], Color("b8543c")); poly([-15, -7, 13, -7, 12.2, -5, -14.2, -5], Color("fff0d8")); poly([4, -5, 12.2, -5, 9, 1.6, 2, 1.6], Color(0.10, 0.08, 0.3, 0.2)); line(-15, 2, 12, 2, Color(1, 1, 1, 0.6), 0.9)


class Ship extends Build:
	func _draw() -> void:
		var sail := Color("fffaf0"); line(-1, -12, -1, -79, Pal.WOOD, 2.6); line(-18, -12, -18, -56, Pal.WOOD, 2.0); line(-32, -18, -1, -74, Color("5a5468"), 0.7); line(24, -20, -1, -74, Color("5a5468"), 0.7)
		for q: Array in [[-1, -72, 11, 15, 20], [-1, -50, 16, 20, 30], [-18, -52, 7, 10, 26]]:
			var x: float = q[0]; var y: float = q[1]; var a: float = q[2]; var b: float = q[3]; var h: float = q[4]; fan([x - a, y, x + a, y, x + b + 3, y + h * 0.6, x + b, y + h, x - b + 4, y + h, x - b + 5, y + h * 0.5], [sail, sail.darkened(0.06), sail.darkened(0.16), sail.darkened(0.22), sail.darkened(0.08), sail]); line(x - a - 1, y, x + a + 1, y, Pal.WOOD, 1.8); line(x - b + 5, y + h * 0.5, x + b + 2, y + h * 0.5, Color("c9c2cf"), 0.7)
		dot(1, -36, 5.4, Build.guild); poly([-1, 0, 1, 0, 1, 1, -1, 1], sail)
		poly([-31, -20, -22, -13, 14, -13, 20, -21, 26, -22, 19, 2, -23, 2], Color("9a5a34")); poly([-31, -20, -22, -13, 14, -13, 20, -21, 26, -22, 25, -17, 15, -9, -23, -9, -29, -16], Color("c98a4e")); poly([8, -13, 14, -13, 20, -21, 26, -22, 19, 2, 6, 2], Color(0.10, 0.08, 0.3, 0.22)); line(-24, -5, 21, -5, Color("6b3a22"), 1.0); line(-31, -20, -41, -26, Pal.WOOD, 1.8); for i in 4: dot(-15 + i * 8, -7, 1.3, Color("ffd98a"))
		line(-26, 2.4, 22, 2.4, Color(1, 1, 1, 0.75), 1.2)


## Sitting on its nest, wings half open.
class Griffin extends Build:
	var a := Wing.new(); var b := Wing.new()
	func _init() -> void: b.position = Vector2(5, -14); b.scale = Vector2(-0.92, 0.95); b.modulate = Color(0.80, 0.80, 0.90); b.show_behind_parent = true; add_child(b); a.position = Vector2(-3, -14); add_child(a); beat(0.0)
	func beat(t: float) -> void: var u := pow(maxf(0.0, sin(t * 0.8)), 6.0) * sin(t * 9.0); a.rotation = 0.06 * sin(t * 1.2) - 0.26 * u; b.rotation = -a.rotation; position.y = -61.0 - 0.5 * sin(t * 1.2)
	func _draw() -> void:
		var c := Color("d99a45"); var w := Color("fff4e0"); draw_polyline(PackedVector2Array([Vector2(-8, -3), Vector2(-17, -4), Vector2(-20, -11)]), c.darkened(0.2), 2.2, true); dot(-20, -12, 2.6, Color("7a4a28"))
		oval(-3, -6, 10, 8, c); oval(-5, -8, 7, 5, c.lightened(0.18)); oval(5, -11, 7, 10, c.lightened(0.10)); oval(6, -17, 6, 8, w); dot(9, -25, 5.8, w); poly([5, -29, 3, -34, 8.4, -30.6], w); poly([13, -28, 20.4, -24.4, 19, -20.4, 13, -22], Color("ffb52e")); poly([13, -28, 20.4, -24.4, 13, -24.6], Color("ffd778")); dot(11, -26, 1.2, Color("2b2440")); line(5, -4, 6, 0, Color("ffb52e"), 2.4); line(9, -4, 10, 0, Color("ffb52e"), 2.4)


class Wing extends Build:
	func _draw() -> void: poly([0, 0, -6, -12, -20, -23, -31, -25, -27, -18, -30, -16, -24, -11, -26, -8, -18, -4, -19, -1, -8, 3], Color("b8733a")); poly([0, 0, -6, -12, -20, -23, -31, -25, -22, -17, -10, -4], Color("f2c27a")); for q: Array in [[-24, -15], [-20, -8], [-14, -2]]: line(-6, -5, q[0], q[1], Color("8a4f28"), 1.0)
