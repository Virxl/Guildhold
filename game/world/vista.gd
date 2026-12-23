class_name Vista extends World
## The full window: a hideout in three steps up a hillside, this week's target by the road, a wall of dust, and the towns you have helped on the horizon.
## Measured in units of a 1280 by 720 picture. Sky and land run on past every edge, so any window shape is filled.

const X0 := -420.0
const X1 := 1900.0
const SIZE := Vector2(1280, 720)
const ROWS: Array[float] = [604.0, 526.0, 448.0]       # the road, and the two steps above it
const FIRST: Array[int] = [0, 7, 14, 20]
var far: Node2D
var hill: Hill
var town2: Town
var beacons: Node2D
var glowlight: Node2D
var layers: Array = []            # [node, how much it moves with the camera]
var cam := 0.0
var cam_to := 0.0
var land_n := -1
var trees: Array[Node2D] = []
var mists: Array[ColorRect] = []
var view_px := Vector2i(1280, 720)
var back_pic: Sprite2D
var dark_pic: Sprite2D
var flies: CPUParticles2D
var beckon: Sprite2D
var plot: Plot
var plot_k := -1
var nudge: Nudge
var banner: Banner
var shown := []
var bubble: Bubble
var rooks: Rooks
var near: Near


func setup(_width: float) -> void:
	W = 1500.0; tower_x = 800.0; ground = 604.0; base = 592.0; ts = 2.25; ps = 1.60; front0 = tower_x + 190.0
	back_pic = _canvas(); far = Node2D.new(); slow[0].add_child(far)
	sky = _shade("vista", Vector2(-600, -1760), Vector2(2700, 2380)); (sky.material as ShaderMaterial).set_shader_parameter("origin", sky.position); far.add_child(sky)
	town2 = Town.new(); town2.position = Vector2(tower_x + 262, 548); town2.scale = Vector2.ONE * 1.02; add_child(town2); town = Town.new(); town.position = Vector2(tower_x + 214, ground - 4); town.scale = Vector2.ONE * 1.5; add_child(town)
	rooks = Rooks.new(); add_child(rooks); hill = Hill.new(); add_child(hill); glowlight = Node2D.new(); add_child(glowlight)
	dark_pic = _canvas(); dark = _shade("dark", Vector2.ZERO, Vector2(X1 - X0, 2420)); dark.position = Vector2(X0, -1700); (dark.material as ShaderMaterial).set_shader_parameter("tall", 1.0); slow[1].add_child(dark)
	yard_back = Node2D.new(); add_child(yard_back); yard_front = Node2D.new(); add_child(yard_front)
	add_child(Pal.shadow(Vector2(tower_x, base + 2), 330, 24, 0.75)); tower = Tower.new(); tower.position = Vector2(tower_x, base); tower.scale = Vector2.ONE * ts; tower.unit = 0.56; add_child(tower)
	folk = Node2D.new(); add_child(folk); fx = Node2D.new(); add_child(fx)
	flies = _motes(16, 7.0, Vector2(560, 60), Vector2(3, 10), 0.9, 1.7, [Color(0.85, 1.0, 0.55, 0), Color(0.85, 1.0, 0.55, 0.75), Color(0.85, 1.0, 0.55, 0)]); flies.position = Vector2(420, 560); flies.spread = 180; flies.gravity = Vector2(0, -0.6); fx.add_child(flies)
	beckon = Pal.glow(slot(0) + Vector2(0, -14), 58, Pal.EMBER, 0.0); fx.add_child(beckon)
	plot = Plot.new(); plot.visible = false; var sites := Node2D.new(); add_child(sites); move_child(sites, tower.get_index()); sites.add_child(plot); banner = Banner.new(); banner.position = Vector2(1066, ground - 1); banner.visible = false; var signs := Node2D.new(); add_child(signs); move_child(signs, folk.get_index()); signs.add_child(banner); nudge = Nudge.new(); nudge.visible = false; fx.add_child(nudge); bubble = Bubble.new(); bubble.visible = false; fx.add_child(bubble)
	near = Near.new(); add_child(near)
	layers = [[town2, 0.92], [town, 1.0], [hill, 1.0], [glowlight, 1.0], [yard_back, 1.0], [yard_front, 1.0], [sites, 1.0], [signs, 1.0], [tower, 1.0], [folk, 1.0], [fx, 1.0], [near, 1.25]]
	for l: Array in layers: l.append((l[0] as Node2D).position.x)
	set_front(front0); set_lit(0.0)


func _motes(n: int, life: float, box: Vector2, v: Vector2, s0: float, s1: float, cols: Array) -> CPUParticles2D:
	var e := CPUParticles2D.new(); e.amount = n; e.lifetime = life; e.preprocess = life; e.spread = 26; e.initial_velocity_min = v.x; e.initial_velocity_max = v.y; e.scale_amount_min = s0; e.scale_amount_max = s1; e.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; e.emission_rect_extents = box
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0, 0.5, 1]); g.colors = PackedColorArray(cols); e.color_ramp = g; return e


## A small picture of its own, redrawn a few times a second: see World._slow.
func _canvas() -> Sprite2D:
	var v := SubViewport.new(); v.transparent_bg = true; v.disable_3d = true; v.size = view_px; v.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(v); slow.append(v)
	var pic := Sprite2D.new(); pic.texture = v.get_texture(); pic.centered = false; pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA; pic.material = m; add_child(pic); return pic


