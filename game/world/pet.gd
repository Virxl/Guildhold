class_name Pet extends Node2D
## A small animal. Its parts are drawn once; walking, flying and resting only move them. It looks to the right, its feet are at 0, 0, and it is measured like a person: see folk.gd.

const EDGE := Color("1a1c2c")
const INK := Color("120c0c")
## How each one is put together. legs: how long they are, and where they begin along the body. body, head, tail: where these are fixed. rest: what it does when nobody walks. wide: its shadow.
const RIGS := {
	dog = {legs = 7.0, at = [-5.6, 5.0], body = Vector2(0, -9.2), head = Vector2(8.0, -5.8), tail = Vector2(-7.6, -2.4), rest = "sit", wide = 22},
	cat = {legs = 5.8, at = [-5.0, 4.2], body = Vector2(0, -7.6), head = Vector2(7.0, -5.0), tail = Vector2(-7.0, -1.6), rest = "sit", wide = 20},
	goat = {legs = 8.0, at = [-5.6, 4.8], body = Vector2(0, -10.6), head = Vector2(8.0, -7.4), tail = Vector2(-7.8, -2.8), rest = "lie", wide = 22},
	fox = {legs = 6.4, at = [-5.2, 4.8], body = Vector2(0, -8.2), head = Vector2(7.8, -4.8), tail = Vector2(-7.2, -0.8), rest = "sit", wide = 25},
	boar = {legs = 4.8, at = [-5.4, 4.6], body = Vector2(0, -7.6), head = Vector2(7.8, -1.0), tail = Vector2(-8.6, -2.2), rest = "lie", wide = 24},
	wolf = {legs = 8.6, at = [-6.6, 6.0], body = Vector2(0, -11.4), head = Vector2(9.6, -6.0), tail = Vector2(-9.2, -1.8), rest = "lie", wide = 28},
	dragon = {legs = 5.6, at = [-4.8, 4.4], body = Vector2(0, -8.4), head = Vector2(6.8, -9.8), tail = Vector2(-7.0, 0.6), wing = Vector2(-1.4, -3.4), rest = "lie", wide = 27},
	hen = {legs = 4.2, at = [0.2], body = Vector2(0, -8.2), head = Vector2(5.0, -5.4), tail = Vector2(-5.6, -2.2), wing = Vector2(-0.6, -0.4), rest = "lie", wide = 17},
	raven = {legs = 3.0, at = [0.4], body = Vector2(0, -6.4), head = Vector2(5.0, -4.4), tail = Vector2(-5.6, 0.4), wing = Vector2(-0.8, -0.8), rest = "stand", fly = 15.0, wide = 17},
	owl = {legs = 1.8, at = [0.0], body = Vector2(0, -7.4), head = Vector2(0.6, -6.6), wing = Vector2(0, -1.0), rest = "stand", fly = 14.0, wide = 14},
	spider = {body = Vector2(0, -6.4), rest = "low", wide = 24},
	serpent = {body = Vector2(0, 0), rest = "coil", wide = 26}}
const RINGS := 9                     # how many rings a serpent has behind its neck

var kind := ""
var rig := {}
var torso := Node2D.new()            # everything that leans and lies down together
var head: Piece
var tail: Piece
var wings: Array[Piece] = []          # one behind, one in front; folded: the one that lies on the body
var folded: Piece
var legs: Array[Piece] = []
var rings: Array[Piece] = []          # of a serpent: the dark edges first, then the rings themselves
var shade: Sprite2D
var t := 0.0
var way := 0.0                       # how far it has walked: the legs follow it
var go := 0.0                        # 0 standing, 1 walking
var low := 0.0                       # 1 resting
var still := 0.0                     # for how long it has been standing


func setup(k: String) -> Pet:
	kind = k; rig = RIGS[k]; shade = Pal.shadow(Vector2(0, 0.6), rig.wide, 5.5); add_child(shade); torso.position = rig.body
	if k == "serpent": for part in ["edge", "ring"]: for i in range(RINGS - 1, -1, -1): var r := _part(part, Vector2.ZERO, self); r.n = i; rings.append(r)
	if k == "spider": for i in 8: var l := _part("leg", Vector2.ZERO, self); l.n = i; legs.append(l)
	elif rig.has("legs"): for far in [true, false]: for x: float in rig.at: var l := _part("leg", Vector2(x, 0), self); l.far = far; l.n = legs.size(); legs.append(l)
	if rig.has("fly") or k == "dragon": wings.append(_part("wing", rig.wing + Vector2(1.6, -0.6), torso)); wings[0].far = true
	if rig.has("tail"): tail = _part("tail", rig.tail, torso)
	add_child(torso); if k != "serpent": _part("body", Vector2.ZERO, torso)
	if rig.has("head"): head = _part("head", rig.head, torso)
	elif k == "serpent": head = _part("head", Vector2.ZERO, torso)
	if k in ["hen", "raven", "owl"]: folded = _part("folded", rig.wing, torso)
	if k == "owl": torso.move_child(folded, head.get_index())
	if not wings.is_empty(): wings.append(_part("wing", rig.wing, torso)); wings[1].show_behind_parent = false
	for i in legs.size(): if k != "spider" and i >= legs.size() / 2 and k not in ["owl"]: move_child(legs[i], -1)        # the near legs lie over the body
	step(0.0, 0.0); return self
func _part(what: String, at: Vector2, on: Node) -> Piece: var s := Piece.new(); s.kind = kind; s.part = what; s.position = at; on.add_child(s); return s


