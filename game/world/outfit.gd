class_name Outfit extends RefCounted
## What somebody wears, drawn on the small figure of world/folk.gd: eight tiers for each of the three classes.
## Armor, boots and weapons are the pictures of ui/gear_icon.gd themselves, so that an item looks on you as it does in the list. Helmets leave the face free and keep the shape of the class: a helm, a pointed hat or a hood.
## What is worn is in look.gear: {place: tier}, 0 for nothing. Only your own figure has it. It is never sent to the clan.

const GROUP := "wears"        # every figure of you there is
const EDGE := Color("1a1c2c")
const GOLD := Color("efc65c")
const FEATHER := Color("f3f6ff")
const INK := Color("120c0c")
static var _colors := {}


static func tier(look: Dictionary, slot: String) -> int: var g: Variant = look.get("gear"); return clampi(int(g.get(slot, 0)), 0, 8) if g is Dictionary else 0
## All pictures of you change at once.
static func tell(gear: Dictionary) -> void: var l := Engine.get_main_loop(); if l is SceneTree: (l as SceneTree).call_group(GROUP, "dress", gear)
## Metal, its light and its dark side, and the color of its details. The helmets and boots of the last three tiers come from other bosses than the rest.
static func metal(t: int, other := false) -> Array:
	var n := t + 10 if other and t > 5 else t; if not _colors.has(n): _colors[n] = GearIcon.METALS[n].map(func(s: String) -> Color: return Color(s))
	return _colors[n]
static func pen(p: Person.Part, x: float, y: float, kx: float, ky: float, t: int, turned := 0.0, other := false) -> GearIcon.Pen: var q := GearIcon.Pen.new(p, Vector2.ZERO, 1.0, false); q.metal(t + 10 if other and t > 5 else t); q.at = Transform2D(turned, Vector2(kx, ky), 0.0, Vector2(x, y)); q.turn(); return q
static func glow(p: Person.Part, x: float, y: float, r: float, c: Color, a := 0.3) -> void: p.draw_texture_rect(Pal.glow_tex(), Rect2(x - r, y - r, r * 2.0, r * 2.0), false, Color(c, a))
static func shape(p: Person.Part, a: Array, c: Color, w := 0.8) -> void: var v := Limb.pts(a); v.append(v[0]); v.append(v[1]); p.draw_polyline(v, EDGE, w * 2.0); p.poly(a, c)
static func flip(a: Array, s: float) -> Array:
	var o := a.duplicate(); for i in range(0, o.size(), 2): o[i] *= s
	return o


# ---- the body