## The part of the world the window shows, and how many pixels it covers.
var frame := Rect2(0, 0, 1280, 720)
var frame_px := Vector2i(1280, 720)
var lens := Rect2(0, 0, 1280, 720)        # what the camera shows of it; the same, unless a raid goes on
func fit(seen: Rect2, px: Vector2i) -> void:
	var still := lens == frame; frame = seen; frame_px = px; if still: lens = frame
	_aim()


## The camera of a raid. It stays on the land, and never looks under the road.
func look(at: Vector2, zoom: float) -> void:
	var z := frame.size / zoom; lens = Rect2(Vector2(clampf(at.x - z.x / 2, X0 + 10.0, X1 - 10.0 - z.x), minf(at.y - z.y / 2, frame.end.y - z.y)), z) if zoom > 1.0005 else frame; near.right.visible = lens == frame; tower.close = zoom > 1.15; _aim()
func middle() -> Vector2: return frame.get_center()


## The sky and the far hills come nearer more slowly than what stands on the road, and pass by more slowly.
func _aim() -> void:
	var view := Rect2(lens.position + _jolt(), lens.size)
	var s := frame.size.x / view.size.x; var sf := lerpf(1.0, s, 0.55); var z := frame.size / sf; var x := frame.get_center().x + (view.get_center().x - frame.get_center().x) * 0.45; var back := Rect2(Vector2(x - z.x / 2, 600.0 - z.y * (600.0 - view.position.y) / view.size.y), z)
	if is_inside_tree(): get_viewport().canvas_transform = Transform2D(0.0, Vector2.ONE * s, 0.0, (frame.position - view.position * s) * scale + position * (1.0 - s))
	for i in 2:
		var v := slow[i]; var px := (Vector2(frame_px) * (1.0 if i == 0 else 0.5)).ceil().max(Vector2(8, 8)); if v.size != Vector2i(px): v.size = Vector2i(px)
		var r := back if i == 0 else view; var k := px / r.size; v.canvas_transform = Transform2D(0.0, k, 0.0, -r.position * k); var pic: Sprite2D = [back_pic, dark_pic][i]; pic.position = view.position; pic.scale = view.size / px; v.render_target_update_mode = SubViewport.UPDATE_ONCE


## From a place in the window to the place in the world that is seen there, and back.
func through(p: Vector2) -> Vector2: return lens.position + (p - frame.position) * lens.size / frame.size
func onto(p: Vector2) -> Vector2: return frame.position + (p - lens.position) * frame.size / lens.size


func set_front(v: float) -> void: front = v; (dark.material as ShaderMaterial).set_shader_parameter("front", v - X0 - cam)
func set_lit(v: float) -> void:
	lit = v; var m := sky.material as ShaderMaterial; m.set_shader_parameter("lit", v); m.set_shader_parameter("fire_x", tower_x)
	for t: Town in [town, town2]: t.modulate = Color(0.84, 0.70, 0.68).lerp(Color(1.10, 0.98, 0.88), v)
	town2.modulate = town2.modulate.darkened(0.20)
	yard_front.modulate = Color(1.02, 0.98, 0.95).lerp(Color(1.14, 1.04, 0.95), v); yard_back.modulate = Color(0.98, 0.90, 0.88).lerp(Color(1.08, 0.98, 0.92), v); hill.modulate = Color.WHITE.lerp(Color(1.14, 1.02, 0.95), v)
	if far.has_node("Hills"): (far.get_node("Hills") as Node2D).modulate = Color.WHITE.lerp(Color(1.10, 0.96, 0.92), v)
	for c in glowlight.get_children(): if c.has_meta("fire"): c.modulate.a = 0.34 * v


func set_motion(on: bool) -> void:
	super(on); flies.emitting = on; rooks.go = on
	for m in mists: (m.material as ShaderMaterial).set_shader_parameter("motion", 1.0 if on else 0.0)


# ---- the yard climbs the hill

static func step_of(k: int) -> int: return 0 if k < 7 else (1 if k < 14 else 2)
func slot(k: int) -> Vector2:
	var s := step_of(k); return Vector2([58.0, 62.0, 66.0][s] + (k - FIRST[s]) * [86.0, 86.0, 92.0][s], ROWS[s] - [1.0, 2.0, 2.0][s])
func _row(k: int) -> Node2D: return yard_front if k < 7 else yard_back
func _size(k: int) -> float: return [1.16, 1.12, 1.06][step_of(k)]
func _reach(k: int) -> Vector2: return Vector2(42, 78 if k < 10 else 140)
## Four people work on the steps above the road once there is work up there.
func _floor(i: int) -> float:
	if posts.has(i): var s := step_of(posts[i]); return ground + 3 if s == 0 else ROWS[s] + 3.0
	if i % 3 == 0 and i > 0 and stations.size() > 7: return ROWS[2 if stations.size() > 14 and i % 2 == 0 else 1] + 3.0
	return ground + 3 + (i % 3) * 4.0


## The staked-out ground where the next station can go. k is -1 for none.
func set_plot(k: int, ready_: bool) -> void:
	if k != plot_k:
		plot_k = k; plot.visible = k >= 0
		if k >= 0: plot.position = slot(k); plot.scale = Vector2.ONE * _size(k); if motion: plot.modulate.a = 0.0; create_tween().tween_property(plot, "modulate:a", 1.0, 0.8)
		for i in trees.size(): trees[i].visible = i >= stations.size() and i != k
	if plot.ready_ != ready_: plot.ready_ = ready_; plot.queue_redraw()


