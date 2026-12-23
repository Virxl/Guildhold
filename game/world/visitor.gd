class_name Visitor extends Node2D
## What comes by on the road: a merchant's wagon, a peddler with a stall on wheels, a cook, a traveler with a horse. It rolls in from the left, waits by the job and leaves again.

const STOP := Vector2(650, 617)      # the open bit of road between the last business and the job
const HALF := 40.0
const TALL := 58.0
var kind := ""
var state := ""                      # "", "in", "here", "out"
var prop: Prop
var who: Person
var wheel: Station.Wheel
var beast: Beast
var fires: Array[Node2D] = []
var walk := 0.0
var t := 0.0
var motion := true
var fade: Tween


func _ready() -> void: visible = false; scale = Vector2.ONE * 1.12; z_index = 3        # in front of the crew


## from is where the road enters the picture. fresh is false for something that was already standing here.
func come(k: String, i: int, from: float, fresh: bool, moving: bool, load_ := 1) -> void:
	if fade: fade.kill()
	for c in get_children(): remove_child(c); c.queue_free()
	kind = k; motion = moving; visible = true; modulate.a = 1.0; scale.x = absf(scale.x); who = null; wheel = null; beast = null; fires.clear(); position = STOP
	add_child(Pal.shadow(Vector2(0, 1), 100, 12)); prop = Prop.new(); prop.kind = k; prop.full = load_
	if k == "soup":
		var g := Pal.glow(Vector2(-8, -8), 46, Color("ff8a3c"), 0.55); add_child(g); var f := Pal.fire(Vector2(-8, 1), 15, 15); add_child(f); fires = [g, f]
	add_child(prop)
	if k in ["cart", "wheel"]: wheel = Station.Wheel.new().make(11.5, 8, Pal.WOOD_L); wheel.position = Vector2(-9, -11.5) if k == "cart" else Vector2(-14, -7.5); add_child(wheel); if k == "wheel": var mud := Prop.new(); mud.kind = "mud"; add_child(mud)
	if k in ["cart", "wheel", "loan"]: beast = Beast.new(); beast.lame = k == "loan"; beast.position = Vector2(-9, 0) if k == "loan" else Vector2(41, 0); beast.k = 1.2 if k == "loan" else 1.0; add_child(beast); if k != "loan": add_child(Pal.shadow(Vector2(41, 1), 46, 9))
	if k == "grinder": wheel = Station.Wheel.new().make(9.5, 0, Color("bfb4ae")); wheel.position = Vector2(2, -23); add_child(wheel)
	if k == "soup": add_child(Pal.plume(Vector2(-8, -22), 30, 40))
	if k not in ["planks", "hand"]:
		who = Person.new().setup("", Pal.CLOAKS[(i * 5 + 2) % 12], Pal.EMBER, i, _look(k, i)); who.scale = Vector2.ONE * 1.5 / scale.x; who.position = Vector2({cart = 5, wheel = -33, grinder = -21, soup = 20, trader = 26, loan = 31}[k], -13 if k == "cart" else 1); if k == "grinder": who.speed = 0.0
		add_child(who); if k in ["cart", "wheel"]: move_child(who, 1)        # the driver sits in the wagon, or pushes it from behind
	if fresh and moving and k in ["cart", "wheel", "grinder", "trader", "loan"]: 
		state = "in"; position.x = from - 60.0; _walk()
	else:
		state = "here"; _stand()
		if fresh and moving: modulate.a = 0.0; fade = create_tween(); fade.tween_property(self, "modulate:a", 1.0, 0.8)
	prop.stuck = k == "wheel" and state == "here"; _tilt()


## Each trade has its own hat, on somebody different every time.
func _look(k: String, i: int) -> Dictionary: var l := Person.look_of(i); l.role = 3; l.hat = {cart = 3, wheel = 2, grinder = 4, soup = 0, trader = 3, loan = 1}.get(k, 0); return l


func _walk() -> void: if who: who.set_job(Person.Job.REST if kind == "cart" else Person.Job.WALK)
func _stand() -> void: if who: who.set_job(Person.Job.REST); who.scale.x = absf(who.scale.x) * (1.0 if kind in ["cart", "wheel", "grinder"] else -1.0); _tilt()
func _tilt() -> void:
	var on := kind == "wheel" and state == "here"; prop.rotation = -0.13 if on else 0.0; prop.position.y = 3.0 if on else 0.0
	if kind == "wheel" and wheel: wheel.position.y = -7.5 if on else -11.5
	for c in get_children(): if c is Prop and c.kind == "mud": c.visible = on


