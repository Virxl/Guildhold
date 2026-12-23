class_name RaidPic extends Control
## A target in its own country at sundown: large on top of the Raid page, small on the posters and on the card after a raid.
## The picture is painted once, at twice the size it has on the screen, and again only when something in it changes. Only the smoke and the riders move.
## words is room kept dark on the left for the name, foot is what lies over its lower edge. A target you have not reached is only a shape.

const TALL := 200.0        # everything is measured for a picture this tall, and grows with it
const SPAN := {train = Vector2(-84, 98), bank = Vector2(-60, 62), coach = Vector2(-108, 44), bridge = Vector2(-124, 124), boat = Vector2(-90, 106), mine = Vector2(-80, 82)}        # how far each reaches to the left and right
const TOPS := {train = 62.0, bank = 86.0, coach = 58.0, bridge = 104.0, boat = 95.0, mine = 109.0}
const SMOKE := {train = [Vector2(-56, -50), 58, 96], bridge = [Vector2(-42, -75), 38, 64], boat = [Vector2(-38, -90), 46, 80], mine = [Vector2(-34, -44), 26, 46]}
const HAZE: Array[Color] = [Color("b06a52"), Color("b65f3e"), Color("8f6272")]
const TOP: Array[Color] = [Color("a8794c"), Color("b0693f"), Color("8a6a52")]
const LOW: Array[Color] = [Color("4e2f22"), Color("55281d"), Color("3f2c2a")]

static var lands := {}        # the meshes, kept because building one takes a moment
static var made_at := -1

var kind := ""; var land := 0; var n := 0; var dark := false; var done := false; var words := 0.0; var foot := 0.0
var view: SubViewport; var root: Node2D; var sky: ColorRect; var dusk: ColorRect; var far: MeshInstance2D; var floor_: Floor; var tower: Tower; var front: MeshInstance2D; var air: Node2D; var veil: Control
var posse: Posse; var gang: Array = []; var built := 0.0; var fitted := []