## A small arrow over the station worth working on next.
func set_nudge(k: int) -> void:
	nudge.visible = k >= 0 and not playing
	if k >= 0: nudge.position = slot(k) - Vector2(0, [96.0, 100.0, 150.0][step_of(k)]) if k != 0 else slot(0) + Vector2(25, -62)        # over the pick, not the stone


## A small sign over somebody who has something to tell you.
func set_talker(p: Person) -> void: bubble.who = p; bubble.visible = p != null


## The great fire goes out, and the dark comes back over the town.
func go_dark() -> void:
	var s := 3.2 if motion else 0.1
	if not shown.is_empty(): get_tree().create_timer(s * 0.5).timeout.connect(func() -> void: tower.show_state(shown[0], 1.0, shown[1], false, shown[2]))
	var t := create_tween().set_parallel(); t.tween_method(set_lit, 1.0, 0.0, s * 0.8); t.tween_method(set_front, W + 260.0, front0, s).set_trans(Tween.TRANS_SINE)
	for i in 24: t.tween_callback(town.set_lit.bind(23 - i)).set_delay(s * (0.15 + 0.03 * i))


## The great fire already burning, for the title.
func show_lit(on: bool, w: Dictionary, n: int, stage: int) -> void:
	shown = [w.silhouette, stage, n]; tower.show_state(w.silhouette, 1.0 if on else 0.0, stage, false, n);
	(sky.material as ShaderMaterial).set_shader_parameter("moon", Vector2(1150, 366) if on else Vector2(560, 372)); slow[0].render_target_update_mode = SubViewport.UPDATE_ONCE        # leave room for the name
	set_front(W + 260.0 if on else front0); set_lit(1.0 if on else 0.0); town.set_lit(24 if on else 0)


func set_yard(owned: int, instant := false) -> void:
	super(owned, instant); yard_back.move_child(yard_back.get_child(0), 0) if yard_back.get_child_count() > 0 else null
	for k in trees.size(): trees[k].visible = k >= owned and k != plot_k
	if playing: return
	for i in people.size():
		var y := _floor(i); var p := people[i]
		if absf(p.position.y - y) > 40.0 and y < ground: p.position.y = y; _next(p)        # sent up to a new step
		else: p.position.y = y


func _next(p: Person) -> void:
	var i := people.find(p); if i < 0: return
	if posts.has(i) and _floor(i) < ground: p.position.x = clampf(p.position.x, 40, 620); p.z_index = 0
	if _at_post(p): return
	if _floor(i) < ground: p.position.x = clampf(p.position.x, 40, 560)        # home from the road, back onto their own step
	super(p)
	if _floor(i) < ground: 
		if p.job == Person.Job.HAUL: p.set_job(Person.Job.WALK)
		if p.job == Person.Job.WALK: p.goal = randf_range(40, 560)
		p.goal = clampf(p.goal, 40, 560); p.z_index = 0
	p.speed *= 1.25


# ---- the land, different every week

func _scenery(land: int, n: int) -> void:
	if land_n == n: return
	land_n = n; (sky.material as ShaderMaterial).set_shader_parameter("land", float(land)); hill.land = land; hill.plant(); hill.queue_redraw()
	town.warm = 3 if n >= 12 else 0; town.setup(400, n, land); town2.setup(470, n + 50, land); _hills(land, n); _yard_trees(land, n)
	for c in glowlight.get_children(): c.queue_free()
	var g := Pal.glow(Vector2(tower_x, ground), 560, Color("ff9147"), 0.0); g.scale.y *= 0.42; g.set_meta("fire", true); glowlight.add_child(g)
	for x: float in Hill.LAMPS: glowlight.add_child(Pal.glow(Vector2(x + 9, ground - 49), 62, Pal.EMBER, 0.46)); var pool := Pal.glow(Vector2(x + 9, ground + 8), 86, Pal.EMBER, 0.26); pool.scale.y *= 0.24; glowlight.add_child(pool)
	slow[0].render_target_update_mode = SubViewport.UPDATE_ONCE


