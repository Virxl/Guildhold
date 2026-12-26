class_name Monster extends Node2D
## The monsters: goblin, spider, serpent, troll, skeleton, dragon, each with a second, meaner form. They look to the left, where the guild comes from, and stand at 0.
## Every part is drawn once and only moved. do() starts a move: "roar", "strike", "breath", "hurt", "fall". step() runs it.

const BLOW := 0.55                       # when a strike lands, in seconds after it starts
const LONG := {roar = 1.5, strike = 1.25, breath = 2.2, hurt = 0.5, fall = 2.6}
const TOPS := {goblin = 106.0, spider = 88.0, serpent = 118.0, troll = 118.0, skeleton = 134.0, dragon = 136.0}
const SPAN := {goblin = Vector2(-50, 62), spider = Vector2(-80, 78), serpent = Vector2(-66, 74), troll = Vector2(-62, 66), skeleton = Vector2(-60, 54), dragon = Vector2(-86, 92)}
const HEART := {goblin = Vector2(2, -44), spider = Vector2(-4, -36), serpent = Vector2(4, -44), troll = Vector2(2, -58), skeleton = Vector2(0, -62), dragon = Vector2(4, -46)}
const SIZE := {goblin = 1.12, spider = 1.12, serpent = 1.04, troll = 1.06, skeleton = 1.12, dragon = 1.06}
## Where it is wounded, first below half of its health and then more: four numbers for every cut.
const CUTS := {goblin = [[-19, -46, -7, -32], [-1, -56, 9, -44], [-18, -34, -9, -26]], spider = [[20, -52, 32, -36], [40, -34, 52, -26], [30, -28, 40, -20]], serpent = [[-22, -14, -10, -4], [16, -14, 28, -5], [2, -12, 9, -4]], troll = [[-20, -58, -6, -44], [12, -62, 26, -48], [2, -78, 11, -68]], skeleton = [[-9, -30, 0, -16], [5, -30, 12, -20], [-14, -76, -6, -68]], dragon = [[-2, -50, 10, -34], [-18, -36, -8, -20], [2, -28, 12, -16]]}
const BIG := 1.12                        # the second form is this much larger

static func size_of(k: String, second: bool) -> float: return SIZE[k] * (BIG if second else 1.0)
static func tall(k: String, second: bool) -> float: return TOPS[k] * size_of(k, second)
static func span(k: String, second: bool) -> Vector2: return SPAN[k] * size_of(k, second)

var kind := ""; var grim := false; var moves := true
var t := 0.0; var act := ""; var u := 0.0; var weak := 0.0; var power := 1.0; var fallen := false
var rig := Node2D.new(); var j := {}; var eyes: Array[Limb] = []; var lights: Array[Sprite2D] = []; var paint := ShaderMaterial.new(); var skip := 0
var shade: Sprite2D; var cut := 0


func make(k: String, second: bool) -> Monster:
	kind = k; grim = second; paint.shader = load("res://shaders/beast.gdshader"); rig.material = paint; shade = Pal.shadow(Vector2(4, 0), (SPAN[k].y - SPAN[k].x) * 1.1, 13.0, 0.55); shade.show_behind_parent = false; add_child(shade); add_child(rig); scale = Vector2.ONE * size_of(kind, grim)
	call("_" + k); step(0.0); return self


func limb(id: String, x: float, y: float, make_: Callable, on := "") -> Limb:
	var l := Limb.new(); l.joint = Vector2(x, y); l.make = make_; l.use_parent_material = true; l.unit = 0.56; var up: Node2D = j[on] if on != "" else rig; l.position = l.joint - (j[on].joint if on != "" else Vector2.ZERO); up.add_child(l); j[id] = l; return l
func shine(on: String, x: float, y: float, r: float, c: Color, a := 0.6) -> void: var g := Pal.glow(Vector2(x, y) - j[on].joint, r, c, a); j[on].add_child(g); g.set_meta("a", a); lights.append(g)
func eyes_(on: String, x: float, y: float, f: Callable) -> void: eyes.append(limb("eye%d" % eyes.size(), x, y, f, on))


# ---- moves

func do(what: String) -> void: if not fallen: act = what; u = 0.0; fallen = what == "fall"
func up(a: float, b: float) -> float: return smoothstep(a, b, u)
## How far a blow has gone: back a little, forward to 1, and home again.
func swing() -> float: return -0.32 * up(0.0, 0.34) * (1.0 - up(0.40, 0.44)) + up(0.42, BLOW) * (1.0 - up(0.80, 1.2)) if act == "strike" else 0.0


func step(d: float) -> void:
	t += d; u += d; var tired := smoothstep(0.50, 0.58, weak) * float(act != "fall"); var cuts := 0 if weak < 0.5 else 2 if weak < 0.75 else 3; if cuts != cut: _wound(cuts)
	if act != "" and u > LONG[act]: act = "" if act != "fall" else "fall"
	var s := swing(); var roar := (up(0.0, 0.3) * (1.0 - up(1.1, 1.5))) if act == "roar" else ((up(0.0, 0.45) * (1.0 - up(1.7, 2.2))) if act == "breath" else 0.0); var shiver := roar * sin(t * 46.0) * 0.5
	var hurt := maxf(0.0, 1.0 - u / 0.35) if act == "hurt" else 0.0; var f := up(0.22, 1.05) if act == "fall" else 0.0; var home := sin(clampf((u - 0.26) / 0.24, 0.0, 1.0) * PI) if act == "hurt" else 0.0        # it leans back in after a hit
	var reel := up(0.0, 0.12) * (1.0 - up(0.22, 0.62)) if act == "fall" else 0.0; var thud := sin(clampf((u - 1.0) / 0.26, 0.0, 1.0) * PI) if act == "fall" else 0.0; var load_up := maxf(0.0, -s) * 3.1; var b := sin(t * lerpf(1.7, 3.4, weak)); var kick := hurt * hurt * (0.4 + 0.9 * power)
	paint.set_shader_parameter("flash", hurt * hurt * power * 0.72); rig.scale = Vector2(1.0 + 0.02 * tired + 0.05 * kick + 0.035 * load_up - 0.02 * maxf(0.0, s) + 0.05 * thud, 1.0 - 0.035 * tired - 0.05 * kick + 0.012 * b * tired - 0.05 * load_up + 0.03 * maxf(0.0, s) + 0.025 * roar - 0.07 * thud)
	rig.position = Vector2(12.0 * kick - 3.0 * power * home - 14.0 * maxf(0.0, s) + 5.0 * load_up + shiver + 10.0 * reel, 0); rig.rotation = 0.10 * kick - 0.025 * power * home - 0.035 * tired - 0.07 * s + 0.03 * roar + 0.012 * sin(t * 0.8) + 0.10 * reel + f * f * (0.42 if kind in ["goblin", "troll", "skeleton"] else 0.09)
	if f > 0.0: rig.position.y = f * f * (-4.0 if kind in ["goblin", "troll", "skeleton"] else 9.0)
	call("_move_" + kind, b, s, roar, f); j.head.rotation -= 0.13 * tired * (1.0 - 0.8 * roar) - 0.16 * kick - 0.18 * reel; if act == "": j.head.rotation += 0.05 * smoothstep(0.55, 0.9, sin(t * 0.43)) - 0.04 * smoothstep(0.6, 0.9, sin(t * 0.43 + 2.6))        # it looks at one, then at another
	var blink := lerpf(1.0, 0.66, tired) if f < 0.5 else 0.12; if moves and f == 0.0 and act == "": var w := fmod(t, 4.3); if w < 0.14: blink *= absf(w - 0.07) / 0.07
	for e in eyes: e.scale.y = maxf(0.12, blink)
	for g in lights: g.modulate.a = float(g.get_meta("a")) * (0.8 + 0.2 * sin(t * 2.3) + 0.6 * roar) * (1.0 - f)
	if act == "fall":
		var gone := clampf((u - 1.1) / 1.4, 0.0, 1.0)
		paint.set_shader_parameter("gone", gone); shade.modulate.a = 0.55 * (1.0 - gone); rig.visible = gone < 1.0


## The shader has to know where the ground is: it is darker down there, and it turns to dust from the top.
func _ready() -> void: set_notify_transform(true); _placed()
func _notification(w: int) -> void: if w == NOTIFICATION_TRANSFORM_CHANGED: _placed()
func _placed() -> void: if is_inside_tree(): var sc := global_scale.y; paint.set_shader_parameter("foot", global_position.y + 6.0 * sc); paint.set_shader_parameter("tall", TOPS[kind] * sc); paint.set_shader_parameter("ground", 1.0)


