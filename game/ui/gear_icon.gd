class_name GearIcon extends Control
## The pictures of all equipment and materials. Every place has its own shape and every tier its own metal, colors and details. Drawn in a box 64 wide and 64 high, with the middle at 0.
## GearIcon.new("weapon3") is one in its frame, GearIcon.new("iron", 32) a material without one. GearIcon.paint() draws any of them on something else.

const INK := Color("10131f")
const FIT := {helmet = 0.86, armor = 0.86, boots = 0.86}
const DIM := Color("2a3554")
const EDGE_AT: Array[int] = [4, 8]
const EDGES: Array[Color] = [Color("dbe8ff"), Color("ffc94a")]
## For each tier: metal, its light and dark side, and the color of its details. Tiers 6 to 8 have two: one for each boss.
const METALS := {
	1: ["a87146", "d3a06a", "6e4527", "e2c78e"], 2: ["8a94a8", "bdc7d8", "586176", "9a6a42"], 3: ["b4c2d6", "f0f5fc", "7384a0", "56ad66"], 4: ["dbe5f3", "ffffff", "93a7c8", "3b82dc"], 5: ["a3b9f7", "eef3ff", "6673cc", "a05cf0"],
	6: ["645b6b", "a095a8", "3b3442", "dd3d48"], 7: ["2fa39d", "8fe8d8", "1b6470", "f3d58c"], 8: ["37334a", "6d6788", "1d1a29", "ff7430"],
	16: ["633f85", "a274cc", "3b2453", "f0526f"], 17: ["7f8d78", "b6c4a8", "505c4d", "efc65c"], 18: ["e8dec3", "fffaea", "a69877", "4fe0a4"]}

static var role := 2                     # whose weapons are shown: 0 a bow, 1 a staff, 2 a sword
var id := ""
var dim := false
var framed := true


func _init(what: String, z := 56.0, dark := false) -> void: id = what; dim = dark; framed = Armory.by_id.has(what); custom_minimum_size = Vector2(z, z); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER; size_flags_horizontal = SIZE_SHRINK_CENTER
func put(what: String, dark := false) -> void: if what != id or dark != dim: id = what; dim = dark; framed = Armory.by_id.has(what); queue_redraw()
func _draw() -> void:
	var r := Rect2((size - custom_minimum_size) / 2.0, custom_minimum_size)
	if framed: tile(self, r, id, dim)
	else: paint(self, id, r.get_center(), r.size.x, dim)


static func make(what: String, z := 56.0) -> Control: return GearIcon.new(what, z)
## An item in the frame of its tier. Without an id it is an empty place.
static func tile(on: CanvasItem, r: Rect2, id_: String, dark := false, thick := 2, plus := 0) -> void:
	var c := Pal.LINE if id_ == "" else Armory.tier_color(Armory.by_id[id_].tier); if dark: c = c.lerp(Pal.LINE, 0.62)
	var s := Kit.flat(Color("0d1427") if id_ == "" else Color("121a31").lerp(c, 0.05 if dark else 0.17), 7, c); s.set_border_width_all(1 if id_ == "" else thick); on.draw_style_box(s, r); if id_ == "": return
	if not dark: on.draw_texture_rect(Pal.glow_tex(), r.grow(-3.0), false, Color(c, 0.55))
	paint(on, id_, r.get_center(), minf(r.size.x, r.size.y) - 8.0, dark, plus)


## The shape of an empty place, so that one sees what belongs there.
static func ghost(on: CanvasItem, slot: String, m: Vector2, z: float) -> void: var p := Pen.new(on, m, z / 64.0, true); p.hush = 0.55; _item(p, slot, "raid", 2)
## An item improved to +4 has a bright steel edge, from +8 on a gold one: the same shape in one color, a little to each side, under the picture.
static func paint(on: CanvasItem, id_: String, m: Vector2, z: float, dark := false, plus := 0) -> void:
	var p: Pen
	if plus >= EDGE_AT[0] and not dark and Armory.by_id.has(id_):
		var x: Dictionary = Armory.by_id[id_]; var gold := plus >= EDGE_AT[1]; var w := maxf(1.2, z * (0.034 if gold else 0.026))
		if gold: on.draw_texture_rect(Pal.glow_tex(), Rect2(m - Vector2.ONE * z * 0.62, Vector2.ONE * z * 1.24), false, Color(1.0, 0.78, 0.32, 0.55))
		for i in 8: p = Pen.new(on, m + Vector2.from_angle(i * TAU / 8) * w, z / 64.0, false); p.edge = EDGES[int(gold)]; _item(p, x.slot, x.kind, x.tier)
	p = Pen.new(on, m, z / 64.0, dark)
	if Armory.by_id.has(id_): var x: Dictionary = Armory.by_id[id_]; _item(p, x.slot, x.kind, x.tier)
	else: _material(p, id_)
	p.done()


class Pen:
	var big := 1.0        # smooth edges are one unit wide: with small units, lines and dots are drawn this much larger in a picture this much smaller
	var part := ""        # of an armor on a figure: only its "right" shoulder, or no shoulders at all ("body")
	var on: CanvasItem; var at: Transform2D; var dark := false; var hush := 0.0; var a := Color.WHITE; var b := Color.WHITE; var d := Color.BLACK; var x := Color.WHITE
	func _init(c: CanvasItem, m: Vector2, k: float, dim_: bool) -> void: on = c; at = Transform2D(0.0, Vector2(k, k), 0.0, m); dark = dim_; turn()
	func metal(n: int) -> void: var q: Array = METALS[n]; a = Color(str(q[0])); b = Color(str(q[1])); d = Color(str(q[2])); x = Color(str(q[3]))
	func turn(r := 0.0, mx := 0.0, my := 0.0, flip := false, z := 1.0) -> void: on.draw_set_transform_matrix(at * Transform2D(r, Vector2(-z if flip else z, z), 0.0, Vector2(mx, my)))
	func done() -> void: on.draw_set_transform(Vector2.ZERO)
	var edge := Color.TRANSPARENT        # everything in this one color
	func c(col: Color) -> Color: return Color(edge, col.a) if edge.a > 0.0 else Color(col.lerp(DIM, 0.74), col.a * (1.0 - hush)) if dark else col
	static func pts(p: Array) -> PackedVector2Array:
		var v := PackedVector2Array(); for i in range(0, p.size(), 2): v.append(Vector2(p[i], p[i + 1]))
		return v
	## The right half from top to foot becomes the whole.
	static func sym(p: Array) -> Array:
		var out := p.duplicate(); for i in range(p.size() - 2, -1, -2): if absf(p[i]) > 0.01: out.append(-float(p[i])); out.append(p[i + 1])
		return out
	func fill(p: Array, col: Color) -> void: on.draw_colored_polygon(pts(p), c(col))
	func shape(p: Array, col: Color, w := 2.4) -> void: var v := pts(p); on.draw_colored_polygon(v, c(col)); v.append(v[0]); v.append(v[1]); path(v, INK, w)
	func line(p: Array, col: Color, w := 2.0) -> void: path(pts(p), col, w)
	func dot(px: float, py: float, r: float, col: Color, edge := 0.0) -> void:
		if big != 1.0: _enlarge()
		if edge > 0.0: on.draw_circle(Vector2(px, py) * big, (r + edge) * big, c(INK), true, -1, true)
		on.draw_circle(Vector2(px, py) * big, r * big, c(col), true, -1, true); if big != 1.0: turn()
	func arc(px: float, py: float, r: float, from: float, to: float, col: Color, w := 2.0) -> void: on.draw_arc(Vector2(px, py), r, from, to, 40, c(col), w, true)
	func gem(px: float, py: float, r: float, col: Color, sides := 6, spin := 0.0) -> void:
		var v := []; var i_ := []; for i in sides: var q := Vector2.from_angle(spin - PI / 2 + i * TAU / sides); v.append_array([px + q.x * r, py + q.y * r]); i_.append_array([px + q.x * r * 0.52, py + q.y * r * 0.52])
		shape(v, col, 2.0); fill(i_, col.lightened(0.32)); fill([px - r * 0.42, py - r * 0.42, px - r * 0.02, py - r * 0.52, px - r * 0.22, py - r * 0.06], Color(1, 1, 1, 0.85))
	func path(v: PackedVector2Array, col: Color, w: float) -> void:
		if big != 1.0: v = Transform2D(0.0, Vector2.ONE * big, 0.0, Vector2.ZERO) * v; _enlarge()
		on.draw_polyline(v, c(col), w * big, true); if big != 1.0: turn()
	func _enlarge() -> void: on.draw_set_transform_matrix(at * Transform2D(0.0, Vector2.ONE / big, 0.0, Vector2.ZERO))
	func glow(px: float, py: float, r: float, col: Color, much: float) -> void: if not dark and edge.a == 0.0: on.draw_texture_rect(Pal.glow_tex(), Rect2(px - r, py - r, r * 2.0, r * 2.0), false, Color(col, much))
	func glint(px: float, py: float, r: float) -> void:
		if dark or edge.a > 0.0: return
		var v := []; for i in 8: var q := Vector2.from_angle(i * PI / 4 - PI / 2) * (r if i % 2 == 0 else r * 0.2); v.append_array([px + q.x, py + q.y])
		fill(v, Color("fffdf0"))