func _hills(land: int, n: int) -> void:
	if far.has_node("Hills"): var old := far.get_node("Hills"); far.remove_child(old); old.queue_free()
	mists.clear(); var root := Node2D.new(); root.name = "Hills"; far.add_child(root)
	var z := FastNoiseLite.new(); z.seed = 11 + n * 7; z.noise_type = FastNoiseLite.TYPE_SIMPLEX; z.frequency = 0.0042; z.fractal_octaves = 5; z.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var s := FastNoiseLite.new(); s.seed = 40 + n * 3; s.frequency = 0.0032; s.fractal_octaves = 3
	var haze := [Color("b06a52"), Color("b65f3e"), Color("8f6272")][land] as Color; var tall := [104.0, 138.0, 205.0][land] as float
	# far off: flat-topped rock on the plains and in the desert, real peaks in the mountains
	var mesa := func(x: float, seed_: float, foot: float, h: float, wide: float) -> float: var q := z.get_noise_1d(x * wide + seed_) * 0.5 + s.get_noise_1d(x * wide * 0.9 + seed_ * 2.0); return foot - h * (0.10 + 0.52 * smoothstep(0.02, 0.09, q) + 0.38 * smoothstep(0.20, 0.25, q)) + 2.0 * z.get_noise_1d(x * 9.0)
	var a := Relief.new(); var b := Relief.new(); var warm := haze.lerp(Color("f0a070"), 0.45)
	if land == 2:
		a.peaks(func(x: float) -> float: return 414.0 - tall * (0.50 + 0.62 * z.get_noise_1d(x * 0.62 + 900.0)), X0, X1, 470, warm.lightened(0.12), haze.lerp(warm, 0.3), warm, 414.0 - tall * 0.62, s); root.add_child(a.done()); _mist(root, 372, 110, warm.lightened(0.2), 0.45, 4)
		b.peaks(func(x: float) -> float: return 446.0 - tall * 0.74 * (0.40 + 0.70 * z.get_noise_1d(x * 1.0)), X0, X1, 500, haze.lightened(0.06), haze.darkened(0.30), haze, 446.0 - tall * 0.60, s); root.add_child(b.done()); _mist(root, 404, 100, haze.lightened(0.22), 0.55, -6)
	else:
		a.strata = 0.10; a.peaks(func(x: float) -> float: return mesa.call(x, 900.0, 452.0, tall * 0.92, 0.55), X0, X1, 476, warm.lightened(0.10), haze.lerp(warm, 0.35), warm.lightened(0.08), 0.0, s, 4.0); root.add_child(a.done()); _mist(root, 384, 100, warm.lightened(0.25), 0.40, 4)
		b.strata = 0.20; b.peaks(func(x: float) -> float: return mesa.call(x, 300.0, 474.0, tall, 0.85), X0, X1, 500, haze.lightened(0.10), haze.darkened(0.30), haze.darkened(0.05), 0.0, s, 4.0); root.add_child(b.done()); _mist(root, 412, 92, haze.lightened(0.28), 0.45, -6)
	# the ridge the lit road runs along
	var ridge := func(x: float) -> float: return 446.0 + 17.0 * s.get_noise_1d(x * 1.5 + 300.0) - 12.0 * sin(x * 0.0052 + n)
	var c := Relief.new(); c.land(ridge, X0, X1, 540, haze.darkened(0.46), haze.darkened(0.36), Color(haze.lightened(0.35), 0.55))
	for i in 150:
		var x := X0 + i * 15.6 + 10.0 * Pal.hash1(i * 3.1 + n)
		if land == 2: c.pine(Vector2(x, ridge.call(x) + 2), 9.0 + 8.0 * Pal.hash1(i * 7.7 + n), haze.darkened(0.46), haze.darkened(0.60))
		elif i % 3 == 0: c.shrub(Vector2(x, ridge.call(x) + 1), 2.0 + 2.4 * Pal.hash1(i * 7.7 + n), haze.darkened(0.52))
		elif i % 7 == 1: c.cactus(Vector2(x, ridge.call(x) + 2), 9.0 + 7.0 * Pal.hash1(i * 7.7 + n), haze.darkened(0.52), haze.darkened(0.60))
	root.add_child(c.done()); beacons = Node2D.new(); root.add_child(beacons); beacons.set_meta("ridge", ridge); _mist(root, 446, 84, haze.lightened(0.10), 0.50, 7)
	# the near scrub, or forest in the mountains
	for r in 2:
		var y0 := [492.0, 540.0][r] as float; var edge := func(x: float) -> float: return y0 + 16.0 * s.get_noise_1d(x * 2.0 + 700.0 * (r + 1)) + 0.016 * absf(x - 640.0)
		var col := haze.darkened([0.52, 0.64][r])
		var f := Relief.new(); f.land(edge, X0, X1, 640, col, col.darkened(0.2)); var h := [24.0, 40.0][r] as float; var gap_ := [12.0, 17.0][r] as float
		for i in int((X1 - X0) / gap_):
			var x := X0 + (i + Pal.hash1(i * 5.3 + r + n) * 0.9) * gap_; var kind := Pal.hash1(i * 1.9 + r)
			if land < 2:
				if kind > 0.86: f.cactus(Vector2(x, edge.call(x) + 4), h * (0.7 + 0.7 * Pal.hash1(i * 9.1 + r * 3 + n)), col.lightened(0.10), col.darkened(0.14))
				elif kind < 0.42: f.shrub(Vector2(x, edge.call(x) + 2), h * (0.12 + 0.14 * Pal.hash1(i * 9.1 + n)), col.lightened(0.06 * kind))
			else: f.pine(Vector2(x, edge.call(x) + 5), h * (0.62 + 0.72 * Pal.hash1(i * 9.1 + r * 3 + n)), col.lightened(0.12), col.darkened(0.12))
		root.add_child(f.done()); if r == 0: _mist(root, 486, 80, haze, 0.42, -5)
	set_lit(lit); set_road(road_n)


func _mist(root: Node2D, y: float, h: float, c: Color, a: float, speed: float) -> void:
	var m := _shade("mist", Vector2(X0, y), Vector2(X1 - X0, h)); m.color = Color(c, a); (m.material as ShaderMaterial).set_shader_parameter("speed", speed); (m.material as ShaderMaterial).set_shader_parameter("motion", 1.0 if motion else 0.0); root.add_child(m); mists.append(m)