func _init(w: Dictionary, at: int, z: Vector2, robbed := false, unknown := false, left := 0.0, under := 0.0, riders: Array = []) -> void:
	custom_minimum_size = z; clip_contents = true; mouse_filter = MOUSE_FILTER_IGNORE; kind = w.silhouette; land = ["plains", "desert", "mountains"].find(w.land); n = at; dark = unknown; done = robbed or unknown; words = left; foot = under; gang = riders
	view = SubViewport.new(); view.disable_3d = true; view.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(view); root = Node2D.new(); view.add_child(root)
	sky = ColorRect.new(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/vista.gdshader"); m.set_shader_parameter("motion", 0.0); m.set_shader_parameter("land", float(land)); sky.material = m; root.add_child(sky); dusk = ColorRect.new(); dusk.color = Color(0.07, 0.04, 0.07, 0.62); dusk.visible = dark; root.add_child(dusk)
	far = MeshInstance2D.new(); root.add_child(far); floor_ = Floor.new(); floor_.pic = self; root.add_child(floor_)
	tower = Tower.new(); tower.unit = 0.56; tower.close = true; root.add_child(tower); front = MeshInstance2D.new(); root.add_child(front)
	air = Node2D.new(); add_child(air); if not gang.is_empty(): posse = Posse.new(self); add_child(posse)
	veil = Control.new(); veil.set_anchors_preset(PRESET_FULL_RECT); veil.mouse_filter = MOUSE_FILTER_IGNORE; veil.draw.connect(_veil); add_child(veil); resized.connect(_fit)


func _ready() -> void: put(built); tower.hoist.visible = false; if dark: tower.lamps.visible = false; tower.modulate = Color("170e10")
func _enter_tree() -> void: _fit.call_deferred()


## What the gang has brought so far stands beside the target, and more of them come as you get stronger.
func put(ready_: float) -> void:
	built = ready_; if tower.lamps == null: return
	var was := [tower.shape, tower.built, tower.finished, tower.lamps.get_child_count() > 0]; tower.show_state(kind, 1.0 if done else ready_, 0, done and not dark, n); if was != [tower.shape, tower.built, tower.finished, true]: _paint()
	if posse: posse.put(ready_)


func _paint() -> void: view.render_target_update_mode = SubViewport.UPDATE_ONCE; queue_redraw()


func _fit() -> void:
	if not is_inside_tree(): return
	var z := size.max(custom_minimum_size); var dense := maxf(0.5, get_window().content_scale_factor); var now := [z, dense]
	if now == fitted: return
	var tall := z.y - foot; var h := tall / TALL; var half := ceilf(z.x / 2.0 / h / 60.0) * 60.0; var key := [land, n % 12, half, 3.5 if words > 0.0 else 7.0]
	if not lands.has(key):        # new land takes a few milliseconds: one a frame, so that twelve posters do not hold up the game
		if made_at == Engine.get_process_frames(): if not get_tree().process_frame.is_connected(_fit): get_tree().process_frame.connect(_fit, CONNECT_ONE_SHOT)
		if made_at == Engine.get_process_frames(): return
		made_at = Engine.get_process_frames()
	fitted = now; var over := dense * minf(2.0, 4000.0 / (z.x * dense)); view.size = Vector2i((z * over).ceil()); root.scale = Vector2.ONE * over
	var y := roundf(tall * (0.875 if z.y > 170.0 else 0.86)); var room := z.x - words        # y is the ground
	var u := 265.0 / y; sky.size = Vector2(z.x, y + 4.0); dusk.size = sky.size; var m := sky.material as ShaderMaterial; m.set_shader_parameter("size", sky.size * u); m.set_shader_parameter("origin", Vector2(300, 142)); m.set_shader_parameter("moon", Vector2(300, 142) + Vector2(words + room * (0.30 if words > 0.0 else 0.18 + 0.66 * Pal.hash1(n % 12 * 3.7 + 1.0)), y * (0.44 if words > 0.0 else 0.40 + 0.16 * Pal.hash1(n % 12 * 5.3))) * u)
	for q in [far, floor_, front]: q.position = Vector2(z.x / 2, y); q.scale = Vector2.ONE * h
	far.mesh = _land(key[0], key[1], key[2], key[3]); front.mesh = _near(land, half, words > 0.0); front.position.y = tall
	var s: Vector2 = SPAN[kind]; var gear := 0.0 if done else 62.0; var from := maxf(6.0, words - (14.0 if gang.is_empty() else -46.0)); var k := minf(3.1 * h, minf((z.x - from - 14.0) / (s.y - s.x + gear), (y - 10.0 * h) / (TOPS[kind] + 3.0)))
	tower.scale = Vector2(k, k); tower.position = Vector2(from + (z.x - from - (s.y - s.x + gear) * k) * (0.5 if words == 0.0 else 0.62) - s.x * k, y); floor_.half = half; floor_.k = k / h; floor_.x = (tower.position.x - z.x / 2) / h; floor_.queue_redraw()
	for c in air.get_children(): c.queue_free()
	if SMOKE.has(kind) and not dark: var p: Array = SMOKE[kind]; var b := Pal.plume(p[0], p[1], p[2], Color(0.99, 0.90, 0.84, 0.95)); air.position = tower.position; air.scale = tower.scale; air.add_child(b)
	if dark: far.modulate = Color("40303a"); floor_.modulate = Color("2c2024"); front.modulate = Color("3a2a2c")
	if posse: posse.fit(z, Vector2(words - 44.0, tall - 13.0 * h), minf(h, 1.12), over)
	_paint(); veil.queue_redraw()


func _draw() -> void: draw_texture_rect(view.get_texture(), Rect2(Vector2.ZERO, size), false)
func _veil() -> void:
	var z := size; var c := Color(0.085, 0.042, 0.038); var strip := func(r: Rect2, a: Color, b: Color, down: bool) -> void: veil.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, a, b, b] if down else [a, b, b, a]))
	if words > 0.0:
		var stops := [[0.0, 0.92], [0.50, 0.86], [0.78, 0.58], [0.98, 0.22], [1.16, 0.0]]        # soft enough that no edge shows
		for i in stops.size() - 1: strip.call(Rect2(words * stops[i][0], 0, words * (stops[i + 1][0] - stops[i][0]), z.y), Color(c, stops[i][1]), Color(c, stops[i + 1][1]), false)
	if foot > 0.0: strip.call(Rect2(0, z.y - foot - 26, z.x, 26), Color(c, 0.0), Color(c, 0.86), true); veil.draw_rect(Rect2(0, z.y - foot, z.x, foot), Color(c, 0.90))
	else: strip.call(Rect2(0, z.y - 14, z.x, 14), Color(c, 0.0), Color(c, 0.45), true)


