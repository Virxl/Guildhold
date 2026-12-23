class_name Person extends Node2D
## One small outlaw. The parts are drawn once; only their positions move.

enum Job {WALK, HAMMER, HAUL, REST, GREET}
var job := Job.REST
var who := ""
var cloak := Color.WHITE
var speed := 26.0
var goal := 0.0
var wait := 0.0
var t := 0.0
var body: Art
var legs: Array[Art] = []
var arm: Art
var load_: Art
var lamp: Node2D
var flame: Sprite2D


class Part extends Art:
	var kind := "": set = _kind
	func _kind(k: String) -> void: if k != kind: kind = k; queue_redraw()
	var c := Color.WHITE; var look := {}; var clasp := Pal.EMBER; var masked := false; var fine := false        # fine is for pictures; in the yard a face is a few pixels wide
	func _init(k := "", col := Color.WHITE) -> void: kind = k; c = col
	# true shapes instead of soft-edged ones, so a face is as sharp close up as from far away
	func dot(x: float, y: float, r: float, col: Color) -> void:
		var v := PackedVector2Array()
		for i in 20: v.append(Vector2(x, y) + Vector2.from_angle(i * TAU / 20) * r)
		draw_colored_polygon(v, col)
	func line(x1: float, y1: float, x2: float, y2: float, col: Color, w := 2.0) -> void: draw_line(Vector2(x1, y1), Vector2(x2, y2), col, w)
	func _draw() -> void:
		match kind:
			"body": _figure()
			"leg": poly([-1.5, 0, 1.5, 0, 1.35, 3.0, -1.35, 3.0], Color("3f4757")); poly([-1.6, 2.4, 1.6, 2.4, 1.5, 4.5, 3.4, 5.4, 3.4, 6.3, -1.2, 6.3, -1.7, 6.3], Color("4a2c1c")); line(-1.6, 2.6, 1.6, 2.6, Color("7a4e30"), 0.7); dot(-2.1, 5.4, 0.45, Color("d8b46a"))
			"arm": _sleeve(); dot(0, 7.5, 1.15, Pal.SKINS[look.get("skin", 1)])
			"hammer": _sleeve(); line(-1, 7, 7.5, 7.5, Pal.WOOD_L, 1.6); box(6, 4.6, 3, 6, Pal.STONE_L)
			"gun": _sleeve(); poly([-0.9, 6.6, 1.3, 6.6, 1.1, 9.4, -0.9, 9.4], Color("5a3520")); box(-0.9, 8.6, 1.9, 6.4, Color("33302f")); box(-0.9, 8.6, 0.6, 6.4, Color("8d8781")); box(-1.3, 9.0, 2.7, 2.2, Color("4a4544")); dot(0, 7.5, 1.15, Pal.SKINS[look.get("skin", 1)])
			"rifle": line(-3.4, 12.0, -0.6, 3.0, Color("6a4028"), 2.2); line(-1.4, 5.6, 4.4, -13.0, Color("3a3536"), 1.4)
			"match": _sleeve(); line(0.6, 7.6, 3.4, 10.4, Color("e8d6ae"), 0.7); dot(0, 7.5, 1.15, Pal.SKINS[look.get("skin", 1)])
			"hat":        # their own hat, waved in the air
				_sleeve(); draw_set_transform(Vector2(0.4, 6.4), PI, Vector2.ONE * 0.92)
				if look.get("bare", 0) == 3: _stetson(Color("9a7146"), Color("bd9462"), Color("4b2d1c"), 1.12)
				else: _stetson(Color("35292a"), Color("4d3c3b"), clasp.lerp(Color("c9a35e"), 0.6), 1.0)
				draw_set_transform(Vector2.ZERO); dot(0, 7.5, 1.15, Pal.SKINS[look.get("skin", 1)])
			"keg": barrel(0, 5, 0.92, Color("9a4a34")); box(-3.6, -2.6, 7.2, 4.0, Color("ead3a2")); sign_text("TNT", 0, 1.0, 6.4, 3.8, Color("7a1f14"))
			"crate": crate(-6, -1, 12, 9, Color("a87a50"))
			"sack": poly([-5.4, -2, -6.2, -5.4, -4.2, -9.0, -1.4, -10.2, -2.2, -12.4, 2.2, -12.4, 1.4, -10.2, 4.2, -9.0, 6.2, -5.4, 5.4, -2], Color("cdb488")); poly([1.4, -10.2, 4.2, -9.0, 6.2, -5.4, 5.4, -2, 1.6, -2, 2.6, -6], Color("a88e62")); line(-1.7, -10.3, 1.7, -10.3, Color("6b4a2c"), 0.8); line(-1.6, -7.6, 1.4, -7.6, Color("5d4a2a"), 0.7); line(-1.6, -5.9, 1.4, -5.9, Color("5d4a2a"), 0.7); line(-1.6, -4.2, 1.4, -4.2, Color("5d4a2a"), 0.7); line(-0.1, -8.6, -0.1, -3.2, Color("5d4a2a"), 0.6)
			"lantern": line(-1.0, 0.9, 0, 0, Pal.WOOD_L, 0.45); line(0, 0, 1.0, 0.9, Pal.WOOD_L, 0.45); poly([-1.9, 2.1, -0.9, 0.8, 0.9, 0.8, 1.9, 2.1], Color("3d3a48")); box(-1.6, 2.1, 3.2, 3.9, c.lerp(Color("7a4a24"), 0.25)); poly([-0.95, 5.8, -0.75, 4.1, 0.0, 2.6, 0.75, 4.1, 0.95, 5.8], c.lightened(0.55)); line(-1.6, 2.1, -1.6, 6.0, Color("3d3a48"), 0.4); line(1.6, 2.1, 1.6, 6.0, Color("3d3a48"), 0.4); box(-2.0, 5.9, 4.0, 0.75, Color("3d3a48"))


	func _sleeve() -> void: poly([-1.5, -0.4, 1.5, -0.4, 1.35, 6.4, -1.35, 6.4], c.darkened(0.16)); poly([-1.5, -0.4, -0.5, -0.4, -0.5, 6.4, -1.35, 6.4], c.darkened(0.04)); box(-1.5, 5.7, 3.0, 0.9, Color("5b4536"))


	## Three-quarter view, facing right. Drawn so that it still holds up ten times this size.
	func _figure() -> void:
		var edge := Color("20140f"); var skin := Pal.SKINS[look.get("skin", 1)]; var shade := skin.darkened(0.20); var hair := Pal.HAIRS[look.get("tint", 1)]; var h: int = look.get("hair", 1); var hat: int = look.get("hat", 0); var beard: int = look.get("beard", 0); var dark := c.darkened(0.30)
		poly([-6.7, -4.0, -6.1, -14.2, -4.0, -19.2, 3.9, -19.2, 5.8, -14.6, 6.9, -4.0], edge)
		_head(true); draw_set_transform(Vector2.ZERO)
		# shirt and gun belt
		poly([-2, -18.6, 3.8, -18.4, 5.0, -4.6, -0.4, -4.6], Color("d9c7a4")); poly([3.0, -18.4, 3.8, -18.4, 5.0, -4.6, 3.6, -4.6], Color("b8a27c")); line(2.0, -15.4, 2.2, -10.4, Color("a8926c"), 0.45); for y: float in [-14.2, -12.2]: dot(2.05, y, 0.32, Color("6d5840"))
		poly([-0.6, -8.4, 4.9, -8.6, 5.0, -4.6, -0.4, -4.6], Color("4d5566")); poly([-1.6, -9.6, 4.7, -9.2, 4.8, -7.7, -1.6, -8.1], Color("4b2d1c")); box(1.7, -9.55, 1.8, 1.8, Color("e0b45c")); box(2.2, -9.1, 0.8, 0.9, Color("4b2d1c"))
		# the open coat
		poly([3.0, -18.7, 5.2, -14.4, 6.2, -4.5, 4.7, -4.5, 4.1, -12], dark)
		poly([-6.0, -4.5, -5.5, -14, -3.6, -18.7, 0.2, -18.7, 0.9, -13, -0.5, -4.5], c); poly([-6.0, -4.5, -5.5, -14, -3.6, -18.7, -2.6, -18.7, -4.2, -13.5, -4.6, -4.5], c.lightened(0.17)); poly([-0.9, -16, 0.9, -13, -0.5, -4.5, -1.6, -4.5], c.darkened(0.16)); poly([0.2, -18.7, 1.3, -14.6, 0.2, -13.2, -0.9, -17.6], c.lightened(0.12))
		line(-3.0, -13, -3.3, -4.9, c.darkened(0.20), 0.5); line(-5.9, -5.0, -0.5, -5.0, c.lightened(0.10), 0.6)
		# holster
		poly([-3.5, -9.4, -1.0, -9.2, -0.9, -5.0, -1.8, -3.9, -3.0, -4.3], Color("5a3520")); line(-3.4, -8.2, -1.0, -8.0, Color("8a5a36"), 0.5); poly([-3.3, -11.6, -1.9, -11.7, -1.5, -9.2, -2.8, -9.2], Color("2a201c")); line(-3.0, -11.2, -2.4, -9.6, Color("8a5a36"), 0.7)
		# neck and scarf
		poly([-1.1, -20.2, 1.7, -20.2, 1.9, -17.4, -1.4, -17.4], shade); var scarf := clasp.lerp(Color("9a3b2a"), 0.45).darkened(0.08); poly([-3.4, -19.3, 3.6, -19.3, 3.3, -17.4, 1.6, -16.4, 0.9, -14.4, -0.4, -16.4, -2.6, -17.2], scarf); poly([-3.4, -19.3, -0.6, -19.3, -0.4, -16.4, -2.6, -17.2], scarf.lightened(0.14))
		if fine: draw_polyline(PackedVector2Array([Vector2(-6.0, -4.6), Vector2(-5.5, -14), Vector2(-3.6, -18.7)]), Color(clasp.lerp(Color("ffd69a"), 0.5), 0.45), 0.5, true); dot(-5.3, -13.0, 1.25, shade); dot(-5.5, -13.2, 1.0, skin)
		else: draw_polyline(PackedVector2Array([Vector2(-6.1, -4.6), Vector2(-5.6, -14), Vector2(-3.7, -18.8)]), Color("f2b274", 0.85), 0.65, true)
		_head(false); draw_set_transform(Vector2.ZERO)


	func oval(x: float, y: float, rx: float, ry: float, col: Color) -> void:
		var v := PackedVector2Array()
		for i in 28: v.append(Vector2(x, y) + Vector2.from_angle(i * TAU / 28) * Vector2(rx, ry))
		draw_colored_polygon(v, col)
	## A band round the head from one angle to another (0 is right, a quarter is down), then back along the points given.
	func band(rx: float, ry: float, from: float, to: float, back: Array, col: Color, y := 0.0) -> void:
		var v := PackedVector2Array()
		for i in 25: v.append(Vector2(0, y) + Vector2.from_angle(lerpf(from, to, i / 24.0) * TAU) * Vector2(rx, ry))
		for i in range(0, back.size(), 2): v.append(Vector2(back[i], back[i + 1]))
		draw_colored_polygon(v, col)


	## The head by itself: round, looking at you and a little to the right. Two dots and a line, nothing else. Its middle is 0, 0 and it is about ten wide.
	func _head(behind: bool) -> void:
		var skin := Pal.SKINS[look.get("skin", 1)]; var hair := Pal.HAIRS[look.get("tint", 1)]; var h: int = look.get("hair", 1); var hat: int = look.get("hat", 0); var beard: int = look.get("beard", 0); var edge := Color("20140f"); var low := hair.darkened(0.16)
		draw_set_transform(Vector2(0.3, -23.0), 0.0, Vector2.ONE * 0.96)
		if behind:
			oval(0, 0, 5.4, 5.3, edge)
			if h == 3: oval(-0.2, 1.6, 6.3, 6.6, edge); oval(-0.2, 1.5, 5.9, 6.2, low)
			elif h == 5 and hat in [0, 4]: oval(-2.3, -5.2, 2.5, 2.3, edge); oval(-2.3, -5.2, 2.1, 1.9, low)
			elif h == 6: oval(0, 0.6, 5.9, 5.5, edge); oval(0, 0.5, 5.5, 5.1, low)
			return
		oval(0, 0, 4.9, 4.8, skin)
		# the face: two dots and a line, like a stickman
		if beard > 0: band(4.95, 5.0 if beard == 1 else 6.9, 0.045, 0.455, [-3.7, 2.2, -2.2, 3.3, 0.5, 3.75, 3.1, 3.3, 4.2, 2.2], hair)
		var ink := Color("120c0c"); for x: float in [-1.2, 2.3]: oval(x, 0.1, 0.62, 0.62, ink)
		line(-0.6, 2.3, 1.7, 2.3, ink, 0.46)
		if masked:        # the scarf pulled up over the nose for a job
			var cloth := clasp.lerp(Color("9a3b2a"), 0.45).darkened(0.08); band(5.1, 5.3, 0.0, 0.5, [-4.9, 0.7, -2.0, 1.5, 0.8, 1.15, 3.4, 1.4, 4.9, 0.7], cloth); band(5.1, 5.3, 0.30, 0.49, [-4.9, 0.8, -2.8, 1.5], cloth.lightened(0.14))
		# hair
		if h > 0:
			if hat > 0 or h in [1, 4, 5]: band(5.15, 5.2, 0.53, 1.0, [4.5, -1.3, 3.0, -2.5, 0.4, -2.75, -2.2, -1.9, -4.0, -0.2], hair)
			if hat == 0:
				match h:
					2:
						for i in 9: var v := Vector2.from_angle(lerpf(0.47, 1.03, i / 8.0) * TAU) * Vector2(4.7, 4.6); dot(v.x, v.y, 1.75, hair)
						for q: Array in [[-2.2, -3.0, 1.6], [0.3, -3.6, 1.7], [2.6, -3.1, 1.5]]: dot(q[0], q[1], q[2], hair)
					3: band(5.3, 5.3, 0.46, 1.03, [4.5, 0.2, 3.7, -1.4, 1.9, -2.9, 0.9, -4.0, -0.5, -2.7, -3.0, -1.4, -4.1, 0.6], hair)
					6: band(5.35, 5.3, 0.42, 1.08, [4.4, 1.6, 4.2, -0.8, 2.8, -2.0, 0.6, -2.4, -2.2, -2.0, -3.8, -0.8, -4.1, 1.6], hair)
			if h == 4: for i in 4: oval(-4.6 - 0.25 * i, 2.6 + 2.1 * i, 1.35 - 0.12 * i, 1.35, hair if i % 2 == 0 else low)
			elif h == 2 and hat in [1, 2, 3]: for x: float in [-4.6, 4.6]: dot(x, -0.6, 1.3, hair)
		# something on the head
		match hat:
			1: _stetson(Color("35292a"), Color("4d3c3b"), clasp.lerp(Color("c9a35e"), 0.6), 1.0)
			2: band(5.0, 5.6, 0.5, 1.0, [], Color("3b2a22"), -2.4); band(5.0, 5.6, 0.53, 0.72, [-1.4, -6.0, -3.4, -3.0], Color("5a4234"), -2.4); poly([-5.0, -2.5, -4.9, -3.9, 4.9, -3.9, 5.0, -2.5], Color("1f1512")); oval(0.1, -2.3, 6.9, 1.0, Color("3b2a22"))
			3: _stetson(Color("9a7146"), Color("bd9462"), Color("4b2d1c"), 1.12)
			4: var cloth := clasp.lerp(Color("8a5a4a"), 0.72); oval(-5.4, -0.9, 1.5, 0.95, cloth.darkened(0.2)); poly([-5.6, -0.8, -7.0, 2.6, -5.6, 2.9, -4.7, -0.4], cloth.darkened(0.12)); band(5.35, 5.4, 0.51, 1.0, [4.4, -1.9, 1.5, -3.0, -2.0, -2.7, -4.5, -0.6], cloth); band(4.6, 4.7, 0.62, 0.78, [0.0, -3.7, -2.4, -3.1], cloth.lightened(0.14))


	## A wide hat with a pinched crown and the brim turned up at the sides.
	func _stetson(col: Color, light: Color, ribbon: Color, wide: float) -> void:
		var w := 8.6 * wide; poly([-4.5, -2.4, -4.3, -5.8, -3.5, -8.7, -1.5, -9.4, 0.2, -8.5, 1.9, -9.4, 3.8, -8.7, 4.5, -5.8, 4.7, -2.4], col); poly([-4.5, -2.4, -4.3, -5.8, -3.5, -8.7, -1.5, -9.4, -2.2, -5.6, -2.3, -2.4], light); poly([-4.5, -2.6, -4.45, -4.2, 4.65, -4.2, 4.7, -2.6], ribbon)
		var v := PackedVector2Array()
		for i in 17: var u := i / 8.0 - 1.0; v.append(Vector2(u * w, -1.7 - 2.5 * pow(absf(u), 2.6)))
		for i in 17: var u := 1.0 - i / 8.0; v.append(Vector2(u * w * 0.97, -3.2 - 1.6 * pow(absf(u), 2.6)))
		draw_colored_polygon(v, col.darkened(0.22)); draw_polyline(v.slice(17), light, 0.45, true)