var road_n := 0
var marks: Array[Vector2] = []           # where those towns are, newest first
## Every town that got its money back has its lamps on along the horizon, the newest nearest.
func set_road(count: int) -> void:
	road_n = count
	if beacons == null: return
	marks.clear(); slow[0].render_target_update_mode = SubViewport.UPDATE_ONCE
	for c in beacons.get_children(): c.queue_free()
	var ridge: Callable = beacons.get_meta("ridge"); var shown := mini(count, 24)
	for i in shown:
		var u := float(i) / 24.0; var x := 716.0 - 1080.0 * (1.0 - pow(1.0 - u, 1.6)) if i > 0 else 716.0; var y: float = ridge.call(x); var h := lerpf(17.0, 9.0, u); var k := Relief.new()
		var wall := Color("3a1f1c"); k.quad(Vector2(-h * 0.8, 2), Vector2(h * 0.1, 2), Vector2(h * 0.1, -h * 0.5), Vector2(-h * 0.8, -h * 0.5), wall, wall, wall, wall); k.quad(Vector2(0, 2), Vector2(h * 0.8, 2), Vector2(h * 0.8, -h * 0.8), Vector2(0, -h * 0.8), wall, wall, wall, wall); k.flat(Vector2(-h * 0.9, -h * 0.5), Vector2(h * 0.1, -h * 0.5), Vector2(-h * 0.35, -h * 0.95), wall)
		for q: Vector2 in [Vector2(-0.45, -0.34), Vector2(0.28, -0.56), Vector2(0.56, -0.56), Vector2(0.42, -0.2)]: var m := q * h; var e := h * 0.09; k.quad(m - Vector2(e, e), m + Vector2(e, -e), m + Vector2(e, e), m + Vector2(-e, e), Pal.EMBER, Pal.EMBER, Pal.EMBER, Pal.EMBER)
		k.done(); k.position = Vector2(x, y); marks.append(k.position); beacons.add_child(k); beacons.add_child(Pal.glow(Vector2(x, y - h * 0.4), lerpf(26, 14, u), Color("ffb454"), 0.55))


func _yard_trees(land: int, n: int) -> void:
	for t in trees: t.queue_free()
	trees.clear()
	for k in 20:
		var r := Relief.new(); var col := [Color("6b6a42"), Color("5d6b45"), Color("4f5a4c")][land] as Color; var c := [2, 3, 2][step_of(k)] as int
		for i in c:
			var at := Vector2(-22 + i * 24 + 12 * Pal.hash1(k * 3.3 + i + n), 3); var big := Pal.hash1(k * 5.1 + i * 7.0 + n)
			if land == 2: r.pine(at, (44.0 + 34.0 * big) * [0.72, 1.0, 1.06][step_of(k)], col, col.darkened(0.36))
			elif (k + i) % 3 == 0: r.cactus(at, (36.0 + 30.0 * big) * [0.8, 1.0, 1.1][step_of(k)], col.lightened(0.10), col.darkened(0.26))
			else: r.shrub(at - Vector2(0, 2), 5.0 + 6.0 * big, col.darkened(0.1 + 0.15 * big))
		r.done(); r.position = slot(k); r.visible = k >= stations.size(); (yard_front if k < 7 else yard_back).add_child(r); (yard_front if k < 7 else yard_back).move_child(r, 0); trees.append(r)


func _process(d: float) -> void:
	super(d)
	if absf(cam - cam_to) > 0.2:
		cam = lerpf(cam, cam_to, 1.0 - exp(-d * 5.0)) if motion else cam_to
		for l: Array in layers: (l[0] as Node2D).position.x = l[2] - cam * l[1]
		far.position.x = -cam * 0.22; set_front(front)
		for v in slow: v.render_target_update_mode = SubViewport.UPDATE_ONCE
	if beckon.modulate.a > 0.0 or beckon.has_meta("on"): beckon.modulate.a = move_toward(beckon.modulate.a, (0.42 + 0.20 * sin(Time.get_ticks_msec() * 0.004)) if beckon.get_meta("on", false) else 0.0, d * 1.5)


