class_name World extends Node2D
## Everything above the bar: sky, hideout, this week's target, people, the dust and the town behind it.

signal stone_clicked
signal scene_line(title: String, line: String)
signal cue(what: String)
signal scene_done

const H := 224.0
const G := 206.0           # where feet touch the road
var W := 1920.0
var sky: ColorRect
var dark: ColorRect
var town: Town
var tower: Tower
var yard_back: Node2D
var yard_front: Node2D
var folk: Node2D
var fx: Node2D
var people: Array[Person] = []
var stations: Array[Station] = []
var tower_x := 1230.0
var front := 1330.0
var lit := 0.0
var playing := false
var motion := true
var great: Sprite2D
var halo: Sprite2D
var embers: CPUParticles2D
var tw: Tween
var slow: Array[SubViewport] = []     # the sky and the dark, drawn small and only a few times a second
var tick := 0
var awake := true
# the full window (see vista.gd) uses the same scene with other measures
var ground := G            # where feet touch the road
var base := G - 2          # where the tower stands
var ts := 1.0              # size of the tower
var ps := 1.32             # size of a person
var fs := 1.0              # size of the flames
var stand := 84.0          # how the twelve line up on Sunday
var gap := 21.0
var front0 := 0.0          # where the dark waits


class Ground extends Art:
	var wide := 1920.0; var land := 0
	func _draw() -> void:
		var top: Color = [Color("a8794c"), Color("b0693f"), Color("8a6a52")][land]; var soil: Color = [Color("5c3828"), Color("632f22"), Color("4a3430")][land]
		var p := PackedVector2Array(); var x := 0.0
		while x <= wide + 20: p.append(Vector2(x, G - 5.0 - 3.0 * sin(x * 0.011) - 2.0 * sin(x * 0.031))); x += 20.0
		p.append(Vector2(wide + 20, H)); p.append(Vector2(0, H)); draw_colored_polygon(p, top.darkened(0.25))
		box(0, G - 1, wide, H - G + 1, soil); var road := top.lerp(soil, 0.42); box(0, G - 2, wide, 11, road); box(0, G - 2, wide, 1.4, top.lightened(0.10)); box(0, G + 2.6, wide, 1.5, soil.lightened(0.02)); box(0, G + 6.4, wide, 1.5, soil.lightened(0.02))        # a dirt road with two wheel ruts
		x = 0.0; var i := 0
		while x < wide:
			var w := 16.0 + 34.0 * Pal.hash1(i * 2.3); box(x, G + 0.4 + 5.0 * Pal.hash1(i * 5.1), 2.0 + 3.0 * Pal.hash1(i * 7.7), 1.2, road.lightened(0.16) if i % 3 > 0 else road.darkened(0.25)); x += w; i += 1
		i = 0; x = 0.0
		while x < wide:
			var h := 3.0 + 4.0 * Pal.hash1(i * 3.3); var c := top.lightened(0.05); line(x, G - 3, x - 2, G - 3 - h, c, 1.2); line(x + 2, G - 3, x + 3.5, G - 3 - h * 0.8, c, 1.2); x += 11.0 + 34.0 * Pal.hash1(i * 9.9); i += 1