static func boot(p: Person.Part, t: int) -> void: var q := pen(p, 0.1, 2.75, 0.152, 0.148, t, 0.0, true); GearIcon._boot(q, t); q.done()
## The armor over the clothes of the class. All of them keep the color of their cloak.
static func torso(p: Person.Part, t: int) -> void:
	var c := p.c; var m := metal(t); var trim: Color = m[0] if t < 6 else m[3]
	match p.role():
		1:
			var y := 0.0 if tier(p.look, "boots") == 0 else -1.4; var w := 8.0 + 0.15 * t; if t >= 3: _collar(p, t, m)
			p.poly([-w - 0.6, y + 0.5, -5.7, -13.4, -4.0, -19.4, 4.0, -19.4, 5.6, -13.4, w + 0.4, y + 0.5], EDGE); p._head(true); p.own()
			p.poly([-w, y, -5.3, -13.4, -3.7, -19.0, 3.8, -19.0, 5.2, -13.4, w - 0.2, y], c); p.poly([-w, y, -5.3, -13.4, -3.7, -19.0, -2.5, -19.0, -3.8, -13.0, 2.6 - w, y], c.lightened(0.16)); p.poly([3.0, -19.0, 3.8, -19.0, 5.2, -13.4, w - 0.2, y, w - 2.8, y, 3.9, -12.0], c.darkened(0.26))
			p.poly([-1.2, -10.0, 2.6, -10.0, 3.3, y, -1.7, y], m[3] if t not in [1, 7, 8] else m[2]); p.line(-1.2, -10.0, -1.7, y, m[1], 0.6); p.line(2.6, -10.0, 3.3, y, m[1], 0.6); p.poly([-w + 0.35, y - 1.6, w - 0.55, y - 1.6, w - 0.2, y, -w, y], trim)
			_plate(p, t, 0.285, 0.235); p._neck()
		2:
			p.poly([-4.8, -2.9, -4.6, -14.2, -4.0, -19.4, 4.0, -19.4, 5.9, -14.6, 6.4, -2.9], EDGE)
			p._head(true); p.own(); p.poly([-4.0, -8.0, 5.0, -8.0, 5.9, -3.4, -4.2, -3.4], c); p.poly([3.4, -8.0, 5.0, -8.0, 5.9, -3.4, 4.0, -3.4], c.darkened(0.25)); p.line(-4.2, -3.8, 5.8, -3.8, trim, 0.9); _plate(p, t, 0.300, 0.295); p._neck()
		_:
			var hem: Color = p._tunic(); p.poly([-4.4, -3.4, -4.6, -14.2, -4.0, -19.4, 4.0, -19.4, 5.8, -14.6, 6.3, -3.4], EDGE); p._quiver(); p._head(true); p.own()
			p.poly([-3.8, -9.0, 5.2, -9.0, 5.7, -4.0, -3.6, -4.0], hem); p.poly([3.6, -9.0, 5.2, -9.0, 5.7, -4.0, 4.1, -4.0], hem.darkened(0.2)); p.line(-3.5, -4.4, 5.6, -4.4, trim, 0.9); _plate(p, t, 0.285, 0.275)
			_pad(p, t, -1.0)
			p._neck(); p.poly([-4.0, -19.2, -1.6, -20.0, 3.0, -19.8, 4.5, -18.6, 3.0, -17.1, 0.6, -16.4, -2.4, -17.0], c.lightened(0.05)); p.poly([0.6, -16.4, 3.0, -17.1, 4.5, -18.6, 3.0, -18.4, 1.0, -17.4], c.darkened(0.2)); p.dot(1.2, -16.9, 0.95, m[3])
	if p.role() in [1, 2]: p.poly([-2.8, -19.7, 3.4, -19.7, 3.6, -17.9, 0.5, -17.1, -2.9, -17.9], m[2]); p.line(-2.8, -18.0, 0.5, -17.2, m[3], 0.6); p.line(0.5, -17.2, 3.5, -18.0, m[3], 0.6)
	if t == 8: glow(p, 0.6, -12.0, 8.0, m[3], 0.16)
static func _plate(p: Person.Part, t: int, kx: float, ky: float) -> void: var q := pen(p, 0.5, -19.2 + 22.0 * ky, kx, ky, t); q.part = "body"; q.at = _build(p) * q.at; GearIcon._armor(q, t); q.done(); p.own(); if p.role() != 0: _pad(p, t, -1.0)
## One shoulder by itself. The right one lies over the arm.
static func _pad(p: Person.Part, t: int, side: float) -> void: var k: float = [0.215, 0.225, 0.262, 0.235][p.role()] + 0.004 * t; var q := pen(p, 0.3 if side < 0.0 else -0.1, -12.1 + 18.0 * (k - 0.235), k, k, t); q.part = "right"; q.at = _build(p) * q.at * Transform2D(0.0, Vector2(side, 1.0), 0.0, Vector2.ZERO); GearIcon._armor(q, t); q.done(); if side < 0.0: p.own()
static func pad(p: Person.Part) -> void: var t := tier(p.look, "armor"); if t > 1: _pad(p, t, 1.0)