## Back the way it came, unloaded if you took the load.
func go(taken: bool) -> void:
	if state in ["", "out"]: return
	state = "out"; if taken: prop.full = 0; prop.queue_redraw(); if beast: beast.lame = false; beast.queue_redraw()        # they leave on the horse they got from you
	_tilt()
	if not motion: visible = false; state = ""; return
	_walk(); if who: who.scale.x = absf(who.scale.x)
	if kind in ["planks", "hand"] and taken: prop.visible = false
	if kind not in ["planks", "hand", "soup"]: scale.x = -absf(scale.x)
	if fade: fade.kill()
	var a := create_tween(); fade = a; a.tween_interval(0.4 if kind in ["planks", "hand", "soup"] else 2.6); a.tween_property(self, "modulate:a", 0.0, 0.9); a.tween_callback(func() -> void: if state == "out": visible = false; state = "")


func _process(d: float) -> void:
	if state == "": return
	t += d; var v := 0.0
	if state == "in":
		v = minf(62.0, 12.0 + (STOP.x - position.x) * 0.9); position.x = minf(STOP.x, position.x + v * d)
		if position.x >= STOP.x - 0.5: position.x = STOP.x; state = "here"; prop.stuck = kind == "wheel"; _stand()
	elif state == "out" and kind not in ["planks", "hand", "soup"]: v = 52.0; position.x -= v * d
	if wheel:
		if kind == "grinder": wheel.rotation += d * 5.0 if motion else 0.0
		else: wheel.rotation += v * d / 13.0
	if beast and motion and (v > 0.0 or beast.going): beast.going = v > 0.0; beast.step += v * d / 7.0; beast.queue_redraw()
	if who:        # the legs move, the place beside the cart stays
		var x := who.position.x; who.speed = 30.0; who.goal = x + 50.0 if v > 0.0 and kind != "cart" else x
		if motion: who.step(d)
		who.position.x = x


func ready_() -> bool: return visible and state == "here"
func holds(at: Vector2) -> bool: return ready_() and absf(at.x - position.x) < HALF + 4.0 and at.y < position.y + 7.0 and at.y > position.y - TALL