## The near ground: three steps held by stone, stairs, the road, the tower's rock and lamp posts.
class Hill extends Art:
	const LAMPS: Array[float] = [-170.0, 640.0, 1010.0, 1330.0]
	var land := 0
	var shrubs: Relief
	## Bushes along the foot of each bank, all in one shape.
	func plant() -> void:
		if shrubs: shrubs.queue_free()
		shrubs = Relief.new(); var col := [Color("6b6540"), Color("6a5f3a"), Color("54604a")][land] as Color
		for q: Array in [[524.0, 566.0, 5.0], [602.0, 650.0, 9.0]]:
			var x := X0; var j := 0
			while x < q[1]: shrubs.shrub(Vector2(x, q[0]), 5.0 + 7.0 * Pal.hash1(j * 2.9 + q[2]), col); x += 16.0 + 46.0 * Pal.hash1(j * 5.7 + q[2]); j += 1
		add_child(shrubs.done())


	func _draw() -> void:
		var top := [Color("a8794c"), Color("b0693f"), Color("8a6a52")][land] as Color; var low := [Color("5c3828"), Color("632f22"), Color("4a3430")][land] as Color
		_step(448, 556, 628, top.darkened(0.20), low.darkened(0.05), 5.0); _step(526, 640, 706, top.darkened(0.10), low, 9.0)
		# the bank of gravel under this week's target
		poly([560, 612, 604, 590, 1030, 590, 1074, 612], Color("6a4636")); poly([560, 612, 604, 590, 800, 590, 780, 612], Color("845a42")); line(604, 590.6, 1030, 590.6, Color("b98560"), 1.6)
		for i in 34: var x := 590.0 + i * 13.6; dot(x + 6 * Pal.hash1(i * 3.1), 596 + 11 * Pal.hash1(i * 7.7), 1.4 + 1.5 * Pal.hash1(i * 1.3), Color("9a6d50").darkened(0.35 * Pal.hash1(i * 5.9)))
		_road(top, low)


	func _step(y: float, x1: float, x2: float, c: Color, low: Color, s: float) -> void:
		var v := PackedVector2Array(); var cols := PackedColorArray(); var x := X0
		while x <= x1: v.append(Vector2(x, y - 1.6 * sin(x * 0.021 + s) - 1.2)); cols.append(c.lightened(0.05)); x += 20.0
		for i in 9: var u := i / 8.0; v.append(Vector2(lerpf(x1, x2, u), y + 82.0 * u * u * (3.0 - 2.0 * u))); cols.append(c.lerp(low, u * 0.7))
		v.append(Vector2(x2, y + 86)); cols.append(low); v.append(Vector2(X0, y + 86)); cols.append(low); draw_polygon(v, cols)
		var lip := v.slice(0, v.size() - 3); var under := PackedVector2Array(); for q in lip: under.append(q + Vector2(0, 4.5))
		draw_polyline(under, Color(0.03, 0.06, 0.11, 0.34), 6.0, true); draw_polyline(lip, c.lerp(Color("867973"), 0.55), 2.6, true)
		_shade_band(y + 26, y + 80, x1 + 6)
		# the wall that holds it
		x = X0
		for r in 2:
			x = X0 - r * 9; var i := 0
			while x < x1 - 8 - r * 6: var w := 15.0 + 11.0 * Pal.hash1(i * 3.7 + s + r); box(x, y + 11 + r * 8.5, w - 1.4, 7.4, Color("695951").darkened(0.12 + 0.26 * Pal.hash1(i * 7.3 + r * 5.0 + s)).lightened(0.05 if r == 0 else 0.0)); x += w; i += 1
		x = X0; var j := 0
		while x < x1: _tuft(x, y - 1, 5.0 + 5.0 * Pal.hash1(j * 3.3 + s), c.lightened(0.10)); x += 9.0 + 25.0 * Pal.hash1(j * 9.9 + s); j += 1
		x = X0; j = 0
		while x < x1 - 10: _tuft(x, y + 13, 4.0 + 4.0 * Pal.hash1(j * 4.3 + s), c.darkened(0.12)); x += 14.0 + 44.0 * Pal.hash1(j * 6.9 + s); j += 1
		# stones and a broken fence between the places to build
		for r: Array in ([[112, 9], [300, 13], [482, 10]] if s < 6.0 else [[106, 12], [364, 9], [538, 14]]): _rocks(r[0], y + 1, r[1])
		var fx0 := 386.0 if s < 6.0 else 190.0
		for i in 5: var fx := fx0 + i * 17.0; line(fx, y + 1, fx + (i % 2) * 1.6, y - 13 + (i % 3) * 1.5, Color("4f4238"), 2.4)
		line(fx0 - 4, y - 9, fx0 + 40, y - 10.5, Color("5d4e41"), 1.8); line(fx0 + 30, y - 5, fx0 + 72, y - 9, Color("4f4238"), 1.8); line(fx0 + 50, y - 10, fx0 + 66, y - 1, Color("4a3d34"), 1.6)
		# stairs down
		for i in 8: var sx := x1 - 34 + i * 6.6; box(sx, y + 1 + i * 9.4, 24, 3.4, Color("9e8b82").darkened(0.05 * i)); box(sx, y + 4.4 + i * 9.4, 24, 6.4, Color("554740"))


	func _shade_band(y0: float, y1: float, x1: float) -> void: draw_polygon(PackedVector2Array([Vector2(X0, y0), Vector2(x1, y0), Vector2(x1 + 40, y1), Vector2(X0, y1)]), PackedColorArray([Color(0.03, 0.06, 0.12, 0.0), Color(0.03, 0.06, 0.12, 0.0), Color(0.03, 0.06, 0.12, 0.36), Color(0.03, 0.06, 0.12, 0.36)]))
	func _rocks(x: float, y: float, h: float) -> void:
		poly([x - h, y, x - h * 0.7, y - h * 0.7, x, y - h, x + h * 0.5, y - h * 0.5, x + h * 0.7, y], Color("6c5c54")); poly([x - h, y, x - h * 0.7, y - h * 0.7, x, y - h, x - h * 0.2, y - h * 0.35], Color("917f76")); poly([x + h * 0.4, y, x + h * 0.7, y - h * 0.45, x + h * 1.2, y - h * 0.4, x + h * 1.5, y], Color("60514a"))
	func _tuft(x: float, y: float, h: float, c: Color) -> void: line(x, y + 1, x - 2.4, y - h, c, 1.2); line(x + 1.5, y + 1, x + 2, y - h * 1.15, c, 1.2); line(x + 3, y + 1, x + 6, y - h * 0.8, c, 1.2)


	func _road(top: Color, low: Color) -> void:
		var y := 602.0; var ground_ := PackedVector2Array([Vector2(X0, y), Vector2(X1, y), Vector2(X1, 760), Vector2(X0, 760)]); draw_polygon(ground_, PackedColorArray([low.lightened(0.10), low.lightened(0.10), Color("17100d"), Color("17100d")]))
		box(X0, y, X1 - X0, 25, top.lightened(0.06)); box(X0, y, X1 - X0, 1.8, top.lightened(0.34)); var x := X0; var i := 0
		for q: Array in [[7.0, 3.2], [17.0, 3.8]]: box(X0, y + q[0], X1 - X0, q[1], top.darkened(0.20)); box(X0, y + q[0] + q[1], X1 - X0, 0.9, top.lightened(0.20))
		while x < X1:
			var r := Pal.hash1(i * 5.1); draw_line(Vector2(x, y + 3 + 20 * r), Vector2(x + 7 + 16 * Pal.hash1(i * 2.3), y + 3 + 20 * r), top.darkened(0.12) if i % 2 == 0 else top.lightened(0.14), 1.1, true)
			if i % 4 == 0: dot(x, y + 4 + 18 * Pal.hash1(i * 8.3), 1.3 + r, top.darkened(0.30))
			x += 9.0 + 14.0 * Pal.hash1(i * 6.1); i += 1
		x = X0; i = 0
		while x < X1: _tuft(x, y + 28, 7.0 + 8.0 * Pal.hash1(i * 3.3), top.darkened(0.30)); x += 7.0 + 26.0 * Pal.hash1(i * 9.9); i += 1
		x = X0; i = 0
		while x < X1:
			var fc := [Color("e8b45a"), Color("d97a4a"), Color("ead3a2")][int(Pal.hash1(i * 1.7) * 2.99)] as Color
			for j in 1 + int(4.0 * Pal.hash1(i * 6.1)): var q := Vector2(x + 26.0 * Pal.hash1(i * 3.9 + j * 5.0), y + 36 + 34 * Pal.hash1(i * 2.7 + j * 3.0)); line(q.x, q.y, q.x - 1, q.y + 5, top.darkened(0.35), 0.9); dot(q.x, q.y, 0.9 + 0.7 * Pal.hash1(i + j * 2.2), fc.darkened(0.15))
			x += 40.0 + 190.0 * Pal.hash1(i * 4.4); i += 1
		for lx: float in LAMPS: line(lx, y + 2, lx, y - 58, Color("302b28"), 3.0); line(lx, y - 56, lx + 10, y - 56, Color("302b28"), 2.2); box(lx + 5.5, y - 53, 7, 9, Pal.EMBER.lightened(0.2)); box(lx + 4.5, y - 55, 9, 2.4, Color("302b28")); box(lx + 4.5, y - 44.4, 9, 2, Color("302b28"))