## Cuts on its body: they come as its health goes down, and are gone when it is well again.
func _wound(many: int) -> void:
	cut = many; if not j.has("cuts"): var on: String = {spider = "tail", serpent = "coil"}.get(kind, "body"); limb("cuts", j[on].joint.x, j[on].joint.y, _cuts, on)
	j.cuts.queue_redraw()
func _cuts(o: Limb) -> void:
	var deep := Color("4a1216") if kind != "skeleton" else Limb.INK; var raw := Color("c2402f") if kind != "skeleton" else Color("6b5f58")
	for i in cut:
		var q: Array = CUTS[kind][i]; var way := (Vector2(q[2], q[3]) - Vector2(q[0], q[1])); var n := way.normalized().orthogonal()
		for z: Array in [[0.0, 1.0], [5.0, 0.62]]:        # a long one, and a short one beside it
			var a: Vector2 = Vector2(q[0], q[1]) + n * z[0] + way * (1.0 - z[1]) * 0.5; var e: Vector2 = a + way * z[1]; var m := (a + e) * 0.5 + n * 1.8
			for w: Array in [[1.9, deep], [0.8, raw]]: o.fill(PackedVector2Array([a, a.lerp(m, 0.5) + n * w[0] * 0.8, m + n * w[0], e.lerp(m, 0.5) + n * w[0] * 0.8, e, m - n * w[0]]), w[1])


## Drawn again as they move, but not more often than you can see.
func flow() -> bool: skip += 1; return moves and (skip % 2 == 0 or act != "") or skip < 3
func turn(id: String, a: float) -> void: (j[id] as Limb).rotation = a


## Where a part is now, in the measures of this node: the mouth, a hand, the end of a club.
func point(id: String, x: float, y: float) -> Vector2:
	var l: Limb = j[id]; var p := Vector2(x, y) - l.joint; var n: Node2D = l
	while n != self: p = n.transform * p; n = n.get_parent()
	return transform * p
func mouth() -> Vector2:
	if kind == "serpent": return _snout()
	var a: Array = {goblin = [-36, -58], spider = [-34, -30], troll = [-32, -76], skeleton = [-14, -92], dragon = [-74, -86]}[kind]; return point("head", a[0], a[1])
## The end of what it strikes with.
func fist() -> Vector2:
	var a: Array = {goblin = ["arm", 50, -84], spider = ["claw", -60, -2], troll = ["arm", 46, -96], skeleton = ["arm", -50, -100]}.get(kind, []); return mouth() if a.is_empty() else point(a[0], a[1], a[2])
func heart() -> Vector2: return HEART[kind] * scale


# ---- the goblin: broad, bent, with long ears and a club

func _goblin() -> void:
	var skin := Color("7f9a48") if not grim else Color("5c7350"); var hide := Color("7a4a33") if not grim else Color("4b5263"); var cloth := Color("8c3f33") if not grim else Color("6d2430"); var iron := Color("6f7788") if not grim else Color("4a5164"); var bone := Color("e9dfc4"); var gold := Color("d9a94a"); var g := grim
	limb("cape", 10, -60, func(o: Limb) -> void: o.hard([-10, -58, 8, -65, 26, -54, 38, -28, 46, -5, 37, -10, 31, -1, 23, -9, 14, -2, 6, -10, -4, -28], cloth, 5.0); for q: Array in [[24, -46, 33, -14], [14, -46, 20, -10], [30, -40, 40, -12]]: o.scratch(q, cloth.darkened(0.35), 1.2))
	limb("farleg", -8, -26, func(o: Limb) -> void: o.tube([-6, -30, 8.5, -14, -17, 7, -13, -5, 5.5], skin.darkened(0.16)); o.soft([-30, 0, -28, -6, -16, -10, -7, -5, -6, 0], skin.darkened(0.16), 2.0); for x: float in [-28, -23, -18]: o.spike(x, -2.4, x - 5, 0.4, 1.7, bone))
	limb("fararm", -14, -52, func(o: Limb) -> void: o.tube([-12, -52, 6.5, -27, -44, 6, -34, -32, 5], skin.darkened(0.18)); o.ball(-36, -29, 5.6, skin.darkened(0.18)); for q: Array in [[-40, -28, -46, -22], [-38, -25, -42, -17], [-34, -24, -35, -16]]: o.spike(q[0], q[1], q[2], q[3], 1.8, bone, 1.0); o.tube([-29, -40, 6.6, -33, -34, 6.2], iron))
	limb("body", 0, -20, func(o: Limb) -> void:
		o.soft([-24, -34, -23, -50, -10, -62, 12, -63, 27, -50, 28, -33, 20, -18, 0, -13, -18, -18], skin, 6.0)
		o.soft([-21, -40, -14, -46, -5, -42, -4, -26, -12, -20, -20, -24], skin.lightened(0.18), 2.0, 0.1, false); for y: float in [-39, -33, -27]: o.scratch([-19, y, -11, y + 1.6, -5, y - 0.4], skin.darkened(0.22), 0.8)
		o.hard([-8, -61, 12, -63, 27, -50, 28, -33, 20, -18, 4, -14, -2, -26, -3, -44], hide, 4.0); o.scratch([-3, -52, 2, -34, 6, -16], hide.darkened(0.4), 1.2)
		if g: for q: Array in [[8, -56], [15, -50], [21, -43], [5, -46], [12, -40], [18, -32], [8, -30], [14, -23]]: o.hard([q[0] - 4, q[1] - 3.4, q[0] + 4, q[1] - 3.4, q[0] + 3.4, q[1] + 3, q[0], q[1] + 5.4, q[0] - 3.4, q[1] + 3], iron.lightened(0.10), 1.2)
		else: for q: Array in [[6, -50], [13, -44], [20, -37], [9, -32], [16, -25]]: o.ball(q[0], q[1], 1.5, iron, 0.8)
		o.hard([-21, -25, 0, -20, 23, -25, 22, -17, 0, -12, -19, -16], Color("3c2a24"), 1.6); o.hard([-10, -24, 0, -22.4, 0, -12, -10, -14], gold, 1.6); o.hard([-7, -20.6, -3, -20, -3, -15, -7, -16], Color("3c2a24"), 0.6, 0.1, false)
		o.hard([-13, -15, 6, -12, 3, 0, -2, -4, -6, 1, -11, -5], cloth, 1.8))
	limb("leg", 12, -24, func(o: Limb) -> void: o.tube([12, -27, 10, 17, -14, 8, 14, -7, 6], skin); o.soft([-5, 0, -3, -7, 10, -11, 20, -6, 21, 0], skin, 2.4); for x: float in [-3, 3, 9]: o.spike(x, -2.4, x - 5, 0.5, 1.9, bone); o.tube([16, -15, 8.8, 15, -8, 7.4], iron if g else hide))
	var h := limb("head", -8, -58, func(o: Limb) -> void:
		o.soft([-40, -66, -39, -78, -26, -87, -8, -84, 0, -71, -5, -58, -18, -51, -33, -54], skin, 5.0); o.soft([-34, -60, -26, -63, -13, -61, -12, -55, -22, -52, -32, -54], skin.lightened(0.10), 1.4, 0.1, false)
		o.scratch([-39, -60.4, -30, -58, -20, -58.6, -11, -62], Color("2a1a1c"), 2.2); for q: Array in [[-34, -58, -36, -66], [-19, -58, -17.6, -65.6]]: o.spike(q[0], q[1], q[2], q[3], 2.2, bone)
		for x: float in [-29, -25]: o.spike(x, -59.4, x + 0.3, -56, 1.1, bone)
		o.tube([-31, -71, 3.8, -41, -70, 4.4, -48, -63, 3.2, -48, -58, 1.0], skin.lightened(0.04)); o.hard([-41, -75, -30, -76.6, -23, -73.4, -11, -79, -12, -75, -23, -69.4, -32, -72, -40, -71.4], skin.darkened(0.34), 1.0, 0.1, false)
		if g: o.scratch([-24, -84, -18, -74, -19, -63], Color("d9a58c"), 1.7); for q: Array in [[-22.6, -80], [-19.4, -75], [-18.2, -69]]: o.scratch([q[0] - 2.4, q[1] + 1, q[0] + 2.6, q[1] - 1], Color("d9a58c"), 1.0)
		)
	h.show_behind_parent = false
	limb("ear2", -30, -80, func(o: Limb) -> void: o.hard([-34, -76, -42, -86, -56, -95, -44, -95, -30, -88, -24, -82], skin.darkened(0.20), 2.0), "head").show_behind_parent = true
	eyes_("head", -19, -70.5, func(o: Limb) -> void: o.eye(-17.6, -70, 3.6, Color("ffd24a") if not g else Color("ff6a3c"), -0.8)); eyes_("head", -33, -70.5, func(o: Limb) -> void: o.eye(-33.4, -70, 2.9, Color("ffd24a") if not g else Color("ff6a3c"), 0.7)); shine("head", -18, -70, 13, Color("ffb040") if not g else Color("ff5a30"), 0.4)
	limb("ear", -6, -70, func(o: Limb) -> void: o.hard([-10, -77, 2, -84, 16, -88, 33, -90, 22, -80, 12, -69, 0, -62, -8, -64], skin, 3.0); o.hard([-4, -74, 8, -80, 24, -86, 12, -74, 0, -67], Color("a86a56") if not g else Color("6b4a4c"), 0.8, 0.1, false); o.ring(9, -68, 2.6, gold, 1.4), "head")
	if g: limb("hat", -20, -80, func(o: Limb) -> void:        # a war helmet with two horns
		o.spike(-34, -84, -52, -106, 4.6, bone, -7.0); o.spike(-5, -84, 12, -108, 5.0, bone, 8.0); o.soft([-41, -78, -36, -89, -21, -95, -6, -90, 1, -78, -8, -80, -20, -81, -32, -79], iron, 3.4); o.hard([-42, -80, -20, -83, 2, -80, 1, -75.4, -20, -78, -41, -75.6], gold, 1.4); o.spike(-20, -92, -20, -103, 3.0, gold); o.ball(-20, -79.6, 2.6, Color("c8402f"), 1.0), "head")
	else: limb("hat", -20, -80, func(o: Limb) -> void: for q: Array in [[-33, -82, -38, -93], [-25, -85, -27, -97], [-16, -86, -15, -98], [-7, -83, -2, -93]]: o.spike(q[0], q[1], q[2], q[3], 2.4, bone); o.hard([-40, -80, -31, -86, -20, -88, -8, -86, -1, -78, -9, -82, -20, -83.4, -31, -81.6], hide.darkened(0.15), 1.4), "head")
	limb("arm", 18, -54, func(o: Limb) -> void:
		if g:        # an axe with two blades
			o.tube([14, -18, 2.2, 44, -84, 2.2], Color("5b4030")); o.hard([38, -78, 25, -72, 18, -80, 20, -95, 30, -102, 36, -90, 44, -88], Color("9aa5b8"), 2.6); o.hard([42, -76, 54, -66, 66, -70, 70, -84, 62, -96, 53, -88, 46, -88], Color("9aa5b8"), 2.6); o.spike(45, -86, 51, -101, 3.2, Color("9aa5b8")); o.ball(42, -81, 4.0, gold, 1.4)
		else:
			o.tube([14, -18, 2.4, 34, -58, 3.6, 46, -80, 7.5, 52, -92, 7.0], Color("80593b")); for q: Array in [[41, -72, 31, -77], [47, -86, 37, -92], [51, -96, 50, -106], [55, -88, 66, -91], [51, -76, 62, -74]]: o.spike(q[0], q[1], q[2], q[3], 2.4, iron.lightened(0.15)); o.tube([40, -69, 6.4, 42, -73, 6.8], iron)
		o.tube([17, -54, 8.2, 31, -43, 7.6, 31, -31, 6.4, 19, -28, 5.8], skin); o.tube([31, -36, 7.2, 26, -29, 6.6], iron if g else hide); o.ball(18, -27, 6.6, skin); for i in 3: o.scratch([13.4 + i * 3.4, -30, 14.4 + i * 3.2, -24], skin.darkened(0.35), 1.0)
		for q: Array in [[10, -62, 6, -73], [20, -66, 20, -78], [29, -60, 36, -70]]: o.spike(q[0], q[1], q[2], q[3], 2.8, bone if not g else iron.lightened(0.2)); o.soft([5, -51, 7, -62, 18, -68, 30, -61, 32, -49, 19, -46], iron, 3.4); o.scratch([9, -53, 19, -50, 29, -52.6], gold if g else iron.darkened(0.3), 1.4))