static func _build(p: Person.Part) -> Transform2D: var b := Person.Part.BUILD[p.role()]; return Transform2D(0.0, b, 0.0, Vector2(0, -19.4 * (1.0 - b.y)))
## A mage's collar stands up behind the head, higher with every tier.
static func _collar(p: Person.Part, t: int, m: Array) -> void:
	var h := 21.0 + 0.45 * t; var w := 6.4 + 0.42 * t
	for s: float in [-1.0, 1.0]: p.poly(flip([1.0, -17.0, 6.0, -16.4, w + 0.6, -h - 0.9, 4.6, -h + 1.6], s), EDGE); p.poly(flip([1.0, -17.4, 5.6, -16.9, w, -h, 4.8, -h + 2.2], s), p.c.darkened(0.30) if s > 0.0 else p.c.lightened(0.06)); p.line(s * 5.6, -16.9, s * w, -h, m[3] if t > 4 else p.c.lightened(0.35), 0.7)


## The cape. A ranger's is short and stands off to the back, a knight's falls to the heels. It grows, gets a border and then a torn or jagged hem with the tier of the armor; its place is 0, 0 at the neck.
static func cape(p: Person.Part) -> void:
	var r := p.role(); var t := tier(p.look, "armor"); if r == 3 or (r == 1 and t < 5): return
	var c := p.c; var m := metal(maxi(t, 1)); var w: float = [8.6, 8.4, 9.0][r] + 0.42 * t; var y: float = ([-6.6, -1.8, -3.4][r] + [0.36, 0.12, 0.30][r] * t) + 18.5; var trim: Color = m[1] if t < 5 else GOLD if t in [5, 7] else m[3]
	var hem: Array = []; var teeth := t in [6, 8]; var k := 5 if teeth else 4
	for i in k + 1: var x := lerpf(-w, 3.6, float(i) / k); hem.append_array([x, y - 0.5 * i + (0.9 if i % 2 == 0 else 0.0)]); if teeth and i < k: hem.append_array([x + (w + 3.6) / k * 0.62, y - 0.5 * i - 2.6])
	var side := [-3.4, -0.6, -5.7, 3.4, -w * 0.84, y * 0.62]; var v := side + hem + [3.8, -0.6]; var o := Limb.pts(v); o.append(o[0]); p.band_(o, EDGE, 1.5, false); p.poly(v, c.darkened(0.20))
	p.poly([-3.4, -0.6, -5.7, 3.4, -w * 0.84, y * 0.62, -w, y + 0.7, -w + 2.4, y - 0.4, -w * 0.62, y * 0.6, -3.6, 3.6], c.lightened(0.14)); p.line(-3.4, 4.0, -w * 0.50, y - 1.6, c.darkened(0.42), 0.6); p.line(-0.6, 5.0, -w * 0.12, y - 1.8, c.darkened(0.42), 0.6)
	if t >= 3: p.band_(Limb.pts(hem), trim, 1.1 if t < 5 else 1.5, false)
	if t == 8: glow(p, -w * 0.5, y - 1.0, 7.0, m[3], 0.30)
	if r == 2 and p.pull > 0.0:        # the shield is carried on the back when it is not in the hand
		p.turn_to(Vector2(-6.4, 8.6), 0.16, Vector2(0.86, 0.96)); p._shield(); p.turn_to()


static func sleeve(p: Person.Part, t: int) -> void:
	var m := metal(t); var c := p.c
	match p.role():
		1: p.poly([-1.5, -0.4, 1.5, -0.4, 2.5, 6.6, -2.4, 6.6], c.darkened(0.14)); p.poly([-1.5, -0.4, -0.5, -0.4, -0.9, 6.6, -2.4, 6.6], c.lightened(0.04)); p.poly([-2.2, 4.7, 2.2, 4.7, 2.5, 6.7, -2.4, 6.7], m[0]); p.line(-2.2, 4.8, 2.2, 4.8, m[3], 0.6)
		2: p.poly([-1.5, -0.4, 1.5, -0.4, 1.35, 6.6, -1.35, 6.6], m[0].darkened(0.10)); p.poly([-1.5, -0.4, -0.4, -0.4, -0.4, 6.6, -1.35, 6.6], m[1].lerp(m[0], 0.3)); p.line(-1.4, 3.3, 1.4, 3.3, m[2].darkened(0.2), 0.6); p.line(-1.4, 6.0, 1.4, 6.0, m[3], 0.7)
		_: var u: Color = p._tunic(); p.poly([-1.5, -0.4, 1.5, -0.4, 1.35, 6.4, -1.35, 6.4], u.darkened(0.18)); p.poly([-1.5, -0.4, -0.5, -0.4, -0.5, 6.4, -1.35, 6.4], u); p.box(-1.6, 3.2, 3.2, 3.3, m[0]); p.box(-1.6, 3.2, 1.1, 3.3, m[1]); p.line(-1.6, 3.4, 1.6, 3.4, m[3], 0.6)


