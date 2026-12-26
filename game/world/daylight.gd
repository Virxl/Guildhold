class_name Daylight extends Node
## The time of day over the town: morning, a long day, evening and night, one round in ROUND seconds of play.
## It only sets colours: of the sky (vista.gdshader), of everything on the ground (a CanvasModulate, which costs nothing) and how bright the lamps are. Lights are drawn unshaded, so the night does not darken them.

const ROUND := 1440.0             # 24 minutes
const START := 0.07               # a clear morning
const EACH := 0.25                # how often the colours move on, in seconds
## When, then the sky from top to horizon, clouds in the light and their underside, the air round the sun, the light on the town and on the far hills, how bright the lamps are, stars, sun and moon.
const KEYS := [
	[0.00, "35548f", "8b97c4", "f7bd98", "ffd9c4", "8089b4", "ffc08a", Color(0.76, 0.71, 0.82), Color(0.80, 0.74, 0.86), 0.55, 0.12, 0.9, 0.0],
	[0.05, "3a72bd", "8ab8e2", "ffe3bc", "fff0da", "a8b4d6", "ffe0a8", Color(0.98, 0.93, 0.87), Color(1.00, 0.94, 0.88), 0.0, 0.0, 1.0, 0.0],
	[0.13, "2154b0", "4d95e0", "cce8f5", "fffbf1", "aac2e6", "fff6cc", Color.WHITE, Color.WHITE, 0.0, 0.0, 1.0, 0.0],
	[0.61, "2154b0", "4d95e0", "cce8f5", "fffbf1", "aac2e6", "fff6cc", Color.WHITE, Color.WHITE, 0.0, 0.0, 1.0, 0.0],
	[0.69, "2f62b4", "9fb4d8", "ffd690", "ffeabc", "b896b2", "ffdf94", Color(1.08, 0.95, 0.76), Color(1.08, 0.93, 0.75), 0.15, 0.0, 1.0, 0.0],
	[0.745, "2c4a98", "c08fa6", "ffac5c", "ffc68a", "8f679c", "ffbe66", Color(1.02, 0.77, 0.60), Color(1.05, 0.76, 0.60), 0.70, 0.0, 1.0, 0.0],
	[0.79, "1a2a6c", "6a5299", "f0806a", "e6958f", "4a4588", "ff9464", Color(0.62, 0.52, 0.78), Color(0.72, 0.56, 0.80), 1.0, 0.25, 0.4, 0.1],
	[0.835, "081236", "1e3670", "4a6aa6", "7088bd", "2b3f74", "6f7fc0", Color(0.38, 0.46, 0.78), Color(0.36, 0.46, 0.76), 1.0, 1.0, 0.0, 1.0],
	[0.955, "081236", "203a76", "5474ae", "7088bd", "2b3f74", "6f7fc0", Color(0.38, 0.46, 0.78), Color(0.36, 0.46, 0.76), 1.0, 1.0, 0.0, 1.0],
	[0.985, "22407c", "5a6ba6", "c79aa0", "b9a4bb", "53609a", "ffb08a", Color(0.58, 0.58, 0.82), Color(0.62, 0.62, 0.86), 0.9, 0.45, 0.4, 0.3]]
const CLEAR := 2                  # the key of a plain day: for raids, the title, and who wants no time of day
## Where they stand: up behind the hill on the left, down beside the castle, and the moon over the land on the right.
const SUN := [[0.0, Vector2(-40, 330)], [0.07, Vector2(24, 236)], [0.20, Vector2(230, 150)], [0.42, Vector2(470, 122)], [0.62, Vector2(560, 196)], [0.72, Vector2(596, 318)], [0.80, Vector2(612, 452)]]
const MOON := [[0.78, Vector2(520, 236)], [0.90, Vector2(800, 142)], [1.02, Vector2(1080, 206)]]