func _move_goblin(b: float, s: float, r: float, f: float) -> void: j.body.scale = Vector2(1.0 + 0.008 * b, 1.0 + 0.014 * b); turn("head", 0.035 * sin(t * 1.1) - 0.10 * s + 0.16 * r + f * 0.4); j.head.position = Vector2(-8, -58 - 0.8 * b); turn("arm", 0.03 * b - 2.05 * s - 0.35 * r); turn("fararm", 0.05 * sin(t * 1.3) + 0.5 * r - 0.4 * s); turn("ear", 0.05 * sin(t * 2.1) + 0.12 * r); turn("ear2", -0.05 * sin(t * 2.3)); turn("cape", 0.03 * sin(t * 1.4) - 0.08 * s)


# ---- the spider: low and wide, eight legs, many eyes

func _spider() -> void:
	var c := Color("6a5a78") if not grim else Color("35303f"); var mark := Color("b9a6c9") if not grim else Color("d63f45"); var g := grim; var glow := Color("ff7a4a") if not grim else Color("ff3f58"); var joints := c.lightened(0.18) if not g else Color("8f3440")
	var leg := func(id: String, x: float, y: float, a: Array, far: bool) -> void: limb(id, x, y, func(o: Limb) -> void:
		var k := c.darkened(0.22) if far else c; var w := 0.82 if far else 1.0; o.tube([x, y, 4.6 * w, a[0], a[1], 3.8 * w], k, Color(0, 0, 0, 0), 1.0, 9); o.tube([a[0], a[1], 3.8 * w, a[2], a[3], 2.9 * w, a[4], a[5], 0.8], k, Color(0, 0, 0, 0), 1.0, 9); o.ball(a[0], a[1], 4.3 * w, joints if not far else joints.darkened(0.2), 1.6); o.tube([lerpf(a[2], a[4], 0.05), lerpf(a[3], a[5], 0.05), 3.0 * w, lerpf(a[2], a[4], 0.28), lerpf(a[3], a[5], 0.28), 2.6 * w], joints.darkened(0.2 if far else 0.0))
		for q: float in [0.25, 0.5, 0.75]: var p := Vector2(lerpf(a[0], a[2], q), lerpf(a[1], a[3], q)); var n := Vector2(a[3] - a[1], a[0] - a[2]).normalized() * (1.0 if a[0] < x else -1.0); o.line(p.x, p.y, p.x - n.x * 5.5, p.y - n.y * 5.5 - 1, Limb.INK, 0.8))
	leg.call("f1", -12, -36, [-36, -70, -56, -40, -62, 0], true); leg.call("f2", -6, -36, [-16, -72, -28, -40, -32, 0], true); leg.call("f3", 6, -36, [28, -76, 42, -44, 46, 0], true); leg.call("f4", 10, -34, [48, -68, 64, -36, 72, 0], true)
	limb("tail", 6, -36, func(o: Limb) -> void:
		o.soft([4, -38, 10, -58, 28, -71, 50, -66, 62, -48, 60, -30, 46, -16, 26, -14, 10, -24], c, 9.0, 0.16)
		if g:        # the mark every other spider knows
			for q: Array in [[14, -57, 6, -76], [26, -67, 22, -89], [39, -69, 41, -91], [51, -62, 60, -80], [60, -49, 74, -60]]: o.spike(q[0], q[1], q[2], q[3], 3.4, Color("e6c46a"), 1.0)
			o.hard([26, -58, 46, -56, 38, -43, 47, -28, 24, -30, 33, -43], mark, 2.4); for q: Array in [[14, -40], [56, -42]]: o.ball(q[0], q[1], 2.4, mark, 1.0)
		else:
			for q: Array in [[18, -56, 8], [32, -62, 9], [45, -56, 7.4]]: o.soft([q[0] - q[2], q[1] + 3, q[0], q[1] - 3, q[0] + q[2], q[1] + 3, q[0], q[1] + 7], mark, 1.4, 0.12, false)
			for q: Array in [[20, -40, 9], [36, -44, 10], [50, -38, 7]]: o.soft([q[0] - q[2], q[1] + 2, q[0], q[1] - 3, q[0] + q[2], q[1] + 2, q[0], q[1] + 5], mark.darkened(0.12), 1.4, 0.12, false)
		for i in 9: var q := Vector2.from_angle(-PI * 0.95 + i * 0.36); o.line(35 + q.x * 27, -42 + q.y * 27.5, 35 + q.x * 32, -43 + q.y * 33, Limb.INK, 0.8))
	leg.call("n4", 10, -28, [44, -58, 58, -28, 64, 5], false); leg.call("n3", 4, -28, [26, -64, 32, -30, 30, 5], false)
	limb("body", 0, -30, func(o: Limb) -> void: o.soft([-24, -30, -20, -44, -6, -50, 10, -46, 16, -33, 8, -20, -8, -17, -20, -20], c.lightened(0.05), 5.0); o.scratch([-10, -47, -4, -38, 6, -36], c.darkened(0.35), 1.2); o.scratch([-14, -44, -10, -34, -2, -28], c.darkened(0.35), 1.2))
	limb("head", -16, -32, func(o: Limb) -> void:
		o.soft([-41, -30, -38, -42, -26, -47, -14, -42, -11, -30, -18, -20, -32, -19], c.lightened(0.10), 4.0); if g: for q: Array in [[-36, -42, -44, -56], [-27, -46, -29, -63], [-17, -43, -13, -58]]: o.spike(q[0], q[1], q[2], q[3], 2.6, Color("e6c46a"), 0.6)
		if g: o.scratch([-24, -46, -19, -35, -20, -24], Color("a98d95"), 1.5))
	eyes_("head", -30, -34, func(o: Limb) -> void: for q: Array in [[-35, -33, 3.3], [-26, -34, 3.9], [-39, -37, 1.8], [-31, -40, 2.0], [-23, -40.4, 1.8], [-18.6, -35, 1.6]]: o.draw_circle(Vector2(q[0], q[1]), q[2] + 0.7, Limb.INK, true, -1, true); o.draw_circle(Vector2(q[0], q[1]), q[2], glow, true, -1, true); o.draw_circle(Vector2(q[0] - q[2] * 0.3, q[1] - q[2] * 0.35), q[2] * 0.35, Color("fff0d8"), true, -1, true))
	shine("head", -29, -35, 20, glow, 0.5)
	for q: Array in [["fang2", -34, -23, -40, -6], ["fang", -25, -22, -29, -3]]: limb(q[0], q[1], q[2], func(o: Limb) -> void: o.tube([q[1], q[2] - 1, 4.6, q[1] - 2, q[2] + 6, 4.0], c.darkened(0.12)); o.spike(q[1] - 2, q[2] + 7, q[3], q[4], 3.0, Color("e9dfc4") if not g else Color("c9b0a0"), 2.0), "head")
	leg.call("n2", -4, -30, [-17, -74, -25, -36, -27, 5], false); leg.call("claw", -10, -34, [-46, -74, -66, -36, -74, 5], false); j.head.position += Vector2(-11, 2)