## A chain round the neck, and a stone on a finger.
static func amulet(p: Person.Part) -> void:
	var t := tier(p.look, "amulet"); if t == 0: return
	var c := Armory.tier_color(t); p.draw_polyline(Limb.pts([-1.9, -18.4, -0.6, -15.8, 0.9, -14.7, 2.3, -15.8, 3.3, -18.4]), GOLD if t > 1 else Color("4a2c1c"), 0.45); p.dot(0.9, -14.2, 1.15, EDGE); p.dot(0.9, -14.2, 0.85, c); p.dot(0.65, -14.5, 0.3, c.lightened(0.6))
static func ring(p: Person.Part) -> void: var t := tier(p.look, "ring"); if t > 0: p.dot(0.55, 8.05, 0.55, EDGE); p.dot(0.55, 8.05, 0.40, Armory.tier_color(t))


static func shield(p: Person.Part, t: int) -> void:
	var m := metal(t); var c := p.c; var out: Array = {1: [], 6: [-5.6, -6.6, -7.2, -9.6, -2.6, -7.4, 0, -9.8, 2.6, -7.4, 7.2, -9.6, 5.6, -6.6], 7: [-5.4, -6.0, -8.6, -8.4, -7.0, -3.6, -8.8, -0.8, -5.2, 1.4, 5.2, 1.4, 8.8, -0.8, 7.0, -3.6, 8.6, -8.4, 5.4, -6.0], 8: [-5.6, -3.6, -8.2, -5.6, -7.6, -9.8, -5.0, -7.2, 0, -8.2, 5.0, -7.2, 7.6, -9.8, 8.2, -5.6, 5.6, -3.6]}.get(t, [])
	if not out.is_empty(): shape(p, out, m[2] if t != 7 else m[1], 0.5)
	p.poly([-5.6, -6.6, 0, -7.6, 5.6, -6.6, 5.4, 1.2, 3.4, 5.0, 0, 8.2, -3.4, 5.0, -5.4, 1.2], EDGE); p.poly([-5.1, -6.2, 0, -7.1, 5.1, -6.2, 4.9, 1.1, 3.0, 4.7, 0, 7.6, -3.0, 4.7, -4.9, 1.1], m[0]); p.poly([-5.1, -6.2, 0, -7.1, 0, -6.0, -4.0, -5.3, -3.8, 0.8, -4.9, 1.1], m[1])
	p.poly([-4.0, -5.3, 0, -6.0, 4.0, -5.3, 3.8, 0.8, 2.4, 3.9, 0, 6.2, -2.4, 3.9, -3.8, 0.8], c.lightened(0.06)); p.poly([0, -6.0, 4.0, -5.3, 3.8, 0.8, 2.4, 3.9, 0, 6.2], c.darkened(0.16))
	match t:
		1: for y: float in [-3.4, 0.0]: p.line(-3.8, y, 3.8, y, m[0], 0.8)
		2: p.dot(0, -0.6, 2.3, m[2]); p.dot(-0.2, -0.8, 1.7, m[1])
		3, 4: p.poly([-0.9, -5.8, 0.9, -5.8, 0.9, 5.3, 0, 6.1, -0.9, 5.3], m[3] if t == 3 else FEATHER); p.poly([-3.9, -2.7, 3.9, -2.7, 3.9, -0.9, -3.9, -0.9], m[3] if t == 3 else FEATHER)
		5: p.poly([0, -4.6, 2.4, -0.6, 0, 3.6, -2.4, -0.6], GOLD); p.poly([0, -3.0, 1.4, -0.6, 0, 1.9, -1.4, -0.6], m[3])
		6: p.poly([-3.6, -5.2, -1.6, -5.6, 3.4, 1.6, 2.2, 4.0], m[3]); p.dot(0, -0.9, 1.5, m[2])
		7: p.dot(0, -0.6, 2.4, GOLD); p.dot(0, -0.6, 1.7, Color("fdf6e8"))
		8: glow(p, 0, -0.4, 6.0, m[3], 0.35); p.draw_polyline(Limb.pts([-2.8, -3.8, 0, -0.6, 2.8, -3.8]), m[3], 1.0); p.draw_polyline(Limb.pts([-2.4, 0.2, 0, 3.4, 2.4, 0.2]), m[3], 1.0)