var v: Vista
var at := START
var on := true                    # Settings, Display
var calm := 0.0                   # 1: a plain day, whatever the time
var held := false                 # for pictures: the time stands still
var lamp := 0.0                   # how bright the lights are
var sun_home := Vector2(118, 200)
var near_tint := CanvasModulate.new()
var far_tint := CanvasModulate.new()
var keys: Array = []
var wait := 0.0
var lights: Array[Light] = []
var rays: Array[Node2D] = []      # low sun over the land, one for the evening and one for the morning


func setup(vista: Vista) -> Daylight:
	v = vista; name = "Daylight"
	keys = KEYS.map(func(k: Array) -> Array: return k.map(func(x: Variant) -> Variant: return Color(x) if x is String else x))
	v.add_child(near_tint); v.far.add_child(far_tint); rays = [_low(Vector2(604, 336), PI, 0.62), _low(Vector2(-10, 250), 0.12, 0.40)]; return self


## Broad soft beams from where the sun stands. Drawn once, seen only while it is low.
func _low(from: Vector2, way: float, much: float) -> Node2D:
	var n := Node2D.new(); n.material = shine(); n.visible = false; var r := Relief.new(); r.use_parent_material = true; var c := Color(1.0, 0.70, 0.34); var side := 1.0 if cos(way) > 0.0 else -1.0
	for q: Array in [[-0.02, 0.10, 0.20], [0.16, 0.08, 0.26], [0.32, 0.11, 0.22], [0.52, 0.09, 0.16], [2.35, 0.10, 0.13], [2.68, 0.08, 0.16]]:
		var a: float = q[0]; var w: float = q[1]; var on := func(u: float) -> Vector2: return from + Vector2(cos(u) * side, sin(u)) * 860.0
		r.tri(from, on.call(a), on.call(a + w * 0.5), Color(c, q[2] * much), Color(c, 0.0), Color(c, 0.0)); r.tri(from, on.call(a + w * 0.5), on.call(a + w), Color(c, q[2] * much), Color(c, 0.0), Color(c, 0.0)); r.tri(from, on.call(a - w * 0.4), on.call(a + w * 1.4), Color(c, q[2] * much * 0.6), Color(c, 0.0), Color(c, 0.0))
	n.add_child(r.done()); n.add_child(Pal.glow(from, 330.0, c, 0.42 * much)); v.add_child(n); return n


## Raids, the title and prestige have their own light, made for a plain day.
func quiet() -> bool: return not on or v.playing or v.lit > 0.0 or v.hush > 0.0
func _process(d: float) -> void:
	if v.hush > 0.0: v.hush -= d
	var to := 1.0 if quiet() else 0.0; wait -= d
	if to == 0.0 and not held: at = fposmod(at + d / ROUND, 1.0)
	if calm != to: calm = move_toward(calm, to, d / (1.4 if to > 0.0 else 5.0)) if v.motion else to; wait = minf(wait, 0.05)
	if wait <= 0.0: wait = EACH; show_()


## For the title, which starts with a plain day at once, and for pictures.
func plain() -> void: calm = 1.0; at = START; show_()
func stand(u: float) -> void: at = u; calm = 0.0; held = true; show_()


static func path(p: Array, u: float) -> Vector2:
	if u <= p[0][0]: return p[0][1]
	for i in range(1, p.size()): if u < p[i][0]: return (p[i - 1][1] as Vector2).lerp(p[i][1], inverse_lerp(p[i - 1][0], p[i][0], u))
	return p[-1][1]


