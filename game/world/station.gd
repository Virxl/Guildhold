class_name Station extends Works
## One business of the guild in its town. The small ones stand by the road, the big ones rise behind them.
## It has four looks and grows with its level. The third is the full one, drawn here; the others are in station_more.gd.

## The levels at which a business looks better, for each row of five. The far ones are levelled later and never get as high.
const STEPS: Array = [[1, 10, 25, 50], [1, 10, 25, 50], [1, 10, 20, 40], [1, 5, 10, 20]]
const FULL := 2              # the look of a business whose level nobody told
const BEST := 3
var spins: Array[Node2D] = []        # what turns, and how fast
var bob: Node2D
var token: Node2D
var flick: Array[Node2D] = []
var flags: Array[Flag] = []
var t := 0.0
var motion := true
var lid: Lid                 # of the treasure chest
var pop := 0.0               # how far a click has thrown the lid open
var full := Vector2.ONE      # its size when nothing moves it
var rises := 0               # how often it was seen to grow


## The look for this level: 0 to 3.
static func look_at_level(index: int, level: int) -> int:
	var at: Array = STEPS[clampi(index / 5, 0, STEPS.size() - 1)]; var n := 0
	while n < BEST and level >= int(at[n + 1]): n += 1
	return n


func setup(index: int, look := FULL) -> Station:
	k = index; t = index * 1.7; step = clampi(look, 0, BEST); _dress(); return self


## Another look. quiet: it is there at once, as after loading.
func grow(look: int, quiet := false) -> void:
	if look == step: return
	var up := look > step; step = clampi(look, 0, BEST)
	var night: Array[Daylight.Light] = []; panes.clear()        # its new windows are found when it is drawn
	for c in get_children():
		if c is Daylight.Light: night.append(c); continue
		remove_child(c); c.queue_free()
	spins.clear(); flick.clear(); flags.clear(); bob = null; token = null; lid = null; _dress(); queue_redraw()
	for l in night: l.had = -1; move_child(l, -1)
	if up and motion and not quiet and is_inside_tree(): _rise()


## It comes up a little, dust flies from its foot and light runs up its walls.
func _rise() -> void:
	rises += 1; scale = full * Vector2(1.04, 0.80); create_tween().tween_property(self, "scale", full, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); burst(1.0)


func burst(much: float) -> void: if motion and is_inside_tree(): var b := Burst.new(); b.much = much; b.tall = [64.0, 72.0, 82.0, 108.0][clampi(k / 5, 0, 3)]; add_child(b)
## One short effect for a new house or a new look: a ring of dust along the ground, a sheet of light going up, and a few sparks. It frees itself.
class Burst extends Node2D:
	const LONG := 1.0
	var u := 0.0; var much := 1.0; var tall := 70.0; var dust := Node2D.new()
	func _init() -> void: material = Daylight.shine(); dust.draw.connect(_dust); add_child(dust)
	func _process(d: float) -> void:
		u += d / LONG; queue_redraw(); dust.queue_redraw(); if u >= 1.0: queue_free()
	func _dust() -> void:
		var o := 1.0 - pow(1.0 - minf(1.0, u * 1.25), 3.0); var a := (1.0 - u) * (1.0 - u) * 0.95
		for i in 14:
			var way := (i - 6.5) / 6.5; var r := (9.0 + 7.0 * o) * (0.8 + 0.5 * Pal.hash1(i * 3.7)); var p := Vector2(way * (34.0 + 24.0 * o), -2.0 - (5.0 + 9.0 * Pal.hash1(i * 5.3)) * o * (1.0 - 0.6 * absf(way)))
			dust.draw_texture_rect(Pal.glow_tex(), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(0.96, 0.91, 0.80, a))
	func _draw() -> void:
		var c := Color("ffd27a"); var up := 1.0 - pow(1.0 - minf(1.0, u * 1.6), 2.0); var a := smoothstep(0.0, 0.08, u) * pow(1.0 - u, 1.6) * much
		draw_texture_rect(Pal.glow_tex(), Rect2(-62, -tall * 0.5 - 62, 124, 124), false, Color(c, 0.75 * a))
		var y := -tall * up; draw_texture_rect(Pal.glow_tex(), Rect2(-58, y - 20, 116, 56), false, Color(c, minf(1.0, 0.95 * a)))
		for i in 9:
			var x := (i - 4.0) * 10.5 + 5.0 * Pal.hash1(i * 7.7); var far := (0.65 + 0.6 * Pal.hash1(i * 3.1)) * (tall + 18.0) * (1.0 - pow(1.0 - u, 2.2)); var s := (3.0 + 2.4 * Pal.hash1(i * 9.1)) * (1.0 - u); var p := Vector2(x * (1.0 + 0.25 * u), -far)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s * 1.6), p + Vector2(s * 0.5, 0), p + Vector2(0, s * 1.6), p + Vector2(-s * 0.5, 0)]), Color("fff3c4", minf(1.0, a * 2.0)))