static func _item(p: Pen, slot: String, kind: String, t: int) -> void:
	p.metal(t if t < 6 or slot in ["weapon", "armor", "ring"] else t + 10); if t >= 5 and slot in FIT: p.at = p.at * Transform2D(0.0, Vector2.ONE * float(FIT[slot]), 0.0, Vector2(0, 1.5))        # wings, horns and spikes stay inside the frame
	match slot:
		"weapon": match role:
			0: p.big = 2.9 if t < 8 else 2.6; p.at = p.at * Transform2D(-PI / 4.0, Vector2.ONE * p.big, 0.0, Vector2.ZERO) * Transform2D(0.0, Vector2(0, -6.6)); p.turn(); _bow(p, t)
			1: p.big = 2.6 if t != 7 else 2.35; p.at = p.at * Transform2D(-PI / 4.0, Vector2.ONE * p.big, 0.0, Vector2.ZERO) * Transform2D(0.0, Vector2(-8.6, -7.5)); p.turn(); _staff(p, t)
			_: _sword(p, t)
		"helmet": _helmet(p, t)
		"armor": _armor(p, t)
		"boots":
			p.turn(0.0, -8, -4, false, 0.92); var a := p.a; var b := p.b; p.a = a.darkened(0.25); p.b = b.darkened(0.25); _boot(p, t); p.a = a; p.b = b
			p.turn(0.0, 6, 3, false, 1.0); _boot(p, t)
		"ring": _ring(p, t, kind)
		"amulet": _amulet(p, t, kind)
	p.turn()


# ---- weapons: from the grip at the lower left to the tip at the upper right

static func _sword(p: Pen, t: int) -> void:
	p.turn(PI / 4, 0, 0); var grip := Color("7a4a2b") if t < 6 else Color("4a2430") if t == 6 else Color("1d4d5c") if t == 7 else Color("5a2018"); var g := 14.0
	match t:
		1: g = 8.0; p.shape([-4, 8, -4.4, -12, 0, -26, 4.6, -14, 4, 8], Color("a9b2c0")); p.fill([0.6, 6, 0.6, -20, 3.2, -13, 2.8, 6], Color("d9e0ea"))
		2: p.shape([-4.6, 14, -4.6, -26, 0, -33, 4.6, -26, 4.6, 14], p.a); p.fill([0.4, 13, 0.4, -30, 3.2, -25, 3.2, 13], p.b)
		3: p.shape([-5.4, 14, -4.6, -30, 0, -38, 4.6, -30, 5.4, 14], p.a); p.fill([0, 13, 0, -35, 3.4, -29, 4, 13], p.b); p.line([0, 12, 0, -24], p.d, 2.0)
		4: p.shape([-3.6, 14, -6.6, -14, -5.6, -26, 0, -39, 5.6, -26, 6.6, -14, 3.6, 14], p.a); p.fill([0, 13, 0, -36, 4.2, -25, 5, -14, 2.4, 13], p.b); p.line([0, 12, 0, -28], p.x, 1.8)
		5: p.shape([-6.4, 14, -4.6, 2, -7, -22, 0, -40, 7, -22, 4.6, 2, 6.4, 14], p.a); p.fill([0, 13, 0, -37, 5.2, -22, 3, 2, 4.6, 13], p.b); p.line([0, 10, 0, -16], p.x, 2.6); p.gem(0, -20, 3.6, p.x, 4)
		6: p.shape([-5, 14, -5, -30, -1, -38, 11, -30, 8, -23, 12, -18, 8, -11, 11, -5, 6, 14], p.a); p.fill([-3.6, 12, -3.6, -29, -0.6, -35, 1, -30, 0.4, 12], p.d); p.line([9.2, -30, 6.8, -23, 10, -18, 6.6, -11, 9, -5, 4.8, 12], p.b, 2.0); for y: float in [-24.0, -12.0, 0.0]: p.dot(-0.6, y, 1.5, p.x)
		7:
			var l := []; var r := []; for i in 11: var y := 14.0 - i * 4.6; var o := sin(i * 1.25) * 3.0; var w := 5.4 - i * 0.24; l.append_array([-w + o, y]); r.append([w + o, y])
			var m := [0.0]; var v := l.duplicate(); v.append_array([1, -39]); for i in range(10, -1, -1): v.append_array(r[i])
			p.shape(v, p.a); var h := []; for i in 11: h.append_array([sin(i * 1.25) * 3.0 + m[0], 13.0 - i * 4.6])
			p.line(h, p.b, 2.8); p.line(h.slice(0, 14), p.x, 1.2)
		8:
			p.shape([-6, 14, -10, 6, -6, 4, -9, -6, -5.4, -8, -7, -26, 0, -41, 7, -26, 5.4, -8, 9, -6, 6, 4, 10, 6, 6, 14], p.a); p.fill([0, 13, 0, -38, 5.2, -26, 3.8, -8, 4.2, 13], p.b)
			p.line([0, 12, -2, 4, 2, -5, -1.6, -14, 1.6, -22, 0, -32], p.x, 2.8); p.line([0, 12, -2, 4, 2, -5, -1.6, -14, 1.6, -22, 0, -32], Color("ffe08a"), 1.0)
	p.shape([-2.8, g + 2, 2.8, g + 2, 2.8, g + 15, -2.8, g + 15], grip); for i in 3: p.line([-2.4, g + 6.4 + i * 3.4, 2.4, g + 5 + i * 3.4], grip.lightened(0.3), 1.2)
	match t:        # the guard
		1: p.shape([-5, g - 1, 5, g - 1, 5, g + 2.4, -5, g + 2.4], p.d)
		2: p.shape([-11, g - 1.4, 11, g - 1.4, 11, g + 3, -11, g + 3], p.d)
		3: p.shape([-13, g - 2, 13, g - 2, 14, g + 3, -14, g + 3], Color("d9aa4a")); p.gem(0, g + 0.6, 3.6, p.x, 4)
		4: p.shape(Pen.sym([0, g - 3, 8, g - 2, 15, g + 4, 13, g + 7, 7, g + 3, 0, g + 4]), Color("e3b552")); p.gem(0, g, 4.6, p.x)
		5: p.shape(Pen.sym([0, g - 3, 7, g - 4, 16, g - 9, 14, g - 1, 9, g + 4, 0, g + 4]), Color("f0cf7a")); p.gem(0, g, 5.0, p.x)
		6: p.shape(Pen.sym([0, g - 3, 8, g - 3, 15, g - 8, 13, g + 3, 0, g + 4]), p.d); p.dot(0, g + 0.4, 3.2, p.x, 1.2)
		7: p.shape(Pen.sym([0, g - 3, 6, g - 4, 9, g - 10, 12, g - 4, 17, g - 5, 13, g + 4, 0, g + 5]), p.d); p.dot(0, g + 0.4, 4.2, Color("fdf6e8"), 1.4); p.dot(-1.3, g - 1, 1.3, Color.WHITE)
		8: p.shape(Pen.sym([0, g - 4, 7, g - 3, 13, g - 7, 17, g - 15, 18, g - 3, 11, g + 5, 0, g + 5]), p.d); p.gem(0, g, 5.2, p.x, 6)
	p.dot(0, g + 17.6, 3.6, p.x if t >= 4 else Color("d9aa4a") if t == 3 else p.d, 1.4)
	if t == 4 or t == 5: p.turn(); p.glint(20, -22, 5.6)