func setup(width: float) -> void:
	W = width; tower_x = roundf(W * 0.635)
	sky = _slow("sky", 1.0)
	town = Town.new(); town.position = Vector2(tower_x + 175, G - 3); add_child(town)
	var gr := Ground.new(); gr.wide = W; gr.name = "Ground"; add_child(gr)
	dark = _slow("dark", 0.5)
	yard_back = Node2D.new(); add_child(yard_back); yard_front = Node2D.new(); add_child(yard_front)
	tower = Tower.new(); tower.position = Vector2(tower_x, G - 2); add_child(tower)
	folk = Node2D.new(); add_child(folk); fx = Node2D.new(); add_child(fx)
	halo = Pal.glow(Vector2.ZERO, 330, Color("ff9a45"), 0.0); fx.add_child(halo)
	great = Pal.fire(Vector2.ZERO, 1, 1, Color("ff9a3c")); great.visible = false; fx.add_child(great)
	embers = CPUParticles2D.new(); embers.emitting = false; embers.amount = 26; embers.lifetime = 2.6; embers.direction = Vector2(0.25, -1); embers.spread = 26; embers.gravity = Vector2(9, -14); embers.initial_velocity_min = 14; embers.initial_velocity_max = 40; embers.scale_amount_min = 0.7; embers.scale_amount_max = 1.7; embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; embers.emission_rect_extents = Vector2(15, 5)
	var fade := Gradient.new(); fade.offsets = PackedFloat32Array([0, 0.5, 1]); fade.colors = PackedColorArray([Color("ffd98a"), Color("ff8a3c"), Color(1, 0.3, 0.1, 0)]); embers.color_ramp = fade; fx.add_child(embers)
	front0 = tower_x + 118; set_front(front0); set_lit(0.0)


func _shade(name_: String, at: Vector2, size_: Vector2) -> ColorRect:
	var r := ColorRect.new(); r.position = at; r.size = size_; r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % name_); m.set_shader_parameter("size", size_); r.material = m; return r


## The sky and the dark cover the whole strip but hardly move, so they get their own small pictures.
## Redrawing them every frame at full size took a quarter of a good graphics card.
func _slow(name_: String, scale_: float) -> ColorRect:
	var v := SubViewport.new(); v.transparent_bg = true; v.disable_3d = true; v.size = Vector2i((Vector2(W, H) * scale_).ceil()); v.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(v); slow.append(v)
	var r := _shade(name_, Vector2.ZERO, Vector2(W, H)); r.scale = Vector2.ONE * scale_; v.add_child(r)
	var pic := Sprite2D.new(); pic.texture = v.get_texture(); pic.centered = false; pic.scale = Vector2(W, H) / Vector2(v.size); pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA; pic.material = m; add_child(pic); return r


func _redraw_slow() -> void:
	tick += 1
	if not awake: return
	var every := 1 if playing and tw != null and tw.is_running() else (maxi(1, Engine.max_fps / 10) if motion else 30)
	for i in slow.size(): if (tick + i) % every == 0: slow[i].render_target_update_mode = SubViewport.UPDATE_ONCE


func set_front(v: float) -> void: front = v; (dark.material as ShaderMaterial).set_shader_parameter("front", v)
func set_lit(v: float) -> void:
	lit = v; var m := sky.material as ShaderMaterial; m.set_shader_parameter("lit", v); m.set_shader_parameter("fire_x", tower_x)
	var warm := Color.WHITE.lerp(Color(1.16, 1.05, 0.96), v); yard_front.modulate = warm; town.modulate = Color(0.90, 0.78, 0.76).lerp(Color(1.15, 1.02, 0.92), v); yard_back.modulate = Color(0.80, 0.66, 0.66).lerp(Color(0.86, 0.72, 0.70), v)


func set_motion(on: bool) -> void:
	motion = on; Pal.set_motion(on)
	for r in [sky, dark]: (r.material as ShaderMaterial).set_shader_parameter("motion", 1.0 if on else 0.0)
	for s in stations: s.motion = on


func slot(k: int) -> Vector2:
	var step := tower_x * 0.90 / 10.0
	return Vector2(step * 0.62 + (k % 10) * step, G - 1) if k < 10 else Vector2(step * 1.12 + (k - 10) * step, G - 7)


func _row(k: int) -> Node2D: return yard_front if k < 10 else yard_back
func _size(_k: int) -> float: return 1.0
func _reach(k: int) -> Vector2: return Vector2(34, 70 if k < 10 else 120)       # how far from its foot a station can be clicked
func _floor(i: int) -> float: return ground + 2 + (i % 3) * 2.2                   # where person i walks