## All that moves or glows on it.
func _dress() -> void:
	var top := step == BEST; add_child(Pal.shadow(Vector2(0 if top else 5, 0.5), [70, 80, 88, 98][step], 12, 0.5))
	match k:
		0:
			var up := -8.0 if top else 0.0; var halo := Pal.glow(Vector2(-4, -26 + up), 64, Color("ffc53d"), [0.26, 0.36, 0.42, 0.50][step]); halo.show_behind_parent = true; add_child(halo); halo.set_meta("s", halo.modulate.a); flick.append(halo)
			lid = Lid.new(); lid.iron = step == 0; lid.jewels = top; lid.foot = -30.0 + up; lid.position = Vector2(-4, lid.foot); add_child(lid); _pulse(Vector2(-4, -26 + up), 34, Color("ffcf4a"), 0.5 if step == 0 else 0.80)
			for q: Array in [[-23, -31, 5.0], [15, -27, 4.0], [27, -7, 3.6], [-33, -20, 4.4]].slice(0, step + 1): var s := Twinkle.new(); s.r = q[2]; s.position = Vector2(q[0], q[1] + up); s.beat = q[0]; add_child(s); flick.append(s)
		1:
			if top: _sails(Vector2(-20, -40), 0.86, -0.45)
			if step == 1: _sails(Vector2(13, -34.4), 0.8, 0.55)
			elif step > 1: _sails(Vector2(14, -43), 1.0, 0.55)
		2:
			if step > 0: _smoke(Vector2(26, -25) if step > 1 else Vector2(18, -24), 20, 30, 0.6)
			if step > 1: _flag(Vector2(0, -74 if top else -61), 12, 6)
			if top: for x: float in [-38, 38]: _pulse(Vector2(x, -46), 20, Pal.EMBER, 0.6)
		3:
			_smoke(Vector2([24, 24.2, 25, 25][step], [-32, -38, -46, -58][step]), 26, 40); _pulse(Vector2(24, -7), 24, Color("ff8a3c"), 0.6); add_child(Pal.fire(Vector2(24, -2), 10, 9))
			if top: _smoke(Vector2(-26, -54), 20, 30)
		4: if step > 1: bob = Load.new(); bob.position = Vector2(-7, -56); add_child(bob)
		5:
			if step > 1: _flag(Vector2(0, -74 if top else -56), 15, 8)
			if top: for x: float in [-37, 37]: _flag(Vector2(x, -58), 8, 5)
		6:
			var at: Vector2 = [Vector2(-15.5, 0), Vector2(-26.5, 0), Vector2(-25, 0), Vector2(-25, 0)][step]
			_smoke(Vector2(at.x, [-38, -45, -60, -68][step]), 30, 46, 0.62); _pulse(at + Vector2(0, -9), 34, Color("ff7a34"), 0.75); add_child(Pal.fire(at + Vector2(0, -3), 13, 14))
			if top: _flag(Vector2(27, -76), 12, 7)
		7:
			var pot := Vector2([-22, -26, -29, -29][step], -14); add_child(Pal.plume(pot, 20, 34, Color(0.62, 1.0, 0.66, 0.65)))
			if step == 1: _pulse(Vector2(31, -16), 15, Color("7dff8a"), 0.45); _pulse(Vector2(4, -35), 11, Color("9dffa0"), 0.4)
			if step > 1: _pulse(Vector2(27, -27), 34 if top else 25, Color("7dff8a"), 0.55); _pulse(Vector2(-2, -44), 15, Color("9dffa0"), 0.45)
		8:
			_smoke(Vector2([11.5, 16, 23, 23][step], [-43, -51, -65, -65][step]), 24, 36); _pulse(Vector2(0, -12), 46 if step > 0 else 30, Pal.EMBER, 0.30)
			if top: _smoke(Vector2(-22, -74), 24, 36)
		9:
			match step:
				0: _flag(Vector2(-4, -50), 10, 6)
				1: _flag(Vector2(16, -65), 13, 7); _flag(Vector2(-20, -55), 10, 6)
				_: _flag(Vector2(0, -79 if top else -68), 15, 8); _flag(Vector2(-25, -62 if top else -48), 10, 6); _flag(Vector2(26, -62 if top else -48), 10, 6)
		10:
			if step == 0: _pulse(Vector2(1, -30), 20, Color("b48cff"), 0.4)
			if step == 1: _pulse(Vector2(1, -44), 26, Color("b48cff"), 0.7)
			if step > 1: bob = Crystal.new(); bob.position = Vector2(-26 if top else 25, -66); bob.scale = Vector2.ONE * (1.35 if top else 1.0); add_child(bob); _pulse(bob.position, 32 if top else 24, Color("8fc9ff"), 0.7); _pulse(Vector2(1, -57), 32, Color("b48cff"), 0.75)
		11:
			bob = Boat.new(); bob.position = Vector2(-20, 1); add_child(bob); move_child(bob, 1)
			if top: _pulse(Vector2(-27, -65), 40, Color("ffe08a"), 0.8)
		12:
			var s := Ship.new(); s.rank = step; bob = s; bob.position = Vector2(-6 if top else -9, -3); add_child(bob)
			if step > 0: var f := Flag.new().make(Vector2(-1, [0, -62, -78, -86][step]), 14, 6); bob.add_child(f); flags.append(f)
			if step == 1: _pulse(Vector2(40, -33), 18, Pal.EMBER, 0.6)
			if top: _flag(Vector2(33, -76), 10, 6)
		13:
			if step > 0: _pulse(Vector2(0, -14), 44 if step > 1 else 34, Color("ffcf7a"), 0.42)
			if step > 1: _flag(Vector2(0, -75), 13, 7)
			if top: for x: float in [-34, 34]: _flag(Vector2(x, -88), 10, 6)
		14:
			_pulse(Vector2(0, -10), 24, Pal.EMBER, 0.5 if step > 0 else 0.3)
			if step == 1: _pulse(Vector2(-16, -44), 24, Color("5fe0ff"), 0.45); _pulse(Vector2(22, -38), 22, Color("ff8af0"), 0.40)
			if step > 1: _pulse(Vector2(-16, -52), 34, Color("5fe0ff"), 0.55); _pulse(Vector2(22, -46), 30, Color("ff8af0"), 0.50)
			if top: _pulse(Vector2(8, -72), 40, Color("a08cff"), 0.6)
		15:
			match step:
				0: _flag(Vector2(0, -34), 0.1, 0.1)
				1: for x: float in [-29.0, 29.0]: _flag(Vector2(x, -46), 12, 7)
				2: for x: float in [-31.0, 0.0, 31.0]: _flag(Vector2(x, -75 if x == 0.0 else -70), 13, 7)
				3: for x: float in [-38.0, -14.0, 14.0, 38.0]: _flag(Vector2(x, -108 if absf(x) > 20.0 else -96), 9, 6)
			if step > 1: for x: float in [-17.0, 17.0]: _flag(Vector2(x, -43), 9, 24, true)
		16:
			if step == 1: _wheel(Vector2(24, -46), 7.0)
			if step > 1: _wheel(Vector2(20, -72), 13.0 if top else 10.0)
			_pulse(Vector2([24, -6, -14, -14][step], -14), 24 if step == 0 else 30, Color("ffc53d"), 0.55)
		17:
			_pulse(Vector2(0, -16), [22, 28, 34, 40][step], Pal.EMBER, 0.34)
			if step > 1: _flag(Vector2(0, -122 if top else -98), 16, 8)
			if top: _pulse(Vector2(0, -96), 40, Color("ffd45e"), 0.45)
		18:
			if step == 1: for x: float in [-29, 29]: _flag(Vector2(x, -66), 9, 5)
			if step > 1:
				token = Token.new(); token.position = Vector2(0, -34); add_child(token); _pulse(Vector2(0, -34), 28, Color("ffd45e"), 0.42); for x: float in [-33, 33]: _flag(Vector2(x, -91 if top else -80), 11, 6)
			if top: _pulse(Vector2(0, -74), 40, Color("ffd45e"), 0.5)
		19:
			var g := Griffin.new(); g.foot = [-25.0, -45.0, -61.0, -61.0][step]; g.gold = top; g.scale = Vector2.ONE * [0.62, 0.82, 1.0, 1.10][step]; bob = g; add_child(bob); g.beat(0.0)
			if step > 1: _flag(Vector2(0, -47), 14, 26, true)
			if top: for x: float in [-31, 31]: _flag(Vector2(x, -52), 9, 20, true)


func _sails(at: Vector2, z: float, v: float) -> void: var s := Sails.new(); s.position = at; s.scale = Vector2.ONE * z; s.set_meta("v", v); add_child(s); spins.append(s)
func _wheel(at: Vector2, r: float) -> void: var s := Wheel.new().make(r, 8, Color("ffcb4d") if step == BEST else Color("d9a14e")); s.position = at; s.set_meta("v", 0.8); add_child(s); spins.append(s)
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
		else: g.modulate.a = (g.get_meta("s") as float) * (0.84 + 0.16 * sin(t * 1.3)) * (1.0 + pop * 1.1)
	for s in spins: s.rotation += d * (s.get_meta("v") as float)
	match k:
		0: pop = move_toward(pop, 0.0, d * 3.2); var u := pop * pop * (3.0 - 2.0 * pop); lid.position.y = lid.foot - 0.7 * sin(t * 1.8) - 9.0 * u; lid.rotation = -0.13 * u
		4: if bob: bob.rotation = 0.05 * sin(t * 0.9)
		10: if bob: bob.position.y = -66.0 + 2.6 * sin(t * 1.2)
		11, 12: bob.rotation = 0.026 * sin(t * 0.9); bob.position.y = (1.0 if k == 11 else -3.0) + 0.7 * sin(t * 1.3)
		18: if token: token.scale.x = cos(t * 0.9)
		19: (bob as Griffin).beat(t)


