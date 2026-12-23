class_name Stuff extends Node2D
## Everything loose in a raid: dust, smoke, fire, splinters, banknotes, coins, hats. One node draws all of it.

class Bit:
	var kind := ""; var p := Vector2.ZERO; var v := Vector2.ZERO; var r0 := 4.0; var r1 := 4.0; var life := 1.0; var age := 0.0; var c := Color.WHITE; var g := 0.0; var drag := 0.0; var rot := 0.0; var spin := 0.0; var foot := 1e9; var still := false; var z := Vector2(4, 2)

static var _blob: GradientTexture2D
var bits: Array[Bit] = []
var m := 1.0               # size of things: 1 in the full window


## A round patch of paint: solid, with a short soft edge.
static func blob() -> GradientTexture2D:
	if _blob == null:
		var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.66, 0.86, 1.0]); g.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0.42), Color(1, 1, 1, 0)])
		_blob = GradientTexture2D.new(); _blob.gradient = g; _blob.fill = GradientTexture2D.FILL_RADIAL; _blob.fill_from = Vector2(0.5, 0.5); _blob.fill_to = Vector2(1.0, 0.5); _blob.width = 96; _blob.height = 96
	return _blob


func add(kind: String, p: Vector2, v: Vector2, life: float, c: Color, r0 := 4.0, r1 := 4.0, g := 0.0, drag := 0.0) -> Bit:
	var b := Bit.new(); b.kind = kind; b.p = p; b.v = v; b.life = life; b.c = c; b.r0 = r0; b.r1 = r1; b.g = g; b.drag = drag; bits.append(b); return b


## A kick of dust from the road.
func dust(p: Vector2, v: Vector2, r := 7.0, life := 0.9) -> void: add("puff", p + Vector2(randf_range(-4, 4), randf_range(-2, 2)) * m, v, life * randf_range(0.8, 1.25), Color("d9a77a", 0.55).darkened(randf_range(0.0, 0.16)), r * 0.45 * m, r * randf_range(1.2, 1.9) * m, -16.0 * m, 1.6)


func step(d: float) -> void:
	var left: Array[Bit] = []
	for b in bits:
		b.age += d
		if b.age >= b.life: continue
		left.append(b)
		if b.still: continue
		b.v *= exp(-b.drag * d); b.v.y += b.g * d
		if b.kind == "note": b.p.x += sin(b.age * 3.1 + b.spin) * 26.0 * m * d
		b.p += b.v * d; b.rot += b.spin * d
		if b.p.y > b.foot and b.v.y > 0.0:
			b.p.y = b.foot
			if b.kind == "note" or b.v.y < 60.0 * m: b.still = true; b.rot = snappedf(b.rot, TAU if b.kind == "hat" else PI)
			else: b.v *= Vector2(0.55, -0.38); b.spin *= 0.5
	bits = left; queue_redraw()