func show_() -> void:
	var i := 0; while i < keys.size() - 1 and at >= keys[i + 1][0]: i += 1
	var a: Array = keys[i]; var b: Array = keys[(i + 1) % keys.size()]; var u := smoothstep(0.0, 1.0, inverse_lerp(a[0], b[0] if i < keys.size() - 1 else 1.0, at)); var c: Array = keys[CLEAR]; var o := smoothstep(0.0, 1.0, calm); var now := []
	for j in range(1, a.size()): now.append(lerp(lerp(a[j], b[j], u), c[j], o))
	var g: float = v.weather.grey if v.weather else 0.0; var m := v.sky.material as ShaderMaterial
	for j in 3: now[j] = (now[j] as Color).lerp(now[4], g * 0.45)
	for j in 6: m.set_shader_parameter(["top", "mid", "hor", "cloud", "shade", "warm"][j], Vector3(now[j].r, now[j].g, now[j].b) * (1.0 - (0.18 if v.hill.land == 2 else 0.10) * g))
	var sun := path(SUN, at); var bright: float = lerpf(a[11], b[11], u)
	if at < 0.10 or at > 0.60: bright = bright * (1.0 - 2.0 * calm) if calm < 0.5 else 2.0 * calm - 1.0; if calm >= 0.5: sun = sun_home        # one sun goes out before the other comes
	m.set_shader_parameter("sun", sun); m.set_shader_parameter("sun_a", bright); m.set_shader_parameter("moon", path(MOON, at if at > 0.5 else at + 1.0)); m.set_shader_parameter("moon_a", now[11] * (1.0 - 0.8 * g)); m.set_shader_parameter("stars", now[9] * (1.0 - g)); m.set_shader_parameter("grey", g); m.set_shader_parameter("cover", 0.62 + 0.14 * sin(at * TAU * 3.0 + 1.0) * (1.0 - o))
	var dull := Color.WHITE.lerp(Color(0.74, 0.80, 0.88), g); if v.hill.land == 2: dull = dull.darkened(0.14 * now[9])        # snow in moonlight is bright enough
	near_tint.color = now[6] * dull; far_tint.color = now[7] * dull
	lamp = clampf(now[8] + g * 0.25, 0.0, 1.0); lights = lights.filter(func(l: Variant) -> bool: return is_instance_valid(l)); for l in lights: l.put(lamp)
	var low := [smoothstep(0.63, 0.71, at) * (1.0 - smoothstep(0.75, 0.785, at)), smoothstep(0.985, 1.0, at if at > 0.5 else at + 1.0) * (1.0 - smoothstep(0.05, 0.11, at if at < 0.5 else at - 1.0))]
	for j in 2: var a_: float = low[j] * (1.0 - o) * (1.0 - g); rays[j].modulate.a = a_; rays[j].visible = a_ > 0.01
	v.at_night(lamp, now[9])


## The windows of a house, seen from outside in the dark: each pane, and the light around it. Drawn once, then only made brighter or darker.
class Light extends Node2D:
	var from: Node2D; var had := -1; var soft := 15.0; var pool := 0.0
	func _init(house: Node2D, soft_ := 15.0, pool_ := 0.0) -> void: from = house; soft = soft_; pool = pool_; material = Daylight.shine(); visible = false
	func panes() -> Array: return (from as Town).wins if from is Town else (from as Build).panes.keys()
	func put(a: float) -> void:
		visible = a > 0.01; modulate.a = a
		if visible and panes().size() != had: had = panes().size(); queue_redraw()
	func glow(r: Rect2, c: Color) -> void: draw_texture_rect(Pal.glow_tex(), r, false, c)
	func _draw() -> void:
		var p := panes(); var c := Color("ffa544"); var chest := from is Station and (from as Station).k == 0
		if pool > 0.0: var r_ := 62.0 if chest else 44.0; glow(Rect2(-r_, -26 - r_, r_ * 2.0, r_ * 2.0), Color(c, 0.75 if chest else 0.26))        # the whole house stands in warm light
		for q: Rect2 in p:
			draw_texture_rect_region(Pal.glow_tex(), q, Rect2(62, 62, 4, 4), Color(1.0, 0.60, 0.20, 0.90)); var m := q.get_center(); var r := soft + q.size.x * 0.5; glow(Rect2(m - Vector2(r, r), Vector2(r, r) * 2.0), Color(c, 0.62 / sqrt(maxf(1.0, p.size() * 0.34))))
		if pool > 0.0: glow(Rect2(-pool, -9, pool * 2.0, 20), Color(c, 0.55)); if p.is_empty(): glow(Rect2(-30, -44, 60, 60), Color(c, 0.58))


static var _shine: CanvasItemMaterial
static func shine() -> CanvasItemMaterial:
	if _shine == null: _shine = CanvasItemMaterial.new(); _shine.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; _shine.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _shine