func set_yard(owned: int, instant := false) -> void:
	while stations.size() > owned:
		var s: Station = stations.pop_back(); s.queue_free()
	while stations.size() < owned:
		var k := stations.size(); var s := Station.new().setup(k); s.position = slot(k); s.motion = motion
		_row(k).add_child(s); stations.append(s); var full := Vector2.ONE * _size(k); s.scale = full
		if not instant:
			s.scale = Vector2(full.x, 0.02); s.modulate.a = 0; var a := s.create_tween().set_parallel(); a.tween_property(s, "scale", full, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); a.tween_property(s, "modulate:a", 1.0, 0.35)


func set_people(list: Array) -> void:
	for p in people: p.queue_free()
	people.clear()
	for i in list.size():
		var m: Dictionary = list[i]; var p := Person.new().setup(m.name, m.cloak, m.flame, i, m.get("look", {}))
		p.scale = Vector2.ONE * ps * (0.95 + 0.10 * Pal.hash1(i * 5.7)); p.position = Vector2(tower_x * (0.10 + 0.085 * i), _floor(i)); p.z_index = i % 3; p.set_meta("zone", i % 3); folk.add_child(p); people.append(p)
		if posts.has(i): p.position.x = _post_x(i)        # already at work
		_next(p)


## One more pair of hands, walking in from the left.
func add_person(m: Dictionary, from: float) -> void:
	var i := people.size(); var p := Person.new().setup(m.name, m.cloak, m.flame, i, m.get("look", {})); p.scale = Vector2.ONE * ps * (0.95 + 0.10 * Pal.hash1(i * 5.7)); p.position = Vector2(from, _floor(i)); p.z_index = i % 3; p.set_meta("zone", i % 3); folk.add_child(p); people.append(p)
	p.set_job(Person.Job.WALK); p.goal = tower_x * (0.18 + 0.05 * i); p.speed = 58; p.wait = 0.0
	if not motion: p.position.x = p.goal


## Who works at which station: person: station. They walk over and stay beside it.
var posts := {}
func set_posts(d: Dictionary) -> void:
	if d == posts or playing: return
	var was := posts; posts = d
	for i in people.size():
		if posts.get(i, -1) == was.get(i, -1): continue
		var p := people[i]; var y := _floor(i)
		if not motion: p.position = Vector2(_post_x(i) if posts.has(i) else p.position.x, y); _next(p); continue
		if absf(p.position.y - y) > 40.0: _step_over(p, y)
		else: p.position.y = y; _next(p)


## To another step of the hill: gone from here, and there a moment later.
func _step_over(p: Person, y: float) -> void:
	var a := p.create_tween(); a.tween_property(p, "modulate:a", 0.0, 0.35); a.tween_callback(func() -> void:
		var i := people.find(p)
		if i >= 0 and not playing: p.position = Vector2(_post_x(i) - 30.0 if posts.has(i) else p.position.x, y); _next(p))
	a.tween_property(p, "modulate:a", 1.0, 0.35)


## Just right of the station, so that nobody hides it. The last one of the top step has the slope there.
func _post_x(i: int) -> float: var k: int = posts[i]; return slot(k).x + 38.0 * _size(k) * (-1.0 if k == 19 else 1.0)


## Somebody with a station works beside it, and stretches their legs now and then.
func _at_post(p: Person) -> bool:
	var i := people.find(p)
	if i < 0 or not posts.has(i) or posts[i] >= stations.size(): return false
	var x := _post_x(i); p.speed = randf_range(24, 34)
	if absf(p.position.x - x) > 2.0: p.set_job(Person.Job.WALK); p.goal = x; p.wait = 0.0
	elif randf() < 0.16: p.set_job(Person.Job.WALK); p.goal = x - randf_range(20, 44) * signf(x - slot(posts[i]).x); p.wait = randf_range(1, 3)
	else: p.set_job(Person.Job.HAMMER if randf() < 0.8 else Person.Job.REST); p.wait = randf_range(9, 20); p.goal = p.position.x; p.scale.x = absf(p.scale.x) * signf(slot(posts[i]).x - x)
	return true