## The version with every detail, for a picture.
func fine() -> Person:
	for q in find_children("*", "", true, false): if q is Part: (q as Part).fine = true
	lamp.scale = Vector2.ONE; return self


## What a person looks like. Yours is chosen when you begin; the others have always looked the same.
static func look_of(i: int) -> Dictionary:
	var all := [[1, 1, 1, 3, 0], [0, 4, 5, 1, 0], [4, 2, 0, 3, 1], [1, 6, 6, 2, 2], [3, 5, 0, 4, 0], [2, 1, 2, 1, 2], [5, 3, 0, 3, 0], [1, 5, 4, 0, 0], [3, 0, 0, 1, 1], [0, 3, 7, 3, 0], [4, 1, 6, 2, 2], [2, 4, 1, 1, 0]]
	var a: Array = all[i] if i < 12 else [int(Pal.hash1(i * 1.9) * 6.9), int(Pal.hash1(i * 2.7) * 6.9), int(Pal.hash1(i * 4.3) * 7.9), int(Pal.hash1(i * 6.1) * 4.9), int(Pal.hash1(i * 8.3) * 2.0)]
	return {skin = a[0], hair = a[1], tint = a[2], hat = a[3], beard = a[4]}


func setup(name_: String, col: Color, fire_col: Color, i: int, look := {}) -> Person:
	if look.is_empty(): look = look_of(i)
	add_child(Pal.shadow(Vector2(0, 0.6), 21, 5.5)); col = col.lerp(Color.from_hsv(0, 0, col.get_luminance()), 0.14); who = name_; cloak = col; t = i * 1.37; speed = 21.0 + Pal.hash1(i * 3.0) * 11
	for x in [-2.0, 2.0]: var l := Part.new("leg", col); l.position = Vector2(x, -5.6); add_child(l); legs.append(l)
	body = Part.new("body", col); (body as Part).look = look; (body as Part).clasp = fire_col; add_child(body)
	arm = Part.new("arm", col); (arm as Part).look = look; arm.position = Vector2(2.5, -15.5); add_child(arm)
	load_ = Part.new("crate"); load_.position = Vector2(7.4, -7.4); load_.visible = false; add_child(load_)
	lamp = Part.new("lantern", Color("ffc46b")); lamp.position = Vector2(-6.2, -13); lamp.scale = Vector2.ONE * 1.25; add_child(lamp)
	lamp.add_child(Pal.glow(Vector2(0, 4), 15, Color("ffb454"), 0.42))
	flame = Pal.fire(Vector2(0, -26), 11, 17, fire_col); flame.visible = false; add_child(flame); flame.add_child(Pal.glow(Vector2(0, -2), 6, fire_col, 0.0))
	scale = Vector2.ONE * 1.32
	return self