# ---- the land

static func _noise(at: int, wide: float, ridged: bool) -> FastNoiseLite:
	var z := FastNoiseLite.new(); z.seed = at; z.frequency = wide; z.noise_type = FastNoiseLite.TYPE_SIMPLEX if ridged else FastNoiseLite.TYPE_SIMPLEX_SMOOTH; z.fractal_octaves = 5 if ridged else 3; z.fractal_type = FastNoiseLite.FRACTAL_RIDGED if ridged else FastNoiseLite.FRACTAL_FBM; return z


## Two ranges of rock, or real mountains, and the scrub in front of them. The ground is at 0.
static func _land(which: int, i: int, half: float, step: float) -> Mesh:
	var key := [which, i, half, step]
	if lands.has(key): return lands[key]
	var z := _noise(11 + i * 7, 0.0058, true); var s := _noise(40 + i * 3, 0.0044, false); var haze := HAZE[which]; var warm := haze.lerp(Color("f0a070"), 0.45); var r := Relief.new(); var tall := [70.0, 104.0, 128.0][which] as float
	var fog := func(y: float, h: float, c: Color, a: float) -> void: r.quad(Vector2(-half, y - h), Vector2(half, y - h), Vector2(half, y), Vector2(-half, y), Color(c, 0.0), Color(c, 0.0), Color(c, a), Color(c, a))
	var mesa := func(x: float, from: float, base: float, h: float, wide: float) -> float: var q := z.get_noise_1d(x * wide + from) * 0.5 + s.get_noise_1d(x * wide * 0.9 + from * 2.0); return base - h * (0.10 + 0.52 * smoothstep(0.02, 0.09, q) + 0.38 * smoothstep(0.20, 0.25, q)) + 1.4 * z.get_noise_1d(x * 9.0)
	if which == 2:
		r.peaks(func(x: float) -> float: return -20.0 - tall * (0.46 + 0.62 * z.get_noise_1d(x * 0.62 + 900.0)), -half, half, 4, warm.lightened(0.12), haze.lerp(warm, 0.3), warm, -20.0 - tall * 0.60, s, step); fog.call(4.0, 60.0, warm.lightened(0.2), 0.55)
		r.peaks(func(x: float) -> float: return -10.0 - tall * 0.60 * (0.36 + 0.70 * z.get_noise_1d(x)), -half, half, 8, haze.lightened(0.06), haze.darkened(0.30), haze, -10.0 - tall * 0.52, s, step); fog.call(6.0, 44.0, haze.lightened(0.22), 0.55)
	else:
		r.strata = 0.10; r.peaks(func(x: float) -> float: return mesa.call(x, 900.0, -14.0, tall, 0.70), -half, half, 4, warm.lightened(0.10), haze.lerp(warm, 0.35), warm.lightened(0.08), 0.0, s, step); fog.call(4.0, 54.0, warm.lightened(0.25), 0.50)
		r.strata = 0.20; r.peaks(func(x: float) -> float: return mesa.call(x, 300.0, -6.0, tall * 0.72, 1.0), -half, half, 8, haze.lightened(0.10), haze.darkened(0.30), haze.darkened(0.05), 0.0, s, step); fog.call(6.0, 40.0, haze.lightened(0.28), 0.50)
	for q in 2:
		var base := [-11.0, -4.0][q] as float; var edge := func(x: float) -> float: return base + 7.0 * s.get_noise_1d(x * 1.8 + 700.0 * (q + 1))
		var col := haze.darkened([0.42, 0.56][q]); r.land(edge, -half, half, 12, col, col.darkened(0.15), Color(haze.lightened(0.35), 0.35 if q == 0 else 0.0), 8.0); var gap := [11.0, 17.0][q] as float
		for j in int(half * 2.0 / gap):
			var x := -half + (j + 0.9 * Pal.hash1(j * 5.3 + q + i)) * gap; var a := Pal.hash1(j * 1.9 + q + i * 0.3); var b := Pal.hash1(j * 9.1 + q * 3 + i); var y: float = edge.call(x)
			if which == 2: r.pine(Vector2(x, y + 2), [13.0, 24.0][q] * (0.62 + 0.72 * b), col.lightened(0.10), col.darkened(0.12))
			elif a > 0.88: r.cactus(Vector2(x, y + 2), [12.0, 24.0][q] * (0.7 + 0.7 * b), col.lightened(0.10), col.darkened(0.14))
			elif a < 0.44: r.shrub(Vector2(x, y + 1), [2.4, 4.2][q] * (0.7 + 0.8 * b), col.lightened(0.06 * a))
	r.done(); lands[key] = r.mesh; r.free(); return lands[key]


