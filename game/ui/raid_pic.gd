class_name RaidPic extends Control
## A raid boss in its own place (Lair): large on top of the Raid page, small in the list and on the card after a raid.
## The land is painted once, at twice the size it has on the screen, and again only when something in it changes. On the large picture the boss and the guild in front of it move, and strike() shows an attack.
## words is room kept dark on the left for the name, foot is what lies over its lower edge. A boss you have not reached is only a dark shape. beaten shows the gold it left.

const TALL := 200.0        # everything is measured for a picture this tall, and grows with it
const DARK := Color("0d1428")
const MOST := 6            # so many of the guild fit in front of it

static var made_at := -1

var kind := ""; var n := 0; var dark := false; var beaten := false; var words := 0.0; var foot := 0.0; var moves := true; var lit := false        # lit: a warm light behind the boss
var view: SubViewport; var root: Node2D; var sky: ColorRect; var dusk: ColorRect; var behind: Sprite2D; var back: MeshInstance2D; var air: Lair.Air; var over: Lair.Air; var tower: Tower; var front: MeshInstance2D; var veil: Control
var live: SubViewport; var stage: Node2D; var glass: TextureRect; var folk: Array[Person] = []; var home: Array[float] = []; var rank: Array[int] = []; var gang: Array = []; var shown := -1; var built := 0.0; var fitted := []; var t := 0.0
# a fight
var fx: Stuff; var big := 1.0; var wild := false; var acts: Array[float] = []; var hits: Array = []; var shake := 0.0; var restless := 5.0; var blow := 0.0; var steady := false; var hold := 0.0; var spot: Sprite2D; var breath := 1.0; var tint := Color("fff0b0")