func _move_spider(b: float, s: float, r: float, f: float) -> void:
	rig.position.y += 1.2 * b + 5.0 * f * 3.0 - 4.0 * r; j.tail.scale = Vector2.ONE * (1.0 + 0.012 * b); turn("tail", 0.025 * b - 0.10 * r + 0.12 * s); turn("head", 0.04 * sin(t * 1.2) + 0.12 * r - 0.10 * s); turn("fang", 0.10 * sin(t * 2.6) - 0.35 * r); turn("fang2", -0.08 * sin(t * 2.6) + 0.35 * r); turn("claw", 0.95 * maxf(0.0, -s * 3.0) + 0.75 * r - 0.16 * maxf(0.0, s)); turn("n2", 0.45 * r + 0.3 * maxf(0.0, -s * 3.0)); turn("f1", 0.6 * r + 0.5 * maxf(0.0, -s * 3.0))
	var i := 0
	for id: String in ["f1", "f2", "n2", "claw", "f3", "f4", "n3", "n4"]: j[id].rotation += 0.018 * sin(t * 1.7 + i * 1.3) + f * (0.45 if i < 4 else -0.45); i += 1


# ---- the serpent: a neck that rises out of its own coils

func _neck(up_ := 0.0) -> Array[Vector3]:
	var w := sin(t * 1.3); var s := swing(); var r := j_roar; var d := up_
	var tip := Vector2(-26 + 5.0 * w - 34.0 * maxf(0.0, s) + 20.0 * maxf(0.0, -s) + 8.0 * r, -88 - 2.5 * sin(t * 1.9) + 46.0 * maxf(0.0, s) - 6.0 * r + 62.0 * d)
	var a := [34, -10, 15, 38, -30, 15.5, 22, -50 + 14.0 * d, 14.5, 4 + 2.5 * sin(t * 1.3 - 0.8), -64 + 26.0 * d, 13, 0 + 4.0 * sin(t * 1.3 - 0.4) - 10.0 * maxf(0.0, s), -82 + 20.0 * maxf(0.0, s) + 46.0 * d, 11.5, tip.x + 10, tip.y - 8, 10, tip.x, tip.y, 9]; return Limb.along(a, 7)
var j_roar := 0.0
func _snout() -> Vector2: var h: Limb = j.head; return transform * (rig.transform * (h.transform * Vector2(-34, 6)))
func _serpent() -> void:
	var c := Color("3f8f7f") if not grim else Color("34507f"); var belly := Color("d9d3a0") if not grim else Color("b9b3c9"); var fin := Color("e08a4a") if not grim else Color("a04a8a"); var g := grim; var bone := Color("e9dfc4")
	var scales := func(o: Limb, p: Array[Vector3], every: int) -> void: for i in range(2, p.size() - 2, every): var way := Vector2(p[i + 1].x - p[i - 1].x, p[i + 1].y - p[i - 1].y).normalized(); var n := Vector2(-way.y, way.x); var at := Vector2(p[i].x, p[i].y) + n * p[i].z * 0.30; var r := p[i].z * 0.42; o.fill(PackedVector2Array([at - way * r, at + n * r * 0.7, at + way * r, at - n * r * 0.7]), c.darkened(0.30))
	var fins := func(o: Limb, p: Array[Vector3], every: int, side: float, tall: float) -> void: for i in range(1, p.size() - 3, every): var way := Vector2(p[i + 2].x - p[i].x, p[i + 2].y - p[i].y).normalized(); var n := Vector2(-way.y, way.x) * side; var at := Vector2(p[i + 1].x, p[i + 1].y) + n * p[i + 1].z * 0.8; o.solid(PackedVector2Array([at - way * 4.4, at + n * tall - way * 4.0, at + way * 4.4]), fin, 1.6)
	limb("tail", 40, -10, func(o: Limb) -> void: var w := sin(t * 1.6); var p := Limb.along([20, -12, 12, 48, -9, 12, 66, -16 + w, 9, 70, -34 + 2.0 * w, 6, 62 + 3.0 * w, -48, 3.4, 66 + 6.0 * w, -58, 1.0]); fins.call(o, p, 5, 1.0, 11.0); o.solid(PackedVector2Array([Vector2(62 + 4.0 * w, -52), Vector2(54 + 7.0 * w, -70), Vector2(66 + 6.0 * w, -62), Vector2(78 + 7.0 * w, -70), Vector2(69 + 5.0 * w, -52)]), fin, 2.0); o.ribbon(p, c.darkened(0.12)); scales.call(o, p, 4)).flows = true
	limb("coil2", 0, 0, func(o: Limb) -> void: var p := Limb.along([-40, -17, 9, -24, -29, 12, 4, -33, 13.5, 34, -28, 13, 50, -14, 11], 9); o.ribbon(p, c.darkened(0.16)); scales.call(o, p, 4))
	limb("neck", 0, 0, func(o: Limb) -> void: var p := _neck(j.neck.get_meta("d", 0.0)); fins.call(o, p, 4, 1.0, 15.0 if g else 10.0); o.ribbon(p, c, belly, -1.0); for i in range(3, p.size() - 1, 2): var way := Vector2(p[i].x - p[i - 1].x, p[i].y - p[i - 1].y).normalized(); var n := Vector2(way.y, -way.x); var at := Vector2(p[i].x, p[i].y); o.line(at.x + n.x * p[i].z * 0.42, at.y + n.y * p[i].z * 0.42, at.x + n.x * p[i].z * 0.95, at.y + n.y * p[i].z * 0.95, belly.darkened(0.28), 0.9); scales.call(o, p, 4)).flows = true
	limb("coil", 0, 0, func(o: Limb) -> void: var p := Limb.along([54, -14, 11, 38, -6, 13, 6, -7, 14, -26, -7, 13, -47, -13, 11, -40, -20, 9], 9); o.ribbon(p, c, belly, -1.0); for i in range(3, p.size() - 6, 3): o.line(p[i].x, p[i].y + p[i].z * 0.42, p[i].x - 0.6, p[i].y + p[i].z * 0.95, belly.darkened(0.28), 0.9); if g: for q: Array in [[4, -16, 14, -8], [9, -18, 19, -10]]: o.scratch(q, Color("c9c3dc"), 1.4))
	limb("head", -26, -88, func(o: Limb) -> void:        # its neck ends at the joint; the head is drawn round it
		o.hard([-22, -99, -8, -108, 10, -112, 2, -102, 14, -100, 2, -94, 10, -86, -6, -84, -18, -84], fin, 2.6); for q: Array in [[-18, -95, 6, -110], [-16, -92, 10, -99], [-16, -88, 6, -87]]: o.scratch(q, fin.darkened(0.35), 1.0)
		if g: o.spike(-30, -101, -6, -122, 4.6, bone, -8.0); o.spike(-36, -100, -24, -120, 3.4, bone, -5.0)
		o.soft([-64, -86, -62, -94, -50, -99, -36, -104, -22, -100, -15, -90, -20, -80, -34, -79, -50, -81, -61, -82], c.lightened(0.05), 4.4); o.scratch([-60, -91, -56, -92.4], Limb.INK, 1.6); for x: float in [-59, -52, -45, -38]: o.spike(x, -82.6, x - 1.4, -73.6 if x < -50 else -76.4, 1.7, bone)
		if g: o.scratch([-46, -101, -40, -92, -42, -83], Color("c9c3dc"), 1.7); for q: Array in [[-44, -97], [-41, -91]]: o.scratch([q[0] - 2.6, q[1] + 1, q[0] + 2.6, q[1] - 1], Color("c9c3dc"), 1.0)
		o.hard([-50, -97.6, -34, -100, -30, -95, -46, -92.6], c.darkened(0.34), 1.0, 0.1, false))
	limb("jaw", -24, -82, func(o: Limb) -> void: o.soft([-56, -70, -44, -76, -28, -82, -20, -78, -24, -70, -38, -66, -50, -65], belly.darkened(0.08), 2.4, 0.1); o.soft([-52, -70.4, -42, -75, -28, -80, -26, -75, -38, -71], Color("8f3038"), 1.0, 0.05, false); for x: float in [-51, -43]: o.spike(x, -71 - (x + 51) * 0.3, x - 0.6, -78 - (x + 51) * 0.3, 1.5, bone), "head").show_behind_parent = true
	eyes_("head", -40, -93, func(o: Limb) -> void: o.eye(-40, -92.4, 3.6, Color("ffe04a") if not g else Color("ff5a50"), 0.9)); shine("head", -40, -92, 14, Color("ffd24a") if not g else Color("ff4a48"), 0.45)