## Dark shapes close to the eye, to give the picture depth.
class Near extends Relief:
	var right := Relief.new()        # out of the way when a raid comes past the town
	func _init() -> void:
		var c0 := Color("1c0e0d"); var c1 := Color("261311"); var c2 := Color("371d18"); var edge := func(x: float) -> float: return 700.0 - 46.0 * pow(clampf(absf(x - 640.0) / 700.0, 0.0, 1.6), 2.2) + 4.0 * sin(x * 0.03)
		var back := func(x: float) -> float: return edge.call(x) - 15.0 - 6.0 * sin(x * 0.011 + 2.0)
		land(back, X0, X1, 780, c2, c1)
		for i in 90: var x := X0 + i * 26.0 + 20.0 * Pal.hash1(i * 7.3); var y: float = back.call(x) + 2; var h := 6.0 + 12.0 * Pal.hash1(i * 3.7); for j in 3: flat(Vector2(x + j * 3 - 1.2, y), Vector2(x + j * 3 + 1.2, y), Vector2(x + j * 5 - 4, y - h * (0.7 + 0.3 * (j % 2))), c2)
		land(edge, X0, X1, 780, c1, c0)
		for i in 210:
			if Pal.hash1(floorf(i / 4.0) * 3.1) < 0.42: continue
			var x := X0 + i * 11.0 + 7.0 * Pal.hash1(i * 1.3); var y: float = edge.call(x) + 3; var h := 9.0 + 20.0 * Pal.hash1(i * 2.9); var l := 9.0 * (Pal.hash1(i * 4.1) - 0.45); flat(Vector2(x - 1.7, y), Vector2(x + 1.7, y), Vector2(x + l, y - h), c1)
		for q: Array in [[-128, 300], [-230, 380]]: cactus(Vector2(q[0], 740), q[1], c1, c0)
		done()
		for q: Array in [[1424, 330], [1540, 300]]: right.cactus(Vector2(q[0], 740), q[1], c1, c0)
		add_child(right.done())