## One frame of a raid: what somebody does with their arms and legs. sit is for the saddle.
var arm2: Part
var kick := 0.0            # a shot throws the arm back
func pose(k: String, d: float, sit := false) -> void:
	t += d; kick = move_toward(kick, 0.0, d * 3.2); var w := 0.0; var a := 0.1 * sin(t); var y := 0.35 * sin(t * 1.6); var lean := 0.0; var long := 1.0; var spread := 0.0
	match k:
		"run", "haul": w = sin(t * 15.0) * 0.85; y = -absf(cos(t * 15.0)) * 1.5; a = -w * 0.8 if k == "run" else -0.85; lean = 0.12
		"climb": w = sin(t * 11.0) * 0.5; a = -2.7 + w * 0.5; lean = 0.04
		"reins": a = -1.12 + 0.12 * sin(t * 14.0); lean = 0.10
		"aim": a = -2.85 + kick; long = 1.12
		"flee": w = sin(t * 17.0) * 0.9; y = -absf(cos(t * 17.0)) * 1.5; a = -2.42 + 0.16 * sin(t * 17.0); long = 1.28; lean = 0.10
		"up": a = -2.42 + 0.07 * sin(t * 9.0); long = 1.28
		"cheer": a = -2.55 + 0.42 * sin(t * 10.0); long = 1.2
		"hat": a = -2.30 + 0.32 * sin(t * 7.0); long = 1.4
		"give": a = -1.7; long = 1.1
		"kneel": y = 3.2; spread = 1.0; a = -0.9; lean = 0.14
		"duck": y = 4.0; spread = 1.05; a = -2.5; lean = 0.20
	var both := k in ["up", "duck", "flee"]
	if both and arm2 == null: arm2 = Part.new("arm", cloak); arm2.look = (arm as Part).look; add_child(arm2); move_child(arm2, body.get_index())
	if arm2: arm2.visible = both; arm2.rotation = -a; arm2.scale.y = long; arm2.position = Vector2(-2.5, -15.5 + y)
	body.position.y = y; arm.position.y = -15.5 + y; arm.rotation = a; arm.scale.y = long; legs[0].visible = not sit; legs[0].rotation = w + spread; legs[1].rotation = -0.5 if sit else -w - spread; rotation = lean * signf(scale.x)