func _init(w: Dictionary, at: int, z: Vector2, robbed := false, unknown := false, left := 0.0, under := 0.0, members: Array = [], alive := false) -> void:
	custom_minimum_size = z; clip_contents = true; mouse_filter = MOUSE_FILTER_IGNORE; kind = w.silhouette; n = at; dark = unknown; beaten = robbed and not unknown; words = left; foot = under; gang = members
	view = SubViewport.new(); view.disable_3d = true; view.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(view); root = Node2D.new(); view.add_child(root)
	sky = ColorRect.new(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/vista.gdshader"); m.set_shader_parameter("motion", 0.0); m.set_shader_parameter("land", Lair.SKY.get(n % 12, 0.0)); sky.material = m; sky.visible = Lair.SKY.has(n % 12); root.add_child(sky)
	back = MeshInstance2D.new(); root.add_child(back)
	if dark:        # night over everything, and a little light behind the boss, so that its shape can be seen
		dusk = ColorRect.new(); dusk.color = Color(0.09, 0.13, 0.27, 0.72); root.add_child(dusk); behind = Sprite2D.new(); behind.texture = Pal.glow_tex(); behind.modulate = Color(0.42, 0.52, 0.78, 0.55); root.add_child(behind)
	else: behind = Sprite2D.new(); behind.texture = Pal.glow_tex(); behind.modulate = Color(1.0, 0.80, 0.46, 0.62); behind.visible = false; root.add_child(behind)
	air = Lair.Air.new(); over = Lair.Air.new(); front = MeshInstance2D.new()
	tower = Tower.new(); tower.gear = false; tower.led = true; tower.close = true
	if gang.is_empty() and not alive: for q: Node2D in [air, tower, front, over]: root.add_child(q)
	else:        # what moves has a picture of its own
		live = SubViewport.new(); live.disable_3d = true; live.transparent_bg = true; live.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(live); stage = Node2D.new(); live.add_child(stage); stage.add_child(air); stage.add_child(tower)
		glass = TextureRect.new(); glass.texture = live.get_texture(); glass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; glass.set_anchors_preset(PRESET_FULL_RECT); glass.mouse_filter = MOUSE_FILTER_IGNORE; var x := CanvasItemMaterial.new(); x.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA; glass.material = x; add_child(glass); _people(); fx = Stuff.new(); spot = Pal.glow(Vector2.ZERO, 60.0, Color("fff2cc"), 0.0); for q: Node2D in [spot, fx, front, over]: stage.add_child(q)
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
	if hold > 0.0: hold -= t; t = 0.0; return        # a heavy hit stands still for a moment
	tower.beast.step(t); air.step(t); over.step(t); fx.step(t); spot.modulate.a = maxf(0.0, spot.modulate.a - t * 5.0); if wild: _restless(t); _pant(t)
	for i in folk.size():
		var p := folk[i]; if not p.visible: continue
		var away := home[i] - p.position.x; if absf(away) > 1.0: p.position.x += minf(absf(away), (90.0 if not wild else 260.0) * t) * signf(away)
		if acts[i] > -1.0: acts[i] -= t
		var on := acts[i] > 0.0 and acts[i] <= SWING; p.every = SWING if on else 1.1
		p.pose("run" if absf(away) > 1.0 else ["shoot", "cast", "strike"][clampi(int(gang[rank[i]].get("role", 0)), 0, 2)] if on else "block" if wild and tower.beast.act == "strike" and int(gang[rank[i]].get("role", 0)) == 2 else "stand", t)
	for h: Array in hits.duplicate(): h[0] -= t; if h[0] <= 0.0: hits.erase(h); _lands(h)
	shake = maxf(0.0, shake - t * 3.0) if not steady else 0.0; if shake > 0.0 or glass.position != Vector2.ZERO: queue_redraw()
	glass.position = Vector2(sin(shake * 61.0), cos(shake * 47.0)) * shake * 7.0
	t = 0.0; live.render_target_update_mode = SubViewport.UPDATE_ONCE


# ---- a fight

const SWING := 0.36        # how long one attack of somebody takes

## Where blows land, in the measures of this picture.
func heart() -> Vector2: return tower.position + tower.mouth() * tower.scale if tower.beast else size / 2
func weaken(x: float) -> void: if tower.beast: tower.beast.weak = x
func at_hand(p: Person) -> Vector2: return p.position + Vector2(10, -20) * p.scale.y


## The clear place before its face, where the damage can be read.
func beside() -> Vector2: return tower.position + Vector2(Monster.span(kind, n % 12 >= 6).x * 0.80, -Monster.tall(kind, n % 12 >= 6) * 0.66) * tower.scale if tower.beast else size / 2


## A place on its body, another each time.
func body() -> Vector2: return tower.position + Vector2(randf_range(-0.10, 0.22) * Monster.span(kind, n % 12 >= 6).x, -Monster.tall(kind, n % 12 >= 6) * randf_range(0.34, 0.62)) * tower.scale if tower.beast else size / 2


## You attack, and your team with you: the first blow is yours. then is called when it lands.
## skill: the class whose special attack it is, or -1. It takes a moment longer, and light gathers around you first.
func strike(strong: bool, then := Callable(), skill := -1) -> void:
	if live == null or fitted.is_empty() or not moves: if then.is_valid(): then.call(); return
	var late := 0.0; var order := range(folk.size()); order.sort_custom(func(a: int, b: int) -> bool: return rank[a] < rank[b])
	for i: int in order:
		if not folk[i].visible or not gang[rank[i]].get("ours", true): continue
		if skill >= 0 and rank[i] == 0: late += 0.26; for k in 2: fx.add("ring", folk[i].position - Vector2(0, 16) * folk[i].scale.y, Vector2.ZERO, 0.28 + 0.12 * k, LIGHT[skill], 60.0 * big, 6.0 * big)
		acts[i] = SWING + late; hits.append([SWING * 0.55 + late, i, (strong or skill >= 0) and rank[i] == 0, then if rank[i] == 0 else Callable(), skill if rank[i] == 0 else -1]); late += 0.07
func _lands(h: Array) -> void:
	var p := folk[h[1]]; var to := heart() + Vector2(randf_range(-18, 14), randf_range(-26, 20)) * big; var first := rank[h[1]] == 0; var strong: bool = h[2]
	match int(gang[rank[h[1]]].get("role", 0)):
		0: var a := at_hand(p); for i in 5: fx.add("spark", a.lerp(to, 0.3 + i * 0.15), (to - a).normalized() * 420.0 * big, 0.16, Color("fff3d0"), 1.8 if first else 1.0)
		1: var a := at_hand(p) - Vector2(0, 14) * p.scale.y; for i in 7: fx.add("jet", a.lerp(to, i / 6.0), Vector2(randf_range(-14, 14), randf_range(-14, 14)) * big, 0.14 + 0.04 * i, Color("7fd4ff"), (6.0 if first else 3.6) * big, 1.5 * big)
		_: fx.slash(to, (34.0 if first else 20.0) * big, Color("ffffff"))
	if first or tower.beast.act == "": tower.beast.power = 1.0 if strong else 0.6 if first else 0.25; if tower.beast.act not in ["strike", "fall"] or strong: tower.beast.do("hurt")
	for i in (22 if strong else 9 if first else 3): fx.add("spark", to, Vector2.from_angle(randf_range(-PI * 1.2, PI * 0.2)) * randf_range(90, 460 if strong else 280) * big, randf_range(0.2, 0.5), tint, randf_range(1.4, 2.6), 1, 420.0 * big)
	if first:        # where your own blow lands there is light, and dust under its feet
		spot.position = to; spot.scale = Vector2.ONE * (105.0 if strong else 62.0) * big / 64.0; spot.modulate.a = 0.45 if strong else 0.32; hold = 0.08 if strong else 0.03; tower.beast.step(0.0)
		for i in (6 if strong else 2): fx.dust(tower.position + Vector2(randf_range(-40, 46) * big, 2.0), Vector2(randf_range(10, 70), randf_range(-26, -6)) * big, 11.0 if strong else 7.0, 0.7)
		fx.add("burst", to, Vector2.ZERO, 0.15, tint, 6.0 * big, (34.0 if strong else 17.0) * big).rot = randf() * TAU
	if int(h[4]) >= 0: _special(int(h[4]), at_hand(p), to)
	if strong: shake = 1.0; fx.add("ring", to, Vector2.ZERO, 0.5, Color("ffe9c4"), 8.0 * big, 120.0 * big)
	if (h[3] as Callable).is_valid(): (h[3] as Callable).call()


## The special attacks: a thick bright arrow that goes through it, a blast of blue fire, a blow that breaks stone.
const LIGHT: Array[Color] = [Color("ffe08a"), Color("9a8cff"), Color("dfeaff")]
func _special(role: int, from: Vector2, to: Vector2) -> void:
	var way := (to - from).normalized(); hold = 0.13; shake = 1.4; spot.modulate.a = 0.8; spot.scale *= 1.5
	match role:
		0:
			for i in 14: fx.add("spark", from.lerp(to + way * 60.0 * big, i / 13.0), way * 900.0 * big, 0.22 + 0.012 * i, LIGHT[0], 4.5)
			for i in 16: fx.add("spark", to, way.rotated(randf_range(-0.5, 0.5)) * randf_range(260, 700) * big, randf_range(0.25, 0.5), LIGHT[0], 2.6)
			fx.add("burst", to, Vector2.ZERO, 0.2, LIGHT[0], 8.0 * big, 46.0 * big)
		1:
			for i in 16: fx.add("jet", from.lerp(to, i / 15.0), Vector2(randf_range(-20, 20), randf_range(-20, 20)) * big, 0.2 + 0.02 * i, Color("7a6cff"), 10.0 * big, 3.0 * big)
			for i in 12: var v := Vector2.from_angle(i * TAU / 12.0); fx.add("jet", to + v * 8.0 * big, v * 130.0 * big, 0.55, Color("8f7dff"), 6.0 * big, 24.0 * big, 0.0, 3.0)
			for i in 2: fx.add("ring", to, Vector2.ZERO, 0.4 + 0.25 * i, LIGHT[1], 8.0 * big, (90.0 + 60.0 * i) * big)
		_:
			for i in 2: fx.add("slash", to, Vector2.ZERO, 0.3, Color("ffffff"), 50.0 * big, 50.0 * big).rot = -0.9 + 1.5 * i
			for i in 12: var q := fx.add("rock", to, Vector2(randf_range(-220, 220), randf_range(-260, -60)) * big, 0.9, Color("8d8a94"), randf_range(2.0, 4.6), 1.0, 620.0 * big); q.foot = tower.position.y
			for i in 8: fx.dust(tower.position + Vector2(randf_range(-60, 60) * big, 2.0), Vector2(randf_range(-80, 80), randf_range(-30, -8)) * big, 12.0, 0.9)


## It does not stand still: now and then it roars or strikes back, more often the weaker it is.
func _restless(d: float) -> void:
	if blow > 0.0: blow -= d; if blow <= 0.0: _struck_back()
	restless -= d; if restless > 0.0 or tower.beast.act != "" or not hits.is_empty(): return
	restless = randf_range(4.0, 8.0) * (1.0 - 0.4 * tower.beast.weak); if randf() < 0.45: tower.beast.do("roar"); return
	tower.beast.do("strike"); blow = Monster.BLOW
func _struck_back() -> void:
	shake = maxf(shake, 0.35)
	for i in folk.size(): if folk[i].visible: folk[i].kick = 1.0; folk[i].position.x = home[i] - (5.0 + 8.0 * Pal.hash1(i * 2.3)) * big; for q in 2: fx.dust(folk[i].position, Vector2(randf_range(-60, -10), randf_range(-20, -4)) * big, 7.0, 0.6)


## Below half of its health it is out of breath.
func _pant(d: float) -> void:
	breath -= d; if breath > 0.0 or tower.beast.weak < 0.5 or kind == "skeleton" or tower.beast.act != "" or not tower.beast.visible: return
	breath = lerpf(2.6, 1.5, tower.beast.weak); for i in 2: fx.add("puff", tower.position + tower.beast.mouth() * tower.scale - Vector2(6 + 5 * i, 0) * big, Vector2(-26 - 12 * i, 3) * big, 0.9, Color(1, 1, 1, 0.42), 2.0 * big, (5.0 + 2.0 * i) * big, -8.0 * big, 1.4)


## The fight begins: they run in, and it roars.
func arrive() -> void:
	if live == null or not moves: return
	for i in folk.size(): folk[i].position.x = home[i] - size.x * 0.32 - 12.0 * i
	tower.beast.do("roar"); shake = 0.8; restless = 5.0


func _fit() -> void:
	if not is_inside_tree(): return
	var z := size.max(custom_minimum_size); var dense := maxf(0.5, get_window().content_scale_factor); var now := [z, dense]
	if now == fitted: return
	var tall := z.y - foot; var h := tall / TALL; var half := ceilf(z.x / 2.0 / h / 10.0) * 10.0; var y := roundf(tall * (0.875 if z.y > 170.0 else 0.88))        # y is the ground
	# the guild stands on the left, the boss has the rest
	var meant := n % 12 >= 6; var s := Monster.span(kind, meant) if not beaten else Vector2(-58, 58); var size_ := 1.75 * h if folk.is_empty() else minf(1.75 * h, (z.x - maxf(5.0, words - 6.0)) * 0.42 / (folk.size() + 0.4) / 21.0); var step := 21.0 * size_; var from := maxf(5.0, words - 6.0) + ((folk.size() + 0.4) * step if not folk.is_empty() else 0.0); var room := z.x - from - 10.0
	var k := minf(room / (s.y - s.x), (y - 7.0 * h) / (Monster.tall(kind, meant) if not beaten else 92.0)); var mid := from + room * 0.5
	var place := Lair.key(n, half, (mid - z.x / 2.0) / h, (s.y - s.x) * k / h * 0.5, z.y < 150.0)
	if not Lair.made.has(place):        # a new place takes some milliseconds: one a frame, so that twelve pictures do not hold up the game
		if made_at == Engine.get_process_frames(): if not get_tree().process_frame.is_connected(_fit): get_tree().process_frame.connect(_fit, CONNECT_ONE_SHOT)
		if made_at == Engine.get_process_frames(): return
		made_at = Engine.get_process_frames()
	fitted = now; var fine := dense * minf(2.0, 4000.0 / (z.x * dense)); view.size = Vector2i((z * fine).ceil()); root.scale = Vector2.ONE * fine; if live: live.size = view.size; stage.scale = root.scale
	var u := 265.0 / y; sky.size = Vector2(z.x, y + 4.0); var m := sky.material as ShaderMaterial; m.set_shader_parameter("size", sky.size * u); m.set_shader_parameter("origin", Vector2(300 + 90 * (n % 5), 170)); m.set_shader_parameter("moon", Vector2(-900, 100))
	for q: Node2D in [back, air, front, over]: q.position = Vector2(z.x / 2, y); q.scale = Vector2.ONE * h
	var lair := Lair.of(place); back.mesh = lair[0]; front.mesh = lair[1]; front.position.y = tall + 1.0; air.put(lair[2], z.y < 150.0); over.put(lair[3], z.y < 150.0); big = 1.1 * h; if fx: fx.m = big
	tower.scale = Vector2(k, k); tower.position = Vector2(mid - (s.x + s.y) * 0.5 * k, y + 3.0 * h); if not folk.is_empty(): from = lerpf(from, tower.position.x + s.x * k, 0.55)
	for i in folk.size(): home[i] = from - (folk.size() - i - 0.2) * step; folk[i].scale = Vector2.ONE * size_; folk[i].position = Vector2(home[i], y + [8.0, 3.0][i % 2] * h)
	if dark: dusk.size = z; behind.position = Vector2(mid, y - 78.0 * h); behind.scale = Vector2((s.y - s.x) * k * 0.95, 150.0 * h) / 64.0; for q: Node2D in [air, over, front]: q.modulate = Color("26304f")
	elif lit: behind.visible = true; behind.position = Vector2(mid, y - 92.0 * h); behind.scale = Vector2((s.y - s.x) * k * 1.15, 175.0 * h) / 64.0
	_paint(); veil.queue_redraw()


func _draw() -> void: draw_texture_rect(view.get_texture(), Rect2(glass.position * 0.5 if glass else Vector2.ZERO, size).grow(shake * 5.0), false)        # the land shakes less than what stands on it
func _veil() -> void:
	var z := size; var c := Color(0.055, 0.075, 0.14); var strip := func(r: Rect2, a: Color, b: Color, down: bool) -> void: veil.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, a, b, b] if down else [a, b, b, a]))
	if words > 0.0:
		var stops := [[0.0, 0.95], [0.55, 0.92], [0.80, 0.70], [0.98, 0.28], [1.14, 0.0]]        # soft enough that no edge shows
		for i in stops.size() - 1: strip.call(Rect2(words * stops[i][0], 0, words * (stops[i + 1][0] - stops[i][0]), z.y), Color(c, stops[i][1]), Color(c, stops[i + 1][1]), false)
	if foot > 0.0: strip.call(Rect2(0, z.y - foot - 18, z.x, 18), Color(c, 0.0), Color(c, 0.70), true); veil.draw_rect(Rect2(0, z.y - foot, z.x, foot), Color(c, 0.94))