## Four stakes, a rope and a small sign: room for one more station.
class Plot extends Art:
	var ready_ := false
	func _draw() -> void:
		var rope := Color("c9b48a") if not ready_ else Color("f1ddb0"); poly([-29, -1, -24, -13, 25, -13, 30, -1], Color("4b4438", 0.75)); poly([-22, -3, -19, -11, 20, -11, 23, -3], Color("5c5242", 0.8))
		for x: Array in [[-24, -13, 12], [25, -13, 12]]: line(x[0], x[1], x[0], x[1] - x[2], Pal.WOOD, 2.6); line(x[0] - 0.6, x[1], x[0] - 0.6, x[1] - x[2], Pal.WOOD_L, 1.0)
		line(-24, -22, 0, -19, rope, 1.0); line(0, -19, 25, -22, rope, 1.0); line(-29, -12, -24, -22, rope, 1.0); line(30, -12, 25, -22, rope, 1.0)
		for x in [-29, 30]: line(x, 0, x, -15, Pal.WOOD, 3.2); line(x - 0.8, 0, x - 0.8, -15, Pal.WOOD_L, 1.1)
		line(-29, -12, 0, -8.5, rope, 1.1); line(0, -8.5, 30, -12, rope, 1.1)
		line(0, 0, 0, -30, Pal.WOOD, 2.8); line(-0.8, 0, -0.8, -30, Pal.WOOD_L, 1.0); poly([-11, -40, 10, -41, 11, -28, -10, -27], Color("3a2c22")); poly([-9.8, -38.8, 9, -39.8, 9.8, -29.2, -9, -28.2], Color("a08058") if not ready_ else Color("c79f69")); line(-3.8, -34, 3.8, -34.2, Color("3a2c22"), 1.8); line(0, -37.8, 0, -30.4, Color("3a2c22"), 1.8)


## Five buzzards cross the sky now and then.
class Rooks extends Node2D:
	var go := true; var t := 70.0
	func _process(d: float) -> void:
		visible = go and t > 95.0
		if go: t += d
		if t > 95.0 + 46.0: t = 0.0
		if visible: queue_redraw()
	func _draw() -> void:
		var u := (t - 95.0) / 46.0; var x := lerpf(-460.0, 1500.0, u); var y := 252.0 + 40.0 * sin(u * 5.0)
		for i in 5:
			var m := Vector2(x - i * 25.0 - 9.0 * sin(i * 2.1), y + 13.0 * sin(i * 1.9 + t * 0.35) + i * 3.0); var w := 5.5 + (i % 3) * 1.4; var f := sin(t * (7.0 + i * 0.6) + i * 1.7) * (1.0 if fmod(t * 0.4 + i * 0.37, 1.0) < 0.62 else 0.12)        # they glide between beats
			draw_polyline(PackedVector2Array([m + Vector2(-w, -w * 0.62 * f), m + Vector2(-w * 0.45, -w * 0.45 * f - 1.0), m, m + Vector2(w * 0.45, -w * 0.45 * f - 1.0), m + Vector2(w, -w * 0.62 * f)]), Color("211713"), 1.7, true); draw_line(m + Vector2(-1.6, 0.3), m + Vector2(2.6, 0.2), Color("211713"), 2.0, true)


class Bubble extends Node2D:
	var who: Person
	func _process(_d: float) -> void:
		if visible and is_instance_valid(who): position = who.position - Vector2(-9, 53)
	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(-7, 5), Vector2(-1, 6), Vector2(-9, 12)]), Color("f4e9d2")); draw_style_box(Kit.flat(Color("f4e9d2"), 7), Rect2(-11, -8, 22, 15))
		for i in 3: draw_circle(Vector2(-5 + i * 5, -0.5), 1.55, Color("594941"), true, -1, true)


class Nudge extends Node2D:
	var t := 0.0
	func _process(d: float) -> void: if visible: t += d; offset = 3.0 * sin(t * 3.0); queue_redraw()
	var offset := 0.0
	func _draw() -> void:
		var m := Vector2(0, offset); draw_circle(m, 11.5, Color("261b15", 0.85), true, -1, true); draw_arc(m, 11.5, 0, TAU, 28, Pal.EMBER, 1.6, true); draw_polyline(PackedVector2Array([m + Vector2(-4.6, 0.6), m + Vector2(0, -4.6), m + Vector2(4.6, 0.6)]), Pal.EMBER, 2.4, true); draw_line(m + Vector2(0, -3.6), m + Vector2(0, 5.4), Pal.EMBER, 2.4, true)


## Your gang's board: your mark burned into the wood like a cattle brand, and a scarf in your color on the post.
class Banner extends Art:
	var cloth := Color("b0483c"); var mark := "loaf"
	func show_mark(c: Color, m: String) -> void: cloth = c; mark = m; visible = true; queue_redraw()
	func _draw() -> void:
		var c := cloth.lerp(Color("716660"), 0.18); var wood := Color("a87447")
		box(-2, -88, 4, 88, Pal.WOOD_D); box(-2, -88, 1.4, 88, Pal.WOOD_L); box(-5, -84, 46, 3.4, Pal.WOOD_D); box(-5, -84, 46, 1.1, Pal.WOOD_L)
		line(10, -81, 10, -75, Color("2a1d18"), 1.2); line(32, -81, 32, -75, Color("2a1d18"), 1.2)
		poly([4, -75, 38, -76, 38.6, -42, 3.6, -41], wood.darkened(0.42)); poly([5, -74, 37, -75, 37.4, -43, 4.8, -42], wood); line(5, -63.6, 37, -64.2, wood.darkened(0.24), 0.9); line(5, -53, 37, -53.4, wood.darkened(0.24), 0.9)
		Kit.emblem(self, mark, Vector2(21, -58.6), 0.8, Color("3d2115"))
		poly([-3.4, -72, 3.4, -72, 3, -67, -3, -67], c.lightened(0.08)); poly([-2.6, -68, 0.6, -68, -2, -52, -6.4, -54], c.darkened(0.18)); poly([-0.8, -68, 2.8, -68, 2.4, -55, -1, -57], c)
