class_name World extends Node2D
## Everything above the bar: sky, guild town, the next boss, people, the mist and the town behind it.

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
var show_: RaidShow        # the raid that is going on
var gang: Array = []       # who lives here, as they were given to set_people
var bags_left := 0         # money bags the next raid may still throw out: see play/raid.gd
var slow: Array[SubViewport] = []     # the sky and the dark, drawn small and only a few times a second
var tick := 0
var awake := true
# the full window (see vista.gd) uses the same scene with other measures
var ground := G            # where feet touch the road
var base := G - 2          # where the tower stands
var ts := 1.0              # size of the tower
var ps := 1.32             # size of a person
var front0 := 0.0          # where the dark waits


class Ground extends Art:
	var wide := 1920.0; var land := 0
	func _draw() -> void:
		var top: Color = Vista.Hill.GRASS[land]; var soil: Color = Vista.Hill.DIRT[land].darkened(0.30)
		var p := PackedVector2Array(); var x := 0.0
		while x <= wide + 20: p.append(Vector2(x, G - 5.0 - 3.0 * sin(x * 0.011) - 2.0 * sin(x * 0.031))); x += 20.0
		p.append(Vector2(wide + 20, H)); p.append(Vector2(0, H)); draw_colored_polygon(p, top.darkened(0.12))
		box(0, G - 1, wide, H - G + 1, soil); var road := Vista.Hill.DIRT[land]; box(0, G - 2, wide, 11, road); box(0, G - 2, wide, 1.4, road.lightened(0.40)); box(0, G + 2.6, wide, 1.5, road.darkened(0.14)); box(0, G + 6.4, wide, 1.5, road.darkened(0.14))        # a dirt road with two wheel ruts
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
	var every := 1 if playing and show_.going else (maxi(1, Engine.max_fps / 10) if motion else 30)
	for i in slow.size(): if (tick + i) % every == 0: slow[i].render_target_update_mode = SubViewport.UPDATE_ONCE


func set_front(v: float) -> void: front = v; (dark.material as ShaderMaterial).set_shader_parameter("front", v)
func set_lit(v: float) -> void:
	lit = v; var m := sky.material as ShaderMaterial; m.set_shader_parameter("lit", v); m.set_shader_parameter("fire_x", tower_x)
	var warm := Color.WHITE.lerp(Color(1.06, 1.02, 0.96), v); yard_front.modulate = warm; town.modulate = Color(0.90, 0.95, 1.0).lerp(Color(1.08, 1.02, 0.94), v); yard_back.modulate = Color(0.88, 0.93, 0.99).lerp(Color(0.94, 0.94, 0.95), v)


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
	people.clear(); gang = list.duplicate()
	if not list.is_empty(): Build.dye(list[0].cloak); if is_inside_tree(): get_tree().call_group("cloth", "set_self_modulate", Build.guild)
	for i in list.size():
		var m: Dictionary = list[i]; var p := Person.new().setup(m.name, m.cloak, m.flame, i, m.get("look", {}))
		p.scale = Vector2.ONE * ps * (0.95 + 0.10 * Pal.hash1(i * 5.7)); p.position = Vector2(tower_x * (0.10 + 0.085 * i), _floor(i)); p.z_index = i % 3; p.set_meta("zone", i % 3); folk.add_child(p); people.append(p)
		if posts.has(i): p.position.x = _post_x(i)        # already at work
		_next(p)


## One more pair of hands, walking in from the left.
func add_person(m: Dictionary, from: float) -> void:
	gang.append(m); var i := people.size(); var p := Person.new().setup(m.name, m.cloak, m.flame, i, m.get("look", {})); p.scale = Vector2.ONE * ps * (0.95 + 0.10 * Pal.hash1(i * 5.7)); p.position = Vector2(from, _floor(i)); p.z_index = i % 3; p.set_meta("zone", i % 3); folk.add_child(p); people.append(p)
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
	if shake > 0.0: shake = maxf(0.0, shake - d * 14.0); _aim()
	if not motion or playing: return
	for p in people:
		p.step(d)
		if absf(p.goal - p.position.x) <= 1.5: p.wait -= d
		if p.wait <= 0 and absf(p.goal - p.position.x) <= 1.5: _next(p)


## Sparks where something was hit. On the treasure chest it throws the lid up and coins out.
func strike(at: Vector2) -> void:
	if motion and not stations.is_empty() and at.distance_to(slot(0) + Vector2(-6, -18)) < 46.0:
		stations[0].kick(); var room := 44 - get_tree().get_nodes_in_group("coins").size() if is_inside_tree() else 0
		for i in mini(6, room): fx.add_child(Coin.new().throw(slot(0) + Vector2(randf_range(-18, 12), -32) * _size(0), ground + randf_range(-1, 5), _size(0)))
	for i in 7:
		var s := Pal.glow(at, 5, Pal.EMBER, 0.95); fx.add_child(s); var v := Vector2(randf_range(-26, 26), randf_range(-34, -8)); var a := s.create_tween()
		a.tween_property(s, "position", at + v, 0.22).set_ease(Tween.EASE_OUT); a.tween_property(s, "position", at + v * Vector2(1.5, -0.2), 0.28); a.parallel().tween_property(s, "modulate:a", 0.0, 0.28); a.tween_callback(s.queue_free)


## One gold coin on its way out of the chest.
class Coin extends Build:
	var v := Vector2.ZERO; var foot := 0.0; var age := 0.0; var hops := 0
	func throw(at: Vector2, foot_: float, k: float) -> Coin: position = at; foot = foot_; scale = Vector2.ONE * k; v = Vector2(randf_range(-62, 62), randf_range(-150, -88)); add_to_group("coins"); return self
	func _process(d: float) -> void:
		age += d; v.y += 420.0 * d; position += v * d; scale.x = scale.y * (0.35 + 0.65 * absf(cos(age * 11.0)))
		if position.y > foot and v.y > 0.0: position.y = foot; v = Vector2(v.x * 0.5, -v.y * 0.36); hops += 1
		if hops > 1: modulate.a -= d * 4.0; if modulate.a <= 0.0: queue_free()
	func _draw() -> void: coin(0, 0, 4.6)


## The raid as a show: see raid_show.gd. The people of the town are hidden while it goes on.
func play_raid(info: Dictionary, n: int, star: int) -> void:
	if playing: return
	playing = true; show_ = RaidShow.new(); add_child(show_); move_child(show_, fx.get_index() + 1); show_.begin(self, info, n, star, bags_left)


## For somebody who has seen it before.
func hurry() -> void: if show_: show_.rush = 6.0


func end_raid() -> void:
	if show_: show_.queue_free(); for h in show_.far_riders: h.queue_free()
	show_ = null; playing = false; shake = 0.0; folk.show(); folk.modulate.a = 1.0; look(middle(), 1.0); town.set_lit(0); set_lit(0); set_front(front0)


## The money bag at this place, or null.
func bag_at(p: Vector2) -> Stuff.MoneyBag: return show_.bag_at(p) if show_ else null


# ---- the camera. The strip has none, it only shakes.

func middle() -> Vector2: return Vector2(W / 2, H / 2)
func look(_at: Vector2, _zoom: float) -> void: _aim()
func _aim() -> void: if is_inside_tree(): get_viewport().canvas_transform = Transform2D(0.0, _jolt())
func _jolt() -> Vector2: return Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake
