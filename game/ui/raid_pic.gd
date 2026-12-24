class_name RaidPic extends Control
## A raid boss in its own country: large on top of the Raid page, small in the list and on the card after a raid.
## The land is painted once, at twice the size it has on the screen, and again only when something in it changes. On the large picture the boss and the guild in front of it move, and strike() shows an attack.
## words is room kept dark on the left for the name, foot is what lies over its lower edge. A boss you have not reached is only a dark shape. beaten shows the gold it left.

const TALL := 200.0        # everything is measured for a picture this tall, and grows with it
const DARK := Color("0d1428")
# far hills: lit, shaded, air; then the near hills, the ground and what is close to the eye
const LANDS: Array = [["c2d6f0", "8fabd8", "d6e6f7", "9cc47c", "6fa95a", "86bd55", "3f7f43", "1d4a36"], ["ecc9a2", "c59b7c", "f3ddc0", "dcae66", "c08c48", "d9ab58", "8f5f30", "4b3323"], ["eef4fd", "93add6", "d8e6f7", "bcd0ea", "8da9cf", "e9f0fa", "8fa9cd", "33496f"]]
const MOST := 6            # so many of the guild fit in front of it

static var lands := {}        # the meshes, kept because building one takes a moment
static var made_at := -1

var kind := ""; var land := 0; var n := 0; var dark := false; var beaten := false; var words := 0.0; var foot := 0.0; var moves := true
var view: SubViewport; var root: Node2D; var sky: ColorRect; var dusk: ColorRect; var far: MeshInstance2D; var floor_: Floor; var tower: Tower; var front: MeshInstance2D; var veil: Control
var live: SubViewport; var stage: Node2D; var glass: TextureRect; var folk: Array[Person] = []; var home: Array[float] = []; var rank: Array[int] = []; var gang: Array = []; var shown := -1; var built := 0.0; var fitted := []; var t := 0.0
# a fight
var fx: Stuff; var big := 1.0; var wild := false; var acts: Array[float] = []; var hits: Array = []; var shake := 0.0; var restless := 5.0; var blow := 0.0; var tint := Color("fff0b0")