# Bows and staves are drawn as they lie in the hand of a figure, which is at 0, 7.5. pull is how far the bow is drawn, or how bright the staff is

const LIMBS: Array = [[], ["6e4527", "b97c45", 1.7], ["586176", "aab4c6", 1.8], ["7384a0", "e6edf7", 1.9], ["93a7c8", "ffffff", 2.0], ["6673cc", "dbe3ff", 2.1], ["3b3442", "857a90", 2.2], ["1b6470", "4cc9bd", 2.3], ["1d1a29", "5b5575", 2.6]]
static func _bow(p: Pen, t: int, pull := 0.0) -> void:
	var l: Array = LIMBS[t]; var half := 9.4 + 0.42 * t; var v := PackedVector2Array(); var bend := 1.0 + 0.35 * pull; var curl := 0.0 if t < 3 else 1.5
	for i in 19: var u := i / 9.0 - 1.0; v.append(Vector2(u * (half - 1.2 * pull), 7.6 + 0.9 * (1.0 - absf(u)) - (3.4 + 0.22 * t) * bend * u * u + curl * smoothstep(0.76, 1.0, absf(u))))
	var nock := Vector2(0, v[1].y - 6.2 * pull); var thorn := func(i: int, h: float, w: float) -> void: var q := v[i]; p.shape([q.x - w, q.y, q.x + w, q.y, q.x + signf(q.x) * h * 0.5, q.y + h], p.a, 0.7)
	match t:
		5: for i: int in [3, 15]: var q := v[i]; var s := signf(q.x); p.shape([q.x - s * 3.4, q.y + 0.8, q.x - s * 0.6, q.y + 3.8, q.x + s * 1.2, q.y + 3.2, q.x + s * 3.0, q.y + 4.6, q.x + s * 2.6, q.y], Color("f3f6ff"), 0.7)
		6: for i: int in [2, 5, 13, 16]: thorn.call(i, 3.6, 1.0)
		7: for i: int in [3, 15]: var q := v[i]; var s := signf(q.x); p.shape([q.x - s * 3.6, q.y + 1.0, q.x - s * 1.0, q.y + 4.2, q.x + s * 0.2, q.y + 2.4, q.x + s * 2.6, q.y + 4.0, q.x + s * 2.4, q.y], p.b, 0.7)
		8: p.glow(0, 7.6, 11.0, p.x, 0.22); for i: int in [1, 4, 14, 17]: thorn.call(i, 5.0 if i in [1, 17] else 3.4, 1.2)
	p.path(v, INK, float(l[2]) + 0.8); p.path(v, Color(str(l[0])), l[2]); p.path(Transform2D(0.0, Vector2(0, -0.25)) * v, Color(str(l[1])), float(l[2]) * 0.45); if t == 8: p.path(v.slice(2, 17), p.x, 0.5)
	if t > 2: for i: int in [5, 13]: p.line([v[i].x, v[i].y - 1.0, v[i].x, v[i].y + 1.0], p.x, 1.0)
	p.line([-1.7, 7.9, 1.7, 7.9], p.x if t > 1 else Color("4a2c1c"), 2.4); p.line([v[1].x, v[1].y, nock.x, nock.y, v[17].x, v[17].y], Color("f1ead6") if t < 6 else p.x.lightened(0.45), 0.45)
	if pull > 0.05: p.line([0, nock.y, 0, nock.y + 13.0], Color("d8b480"), 0.7); p.fill([-1.0, nock.y + 12.4, 1.0, nock.y + 12.4, 0, nock.y + 15.4], p.b); p.fill([-0.9, nock.y, 0.9, nock.y, 0.7, nock.y + 2.4, -0.7, nock.y + 2.4], Color("e8e2d2"))


## The head of each staff, one half of it: along the staff, and away from it.
const HEADS: Array = [[], [11.0, 1.2, 14.6, 3.4, 16.6, 3.0, 14.8, 2.0, 13.4, 0.2], [10.6, 1.4, 13.0, 3.6, 16.4, 3.8, 18.8, 2.0, 17.8, 1.6, 15.8, 2.6, 13.6, 2.4, 12.6, 0.0], [10.6, 1.4, 13.4, 3.8, 19.4, 3.2, 14.8, 2.2, 13.2, 0.0], [10.6, 1.6, 12.4, 4.6, 16.0, 6.0, 20.0, 4.6, 16.4, 4.0, 14.4, 2.4, 13.4, 0.0],
	[10.6, 1.4, 12.8, 4.6, 14.0, 8.4, 16.0, 6.4, 18.4, 7.4, 18.2, 4.8, 20.4, 4.0, 16.8, 2.4, 13.4, 0.0], [10.2, 1.2, 10.8, 5.4, 13.0, 3.6, 14.2, 7.2, 15.6, 4.0, 20.4, 5.0, 16.4, 2.6, 13.4, 0.0], [10.2, 1.2, 12.6, 5.0, 16.4, 5.2, 21.0, 6.4, 17.6, 3.4, 14.4, 2.6, 13.4, 0.0], [10.0, 1.2, 9.8, 5.8, 12.6, 4.2, 14.8, 7.8, 18.6, 6.6, 22.0, 2.6, 17.6, 4.2, 14.8, 2.4, 13.2, 0.0]]
static func _staff(p: Pen, t: int, butt := -5.0, pull := 0.0) -> void:
	var gem: Color = {1: Color("e8a04a"), 2: Color("d8894a"), 7: Color("fdf6e8")}.get(t, p.x); var x := 16.0; var wood := Color("4a2c1c") if t < 5 else p.d; var lit := Color("9a6b40") if t < 5 else p.a
	if t > 5: p.glow(x, 7.5, 7.5, gem, 0.32)
	if pull > 0.02: for q: Array in [[9.0, 0.10], [6.0, 0.18], [4.2, 0.30]]: p.dot(x, 7.5, q[0] * (0.5 + 0.5 * pull), Color(gem, q[1] * pull))
	p.line([butt, 7.5, 13.0, 7.5], INK, 2.5); p.line([butt + 0.2, 7.5, 13.0, 7.5], wood, 1.7); p.line([butt + 0.4, 7.2, 13.0, 7.2], lit, 0.7); if t > 1: p.line([butt, 7.5, butt + 2.4, 7.5], p.a, 2.2); p.line([8.6, 7.5, 9.8, 7.5], p.b if t < 5 else p.x, 2.4)
	for s: float in [-1.0, 1.0]:
		var v := []; for i in range(0, HEADS[t].size(), 2): v.append_array([HEADS[t][i], 7.5 + s * float(HEADS[t][i + 1])])
		p.shape(v, (wood.lightened(0.2) if t == 1 else Color("f3f6ff") if t == 5 else p.b if t == 4 else p.a) if s < 0.0 else (wood if t == 1 else p.d.lightened(0.45) if t == 5 else p.d if t < 6 else p.a.darkened(0.2)), 0.7)
	if t == 7: p.shape([17.0, 6.7, 22.6, 7.5, 17.0, 8.3], p.b, 0.7)
	if t == 5: p.dot(12.2, 7.5, 1.5, Color("f0cf7a"))
	var r := 1.7 + 0.13 * t; p.dot(x, 7.5, r, gem.darkened(0.2), 0.55); p.dot(x + 0.2, 7.3, r * 0.76, gem.lightened(0.12)); p.dot(x + 0.6, 6.8, r * 0.3, Color.WHITE)