func _move_serpent(_b: float, s: float, r: float, f: float) -> void:
	j_roar = r; j.neck.set_meta("d", f); if flow() or f > 0.0: j.neck.queue_redraw(); j.tail.queue_redraw()
	var p := _neck(f); var e := p[-1]; var q := p[-4]; j.head.position = Vector2(e.x, e.y); var a := Vector2(e.x - q.x, e.y - q.y).angle(); a = wrapf(a - PI * 0.86, -PI, PI); turn("head", a * 0.45 - 0.25 * maxf(0.0, s) + 0.12 * r + 0.2 * f); turn("jaw", -0.06 - 0.05 * sin(t * 1.9) - 0.42 * r - 0.35 * absf(s))


# ---- the troll: a hill with arms

func _troll() -> void:
	var c := Color("8b9187") if not grim else Color("6f86a3"); var moss := Color("6d8a4a") if not grim else Color("e6edf5"); var g := grim; var bone := Color("e9dfc4"); var hide := Color("6e4d39") if not grim else Color("4d4a63"); var gold := Color("dcae4e")
	var crack := func(o: Limb, a: Array) -> void: o.scratch(a, c.darkened(0.42), 1.2)
	limb("fararm", -20, -78, func(o: Limb) -> void: o.tube([-18, -80, 12, -38, -62, 11, -42, -38, 10, -42, -20, 9], c.darkened(0.18)); o.soft([-54, -18, -50, -28, -38, -29, -31, -20, -33, -9, -43, -6, -52, -9], c.darkened(0.18), 3.0); for x: float in [-48, -42, -36]: o.scratch([x, -18, x - 1, -8], c.darkened(0.5), 1.2))
	limb("farleg", -12, -34, func(o: Limb) -> void: o.tube([-10, -38, 13, -18, -20, 11, -17, -11, 10], c.darkened(0.16)); o.soft([-34, 0, -32, -9, -19, -13, -7, -8, -6, 0], c.darkened(0.16), 2.4); for x: float in [-31, -24, -17]: o.ball(x, -2.6, 3.0, c.darkened(0.02), 1.2))
	limb("body", 0, -30, func(o: Limb) -> void:
		o.soft([-28, -44, -30, -70, -18, -90, 6, -100, 30, -94, 44, -74, 42, -46, 30, -28, 4, -22, -18, -27], c, 9.0, 0.16)
		o.soft([-24, -48, -21, -64, -8, -66, 2, -54, -1, -36, -14, -30, -23, -36], c.lightened(0.14), 3.0, 0.08, false); crack.call(o, [12, -80, 18, -70, 15, -60, 22, -52]); crack.call(o, [30, -72, 26, -62, 32, -54]); crack.call(o, [-14, -60, -9, -52, -13, -44]); crack.call(o, [6, -48, 12, -40, 9, -34])
		o.hard([-26, -40, 4, -31, 37, -40, 34, -28, 4, -20, -22, -28], hide, 2.4); o.hard([-17, -29, 10, -22, 8, -6, 2, -11, -4, -4, -10, -12, -15, -10], hide.lightened(0.05), 2.4); o.ball(-5, -29, 5.2, bone if not g else gold, 2.0); if not g: for q: Array in [[-7, -29.6], [-3.2, -29.4]]: o.draw_circle(Vector2(q[0], q[1]), 1.2, Limb.INK)
		if not g: o.soft([10, -99, 22, -104, 36, -97, 45, -80, 42, -72, 34, -84, 22, -92], moss, 3.0); for q: Array in [[16, -101, 14, -109], [23, -103, 25, -112], [32, -98, 37, -106]]: o.spike(q[0], q[1], q[2], q[3], 2.4, moss.darkened(0.1)))
	limb("leg", 20, -34, func(o: Limb) -> void: o.tube([20, -38, 15, 27, -22, 13, 25, -13, 12], c); o.soft([3, 0, 5, -10, 20, -15, 36, -9, 37, 0], c, 3.0); for x: float in [6.6, 14.4, 22]: o.ball(x, -2.8, 3.6, c.lightened(0.14), 1.4); crack.call(o, [26, -30, 32, -22, 29, -14]))
	if g: limb("fur", 4, -86, func(o: Limb) -> void:
		var w := [-30, -72, -20, -92, 2, -104, 28, -100, 46, -84, 52, -64, 45, -69, 42, -58, 36, -72, 29, -62, 24, -78, 15, -68, 9, -82, 1, -71, -6, -82, -13, -69, -18, -78, -25, -63]; o.hard(w, moss.darkened(0.10), 4.0); for i in 5: o.scratch([-12 + i * 12, -95 + absf(i - 1) * 2.5, -9 + i * 12, -84 + absf(i - 1) * 2.5], moss.darkened(0.35), 1.2))
	limb("head", -8, -80, func(o: Limb) -> void:
		o.soft([-39, -76, -37, -90, -26, -101, -10, -101, 0, -90, 0, -76, -10, -66, -30, -65], c.lightened(0.06), 5.0); o.hard([1, -92, 13, -95, 9, -86, 0, -80], c, 1.6)
		o.soft([-41, -70, -37, -77, -20, -78, -7, -74, -8, -66, -18, -61, -34, -61], c.lightened(0.14), 2.4); o.scratch([-38, -71, -26, -72.6, -12, -71], Color("2b2024"), 2.2)
		o.spike(-34, -70, -38, -84, 3.4, bone, 1.4); if g: o.hard([-17, -70, -18, -78, -14, -79, -11, -76, -10.6, -70], bone, 1.2)
		else: o.spike(-14, -70, -11, -83, 3.2, bone, -1.4)
		o.soft([-36, -80, -33, -87, -26, -87, -23, -80, -28, -76, -34, -76], c.lightened(0.02), 2.4); o.hard([-39, -90, -28, -91, -21, -87.6, -8, -94, -7, -89, -20, -83.6, -29, -86, -38, -85.4], c.darkened(0.36), 1.0, 0.1, false); crack.call(o, [-14, -100, -11, -94, -14, -90])
		if g: o.scratch([-11, -97, -7, -86, -9, -76], Color("dfe7f2"), 1.8); for q: Array in [[-10, -92], [-8, -86], [-8.4, -80]]: o.scratch([q[0] - 2.6, q[1] + 1, q[0] + 2.6, q[1] - 1], Color("dfe7f2"), 1.0)
		)
	eyes_("head", -16, -85, func(o: Limb) -> void: o.eye(-15.4, -84.6, 3.1, Color("ffb63c") if not g else Color("7fe6ff"), -0.8)); eyes_("head", -33, -85, func(o: Limb) -> void: o.eye(-33.6, -84.6, 2.6, Color("ffb63c") if not g else Color("7fe6ff"), 0.7)); shine("head", -16, -85, 14, Color("ffa63c") if not g else Color("6fd8ff"), 0.5)
	if g: limb("crown", -18, -98, func(o: Limb) -> void: o.hard([-36, -94, -40, -112, -31, -104, -26, -117, -19, -106, -12, -118, -8, -105, 1, -112, -2, -94, -18, -97], gold, 2.6); o.hard([-37, -97, -18, -100, -1, -97, -1, -92, -18, -95, -36, -92], gold.darkened(0.12), 1.2); for q: Array in [[-28, -96.4], [-18, -97.6], [-8, -96.6]]: o.ball(q[0], q[1], 2.0, Color("58b8e8"), 0.8), "head")
	limb("arm", 32, -80, func(o: Limb) -> void:        # the arm that carries the tree
		if g: o.tube([34, -16, 3.6, 46, -92, 3.6], Color("5c4636")); o.hard([28, -92, 34, -112, 62, -108, 66, -88, 60, -82, 32, -84], Color("8794a8"), 4.6); for x: float in [35, 56]: o.hard([x, -111.4 + (x - 35) * 0.16, x + 4, -111, x + 3, -84, x - 1, -84.4], gold, 1.0); o.spike(30, -98, 16, -98, 4.0, Color("8794a8"))
		else: o.tube([36, -14, 4.0, 40, -54, 5.4, 46, -86, 9.0, 49, -106, 10.0], Color("7b5a40")); o.soft([39, -106, 45, -112, 55, -111, 59, -105, 50, -101], Color("b08a5e"), 1.4); o.tube([40, -72, 1.8, 28, -82, 1.4, 25, -92, 0.7], Color("7b5a40")); o.tube([52, -84, 2.0, 63, -92, 0.8], Color("7b5a40")); for q: Array in [[42, -60, 44, -78], [48, -70, 51, -94]]: o.scratch(q, Color("4d3627"), 1.3); o.soft([53, -98, 60, -96, 60, -84, 55, -78, 53, -88], moss, 1.4)
		o.tube([32, -80, 15, 50, -62, 13, 50, -42, 12, 40, -32, 10.5], c); o.soft([26, -30, 29, -41, 42, -42, 48, -32, 44, -20, 32, -19], c.lightened(0.05), 3.4); for y: float in [-35, -30, -25]: o.scratch([27.4, y, 35, y - 1], c.darkened(0.45), 1.3)
		o.soft([18, -76, 22, -92, 38, -97, 52, -86, 52, -70, 38, -64], c.lightened(0.04), 5.0); crack.call(o, [32, -90, 38, -82, 35, -74]); if g: for q: Array in [[27, -92, 24, -106], [38, -96, 40, -111], [49, -88, 58, -100]]: o.spike(q[0], q[1], q[2], q[3], 3.6, Color("cfe6f7")))