func _paint() -> void:
	match step:
		0 when k > 0: first()
		1 when k > 0: second()
		BEST: behind(); put(0, -8.0 if k == 0 else 0.0); _full(); put(); before()
		_: _full()


func _full() -> void:
	var top := step == BEST; var W := Pal.WOOD; var D := Pal.WOOD_D; var L := Pal.WOOD_L; var dark := Color("2b2440")
	match k:
		0:        # the first thing you touch, so the brightest thing in town
			var o := Color("3a1d12"); var red := Color("a9562a"); var gold := Color("ffcb4d") if step > 0 else Color("98a1b3"); var hi := Color("ffe48c") if step > 0 else Color("d3dae6")
			box(-32, -36, 56, 16, Color("5a2414")); box(-31, -31, 54, 12, Color("ffd45e")); box(-29, -30, 50, 4, Color("fffbe0"))
			for q: Array in [[-24, -23, 5], [-15, -25, 5.5], [-5, -24, 5], [5, -26, 5.5], [14, -23, 5]]: coin(q[0], q[1], q[2])
			box(-33, -23, 58, 24, o); grad(-31.6, -21.6, 55.2, 21.2, red.lightened(0.18), red.darkened(0.20))
			for y: float in [-14.4, -7.4]: line(-31, y, 23, y, red.darkened(0.42), 1.0); line(-31, y + 1, 23, y + 1, red.lightened(0.20), 0.6)
			grad(8, -21.6, 15.6, 21.2, Color(0.15, 0.05, 0.25, 0.05), Color(0.15, 0.05, 0.25, 0.30))
			for x: float in [-32.4, -18.0, 6.0, 19.6]: grad(x, -22.4, 5.0, 22.6, gold.lightened(0.25), gold.darkened(0.28)); box(x, -22.4, 1.1, 22.6, hi.lightened(0.35))
			grad(-33, -23.4, 58, 3.4, hi, gold.darkened(0.12)); box(-32.4, -2.4, 56.8, 2.6, gold.darkened(0.22))
			box(-12, -21, 16, 15, o); grad(-11, -20.4, 14, 13.4, hi, gold.darkened(0.15)); dot(-4, -15.4, 2.3, o); poly([-5, -15, -3, -15, -2.2, -9.4, -5.8, -9.4], o)
			if step == 1: for q: Array in [[29, 0.4, 4.2], [35, 1.4, 3.8], [-37, 1.0, 3.8]]: coin(q[0], q[1], q[2])
			if step == 2:
				sack(31, 0.6, 1.35, Color("c79a5e")); sack(-37, 0.6, 1.2, Color("c79a5e")); coin(31, -17.4, 3.4); coin(34, -16.0, 3.0); coin(-37, -15.4, 3.2); heap(33, 2.6, 3, 3.8); heap(-34, 3.0, 2, 4.0); coin(-25, 3.6, 3.6); gem(24.0, 2.4, 2.6, 6.0, 0.6, Color("4fb4ff")); gem(-27, 4.0, 2.4, 6.4, -0.4, Color("ff5d6e"))
		1:        # a windmill, a thatched barn and ripe wheat
			if top:
				var red := Color("b8483a"); wall(-40, 0, 32, 16, red, 1, CREAM); gable(-43, -5, -14, 17, SLATE, red, 3.4); box(-30, -12, 12, 12, CREAM); box(-29, -11, 10, 11, red.darkened(0.28)); line(-29, 0, -19, -11, CREAM, 1.2); line(-19, 0, -29, -11, CREAM, 1.2); box(-26.6, -23, 5.2, 5.4, CREAM); box(-25.6, -22, 3.2, 3.8, NIGHT)
			else: wall(-36, 0, 30, 17, PLASTER, 3); roof(-40, -3, -16, 17, 7, 6, STRAW); box(-26, -12, 11, 12, D); poly([-26, 0, -26, -12, -20.6, -12], W); poly([-15, 0, -15, -12, -20.4, 0], W.lightened(0.1))
			mill(Color("e9a93a") if top else SLATE)
			wheat(-38, 40, 9.0 if top else 7.0)
			if not top: poly([-37, -9, -12, -9, -15, -2, -34, -2], W); poly([-37, -9, -12, -9, -12.6, -7, -36.4, -7], L); oval(-24.5, -9, 11, 9, STRAW, PI, TAU); oval(-26.5, -9, 7, 7, STRAW.lightened(0.25), PI, TAU); for x: float in [-31, -18]: dot(x, -0.4, 4.0, D); dot(x, -0.4, 2.8, L); dot(x, -0.4, 1.0, D)
		2:        # one round roof of cloth over a counter
			for x: float in [-31, 29]: box(x, -40, 2.6, 40, W); box(x, -40, 0.9, 40, L)
			box(-29, -36, 58, 24, Color(0.13, 0.10, 0.28, 0.42)); var red := Color("d8493c"); var cr := Color("fff3dc")
			for i in 8: var a := -38.0 + i * 9.5; var u := -9.0 + i * 2.25; var c := red if i % 2 == 0 else cr; c = c.darkened(0.03 * i); poly([a, -36, u, -59, u + 2.25, -59, a + 9.5, -36], c); oval(a + 4.75, -36.2, 4.75, 4.4, c.darkened(0.12), 0, PI)
			line(0, -58, 0, -74 if top else -68, W, 1.6); line(-9, -59, 9, -59, Color("ffd778"), 1.6)
			if top: for i in 6: var a := -14.0 + i * 28.0 / 6.0; var c := (cr if i % 2 == 0 else red).darkened(0.03 * i); poly([a, -58, a * 0.28, -69, (a + 4.67) * 0.28, -69, a + 4.67, -58], c); oval(a + 2.33, -58.2, 2.33, 3, c.darkened(0.12), 0, PI)
			if top: edge(-38, -36.6, 38, -36.6, 1.8)
			grad(-34, -15, 68, 15, L.lightened(0.12), W); box(-36, -17, 72, 3, L.lightened(0.35)); for i in 8: box(-34 + i * 8.6, -13, 0.8, 13, D)
			for q: Array in [[-31, "e2463b"], [-17, "f5a332"], [-3, "7fbf45"]]:
				for i in 6: dot(q[0] + 2.2 + (i % 3) * 3.8, -19 - int(i / 3) * 3.0 + (i % 2) * 0.4, 2.4, Color(q[1]).darkened(0.10 * (i % 3))); dot(q[0] + 1.6 + (i % 3) * 3.8, -19.8 - int(i / 3) * 3.0, 0.7, Color(1, 1, 1, 0.6))
			for i in 3: oval(14.0, -19 - i * 2.6, 4.6 - i * 0.6, 2.2, Color("d6924a").lightened(0.08 * i))
			oval(26, -20, 7, 5, Color("3b4055")); box(19, -24.4, 14, 2.2, Color("5d647d")); oval(26, -24.6, 5.6, 1.5, Color("f0a04a"))
		3:        # a pointed house with a loaf over the door, and the oven beside it
			var f := Color("f6e3bd")
			if top:
				chimney(-30, -38, 8, 14, Color("c07a5e")); stones(-34, 0, 46, 20, Color("d3c7b2"), 2.0, 4.6); wall(-36, -19, 50, 14, f, 5); gable(-40, 18, -32, 29, SLATE, f, 4.6); spike(-11, -62, 6); loaf(-11, -41.4, 1.05); for x: float in [-30, -14.6, 1.4]: pane(x, -30, 6, 7)
				door(-24, 0, 11, 16, Color("c2643a")); pane(-11, -14, 19, 8); awning(-15, 12, -15, 6, 6, RED, 1.0)
			else:
				stones(-32, 0, 44, 6, Color("b9b2a6"), 2.0, 3.0); wall(-32, -5, 44, 21, f, 3); gable(-35, 15, -26, 28, SLATE, f); loaf(-10, -35, 1.0); door(-22, 0, 10, 18, Color("c2643a")); pane(-9, -20, 17, 9)
			box(-11, -6 if top else -9, 21, 2, L.lightened(0.2)); for i in 4: oval(-7.4 + i * 5, -7.6 if top else -10.6, 2.5, 1.9, Color("dd984a").lightened(0.1 * (i % 2)))
			chimney(20, -14, 9, 42 if top else 32, Color("c07a5e")); oven()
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
			stall(-24, Color("8f5c3a")); stall(2, Color("e0d3c0"))
			roof(-41, 41, -23, 20, 9, 9, SLATE.darkened(0.04))
			if top:
				wall(-13, -24, 26, 25, Color("f0dfbd"), 2); gable(-18, 18, -47, 19, SLATE.darkened(0.04), Color("f0dfbd"), 3.6); ring(0, -53, 3.6, GOLD, 2.0, -PI * 1.25, PI * 0.25); box(-6, -42, 12, 15, NIGHT); oval(0, -28, 6, 6, STRAW, PI, TAU); line(0, -66, 0, -75, W, 1.4)
				for x: float in [-37, 37]: line(x, -26, x, -59, W, 1.6); knob(x, -59, 1.8)
			else: gable(-10, 10, -30, 17, SLATE.darkened(0.04), Color("f0dfbd"), 3.0); ring(0, -34.4, 3.6, Color("7b5a34"), 1.8, -PI * 1.25, PI * 0.25); line(0, -46, 0, -57, W, 1.4)
			horse(26, 1, 1.08 if top else 0.98, Color("f1ece4") if top else Color("5a3a2c"), -1, true)
			oval(-37, 1, 7, 8, Color("e2b552"), PI, TAU); line(-42, -3, -32, -4, Color("b58836"), 0.9)
		6:        # a stone house, a tall chimney and the forge under it
			var s := Color("9a9dab"); stones(-14, 0, 50, 25, s, 4.0); roof(-20, 41, -24, 20, 9, 8, Color("55647f"))
			forge(29.0 if top else 21.0)
			box(-6, -20, 24, 20, dark); box(-8, -22, 28, 2.6, BEAM); box(-8, -22, 2.4, 22, BEAM); box(18, -22, 2.4, 22, BEAM); grad(-6, -19.4, 24, 19, Color(1.0, 0.5, 0.2, 0.35), Color(1.0, 0.5, 0.2, 0.08))
			shield(28, -12); anvil()
		7:        # a narrow crooked house with a steep hat, and a big green flask
			var v := Color("7a63c4"); stones(-20, 0, 34, 7, Color("a9a6b4"), 2.0, 3.5); poly([-19, -6, -22, -34, 17, -34, 14, -6], PLASTER.darkened(0.06)); poly([6, -6, 7, -34, 17, -34, 14, -6], SHADE); line(-19, -6, -22, -34, BEAM, 2); line(14, -6, 17, -34, BEAM.darkened(0.2), 2); line(-22, -34, 17, -34, BEAM, 2.4)
			fan([-27, -32, -13, -50, -6, -70, -1, -77, 3, -66, 12, -48, 22, -32], [v.darkened(0.05), v.lightened(0.2), v.lightened(0.35), v.lightened(0.35), v, v.darkened(0.1), v.darkened(0.3)]); poly([-1, -77, 3, -66, 12, -48, 22, -32, 5, -32, 1, -52], Color(0.10, 0.06, 0.30, 0.26))
			for q: Array in [[-24, 19, -36.6], [-20, 15.6, -42], [-15, 12, -47.6], [-10, 8, -56]]: line(q[0], q[2], q[1], q[2], v.darkened(0.28), 0.9)
			line(-27, -31.4, 22, -31.4, v.darkened(0.45), 2); dot(-2, -44, 6, BEAM); dot(-2, -44, 4.6, Color("b8ff9a")); line(-6, -44, 2, -44, BEAM, 1); line(-2, -48, -2, -40, BEAM, 1); pane(-17, -26, 18, 13, Color("ffe7a0")); for q: Array in [[-14.6, "e0453f"], [-9.4, "4e8ef0"], [-4.6, "5cc85a"], [-0.8, "c464e0"]]: dot(q[0], -15.4, 2.1, Color(q[1])); box(q[0] - 0.7, -19.4, 1.4, 3, Color(q[1]).lightened(0.4))
			door(7.4, 0, 8.4, 17, Color("5f4aa3")); line(15, -42, 30, -42, Color("3a3f52"), 1.8); line(27, -42, 27, -38, Color("3a3f52"), 1.0); flask(27, -25, 1.25 if top else 1.0, GOLD if top else Color("a8713f"))
			if top: edge(-27, -31.8, 22, -31.8, 2.4); edge(-15, -47.8, 12, -47.8, 2.0); knob(-1, -77, 2.6)
			cauldron(-29, 0)
		8:        # two floors under a broad roof, every window lit
			stones(-34, 0, 68, 20, Color("c3baab"), 6.0); wall(-37, -19, 74, 19, PLASTER, 6); roof(-42, 42, -37, 24, 10, 10); chimney(18, -52, 9, 15); gable(-13, 11, -42, 22, SLATE, PLASTER, 3.4); pane(-4.4, -50, 7, 7)
			for x: float in [-33, -20.6, -8.4, 4.0, 16.2, 28.4]: pane(x + 0.6, -32, 5.4, 8)
			for x: float in [-29, 19]: pane(x, -15, 10, 8)
			door(0, 0, 12, 17, Color("a5562f")); box(-10, -20.6, 20, 2.4, SLATE.lightened(0.1))
			line(-31, -21, -31, -18, Color("3a3f52"), 1); arm(-36, -24, -0.5); mug(-45, -20, Color("ffc53d") if top else Color("e8a63e"))
			if top: chimney(-27, -52, 9, 20); for x: float in [-29, 15]: gable(x, x + 15, -40, 17, SLATE, PLASTER, 3.0); pane(x + 5, -46, 5, 5)
			barrel(26, 1, 0.8); barrel(34, 1, 0.8, Color("9b6640"))
		9:        # three tents and what is sold under them
			for q: Array in [[-25, 15, 27, 47, "4fa05a"], [26, 14, 27, 47, "ef9a3a"], [0, 21, 34, 67, "3f7fc4"]]:
				tent(q[0], q[1], q[2], q[3] + (3 if top and q[0] == 0 else 8 if top else 0), Color(q[4]))
			box(-15, -10, 30, 10, L); box(-17, -12, 34, 2.6, L.lightened(0.35)); for i in 4: poly([-14 + i * 7.4, -12, -13 + i * 7.4, -18, -8.6 + i * 7.4, -18, -7.6 + i * 7.4, -12], [Color("c8443a"), Color("e9b84a"), Color("4e8ef0"), Color("9a5fc4")][i])
			crate(-36, 1, 12, 9, Color("b98553")); crate(24, 1, 12, 9, Color("b98553")); barrel(20, 1, 0.75)
			for i in 3: dot(-33 + i * 3.2, -9, 2, Color("e2463b")); dot(27 + i * 3.2, -9, 2, Color("7fbf45"))
		10:        # a slim tower with a bent hat, light in the top room
			var s := Color("c6c3d6"); var v := Color("5a62c8"); stones(-34, 0, 25, 17, s, 3.0); oval(-21.5, -16, 13.5, 13, Color("c98a24") if top else Color("3f7fc4"), PI, TAU); oval(-24, -17, 8, 9, Color("ffd45e") if top else Color("7db7ee"), PI, TAU); box(-36, -17.6, 29, 2.4, GOLD); line(-22, -25, -32, -36, Color("4b4a5a"), 4.4); line(-22.8, -26, -32.8, -37, Color("d9b45e"), 1.4); pane(-25, -11, 7, 7, Color("d9c2ff"))
			fan([-13, 0, -8.6, -14, -8.6, -52, 10, -52, 10, -14, 15, 0], [s.darkened(0.1), s.lightened(0.2), s.lightened(0.25), s, s.darkened(0.12), s.darkened(0.2)]); poly([5, 0, 5, -52, 10, -52, 10, -14, 15, 0], Color(0.10, 0.08, 0.36, 0.24))
			for i in 9: line(-9 + (i % 2) * 5, -7 - i * 5, -2 + (i % 2) * 6, -7 - i * 5, s.darkened(0.22), 0.9)
			poly([-15, -54, -9, -48, 10.6, -48, 16.6, -54], s.darkened(0.3)); box(-15, -65, 31.6, 12, s.lightened(0.08)); box(7, -65, 9.6, 12, SHADE); for x: float in [-11.4, -2, 7.4]: arch(x + 2.4, -54, 5.6, 10, dark); arch(x + 2.4, -54, 4.2, 8.8, Color("d9b0ff"))
			fan([-21, -63, -10, -71, -3, -82, 8, -89, 6, -80, 12, -71, 23, -63], [v, v.lightened(0.25), v.lightened(0.4), v.lightened(0.4), v, v.darkened(0.15), v.darkened(0.3)]); poly([8, -89, 6, -80, 12, -71, 23, -63, 7, -63, 2, -76], Color(0.05, 0.03, 0.30, 0.28)); line(-21, -63, 23, -63, GOLD, 2); dot(8, -89, 1.8, Color("ffe08a"))
			door(1, 0, 9, 16, Color("5a3f94")); pane(-1.4, -38, 5, 8, Color("d9c2ff"), Color("5d5a78"))
		11:        # water, a hut on posts, a pier, the catch on a line
			pond(-42, 42, Color("4a9fd6")); for x: float in [2, 13, 24, 34]: line(x, 1, x, -13, D, 2.4)
			var c := Color("b9c7cf"); wall(4, -13, 32, 19, c, 3, Color("5b6b7c")); for i in 5: line(6, -16 - i * 3.4, 34, -16 - i * 3.4, Color("8fa1ad"), 0.8)
			var u := -15.0 if top else 0.0
			if top: wall(1, -31, 38, 16, c.lightened(0.2), 4, Color("5b6b7c")); for x: float in [5, 16, 28]: pane(x, -43, 7, 7)
			roof(-1 - (3 if top else 0), 41 + (2 if top else 0), -31 + u, 18, 7, 7); pane(22, -27, 9, 8); door(12, -13, 8, 14, Color("4f7690")); box(-4, -13.6, 44, 3, L.lightened(0.15)); box(-4, -10.6, 44, 1.6, D)
			var fc := Color("ffd45e") if top else Color("e9eef5"); poly([12, -42 + u, 18, -47 + u, 27, -46 + u, 32, -42 + u, 27, -38 + u, 18, -37.6 + u], fc); poly([14, -42 + u, 8, -47 + u, 8.6, -37 + u], fc); poly([13, -41.6 + u, 18, -39 + u, 27, -39 + u, 32, -42 + u, 27, -38 + u, 18, -37.6 + u], fc.darkened(0.28)); dot(27.6, -43 + u, 1.0, dark)
			line(-38, 0, -38, -35, W, 2.4); line(-9, 0, -9, -35, W, 2.4); line(-40, -33, -7, -33, L, 2.0)
			for i in 4: fish(-33.6 + i * 6.8, -32, 1.0, Color("cfdce8").darkened(0.05 * i))
		12:        # a ship under sail beside the quay
			pond(-43, 43, Color("3d8fcf")); stones(20, 2, 22, 12, Color("b9b2a6"), 7.0); box(19, -12, 24, 2.2, Color("e0d8c8")); crate(31, -12, 11, 9); crate(33, -21, 8, 7, Color("bd8c5c")); barrel(26, -12, 0.75)
			line(38, -10, 38, -52, W, 3); line(39, -50, 20, -56, W, 2.4); line(38, -34, 25, -54, W, 1.6); line(21, -55, 21, -34, Color("4b4a5a"), 1.0); crate(16.6, -26, 9, 8, Color("c99a66"))
		13:        # a round front, red curtains, a lit stage
			var s := Color("f3e6cf"); stones(-38, 0, 76, 4, Color("d8cdbb"), 2.0, 4.0); stones(-36, -4, 72, 40, Color("dccdb2"), 9.0, 5.0)
			oval(0, -43, 36, 27, Color("3b74b4"), PI, TAU); oval(-5, -43, 28, 24, Color("5f9cdb"), PI, TAU); oval(5, -43, 26, 21, Color("3b74b4"), PI, TAU); for a: float in [-0.75, -0.35, 0.35, 0.75]: line(sin(a) * 34, -43 - cos(a) * 25, sin(a) * 26, -43, Color("2f5f98"), 1.0)
			box(-39, -46, 78, 5, s); box(-39, -46, 78, 1.4, Color("fffaf0")); box(-39, -41.4, 78, 1.4, GOLD); line(0, -70, 0, -76, W, 1.4)
			arch(0, -4, 50, 38, GOLD); arch(0, -4, 46, 35.6, Color("4a1420")); fan([-17, -4, -17, -24, 0, -32, 17, -24, 17, -4], [Color("ffcf7a"), Color("c8743a"), Color("8a3a34"), Color("c8743a"), Color("ffcf7a")])
			for w: float in [-1.0, 1.0]:
				poly([0, -39, w * 13, -37, w * 21, -30, w * 23, -4, w * 12, -4, w * 14, -14, w * 11, -24], Color("d23b3b").darkened(0.0 if w < 0 else 0.16)); for i in 3: line(w * (15 + i * 2.6), -32 + i, w * (15.4 + i * 2.8), -4, Color("8e2230"), 1.0); line(w * 12.4, -16, w * 22, -13, GOLD, 1.6); box(w * 31 - 3, -41, 6, 37, s.darkened(0.0 if w < 0 else 0.12)); box(w * 31 - 3, -41, 1.8, 37, Color("fffaf0")); box(w * 31 - 4.4, -7, 8.8, 3, s.darkened(0.1))
			box(-24, -6, 48, 3, L); for i in 7: dot(-18 + i * 6, -6.6, 1.3, Color("fff3b8"))
			mask(-7, -51, Color("fff6e0"), 1.0); mask(7, -51, Color("ffd45e"), -1.0)
		14:        # a dark hill grown through with crystals
			var c := Color("7d7f98"); gem(-19, -34, 7, 40, -5, Color("3fc4ee")); gem(-7, -40, 5, 28, 1, Color("6f8cf5")); gem(22, -30, 7, 36, 5, Color("e567d8")); rock([-42, 0, -38, -24, -25, -42, -10, -50, 6, -46, 20, -38, 34, -24, 42, 0], c, 0.62)
			gem(-32, -4, 5, 22, -4, Color("56d8c8")); gem(33, -4, 5.4, 24, 4, Color("9a72f2")); gem(13, -30, 3, 13, 2, Color("3fc4ee")); gem(-15, -33, 3, 12, -1, Color("e567d8"))
			arch(0, 0, 26, 26, Color("1d1830")); for x: float in [-13.6, 10.6]: box(x, -24, 3.4, 24, L if x < 0 else W)
			box(-17, -27, 34, 4.4, L.lightened(0.15)); box(-17, -23.4, 34, 1, D); dot(-9, -19, 1.8, Color("ffe9ac"))
			line(-20, 1.4, 20, 1.4, Color("6b7488"), 1.4); poly([-10, -12, 10, -12, 7.4, -2.6, -7.4, -2.6], Color("5a4a48")); box(-11, -13, 22, 2, Color("8b7a70")); gem(-5, -12.6, 2.6, 7, -1, Color("3fc4ee")); gem(0.6, -12.6, 3, 9, 0, Color("e567d8")); gem(5.8, -12.6, 2.4, 6, 1, Color("7ce06a")); dot(-5, -1.4, 2.4, dark); dot(5, -1.4, 2.4, dark)
		15:        # a ring of arches with flags round the top
			var s := Color("e6cb9c"); var h := -76.0 if top else -53.0; oval(0, h, 42, 9, s.darkened(0.42)); oval(0, h + 2, 38, 6.6, Color("caa56c")); 
			if top: tier(42, -76, -52, 9)
			tier(42, -53, -28, 7); tier(42, -28, -5, 7, 3); gate()
			for w: float in [-1.0, 1.0]: line(w * 7, -27, w * -7, -41, Color("eef3fa"), 2.2); line(w * 8, -29.6, w * 4, -26, GOLD, 1.8)
			if top: for x: float in [-14.0, 14.0]: line(x, -70, x, -97, W, 1.6)
			else: for x: float in [-31.0, 0.0, 31.0]: line(x, -50 if x != 0.0 else -46, x, -76 if x == 0.0 else -71, W, 1.6)
		16:        # a winding tower over a hill with gold in it
			var c := Color("a88a6c"); rock([-42, 0, -39, -22, -29, -42, -14, -52, 0, -44, 10, -26, 18, 0], c, 0.66)
			for q: Array in [[-34, -26, -28, -34], [-28, -34, -22, -33], [-20, -45, -12, -41], [-4, -36, 2, -28], [-36, -10, -31, -15]]: line(q[0], q[1], q[2], q[3], Color("ffcf4a"), 2.8); line(q[0], q[1] - 0.6, q[2], q[3] - 0.6, Color("fff0b0"), 1.0)
			arch(-14, 0, 22, 26, Color("2a1a18")); for x: float in [-26, -5]: box(x, -22, 3.2, 22, L if x < -20 else W)
			box(-29, -25, 30, 4.4, L.lightened(0.15)); box(-29, -21.4, 30, 1, D)
			for s: float in [-1.0, 1.0]: line(20 + s * 17, 0, 20 + s * 5, -72, L if s < 0 else W, 3.2)
			for i in 4: var y := -16.0 * i; var a := 17.0 - 12.0 * -y / 72.0; var b := 17.0 - 12.0 * (16 - y) / 72.0; line(20 - a, y, 20 + b, y - 16, W.darkened(0.15), 1.4); line(20 + a, y, 20 - b, y - 16, W.darkened(0.15), 1.4); line(20 - b, y - 16, 20 + b, y - 16, L, 2)
			line(26, -66, 40, 0, Color("4b4a5a"), 1.0); wall(26, 0, 17, 15, Color("c08a58"), 1); roof(23, 46, -14, 10, 4, 4, Color("e9a93a") if top else SLATE)
			line(-30, 1.6, 18, 1.6, Color("6b7488"), 1.4); poly([-16, -13, 6, -13, 3.4, -2.6, -13.4, -2.6], Color("5a4a48")); box(-17, -14, 24, 2, Color("8b7a70")); for q: Array in [[-12, -14.6, 3.4], [-6, -16, 4.2], [0.4, -15, 3.6], [-9, -18, 3], [-3, -19, 2.8]]: dot(q[0], q[1], q[2], Color("d9962e")); dot(q[0] - 0.6, q[1] - 0.8, q[2] * 0.7, Color("ffd95e"))
			dot(-11, -1.4, 2.4, dark); dot(1, -1.4, 2.4, dark)
		17:        # a temple of white stone with a gold coin in the gable
			var s := Color("f4eee2"); for i in 3: box(-42 + i * 2.4, -3 - i * 3, 84 - i * 4.8, 3, s.darkened(0.05 + 0.05 * (i % 2))); box(-42 + i * 2.4, -3 - i * 3, 84 - i * 4.8, 0.9, Color.WHITE)
			grad(-34, -54, 68, 45, Color("a9b4cc"), Color("8390ae")); box(-9, -40, 18, 31, Color("6a4a2c")); box(-8, -39, 16, 30, Color("e0a63e")); box(-8, -39, 7.4, 30, Color("f8cf6a")); line(0, -39, 0, -9, Color("6a4a2c"), 1.2); dot(-2, -23, 1.1, Color("6a4a2c")); dot(2, -23, 1.1, Color("6a4a2c"))
			for x: float in [-32, -17, 11, 26]: box(x + 6, -52, 3, 43, Color(0.12, 0.15, 0.36, 0.24)); grad(x, -52, 6.6, 43, s, s.darkened(0.08)); box(x + 4.2, -52, 2.4, 43, Color(0.12, 0.15, 0.36, 0.16)); box(x, -52, 1.6, 43, Color.WHITE); box(x - 1.6, -54, 9.8, 3, s); box(x - 1.6, -11.6, 9.8, 2.8, s.darkened(0.06))
			box(-40, -61, 80, 7.4, s); box(-40, -61, 80, 1.4, Color.WHITE); box(-40, -55, 80, 1.4, GOLD); poly([-44, -61, 0, -86, 44, -61], SLATE.darkened(0.12)); poly([-44, -61, 0, -86, 0, -82, -36, -61], SLATE.lightened(0.28)); poly([-34, -62, 0, -80.4, 34, -62], s.darkened(0.05)); poly([0, -80.4, 34, -62, 4, -62], SHADE); coin(0, -68.4, 6.8); line(0, -110 if top else -86, 0, -123 if top else -99, Color("8b93a8"), 1.6)
			for x: float in [-38, 36]: box(x - 1.4, -15, 5, 3, GOLD); dot(x + 1, -17, 2.6, Color("fff0b0"))
		18:        # a strong house with a golden dome and round towers
			var s := Color("dcd6cc"); put(0, -18 if top else 0); oval(0, -48, 19, 20, Color("c98a24"), PI, TAU); oval(-3, -48, 14.6, 18, Color("ffcf4e"), PI, TAU); oval(-6, -50, 6, 12, Color("fff0a8"), PI, TAU); box(-20, -50, 40, 3, Color("fff0b0"))
			poly([-6, -67, -7.4, -76, -3.4, -71.4, 0, -79, 3.4, -71.4, 7.4, -76, 6, -67], Color("ffd45e")); dot(0, -79.6, 1.5, Color("e2463b")); put()
			stones(-31, 0, 62, 46, s, 5.0, 5.0); for i in 7: box(-29 + i * 8.8, -51, 5.4, 5.4, s.lightened(0.08).darkened(0.03 * i))
			var c := Color("f0ab34") if top else SLATE; var u := -11.0 if top else 0.0
			for x: float in [-33, 33]: stones(x - 8.6, 0, 17.2, 56 - u, s.lightened(0.06) if x < 0 else s.darkened(0.12), x, 5.0); poly([x - 11, -55 + u, x, -74 + u, x + 11, -55 + u], c.darkened(0.12) if top else c); poly([x - 11, -55 + u, x, -74 + u, x - 1, -55 + u], c.lightened(0.28)); pane(x - 2.4, -46 + u, 4.8, 8); line(x, -73 + u, x, -81 + u, W, 1.3)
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