func _init(w: Dictionary, at: int, z: Vector2, robbed := false, unknown := false, left := 0.0, under := 0.0, members: Array = [], alive := false) -> void:
	custom_minimum_size = z; clip_contents = true; mouse_filter = MOUSE_FILTER_IGNORE; kind = w.silhouette; land = maxi(0, ["plains", "desert", "mountains"].find(w.land)); n = at; dark = unknown; beaten = robbed and not unknown; words = left; foot = under; gang = members
	view = SubViewport.new(); view.disable_3d = true; view.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(view); root = Node2D.new(); view.add_child(root)
	sky = ColorRect.new(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/vista.gdshader"); m.set_shader_parameter("motion", 0.0); m.set_shader_parameter("land", float(land)); sky.material = m; root.add_child(sky); dusk = ColorRect.new(); dusk.color = Color(0.09, 0.13, 0.26, 0.66); dusk.visible = dark; root.add_child(dusk)
	far = MeshInstance2D.new(); root.add_child(far); floor_ = Floor.new(); floor_.pic = self; root.add_child(floor_)
	tower = Tower.new(); tower.gear = false; tower.led = true; tower.close = true
	if gang.is_empty() and not alive: root.add_child(tower)
	else:        # what moves has a picture of its own
		live = SubViewport.new(); live.disable_3d = true; live.transparent_bg = true; live.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(live); stage = Node2D.new(); live.add_child(stage); stage.add_child(tower)
		glass = TextureRect.new(); glass.texture = live.get_texture(); glass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; glass.set_anchors_preset(PRESET_FULL_RECT); glass.mouse_filter = MOUSE_FILTER_IGNORE; var x := CanvasItemMaterial.new(); x.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA; glass.material = x; add_child(glass); _people(); fx = Stuff.new(); stage.add_child(fx)
	front = MeshInstance2D.new(); root.add_child(front)
	veil = Control.new(); veil.set_anchors_preset(PRESET_FULL_RECT); veil.mouse_filter = MOUSE_FILTER_IGNORE; veil.draw.connect(_veil); add_child(veil); resized.connect(_fit)


func _ready() -> void: put(built)
func _enter_tree() -> void: _fit.call_deferred()


## You first, and more of them the readier you are. Knights stand nearest to the boss.
func _people() -> void:
	var q := range(mini(MOST, gang.size())); q.sort_custom(func(a: int, b: int) -> bool: return int(gang[a].get("role", 0)) * 20 - a < int(gang[b].get("role", 0)) * 20 - b)
	for i: int in q:
		var g: Dictionary = gang[i]; var p := Person.new().setup("", g.cloak, g.flame, i, g.get("look", {})); p.lamp.visible = false; if p.has_method("armed"): p.hold(["bow", "staff", "shield"][clampi(int(g.get("role", 0)), 0, 2)])
		p.visible = false; p.pose("stand", 0.0); stage.add_child(p); folk.append(p); rank.append(i); home.append(0.0); acts.append(-1.0)


func put(ready_: float) -> void:
	built = ready_; if not is_node_ready(): return
	var had := tower.beast; var was := tower.finished; tower.show_state(kind, 1.0, 0, beaten, n)
	if had != tower.beast: tower.beast.t = 0.6 + n * 1.7; tower.beast.step(0.0)
	if dark: tower.modulate = DARK; for g in tower.beast.lights: g.visible = false
	if had != tower.beast or was != tower.finished: _paint()
	var want := clampi(1 + int(ready_ * (folk.size() - 0.01)), 1, folk.size()); if folk.is_empty() or want == shown: return
	for i in folk.size():
		var on := rank[i] < want; if on and not folk[i].visible and shown >= 0 and moves: folk[i].position.x = home[i] - 130.0        # one more comes walking in
		folk[i].visible = on
	shown = want; live.render_target_update_mode = SubViewport.UPDATE_ONCE


func _paint() -> void:
	view.render_target_update_mode = SubViewport.UPDATE_ONCE; queue_redraw(); if live: live.render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(d: float) -> void:
	if live == null or not moves or not is_visible_in_tree() or fitted.is_empty(): return
	t += d; var busy := not hits.is_empty() or not fx.bits.is_empty() or tower.beast.act != "" or shake > 0.0; if t < 0.04 and not busy: return
	tower.beast.step(t); fx.step(t); if wild: _restless(t)
	for i in folk.size():
		var p := folk[i]; if not p.visible: continue
		var away := home[i] - p.position.x; if absf(away) > 1.0: p.position.x += minf(absf(away), (90.0 if not wild else 260.0) * t) * signf(away)
		if acts[i] > -1.0: acts[i] -= t
		var on := acts[i] > 0.0 and acts[i] <= SWING; p.every = SWING if on else 1.1
		p.pose("run" if absf(away) > 1.0 else ["shoot", "cast", "strike"][clampi(int(gang[rank[i]].get("role", 0)), 0, 2)] if on else "block" if wild and tower.beast.act == "strike" and int(gang[rank[i]].get("role", 0)) == 2 else "stand", t)
	for h: Array in hits.duplicate(): h[0] -= t; if h[0] <= 0.0: hits.erase(h); _lands(h)
	shake = maxf(0.0, shake - t * 3.0); glass.position = Vector2(sin(shake * 61.0), cos(shake * 47.0)) * shake * 7.0
	t = 0.0; live.render_target_update_mode = SubViewport.UPDATE_ONCE


# ---- a fight

const SWING := 0.36        # how long one attack of somebody takes

## Where blows land, in the measures of this picture.
func heart() -> Vector2: return tower.position + tower.mouth() * tower.scale if tower.beast else size / 2
func weaken(x: float) -> void: if tower.beast: tower.beast.weak = x
func at_hand(p: Person) -> Vector2: return p.position + Vector2(10, -20) * p.scale.y


## You attack, and your team with you: the first blow is yours. then is called when it lands.
func strike(strong: bool, then := Callable()) -> void:
	if live == null or fitted.is_empty() or not moves: if then.is_valid(): then.call(); return
	var late := 0.0; var order := range(folk.size()); order.sort_custom(func(a: int, b: int) -> bool: return rank[a] < rank[b])
	for i: int in order:
		if not folk[i].visible or not gang[rank[i]].get("ours", true): continue
		acts[i] = SWING + late; hits.append([SWING * 0.55 + late, i, strong and rank[i] == 0, then if rank[i] == 0 else Callable()]); late += 0.07
func _lands(h: Array) -> void:
	var p := folk[h[1]]; var to := heart() + Vector2(randf_range(-18, 14), randf_range(-26, 20)) * big; var first := rank[h[1]] == 0; var strong: bool = h[2]
	match int(gang[rank[h[1]]].get("role", 0)):
		0: var a := at_hand(p); for i in 5: fx.add("spark", a.lerp(to, 0.3 + i * 0.15), (to - a).normalized() * 420.0 * big, 0.16, Color("fff3d0"), 1.8 if first else 1.0)
		1: var a := at_hand(p) - Vector2(0, 14) * p.scale.y; for i in 7: fx.add("jet", a.lerp(to, i / 6.0), Vector2(randf_range(-14, 14), randf_range(-14, 14)) * big, 0.14 + 0.04 * i, Color("7fd4ff"), (6.0 if first else 3.6) * big, 1.5 * big)
		_: fx.slash(to, (34.0 if first else 20.0) * big, Color("ffffff"))
	if first or tower.beast.act == "": tower.beast.power = 1.0 if strong else 0.6 if first else 0.25; if tower.beast.act not in ["strike", "fall"] or strong: tower.beast.do("hurt")
	for i in (22 if strong else 9 if first else 3): fx.add("spark", to, Vector2.from_angle(randf_range(-PI * 1.2, PI * 0.2)) * randf_range(90, 460 if strong else 280) * big, randf_range(0.2, 0.5), tint, randf_range(1.4, 2.6), 1, 420.0 * big)
	if first: fx.add("burst", to, Vector2.ZERO, 0.15, tint, 6.0 * big, (34.0 if strong else 17.0) * big).rot = randf() * TAU
	if strong: shake = 1.0; fx.add("ring", to, Vector2.ZERO, 0.5, Color("ffe9c4"), 8.0 * big, 120.0 * big)
	if (h[3] as Callable).is_valid(): (h[3] as Callable).call()


## It does not stand still: now and then it roars or strikes back, more often the weaker it is.
func _restless(d: float) -> void:
	if blow > 0.0: blow -= d; if blow <= 0.0: _struck_back()
	restless -= d; if restless > 0.0 or tower.beast.act != "" or not hits.is_empty(): return
	restless = randf_range(4.0, 8.0) * (1.0 - 0.4 * tower.beast.weak); if randf() < 0.45: tower.beast.do("roar"); return
	tower.beast.do("strike"); blow = Monster.BLOW
func _struck_back() -> void:
	for i in folk.size(): if folk[i].visible: folk[i].kick = 1.0; folk[i].position.x = home[i] - (5.0 + 8.0 * Pal.hash1(i * 2.3)) * big; for q in 2: fx.dust(folk[i].position, Vector2(randf_range(-60, -10), randf_range(-20, -4)) * big, 7.0, 0.6)


## The fight begins: they run in, and it roars.
func arrive() -> void:
	if live == null or not moves: return
	for i in folk.size(): folk[i].position.x = home[i] - size.x * 0.32 - 12.0 * i
	tower.beast.do("roar"); shake = 0.8; restless = 5.0


func _fit() -> void:
	if not is_inside_tree(): return
	var z := size.max(custom_minimum_size); var dense := maxf(0.5, get_window().content_scale_factor); var now := [z, dense]
	if now == fitted: return
	var tall := z.y - foot; var h := tall / TALL; var half := ceilf(z.x / 2.0 / h / 60.0) * 60.0; var key := [land, n % 12, half, 3.5 if words > 0.0 else 7.0]
	if not lands.has(key):        # new land takes a few milliseconds: one a frame, so that twelve pictures do not hold up the game
		if made_at == Engine.get_process_frames(): if not get_tree().process_frame.is_connected(_fit): get_tree().process_frame.connect(_fit, CONNECT_ONE_SHOT)
		if made_at == Engine.get_process_frames(): return
		made_at = Engine.get_process_frames()
	fitted = now; var over := dense * minf(2.0, 4000.0 / (z.x * dense)); view.size = Vector2i((z * over).ceil()); root.scale = Vector2.ONE * over; if live: live.size = view.size; stage.scale = root.scale
	var y := roundf(tall * (0.875 if z.y > 170.0 else 0.88))        # y is the ground
	var u := 265.0 / y; sky.size = Vector2(z.x, y + 4.0); dusk.size = sky.size; var m := sky.material as ShaderMaterial; m.set_shader_parameter("size", sky.size * u); m.set_shader_parameter("origin", Vector2(300 + 90 * (n % 5), 170)); m.set_shader_parameter("moon", Vector2(-900, 100))
	for q in [far, floor_, front]: q.position = Vector2(z.x / 2, y); q.scale = Vector2.ONE * h
	far.mesh = _land(key[0], key[1], key[2], key[3]); front.mesh = _near(land, half); front.position.y = tall + 1.0; floor_.half = half; floor_.queue_redraw(); big = 1.1 * h; if fx: fx.m = big
	# the guild stands on the left, the boss has the rest
	var meant := n % 12 >= 6; var s := Monster.span(kind, meant) if not beaten else Vector2(-58, 58); var size_ := 1.75 * h if folk.is_empty() else minf(1.75 * h, (z.x - maxf(5.0, words - 6.0)) * 0.42 / (folk.size() + 0.4) / 21.0); var step := 21.0 * size_; var from := maxf(5.0, words - 6.0) + ((folk.size() + 0.4) * step if not folk.is_empty() else 0.0); var room := z.x - from - 10.0
	var k := minf(room / (s.y - s.x), (y - 7.0 * h) / (Monster.tall(kind, meant) if not beaten else 92.0)); tower.scale = Vector2(k, k); tower.position = Vector2(from + (room - (s.y - s.x) * k) * 0.5 - s.x * k, y + 3.0 * h)
	if not folk.is_empty(): from = lerpf(from, tower.position.x + s.x * k, 0.55)
	for i in folk.size(): home[i] = from - (folk.size() - i - 0.2) * step; folk[i].scale = Vector2.ONE * size_; folk[i].position = Vector2(home[i], y + [8.0, 3.0][i % 2] * h)
	if dark: far.modulate = Color("3b4a75"); floor_.modulate = Color("2f3c62"); front.modulate = Color("26304f")
	_paint(); veil.queue_redraw()


func _draw() -> void: draw_texture_rect(view.get_texture(), Rect2(Vector2.ZERO, size), false)
func _veil() -> void:
	var z := size; var c := Color(0.055, 0.075, 0.14); var strip := func(r: Rect2, a: Color, b: Color, down: bool) -> void: veil.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, a, b, b] if down else [a, b, b, a]))
	if words > 0.0:
		var stops := [[0.0, 0.95], [0.55, 0.92], [0.80, 0.70], [0.98, 0.28], [1.14, 0.0]]        # soft enough that no edge shows
		for i in stops.size() - 1: strip.call(Rect2(words * stops[i][0], 0, words * (stops[i + 1][0] - stops[i][0]), z.y), Color(c, stops[i][1]), Color(c, stops[i + 1][1]), false)
	if foot > 0.0: strip.call(Rect2(0, z.y - foot - 18, z.x, 18), Color(c, 0.0), Color(c, 0.70), true); veil.draw_rect(Rect2(0, z.y - foot, z.x, foot), Color(c, 0.94))