func _move_troll(b: float, s: float, r: float, f: float) -> void: j.body.scale = Vector2(1.0 + 0.007 * b, 1.0 + 0.013 * b); turn("head", 0.03 * sin(t * 0.9) - 0.08 * s + 0.16 * r + f * 0.3); j.head.position = Vector2(-8, -80 - 1.1 * b); turn("arm", 0.02 * b - 1.75 * s - 0.25 * r); turn("fararm", 0.03 * sin(t * 1.1) + 0.55 * r - 0.25 * s); if j.has("fur"): j.fur.position.y = -86 - 0.9 * b


# ---- the skeleton: tall and thin, a crown, a torn robe and a long sword

func _skeleton() -> void:
	var bone := Color("e6dcc0") if not grim else Color("b8b3ae"); var robe := Color("53407a") if not grim else Color("23222e"); var g := grim; var steel := Color("a9b4c6") if not grim else Color("5b5f73"); var gold := Color("dcae4e") if not grim else Color("8f7bd0"); var cold := Color("6fe3ff") if not grim else Color("c06bff"); var inside := Color("241b30")
	limb("cape", 6, -84, func(o: Limb) -> void: o.hard([-14, -84, -25, -108, -20, -110, -9, -97, 8, -97, 25, -114, 30, -111, 24, -86, 37, -62, 45, -30, 55, -3, 46, -9, 40, 0, 32, -9, 24, 0, 14, -8, 4, -1, -5, -8, -14, 0, -21, -9, -30, -1, -36, -7, -40, 0, -36, -30, -29, -60, -24, -80], robe.darkened(0.24), 6.0); o.scratch([-22, -106, -13, -86], robe.lightened(0.25), 1.6); o.scratch([26, -109, 21, -88], robe.lightened(0.1), 1.6); o.scratch([-24, -60, -28, -10], robe.darkened(0.5), 1.4); for q: Array in [[20, -68, 28, -34, 34, -12], [10, -60, 14, -30, 18, -10], [28, -56, 40, -14]]: o.scratch(q, robe.darkened(0.5), 1.4))
	limb("fararm", -14, -80, func(o: Limb) -> void:
		for q: Array in [[-14, -80, 2.4, -28, -66, 1.9], [-28, -66, 2.4, -36, -48, 1.8]]: o.tube(q, bone.darkened(0.16))
		o.ball(-28, -66, 3.2, bone.darkened(0.12), 1.2)
		for q: Array in [[-36, -48, -44, -44, -48, -38], [-36, -48, -42, -40, -43, -33], [-35, -47, -36, -38, -35, -31]]: o.tube([q[0], q[1], 1.5, q[2], q[3], 1.3, q[4], q[5], 0.5], bone.darkened(0.10)))
	for q: Array in [["farleg", -9, true], ["leg", 9, false]]: limb(q[0], q[1], -40, func(o: Limb) -> void: var k := bone.darkened(0.16) if q[2] else bone; var x: float = q[1]; o.tube([x, -42, 3.4, x - 2, -24, 2.6], k); o.tube([x - 2, -24, 3.0, x + 1, -4, 2.2], k); o.ball(x - 2, -23, 4.2, k, 1.6); o.soft([x - 15, 0, x - 13, -4, x - 2, -7, x + 6, -4, x + 6, 0], k, 1.6); if g: o.hard([x - 7, -21, x + 4, -21, x + 5, -5, x - 4, -5], steel, 2.0))
	limb("body", 0, -40, func(o: Limb) -> void:
		o.soft([-17, -76, -10, -84, 10, -84, 17, -75, 14, -58, 6, -52, -8, -52, -14, -60], inside, 2.0, 0.05); o.tube([1, -84, 2.8, 2, -60, 2.6, 0, -42, 2.8], bone.darkened(0.10)); for y: float in [-56, -51.4, -46.8]: o.ball(1, y, 3.5, bone, 1.2)
		for i in 4: var y := -79.0 + i * 6.2; var w := 16.5 - absf(i - 1.0) * 1.7; o.tube([1, y - 1, 1.6, -w * 0.7, y - 1.6, 1.9, -w, y + 3, 1.8, -w * 0.45, y + 6.4, 1.3], bone); o.tube([1, y - 1, 1.6, w * 0.7, y - 1.6, 1.9, w, y + 3, 1.8, w * 0.45, y + 6.4, 1.3], bone.darkened(0.12))
		if g: o.hard([-19, -78, -8, -85, 2, -82, 12, -86, 20, -77, 16, -62, 3, -55, -13, -61], steel, 4.0); o.scratch([2, -81, 2, -56], steel.darkened(0.4), 1.4); o.hard([-3, -75, 2, -79, 7, -75, 5, -68, 2, -65, -1, -68], cold, 1.0)
		o.soft([-15, -46, -8, -43, 2, -41, 12, -43, 17, -47, 13, -37, 3, -33, -9, -36], bone, 2.4); o.hard([-16, -43, 2, -37, 18, -44, 17, -37, 2, -31, -15, -36], Color("4a3226"), 1.6); o.ball(1, -34, 4.4, gold, 1.8)
		o.hard([-14, -36, 2, -31, 16, -37, 20, -14, 14, -19, 10, -7, 4, -16, -1, -5, -6, -15, -12, -8, -15, -20], robe, 3.0); if not g: o.scratch([-10, -73, -4, -68], bone.darkened(0.4), 1.0))
	limb("head", 0, -86, func(o: Limb) -> void:
		o.tube([1, -80, 2.8, -1, -90, 2.6], bone.darkened(0.12)); o.soft([-20, -100, -18, -112, -6, -118, 8, -115, 14, -104, 10, -95, 2, -92, -14, -92], bone, 4.4, 0.24); o.hard([-20, -106, -9, -101.4, -9.4, -97, -13, -95.6, -18, -97.4], inside, 0.4, 0.02); o.hard([-5.4, -101.4, 8, -107, 7.4, -99, 3, -95.6, -3.4, -97], inside, 0.4, 0.02); o.hard([-21, -108.6, -8, -103.4, -5, -103.4, 9, -109.6, 8.6, -106.4, -5, -100.8, -9, -100.8, -20.6, -105.4], bone.darkened(0.14), 0.8, 0.1); o.hard([-9.6, -97, -7, -101, -5, -96.6], inside, 0.4, 0.02, false); o.scratch([8, -112, 5, -107, 9, -103], bone.darkened(0.5), 1.0)
		if g: o.scratch([3, -114, 0, -106], Color("6a5f62"), 1.6); o.spike(-14, -110, -30, -130, 4.0, bone.darkened(0.25), 6.0); o.spike(7, -111, 28, -130, 4.4, bone.darkened(0.25), -7.0))
	limb("jaw", 4, -94, func(o: Limb) -> void: o.soft([-15, -91, -4, -90, 5, -94, 7, -88, 0, -82, -11, -82], bone.darkened(0.06), 2.0); for i in 5: o.box(-14 + i * 3.5, -92.6, 2.4, 3.6, Color("f4ecd6") if not g else Color("cfc9c0")); o.scratch([-15, -89, -3, -88.6, 4, -91], Limb.INK, 0.8), "head").show_behind_parent = false
	eyes_("head", -6, -100, func(o: Limb) -> void: for q: Array in [[-14, -99.4, 1.5], [1.4, -99.4, 1.8]]: o.draw_circle(Vector2(q[0], q[1]), q[2], cold, true, -1, true); o.draw_circle(Vector2(q[0], q[1]), q[2] * 0.45, Color("f4ffff"), true, -1, true)); shine("head", -14, -99.4, 9, cold, 0.6); shine("head", 1.4, -99.4, 10, cold, 0.6)
	limb("crown", -3, -110, func(o: Limb) -> void:
		if g: for q: Array in [[-16, -112, -20, -124], [-9, -114, -10, -130], [-2, -115, -2, -134], [5, -114, 7, -129], [11, -111, 15, -122]]: o.spike(q[0], q[1], q[2], q[3], 2.6, steel.lightened(0.1)); o.hard([-19, -112, -3, -116, 13, -112, 12.4, -107, -3, -110.6, -18, -107], steel, 1.4); o.ball(-3, -113, 2.2, cold, 0.8)
		else: o.hard([-19, -109, -23, -125, -14, -117, -9, -130, -3, -118, 4, -130, 8, -117, 16, -124, 13, -108, -3, -113], gold, 2.8); o.hard([-19, -112, -3, -115.6, 13, -112, 12.4, -107, -3, -110.6, -18, -107], gold.darkened(0.14), 1.2); for q: Array in [[-12, -110.6], [-3, -113], [6, -111.4]]: o.ball(q[0], q[1], 1.9, Color("b8323c"), 0.7), "head")
	limb("arm", 15, -80, func(o: Limb) -> void:        # the sword is held up in front of it
		var sw := func(a: Vector2, b: Vector2, w: float) -> void: var d := (b - a).normalized(); var n := d.orthogonal() * w; o.solid(PackedVector2Array([a + n, b + n * 0.8 - d * 11.0, b, b - n * 0.8 - d * 11.0, a - n]), steel, w * 0.9, 0.30); o.scratch([a.x, a.y, (b - d * 14.0).x, (b - d * 14.0).y], steel.darkened(0.3), 1.0)
		sw.call(Vector2(-19, -58), Vector2(-54, -112 if not g else -118), 3.6 if not g else 6.0); if g: for u_: float in [0.25, 0.45, 0.65]: var p := Vector2(-19, -58).lerp(Vector2(-54, -118), u_); o.spike(p.x - 4, p.y + 3, p.x - 14, p.y - 1, 2.8, steel); o.scratch([-24, -64, -42, -96], cold, 1.6)
		o.tube([-26, -51, 1.9, -11, -61, 1.9], gold); o.tube([-19, -57, 2.0, -12, -46, 2.0], Color("4a3226")); o.ball(-11, -44, 2.8, gold, 1.0)
		o.tube([15, -80, 2.8, 20, -62, 2.2], bone); o.tube([20, -62, 2.6, -13, -51, 1.9], bone); o.ball(20, -62, 3.6, bone, 1.4); o.ball(-15, -51.4, 4.0, bone, 1.4); for i in 3: o.scratch([-18 + i * 2.6, -53, -16 + i * 2.4, -48.4], bone.darkened(0.4), 0.9)
		if g: o.spike(22, -88, 36, -102, 4.0, steel); o.spike(14, -91, 17, -107, 3.6, steel)
		o.soft([5, -77, 8, -90, 20, -92, 28, -81, 24, -71, 12, -70], robe.lightened(0.08) if not g else steel, 3.0); o.scratch([7, -75, 15, -72, 25, -75], gold, 1.4))