## A wheel with spokes, or a grindstone without any.
class Wheel extends Art:
	var r := 20.0; var n := 8; var c := Color.WHITE; var paddles := false
	func make(radius: float, spokes: int, col: Color, pad := false) -> Wheel: r = radius; n = spokes; c = col; paddles = pad; return self
	func _paint() -> void:
		for i in n: line(0, 0, cos(i * TAU / n) * r, sin(i * TAU / n) * r, c.darkened(0.3), 1.8)
		ring(0, 0, r, c, 3.0); ring(0, 0, r - 5, c.darkened(0.25), 1.6); dot(0, 0, 3, c)


## The lid of the chest: gold-bound wood, light falling out under it.
class Lid extends Build:
	var iron := false; var jewels := false; var foot := -30.0
	func _paint() -> void:
		var o := Color("3a1d12"); var red := Color("b4602f"); var gold := Color("98a1b3") if iron else Color("ffcb4d"); var hi := Color("d3dae6") if iron else Color("ffe9a0")
		var lid_ := func(g: float) -> PackedVector2Array: return PackedVector2Array([Vector2(-31 - g, 0 + g), Vector2(-31 - g, -7), Vector2(-28 - g * 0.8, -14 - g * 0.6), Vector2(-21, -18.6 - g), Vector2(21, -18.6 - g), Vector2(28 + g * 0.8, -14 - g * 0.6), Vector2(31 + g, -7), Vector2(31 + g, 0 + g)])
		flat_(lid_.call(1.4), o); shades(lid_.call(-0.2), PackedColorArray([red.darkened(0.1), red, red.lightened(0.25), red.lightened(0.42), red.lightened(0.30), red, red.darkened(0.15), red.darkened(0.25)]))
		for y: float in [-6.4, -12.6]: line(-29.6, y, 29.6, y, red.darkened(0.40), 1.0)
		for x: float in [-24.0, 0.0, 24.0]: var h := 18.4 if x == 0.0 else 15.8; grad(x - 2.6, -h, 5.2, h, hi, gold.darkened(0.2)); box(x - 2.6, -h, 1.1, h, hi.lightened(0.4))
		grad(-32, -3.4, 64, 4.4, hi, gold.darkened(0.18)); poly([-5, -5, 5, -5, 5, 1, 0, 5, -5, 1], gold.darkened(0.35)); poly([-4, -4.4, 4, -4.4, 4, 0.6, 0, 3.8, -4, 0.6], hi)
		if jewels: for q: Array in [[-24, "ff5d6e"], [0, "4fb4ff"], [24, "ff5d6e"]]: poly([q[0], -13.4, q[0] + 3.4, -9.6, q[0], -5.8, q[0] - 3.4, -9.6], Color("6b3a12")); poly([q[0], -12.4, q[0] + 2.5, -9.6, q[0], -6.8, q[0] - 2.5, -9.6], Color(q[1])); poly([q[0], -12.4, q[0], -9.6, q[0] - 2.5, -9.6], Color(q[1]).lightened(0.5))