func _next(p: Person) -> void:
	if _at_post(p): return
	var r := randf(); p.speed = randf_range(20, 32)
	if r < 0.36: p.set_job(Person.Job.HAUL); p.goal = tower_x - 48 * ts + randf_range(-26, 26)
	elif r < 0.62 or _crowded(p): p.set_job(Person.Job.WALK); var z: int = p.get_meta("zone", 0); p.goal = tower_x * [randf_range(0.04, 0.45), randf_range(0.45, 0.84), randf_range(0.86, 1.07)][z]
	elif r < 0.93: p.set_job(Person.Job.HAMMER); p.wait = randf_range(5, 13); p.goal = p.position.x
	else: p.set_job(Person.Job.REST); p.wait = randf_range(3, 8); p.goal = p.position.x


## Nobody stops to work on top of somebody else.
func _crowded(p: Person) -> bool:
	for q in people: if q != p and q.job in [Person.Job.HAMMER, Person.Job.REST] and absf(q.position.x - p.position.x) < 24: return true
	return false


func set_week(w: Dictionary, n: int, progress: float, stage: int) -> void:
	var land: int = maxi(0, ["plains", "desert", "mountains"].find(w.land))
	_scenery(land, n)
	tower.show_state(w.silhouette, progress, stage, false, n)


func _scenery(land: int, n: int) -> void:
	(sky.material as ShaderMaterial).set_shader_parameter("land", float(land)); var g: Ground = get_node("Ground")
	if g.land != land: g.land = land; g.queue_redraw()
	town.warm = 3 if n >= 12 else 0
	if town.n != n or town.wins.is_empty(): town.setup(W - town.position.x - 24, n, land)


var shake := 0.0
func _process(d: float) -> void:
	_redraw_slow()
	if shake > 0.0: shake = maxf(0.0, shake - d * 9.0); position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake
	if not motion and not playing: return
	for p in people:
		if p.job == Person.Job.CLIMB: continue
		p.step(d)
		if playing: continue
		if absf(p.goal - p.position.x) <= 1.5: p.wait -= d
		if p.wait <= 0 and absf(p.goal - p.position.x) <= 1.5: _next(p)


func strike(at: Vector2) -> void:
	for i in 7:
		var s := Pal.glow(at, 5, Pal.EMBER, 0.95); fx.add_child(s); var v := Vector2(randf_range(-26, 26), randf_range(-34, -8)); var a := s.create_tween()
		a.tween_property(s, "position", at + v, 0.22).set_ease(Tween.EASE_OUT); a.tween_property(s, "position", at + v * Vector2(1.5, -0.2), 0.28); a.parallel().tween_property(s, "modulate:a", 0.0, 0.28); a.tween_callback(s.queue_free)