# ---- the head. Its middle is 0, 0, it is ten wide, and the face stays free

static func hood(p: Person.Part, t: int) -> Color: return p.c if t not in [1, 6, 7, 8] else metal(t, true)[0].darkened(0.1 if t != 8 else 0.45) as Color
static func head(p: Person.Part, t: int, behind: bool) -> void:
	var r := p.role(); var m := metal(t, true); var hat := r == 1; var up := -2.6 if hat else 0.0
	if behind:
		match t:
			4: var x := -1.6 if hat else 0.0; shape(p, [1.6 + x, -5.4 + up, 0.6 + x, -9.4 + up, -3.4 + x, -10.4 + up * 0.4, -7.4 + x, -8.0 + up * 0.4, -8.7 + x, -2.6, -7.6 + x, 1.6, -6.0 + x, -3.0, -3.6 + x, -5.2], m[3], 0.5); p.poly([-1.0 + x, -9.2 + up, -3.4 + x, -10.2 + up * 0.4, -7.2 + x, -7.8 + up * 0.4, -8.3 + x, -2.8, -6.2 + x, -6.2], m[3].lightened(0.35))
			5: for s: float in [-1.0, 1.0]: shape(p, flip([4.4, 0.2 + up, 7.6, -1.8 + up, 9.0, -4.2 + up, 8.6, -5.6 + up, 10.0, -7.4 + up, 9.0, -8.2 + up, 9.6, -10.8 + up * 0.4, 6.4, -8.4 + up * 0.6, 4.2, -4.6 + up], s), FEATHER, 0.5); p.line(s * 5.4, -2.0 + up, s * 8.2, -5.4 + up, Color("a9b8e6"), 0.6); p.line(s * 5.2, -3.8 + up, s * 8.4, -8.2 + up * 0.7, Color("a9b8e6"), 0.6)
			6:
				for q: Array in [[2.0, -4.6, 4.6, -10.4, 8.0, -10.0], [4.0, -3.4, 8.4, -7.6, 10.2, -4.4], [4.8, -1.4, 9.0, -3.2, 10.0, 0.8]]:
					for s: float in [-1.0, 1.0]: var v := Limb.pts([q[0] * s, q[1] + up * 0.8, q[2] * s, q[3] + up * 0.5, q[4] * s, q[5] + up * 0.5]); p.draw_polyline(v, EDGE, 2.2); p.draw_polyline(v, m[1], 1.1)
			7: if not hat: shape(p, [-4.9, -3.0, -5.6, -9.0, -3.0, -6.8, 0.2, -10.4, 3.2, -6.8, 5.9, -9.0, 5.1, -3.0], GOLD, 0.5); p.poly([-4.9, -3.0, -5.6, -9.0, -3.0, -6.8, -1.6, -5.0], GOLD.lightened(0.35)); p.dot(0.2, -7.4, 0.9, Color("d8434a"))
			8:
				glow(p, 0, -2.0, 11.0, m[3], 0.30); for s: float in [-1.0, 1.0]: shape(p, flip([3.6, -5.0 + up, 6.8, -5.6 + up, 8.6, -8.0 + up * 0.6, 8.0, -11.4 + up * 0.4, 10.4, -8.0 + up * 0.6, 9.8, -4.0 + up, 7.2, -1.8 + up, 4.4, -1.4 + up], s), Color("453d52"), 0.5); p.draw_polyline(Limb.pts([s * 5.0, -3.6 + up, s * 7.8, -4.6 + up, s * 9.4, -8.0 + up * 0.6]), Color("8b84aa"), 0.8)
		return
	match r:
		1: _hat(p, t, m)
		2: _helm(p, t, m)
		_: _cowl(p, t, m)
	if t == 7: for s: float in [-1.0, 1.0]: shape(p, flip([3.0, 4.6, 5.2, 3.4, 5.9, 0.6, 7.6, 2.4, 6.8, 5.0, 4.4, 6.2], s), Color("f6ecd2"), 0.4)