class Twinkle extends Art:
	var r := 5.0; var beat := 0.0
	func _paint() -> void: for w: float in [1.0, 0.45]: flat_(PackedVector2Array([Vector2(0, -r * w), Vector2(r * 0.18, -r * 0.18), Vector2(r * w, 0), Vector2(r * 0.18, r * 0.18), Vector2(0, r * w), Vector2(-r * 0.18, r * 0.18), Vector2(-r * w, 0), Vector2(-r * 0.18, -r * 0.18)]), Color("fffbe2"))


class Sails extends Build:
	func _paint() -> void:
		for i in 4:
			turn_to(Vector2.ZERO, i * PI / 2 + 0.4); line(0, 0, 0, -23, Color("6b4a33"), 1.8); poly([1, -5, 7, -5, 7, -22, 1, -22], Color("fff6e4").darkened(0.05 * i)); for y: float in [-9.0, -13.4, -17.8]: line(1, y, 7, y, Color("a58a68"), 0.7)
			frame_(1, -22, 6, 17, Color("8a6845"), 0.8)
		turn_to(); dot(0, 0, 2.6, Color("6b4a33")); dot(-0.5, -0.5, 1.2, Color("c9a06a"))


## The block on the rope of the crane.
class Load extends Build:
	func _paint() -> void: line(0, 0, 0, 16, Color("4b4a5a"), 1.2); line(0, 15, -6, 20, Color("4b4a5a"), 1.0); line(0, 15, 6, 20, Color("4b4a5a"), 1.0); box(-7, 20, 14, 9.6, Color("c3c8d2")); box(-7, 20, 14, 2.4, Color("f3f5f9")); box(3.4, 22.4, 3.6, 7.2, Color(0.15, 0.20, 0.42, 0.28))