# ---- the land

static func _noise(at: int, wide: float, ridged: bool) -> FastNoiseLite:
	var z := FastNoiseLite.new(); z.seed = at; z.frequency = wide; z.noise_type = FastNoiseLite.TYPE_SIMPLEX if ridged else FastNoiseLite.TYPE_SIMPLEX_SMOOTH; z.fractal_octaves = 5 if ridged else 3; z.fractal_type = FastNoiseLite.FRACTAL_RIDGED if ridged else FastNoiseLite.FRACTAL_FBM; return z


## Mountains far off, then two rows of hills with trees, ruins or pines on them. The ground is at 0.
static func _land(which: int, i: int, half: float, step: float) -> Mesh:
	var key := [which, i, half, step]
	if lands.has(key): return lands[key]
	var c: Array[Color] = []; for q: String in LANDS[which]: c.append(Color(q))
	var z := _noise(11 + i * 7, 0.0058, true); var s := _noise(40 + i * 3, 0.0044, false); var r := Relief.new(); var tall := [74.0, 60.0, 128.0][which] as float
	var fog := func(y: float, h: float, col: Color, a: float) -> void: r.quad(Vector2(-half, y - h), Vector2(half, y - h), Vector2(half, y), Vector2(-half, y), Color(col, 0.0), Color(col, 0.0), Color(col, a), Color(col, a))
	r.peaks(func(x: float) -> float: return -24.0 - tall * (0.42 + 0.66 * z.get_noise_1d(x * 0.62 + 900.0)), -half, half, 4, c[0], c[1], c[2], -24.0 - tall * [0.9, 1.6, 0.5][which], s, step); fog.call(4.0, 60.0, c[2], 0.6)
	if which == 2: r.peaks(func(x: float) -> float: return -12.0 - tall * 0.55 * (0.36 + 0.70 * z.get_noise_1d(x)), -half, half, 8, c[0], c[1].darkened(0.10), c[2], -12.0 - tall * 0.40, s, step); fog.call(6.0, 44.0, c[2], 0.55)
	var top: Color = [Color("5f9f4c"), Color("e08b34"), Color("5b8478")][which]; var under: Color = [Color("356f3d"), Color("a85a22"), Color("2f5159")][which]
	for q in 2:
		var base := [-20.0, -7.0][q] as float; var edge := func(x: float) -> float: return base + [12.0, 7.0][q] * s.get_noise_1d(x * 1.8 + 700.0 * (q + 1))
		var col: Color = c[3].lightened(0.10) if q == 0 else c[4]; r.land(edge, -half, half, 12, col.lightened(0.10), col.darkened(0.12), Color(1, 1, 0.88, 0.5), 8.0); var gap := [14.0, 26.0][q] as float
		for j in int(half * 2.0 / gap):
			var x := -half + (j + 0.9 * Pal.hash1(j * 5.3 + q + i)) * gap; var a := Pal.hash1(j * 1.9 + q + i * 0.3); var b := 0.7 + 0.6 * Pal.hash1(j * 9.1 + q * 3 + i); var at := Vector2(x, edge.call(x) + 2.0); var l := top.lerp(col, 0.42 - 0.24 * q); var k := under.lerp(col, 0.42 - 0.24 * q); var h := [12.0, 25.0][q] as float * b
			if Pal.hash1(floorf(j / 3.0) * 2.3 + q * 5.0 + i) < 0.42: continue
			if which == 2: r.pine(at, h * 1.2, l, k)
			elif which == 1 and a > 0.72:        # what is left of a wall: broken columns
				var stone := Color("d9c6a2").lerp(col, 0.30 - 0.2 * q); for e: Array in [[0.0, 1.0], [h * 0.42, 0.62], [h * 0.84, 0.86]]: var p := at + Vector2(e[0], 0); var w := h * 0.15; r.quad(p + Vector2(-w, -h * e[1]), p + Vector2(0, -h * e[1] - w), p, p + Vector2(-w, 0), stone, stone, stone, stone); r.quad(p + Vector2(0, -h * e[1] - w), p + Vector2(w, -h * e[1]), p + Vector2(w, 0), p, stone.darkened(0.25), stone.darkened(0.25), stone.darkened(0.25), stone.darkened(0.25))
			elif a > 0.30 and r.has_method("tree"): r.call("tree", at, h, l, k)
			else: r.shrub(at - Vector2(0, 2), h * 0.24, l.lerp(k, 0.4))
	r.done(); lands[key] = r.mesh; r.free(); return lands[key]