func _move_skeleton(b: float, s: float, r: float, f: float) -> void: turn("head", 0.04 * sin(t * 0.9) - 0.08 * s + 0.14 * r + f * 0.7); j.head.position = Vector2(0, -86 - 0.7 * b + 10.0 * f); turn("jaw", -0.03 - 0.02 * sin(t * 1.7) - 0.34 * r); turn("arm", 0.025 * b + 0.95 * maxf(0.0, -s * 3.0) - 1.02 * maxf(0.0, s) + 0.2 * r + 0.8 * f); turn("fararm", 0.05 * sin(t * 1.2) + 0.7 * r - 0.3 * s); turn("cape", 0.035 * sin(t * 1.2) + 0.03 * sin(t * 2.9) - 0.06 * s); j.body.scale.y = 1.0 + 0.008 * b


# ---- the dragon: wings up, a long neck, and fire in its chest

func _dragon_neck(r: float, s: float, f: float) -> Array[Vector3]:
	var w := sin(t * 1.15); var h := maxf(0.0, s); var back := maxf(0.0, -s); var tip := Vector2(-42 + 2.6 * w - 16.0 * h + 14.0 * back - 8.0 * r, -92 - 1.6 * sin(t * 1.7) + 30.0 * h - 6.0 * back + 12.0 * r + 64.0 * f)
	return Limb.along([-2, -48, 16, -18, -60 + 14.0 * f, 13.5, -26 + 1.2 * w, -78 + 8.0 * h + 40.0 * f, 11.5, -24 + 2.0 * w - 8.0 * h, -94 + 18.0 * h + 56.0 * f, 10, tip.x + 8, tip.y - 9, 9, tip.x, tip.y, 8.4], 7)