class Crystal extends Build:
	func _paint() -> void: poly([0, -11, 5, -2, 0, 9, -5, -2], Color("6fb4ff")); poly([0, -11, 0, 9, -5, -2], Color("d2ecff")); poly([0, -2, 5, -2, 0, 9], Color("4a7fe0")); for q: Array in [[-9, 5, 2.4], [9, -8, 2.0]]: poly([q[0], q[1] - q[2] * 1.8, q[0] + q[2], q[1], q[0], q[1] + q[2] * 1.8, q[0] - q[2], q[1]], Color("a8d4ff"))


class Token extends Build:
	func _paint() -> void: dot(0, 0, 9.4, Color("b87420")); dot(0, 0, 8.4, Color("ffd45e")); ring(0, 0, 6.2, Color("c98a24"), 1.0); poly([-4.4, 3, -5, -3.4, -2.2, -0.6, 0, -4.8, 2.2, -0.6, 5, -3.4, 4.4, 3], Color("b87420"))


class Boat extends Build:
	func _paint() -> void: line(3, -6, 14, -25, Color("6b4a33"), 1.2); line(14, -25, 16, -4, Color(1, 1, 1, 0.7), 0.6); poly([-15, -7, 13, -7, 9, 1.6, -11, 1.6], Color("b8543c")); poly([-15, -7, 13, -7, 12.2, -5, -14.2, -5], Color("fff0d8")); poly([4, -5, 12.2, -5, 9, 1.6, 2, 1.6], Color(0.10, 0.08, 0.3, 0.2)); line(-15, 2, 12, 2, Color(1, 1, 1, 0.6), 0.9)