## Grass, or snow, close to the eye. Its lower edge is at 0.
static func _near(which: int, half: float) -> Mesh:
	var key := ["near", which, half]
	if lands.has(key): return lands[key]
	var r := Relief.new(); var c := Color(LANDS[which][7]); var edge := func(x: float) -> float: return -5.0 - 1.8 * sin(x * 0.035 + which)
	r.land(edge, -half, half, 6, c.lightened(0.06), c.darkened(0.2), Color(1, 1, 0.9, 0.18), 9.0)
	for i in int(half * 2.0 / 9.0):
		if Pal.hash1(floorf(i / 4.0) * 3.1 + which) < 0.40: continue
		var x := -half + i * 9.0 + 6.0 * Pal.hash1(i * 1.3); var y: float = edge.call(x) + 1.5; var h := 3.0 + 6.0 * Pal.hash1(i * 2.9); r.flat(Vector2(x - 1.0, y), Vector2(x + 1.0, y), Vector2(x + 6.0 * (Pal.hash1(i * 4.1) - 0.45), y - h), c.lightened(0.05))
	r.done(); lands[key] = r.mesh; r.free(); return lands[key]


## What they stand on: grass, dry earth or snow, with a road over it.
class Floor extends Art:
	var pic: RaidPic; var half := 300.0
	func _draw() -> void:
		var a := Color(RaidPic.LANDS[pic.land][5]); var b := Color(RaidPic.LANDS[pic.land][6]); var road: Color = [Color("d9bd88"), Color("e3c18c"), Color("cdd8e8")][pic.land]
		draw_polygon(PackedVector2Array([Vector2(-half, 0), Vector2(half, 0), Vector2(half, 60), Vector2(-half, 60)]), PackedColorArray([a, a, b, b])); box(-half, 0, half * 2, 1.0, a.lightened(0.4)); box(-half, 3.4, half * 2, 11, road.darkened(0.16)); box(-half, 3.4, half * 2, 8.6, road)
		for i in int(half / 5.0): var x := -half + i * 10.0 + 8.0 * Pal.hash1(i * 2.3); var y := 4.6 + 6.0 * Pal.hash1(i * 5.1); box(x, y, 3.0 + 6.0 * Pal.hash1(i * 6.1), 0.9, road.darkened(0.14) if i % 2 else road.lightened(0.25)); if i % 3 == 0: line(x, 2.4, x + 1.5 * (Pal.hash1(i * 3.7) - 0.5), -2.0 - 2.4 * Pal.hash1(i * 7.1), b.lerp(a, 0.4), 1.0)