## What is in their hand: "arm" for nothing, or "gun", "match", "hat". A hat that is waved is not on the head.
func hold(k: String) -> void:
	(arm as Part).kind = k; var look: Dictionary = (body as Part).look
	if (k == "hat") != look.has("bare"):
		look = look.duplicate(); (body as Part).look = look
		if k == "hat": look.bare = look.get("hat", 0); look.hat = 0
		else: look.hat = look.bare; look.erase("bare")
		body.queue_redraw()


## Scarves up for a job, and down again.
func mask(on: bool) -> void:
	if (body as Part).masked != on: (body as Part).masked = on; body.queue_redraw()


## What they carry: a crate or a keg held in front, or a sack over the shoulder.
func carry(what: String) -> void: (load_ as Part).kind = what; load_.position = Vector2(7.4, -7.4) if what != "sack" else Vector2(-6.4, -7.6); load_.rotation = 0.0 if what != "sack" else -0.16; load_.show_behind_parent = what == "sack"


func set_job(j: Job) -> void:
	job = j; load_.visible = j == Job.HAUL; lamp.visible = j != Job.HAUL
	(arm as Part).kind = "hammer" if j == Job.HAMMER else "arm"; arm.queue_redraw()


func step(d: float) -> void:
	t += d
	var moving := job in [Job.WALK, Job.HAUL, Job.GREET] and absf(goal - position.x) > 1.5
	if moving:
		var s := signf(goal - position.x); position.x += s * minf(speed * d, absf(goal - position.x)); scale.x = absf(scale.x) * s
		var w := sin(t * speed * 0.34); legs[0].rotation = w * 0.55; legs[1].rotation = -w * 0.55; body.position.y = -absf(cos(t * speed * 0.34)) * 0.9
		arm.rotation = -0.85 if job == Job.HAUL else -w * 0.5
	else:
		legs[0].rotation = 0; legs[1].rotation = 0
		match job:
			Job.HAMMER: var u := fmod(t * 1.15, 1.0); arm.rotation = lerpf(-2.5, -0.9, smoothstep(0.55, 0.68, u)) if u < 0.75 else lerpf(-0.9, -2.5, (u - 0.75) / 0.25); body.position.y = 0
			Job.GREET: arm.rotation = -2.2 + sin(t * 5) * 0.3
			_: arm.rotation = 0.1 * sin(t); body.position.y = 0.35 * sin(t * 1.6)