## The dark ground close to the eye, higher on the left when the riders stand on it. Its lower edge is at 0.
static func _near(which: int, half: float, rise: bool) -> Mesh:
	var key := ["near", which, half, rise]
	if lands.has(key): return lands[key]
	var r := Relief.new(); var c := Color("2a1512").lerp(HAZE[which], 0.05)
	var edge := func(x: float) -> float: return -7.0 - (13.0 * smoothstep(half * 0.12, -half * 0.42, x) if rise else 0.0) - 1.6 * sin(x * 0.035 + which)
	r.land(edge, -half, half, 6, c.lightened(0.05), c.darkened(0.2), Color(HAZE[which], 0.30), 9.0)
	for i in int(half * 2.0 / 9.0):
		if Pal.hash1(floorf(i / 4.0) * 3.1 + which) < 0.40: continue
		var x := -half + i * 9.0 + 6.0 * Pal.hash1(i * 1.3); var y: float = edge.call(x) + 1.5; var h := 5.0 + 9.0 * Pal.hash1(i * 2.9); r.flat(Vector2(x - 1.0, y), Vector2(x + 1.0, y), Vector2(x + 6.0 * (Pal.hash1(i * 4.1) - 0.45), y - h), c.lightened(0.03))
	r.done(); lands[key] = r.mesh; r.free(); return lands[key]


## What the target stands on: a road, a railway line, a river, or the two sides of a dry valley.
class Floor extends Art:
	var pic: RaidPic; var half := 300.0; var k := 1.0; var x := 0.0
	func _draw() -> void:
		var a := RaidPic.TOP[pic.land]; var b := RaidPic.LOW[pic.land]; var kind := pic.kind; var wet := kind == "boat"; var hi := a; var lo := b if not wet else Color("33363e")
		draw_polygon(PackedVector2Array([Vector2(-half, 0), Vector2(half, 0), Vector2(half, 60), Vector2(-half, 60)]), PackedColorArray([hi, hi, lo, lo])); box(-half, 0, half * 2, 1.0, hi.lightened(0.34))
		if wet:
			draw_polygon(PackedVector2Array([Vector2(-half, 0), Vector2(half, 0), Vector2(half, 60), Vector2(-half, 60)]), PackedColorArray([Color("4d5a62"), Color("4d5a62"), lo, lo])); box(-half, -9.0 * k, half * 2, 15.0 * k, Color("4d5a62")); box(-half, -9.0 * k, half * 2, 0.8, Color("c98a6a"))
			for i in int(half / 3.0): var px := -half + 6.0 * i + 5.0 * Pal.hash1(i * 3.1); var py := -7.0 * k + (22.0 + 7.0 * k) * Pal.hash1(i * 7.7); line(px, py, px + 9.0 + 16.0 * Pal.hash1(i * 1.7), py, Color("f0a877", 0.20 + 0.45 * Pal.hash1(i * 5.3)), 0.9)
			return
		if kind == "bridge":        # the ground goes on at the height of the rails, out to both sides
			for side: float in [-1, 1]:
				var from := x + side * 116.0 * k; var to := side * half; var y := -43.0 * k; var c := Color("7a4838") if side < 0 else Color("6f4236")
				poly([from, y, to, y, to, 4, from + side * 16 * k, 4], c); poly([from, y, to, y, to, y + 5, from + side * 3, y + 5], c.lightened(0.18)); for i in 3: box(minf(from + side * 10, to), y + 16 + i * 17, absf(to - from) - 10, 1.4, c.darkened(0.14))
				_track(minf(from, to), maxf(from, to), -43.6 * k)
			_stones(a); return
		if kind == "train": poly([-half, 0, half, 0, half, 7 * k, -half, 7 * k], a.darkened(0.16)); _track(-half, half, 0.0)
		else:
			for q: Array in [[7.0, 2.2], [14.0, 2.6]]: box(-half, q[0], half * 2, q[1], a.darkened(0.18)); box(-half, q[0] + q[1], half * 2, 0.7, a.lightened(0.16))
		_stones(a)
	func _track(from: float, to: float, y: float) -> void:
		var i := from
		while i < to: box(i, y - 0.4 * k, 5.4 * k, 2.8 * k, Color("4c3123")); i += 9.0 * k
		box(from, y - 1.6 * k, to - from, 1.6 * k, Color("6d6568")); box(from, y - 1.6 * k, to - from, 0.5 * k, Color("c9b8ac"))
	func _stones(a: Color) -> void:
		for i in int(half / 5.0): var px := -half + i * 10.0 + 8.0 * Pal.hash1(i * 2.3); var py := 4.0 + 20.0 * Pal.hash1(i * 5.1); dot(px, py, 0.7 + 1.1 * Pal.hash1(i * 8.3), a.darkened(0.30)); line(px + 4, py - 2, px + 9 + 8 * Pal.hash1(i * 6.1), py - 2, a.lightened(0.10) if i % 2 else a.darkened(0.14), 0.8)