# ---- helmets

static func _helmet(p: Pen, t: int) -> void:
	p.turn(0.0, 0, 3)
	match t:
		1:
			p.shape(Pen.sym([0, -23, 11, -20, 18, -10, 20, 3, 0, 5]), p.a); p.fill([-14, -10, -9, -17, 0, -20, 0, 1, -16, 0], p.b); p.shape([-20, 2, -11, 4, -10, 18, -14, 22, -19, 14], p.a); p.shape([20, 2, 11, 4, 10, 18, 14, 22, 19, 14], p.d)
			p.shape(Pen.sym([0, -2, 20, -3, 21, 4, 0, 7]), p.d); p.line([0, -20, 0, -3], p.x, 1.6); for x: float in [-14.0, -7.0, 0.0, 7.0, 14.0]: p.line([x - 1.6, 1.4, x + 1.6, 1.4], p.x, 1.6)
		2:
			p.shape(Pen.sym([0, -1, 17, -1, 16, 20, 9, 23, 0, 23]), Color("1a2033")); p.shape(Pen.sym([0, -25, 12, -21, 19, -10, 20, 1, 0, 1]), p.a); p.fill([-15, -8, -10, -17, -2, -21, -2, -2, -16, -2], p.b)
			p.shape(Pen.sym([0, -4, 21, -4, 21, 3, 0, 3]), p.d); p.shape([-3.4, 1, 3.4, 1, 3, 15, 0, 18, -3, 15], p.a); for x: float in [-15.0, -8.0, 8.0, 15.0]: p.dot(x, -0.6, 1.5, p.b); p.shape([-21, 2, -14, 2, -13, 16, -18, 13], p.x); p.shape([21, 2, 14, 2, 13, 16, 18, 13], p.x)
		3:
			p.shape(Pen.sym([0, -25, 14, -21, 19, -8, 19, 14, 10, 24, 0, 26]), p.a); p.fill([-15, -8, -11, -18, -3, -22, -3, 22, -9, 20, -15, 12], p.b); p.fill([-16, -5, 16, -5, 15, 0.5, -15, 0.5], Color("141a2b")); p.shape([-2.6, -25, 2.6, -25, 2.6, 24, -2.6, 24], p.x, 2.0)
			for x: float in [-10.0, 10.0]: for y: float in [7.0, 12.0, 17.0]: p.dot(x, y, 1.6, Color("141a2b"))
		4:
			p.shape([0, -20, -4, -31, -16, -33, -25, -24, -27, -8, -20, -14, -12, -17], p.x); p.line([-3, -24, -14, -28, -22, -20], p.x.lightened(0.4), 2.0); p.shape(Pen.sym([0, -23, 13, -19, 18, -6, 16, 12, 6, 24, 0, 27]), p.a); p.fill([-14, -7, -10, -16, -2, -20, -2, 22, -12, 10], p.b)
			p.shape(Pen.sym([0, -2, 17, -8, 17, -2, 4, 6, 0, 26]), p.d, 1.8); p.fill([-15, -5, -4, 0.6, -4, 4, -14, -1], Color("101728")); p.fill([15, -5, 4, 0.6, 4, 4, 14, -1], Color("101728")); p.gem(0, -10, 4.4, p.x, 4)
		5:
			for s in 2: p.turn(0.0, 0, 3, s == 1); p.shape([14, -4, 20, -20, 30, -31, 29, -20, 27, -13, 25, -6, 20, 3], Color("f3f6ff")); p.line([18, -4, 28, -25], p.d, 1.4); p.line([20, -1, 26, -12], p.d, 1.4)
			p.turn(0.0, 0, 3); p.shape(Pen.sym([0, 0, 15, 0, 14, 20, 0, 24]), Color("161a30")); p.shape(Pen.sym([0, -26, 12, -21, 18, -9, 18, 14, 12, 23, 10, 5, 3, 2, 2, 14, 0, 16]), p.a); p.fill([-15, -8, -10, -17, -2, -22, -2, -1, -11, 3, -14, 14, -16, 8], p.b); p.shape(Pen.sym([0, -9, 18, -11, 18, -6, 0, -3]), Color("f0cf7a"), 1.8); p.gem(0, -8, 5.4, p.x)
		6:
			for s in 2: p.turn(0.0, 0, 3, s == 1); p.shape([4, -17, 7, -30, 12, -34, 10, -20], p.d); p.shape([12, -13, 20, -27, 27, -29, 18, -9], p.d); p.shape([16, -3, 27, -13, 31, -12, 21, 4], p.d)
			p.turn(0.0, 0, 3); p.shape(Pen.sym([0, -23, 13, -18, 19, -5, 17, 9, 9, 18, 0, 15]), p.a); p.fill([-14, -7, -10, -15, -2, -19, -2, -8, -13, 0], p.b); p.shape([-10, 13, -4, 14, -3, 20, -7, 28, -9, 20], Color("f1e6d2")); p.shape([10, 13, 4, 14, 3, 20, 7, 28, 9, 20], Color("f1e6d2"))
			for q: Array in [[4.6, 2, 3.6], [11.6, -1, 2.6], [3.6, -7, 2.1], [9.4, -9, 1.7]]: for s: float in [-1.0, 1.0]: p.dot(q[0] * s, q[1], q[2], p.x, 1.2); p.dot(q[0] * s - 0.8, q[1] - 0.9, q[2] * 0.32, Color.WHITE)
		7:
			p.shape(Pen.sym([0, -17, 4, -30, 8, -18, 15, -28, 17, -13, 0, -9]), p.x); p.gem(0, -18, 3.4, Color("d8434a"), 4); p.shape(Pen.sym([0, -13, 14, -13, 20, -3, 20, 14, 12, 24, 0, 24]), p.a); p.fill([-15, -3, -10, -10, -2, -10, -2, 1, -16, 3], p.b); p.fill([-15, 1, -3, 4, -3, 9, -14, 8], Color("151b22")); p.fill([15, 1, 3, 4, 3, 9, 14, 8], Color("151b22"))
			p.line([8, -10, 11, -5, 9, -1], p.d, 1.6); p.line([-13, 13, -9, 16], p.d, 1.6); for s in 2: p.turn(0.0, 0, 3, s == 1); p.shape([6, 24, 7, 15, 15, 15, 21, 8, 22, -3, 26, 9, 21, 21, 13, 26], Color("f6ecd2")); p.line([16, 19, 21, 13], Color("fffdf2"), 1.6)
		8:
			for s in 2: p.turn(0.0, 0, 3, s == 1); p.shape([10, -15, 20, -17, 25, -25, 24, -35, 32, -22, 28, -10, 17, -4], p.d); p.line([16, -11, 25, -15, 28, -24], p.b, 1.8)
			p.turn(0.0, 0, 3); p.shape(Pen.sym([0, -24, 12, -20, 18, -8, 17, 4, 11, 9, 10, 15, 0, 16]), p.a); p.fill([-14, -7, -9, -17, -1, -20, -3, -8, -12, -3], p.b); p.shape(Pen.sym([0, 15, 10, 13, 9, 25, 0, 27]), p.d); for x: float in [-6.0, -2.0, 2.0, 6.0]: p.line([x, 15, x, 25], INK, 1.4)
			for s: float in [-1.0, 1.0]: p.fill([s * 3, -1, s * 7, -6, s * 13, -4, s * 12, 3, s * 5, 5], Color("0e1a1a")); p.dot(s * 8, -0.6, 2.9, p.x); p.dot(s * 8, -0.6, 1.2, Color.WHITE)
			p.fill([0, 4, 2.6, 10, -2.6, 10], Color("0e1a1a"))