class Prop extends Art:
	var kind := ""; var full := 1; var stuck := false
	func _draw() -> void:
		var W := Pal.WOOD; var D := Pal.WOOD_D; var L := Pal.WOOD_L
		match kind:
			"cart", "wheel":
				if full > 0: _goods(full)
				_bed()
			"mud": poly([-34, 3, -28, -2, -16, -3.5, -2, -2.5, 4, 1, 0, 4, -14, 5.5, -28, 5], Color("2e2926")); poly([-26, 1.5, -18, -1, -8, -0.5, -5, 1.5, -14, 3], Color("4f4844")); for x: float in [-30, -3]: dot(x, -4, 1.3, Color("2e2926"))
			"planks":
				_box(-22, 0, 17, 13, -0.05); _box(0, 1, 15, 12, 0.22); _sack(-33, 2, 0.95); _sack(25, 2, 1.05)
				poly([-6, 4, 10, 2.6, 10.4, 4.4, -5.6, 5.8], L.lightened(0.1)); draw_polyline(PackedVector2Array([Vector2(-14, 3), Vector2(-20, 5), Vector2(-27, 4), Vector2(-31, 6)]), Color("c9b48a"), 1.4, true)
			"grinder":
				line(-10, 0, 0, -23, D, 2.8); line(14, 0, 4, -23, W, 2.8); line(-10, 0, 14, 0, W, 2.4); line(-6, -9, 11, -9, L, 2.2); box(-8, -14, 21, 4.4, D); box(-8, -14, 21, 1.4, L); line(2, -23, 17, -29, L, 2.0); dot(17, -29, 1.8, L); box(20, -10, 15, 10, W); box(20, -10, 15, 2, L); line(24, -10, 21, -20, Pal.STONE_L, 1.8); line(28, -10, 29, -21, Pal.STONE_L, 1.8); line(32, -10, 35, -18, Pal.STONE_L, 1.8)
			"soup":
				line(-23, 0, -8, -38, W, 2.4); line(7, 0, -8, -38, L, 2.4); line(-8, -37, -8, -23, Pal.IRON.lightened(0.25), 1.3); poly([-19, -22, 3, -22, 2, -12, -2, -7.5, -14, -7.5, -18, -12], Pal.IRON); poly([-19, -22, -14, -22, -13, -8, -14, -7.5, -18, -12], Pal.IRON.lightened(0.22)); box(-20.5, -23.4, 25, 2.4, Pal.IRON.lightened(0.32)); box(-17, -23.6, 18, 1.4, Color("c98a4a"))
				box(-35, -9, 9, 9, W); box(-35, -9, 9, 1.6, L); for i in 3: poly([-34.6 + i * 0.4, -10 - i * 2.4, -26.4 - i * 0.4, -10 - i * 2.4, -28, -7.6 - i * 2.4, -33, -7.6 - i * 2.4], Color("a08058").lightened(0.08 * i))
			"trader":
				ring(-19, -8, 7.5, L, 2.2); ring(6, -8, 7.5, L, 2.2); for x: float in [-19.0, 6.0]: for i in 3: line(x - cos(i * PI / 3) * 7, -8 - sin(i * PI / 3) * 7, x + cos(i * PI / 3) * 7, -8 + sin(i * PI / 3) * 7, W, 1.2)
				box(-31, -20, 50, 8, W); box(-31, -20, 50, 2, L); line(19, -16, 31, -20, L, 2.2)
				if full > 0: crate(-28, -20, 17, 8); for x: float in [-26.6, -21.4, -16.2]: poly([x, -27.6, x, -33, x + 2.4, -33, x + 2.6, -29.6, x + 4.6, -28.6, x + 4.6, -27.6], Color("4a2c1c")); line(x, -32.6, x + 2.4, -32.6, Color("8a5a36"), 0.8)
				if full > 0: _sack(-3, -19.6, 0.9); _sack(8, -19.6, 1.0)
				line(-29, -20, -29, -45, W, 2.2); line(17, -20, 17, -45, W, 2.2)
				for i in 6: var x := -34.0 + i * 9.4; poly([x, -39, x + 1.6, -50, x + 10.2, -50, x + 9.4, -39, x + 4.7, -36.5], Color("3f6ea3") if i % 2 == 0 else Color("f0e4c8"))
				line(-34, -39.4, 22, -39.4, Color(0.05, 0.05, 0.1, 0.35), 1.2); line(-32.4, -50, 23, -50, Color("e6b84f"), 1.4)
			"loan":
				line(16, -27, 30, -17, Color("c9b48a"), 1.2)
			"hand":
				for x: float in [-20, -4, 12]: dot(x, -3.4, 3.4, D); dot(x - 0.4, -3.6, 2.5, L); dot(x - 0.4, -3.6, 0.9, W)
				box(-29, -8.6, 52, 2.0, L); _chest(-22, -8.6, 36)
				draw_polyline(PackedVector2Array([Vector2(14, -17), Vector2(25, -13), Vector2(30, -2), Vector2(37, 0)]), Color("c9b48a"), 1.6, true); line(-37, 1, -27, -9, L, 2.4)


	func _bed() -> void:
		var L := Pal.WOOD_L; poly([-34, -12, 15, -12, 13, -24, -36, -24], Pal.WOOD); line(-36, -24, 13, -24, L, 2.0); line(-35, -18, 14, -18, Pal.WOOD_D, 1.2); for x: float in [-26, -8, 8]: line(x, -23, x, -12.5, Pal.WOOD_D, 1.2)
		line(13, -15, 33, -18, L, 2.4)


	## A large treasure chest, locked, with a rope round it.
	func _chest(x: float, y: float, w: float) -> void:
		var band_ := Color("d8a94a"); var h := w * 0.44; box(x, y - h, w, h, Color("7d4d2c")); box(x, y - h, w, 1.4, Color("4a2c1c")); box(x, y - 3.0, w, 3.0, Color("62391f")); line(x + 1, y - h * 0.52, x + w - 1, y - h * 0.52, Color("5c361f"), 0.9)
		poly([x - 1, y - h, x, y - h - 6.5, x + 5, y - h - 10.6, x + w - 5, y - h - 10.6, x + w, y - h - 6.5, x + w + 1, y - h], Color("945f38")); poly([x + 2.4, y - h - 8.4, x + 5, y - h - 10.6, x + w - 5, y - h - 10.6, x + w - 2.4, y - h - 8.4], Color("b57c4c"))
		for q: float in [0.10, 0.82]: box(x + w * q, y - h, w * 0.08, h, band_); poly([x + w * q, y - h, x + w * q, y - h - 9.6, x + w * (q + 0.08), y - h - 9.6, x + w * (q + 0.08), y - h], band_.lightened(0.16))
		box(x - 1, y - h - 1.0, w + 2, 2.0, band_); box(x + w * 0.41, y - h - 2.4, w * 0.18, 8.0, band_.lightened(0.10)); dot(x + w * 0.5, y - h + 1.0, 1.3, Color("3a2216")); box(x + w * 0.5 - 0.5, y - h + 1.0, 1.0, 2.8, Color("3a2216"))
	## Sacks, a crate and a barrel in the wagon. n is 1 for a load, 2 for a big one.
	func _goods(n: int) -> void:
		_sack(-30, -21, 1.0); crate(-23, -20, 15, 14); barrel(-3, -20, 0.95)
		if n > 1: crate(-29, -34, 14, 11, Color("86603f")); _sack(-8, -33, 1.05); _sack(-20, -44, 0.9)
	func _sack(x: float, y: float, k: float) -> void:
		var c := Color("b39a70"); poly([x - 5.4 * k, y, x - 6.4 * k, y - 4 * k, x - 4.6 * k, y - 8 * k, x - 1.6 * k, y - 9.6 * k, x + 1.6 * k, y - 9.6 * k, x + 4.6 * k, y - 8 * k, x + 6.4 * k, y - 4 * k, x + 5.4 * k, y], c.darkened(0.14)); poly([x - 5.4 * k, y, x - 6.4 * k, y - 4 * k, x - 4.6 * k, y - 8 * k, x - 1.6 * k, y - 9.6 * k, x + 0.6 * k, y - 9.6 * k, x + 1.4 * k, y], c)
		poly([x - 1.4 * k, y - 9.4 * k, x - 2.6 * k, y - 12.4 * k, x + 2.6 * k, y - 12.4 * k, x + 1.4 * k, y - 9.4 * k], c.lightened(0.10)); line(x - 1.8 * k, y - 9.5 * k, x + 1.8 * k, y - 9.5 * k, Color("5d4a2a"), 1.0 * k)
	## A crate that fell at an angle.
	func _box(x: float, y: float, w: float, h: float, a: float) -> void: draw_set_transform(Vector2(x, y), a); crate(0, 0, w, h); draw_set_transform(Vector2.ZERO)