## The riders in front, dark against the light: you first, and one more for every third you are ready.
class Posse extends TextureRect:
	const MOST := 3
	var pic: RaidPic; var view := SubViewport.new(); var root := Node2D.new(); var mounts: Array[Mount] = []; var t := 0.0; var place := Vector2.ZERO; var k := 1.0; var shown := -1; var moves := true
	func _init(p: RaidPic) -> void:
		pic = p; mouse_filter = MOUSE_FILTER_IGNORE; expand_mode = EXPAND_IGNORE_SIZE; view.disable_3d = true; view.transparent_bg = true; view.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(view); view.add_child(root); texture = view.get_texture(); var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA; material = m
		for i in range(mini(MOST, pic.gang.size()) - 1, -1, -1):
			var g: Dictionary = pic.gang[i]; var h := Mount.new().make(i, 1.7, (g.cloak as Color).lerp(Color("a8452f"), 0.25)); var q := Person.new().setup("", g.cloak, g.flame, i, g.get("look", {})); h.add_child(q); h.seat(q, 1.7); q.get_child(0).visible = false; q.lamp.visible = false; q.pose("reins", 0.0, true); h.modulate = Color(0.50, 0.36, 0.34); h.visible = false; root.add_child(h); mounts.push_front(h)
	func fit(z: Vector2, at: Vector2, scale_: float, over: float) -> void: size = Vector2(minf(420.0 * scale_, z.x), z.y - pic.foot); position = Vector2(at.x - 170.0 * scale_, 0); place = Vector2(170.0, at.y / scale_); k = scale_; view.size = Vector2i((size * over).ceil()); root.scale = Vector2.ONE * over * scale_; _stand(); view.render_target_update_mode = SubViewport.UPDATE_ONCE
	func _x(i: int) -> float: return place.x + [96.0, 46.0, -2.0][i]
	func _stand() -> void: for i in mounts.size(): mounts[i].position = Vector2(_x(i), place.y + [0.0, -2.5, 1.0][i]); mounts[i].goal = _x(i); mounts[i].step(0.0)
	func put(share: float) -> void:
		var want := clampi(1 + int(share * 3.0), 1, mounts.size())
		if want == shown: return
		for i in mounts.size():
			if i < want and not mounts[i].visible and shown >= 0 and moves: mounts[i].position.x = -60.0; mounts[i].go(_x(i), 190.0)        # one more comes riding in
			mounts[i].visible = i < want
		shown = want; view.render_target_update_mode = SubViewport.UPDATE_ONCE
	func _process(d: float) -> void:
		if not moves or not is_visible_in_tree(): return
		t += d; if t < 0.045: return
		for m in mounts: if m.visible: m.step(t); m.rider.pose("reins" if m.run > 0.1 else "stand", t, true)
		t = 0.0; view.render_target_update_mode = SubViewport.UPDATE_ONCE