## One frame. v is how fast it goes, in its own measure; a person walks at about 15.
func step(d: float, v: float) -> void:
	t += d; way += v * d; go = move_toward(go, 1.0 if v > 0.5 else 0.0, d * 5.0); still = 0.0 if v > 0.5 else still + d; low = move_toward(low, 1.0 if still > 2.5 else 0.0, d * (2.2 if still > 0.0 else 5.0)); var s := smoothstep(0.0, 1.0, low); var breath := sin(t * 1.9)
	match kind:
		"spider": _crawl(s, breath); return
		"serpent": _slide(s, breath); return
	var long: float = rig.legs; var w := way / (long * 0.42); var at: Vector2 = rig.body; var lean := 0.0; var up := 0.0
	match rig.rest:
		"sit": lean = -0.50 * s; at += Vector2(-1.4, long * 0.44) * s
		"lie": at.y += (long - 1.6) * s
	at.y += -absf(cos(w)) * 0.7 * go + 0.18 * breath * (1.0 - go)
	if rig.has("fly"):        # it flies beside you, and comes down when you stop
		up = smoothstep(0.0, 1.0, go); var f := t * 13.0; at.y -= (rig.fly + sin(t * 2.6) * 1.2 - sin(f) * 0.8) * up; lean = (0.10 if kind == "raven" else 0.0) * up; folded.visible = up < 0.3
		for i in 2: wings[i].visible = up >= 0.3; wings[i].scale.y = 0.25 + 0.85 * sin(f - 0.35 * i) if kind == "raven" else 1.0; if kind == "owl": wings[i].rotation = (0.62 * sin(f)) * (1.0 if i == 1 else -1.0)
		shade.modulate.a = 0.62 - 0.32 * up; shade.position.x = 0.0
	elif kind == "dragon": for i in 2: wings[i].rotation = -0.10 + 0.05 * breath + 0.22 * sin(w * 0.9) * go + 0.34 * s; wings[i].scale.y = 1.0 - 0.18 * s
	torso.position = at; torso.rotation = lean
	for i in legs.size():
		var l := legs[i]; var x: float = rig.at[i % rig.at.size()]; var hip := torso.transform * (Vector2(x + (0.9 if l.far else 0.0) * (1.0 if rig.at.size() > 1 else 2.6), -long) - (rig.body as Vector2)); var swing := sin(w + (PI if (i % rig.at.size() == 1) != l.far else 0.0)) * 0.55 * go
		if rig.has("fly"): l.position = hip; l.rotation = 0.7 * up; continue
		l.position = Vector2(hip.x, minf(hip.y, -1.6)); l.rotation = swing; l.scale.y = clampf(-l.position.y / long, 0.3, 1.0); if rig.rest == "sit" and i % 2 == 0: l.scale.x = 1.0 + 0.5 * s
	if tail: tail.rotation = _tail(s, breath)
	if head:
		var look := 0.05 * sin(t * 0.9) + 0.03 * sin(w * 2.0) * go; var to: Vector2 = rig.head
		if kind == "hen": to.x += 1.1 * sin(w * 2.0) * go; var peck := fmod(t, 5.2); if go < 0.1 and low < 0.1 and peck > 4.2: var q := sin((peck - 4.2) * PI); to += Vector2(1.6, 6.0) * q; look = 1.1 * q
		if rig.rest == "lie": to.y += (1.6 if kind != "hen" else 2.4) * s
		head.position = to; head.rotation = look - lean * 0.92
func _tail(s: float, breath: float) -> float:
	match kind:
		"dog": return 0.16 * sin(t * (9.0 if low < 0.9 else 4.0)) - 0.25 * s
		"cat": return 0.14 * sin(t * 1.7) + 0.30 * s
		"fox": return 0.10 * sin(t * 1.5) + 0.10 * go * sin(way * 0.5) + 0.42 * s
		"dragon": return 0.09 * sin(t * 1.6) + 0.12 * s
	return 0.05 * breath + 0.07 * go * sin(way * 0.6)


func _crawl(s: float, breath: float) -> void:
	torso.position = (rig.body as Vector2) + Vector2(0, 2.6 * s + 0.25 * breath - 0.4 * absf(sin(way * 0.6)) * go)
	for i in 8:
		var side := -1.0 if i < 4 else 1.0; var l := legs[i]; l.position = torso.position + Vector2(side * 2.2 + 0.7, 0.6); l.rotation = sin(way * 0.75 + i * PI * 0.9) * 0.20 * go; l.scale = Vector2(1.0 + 0.10 * s, -(l.position.y) / 5.8)
## A wave runs through it. At rest it lies in a ring.
func _slide(s: float, breath: float) -> void:
	for i in rings.size():
		var r := rings[i]; var n := r.n; var u := n / float(RINGS - 1); var along := Vector2(-1.2 - n * 2.15, -2.2 + 0.9 * u - (0.25 + 0.95 * go) * (1.0 + sin(way * 0.42 + n * 1.05)) * (1.0 - 0.3 * u)); var a := 0.4 + n * 0.86; var ring := Vector2(-3.4 + cos(a) * (6.0 - 2.4 * u), -2.3 + sin(a) * 1.5 - 3.2 * u); r.position = along.lerp(ring, s)
	torso.position = Vector2(0.4, -1.4 + 0.25 * breath) + Vector2(-0.6, 0.4) * s; head.rotation = 0.05 * sin(t * 1.3) + 0.05 * sin(way * 0.42) * go


# ---- in the town

## Puts the pet that is with you beside you, whoever has just been set down in the town. Called by main.gd.
static func join(m: Node) -> void:
	var f: Node2D = m.world.folk; var w := f.get_node_or_null("Pet"); if w == null: w = Walker.new(); w.name = "Pet"; w.main = m; f.add_child(w)
	f.move_child(w, -1)


## Walks behind you, and stays beside you when you stop. It also tells the town when there is a new pet.
class Walker extends Node2D:
	const FAR := 220.0               # further away than this it is simply there
	var main: Node; var pet: Pet; var side := -1.0; var face := 1.0; var walks := false; var placed := false; var next := 0.0
	func _process(d: float) -> void:
		var pets: Pets = main.game.feature("pets"); var w: World = main.world; if w.playing: return
		next -= d; if next <= 0.0 and main.inside: next = 1.0; pets.look()
		_tell(pets)
		if pets.with != (pet.kind if pet else ""): _change(pets.with)
		visible = pet != null and not w.people.is_empty() and not (main.game.feature("trips") as Trips).away(pet.kind); if not visible: placed = false; return
		var you := w.people[0]; if not is_instance_valid(you) or you.is_queued_for_deletion(): return
		var k := absf(you.scale.y) * 0.92; var goes: bool = w.motion and you.job in [Person.Job.WALK, Person.Job.HAUL, Person.Job.GREET] and absf(you.goal - you.position.x) > 1.5; if goes: side = -signf(you.scale.x)
		var gap: float = (9.5 + pet.rig.wide * 0.5) * k; var to := you.position.x + side * gap; if to < 12.0: to = you.position.x + gap
		position.y = you.position.y + 2.5; if not placed or not w.motion or absf(to - position.x) > FAR: position.x = to; placed = true; walks = false
		var off := to - position.x; walks = absf(off) > (1.5 if walks else 9.0); var v := 0.0
		if walks: v = clampf(absf(off) * 1.7, 16.0, maxf(80.0, you.speed * 1.6)); position.x += signf(off) * minf(v * d, absf(off)); face = signf(off)
		else: face = signf(you.position.x - position.x)
		pet.scale = Vector2(k * face, k); if w.motion: pet.step(d, v / k)
	func _change(kind: String) -> void:
		if pet: pet.queue_free(); pet = null
		if kind != "": pet = Pet.new().setup(kind); add_child(pet); if main.world.motion: pet.modulate.a = 0.0; pet.create_tween().tween_property(pet, "modulate:a", 1.0, 0.4)
	func _tell(pets: Pets) -> void:
		if pets.news.is_empty() or not main.inside or main.front != null or not main.watching.is_empty(): return
		for q: Array in pets.news: 
			main.note("paw", q[0], q[1], "goals"); if main.toasts and not main.toasts.all.is_empty(): (main.toasts.all[-1] as Button).button_down.connect(func() -> void: pets.ask = true; (main.game.feature("trips") as Trips).ask = q.size() > 2)        # a click on it leads to the page of the pets
		pets.news.clear(); main.sound.say("pet")