## The Sunday scene. Scarves go up, twelve sparks run along the fuse, the safe blows, and the money goes home with everybody.
func play_lighting(w: Dictionary, n: int, stage: int) -> void:
	if playing: return
	playing = true; tower.show_state(w.silhouette, 1.0, stage, false, n); var peak := Vector2(tower_x, base) + tower.mouth() * ts
	great.position = peak + Vector2(0, 12 * fs); great.visible = true; great.scale = Vector2.ZERO; halo.position = peak
	var quick := not motion; tw = create_tween()
	for i in people.size():
		var p := people[i]; p.set_job(Person.Job.WALK); p.goal = tower_x - stand - i * gap; create_tween().tween_property(p, "position:y", ground + 2 + (i % 3) * 2.2, 2.4); p.speed = maxf(60.0, absf(p.goal - p.position.x) / 3.2); p.lamp.visible = false; p.mask(true)
	scene_line.emit(w.get("title", w.tower), "")
	tw.tween_interval(0.3 if quick else 3.8); create_tween().tween_callback(func() -> void: if playing: cue.emit("sunday")).set_delay(0.3 if quick else 4.66)
	for i in people.size():
		tw.tween_callback(_carry.bind(i, peak)); tw.tween_interval(0.02 if quick else 1.4)        # each of the twelve has a moment, and a note of their own
	tw.tween_interval(2.3 if quick else 0.86); tw.tween_callback(cue.emit.bind("fire"))
	var big := 1.0 + stage * 0.045
	tw.tween_callback(func() -> void: tower.show_state(w.silhouette, 1.0, stage, true, n); embers.position = peak; embers.restart(); embers.emitting = motion; shake = 7.0 if motion else 0.0)
	tw.tween_property(great, "scale", Vector2(92, 84) * fs * big / 4.0, 0.16).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(halo, "modulate:a", 0.85, 0.12)
	tw.tween_property(great, "scale", Vector2(20, 22) * fs / 4.0, 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(halo, "modulate:a", 0.30, 1.2)
	tw.tween_callback(func() -> void: scene_line.emit("The safe is open", w.homecoming)); tw.tween_callback(_loot)
	tw.tween_method(set_front, front, W + 260.0, 0.1 if quick else 4.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_method(set_lit, 0.0, 1.0, 0.1 if quick else 3.4)
	tw.tween_callback(cue.emit.bind("bell")); tw.tween_callback(_families)
	for i in 24: tw.tween_callback(town.set_lit.bind(i + 1)); tw.tween_interval(0.01 if quick else 0.15)
	tw.tween_interval(8.6 if quick else 3.5); tw.tween_callback(func() -> void: scene_done.emit())


## For somebody who has seen it before.
func hurry() -> void: if playing and tw: tw.set_speed_scale(6.0)


## One spark along the fuse, from the hand that lit it to the safe.
func _carry(i: int, peak: Vector2) -> void:
	cue.emit("flame"); var p := people[i]; var f := Pal.fire(p.position + Vector2(0, -8 * ps), 9 * fs, 12 * fs, Color("ffd27a"))
	f.add_child(Pal.glow(Vector2(0, -2), 9, Color("ffb454"), 0.9)); fx.add_child(f); var a := f.create_tween(); var y := ground + 3.0
	a.tween_property(f, "position", Vector2(p.position.x + 10, y), 0.25); a.tween_property(f, "position", Vector2(peak.x - 14 * ts, y), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN); a.tween_property(f, "position", peak + Vector2(0, 6), 0.28); a.tween_callback(f.queue_free)
	a.tween_callback(func() -> void: great.scale = Vector2(6 + i * 0.7, 8 + i * 1.0) * fs / 4.0; halo.modulate.a = 0.05 + i * 0.013)


## Everybody takes a sack and walks for home.
func _loot() -> void:
	for i in mini(12, people.size()): var p := people[i]; p.carry("sack"); p.set_job(Person.Job.HAUL); p.goal = maxf(40.0, tower_x - stand - 60.0 * ts - i * gap * 1.5); p.speed = 52 + 3 * (i % 4)


func _families() -> void:
	for i in 8:
		var c := Person.new().setup("", Pal.CLOAKS[(i * 5 + 3) % 12].darkened(0.1), Pal.EMBER, 40 + i); c.lamp.visible = false; c.add_to_group("families")
		c.position = Vector2(town.position.x + 40 + i * 46, ground + 2 + (i % 3) * 2); c.scale = Vector2.ONE * ps * (0.70 if i % 3 == 1 else 0.96); folk.add_child(c); people.append(c)
		c.set_job(Person.Job.GREET); c.goal = tower_x + (stand + 12) + i * gap * 0.62; c.speed = randf_range(46, 72)


func end_lighting() -> void:
	if tw: tw.kill()
	for p in people.duplicate():
		if p.is_in_group("families"): people.erase(p); p.queue_free()
		else: p.lamp.visible = true; p.mask(false); p.carry("crate"); p.position.y = _floor(people.find(p)); _next(p)
	great.visible = false; embers.emitting = false; halo.modulate.a = 0; playing = false; town.set_lit(0); set_lit(0); set_front(front0)