# ---- armor

const SHOULDERS := {2: [11, -23, 19, -23, 24, -14, 22, -7, 14, -9], 3: [10, -25, 19, -26, 27, -17, 27, -6, 15, -8], 4: [9, -25, 20, -27, 28, -18, 27, -7, 15, -9], 5: [9, -25, 18, -31, 31, -30, 27, -21, 29, -14, 22, -8, 14, -9], 6: [9, -24, 14, -27, 15, -36, 20, -28, 27, -33, 26, -24, 32, -20, 26, -14, 25, -6, 15, -8], 7: [9, -24, 19, -27, 25, -34, 27, -22, 33, -18, 27, -13, 26, -6, 15, -8], 8: [9, -24, 15, -28, 20, -38, 22, -28, 31, -33, 28, -22, 34, -15, 27, -13, 25, -5, 15, -8]}
static func _armor(p: Pen, t: int) -> void:
	if p.part == "right": if SHOULDERS.has(t): _shoulders(p, SHOULDERS[t])
	if p.part == "right": return
	p.turn(0.0, 0, 1); var body := Pen.sym([0, -17, 6, -22, 14, -22, 17, -12, 15, -2, 18, 22, 8, 26, 0, 26])
	if t == 5 or t == 8: p.shape(Pen.sym([0, -20, 17, -20, 25, 27, 12, 30, 0, 27]), p.x.darkened(0.42) if t == 5 else Color("7d2413"))
	p.shape(body, p.a); p.fill([-12, -19, -6, -19, -1, -14, -1, 23, -8, 23, -15, 19, -12, -2, -14, -12], p.b if t != 7 else p.a.lightened(0.12)); p.fill(Pen.sym([0, -17, 6, -22, 9, -22, 5, -14, 0, -10]), Color("151a2b"))
	match t:
		1:
			for y in 4: p.line([-3.4, -7 + y * 7, 3.4, -4 + y * 7], p.x, 1.8); p.line([3.4, -7 + y * 7, -3.4, -4 + y * 7], p.x, 1.8)
			p.line([0, -10, 0, 25], p.d, 2.0); p.shape(Pen.sym([0, 12, 17, 11, 17.6, 16, 0, 17]), p.d, 1.6); p.shape([-3.4, 11, 3.4, 11, 3.4, 18, -3.4, 18], Color("d9aa4a"), 1.6)
		2:
			p.line([0, -10, 0, 10], p.d, 2.0); p.shape(Pen.sym([0, 11, 16.6, 10, 17.4, 16, 0, 17]), p.x, 1.8); for s: float in [-1.0, 1.0]: for q: Array in [[11, -15], [11, 5], [13.4, 21], [5, 21]]: p.dot(s * q[0], q[1], 1.6, p.d)
			_shoulders(p, SHOULDERS[t])
		3:
			p.line(Pen.sym([13, -1, 6, 4, 0, 5]).slice(0, 10), p.d, 2.0); p.line([0, -10, 0, 25], p.d, 1.8); for y: float in [11.0, 17.0]: p.line([-16, y, 0, y + 3, 16, y], p.d, 2.0)
			_shoulders(p, SHOULDERS[t]); p.dot(0, -5, 3.4, p.x, 1.4)
		4:
			p.shape(Pen.sym([0, -9, 9, -11, 10, 26, 0, 29]), p.x); p.fill([-2.2, -5, 2.2, -5, 2.2, 18, -2.2, 18], p.b); p.fill([-7.4, 1, 7.4, 1, 7.4, 5.4, -7.4, 5.4], p.b); p.shape(Pen.sym([0, 15, 16.6, 14, 17.2, 18, 0, 19]), Color("d9aa4a"), 1.6); _shoulders(p, SHOULDERS[t]); p.glint(-20, -17, 4.6)
		5:
			p.line([-13, -3, -5, 3, 0, 4, 5, 3, 13, -3], Color("f0cf7a"), 2.2); p.line([-15, 14, 0, 19, 15, 14], Color("f0cf7a"), 2.2); p.gem(0, -4, 6.0, p.x); _shoulders(p, SHOULDERS[t]); p.glint(-21, -20, 5.0)
		6:
			p.shape([-14, -19, -8, -21, 16, 18, 11, 24], p.x); for y: float in [-10.0, 0.0, 10.0]: p.dot(-9 if y > -5 else -11, y + 6, 1.7, p.d)
			p.shape(Pen.sym([0, 13, 16.6, 12, 17.4, 18, 0, 19]), p.d, 1.8); p.dot(0, 15.6, 3.6, Color("d9aa4a"), 1.4); _shoulders(p, SHOULDERS[t])
		7:
			for r in 5: for i in 5: var x := (i - 2) * 7.0 + (3.5 if r % 2 == 1 else 0.0); if absf(x) < 14.0: p.arc(x, -5 + r * 6.4, 4.0, 0.15, PI - 0.15, p.d, 1.8); p.arc(x, -6 + r * 6.4, 3.0, 0.7, PI - 0.7, p.b, 1.3)
			p.line([-6, -21, 0, -10, 6, -21], p.x, 2.6); _shoulders(p, SHOULDERS[t]); p.dot(0, -8, 3.6, Color("fdf6e8"), 1.4)
		8:
			for q: Array in [[0, -6, 6.6], [0, 5, 6.0], [0, 15, 5.4]]: p.shape([-q[2], q[1] - 2, 0, q[1] - 6, q[2], q[1] - 2, 0, q[1] + 7], p.d, 1.6); p.line([-q[2], q[1] - 2, 0, q[1] + 6, q[2], q[1] - 2], p.x, 2.0)
			p.line([-13, 2, -9, 9, -13, 17], p.x, 1.8); p.line([13, 2, 9, 9, 13, 17], p.x, 1.8); _shoulders(p, SHOULDERS[t])
static func _shoulders(p: Pen, v: Array) -> void:
	if p.part == "body": return
	for s in 2:
		if s == 1 and p.part == "right": continue
		p.turn(0.0, 0, 1, s == 1); p.shape(v, p.a if s == 0 else p.a.lerp(p.b, 0.35)); p.line([14, -21, 20, -21, 23, -13], p.b, 1.8)
	p.turn(0.0, 0, 1)


# ---- boots: one of them, looking to the right