# ---- the pictures

static var _pics := {}
## A picture for a card, drawn once and kept. The control fills itself when it is ready.
class Portrait extends TextureRect:
	static var _shape: ShaderMaterial
	var kind := ""
	func _init(k: String, z: Vector2) -> void: kind = k; custom_minimum_size = z; size = z; expand_mode = EXPAND_IGNORE_SIZE; stretch_mode = STRETCH_KEEP_ASPECT_CENTERED; mouse_filter = MOUSE_FILTER_IGNORE; texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	## Only its shape, for one you do not have.
	func missing(yes: bool) -> void:
		if yes and _shape == null: _shape = ShaderMaterial.new(); _shape.shader = Shader.new(); _shape.shader.code = "shader_type canvas_item; uniform vec4 c : source_color; void fragment() { COLOR = vec4(c.rgb, texture(TEXTURE, UV).a); }"; _shape.set_shader_parameter("c", LogIcon.SHADE)
		material = _shape if yes else null
	func _ready() -> void:
		if Pet._pics.has(kind): texture = Pet._pics[kind]; return
		var z := 540; var k := z / 50.0; var v := SubViewport.new(); v.disable_3d = true; v.transparent_bg = true; v.size = Vector2i(z, z); var p := Pet.new().setup(kind); p.shade.visible = false; p.scale = Vector2.ONE * k; p.position = Vector2(z * 0.5, z * 0.8); v.add_child(p); add_child(v); v.render_target_update_mode = SubViewport.UPDATE_ONCE; texture = v.get_texture()
		if DisplayServer.get_name() == "headless": return
		await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
		var m := v.get_texture().get_image(); if m == null or m.is_empty() or m.is_invisible(): return
		# cut to a square around it, with its feet at the same height for all
		var r := m.get_used_rect(); var side := int(maxf(maxf(r.size.x * 1.07, r.size.y / 0.84), 27.0 * k)); var cut := Image.create_empty(side, side, false, m.get_format()); cut.blit_rect(m, r, Vector2i((side - r.size.x) / 2, int(side * 0.87) - r.size.y)); m = cut
		m.fix_alpha_edges(); m.generate_mipmaps(); texture = ImageTexture.create_from_image(m); Pet._pics[kind] = texture; v.queue_free()


