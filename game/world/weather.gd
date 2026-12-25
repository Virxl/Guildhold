class_name Weather extends Node2D
## Now and then it rains for a minute or two, and in the mountains it snows. The drops are a few hundred small particles, the grey of the sky is in daylight.gd.

const FIRST := Vector2(300, 700)          # seconds before the first time, least and most
const BETWEEN := Vector2(700, 1500)
const LONG := Vector2(60, 110)
var v: Vista
var on := true                            # Settings, Display
var kind := ""                            # rain, snow, or nothing
var grey := 0.0                           # how covered the sky is, 0 to 1
var left := 0.0
var next := randf_range(FIRST.x, FIRST.y)
var held := false                         # for pictures
var rain: Array[CPUParticles2D] = []
var snow: Array[CPUParticles2D] = []
var t := 0.0


func setup(vista: Vista) -> Weather:
	v = vista; var line := _tex(Vector2i(4, 40), true); var flake := _tex(Vector2i(16, 16), false)
	rain = [_fall(line, 110, 1.35, Vector2(560, 640), Vector2(0.5, 0.7), Color(0.84, 0.91, 1.0, 0.60)), _fall(line, 90, 1.0, Vector2(780, 900), Vector2(0.8, 1.1), Color(0.90, 0.95, 1.0, 0.74))]
	snow = [_fall(flake, 170, 19.0, Vector2(36, 50), Vector2(0.34, 0.50), Color(1, 1, 1, 0.92)), _fall(flake, 110, 13.0, Vector2(54, 74), Vector2(0.58, 0.88), Color(1, 1, 1, 1.0))]
	for e in rain: e.direction = Vector2(-0.10, 1); e.particle_flag_align_y = true
	return self


static func _tex(z: Vector2i, tall: bool) -> GradientTexture2D:
	var g := Gradient.new(); var x := GradientTexture2D.new(); x.gradient = g; x.width = z.x; x.height = z.y
	if tall: g.offsets = PackedFloat32Array([0.0, 0.85, 1.0]); g.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)]); x.fill_from = Vector2(0, 0); x.fill_to = Vector2(0, 1)
	else: g.offsets = PackedFloat32Array([0.0, 0.55, 1.0]); g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)]); x.fill = GradientTexture2D.FILL_RADIAL; x.fill_from = Vector2(0.5, 0.5); x.fill_to = Vector2(1.0, 0.5)
	return x


func _fall(x: Texture2D, n: int, life: float, speed: Vector2, big: Vector2, c: Color) -> CPUParticles2D:
	var e := CPUParticles2D.new(); e.texture = x; e.amount = n; e.lifetime = life; e.emitting = false; e.direction = Vector2(-0.16, 1); e.spread = 3.0; e.gravity = Vector2.ZERO; e.initial_velocity_min = speed.x; e.initial_velocity_max = speed.y; e.scale_amount_min = big.x; e.scale_amount_max = big.y; e.color = c; e.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; e.visible = false; e.set_meta("n", n); add_child(e); return e


## They start above what the window shows, and there are as many as its size needs.
func fit(r: Rect2) -> void:
	for e: CPUParticles2D in rain + snow:
		e.position = Vector2(r.get_center().x + 50.0, r.position.y - 24.0); e.emission_rect_extents = Vector2(r.size.x * 0.5 + 60.0, 12.0); var life := (r.size.y + 60.0) / e.initial_velocity_min
		if absf(life - e.lifetime) > 0.05: e.lifetime = life


func begin(k: String, long: float) -> void:
	kind = k; left = long; fit(v.frame); for e: CPUParticles2D in rain + snow: var mine: bool = e in (rain if k == "rain" else snow); e.preprocess = e.lifetime if held else 0.0; if mine: e.visible = true; e.amount = int(e.get_meta("n") * clampf(v.frame.get_area() / 850000.0, 0.7, 1.4)); if held: e.restart()
	_let()
func stop() -> void: kind = ""; left = 0.0; next = randf_range(BETWEEN.x, BETWEEN.y); _let()
func _let() -> void: for e: CPUParticles2D in rain + snow: e.emitting = v.motion and kind == ("rain" if e in rain else "snow")
func stand(k: String) -> void:        # for pictures
	held = true; visible = true; modulate.a = 1.0; grey = 0.0 if k == "" else 1.0; for e: CPUParticles2D in rain + snow: e.visible = false
	kind = k; _let(); if k != "": begin(k, 1e9)
	v.day.show_()


func _process(d: float) -> void:
	if held: return
	var ok := on and v.motion and not v.playing and v.lit <= 0.0
	if kind == "":
		if ok: next -= d * (0.5 if v.hill.land == 1 else 1.0); if next <= 0.0 and grey <= 0.0: begin("snow" if v.hill.land == 2 else "rain", randf_range(LONG.x, LONG.y) * (0.7 if v.hill.land == 1 else 1.0))
	else: left -= d; if left <= 0.0 or not ok or (kind == "snow") != (v.hill.land == 2): stop()
	var to := 0.0 if kind == "" else 1.0; if grey != to: grey = move_toward(grey, to, d / (14.0 if ok else 1.4))
	if grey <= 0.0 and kind == "": for e: CPUParticles2D in rain + snow: e.visible = false
	modulate.a = (1.0 if kind != "" else minf(1.0, grey * 3.0)) if ok else move_toward(modulate.a, 0.0, d); if grey > 0.0: t += d; position.x = 7.0 * sin(t * 0.5) if snow[0].visible else 0.0        # the wind sways the snow