static func _boot(p: Pen, t: int) -> void:
	p.shape([-12, -24, 5, -24, 5, 4, 16, 9, 20, 15, 20, 21, -12, 21, -11, 4], p.a); p.fill([-9.4, -21, -3.6, -21, -3.6, 18, -9.4, 18, -8.6, 4], p.b); p.shape([-13, 19, 21, 19, 21, 24, -13, 24], Color("3a2a22") if t < 6 else p.d, 2.0)
	match t:
		1: p.shape([-14, -27, 7, -27, 7, -18, -14, -18], p.d); for y in 3: p.line([-1, -12 + y * 6, 5, -10 + y * 6], p.x, 1.8)
		2: p.shape([-13, -26, 6, -26, 6, -21, -13, -21], p.x); p.shape([-1, -19, 6, -19, 6, 2, -1, 0], p.b, 1.8); p.shape([9, 8, 16, 9, 20, 15, 20, 20, 9, 20], p.b, 1.8); p.dot(12.6, 15, 1.4, p.d)
		3: for y: float in [-14.0, -4.0]: p.line([-11, y, 5, y + 2], p.d, 2.0); p.line([-10, 6, 5, 6, 8, 19], p.d, 2.0); p.line([10, 8, 12, 19], p.d, 2.0); p.shape([-14, -28, 8, -29, 9, -21, -13, -20], p.b, 2.0); p.dot(-1, -24.4, 2.2, p.x)
		4: p.shape([-14, -28, 8, -30, 9, -19, -2, -16, -14, -18], p.x); p.line([-12, -21, -2, -19, 8, -22], Color("e3b552"), 1.8); p.line([-10, 6, 5, 6, 8, 19], p.d, 1.8); p.shape([4, -14, 8, -9, 6, 3, 1, -3], Color("e3b552"), 1.6)
		5: p.shape([-8, -6, -20, -20, -28, -21, -24, -14, -27, -10, -21, -6, -22, -1, -8, 4], Color("f3f6ff"), 2.0); p.line([-10, -3, -22, -16], p.d, 1.3); p.shape([-13, -28, 6, -28, 8, -20, -13, -20], Color("f0cf7a"), 1.8); p.gem(-2, -8, 4.0, p.x, 4); p.line([7, 8, 10, 19], p.d, 1.8)
		6:
			var web := Color("efe6ff", 0.9); for y: float in [-15.0, -7.0, 1.0]: p.line([-10, y, -3, y + 3, 4, y], web, 1.4)
			p.line([-3, -21, -3, 8, 12, 18], web, 1.4); p.shape([-14, -21, -16, -32, -9, -25, -4, -33, 0, -25, 7, -31, 7, -21], p.d, 2.0); p.dot(13, 14.6, 2.4, p.x, 1.0)
		7: p.shape([-15, -18, -17, -25, -12, -24, -10, -30, -5, -26, 0, -31, 3, -26, 9, -29, 9, -22, 11, -17, 6, -14, 2, -17, -3, -13, -8, -17, -12, -13], Color("b98a58")); p.shape([7, 6, 15, 7, 21, 14, 21, 20, 8, 20], p.b, 2.0); p.line([-10, 2, 5, 3], p.x, 3.0); p.dot(-3, 2.4, 2.8, p.x, 1.2)
		8:
			for y: float in [-19.0, -11.0, -3.0]: p.shape([-13, y, -2, y - 4, 7, y - 1, 7, y + 3, -2, y + 1, -13, y + 4], p.b, 1.6)
			for x: float in [12.0, 17.0, 22.0]: p.shape([x - 4, 15, x, 15, x + 4, 24, x - 3, 21], p.b, 1.5)
			p.shape([-14, -23, -13, -34, -8, -27, -2, -35, 2, -27, 8, -34, 8, -23], p.d, 2.0); p.dot(-3, 8, 2.6, p.x, 1.2)


# ---- rings and amulets

static func _band(p: Pen, r := 17.0, w := 6.6) -> void: p.arc(0, 9, r, 0, TAU, INK, w + 3.6); p.arc(0, 9, r, 0, TAU, p.a, w); p.arc(0, 9, r + w * 0.22, PI * 0.75, PI * 1.35, p.b, w * 0.34); p.arc(0, 9, r - w * 0.2, 0.05, PI * 0.55, p.d, w * 0.4)
static func _ring(p: Pen, t: int, kind: String) -> void:
	var y := -13.0; _band(p, 17.0, 5.0 + t * 0.35)
	if kind == Armory.TOWN:
		var r := 9.0 + t * 0.55
		match t:
			3, 4: for s: float in [-1.0, 1.0]: p.gem(s * 14, -5, 4.2, p.x, 4)
			5: for s: float in [-1.0, 1.0]: p.gem(s * 15, -6, 5.0, p.x); p.gem(s * 18.4, 3, 3.2, p.x, 4)
			6: for i in 9: var q := Vector2.from_angle(PI + i * PI / 8.0) * (r + 6.5); var e := Vector2.from_angle(PI + i * PI / 8.0 + PI / 2) * 3.4; p.shape([e.x, y + e.y, q.x, y + q.y, -e.x, y - e.y], p.x, 1.6)
			7: for s in 2: p.turn(0.0, 0, 0, s == 1); p.shape([8, -8, 17, -20, 25, -20, 21, -12, 24, -5, 13, -2], p.b, 2.0); p.line([12, -8, 21, -16], p.d, 1.5)
			8: for s in 2: p.turn(0.0, 0, 0, s == 1); p.shape([7, -6, 16, -11, 18, -24, 27, -30, 28, -14, 20, 0], p.d, 2.2); p.line([13, -5, 22, -12, 24, -22], p.x, 1.8)
		p.turn(); p.dot(0, y, r + 1.8, p.d, 1.6); p.dot(0, y, r, Color("f2bb42")); p.dot(0, y, r * 0.72, Color("c98a26")); p.dot(0, y + 0.6, r * 0.62, Color("eab040")); p.fill(Array(_flat(Kit.star(Vector2(0, y + 0.6), r * 0.5, 0.45))), Color("fff0b4")); return
	match t:
		1: p.dot(0, y + 2, 6.4, Color("c9503f"), 1.8); p.dot(-2, y, 1.9, Color("ffc9b8")); p.line([-6, y + 8, 6, y + 8], p.x, 2.0)
		2: p.shape([-8, y - 6, 8, y - 6, 9, y + 9, -9, y + 9], p.d); p.gem(0, y + 1, 7.4, Color("d8894a"), 4, PI / 4)
		3: p.shape([-9, y + 9, -7, y, 7, y, 9, y + 9], p.d); p.gem(0, y - 2, 10.0, p.x, 4)
		4: p.shape(Pen.sym([0, y + 9, 13, y + 5, 11, y - 1, 0, y - 2]), p.d); for s: float in [-1.0, 1.0]: p.gem(s * 13, y + 5, 4.0, Color("eaf4ff"), 4); p.gem(0, y - 2, 9.6, p.x, 8)
		5: p.shape(Pen.sym([0, y + 9, 15, y + 3, 16, y - 8, 8, y - 2, 0, y - 2]), Color("f0cf7a")); p.gem(0, y - 4, 11.0, p.x, 6); p.glint(11, y - 14, 5.0)
		6: p.shape(Pen.sym([0, y + 10, 13, y + 6, 20, y - 8, 11, y - 4, 7, y - 16, 0, y - 6]), p.d); p.gem(0, y, 8.4, p.x, 5); p.fill([-1.3, y - 5, 1.3, y - 5, 1.3, y + 5, -1.3, y + 5], INK)
		7: p.arc(0, 9, 23, PI * 1.05, PI * 1.42, INK, 7.0); p.arc(0, 9, 23, PI * 1.05, PI * 1.42, p.b, 4.0); p.shape([4, y - 13, 12, y - 16, 20, y - 9, 22, y - 1, 13, y - 2, 6, y - 5], p.a); p.dot(14, y - 9.4, 1.6, INK); p.dot(-3, y + 1, 8.4, Color("fdf6e8"), 2.0); p.dot(-5.8, y - 2, 2.6, Color.WHITE); p.arc(-3, y + 1, 6.4, 0.2, 1.7, Color("bfe6df"), 2.0)
		8: p.gem(0, y - 3, 11.6, p.x, 6); p.gem(0, y - 3, 6.0, Color("ffd36a"), 6); for s in 2: p.turn(0.0, 0, 0, s == 1); p.shape([3, y + 12, 14, y + 7, 17, y - 5, 9, y - 15, 12, y - 4, 7, y + 5], p.d, 2.0); p.line([13, y + 4, 14.6, y - 5], p.b, 1.6)
	p.turn()