## One part of an animal. Every shape has a dark edge, light from the upper left and shade at the lower right.
class Piece extends Art:
	var kind := ""; var part := ""; var far := false; var n := 0
	static func smooth(p: Array) -> PackedVector2Array:
		var a := PackedVector2Array(); for i in range(0, p.size(), 2): a.append(Vector2(p[i], p[i + 1]))
		var v := PackedVector2Array(); var m := a.size(); for i in m: for j in 6: v.append(a[i].cubic_interpolate(a[(i + 1) % m], a[(i - 1 + m) % m], a[(i + 2) % m], j / 6.0))
		return v
	static func plain(p: Array) -> PackedVector2Array:
		var a := PackedVector2Array(); for i in range(0, p.size(), 2): a.append(Vector2(p[i], p[i + 1]))
		return a
	static func oval(x: float, y: float, rx: float, ry: float) -> PackedVector2Array:
		var v := PackedVector2Array(); for i in 28: v.append(Vector2(x, y) + Vector2.from_angle(i * TAU / 28) * Vector2(rx, ry))
		return v
	func _fill(of: Array, c: Color) -> void:
		for v: PackedVector2Array in of:
			var area := 0.0; for i in v.size(): area += v[i].cross(v[(i + 1) % v.size()])
			if absf(area) > 0.12 and not Geometry2D.triangulate_polygon(v).is_empty(): draw_colored_polygon(v, c)
	func form(v: PackedVector2Array, c: Color, rim := 1.0, edge := 0.7) -> PackedVector2Array:
		if far: c = c.darkened(0.24); rim *= 0.5
		if edge > 0.0: _fill(Geometry2D.offset_polygon(v, edge, Geometry2D.JOIN_ROUND), Pet.EDGE)
		_fill([v], c)
		if rim > 0.0:
			var off := Vector2(0.75, 1.0) * rim; _fill(Geometry2D.clip_polygons(v, Transform2D(0.0, -off) * v), c.darkened(0.20)); _fill(Geometry2D.clip_polygons(v, Transform2D(0.0, off) * v), c.lightened(0.22))
		return v
	func mark(on: PackedVector2Array, v: PackedVector2Array, c: Color) -> void: _fill(Geometry2D.intersect_polygons(v, on), c.darkened(0.24) if far else c)
	func spot(x: float, y: float, r: float, c: Color) -> void: draw_colored_polygon(oval(x, y, r, r), c)
	func eyes(a: Vector2, b: Vector2, r := 0.82, c := Pet.INK) -> void: spot(a.x, a.y, r, c); spot(b.x, b.y, r, c)
	func stroke(p: Array, c: Color, w := 0.5) -> void: draw_polyline(smooth_line(p), c, w)
	func line(x1: float, y1: float, x2: float, y2: float, c: Color, w := 2.0) -> void: draw_line(Vector2(x1, y1), Vector2(x2, y2), c, w)
	static func smooth_line(p: Array) -> PackedVector2Array:
		var a := plain(p); var v := PackedVector2Array(); var m := a.size(); for i in m - 1: for j in 6: v.append(a[i].cubic_interpolate(a[i + 1], a[maxi(0, i - 1)], a[mini(m - 1, i + 2)], j / 6.0))
		v.append(a[m - 1]); return v


	func _draw() -> void: call("_" + kind)


	## The body and the legs of everything on four feet.
	func _trunk(c: Color, belly: Color, p: Array) -> PackedVector2Array: var v := form(smooth(p), c); mark(v, smooth([-6.5, 2.0, 0, 1.0, 7.0, 0.8, 9.0, 3.5, 0, 6.0, -8, 5.0]), belly); return v
	func _leg(c: Color, foot: Color, long: float, w := 1.5) -> void:
		var v := form(smooth([-w, -1.2, w, -1.2, w * 0.85, long * 0.62, w * 1.6, long * 0.86, w * 1.55, long, -w * 0.85, long, -w * 0.85, long * 0.55]), c, 0.5); mark(v, plain([-4, long * 0.66, 5, long * 0.66, 5, long + 1, -4, long + 1]), foot)


	func _dog() -> void:
		var c := Color("b87a42"); var pale := Color("f3e3c6"); var dark := Color("6f4526")
		match part:
			"leg": _leg(c, pale, 7.0)
			"tail": var v := form(smooth([0.8, 1.6, -2.4, 0.2, -4.6, -3.4, -4.8, -7.6, -3.4, -8.4, -2.4, -5.0, -0.4, -2.2, 1.6, -1.2]), c, 0.6); mark(v, plain([-8, -10, 0, -10, 0, -5.6, -8, -5.2]), pale)
			"body":
				var v := _trunk(c, pale, [-8.4, -0.6, -6.6, -4.2, 0, -4.2, 6.4, -4.8, 8.4, -1.0, 6.6, 3.0, 0, 2.8, -6.4, 3.2]); mark(v, smooth([-5.0, -6, 1.6, -6, 2.4, -1.2, -1.4, 0.6, -5.4, -1.4]), dark)
			"head":
				form(smooth([2.4, -4.6, 5.0, -4.6, 6.4, -1.0, 5.4, 1.4, 3.6, -0.6]), dark, 0.4); var v := form(smooth([-4.8, -0.6, -3.6, -4.6, 0.6, -5.8, 4.2, -4.0, 5.4, -0.8, 8.8, 0.4, 8.9, 3.0, 5.4, 4.6, 0.4, 4.8, -3.8, 3.2]), c)
				mark(v, smooth([1.6, -7, 3.6, -7, 3.6, -1.4, 5.8, -0.6, 10, -1, 10, 6, 1, 6, 1.0, 1.6, 2.2, -1.2]), pale); form(smooth([-5.6, -3.6, -2.6, -5.4, -1.0, -2.6, -1.8, 2.4, -4.2, 4.2, -6.2, 1.2]), dark, 0.7)
				eyes(Vector2(0.9, -1.0), Vector2(4.6, -1.2)); draw_colored_polygon(oval(8.5, 0.7, 1.35, 1.1), INK); stroke([8.4, 2.6, 6.8, 3.3, 5.2, 2.9], INK, 0.55)
	func _cat() -> void:
		var c := Color("565b73"); var pale := Color("f4efe4")
		match part:
			"leg": _leg(c, pale, 5.8, 1.35)
			"tail": var v := form(smooth([1.0, 1.4, -2.6, 0.6, -5.0, -3.0, -4.4, -7.6, -5.6, -11.2, -4.2, -12.4, -2.4, -8.0, -3.0, -4.0, -1.2, -1.4, 1.6, -1.0]), c, 0.5); mark(v, plain([-8, -14, 0, -14, 0, -10, -8, -9.6]), pale)
			"body": _trunk(c, pale, [-7.6, -0.4, -6.0, -3.8, -0.4, -3.2, 5.4, -4.0, 7.4, -0.8, 5.8, 2.6, 0, 2.2, -5.8, 2.8])
			"head":
				for q: Array in [[-4.7, -1.6, -4.7, -8.0, -0.4, -4.4], [1.6, -4.4, 5.2, -8.0, 5.7, -1.6]]: form(plain(q), c, 0.6)
				_fill([plain([-3.9, -3.4, -3.9, -6.2, -1.7, -4.4]), plain([2.8, -4.4, 4.6, -6.2, 4.9, -3.2])], Color("d99a9a")); var v := form(smooth([-5.1, 0, -4.0, -3.6, 0.5, -4.9, 5.0, -3.6, 6.1, 0, 4.4, 3.4, 0.5, 4.4, -3.6, 3.4]), c); mark(v, smooth([1.7, -2.6, 2.6, 0.2, 5.6, 1.6, 5.0, 6, -2.0, 6, -2.4, 1.6, 0.8, 0.2]), pale)
				eyes(Vector2(-1.2, -0.7), Vector2(3.8, -0.7), 1.15, Color("b9e07a")); eyes(Vector2(-1.1, -0.7), Vector2(3.9, -0.7), 0.6); _fill([plain([0.8, 1.0, 2.4, 1.0, 1.6, 2.0])], Color("c9606a")); stroke([0.2, 2.4, 0.9, 2.8, 1.6, 2.2, 2.3, 2.8, 3.0, 2.4], INK, 0.42); for q: Array in [[-2.0, 1.8, -6.4, 1.0], [-2.0, 2.4, -6.2, 3.0], [4.8, 1.8, 8.6, 1.0], [4.8, 2.4, 8.4, 3.0]]: line(q[0], q[1], q[2], q[3], Color(1, 1, 1, 0.75), 0.3)
	func _goat() -> void:
		var c := Color("ece3d2"); var brown := Color("a27a52"); var horn := Color("8f7f68")
		match part:
			"leg": _leg(c, Color("4b3a32"), 8.0, 1.35)
			"tail": form(smooth([1.0, 1.0, -1.6, 0.0, -3.4, -3.4, -1.8, -3.8, 1.2, -1.6]), c, 0.5)
			"body":
				var v := _trunk(c, c.darkened(0.12), [-8.2, -0.6, -6.6, -4.4, 0, -4.4, 6.4, -5.0, 8.2, -1.0, 6.6, 3.4, 0, 3.8, -6.4, 3.4]); mark(v, smooth([-9, -6, -1.0, -6, -0.4, -1.0, -4.0, 1.4, -9, 0.4]), brown); mark(v, smooth([4.6, -7, 6.0, -1, 5.2, 3.8, 10, 4, 10, -7]), c.lightened(0.3))
			"head":
				form(smooth([-1.6, 3.0, -4.4, 6.8, 0.6, 8.0, 3.6, 3.6]), c, 0.0, 0.7); for q: Array in [[1.6, -3.6, 1.4, -8.6, -2.4, -11.4, -4.6, -9.6, -2.0, -8.8, -1.0, -6.6, -1.2, -3.4], [3.8, -3.6, 4.6, -7.8, 2.2, -11.2, 0.6, -10.8, 2.2, -8.0, 2.0, -4.4]]: form(smooth(q), horn, 0.5, 0.6)
				form(smooth([-2.4, -2.6, -7.2, -3.4, -8.0, -1.4, -5.0, 0.2, -2.0, 0.0]), c.darkened(0.1), 0.5); var v := form(smooth([-3.4, -1.0, -2.0, -4.2, 2.2, -4.8, 5.2, -2.6, 6.8, 1.4, 6.6, 4.4, 4.0, 5.2, 0.6, 3.8, -2.4, 2.2]), c); mark(v, smooth([-6, -6, 1.6, -6, 1.0, -1.0, 0.6, 5.0, -6, 4]), brown)
				form(smooth([2.6, 4.6, 5.4, 4.8, 4.6, 8.0, 3.0, 9.4, 2.4, 7.0]), c.darkened(0.06), 0.4, 0.55); eyes(Vector2(1.0, -1.1), Vector2(4.4, -1.3)); eyes(Vector2(4.9, 2.6), Vector2(6.1, 2.4), 0.38); stroke([6.4, 3.9, 5.2, 4.1, 4.2, 3.7], INK, 0.45)
	func _fox() -> void:
		var c := Color("e58136"); var pale := Color("fbf0df"); var dark := Color("45302f")
		match part:
			"leg": _leg(c, dark, 6.4, 1.35)
			"tail": var v := form(smooth([1.0, 1.6, -3.0, 3.0, -8.4, 2.4, -12.8, -1.2, -13.6, -4.8, -10.6, -4.6, -6.2, -3.8, -2.0, -2.2, 1.6, -1.4]), c); mark(v, smooth([-10.0, -7, -9.4, -2.6, -10.8, 0, -9.6, 5, -17, 5, -17, -7]), pale)
			"body": _trunk(c, pale, [-7.8, -0.4, -6.0, -3.6, 0, -3.2, 5.8, -4.2, 8.0, -0.8, 6.2, 2.8, 0, 2.2, -6.0, 2.8])
			"head":
				for q: Array in [[-4.6, -1.6, -5.0, -8.8, 0.0, -4.4], [2.0, -4.4, 5.6, -8.6, 5.8, -1.8]]: form(plain(q), c, 0.6)
				_fill([plain([-3.9, -3.6, -4.2, -6.8, -1.6, -4.6]), plain([3.2, -4.4, 4.9, -6.6, 5.1, -3.4])], dark); var v := form(smooth([-5.6, 0.8, -3.8, -3.6, 0.6, -4.8, 4.6, -3.2, 6.2, -0.4, 10.0, 1.8, 9.6, 3.0, 5.6, 3.8, 0.4, 4.2, -3.8, 3.2]), c)
				mark(v, smooth([-7.0, 0.6, -2.4, 1.2, 1.6, 1.8, 3.6, -0.4, 6.0, 0.6, 11, 1.6, 11, 6, -7, 6]), pale); eyes(Vector2(0.4, -0.7), Vector2(4.5, -0.9)); draw_colored_polygon(oval(9.7, 1.9, 1.15, 0.95), INK); stroke([9.0, 3.0, 7.4, 3.2, 6.0, 2.7], INK, 0.45)
	func _boar() -> void:
		var c := Color("96653f"); var stripe := Color("e6c48f"); var dark := Color("4a3027")
		match part:
			"leg": _leg(c.darkened(0.1), dark, 4.8, 1.5)
			"tail": stroke([0.6, 0.4, -1.8, -0.4, -3.0, 1.2, -2.6, 3.4], EDGE, 1.8); stroke([0.6, 0.4, -1.8, -0.4, -3.0, 1.2, -2.6, 3.2], c, 0.9)
			"body":
				var v := form(smooth([-9.4, 0, -7.4, -4.6, -1.0, -5.8, 5.4, -5.6, 8.8, -1.6, 7.4, 3.2, 0.4, 4.0, -7.0, 3.4]), c); mark(v, smooth([-6.5, 2.6, 0, 2.2, 7.0, 1.6, 9.0, 4.5, 0, 6.0, -8, 5.0]), c.darkened(0.22))
				for q: Array in [[-3.4, -8.0], [-0.8, -8.4], [1.7, -7.6]]: var y: float = q[0]; mark(v, smooth([q[1], y + 0.6, -4.0, y - 0.6, 2.0, y - 0.7, 6.4, y + 0.2, 6.6, y + 0.9, 2.0, y + 0.4, -4.0, y + 0.5, q[1], y + 1.4]), stripe)
			"head":
				form(plain([2.4, -3.6, 5.0, -7.4, 5.2, -2.6]), c.darkened(0.15), 0.4); var v := form(smooth([-4.6, 0, -3.4, -4.2, 0.8, -5.0, 4.6, -2.8, 8.0, 0.2, 8.8, 2.4, 6.6, 4.4, 1.6, 4.6, -3.0, 3.6]), c); mark(v, smooth([-1.6, -7, 1.0, -7, 1.8, -3.0, -1.0, -2.4]), dark); form(plain([-3.8, -2.4, -3.4, -7.2, 0.4, -4.2]), c.darkened(0.08), 0.5)
				form(oval(8.4, 1.6, 1.5, 2.3), Color("d59a86"), 0.4); eyes(Vector2(8.2, 1.0), Vector2(8.8, 2.4), 0.42); eyes(Vector2(1.0, -0.8), Vector2(4.4, -0.9)); _fill([plain([4.6, 4.2, 5.8, 1.8, 6.4, 4.0])], Color("fdf6e6")); stroke([6.6, 3.8, 4.8, 4.2, 3.2, 3.4], INK, 0.45)
	func _wolf() -> void:
		var c := Color("7f8ba1"); var pale := Color("dfe5ec"); var dark := Color("515b72")
		match part:
			"leg": _leg(c, pale, 8.6, 1.7)
			"tail": var v := form(smooth([1.2, -2.0, -2.6, -1.8, -6.4, 1.6, -8.2, 6.4, -7.0, 7.6, -3.8, 5.6, -1.4, 3.2, 1.6, 2.0]), c); mark(v, smooth([-10, 4.4, -5.4, 3.6, -4.6, 9, -10, 9]), dark)
			"body": var v := _trunk(c, pale, [-10.0, -0.4, -8.0, -4.4, -0.4, -4.6, 7.4, -6.2, 10.6, -1.6, 8.4, 4.0, 0, 3.0, -7.8, 3.4]); mark(v, smooth([-11, -7, 9, -9, 8.0, -3.6, 0, -2.4, -9.6, -1.8]), dark)
			"head":
				for q: Array in [[-4.8, -2.0, -4.8, -8.8, -0.4, -5.0], [2.0, -5.0, 5.4, -8.6, 5.8, -2.2]]: form(plain(q), dark, 0.6)
				form(smooth([-5.4, -1.0, -6.8, 2.2, -4.8, 3.2, -4.8, 6.0, -1.8, 5.6, 1.4, 6.4, 3.4, 3.0]), pale, 0.7); var v := form(smooth([-5.2, 0, -3.8, -4.2, 0.6, -5.4, 4.6, -3.8, 6.2, -0.6, 10.2, 0.8, 10.4, 3.0, 6.0, 4.4, 1.0, 4.4, -3.6, 3.0]), c)
				mark(v, smooth([-5.6, 1.8, -0.6, 1.2, 2.4, -0.2, 6.4, 1.0, 12, 1.8, 12, 7, -6, 7]), pale); mark(v, smooth([0.6, -7, 4.0, -7, 3.6, -2.6, 2.4, -1.6, 1.4, -2.6]), dark); eyes(Vector2(0.7, -0.9), Vector2(4.6, -1.1)); draw_colored_polygon(oval(10.1, 1.1, 1.35, 1.1), INK); stroke([9.8, 2.8, 8.0, 3.3, 6.2, 2.8], INK, 0.5)
	func _dragon() -> void:
		var c := Color("cf4a3c"); var belly := Color("f6cf86"); var dark := Color("8c2734"); var horn := Color("f3e6c8")
		match part:
			"leg": _leg(c, dark, 5.6, 1.7)
			"tail": form(plain([-12.6, -4.0, -16.8, -4.6, -14.6, -8.6, -10.6, -7.2]), dark, 0.5); form(smooth([1.6, 2.6, -4.4, 3.4, -9.6, 1.2, -13.0, -4.0, -12.2, -5.0, -8.6, -1.8, -4.0, -0.8, 1.6, -2.4]), c, 0.8)
			"body":
				for i in 3: form(plain([-6.2 + i * 3.4, -3.2, -5.4 + i * 3.4, -6.2, -3.2 + i * 3.4, -3.2]), dark, 0.0, 0.55)
				form(smooth([3.0, -3.0, 4.4, -9.0, 8.8, -9.6, 9.6, -4.0, 8.6, 1.4, 3.6, 2.0]), c); var v := form(smooth([-8.0, 0, -6.2, -3.6, -0.6, -4.0, 5.4, -4.2, 8.8, -1.4, 7.4, 3.0, 0.4, 3.6, -6.0, 3.2]), c); mark(v, smooth([-6.0, 1.6, 0, 1.2, 4.6, -0.6, 6.4, -5, 11, -5, 10, 5, -7, 5]), belly); _fill([smooth([6.6, -8.6, 9.2, -8.4, 9.4, -4.0, 8.7, -1.0, 5.8, -1.2, 6.0, -5.0])], belly); for y: float in [-6.4, -4.2, -2.0]: line(6.3, y, 9.0, y - 0.3, belly.darkened(0.25), 0.4)
			"wing": form(plain([0.8, 1.6, -0.6, -4.0, -3.4, -11.6, -7.6, -8.8, -12.6, -9.4, -11.0, -5.6, -11.8, -2.6, -7.6, -2.8, -4.8, 0.6]), dark.lerp(c, 0.25), 0.8); for q: Array in [[-12.0, -9.0], [-11.2, -2.8], [-4.8, 0.2]]: line(-3.2, -10.8, q[0], q[1], c.lightened(0.05) if not far else dark, 0.7); stroke([0.6, 1.0, -0.8, -4.4, -3.4, -11.2], c.lightened(0.12) if not far else dark, 1.2)
			"head":
				for q: Array in [[-1.6, -3.4, -5.2, -9.4, 0.8, -5.2], [2.4, -4.8, 2.6, -10.0, 5.0, -4.0]]: form(plain(q), horn, 0.5, 0.6)
				form(plain([-3.8, -1.8, -8.2, -2.6, -4.6, 1.8]), dark, 0.5); var v := form(smooth([-4.8, 0, -3.4, -4.2, 1.0, -5.4, 4.8, -3.8, 6.0, -0.8, 9.0, -0.6, 9.8, 2.0, 7.4, 4.2, 1.6, 4.6, -3.4, 3.4]), c); mark(v, smooth([-3.6, 3.4, 2.0, 2.4, 6.0, 2.6, 11, 2.0, 11, 7, -4, 7]), belly); eyes(Vector2(0.8, -0.9), Vector2(4.7, -1.1)); eyes(Vector2(7.6, 0.3), Vector2(8.9, 0.2), 0.42); stroke([9.2, 2.3, 7.0, 2.9, 4.6, 2.2], INK, 0.5)


	func _hen() -> void:
		var c := Color("f6efe2"); var red := Color("d8453b"); var gold := Color("eeb040"); var dark := Color("4b5468")
		match part:
			"leg": stroke([0, -1, 0, 3.6], EDGE, 1.5); stroke([-1.4, 4.0, 0, 3.6, 2.2, 4.0], EDGE, 1.4); stroke([0, -1, 0, 3.6], gold.darkened(0.2) if far else gold, 0.75); stroke([-1.2, 4.0, 0, 3.6, 2.0, 4.0], gold.darkened(0.2) if far else gold, 0.7)
			"tail": for q: Array in [[1.6, 1.6, -5.2, -0.4, -5.4, -3.2, 1.0, -2.0], [1.6, 0.6, -4.4, -4.0, -3.6, -6.6, 2.0, -2.8], [2.4, 0.6, -1.6, -7.0, 0.2, -8.4, 3.6, -2.4]]: form(smooth(q), dark, 0.5, 0.6)
			"body": var v := form(smooth([-6.6, -1.6, -3.4, -2.6, 0.8, -2.4, 3.4, -7.0, 6.4, -6.0, 7.0, 0, 3.8, 4.4, -1.4, 5.0, -5.4, 2.6]), c, 1.2); for q: Array in [[3.6, 0.4], [5.0, -1.8], [4.8, 1.8], [2.2, 2.8]]: mark(v, oval(q[0], q[1], 0.7, 0.45), c.darkened(0.22))
			"folded": form(smooth([2.6, -1.6, 2.4, 1.8, -1.4, 3.4, -5.6, 1.6, -4.6, 0.2, -2.0, -2.0]), c.darkened(0.08), 0.8, 0.55); for i in 2: stroke([0.6 - i * 1.6, 2.6 - i * 0.3, -0.6 - i * 1.6, 1.2 - i * 0.2, 0.2 - i * 1.5, -0.2], c.darkened(0.30), 0.45)
			"head":
				form(smooth([-2.4, -2.4, -3.0, -4.8, -1.2, -4.6, -0.6, -6.2, 0.8, -4.8, 2.0, -5.8, 2.6, -3.4, 1.6, -1.8]), red, 0.4, 0.6); form(plain([2.4, -1.6, 6.2, -0.1, 2.4, 1.2]), gold, 0.4, 0.6); form(oval(2.2, 2.6, 1.0, 1.7), red, 0.3, 0.55); form(oval(0, -0.4, 3.3, 3.1), c, 0.8); _fill([oval(0, 2.2, 2.9, 1.6)], c); eyes(Vector2(-0.4, -0.7), Vector2(1.9, -0.8), 0.62)
	func _raven() -> void:
		var c := Color("3d4666"); var sheen := Color("6d7fb5"); var beak := Color("8b93a4")
		match part:
			"leg": stroke([0, -1.4, 0, 2.6], EDGE, 1.3); stroke([-1.2, 2.9, 0, 2.6, 1.9, 2.9], EDGE, 1.2); stroke([0, -1.4, 0, 2.6], beak.darkened(0.25), 0.55); stroke([-1.1, 2.9, 0, 2.6, 1.8, 2.9], beak.darkened(0.25), 0.5)
			"tail": form(plain([1.6, -1.6, -6.8, 0.6, -7.8, 2.2, -6.4, 3.4, 1.6, 1.8]), c.darkened(0.2), 0.5); for y: float in [1.2, 2.3]: line(-6.6, y, 0, 0.2, sheen.darkened(0.3), 0.35)
			"body": var v := form(smooth([-7.0, 0.4, -4.2, -2.6, 1.6, -4.0, 5.8, -5.0, 7.0, -1.4, 4.6, 2.8, 0, 4.0, -4.6, 2.8]), c); mark(v, smooth([3.0, -5, 5.4, -2.4, 3.6, 1.6, 1.6, 1.4, 2.6, -2.0]), sheen.darkened(0.25))
			"folded": form(smooth([3.4, -2.4, 2.6, 0.8, -1.8, 2.4, -8.0, 2.4, -5.4, 0.2, -1.6, -2.2]), c.darkened(0.12), 0.9, 0.55); for i in 3: stroke([1.4 - i * 2.0, 1.4 + i * 0.15, -1.2 - i * 2.0, 1.4 + i * 0.1, -3.2 - i * 1.5, 1.9], sheen, 0.4)
			"wing": form(smooth([3.4, 1.0, 3.0, -4.6, 0.6, -10.6, -2.6, -13.4, -4.0, -11.2, -6.4, -10.8, -6.6, -8.0, -8.6, -6.6, -7.0, -3.6, -5.4, 0.4]), c.darkened(0.1), 0.9); for q: Array in [[-3.0, -11.4], [-6.0, -9.0], [-7.2, -5.4]]: line(0.6, -2.0, q[0], q[1], sheen.darkened(0.35 if far else 0.1), 0.45)
			"head":
				form(smooth([2.0, -1.8, 5.6, -1.6, 8.4, 0.6, 5.2, 1.0, 2.2, 1.6]), beak, 0.5, 0.6); line(2.6, 0.2, 7.0, 0.4, EDGE, 0.4); var v := form(smooth([-3.8, 0.4, -2.8, -2.8, 0.4, -3.9, 3.0, -2.2, 3.4, 0.6, 1.6, 2.8, -1.4, 3.2]), c); mark(v, smooth([-4, -4, 0, -5, 1.4, -3.0, -2.2, -1.6]), sheen); eyes(Vector2(0.0, -0.6), Vector2(2.3, -0.8), 0.78, Color("f7f1dc")); eyes(Vector2(0.15, -0.6), Vector2(2.4, -0.8), 0.4)
	func _owl() -> void:
		var c := Color("94683f"); var pale := Color("f1dfbd"); var gold := Color("f0b23e"); var dark := Color("5e3d27")
		match part:
			"leg": for x: float in [-2.0, 2.2]: stroke([x - 1.2, 1.8, x, 1.0, x + 1.4, 1.8], EDGE, 1.5); stroke([x - 1.1, 1.8, x, 1.0, x + 1.3, 1.8], gold, 0.8)
			"body": var v := form(smooth([-5.4, 0, -4.6, -6.0, 0.4, -8.0, 5.4, -6.0, 6.2, 0, 4.2, 5.0, 0.4, 6.4, -3.6, 5.0]), c); mark(v, smooth([-3.0, -4, 0.8, -6, 4.6, -4, 4.8, 1.0, 3.2, 5.0, 0.6, 5.6, -2.2, 4.8, -3.4, 0.6]), pale); for r in 3: for i in 3 - r % 2: var x := 0.8 + (i - (1.0 if r % 2 == 0 else 0.5)) * 2.4; var y := -0.6 + r * 1.9; stroke([x - 0.8, y - 0.5, x, y + 0.4, x + 0.8, y - 0.5], c, 0.55)
			"folded": for s: float in [-1.0, 1.0]: form(smooth([0.4 + s * 4.6, -4.8, 0.4 + s * 6.6, -1.0, 0.4 + s * 6.0, 3.6, 0.4 + s * 4.0, 5.8, 0.4 + s * 4.2, 0.6]), dark.lerp(c, 0.35), 0.6)
			"wing": var s := -1.0 if far else 1.0; far = false; form(smooth([s * 3.4 + 0.4, -3.0, s * 9.0, -6.6, s * 16.0, -5.4, s * 18.0, -2.4, s * 15.4, -1.0, s * 14.0, 1.4, s * 11.2, 1.0, s * 9.4, 3.0, s * 6.8, 2.0, s * 4.0 + 0.4, 3.0]), dark.lerp(c, 0.5), 0.9); for q: Array in [[16.4, -2.6], [13.0, 0.4], [8.8, 1.8]]: line(s * 5.0, -1.8, s * q[0], q[1], dark, 0.5); far = s < 0.0
			"head":
				for s: float in [-1.0, 1.0]: form(plain([s * 1.6, -4.6, s * 5.8, -8.4, s * 5.6, -1.6]), dark.lerp(c, 0.4), 0.5)
				var v := form(smooth([-6.2, 0, -5.0, -4.2, 0, -5.6, 5.0, -4.2, 6.2, 0, 4.4, 3.8, 0, 5.0, -4.4, 3.8]), c); for x: float in [-2.5, 2.9]: mark(v, oval(x, 0, 3.1, 3.3), pale)
				for x: float in [-2.2, 2.8]: spot(x, -0.2, 1.95, gold); spot(x + 0.1, -0.2, 1.15, INK)
				form(plain([-0.7, 0.8, 1.4, 0.8, 0.35, 3.4]), gold.darkened(0.12), 0.0, 0.45)


	func _spider() -> void:
		var c := Color("6b5486"); var pale := Color("d9b6f0"); var dark := Color("40335a")
		match part:
			"leg":        # it begins at 0, 0 and stands on the ground about 6 below
				var s := -1.0 if n < 4 else 1.0; var i := n % 4; var x: float = [3.4, 5.6, 7.8, 9.8][i]; var up: float = [-3.0, -5.6, -6.4, -5.0][i]; var foot: float = [5.6, 6.1, 5.7, 5.0][i]; var p := [0, 0, s * x * 0.62, up, s * x * 0.98, up * 0.35 + 0.4, s * (x + 2.6), foot]; var c2 := dark.lightened(0.04 + 0.12 * (i % 2))
				for q: Array in [[Pet.EDGE, 1.9, 1.1], [c2, 0.85, 0.42]]:
					draw_polyline(plain(p), q[0], q[1]); for j in range(1, 4): spot(p[j * 2], p[j * 2 + 1], q[1] / 2, q[0])
				spot(p[2], p[3], 0.7, pale.darkened(0.25))
			"body":
				var v := form(smooth([-9.0, -2.6, -7.0, -6.8, -2.6, -7.8, 1.0, -5.4, 1.6, -1.4, -1.0, 1.8, -5.6, 2.0]), c, 1.2); for q: Array in [[-4.4, -5.0, 1.5, 1.2], [-4.6, -2.4, 1.0, 0.8], [-4.6, -0.4, 0.6, 0.5]]: mark(v, oval(q[0], q[1], q[2], q[3]), pale)
				form(oval(3.4, -1.0, 4.4, 3.9), c.lightened(0.06)); for q: Array in [[2.6, 2.4, 3.0, 4.4], [5.2, 2.2, 5.2, 4.2]]: line(q[0], q[1], q[2], q[3], EDGE, 1.5); line(q[0], q[1], q[2], q[3] - 0.4, pale, 0.6)
				eyes(Vector2(2.4, -1.3), Vector2(5.8, -1.4), 1.05, Color("fbf4ff")); eyes(Vector2(2.6, -1.3), Vector2(6.0, -1.4), 0.6); eyes(Vector2(3.0, -3.3), Vector2(5.0, -3.4), 0.42, Color("fbf4ff"))
	func _serpent() -> void:
		var c := Color("3fa58f"); var belly := Color("f0e6b4"); var fin := Color("2b6f86"); var r := 2.5 * (1.0 - pow(n / float(Pet.RINGS), 2.2) * 0.72)
		match part:
			"edge": draw_colored_polygon(oval(0, 0, r + 0.7, r + 0.7), EDGE)
			"ring":
				var v := oval(0, 0, r, r); draw_colored_polygon(v, c.darkened(0.10 if n % 2 == 1 else 0.0)); mark(v, plain([-4, r * 0.30, 4, r * 0.30, 4, 4, -4, 4]), belly); mark(v, oval(-0.3, -r * 0.95, r * 0.75, r * 0.5), c.lightened(0.25)); if n % 2 == 1: mark(v, oval(0.2, -r * 0.7, r * 0.45, r * 0.65), fin)
			"head":
				form(plain([-3.0, -5.0, -6.0, -9.6, -3.0, -10.0, -4.4, -15.0, 0.2, -13.6]), fin, 0.6); var v := form(smooth([-3.4, 0.6, -2.6, -4.6, -1.8, -9.6, 1.8, -10.6, 3.2, -7.4, 2.4, -3.4, 2.4, 0.4, -0.4, 1.6]), c); mark(v, smooth([1.0, -9, 5, -9, 5, 3, 0.4, 3, 0.8, -3.0]), belly); for y: float in [-5.4, -3.2, -1.0]: line(0.9, y, 2.5, y - 0.1, belly.darkened(0.28), 0.4)
				stroke([8.0, -11.2, 10.2, -10.6, 11.6, -11.6], Color("d8453b"), 0.7); stroke([10.2, -10.6, 11.6, -9.8], Color("d8453b"), 0.6); v = form(smooth([-3.8, -12.0, -2.4, -15.6, 1.6, -16.6, 5.0, -14.8, 8.4, -12.8, 8.6, -11.0, 5.0, -9.2, 0.4, -8.8, -2.8, -9.8]), c); mark(v, smooth([-3, -9.8, 2.0, -10.8, 9.4, -11.6, 9, -7, -3, -7]), belly); eyes(Vector2(1.4, -12.9), Vector2(4.8, -13.1)); eyes(Vector2(7.2, -12.4), Vector2(8.0, -12.2), 0.34)