func _draw() -> void:
	# clouds in layers, first every outline and then every lit side, so that many puffs become one cloud
	var tex := blob()
	for layer in 3:
		for b in bits:
			var u := b.age / b.life; var r := 0.0; var at := b.p; var c := b.c
			match b.kind:
				"puff", "smoke":
					if layer == 2: continue
					r = lerpf(b.r0, b.r1, 1.0 - pow(1.0 - u, 2.2)) * (1.0 - 0.55 * smoothstep(0.45, 1.0, u)); c.a *= (1.0 - smoothstep(0.35, 1.0, u)) * smoothstep(0.0, 0.05, u)
					if layer == 1: at += Vector2(-0.16, -0.24) * r; r *= 0.70; c = Color(c.lightened(0.15), c.a * 0.8)
				"fire":
					r = lerpf(b.r0, b.r1, 1.0 - pow(1.0 - u, 3.0)); var a := 1.0 - smoothstep(0.62, 1.0, u)
					match layer:
						0: c = Color("ff9a3c").lerp(Color("dd4f26"), smoothstep(0.1, 0.45, u)).lerp(Color("5e2e25"), smoothstep(0.5, 0.95, u))
						1: at += Vector2(-0.05, 0.10) * r; r *= 0.72 * (1.0 - 0.45 * smoothstep(0.4, 0.9, u)); c = Color("ffd968").lerp(Color("ff9338"), smoothstep(0.15, 0.5, u)).lerp(Color("b8482a"), smoothstep(0.55, 0.9, u))
						2: at += Vector2(-0.05, 0.18) * r; r *= 0.46 * (1.0 - smoothstep(0.15, 0.6, u)); c = Color("fffbe2").lerp(Color("ffe383"), smoothstep(0.1, 0.4, u))
					c.a = a
				_: continue
			if r > 0.2: draw_texture_rect(tex, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, c)
	for b in bits:
		var out := 1.0 - smoothstep(0.55, 1.0, b.age / b.life)
		match b.kind:
			"spark": draw_line(b.p, b.p - b.v * 0.035, Color(b.c.lerp(Color("ff7a2c"), b.age / b.life), out), b.r0 * m, true)
			"note":
				var turn := cos(b.age * 5.0 + b.spin * 2.0) if not b.still else 1.0; draw_set_transform(b.p, b.rot, Vector2(1.0, maxf(0.16, absf(turn)) if not b.still else 0.45) * m); draw_rect(Rect2(-5, -2.8, 10, 5.6), Color(b.c.darkened(0.42), out)); draw_rect(Rect2(-4.3, -2.1, 8.6, 4.2), Color(b.c.lightened(0.10 if turn > 0.0 else -0.0), out)); draw_circle(Vector2.ZERO, 1.35, Color(b.c.darkened(0.34), out)); draw_set_transform(Vector2.ZERO)
			"coin": draw_set_transform(b.p, 0.0, Vector2(maxf(0.25, absf(cos(b.age * 14.0 + b.rot))), 1.0) * m); draw_circle(Vector2.ZERO, 2.5, Color("7c4d18", out)); draw_circle(Vector2.ZERO, 1.9, Color("ffd766", out)); draw_set_transform(Vector2.ZERO)
			"plank": draw_set_transform(b.p, b.rot, Vector2.ONE * m); draw_rect(Rect2(-b.z / 2, b.z), Color(b.c, out)); draw_rect(Rect2(-b.z / 2, Vector2(b.z.x, b.z.y * 0.3)), Color(b.c.lightened(0.18), out)); draw_set_transform(Vector2.ZERO)
			"rifle": draw_set_transform(b.p, b.rot, Vector2.ONE * m); draw_rect(Rect2(-13, -1.6, 10, 3.6), Color("6a4028", out)); draw_rect(Rect2(-4, -1.2, 19, 1.9), Color("3a3536", out)); draw_set_transform(Vector2.ZERO)
			"hat": draw_set_transform(b.p, b.rot, Vector2.ONE * 1.5 * m); draw_colored_polygon(PackedVector2Array([Vector2(-4.4, 0), Vector2(-3.6, -5.6), Vector2(0, -4.8), Vector2(3.6, -5.6), Vector2(4.4, 0)]), Color(b.c, out)); draw_colored_polygon(PackedVector2Array([Vector2(-8.4, -1.8), Vector2(-5, 0.2), Vector2(5, 0.2), Vector2(8.4, -1.8), Vector2(5, 1.6), Vector2(-5, 1.6)]), Color(b.c.darkened(0.2), out)); draw_set_transform(Vector2.ZERO)
			"flash":        # at the end of a barrel
				var v := PackedVector2Array(); for i in 14: v.append(b.p + Vector2.from_angle(b.rot + i * TAU / 14.0) * (b.r1 if i % 2 == 0 else b.r1 * 0.42) * (1.0 - 0.3 * b.age / b.life))
				draw_colored_polygon(v, Color("ffd46a")); draw_circle(b.p, b.r1 * 0.36, Color("fff8e0"))