## A knight: a helm that is open in front.
static func _helm(p: Person.Part, t: int, m: Array) -> void:
	var e := Vector2(5.45, 5.75); p.ring_(Vector2(5.9, 6.2), Vector2(4.6, 3.0), 0.44, 1.06, EDGE, -0.2); p.ring_(e, Vector2(4.7, 3.0), 0.44, 1.06, m[0], -0.5); p.ring_(e, Vector2(3.6, 4.0), 0.50, 0.74, m[1]); p.ring_(e, Vector2(4.6, 4.2), 0.88, 1.06, m[2])
	var long := 2.6 if t in [2, 6] else 3.6; for x: float in [-1.0, 1.0]: p.poly([x * 5.9, -0.8, x * 5.5, long, x * 3.7, long + 1.0, x * 4.3, -0.8], EDGE); p.poly([x * 5.5, -0.9, x * 5.2, long - 0.3, x * 3.9, long + 0.4, x * 4.5, -0.9], (m[2] if t != 2 else m[3]) if x > 0.0 else (m[0] if t != 2 else m[3]))
	p.ring_(Vector2(5.5, 3.9), Vector2(4.75, 2.8), 0.46, 1.04, m[2] if t < 4 or t == 6 else GOLD if t in [5, 7] else m[3] if t == 4 else m[2], -0.5, -0.5)
	match t:
		1: for x: float in [-3.2, -1.2, 0.8, 2.8]: p.line(x - 0.4, -3.7, x + 0.4, -3.7, m[3], 0.5)
		2: p.poly([-0.3, -4.0, 1.3, -4.0, 1.1, 0.9, 0.5, 1.4, -0.1, 0.9], m[0]); p.line(0.5, -5.8, 0.5, 0.8, m[1], 0.5)
		3: shape(p, [-4.0, -4.6, -3.6, -7.4, -0.4, -9.0, 2.6, -7.6, 3.6, -4.6, 1.8, -5.4, -1.8, -5.5], m[3], 0.5); p.poly([-3.8, -5.0, -3.5, -7.2, -0.4, -8.8, 0.4, -7.6, -2.4, -6.4], m[3].lightened(0.35))
		4: p.poly([0.5, -6.2, 1.7, -4.4, 0.5, -2.2, -0.7, -4.4], m[2]); p.poly([0.5, -5.4, 1.2, -4.4, 0.5, -3.1, -0.2, -4.4], Color("9fd0ff"))
		5: _stone(p, 0.5, -3.7, 1.5, m[3])
		6: _eyes(p, m[3], 0.0)
		8: _skull(p, m[3], 0.0)