static func _flat(v: PackedVector2Array) -> Array:
	var out := []; for q in v: out.append_array([q.x, q.y])
	return out


static func _amulet(p: Pen, t: int, kind: String) -> void:
	var y := 10.0; var cord := p.d if t != 1 else Color("6e4527"); var chain := []; for i in 17: var u := i / 16.0; chain.append_array([lerpf(-20, 20, u), -29 + 28 * sin(u * PI)])
	if t == 1: p.line(chain, INK, 5.0); p.line(chain, cord, 2.8)
	else: p.line(chain, INK, 5.4); p.line(chain, p.a, 3.0); for i in range(0, 34, 4): p.dot(chain[i], chain[i + 1], 2.0, p.b)
	p.dot(0, -1, 3.0, p.d, 1.4)
	if kind == Armory.TOWN:        # a compass
		var r := 11.6 + t * 0.3; y = 12.0
		if t >= 3: for i in 4 if t < 6 else 8: var q := Vector2.from_angle(i * TAU / (4.0 if t < 6 else 8.0) + (0.0 if t != 4 else PI / 4)); var e := q.orthogonal() * (4.0 if t < 7 else 5.0); var o := q * (r + 4.0 + t * 0.35); p.shape([e.x + q.x * r * 0.8, y + e.y + q.y * r * 0.8, o.x, y + o.y, -e.x + q.x * r * 0.8, y - e.y + q.y * r * 0.8], p.x if t >= 5 else p.d, 1.6)
		p.dot(0, y, r, p.a, 1.8); p.arc(0, y, r - 1.4, PI * 0.9, PI * 1.6, p.b, 2.0); p.dot(0, y, r * 0.72, Color("f6ecd0") if t < 6 else Color("171a2e"))
		for i in 4: var q := Vector2.from_angle(i * PI / 2) * r * 0.58; p.dot(q.x, y + q.y, 1.1, p.d if t < 6 else p.b)
		var n := Vector2.from_angle(-PI / 4) * r * 0.6; var m := n.orthogonal() * 0.30; p.fill([n.x, y + n.y, m.x, y + m.y, -m.x, y - m.y], Color("d8434a") if t < 6 else p.x); p.fill([-n.x, y - n.y, m.x, y + m.y, -m.x, y - m.y], Color("5b6a86") if t < 6 else Color("dfe6f5")); p.dot(0, y, 1.7, Color("f0cf7a")); return
	match t:
		1: p.shape([-6, 1, 6, 1, 5, 13, -1, 26, -4, 14], Color("f1e6cd")); p.line([-2.6, 4, -1.6, 14], Color.WHITE, 1.8); p.shape([-7, -1, 7, -1, 6, 5, -6, 5], p.a, 1.8)
		2: p.dot(0, y + 2, 12.6, p.a, 2.0); p.arc(0, y + 2, 9.6, 0, TAU, p.d, 2.0); p.dot(0, y + 2, 4.0, p.x, 1.4); for i in 6: var q := Vector2.from_angle(i * TAU / 6) * 9.6; p.dot(q.x, y + 2 + q.y, 1.4, p.b)
		3: p.shape(Pen.sym([0, -1, 7, 1, 13, 0, 13, 12, 8, 21, 0, 27]), p.a); p.fill(Pen.sym([0, 3, 9, 4, 9, 12, 6, 18, 0, 23]), p.x); p.line([0, 3, 0, 22], p.b, 2.4); p.line([-9, 10, 9, 10], p.b, 2.4)
		4: p.shape(Pen.sym([0, -2, 5, -2, 4.4, 7, 14, 6, 14, 15, 4.4, 14, 5, 28, 0, 28]), p.a); p.gem(0, y + 0.5, 6.0, p.x, 8)
		5: p.shape(_flat(Kit.star(Vector2(0, y + 3), 17.0, 0.50)), p.a); p.fill(_flat(Kit.star(Vector2(0, y + 3), 12.0, 0.50)), p.b); p.gem(0, y + 3.4, 5.8, p.x)
		6:
			for s in 2: p.turn(0.0, 0, 0, s == 1); for q: Array in [[8, 4, 19, -4, 21, 6], [9, 10, 22, 7, 23, 17], [8, 16, 18, 18, 18, 28]]: p.line([3, 13, q[0], q[1], q[2], q[3], q[4], q[5]], INK, 4.6); p.line([3, 13, q[0], q[1], q[2], q[3], q[4], q[5]], p.b, 2.2)
			p.turn(); p.dot(0, 19, 8.4, p.a, 1.8); p.dot(0, 8, 5.4, p.a, 1.8); p.gem(0, 19.4, 5.0, p.x, 4); for s: float in [-1.0, 1.0]: p.dot(s * 2, 7, 1.2, p.x)
		7: p.shape([-9, -1, 9, -1, 11, 7, -11, 7], p.x); for s in 2: p.turn(0.0, 0, 0, s == 1); p.shape([1.6, 6, 10, 6, 15, 12, 14, 21, 7, 29, 9, 19, 7, 14, 2, 13], Color("f6ecd2")); p.line([9, 9.4, 12, 14, 11, 20], Color("cdb98c"), 1.6)
		8: p.shape(Pen.sym([0, -3, 9, 0, 14, 8, 12, 16, 7, 19, 6, 27, 0, 28]), p.a); p.fill([-10, 7, -6, 2, 0, 1, -2, 7, -9, 10], p.b); for s: float in [-1.0, 1.0]: p.fill([s * 2, 11, s * 6, 8, s * 10, 11, s * 8, 16, s * 3, 16], Color("0e1a1a")); p.dot(s * 5.8, 12, 2.2, p.x); p.line([s * 2, 21, s * 2, 27], INK, 1.4)
	p.turn()


# ---- materials