class Ship extends Build:
	var rank := 2
	func _paint() -> void:
		var sail := Color("fffaf0")
		if rank == 0: _small(sail); return
		if rank == 1: _middle(sail); return
		if rank == 3: line(17, -14, 17, -62, Pal.WOOD, 2.0); _sail(17, -58, 7, 10, 28, sail.darkened(0.08)); turn_to(Vector2(0, 0), 0.0, Vector2(0.96, 1.08))
		line(-1, -12, -1, -79, Pal.WOOD, 2.6); line(-18, -12, -18, -56, Pal.WOOD, 2.0); line(-32, -18, -1, -74, Color("5a5468"), 0.7); line(24, -20, -1, -74, Color("5a5468"), 0.7)
		for q: Array in [[-1, -72, 11, 15, 20], [-1, -50, 16, 20, 30], [-18, -52, 7, 10, 26]]:
			var x: float = q[0]; var y: float = q[1]; var a: float = q[2]; var b: float = q[3]; var h: float = q[4]; _sail(x, y, a, b, h, sail)
		dot(1, -36, 5.4, Build.guild); poly([-1, 0, 1, 0, 1, 1, -1, 1], sail)
		poly([-31, -20, -22, -13, 14, -13, 20, -21, 26, -22, 19, 2, -23, 2], Color("9a5a34")); poly([-31, -20, -22, -13, 14, -13, 20, -21, 26, -22, 25, -17, 15, -9, -23, -9, -29, -16], Color("c98a4e")); poly([8, -13, 14, -13, 20, -21, 26, -22, 19, 2, 6, 2], Color(0.10, 0.08, 0.3, 0.22)); line(-24, -5, 21, -5, Color("6b3a22"), 1.0); line(-31, -20, -41, -26, Pal.WOOD, 1.8); for i in 4: dot(-15 + i * 8, -7, 1.3, Color("ffd98a"))
		if rank == 3: line(-30, -19.4, -22, -12.4, GOLD, 2.4); line(-22, -12.4, 14, -12.4, GOLD, 2.4); line(14, -12.4, 20, -20.4, GOLD, 2.4); line(20, -20.8, 26, -21.6, GOLD, 2.4); dot(-41, -26, 2.6, Color("ffd45e")); turn_to()
		line(-26, 2.4, 22, 2.4, Color(1, 1, 1, 0.75), 1.2)
	func _sail(x: float, y: float, a: float, b: float, h: float, sail: Color) -> void:
		fan([x - a, y, x + a, y, x + b + 3, y + h * 0.6, x + b, y + h, x - b + 4, y + h, x - b + 5, y + h * 0.5], [sail, sail.darkened(0.06), sail.darkened(0.16), sail.darkened(0.22), sail.darkened(0.08), sail])
		if rank == 3: for i in [1, 3]: var u: float = i / 5.0; var e := u + 0.2; var c := Color("d8493c").darkened(0.05 * i); fan([lerpf(x - a, x + a, u), y, lerpf(x - a, x + a, e), y, lerpf(x - b + 5, x + b + 3, e), y + h * 0.55, lerpf(x - b + 4, x + b, e), y + h, lerpf(x - b + 4, x + b, u), y + h, lerpf(x - b + 5, x + b + 3, u), y + h * 0.55], [c, c, c, c.darkened(0.12), c.darkened(0.12), c])
		line(x - a - 1, y, x + a + 1, y, Pal.WOOD, 1.8); line(x - b + 5, y + h * 0.5, x + b + 2, y + h * 0.5, Color("c9c2cf"), 0.7)
	func _small(sail: Color) -> void:
		line(-4, -4, -4, -36, Pal.WOOD, 1.8); poly([-2, -35, -2, -11, 13, -11], sail.darkened(0.08)); poly([-6, -31, -6, -11, -15, -11], sail); poly([-21, -10, 17, -10, 12, 1.6, -15, 1.6], Color("9a5a34")); poly([-21, -10, 17, -10, 16, -7, -20, -7], Color("c98a4e")); line(-20, 2.4, 16, 2.4, Color(1, 1, 1, 0.75), 1.2)
	func _middle(sail: Color) -> void:
		line(-1, -10, -1, -62, Pal.WOOD, 2.4); line(-27, -15, -1, -58, Color("5a5468"), 0.7); line(20, -15, -1, -58, Color("5a5468"), 0.7); _sail(-1, -53, 13, 17, 34, sail); dot(1, -35, 4.6, Build.guild)
		poly([-28, -16, -20, -10, 12, -10, 17, -16, 22, -17, 16, 2, -20, 2], Color("9a5a34")); poly([-28, -16, -20, -10, 12, -10, 17, -16, 22, -17, 21, -13, 13, -7, -21, -7, -26, -13], Color("c98a4e")); line(-28, -16, -36, -21, Pal.WOOD, 1.6); line(-22, 2.4, 18, 2.4, Color(1, 1, 1, 0.75), 1.2)