## A picture of somebody, sharp at any size. Drawn once.
class Portrait extends TextureRect:
	var view := SubViewport.new(); var who: Person; var zoom := 4.0; var foot := Vector2.ZERO
	func _init(z: Vector2, scale_: float, at: Vector2) -> void: custom_minimum_size = z; zoom = scale_; foot = at; expand_mode = EXPAND_IGNORE_SIZE; mouse_filter = MOUSE_FILTER_IGNORE; view.disable_3d = true; view.transparent_bg = true; view.size = Vector2i(z * 3.0); add_child(view); texture = view.get_texture()
	func show_person(p: Person, light := 0.6, detail := true) -> void:
		if who: who.queue_free(); texture = view.get_texture()
		who = p.fine() if detail else p; p.scale = Vector2.ONE * zoom * 3.0; p.position = foot * 3.0; p.lamp.modulate = Color(1, 1, 1, 1); (p.lamp.get_child(0) as Sprite2D).modulate.a = light * 0.4; view.add_child(p); view.render_target_update_mode = SubViewport.UPDATE_ONCE; _smooth()
	## Made smaller step by step, so that eyes and mouths keep soft edges at every window size.
	func _smooth() -> void:
		if DisplayServer.get_name() == "headless" or not is_inside_tree(): return
		var had := who; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
		if who != had: return
		var m := view.get_texture().get_image(); if m == null or m.is_empty() or m.is_invisible(): return
		m.fix_alpha_edges(); m.generate_mipmaps(); texture = ImageTexture.create_from_image(m); texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