## A mage: a pointed hat, whose brim is of the metal.
static func _hat(p: Person.Part, t: int, m: Array) -> void:
	var c := hood(p, t); if t == 8: c = Color("3a3448")
	var tip := 0.0 if t < 5 else -0.4; p.oval(0.2, -2.5, 9.4, 2.4, EDGE); shape(p, [-4.7, -3.0, -3.0, -8.0, -1.4, -12.6 + tip, 0.6, -12.7 + tip, 3.2, -8.0, 5.1, -3.0], c, 0.4); p.poly([-4.7, -3.0, -3.0, -8.0, -1.4, -12.4 + tip, -1.0, -8.0, -1.6, -3.0], c.lightened(0.2)); p.oval(0.2, -2.7, 9.0, 1.9, m[2]); p.oval(0.1, -3.0, 8.8, 1.55, m[0] if t != 8 else m[1]); p.poly([-8.2, -3.4, -4.6, -4.3, -4.0, -3.4, -7.0, -2.6], m[1])
	p.poly([-4.9, -3.0, 5.2, -3.0, 4.4, -5.2, -4.2, -5.2], {1: m[2], 2: m[2], 3: m[3], 4: m[3], 5: GOLD, 6: m[2], 7: m[2], 8: m[1]}[t])
	match t:
		1: for x: float in [-2.8, -0.8, 1.2, 3.2]: p.line(x - 0.4, -4.1, x + 0.4, -4.1, m[3], 0.5)
		2: for x: float in [-3.0, 0.4, 3.6]: p.dot(x, -4.1, 0.6, m[1])
		3: shape(p, [-3.6, -4.6, -6.4, -7.8, -9.4, -9.6, -7.0, -10.4, -4.2, -8.8, -2.4, -5.4], m[3], 0.5); p.line(-3.4, -5.4, -8.2, -9.8, m[3].lightened(0.4), 0.6); p.box(0.0, -5.1, 1.9, 2.0, m[1])
		4: _stone(p, 0.6, -4.2, 1.4, Color("9fd0ff"))
		5: _stone(p, 0.6, -4.3, 1.7, m[3])
		6: _eyes(p, m[3], -0.6)
		7: shape(p, [-4.6, -3.6, -5.6, -8.0, -2.9, -6.2, 0.3, -9.0, 3.3, -6.2, 6.0, -8.0, 5.0, -3.6], GOLD, 0.4); p.poly([-4.6, -3.6, -5.6, -8.0, -2.9, -6.2, -2.2, -3.6], GOLD.lightened(0.35)); p.dot(0.3, -5.6, 0.9, Color("d8434a"))
		8: _skull(p, m[3], -0.7)
## A ranger: a hood, with a plate over the forehead.
static func _cowl(p: Person.Part, t: int, m: Array) -> void:
	var c := hood(p, t); p.ring_(Vector2(6.5, 6.6), Vector2(4.75, 4.6), 0.36, 1.14, c, 0.5); p.ring_(Vector2(6.5, 6.6), Vector2(5.5, 5.4), 0.42, 0.70, c.lightened(0.17)); p.ring_(Vector2(5.35, 5.2), Vector2(4.7, 4.55), 0.38, 1.12, m[3] if t in [1, 4] else m[0] if t < 6 else m[1], 0.5, 0.45)
	if t == 1: for i in 5: var q := Vector2.from_angle((0.56 + i * 0.095) * TAU) * 5.9; p.dot(q.x, q.y, 0.42, m[3])
	if t == 1: return
	p.ring_(Vector2(6.0, 6.2), Vector2(4.9, 2.6), 0.54, 0.96, EDGE, -0.4); p.ring_(Vector2(5.6, 5.8), Vector2(4.9, 2.9), 0.55, 0.95, m[0], -0.4); p.ring_(Vector2(5.6, 5.8), Vector2(4.4, 4.2), 0.55, 0.74, m[1])
	match t:
		2: p.poly([-0.2, -5.8, 1.2, -5.8, 1.2, -2.4, 0.5, -1.2, -0.2, -2.4], m[2]); for x: float in [-3.4, 4.0]: p.dot(x, -3.4, 0.5, m[2])
		3: shape(p, [-3.6, -4.4, -6.0, -8.0, -9.2, -9.8, -6.6, -10.8, -3.8, -8.8, -2.0, -5.6], m[3], 0.5); p.line(-3.2, -5.6, -8.0, -9.9, m[3].lightened(0.4), 0.6); p.line(0.5, -5.8, 0.5, -3.0, m[3], 1.2)
		4: p.ring_(Vector2(5.4, 3.9), Vector2(4.9, 3.0), 0.54, 0.96, m[3], -0.4, -0.4); _stone(p, 0.5, -4.2, 1.3, Color("9fd0ff"))
		5: p.ring_(Vector2(5.4, 3.9), Vector2(4.9, 3.0), 0.54, 0.96, GOLD, -0.4, -0.4); _stone(p, 0.5, -4.0, 1.5, m[3])
		6: _eyes(p, m[3], 0.0)
		7: p.ring_(Vector2(5.4, 4.3), Vector2(4.9, 3.0), 0.54, 0.96, GOLD, -0.4, -0.4)
		8: _skull(p, m[3], 0.0)