## A horse or a mule that walks. The legs are the first, second, fifth and sixth shape that Art.horse draws; they swing from the hip.
class Beast extends Art:
	var k := 1.0; var lame := false; var going := false; var step := 0.0; var n := 0
	func poly(p: Array, c: Color) -> void:
		n += 1
		if going and n in [1, 2, 5, 6]:
			var s := sin(step + (0.0 if n in [1, 6] else PI)) * 4.4 * k
			for i in range(0, p.size(), 2): p[i] += s * clampf(1.0 + p[i + 1] / (13.0 * k), 0.0, 1.0)
		super(p, c)
	func _draw() -> void:
		n = 0; var ride := get_parent() is Visitor and (get_parent() as Visitor).kind == "loan"
		if ride:
			horse(0, 0, k, Color("9c8f86") if lame else Color("8f5c3a"))
			if lame: box(6.6 * k, -7.4 * k, 3.6 * k, 5.4 * k, Color("efe6d4")); line(6.6 * k, -5.6 * k, 10.2 * k, -6.6 * k, Color("b9a98c"), 0.8)
		else:
			horse(0, 0, k, Color("75604f"), 1, false); for x: float in [14.4, 16.6]: super.poly([x * k, -33 * k, (x - 1.4) * k, -39.5 * k, (x + 1.6) * k, -33.6 * k], Color("5b4a3d"))        # a mule has long ears
			line(-12 * k, -17 * k, 11 * k, -18 * k, Color("2f1d14"), 1.3); line(9.6 * k, -12 * k, 12 * k, -21.6 * k, Color("2f1d14"), 2.0); line(-27 * k, -17 * k, -12 * k, -17 * k, Color("2f1d14"), 1.1)


## The small sign over it: what sort of thing it is.
class Sign extends Node2D:
	var kind := ""; var t := 0.0; var motion := true
	func _process(d: float) -> void: if visible and motion: t += d; offset = 1.6 * sin(t * 2.2); queue_redraw()
	var offset := 0.0
	func _draw() -> void:
		var o := Vector2(0, offset); var ink := Color("27345c"); draw_colored_polygon(PackedVector2Array([o + Vector2(-4, 6), o + Vector2(4, 6), o + Vector2(0, 12)]), Color("f4e9d2")); draw_style_box(Kit.flat(Color("f4e9d2"), 7), Rect2(o + Vector2(-12, -11), Vector2(24, 19)))
		match kind:
			"cart", "wheel", "planks": draw_rect(Rect2(o + Vector2(-6, -7), Vector2(12, 11)), Color("b9824a")); draw_rect(Rect2(o + Vector2(-6, -7), Vector2(12, 11)), Color("6a4322"), false, 1.6); draw_line(o + Vector2(-5, 3), o + Vector2(5, -6), Color("6a4322"), 1.8, true)
			"grinder", "soup": for y: float in [-4.8, 0.4]: draw_polyline(PackedVector2Array([o + Vector2(-5, y + 3.2), o + Vector2(0, y - 1.4), o + Vector2(5, y + 3.2)]), Color("a86a10"), 2.4, true)
			_: draw_line(o + Vector2(-5.5, -4), o + Vector2(4.5, -4), ink, 1.8, true); draw_polyline(PackedVector2Array([o + Vector2(2, -7), o + Vector2(5.5, -4), o + Vector2(2, -1)]), ink, 1.8, true); draw_line(o + Vector2(-4.5, 1.8), o + Vector2(5.5, 1.8), ink, 1.8, true); draw_polyline(PackedVector2Array([o + Vector2(-2, -1.2), o + Vector2(-5.5, 1.8), o + Vector2(-2, 4.8)]), ink, 1.8, true)