## Sitting on its nest, wings half open.
class Griffin extends Build:
	var foot := -61.0; var gold := false
	var a := Wing.new(); var b := Wing.new()
	func _init() -> void: b.position = Vector2(5, -14); b.scale = Vector2(-0.92, 0.95); b.modulate = Color(0.80, 0.80, 0.90); b.show_behind_parent = true; add_child(b); a.position = Vector2(-3, -14); add_child(a); beat(0.0)
	func beat(t: float) -> void: var u := pow(maxf(0.0, sin(t * 0.8)), 6.0) * sin(t * 9.0); a.rotation = 0.06 * sin(t * 1.2) - 0.26 * u; b.rotation = -a.rotation; position.y = foot - 0.5 * sin(t * 1.2)
	func _paint() -> void:
		var c := Color("d99a45"); var w := Color("fff4e0"); band_(PackedVector2Array([Vector2(-8, -3), Vector2(-17, -4), Vector2(-20, -11)]), c.darkened(0.2), 2.2, true); dot(-20, -12, 2.6, Color("7a4a28"))
		oval(-3, -6, 10, 8, c); oval(-5, -8, 7, 5, c.lightened(0.18)); oval(5, -11, 7, 10, c.lightened(0.10)); oval(6, -17, 6, 8, w); dot(9, -25, 5.8, w); poly([5, -29, 3, -34, 8.4, -30.6], w); poly([13, -28, 20.4, -24.4, 19, -20.4, 13, -22], Color("ffb52e")); poly([13, -28, 20.4, -24.4, 13, -24.6], Color("ffd778")); dot(11, -26, 1.2, Color("2b2440")); line(5, -4, 6, 0, Color("ffb52e"), 2.4); line(9, -4, 10, 0, Color("ffb52e"), 2.4)
		if gold: poly([-1, -14, 11, -14, 10, -7, 5, -3, 0, -7], Color("c98a24")); poly([0, -13.4, 6, -13.4, 5, -4.4, 1, -7.4], Color("ffe48c")); poly([4, -30, 3.4, -35.6, 6.4, -32.6, 9, -37, 11.4, -32.4, 14.6, -35, 13.6, -29.4], Color("ffcf4e")); dot(9, -31.4, 1.2, Color("e2463b"))


class Wing extends Build:
	func _paint() -> void: poly([0, 0, -6, -12, -20, -23, -31, -25, -27, -18, -30, -16, -24, -11, -26, -8, -18, -4, -19, -1, -8, 3], Color("b8733a")); poly([0, 0, -6, -12, -20, -23, -31, -25, -22, -17, -10, -4], Color("f2c27a")); for q: Array in [[-24, -15], [-20, -8], [-14, -2]]: line(-6, -5, q[0], q[1], Color("8a4f28"), 1.0)