static func _material(p: Pen, m: String) -> void:
	match m:
		"leather": p.shape([-18, -20, -8, -17, 8, -17, 18, -20, 21, -10, 15, -2, 16, 8, 22, 17, 12, 22, 4, 17, -4, 17, -12, 22, -22, 17, -16, 8, -15, -2, -21, -10], Color("b17a4b")); p.fill([-14, -14, -6, -12, 2, -12, -2, 0, -4, 12, -12, 14, -11, 2], Color("d19c69")); p.line([6, -10, 9, 2, 8, 11], Color("85552f"), 1.8)
		"iron": _bars(p, 1, Color("8d97ab"), Color("c3ccdb"), Color("5b657b"))
		"steel": _bars(p, 2, Color("a9c4c0"), Color("eefaf4"), Color("5f8a80"))
		"silver": _bars(p, 3, Color("d5e2f4"), Color("ffffff"), Color("88a5d0"))
		"mithril":
			_bars(p, 3, Color("a78cf2"), Color("eee6ff"), Color("6549bd")); p.glint(16, -20, 7.0); p.glint(-20, -9, 4.4)
		"gem": p.gem(-12, 6, 11, Color("e2555f"), 6); p.gem(12, 9, 10, Color("4aa3f0"), 6, 0.4); p.gem(1, -11, 11.6, Color("55c98a"), 6, 0.2)
		"boss0": p.shape([-20, 16, -14, -10, -4, -22, 2, -8, 12, -18, 21, 2, 14, 18, 0, 22], Color("76805f")); p.fill([-15, 12, -11, -8, -5, -16, 0, -3, -4, 14], Color("aab38b")); p.line([2, -8, 6, 4, 2, 18], Color("474e38"), 2.0); p.dot(12, 4, 2.6, Color("b0613a")); p.dot(-7, 13, 2.0, Color("b0613a"))
		"boss1": _spool(p, Color("eef1f8"), Color("b9c2d6"))
		"boss2": _scale(p, Color("4f9f5f"), Color("9fdc9a"), Color("2c6340"))
		"boss3": p.shape([-19, -17, -11, -21, -4, -16, 4, -21, 11, -17, 19, -19, 21, -5, 17, 3, 21, 13, 15, 22, 7, 17, 0, 23, -8, 18, -15, 22, -22, 12, -17, 2, -21, -7], Color("7f8894")); for q: Array in [[-10, -9], [3, -11], [11, -3], [-4, 1], [-12, 9], [6, 9]]: p.line([q[0] - 3, q[1] - 3, q[0], q[1] + 3, q[0] + 3, q[1] - 3], Color("c0c8d2"), 1.8)
		"boss4":
			p.turn(-PI / 4); p.shape([-15, -4.6, 15, -4.6, 18, -11, 25, -9, 25, -2, 23, 0, 25, 2, 25, 9, 18, 11, 15, 4.6, -15, 4.6, -18, 11, -25, 9, -25, 2, -23, 0, -25, -2, -25, -9, -18, -11], Color("eadfc4")); p.line([-14, -1.6, 14, -1.6], Color("fffaf0"), 2.4); p.shape([-6, -6.4, 6, -6.4, 6, 6.4, -6, 6.4], Color("e2ac45"), 1.8); p.gem(0, 0, 4.0, Color("d8434a"), 4)
		"boss5": _scale(p, Color("cf4238"), Color("ff9a76"), Color("7f1f24"))
		"boss6": p.shape(Pen.sym([0, -25, 6, -14, 18, -20, 21, 2, 12, 16, 0, 25]), Color("5a5262")); p.fill(Pen.sym([0, -13, 13, -11, 15, 1, 8, 12, 0, 18]), Color("c8353f")); p.fill([-6, -5, -2, -1, 2, -1, 6, -5, 5, 4, 0, 11, -5, 4], Color("f7e8d0")); p.dot(-2.6, 2, 1.3, INK); p.dot(2.6, 2, 1.3, INK)
		"boss7": p.shape([-5, -21, 5, -21, 5, -9, 14, 1, 16, 12, 10, 22, -10, 22, -16, 12, -14, 1, -5, -9], Color("cfdcf2", 0.85)); p.fill([-12.6, 5, 12.6, 5, 13.6, 12, 8.6, 19.6, -8.6, 19.6, -13.6, 12], Color("9a4be0")); p.fill([-12.4, 5, 12.4, 5, 12.8, 8, -12.8, 8], Color("cf94ff")); p.shape([-6.4, -27, 6.4, -27, 6.4, -20, -6.4, -20], Color("a9703f")); p.dot(-5, 13, 2.2, Color("e2bcff")); p.dot(4, 15, 1.6, Color("e2bcff"))
		"boss8": p.shape([-20, 21, -16, 0, -9, -15, 4, -25, 21, -26, 14, -17, 19, -11, 10, -6, 14, 2, 5, 5, 7, 14, -4, 15, -6, 22], Color("2f9fb0")); for q: Array in [[14, -21], [11, -8], [6, 3], [-1, 13]]: p.line([-15, 17, q[0], q[1]], Color("9eeaea"), 2.0)
		"boss9": p.shape([-20, 13, -12, 22, 4, 20, 17, 8, 22, -8, 19, -25, 11, -9, 1, 1, -11, 5], Color("f3e8cc")); p.line([-9, 12, 4, 9, 14, -4], Color("fffdf4"), 2.6); p.shape([-13, 4, -5, 2, 0, 20, -9, 23], Color("e2ac45"), 2.0); p.gem(-6.4, 12, 3.6, Color("d8434a"), 4)
		"boss10": p.shape(Pen.sym([0, -23, 13, -19, 20, -6, 18, 6, 10, 11, 9, 21, 0, 22]), Color("d9d0b8")); p.fill([-15, -6, -10, -15, -1, -19, -4, -8, -13, -1], Color("fff9e8")); for s: float in [-1.0, 1.0]: p.fill([s * 3, 0, s * 7, -5, s * 14, -3, s * 12, 5, s * 5, 6], Color("0e1a1a")); p.dot(s * 8.4, 0.4, 2.7, Color("4fe0a4")); p.line([s * 3, 14, s * 3, 21], INK, 1.6)
		"boss11":
			p.shape([-24, 4, -15, -13, 0, -22, 14, -18, 23, -4, 24, 12, 19, 26, 15, 10, 7, 2, -2, 4, -8, 13, -18, 14], Color("39344b")); p.line([-10, -8, 1, -15, 12, -12, 18, -2], Color("8b84aa"), 3.0); p.line([4, -3, 12, 0, 17, 8], Color("ff7430"), 2.2)
			p.shape([-25, 5, -14, -4, -5, 7, -8, 15, -18, 17], Color("7d2413")); p.line([-19, 8, -14, 2], Color("ff9a5a"), 2.0)
	p.turn()
static func _bars(p: Pen, n: int, a: Color, b: Color, d: Color) -> void:
	for q: Array in {1: [[0, 0]], 2: [[-5, 8], [5, -7]], 3: [[-11, 10], [11, 10], [0, -7]]}[n]:
		var z := {1: 1.4, 2: 1.12, 3: 0.86}[n] as float; p.turn(0.0, q[0], q[1], false, z); p.shape([-17, 8, -11, -7, 11, -7, 17, 8], a); p.fill([-9.6, -5.4, 9.6, -5.4, 11.8, 0, -11.8, 0], b); p.fill([-14.6, 6.6, -13, 3, 13, 3, 14.6, 6.6], d)
	p.turn()
static func _spool(p: Pen, a: Color, d: Color) -> void:
	p.shape([-12, -13, 12, -13, 15, 0, 12, 13, -12, 13, -15, 0], a); for y: float in [-9.0, -4.5, 0.0, 4.5, 9.0]: p.line([-12, y - 1.4, 12, y + 1.4], d, 1.6)
	p.shape([-16, -22, 16, -22, 16, -13, -16, -13], Color("8a5a38")); p.shape([-16, 13, 16, 13, 16, 22, -16, 22], Color("8a5a38")); p.line([-12, -19, 12, -19], Color("b98a5c"), 1.8); p.line([12, 6, 21, 12, 19, 25], a, 1.8)
## Three scales, one over the other two.
static func _scale(p: Pen, a: Color, b: Color, d: Color) -> void:
	for q: Array in [[-10, -9, 0.28], [11, -8, 0.22], [0, 5, 0.0]]:
		var e: Color = a.lerp(d, q[2]); p.turn(0.0, q[0], q[1], false, 0.92); var v := []; for i in 13: var u := PI + i * PI / 12.0; v.append_array([cos(u) * 15.0, -2.0 + sin(u) * 14.0])
		v.append_array([12, 10, 0, 21, -12, 10]); p.shape(v, e); p.arc(0, -1, 10.6, PI * 1.02, PI * 1.55, e.lerp(b, 0.85), 3.0); p.line([-8.4, 7, 0, 15, 8.4, 7], d, 2.2); p.line([-6, 0.6, 0, 6.6, 6, 0.6], d, 2.0)
	p.turn()