static func _stone(p: Person.Part, x: float, y: float, r: float, c: Color) -> void: p.poly([x, y - r * 1.35, x + r, y, x, y + r * 1.35, x - r, y], EDGE); p.poly([x, y - r, x + r * 0.72, y, x, y + r, x - r * 0.72, y], c); p.poly([x, y - r, x, y, x - r * 0.72, y], c.lightened(0.45))
static func _eyes(p: Person.Part, c: Color, y: float) -> void:
	for q: Array in [[-1.2, -3.7, 0.95], [2.2, -3.7, 0.95], [-3.2, -3.1, 0.65], [4.1, -3.1, 0.65], [0.5, -4.9, 0.6]]: p.dot(q[0], q[1] + y, q[2] + 0.35, EDGE); p.dot(q[0], q[1] + y, q[2], c)
static func _skull(p: Person.Part, c: Color, y: float) -> void:
	for x: float in [-1.6, 2.6]: p.oval(x, -4.1 + y, 1.45, 1.15, EDGE); p.dot(x, -4.1 + y, 0.75, c)
	p.poly([0.5, -3.7 + y, 1.0, -2.8 + y, 0.0, -2.8 + y], EDGE)


# ---- weapons lie across the hand, which is at 0, 7.5: with the arm forward they stand upright

static func sword(p: Person.Part, t: int) -> void:
	var k := 0.285 + 0.009 * t; if t > 5: glow(p, 11.0, 7.5, 7.0, metal(t)[3 if t != 7 else 1], 0.22)
	var q := pen(p, 2.2 + 14.0 * k, 7.5, k * 1.12, k, t, PI / 2.0); q.at = q.at * Transform2D(-PI / 4.0, Vector2.ZERO); GearIcon._sword(q, t); q.done()
static func bow(p: Person.Part, t: int, pull := 0.0, at := Transform2D.IDENTITY) -> void: var q := pen(p, 0, 0, 1, 1, t); q.at = at; q.big = 10.0; q.turn(); GearIcon._bow(q, t, pull); q.done()
static func staff(p: Person.Part, t: int, pull := 0.0, at := Transform2D.IDENTITY) -> void: var q := pen(p, 0, 0, 1, 1, t); q.at = at; q.big = 10.0; q.turn(); GearIcon._staff(q, t, -14.6, pull); q.done()


## The weapon when both hands are needed for something else: a sword at the belt, a bow or a staff on the back.
static func slung(p: Person.Part) -> void:
	var t := tier(p.look, "weapon"); if t == 0: return
	match p.role():
		1: staff(p, t, 0.0, Transform2D(-PI / 2.0 - 0.17, Vector2.ONE * 0.92, 0.0, Vector2(-7.4, -13.4)) * Transform2D(0.0, Vector2(0, -7.5)))
		0: bow(p, t, 0.0, Transform2D(PI * 0.5 + 0.20, Vector2.ONE * 0.92, 0.0, Vector2(-7.0, -11.5)) * Transform2D(0.0, Vector2(0, -5.0)))
static func belt(p: Person.Part) -> void: var k := 0.24; var t := tier(p.look, "weapon"); var q := pen(p, -5.6, -7.4, k * 1.12, k, t, -PI * 0.5 - 0.62); q.at = q.at * Transform2D(-PI / 4.0, Vector2.ZERO); GearIcon._sword(q, t); q.done()