var neck_now := [0.0, 0.0, 0.0]
func _dragon() -> void:
	var c := Color("b23a30") if not grim else Color("3a3547"); var belly := Color("e8b66a") if not grim else Color("7a5a78"); var skin := Color("7e2430") if not grim else Color("57306b"); var g := grim; var bone := Color("eadfc6") if not grim else Color("a79fb0"); var fire := Color("ffb23c") if not grim else Color("b06bff")
	var wing := func(o: Limb, a: Array, col: Color, memb: Color, torn: bool) -> void:        # a: root, elbow, then the four finger ends
		var p := Limb.pts(a); var v := PackedVector2Array([p[0], p[1]]); for i in range(2, p.size()): v.append(p[i]); if i < p.size() - 1: var m := (p[i] + p[i + 1]) / 2.0; v.append(m.lerp(p[1], 0.26)); if torn and i == 3: v.append(m.lerp(p[1], 0.52)); v.append(m.lerp(p[1], 0.24) + (p[i + 1] - p[i]) * 0.16)
		o.solid(v, memb, 7.0, 0.14); for i in range(2, p.size() - 1): var way := p[i] - p[1]; o.tube([p[1].x, p[1].y, 2.2, p[1].x + way.x * 0.5, p[1].y + way.y * 0.5 - 2.0, 1.7, p[i].x, p[i].y, 0.6], col)
		o.tube([p[0].x, p[0].y, 5.2, (p[0].x + p[1].x) / 2 + 4, (p[0].y + p[1].y) / 2 + 2, 3.8, p[1].x, p[1].y, 3.0], col); o.spike(p[1].x, p[1].y - 1, p[1].x - 6, p[1].y - 11, 2.4, bone, 1.4)
	limb("wing2", 8, -62, func(o: Limb) -> void: wing.call(o, [6, -60, -8, -112, -52, -128, -42, -106, -22, -88, -2, -62], c.darkened(0.24), skin.darkened(0.24), false))
	limb("tail", 34, -20, func(o: Limb) -> void:
		var w := sin(t * 1.25); var p := Limb.along([22, -26, 16, 46, -14, 12, 68, -8, 8.5, 86, -14 - w, 5.6, 91 + w, -32 - 2.0 * w, 3.4, 82 + 3.0 * w, -46 - 2.0 * w, 1.6], 8); for i in range(4, p.size() - 4, 5): var way := Vector2(p[i + 1].x - p[i - 1].x, p[i + 1].y - p[i - 1].y).normalized(); var n := Vector2(way.y, -way.x); o.spike(p[i].x + n.x * p[i].z * 0.7, p[i].y + n.y * p[i].z * 0.7, p[i].x + n.x * (p[i].z + 8.0) + way.x * 5.0, p[i].y + n.y * (p[i].z + 8.0) + way.y * 5.0, 2.8, bone)
		var e := p[-1]; o.solid(PackedVector2Array([Vector2(e.x + 2, e.y + 4), Vector2(e.x - 9, e.y - 3), Vector2(e.x - 6, e.y - 17), Vector2(e.x + 6, e.y - 6)]), skin, 2.0); o.ribbon(p, c, belly, 1.0)).flows = true
	limb("farleg", -8, -26, func(o: Limb) -> void: o.tube([-8, -34, 9, -20, -20, 7.5, -19, -6, 5.5], c.darkened(0.20)); o.soft([-34, 0, -31, -6, -19, -9, -12, -5, -12, 0], c.darkened(0.20), 2.0); for x: float in [-32, -26, -20]: o.spike(x, -2.4, x - 6, 0.5, 2.0, bone))
	limb("body", 6, -22, func(o: Limb) -> void:
		o.soft([-26, -36, -22, -56, -6, -66, 16, -62, 36, -48, 46, -28, 38, -12, 14, -8, -8, -11, -22, -20], c, 8.0, 0.16); o.soft([-26, -38, -21, -54, -11, -56, -5, -42, -6, -22, -14, -12, -23, -22], belly, 3.0, 0.12, false); for i in 5: o.scratch([-25 + i * 0.8, -45 + i * 7, -14, -43 + i * 7, -6, -46 + i * 7.4], belly.darkened(0.32), 1.1)
		for q: Array in [[6, -62], [17, -58], [28, -51], [37, -41]]: o.spike(q[0], q[1], q[0] + 5, q[1] - 11, 3.2, bone)
		for q: Array in [[14, -48], [24, -42], [18, -36], [30, -32], [10, -30]]: o.scratch([q[0] - 4, q[1] - 2, q[0], q[1] + 1.6, q[0] + 4, q[1] - 2], c.darkened(0.35), 1.1)
		if g: for q: Array in [[-18, -42, -13, -34, -17, -27], [-10, -38, -12, -30, -8, -24]]: o.scratch(q, fire, 1.6))
	shine("body", -14, -36, 26, fire, 0.0 if not grim else 0.5)
	limb("leg", 24, -26, func(o: Limb) -> void: o.soft([12, -20, 14, -36, 28, -42, 42, -32, 42, -16, 30, -8, 18, -10], c.lightened(0.04), 4.4); o.tube([30, -16, 8.5, 22, -8, 6.4, 24, -4, 5.4], c); o.soft([6, 0, 8, -7, 22, -10, 34, -6, 35, 0], c, 2.4); for x: float in [8, 15, 22]: o.spike(x, -2.6, x - 6.6, 0.5, 2.3, bone); for q: Array in [[24, -30], [32, -26], [26, -20]]: o.scratch([q[0] - 4, q[1] - 2, q[0], q[1] + 1.6, q[0] + 4, q[1] - 2], c.darkened(0.35), 1.1))
	limb("neck", 0, 0, func(o: Limb) -> void:
		var p := _dragon_neck(neck_now[0], neck_now[1], neck_now[2]); for i in range(4, p.size() - 3, 4): var way := Vector2(p[i + 1].x - p[i - 1].x, p[i + 1].y - p[i - 1].y).normalized(); var n := Vector2(-way.y, way.x); o.spike(p[i].x + n.x * p[i].z * 0.7, p[i].y + n.y * p[i].z * 0.7, p[i].x + n.x * (p[i].z + 8.0) - way.x * 5.0, p[i].y + n.y * (p[i].z + 8.0) - way.y * 5.0, 2.8, bone)
		o.ribbon(p, c, belly, -1.0); for i in range(3, p.size() - 1, 2): var way := Vector2(p[i].x - p[i - 1].x, p[i].y - p[i - 1].y).normalized(); var n := Vector2(way.y, -way.x); o.line(p[i].x + n.x * p[i].z * 0.42, p[i].y + n.y * p[i].z * 0.42, p[i].x + n.x * p[i].z * 0.95, p[i].y + n.y * p[i].z * 0.95, belly.darkened(0.32), 1.0)).flows = true
	limb("head", -42, -92, func(o: Limb) -> void:
		for q: Array in ([[-46, -103, -22, -118, 3.8, -5.0], [-40, -100, -14, -106, 3.2, -4.0]] if not g else [[-48, -104, -22, -128, 4.6, -7.0], [-42, -101, -8, -114, 4.2, -6.0], [-38, -96, -12, -96, 3.0, -3.0], [-60, -102, -57, -114, 2.6, 0.0]]): o.spike(q[0], q[1], q[2], q[3], q[4], bone, q[5])
		o.soft([-78, -93, -76, -99, -66, -101, -56, -107, -42, -106, -32, -97, -35, -86, -48, -84, -62, -87, -76, -88], c.lightened(0.05), 4.0); o.scratch([-75, -96, -71.6, -97], Limb.INK, 1.7); for q: Array in [[-74, 7.4], [-68, 5.0], [-62, 5.6], [-56, 4.4]]: o.spike(q[0], -88.4 + (q[0] + 74) * 0.08, q[0] - 1, -88.4 + q[1], 1.5, Color("f1e8d2"))
		o.hard([-64, -101, -52, -108, -44, -104, -49, -99, -60, -97], c.darkened(0.34), 1.0, 0.1, false); o.spike(-38, -88, -26, -78, 3.0, bone, 1.0)
		if g: o.scratch([-54, -106, -49, -97, -51, -87], Color("cbbfd2"), 1.7); for q: Array in [[-52, -102], [-49.4, -96], [-50, -91]]: o.scratch([q[0] - 2.6, q[1] + 1, q[0] + 2.6, q[1] - 1], Color("cbbfd2"), 1.0)
		)
	limb("jaw", -42, -88, func(o: Limb) -> void: o.soft([-72, -79, -58, -84, -42, -90, -35, -86, -40, -79, -54, -75, -66, -74], c.darkened(0.06), 2.4); o.soft([-68, -79.4, -56, -83, -44, -87, -42, -83, -54, -79], Color("e8703a") if not g else Color("8a48c8"), 0.8, 0.05, false); for x: float in [-68, -60, -52]: o.spike(x, -80 - (x + 68) * 0.2, x - 0.6, -86.4 - (x + 68) * 0.2, 1.4, Color("f1e8d2")), "head").show_behind_parent = true
	eyes_("head", -56, -98, func(o: Limb) -> void: o.eye(-55.4, -97.4, 3.3, Color("ffe04a") if not g else Color("d58aff"), 0.9)); shine("head", -55, -97, 14, Color("ffc23c") if not g else Color("b86bff"), 0.5); shine("jaw", -64, -82, 22, fire, 0.35)
	limb("wing", 14, -60, func(o: Limb) -> void: wing.call(o, [12, -56, 26, -116, 74, -132, 84, -104, 76, -76, 46, -44] if not g else [12, -56, 24, -120, 72, -138, 88, -108, 80, -76, 46, -42], c, skin, g))
func _move_dragon(b: float, s: float, r: float, f: float) -> void:
	neck_now = [r, s, f]; if flow() or f > 0.0: j.neck.queue_redraw(); j.tail.queue_redraw()
	var e := _dragon_neck(r, s, f)[-1]; j.head.position = Vector2(e.x, e.y); turn("head", 0.05 * sin(t * 1.15) - 0.30 * maxf(0.0, s) - 0.10 * r + 0.3 * minf(0.0, s) * -1.0); turn("jaw", -0.05 - 0.03 * sin(t * 1.7) - 0.40 * r - 0.30 * absf(s)); j.body.scale = Vector2(1.0 + 0.008 * b, 1.0 + 0.014 * b); turn("wing", 0.05 * sin(t * 1.3) - 0.16 * r - 0.14 * s + 0.5 * f); turn("wing2", -0.05 * sin(t * 1.3) + 0.12 * r + 0.10 * s - 0.4 * f); j.wing.scale.y = 1.0 + 0.03 * sin(t * 1.3) + 0.05 * r