class MoneyBag extends Node2D:
	## Money for whoever clicks on it. It flies, bounces and lies there for a while.
	const EASY := 34.0         # how near a click must be, in the measures of the world: about 68 across
	var v := Vector2.ZERO; var foot := 0.0; var age := 0.0; var life := 8.0; var m := 1.0; var hot := false; var taken := false; var squash := 0.0; var still := false; var motion := true; var light: Sprite2D; var big := 0.0


	func _ready() -> void:
		light = Pal.glow(Vector2(0, -13), 46, Color("ffd36a"), 0.0); light.show_behind_parent = true; add_child(light); scale = Vector2.ONE * m


	func step(d: float) -> void:
		age += d
		if not still:
			v.y += 720.0 * m * d; position += v * d; rotation = clampf(v.x * 0.0016, -0.5, 0.5) * (1.0 if v.y < 0.0 else 0.6)
			if position.y > foot and v.y > 0.0:
				position.y = foot; squash = minf(1.0, v.y / (420.0 * m)); v *= Vector2(0.5, -0.42)
				if absf(v.y) < 46.0 * m: still = true; rotation = 0.0
		squash = move_toward(squash, 0.0, d * 5.0); big = lerpf(big, 1.0 if hot else 0.0, 1.0 - exp(-d * 18.0)); var beat := 0.5 + 0.5 * sin(age * 5.0) if motion else 0.5
		scale = Vector2(1.0 + 0.22 * squash, 1.0 - 0.26 * squash) * m * (1.0 + 0.05 * beat + 0.14 * big); light.modulate.a = (0.50 + 0.25 * beat + 0.25 * big) * smoothstep(0.0, 0.2, age)
		if life - age < 1.6: modulate.a = 0.35 + 0.65 * absf(cos((life - age) * 7.0)) if motion else 1.0        # hurry
		queue_redraw()


	func _draw() -> void:
		draw_set_transform(Vector2(0, foot - position.y) / scale.y, -rotation, Vector2(1, 0.22)); draw_circle(Vector2.ZERO, 15.0, Color(0.09, 0.03, 0.04, 0.40), true, -1, true); draw_set_transform(Vector2.ZERO)
		var a := PackedVector2Array(); var half := [[5.0, -28.5], [3.4, -23.6], [8.4, -20.4], [12.8, -13.6], [13.8, -6.6], [11.0, -0.8], [5.0, 0.2]]
		for q: Array in half: a.append(Vector2(q[0], q[1]))
		for i in half.size(): var q: Array = half[half.size() - 1 - i]; a.append(Vector2(-q[0], q[1]))
		var edge := a.duplicate(); edge.append(a[0]); draw_polyline(edge, Color("fff0c4") if hot else Color("ffdf98", 0.9), 5.0, true); draw_polyline(edge, Color("3b2414"), 2.6, true)
		draw_colored_polygon(a, Color("d8be8e")); draw_colored_polygon(PackedVector2Array([Vector2(3.4, -23.6), Vector2(8.4, -20.4), Vector2(12.8, -13.6), Vector2(13.8, -6.6), Vector2(11, -0.8), Vector2(5, 0.2), Vector2(2.4, 0.2), Vector2(8.0, -8.0), Vector2(6.6, -16.0)]), Color("b0935f")); draw_colored_polygon(PackedVector2Array([Vector2(-8.0, -19.0), Vector2(-5.0, -20.4), Vector2(-9.4, -10.0), Vector2(-12.0, -8.0), Vector2(-11.6, -13.4)]), Color("eeddb6"))
		draw_line(Vector2(-4.6, -23.8), Vector2(4.6, -23.8), Color("7a4a24"), 2.8, true); draw_line(Vector2(4.0, -23.6), Vector2(7.6, -19.4), Color("7a4a24"), 1.4, true)
		var f := Kit.serif(); draw_set_transform(Vector2(-5.0, -4.4), 0.0, Vector2.ONE * 0.5); draw_string(f, Vector2.ZERO, "$", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color("4a2a12")); draw_set_transform(Vector2.ZERO)
