class_name RaidShow extends Node2D
## A raid from start to end in about half a minute: getting in, opening the safe, getting away.
## It runs on a clock of its own, so that it can be hurried, slowed down for the blast, and stepped by a test. All of it is freed at the end; the people of the hideout only wait out of sight.

const HORSE := 1.25                     # a horse against its rider
const SPOTS := {train = Vector2(51, -9), bank = Vector2(-1, 0), coach = Vector2(1, 1), bridge = Vector2(26, -44), boat = Vector2(4, -16), mine = Vector2(41, 0)}        # where the powder goes, in the measures of the target

class Actor:
	var p: Person; var h: Mount; var z := 1.0; var role := -1; var sitting := false; var pose := "stand"; var path: Array[Vector2] = []; var speed := 120.0; var then := Callable(); var haul := false; var y0 := 0.0; var hop := 0.0; var n := 0

var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/raid_show.json"))
var w: World
var info := {}; var shape := ""; var week := 0; var stage := 4; var star := 1
var m := 1.0                             # sizes, 1 in the full window
var deep := 1.0                          # how deep the road is
var door := Vector2.ZERO
var spot := Vector2.ZERO
var clock := 0.0
var rush := 1.0                          # how much faster than life; 0 stops it
var held := 0.0                          # the moment of the blast takes longer: how much of that is left
var going := false
var plan: Array = []                     # [when, what], in order
var tweens: Array[Tween] = []
var gang: Array[Actor] = []
var guards: Array[Actor] = []
var crowd: Array[Actor] = []
var me: Actor
var boom: Actor                          # who opens the safe
var watch: Actor                         # who minds the guards
var bags: Array[Stuff.MoneyBag] = []
var bags_left := 0
var cam := Vector3(0, 0, 1)
var cam_v := Vector3.ZERO
var aim := Vector3(0, 0, 1)
var soft := 0.5
var track := Callable()
var hoof := 0.0
var beat := 0
var fuse: Fuse
var keg: Person.Part
var way: Way
var rays: Rays
var glow: Sprite2D
var back := Stuff.new(); var front := Stuff.new(); var cast := Node2D.new(); var bag_layer := Node2D.new(); var over := Node2D.new()
var flash := Flash.new()
var far_riders: Array[Mount] = []


func begin(world: World, target: Dictionary, n: int, for_star: int, bags_: int) -> void:
	w = world; info = target; m = w.ps / 1.6; deep = 1.0 if w is Vista else 0.36; shape = info.silhouette; week = n; star = for_star; stage = mini(10, 4 + star * 2); bags_left = bags_; back.m = m; front.m = m; going = true
	var at := Vector2(w.tower_x, w.base); door = at + w.tower.mouth() * w.ts; spot = at + SPOTS[shape] * w.ts
	way = Way.new(); way.make(self); add_child(way); rays = Rays.new(); rays.position = door; rays.scale = Vector2.ONE * m; add_child(rays); glow = Pal.glow(door, 430.0 * m, Color("ff9a45"), 0.0); add_child(glow); add_child(back); fuse = Fuse.new(); fuse.make(self); add_child(fuse); cast.y_sort_enabled = true; add_child(cast); add_child(front); add_child(bag_layer); add_child(flash); add_child(over)
	cam = Vector3(w.middle().x, w.middle().y, 1.0); aim = cam; _gang(); _guards(); w.cue.emit("raid")
	if w.motion: _play()
	else: _still()


# ---- the clock

func at_(t: float, f: Callable) -> void:
	var i := plan.size(); while i > 0 and plan[i - 1][0] > t: i -= 1
	plan.insert(i, [t, f])
func after(s: float, f: Callable) -> void: at_(clock + s, f)
func tween() -> Tween: var t := create_tween(); t.pause(); tweens.append(t); return t
func _process(d: float) -> void: advance(d * rush)
func advance(d: float) -> void:
	if held > 0.0: held -= d; d *= lerpf(1.0, 0.30, clampf(held / 0.5, 0.0, 1.0))
	while d > 0.0: var s := minf(d, 0.04); d -= s; _step(s)
## Straight to the end.
func finish() -> void: while going: advance(0.04)


func _step(d: float) -> void:
	clock += d
	while not plan.is_empty() and plan[0][0] <= clock: (plan.pop_front()[1] as Callable).call()
	for t: Tween in tweens.duplicate(): if not t.custom_step(d): tweens.erase(t)
	var live := w.motion; var loud := 0
	for a: Actor in gang + guards + crowd:
		if live or not a.path.is_empty(): _move(a, d)
		if a.h and a.h.visible:
			if live: a.h.step(d)
			if a.h.v > 110.0 * m:
				loud += 1; if randf() < d * 26.0: back.dust(a.h.position + Vector2(-14.0 * signf(a.h.scale.x) * m, 0), Vector2(-signf(a.h.scale.x) * randf_range(10, 60), randf_range(-46, -12)) * m, 13.0, 1.15)
				if randf() < d * 9.0: front.dust(a.h.position + Vector2(-6.0 * signf(a.h.scale.x) * m, 2), Vector2(-signf(a.h.scale.x) * randf_range(20, 70), randf_range(-30, -8)) * m, 8.0, 0.8)
	for h in far_riders: h.step(d)
	hoof -= d
	if loud > 0 and hoof <= 0.0: beat += 1; hoof = 0.11 if beat % 3 > 0 else 0.20; w.cue.emit("hoof")
	back.step(d); front.step(d); fuse.step(d, self); rays.step(d); flash.step(d)
	for b: Stuff.MoneyBag in bags.duplicate():
		b.step(d); if b.age >= b.life and not b.taken: bags.erase(b); b.queue_free()
	if track.is_valid(): aim = track.call()
	if live and going: _camera(d)


## Follows its aim without a jerk.
func _camera(d: float) -> void:
	var o := 2.0 / soft; var x := o * d; var e := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x); var off := cam - aim; var q := (cam_v + off * o) * d; cam_v = (cam_v - q * o) * e; cam = aim + (off + q) * e; w.look(Vector2(cam.x, cam.y), cam.z)
func look(x: float, y: float, z: float, time := 0.5) -> void: track = Callable(); aim = Vector3(x, y, z); soft = time


# ---- who is there

func _gang() -> void:
	var list := w.gang; var n := list.size(); var b := -1
	for i in n: if int(list[i].get("role", -1)) == 1 and (i > 0 or n == 1): b = i; break
	if b < 0: b = 0 if n > 0 and int(list[0].get("role", -1)) == 1 else mini(1, n - 1)
	for i in n:
		var q: Dictionary = list[i]; var a := Actor.new(); a.n = i; a.z = w.ps * (0.95 + 0.10 * Pal.hash1(i * 5.7)); a.p = Person.new().setup(q.name, q.cloak, q.flame, i, q.get("look", {})); a.p.lamp.visible = false; a.p.mask(true)
		a.h = Mount.new().make(i, a.z * HORSE, (q.cloak as Color).lerp(Color("a8452f"), 0.25)); cast.add_child(a.h); a.h.add_child(a.p); _sit(a); gang.append(a)
	me = gang[0]; boom = gang[b]; gang.erase(boom); gang.insert(mini(1, gang.size()), boom); watch = gang[2] if n > 2 else me


func _lane(i: int) -> float: return w.ground + (21.0 if i % 2 == 0 else 8.0) * deep
func _slot(i: int) -> float: return door.x - (222.0 + i * 38.0) * m


func _guards() -> void:
	for i in 2 + star:
		var a := Actor.new(); a.n = i; a.z = w.ps * 1.0; a.p = Person.new().setup("", Color("41587c"), Color("e8d27a"), 60 + i, {skin = [1, 4, 0, 2, 3][i % 5], hair = 1, tint = i % 4, hat = 2, beard = (i + 1) % 2}); a.p.lamp.visible = false; a.p.scale = Vector2(-a.z, a.z); a.p.position = Vector2(door.x + [56.0, -74.0, 104.0, 146.0, -118.0][i % 5] * m, w.ground + (3.0 + 4.0 * (i % 2)) * deep); cast.add_child(a.p); guards.append(a)
		var star_ := Badge.new(); a.p.body.add_child(star_)
		var gun := Person.Part.new("rifle"); gun.position = Vector2(5.6, -9.5); a.p.add_child(gun); a.p.set_meta("gun", gun)


func _crowd() -> void:
	var x0 := w.front0 + (74.0 if w is Vista else 40.0)
	for i in 13:
		var a := Actor.new(); a.n = i; a.z = w.ps * (0.72 if i % 4 == 1 else 0.98); a.p = Person.new().setup("", Pal.CLOAKS[(i * 5 + 3) % 12].darkened(0.1), Pal.EMBER, 40 + i); a.p.lamp.visible = false; a.p.scale = Vector2(-a.z, a.z); a.p.position = Vector2(x0 + (i * 35.0 + 9.0 * Pal.hash1(i * 4.7)) * m, w.ground + (1.0 + 2.0 * (i % 3)) * deep); a.y0 = a.p.position.y; a.pose = "cheer"; a.p.modulate.a = 0.0; cast.add_child(a.p); crowd.append(a)


func _sit(a: Actor) -> void: a.sitting = true; a.pose = "reins"; a.path.clear(); a.h.seat(a.p, a.z); a.p.get_child(0).visible = false; a.p.set_job(Person.Job.REST); a.p.lamp.visible = false


func _move(a: Actor, d: float) -> void:
	if a.sitting: a.p.pose(a.pose, d, true); return
	if a.path.is_empty():
		if a.y0 > 0.0: a.p.position.y = a.y0 - (absf(sin(a.p.t * 5.5)) * 6.0 * m if a.pose == "cheer" else 0.0)
		a.p.pose(a.pose, d); return
	var to := a.path[0]; var v := to - a.p.position; var far := a.speed * m * d
	if v.length() > far: a.p.position += v.normalized() * far
	else:
		a.p.position = to; a.path.pop_front()
		if a.path.is_empty(): var f := a.then; a.then = Callable(); if f.is_valid(): f.call()
	if absf(v.x) > 1.0: a.p.scale.x = a.z * signf(v.x)
	a.p.pose("flee" if a.pose == "up" else ("climb" if absf(v.y) > absf(v.x) * 1.6 and v.length() > 3.0 else ("haul" if a.haul else "run")), d)


func walk(a: Actor, to: Array[Vector2], speed: float, then := Callable()) -> void: a.path = to; a.speed = speed; a.then = then
func face(a: Actor, way_: float) -> void: a.p.scale.x = absf(a.p.scale.x) * way_


## Off the horse, onto their feet.
func _down(a: Actor, dx: float, then := Callable()) -> void:
	if not a.sitting: if then.is_valid(): then.call()
	if not a.sitting: return
	var from := cast.to_local(a.p.global_position); a.sitting = false; a.pose = "stand"; a.h.seat(null, 1.0); a.p.reparent(cast, false); a.p.scale = Vector2(a.z, a.z); a.p.position = from; a.p.get_child(0).visible = true
	var to := Vector2(a.h.position.x + dx * m, w.ground + 25.0 * deep); var t := tween(); t.tween_method(func(u: float) -> void: a.p.position = from.lerp(to, u) - Vector2(0, 40.0 * m * u * (1.0 - u)), 0.0, 1.0, 0.36)
	t.tween_callback(func() -> void: back.dust(a.p.position, Vector2(10, -14) * m, 7.0, 0.5); if then.is_valid(): then.call())


## And up again.
func _up(a: Actor, then := Callable()) -> void:
	var from := a.p.position; a.path.clear(); a.pose = "stand"; var t := tween(); t.tween_method(func(u: float) -> void: a.p.position = from.lerp(a.h.position - Vector2(0, 18.4 * a.h.size_), u) - Vector2(0, 46.0 * m * u * (1.0 - u)), 0.0, 1.0, 0.34)
	t.tween_callback(func() -> void:
		a.haul = false; a.h.sacks = maxi(a.h.sacks, 1); a.p.reparent(a.h, false); a.p.rotation = 0.0; _sit(a); if then.is_valid(): then.call())


## One shot into the air.
func shoot(a: Actor) -> void:
	a.pose = "aim"; a.p.hold("gun"); a.p.pose("aim", 0.0, a.sitting); var tip := to_local(a.p.arm.to_global(Vector2(0, 16.0))); a.p.kick = 0.55; w.cue.emit("shot")
	var f := front.add("flash", tip, Vector2.ZERO, 0.075, Color.WHITE, 4.0, 15.0 * m); f.rot = randf() * TAU
	var g := Pal.glow(tip, 90.0 * m, Color("ffcf7a"), 0.9); add_child(g); var t := tween(); t.tween_property(g, "modulate:a", 0.0, 0.16); t.tween_callback(g.queue_free)
	for i in 5: front.add("smoke", tip + Vector2(randf_range(-2, 2), -3.0 * i) * m, Vector2(randf_range(-14, 14), randf_range(-60, -24)) * m, randf_range(0.7, 1.2), Color("e6d6c4", 0.62), 3.0 * m, randf_range(8, 13) * m, 0.0, 2.2)


func rear(a: Actor, how := 1.0, long := 1.2) -> void:
	var t := tween(); t.tween_property(a.h, "rear", how, 0.34).set_trans(Tween.TRANS_BACK if how > 0.6 else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT); t.tween_interval(long); t.tween_property(a.h, "rear", 0.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if how > 0.6: t.tween_callback(func() -> void: w.cue.emit("hoof"); for i in 7: front.dust(a.h.position + Vector2(18.0 * signf(a.h.scale.x), 0) * m, Vector2(randf_range(-50, 50), randf_range(-30, -6)) * m, 9.0, 0.8))


func shout(s: String, who: Node2D, up: float, long := 1.2) -> void:
	var b := Shout.new(); b.s = s; b.who = who; b.up = up * m; b.k = m; over.add_child(b); b.place(self); var t := tween(); b.scale = Vector2.ZERO; t.tween_property(b, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_interval(long); t.tween_property(b, "modulate:a", 0.0, 0.2); t.tween_callback(b.queue_free)


func part(i: int, line := "") -> void: w.scene_line.emit(words.parts[i], line)


# ---- the show

func _play() -> void:
	var left := (-275.0 if w is Vista else -40.0); var d := door.x
	for i in gang.size(): var h := gang[i].h; h.position = Vector2(left - i * 47.0 * m, _lane(i)); h.goal = h.position.x; h.brake = 380.0 * m
	var gone := tween(); gone.tween_property(w.folk, "modulate:a", 0.0, 0.45); gone.tween_callback(w.folk.hide)
	# one: the ride up
	look(170, 478, 1.5, 0.55); at_(0.35, part.bind(0, info.tower)); at_(0.5, func() -> void: for i in gang.size(): gang[i].h.go(_slot(i), (_slot(0) - left) / 3.0))
	at_(1.15, func() -> void: soft = 0.42; track = func() -> Vector3: var u := clampf(inverse_lerp(left, _slot(0), me.h.position.x), 0.0, 1.0); return Vector3(clampf(me.h.position.x + lerpf(40.0, 165.0, u), 170.0, d - 70.0), 480, lerpf(1.5, 1.72, u)))
	at_(1.4, func() -> void: w.tower.show_state(shape, 0.0, stage, false, week))        # the powder is with them now
	for q: Array in [[1.75, 1], [2.05, 2], [2.6, 3], [2.85, 1]]: if q[1] < gang.size(): at_(q[0], shoot.bind(gang[q[1]]))
	at_(3.05, func() -> void: for g in guards: face(g, -1.0); shout("!", g.p, 48.0, 0.7))
	at_(3.75, func() -> void: rear(me, 1.0, 1.35)); at_(4.15, shoot.bind(me)); at_(4.25, func() -> void: shout(words.hands_up, me.p, 62.0, 1.5)); at_(4.6, shoot.bind(gang[mini(2, gang.size() - 1)])); at_(4.95, shoot.bind(me))
	at_(4.0, func() -> void: look(d - 105.0, 505, 1.95, 0.7))
	for i in guards.size(): at_(4.45 + i * 0.22, _give_up.bind(guards[i], i == guards.size() - 1))
	at_(6.0, func() -> void: for a in gang: a.p.hold("arm"); if a.sitting: a.pose = "reins")
	if watch != me: at_(5.6, func() -> void: _down(watch, 20.0, func() -> void: walk(watch, [Vector2(d + 8.0 * m, w.ground + 24.0 * deep)], 170.0, func() -> void: watch.pose = "aim"; watch.p.hold("gun"))))
	for g in guards: if g.p.position.x < d: at_(6.0, func() -> void: walk(g, [Vector2(d + (66.0 + 10.0 * g.n) * m, g.p.position.y)], 74.0, func() -> void: face(g, -1.0)))
	# two: the powder, the fuse, the blast
	at_(6.5, part.bind(1)); at_(5.9, func() -> void: _down(boom, 22.0, _powder)); at_(6.8, func() -> void: look(d - 60.0, 510 if shape != "bridge" else 485, 2.05 if shape != "bridge" else 1.75, 0.6))


## Hands up, and the rifle falls. The last one runs.
func _give_up(g: Actor, runs: bool) -> void:
	g.pose = "up"; var gun: Node2D = g.p.get_meta("gun"); if gun: gun.queue_free(); g.p.set_meta("gun", null); var b := front.add("rifle", g.p.position - Vector2(4, 26) * m, Vector2(randf_range(-50, -20), -90) * m, 26.0, Color.WHITE, 4, 4, 620.0 * m); b.spin = -5.0; b.foot = w.ground + 13.0 * deep
	w.cue.emit("wood")
	if runs: _flee(g, 0.35)
func _flee(g: Actor, wait: float) -> void:
	after(wait, func() -> void:
		var hat := front.add("hat", g.p.position - Vector2(0, 44) * m, Vector2(-40, -150) * m, 24.0, Color("3b2a22"), 4, 4, 420.0 * m); hat.spin = -3.5; hat.foot = w.ground + 11.0 * deep; (g.p.body as Person.Part).look = (g.p.body as Person.Part).look.merged({hat = 0}, true); g.p.body.queue_redraw()
		walk(g, [Vector2(door.x + 520.0 * m, g.p.position.y)], 210.0, func() -> void: g.p.hide()); var t := tween(); t.tween_interval(0.9); t.tween_property(g.p, "modulate:a", 0.0, 0.6))


## The keg to the door, and the fuse unrolled on the way back.
func _powder() -> void:
	boom.haul = true; boom.p.carry("keg"); boom.p.load_.visible = true
	walk(boom, way.path.duplicate(), 150.0, func() -> void:
		boom.haul = false; boom.p.load_.visible = false; boom.pose = "kneel"; keg = Person.Part.new("keg"); keg.scale = Vector2.ONE * boom.z; keg.position = spot - Vector2(0, 5.0 * boom.z); way.add_sibling(keg); w.cue.emit("wood")
		after(0.45, func() -> void:
			var home := way.path.duplicate(); home.reverse(); home.append(fuse.pts[0] - Vector2(10.0 * m, 0)); fuse.hand = boom.p; look(door.x - 95.0 * m, 520, 2.1, 0.5)
			walk(boom, home, 165.0, func() -> void:
				fuse.hand = null; fuse.shown = 0.0; face(boom, 1.0); boom.pose = "kneel"; boom.p.hold("match"); look(fuse.pts[0].x + 30.0 * m, 545, 2.55, 0.55); after(0.55, _light))))


func _light() -> void:
	w.cue.emit("fuse"); fuse.lit = true; shout(words.get_down, boom.p, 44.0, 1.0); track = func() -> Vector3: var p := fuse.spark(); return Vector3(p.x + 26.0 * m, clampf(p.y - 55.0, 495.0, 545.0), 2.35 if shape != "bridge" else 1.95)
	soft = 0.35; var t := tween(); t.tween_interval(0.35); t.tween_property(fuse, "burnt", 1.0, 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	after(0.5, func() -> void:
		boom.p.hold("arm"); walk(boom, [Vector2(_slot(0) + 26.0 * m, w.ground + 24.0 * deep)], 120.0, func() -> void: face(boom, 1.0); boom.pose = "duck"))
	for i in guards.size(): if guards[i].path.is_empty() and guards[i].p.visible: _flee(guards[i], 0.15 + 0.2 * i)
	if watch != me: after(0.9, func() -> void: watch.p.hold("arm"); walk(watch, [Vector2(door.x + 190.0 * m, w.ground + 24.0 * deep)], 170.0, func() -> void: face(watch, -1.0); watch.pose = "duck"))
	after(2.85, func() -> void: fuse.lit = false; fuse.hide(); look(door.x - 12.0, clampf(door.y - 10.0, 495.0, 530.0), 2.2 if shape != "bridge" else 1.95, 0.4)); after(3.3, _blast)        # one breath of quiet


func _blast() -> void:
	w.tower.show_state(shape, 1.0, stage, true, week); if keg: keg.queue_free(); keg = null
	w.cue.emit("blast"); after(0.12, w.cue.emit.bind("wood")); w.shake = 13.0 if w is Vista else 5.0; flash.a = 0.85; way.broken = true; look(door.x - 45.0 * m, 478, 1.42, 0.2)
	held = 1.05; var big := 1.0 + star * 0.08
	var t := tween(); glow.modulate.a = 1.0; t.tween_property(glow, "modulate:a", 0.34, 2.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); tween().tween_property(rays, "a", 1.0, 1.0).set_delay(0.7)
	for i in 26: var u := randf() * TAU; var s := randf_range(40, 330); back.add("smoke", door + Vector2.from_angle(u) * 16.0 * m, (Vector2.from_angle(u) * s * Vector2(1.2, 0.8) + Vector2(0, -170)) * m, randf_range(1.9, 3.4), Color("4d342e").lerp(Color("7d5747"), randf()), 20.0 * m, randf_range(44, 80) * big * m, -30.0 * m, 1.8)
	for i in 34: var u := randf_range(-PI * 1.08, PI * 0.08); var s := randf_range(30, 560); front.add("fire", door + Vector2.from_angle(u) * randf_range(0, 14) * m, (Vector2.from_angle(u) * s * Vector2(1.2, 0.95) + Vector2(0, -90)) * m, randf_range(0.6, 1.25), Color.WHITE, 16.0 * m, randf_range(28, 66) * big * m, -40.0 * m, 3.4)
	for i in 26: var q := 1.0 if i % 2 == 0 else -1.0; front.dust(Vector2(door.x + q * 20.0 * m, w.ground + randf_range(2, 20) * deep), Vector2(q * randf_range(120, 560), randf_range(-40, -4)) * m, randf_range(16, 30), 1.7)
	for i in 46: var u := randf_range(-PI * 1.05, PI * 0.05); front.add("spark", door, Vector2.from_angle(u) * randf_range(260, 820) * m, randf_range(0.4, 1.1), Color("fff0b0"), randf_range(1.6, 3.2), 1, 620.0 * m, 0.6)
	for i in 18:
		var u := randf_range(-PI, 0.0); var b := front.add("plank", door, Vector2.from_angle(u) * randf_range(180, 560) * m, randf_range(5.0, 8.0), [Color("6b4a33"), Color("8a5c3e"), Color("4f3527"), Color("7d3a2a")][i % 4], 4, 4, 700.0 * m, 0.2); b.z = Vector2(randf_range(9, 24), randf_range(2.6, 5.0)); b.spin = randf_range(-14, 14); b.foot = w.ground + randf_range(0, 26) * deep
	var leaf := front.add("plank", door, Vector2(-250, -420) * m, 7.0, Color("5d3826"), 4, 4, 640.0 * m); leaf.z = Vector2(24, 40); leaf.spin = -7.0; leaf.foot = w.ground + 16.0 * deep        # the door itself
	for i in 90: var u := randf_range(-PI * 0.98, -PI * 0.02); var b := front.add("note", door, Vector2.from_angle(u) * randf_range(160, 980) * m, randf_range(8.0, 15.0), [Color("a9c286"), Color("8fae78"), Color("cfd9a0")][i % 3], 4, 4, 58.0 * m, 1.75); b.spin = randf_range(-2.2, 2.2); b.foot = w.ground + randf_range(-2, 34) * deep
	for i in 22: var u := randf_range(-PI * 0.9, -PI * 0.1); var b := front.add("coin", door, Vector2.from_angle(u) * randf_range(160, 460) * m, randf_range(4.0, 7.0), Color.WHITE, 4, 4, 620.0 * m); b.rot = randf() * TAU; b.foot = w.ground + randf_range(2, 28) * deep
	for a in gang: if a.sitting: a.pose = "reins"; rear(a, 0.28 + 0.2 * Pal.hash1(a.n * 3.1), 0.12)
	var first := ceili(bags_left / 2.0); for i in first: _bag(door, Vector2(door.x + [-225.0, 150.0, -110.0, 245.0, 40.0][i % 5] * m, w.ground + [27.0, 24.0, 31.0, 30.0, 33.0][i % 5] * deep), 0.95 + 0.12 * i, 9.0)
	after(1.5, func() -> void: w.cue.emit("cheer"); for a: Actor in gang: a.pose = "cheer")
	after(2.3, _loot)


## Everybody on foot runs to the door and takes a sack.
func _loot() -> void:
	look(door.x - 60.0 * m, 490, 1.55, 0.9); for a in gang: if a.sitting: a.pose = "reins"
	var on_foot := gang.filter(func(a: Actor) -> bool: return not a.sitting)
	for a: Actor in gang.slice(3): if on_foot.size() < 5 and a.sitting: on_foot.append(a)
	var i := 0
	for a: Actor in on_foot:
		var stop := Vector2(door.x + [-14.0, 16.0, -40.0, 40.0, -64.0][i % 5] * m, w.ground + (7.0 + 5.0 * (i % 3)) * deep)
		after(0.12 * i, func() -> void: _down(a, 16.0, func() -> void: walk(a, [stop], 200.0, func() -> void:
			a.pose = "give"; after(0.3, func() -> void: a.haul = true; a.p.carry("sack"); a.p.load_.visible = true; w.cue.emit("page"); walk(a, [a.h.position + Vector2(14.0 * m, 4.0 * deep)], 190.0, _up.bind(a)))))); i += 1
	after(2.5, _away)


# three: with the money, past the town
func _away() -> void:
	part(2); var out := (w.W + 210.0 if w is Vista else w.W + 90.0); var d := door.x; _crowd(); var order := gang.filter(func(a: Actor) -> bool: return a != me); order.sort_custom(func(a: Actor, b: Actor) -> bool: return a.h.position.x + (0.0 if a.sitting else -400.0) > b.h.position.x + (0.0 if b.sitting else -400.0))
	if order.is_empty(): order.append(me)
	var lead: Actor = order[0]; var speed := 300.0 * m
	for i in order.size(): _leave(order[i], 0.15 + 0.17 * i, out, speed)
	soft = 0.6; track = func() -> Vector3: return Vector3(clampf(lead.h.position.x - 20.0, d - 80.0, 1130.0), 482, 1.5)
	var open_ := tween(); open_.tween_method(func(_u: float) -> void: w.set_front(maxf(w.front, minf(lead.h.position.x + 250.0 * m, w.W + 260.0))), 0.0, 1.0, 6.0); open_.tween_callback(w.set_front.bind(w.W + 260.0)); tween().tween_method(w.set_lit, w.lit, 1.0, 5.0)
	for a in crowd: var t := tween(); t.tween_interval(0.5 + 0.16 * a.n); t.tween_property(a.p, "modulate:a", 1.0, 0.5)
	after(2.2, w.cue.emit.bind("bell")); after(2.6, w.cue.emit.bind("cheer")); for i in 24: after(1.6 + 0.12 * i, w.town.set_lit.bind(i + 1))
	var second := bags_left - ceili(bags_left / 2.0)
	for i in second: after(1.35 + 0.42 * i, func() -> void:        # a bag slips off now and then
		var x: float = [880.0, 948.0, 1068.0, 1136.0, 1204.0][i % 5] if w is Vista else d + (60.0 + 80.0 * i) * m; var from := Vector2(x, w.ground - 34.0 * m)
		for a in gang: if a.sitting and absf(a.h.position.x - x) < 150.0 * m: from = a.h.position + Vector2(-12, -44) * m; break
		_bag(from, Vector2(x, w.ground + [30.0, 25.0, 33.0, 27.0, 31.0][i % 5] * deep), 0.75, 99.0))
	for i in 5: after(1.9 + 0.3 * i, func() -> void: if i < order.size(): for j in 6: var b := front.add("coin", (order[i] as Actor).h.position - Vector2(0, 60) * m, Vector2(randf_range(60, 240), randf_range(-260, -120)) * m, 4.0, Color.WHITE, 4, 4, 520.0 * m); b.foot = w.ground + randf_range(0, 12) * deep)
	# you go last, and stop where everybody can see you
	var hero := 1006.0 if w is Vista else w.front0 + 4.0
	after(1.5, func() -> void: if not me.sitting: _up(me))
	after(2.3, func() -> void: me.h.sacks = 2; me.h.go(hero, speed * 0.92))
	after(4.0, func() -> void: look(hero + 42.0, 505, 1.95, 0.75))
	after(5.0, func() -> void: me.p.hold("hat" if (me.p.body as Person.Part).look.get("hat", 0) in [1, 3] else "arm"); me.p.mask(false); me.pose = "hat"; rear(me, 1.0, 1.5); w.cue.emit("cheer"))
	after(5.3, func() -> void: for i in 7: var a := crowd[(i * 5) % crowd.size()]; var b := front.add("hat", a.p.position - Vector2(0, 50.0 * a.z / 1.6), Vector2(randf_range(-26, 26), randf_range(-330, -230)) * m, 3.4, Pal.CLOAKS[(i * 7) % 12].darkened(0.35), 4, 4, 430.0 * m); b.spin = randf_range(-5, 5); b.foot = w.ground + 4.0 * deep)
	after(7.0, func() -> void: look(w.middle().x, w.middle().y, 1.0, 1.05)); after(7.2, _ridge); after(9.4, _done)


func _leave(a: Actor, wait: float, to: float, speed: float) -> void:
	after(wait, func() -> void:
		if not a.sitting: _leave(a, 0.2, to, speed); return
		a.h.go(to, speed); a.pose = "reins"; a.haul = false; var t := tween(); t.tween_interval(maxf(0.05, (door.x - 40.0 * m - a.h.position.x) / speed + 0.25)); t.tween_callback(func() -> void: a.h.sacks = 2; a.pose = "cheer" if a.n % 3 == 1 else "reins"))


## The others, small and far away, ride along the horizon into the sunset.
func _ridge() -> void:
	if not w is Vista or not (w as Vista).beacons: return
	var v := w as Vista; var edge: Callable = v.beacons.get_meta("ridge")
	for i in gang.size() - 1:
		var h := Mount.new().make(i + 1, 0.40, Color("2a1512")); h.col = Color("2a1512"); h.white = false; h.position = Vector2(1190.0 + i * 17.0 + 7.0 * Pal.hash1(i * 3.7), 0); h.modulate = Color(0.55, 0.42, 0.42); h.sacks = 1; v.beacons.add_child(h); h.position.y = edge.call(h.position.x); var a := gang[i + 1]; var p := Person.new().setup("", a.p.cloak, Pal.EMBER, i, (a.p.body as Person.Part).look); p.lamp.visible = false; p.get_child(0).visible = false; h.add_child(p); h.seat(p, 0.32); p.pose("reins", 0.1, true); h.go(-400.0, 52.0); far_riders.append(h); h.set_meta("edge", edge)


func _done() -> void:
	if not going: return
	going = false; track = Callable(); for b in bags: b.life = minf(b.life, b.age + 0.4)
	if me.sitting: me.pose = "hat" if w.motion else "reins"
	w.scene_done.emit()


## With moving pictures off: three still ones, long enough to click the bags.
func _still() -> void:
	w.folk.hide(); var d := door.x; w.tower.show_state(shape, 0.0, stage, false, week)
	for i in gang.size(): var a := gang[i]; a.h.position = Vector2(_slot(i), _lane(i)); a.h.goal = a.h.position.x; a.pose = "aim" if i < 3 else "reins"; a.p.hold("gun" if i < 3 else "arm")
	for g in guards: g.pose = "up"; (g.p.get_meta("gun") as Node2D).hide()
	_show_still(); at_(0.2, part.bind(0, info.tower))
	at_(2.6, func() -> void:
		part(1); w.tower.show_state(shape, 1.0, stage, true, week); w.cue.emit("blast"); glow.modulate.a = 0.34; rays.a = 1.0; way.broken = true
		for g in guards: g.p.hide()
		for a in gang: a.p.hold("arm"); a.pose = "reins"
		for i in bags_left: _bag(door, Vector2(d + (-250.0 + 62.0 * i) * m, w.ground + (24.0 + 7.0 * (i % 2)) * deep), 0.0, 99.0)
		_show_still())
	at_(6.2, func() -> void:
		part(2); _crowd(); w.set_front(w.W + 260.0); w.set_lit(1.0); w.town.set_lit(24); w.cue.emit("bell")
		for a in crowd: a.p.modulate.a = 1.0
		for i in gang.size(): gang[i].h.position.x = d + (80.0 - 40.0 * i) * m; gang[i].h.goal = gang[i].h.position.x; gang[i].h.sacks = 2
		_show_still())
	at_(11.0, _done)
func _show_still() -> void: for a: Actor in gang + guards + crowd: a.p.pose(a.pose, 0.3, a.sitting); if a.h: a.h.step(0.0)


# ---- money bags

func _bag(from: Vector2, to: Vector2, long: float, life: float) -> void:
	var b := Stuff.MoneyBag.new(); b.m = m; b.foot = to.y; b.life = life; b.motion = w.motion; bag_layer.add_child(b); bags.append(b)
	if long <= 0.0: b.position = to; b.still = true; b.step(0.3); return
	b.position = from; var g := 720.0 * m; b.v = Vector2((to.x - from.x) * 0.72 / long, (to.y - from.y - 0.5 * g * long * long) / long)        # it bounces the rest of the way


## The bag at this place, or null.
func bag_at(p: Vector2) -> Stuff.MoneyBag:
	var best: Stuff.MoneyBag = null; var near := Stuff.MoneyBag.EASY
	for b in bags: var far := (p - b.position - Vector2(0, -13.0 * b.m)).length(); if far < near and not b.taken: best = b; near = far
	return best


func take(b: Stuff.MoneyBag) -> void:
	b.taken = true; b.still = true; bags.erase(b); var at := b.position - Vector2(0, 14) * m; var t := create_tween().set_parallel(); t.tween_property(b, "position:y", b.position.y - 30.0 * m, 0.22).set_ease(Tween.EASE_OUT); t.tween_property(b, "modulate:a", 0.0, 0.22); t.chain().tween_callback(b.queue_free)
	if w.motion: for i in 12: var c := front.add("coin", at, Vector2.from_angle(randf_range(-PI, 0.0)) * randf_range(110, 300) * m, randf_range(0.5, 0.9), Color.WHITE, 4, 4, 700.0 * m); c.rot = randf() * TAU


# ---- things

## A rope with powder in it. shown and burnt go from the match (0) to the keg (1).
class Fuse extends Node2D:
	var pts := PackedVector2Array(); var length := 0.0; var shown := 1.0; var burnt := 0.0; var lit := false; var hand: Person; var fire: Sprite2D; var halo: Sprite2D; var m := 1.0; var hiss := 0.0
	func make(s: RaidShow) -> void:
		m = s.m; var g := s.w.ground + 23.0 * s.deep; var d := s.spot.x; var c := Curve2D.new(); var h := Vector2(16, 0) * m
		for q: Array in [[-165, 0], [-128, 5], [-92, -5], [-52, 3], [-20, -7]]: c.add_point(Vector2(d + q[0] * m, g + q[1] * s.deep), -h, h)
		if s.spot.y < s.w.ground - 30.0 * m: c.add_point(Vector2(d + 5.0 * m, s.w.ground - 4.0), Vector2(-10, 4) * m, Vector2(3, -14) * m)
		c.add_point(s.spot - Vector2(0, 12) * m, Vector2(-5, 8) * m); pts = c.get_baked_points(); for i in pts.size() - 1: length += pts[i].distance_to(pts[i + 1])
		fire = Pal.fire(Vector2.ZERO, 15 * m, 20 * m, Color("ffc45e")); halo = Pal.glow(Vector2.ZERO, 62 * m, Color("ffb454"), 0.9); add_child(halo); add_child(fire)
	func along(u: float) -> Vector2:
		var left := u * length
		for i in pts.size() - 1:
			var s := pts[i].distance_to(pts[i + 1]); if left <= s: return pts[i].lerp(pts[i + 1], left / maxf(s, 0.001))
			left -= s
		return pts[-1]
	func spark() -> Vector2: return along(burnt)
	func step(d: float, s: RaidShow) -> void:
		fire.visible = lit; halo.visible = lit
		if lit:
			var p := spark(); fire.position = p + Vector2(0, 5) * m; halo.position = p; halo.scale = Vector2.ONE * m * randf_range(0.85, 1.15); hiss -= d; if hiss <= 0.0: hiss = 0.42; s.w.cue.emit("fuse")
			if randf() < d * 60.0: s.front.add("spark", p, Vector2.from_angle(randf_range(-PI, 0.0)) * randf_range(60, 190) * m, randf_range(0.2, 0.45), Color("fff0b0"), 1.5, 1, 420.0 * m)
			if randf() < d * 16.0: s.back.add("smoke", p, Vector2(randf_range(-16, 4), randf_range(-34, -14)) * m, 1.0, Color("e6d6c4", 0.45), 2.0 * m, randf_range(5, 9) * m)
		queue_redraw()
	func _draw() -> void:
		var rope := PackedVector2Array(); var ash := PackedVector2Array(); var gone := burnt * length; var run := 0.0; var from := hand.position.x if hand else -1e9
		if shown >= 1.0 and hand == null: return
		for i in pts.size():
			if i > 0: run += pts[i].distance_to(pts[i - 1])
			if run < gone: ash.append(pts[i])
			elif pts[i].x >= from: rope.append(pts[i])
		if hand and rope.size() > 0: rope.insert(0, hand.position + Vector2(8, -14) * m)
		if ash.size() > 1: draw_polyline(ash, Color(0.10, 0.05, 0.04, 0.55), 2.4 * m, true)
		if rope.size() > 1: draw_polyline(rope, Color("4a2f1c"), 3.6 * m, true); draw_polyline(rope, Color("e6cc94"), 2.0 * m, true)


## How to get to the door: a ladder up the bridge, a plank onto the boat, nothing elsewhere.
class Way extends Art:
	var path: Array[Vector2] = []; var broken := false: set = _broken; var a := Vector2.ZERO; var b := Vector2.ZERO; var kind := ""; var m := 1.0
	func _broken(on: bool) -> void: broken = on; visible = not on or kind == "plank"
	func make(s: RaidShow) -> void:
		m = s.m; kind = s.shape; var g := s.w.ground; var p := s.spot
		if kind == "bridge": a = Vector2(p.x - 13.0 * m, g + 8.0 * s.deep); b = Vector2(p.x - 13.0 * m, p.y - 3.0 * m); path = [a, b + Vector2(0, 3) * m]; kind = "ladder"
		elif kind == "boat": a = Vector2(p.x - 74.0 * m, g + 12.0 * s.deep); b = Vector2(p.x - 14.0 * m, p.y); path = [a, b]; kind = "plank"
		else: path = [Vector2(p.x - 15.0 * m, maxf(p.y + 5.0 * s.deep, g + 4.0 * s.deep))]
	func _draw() -> void:
		if kind == "plank": draw_colored_polygon(PackedVector2Array([a + Vector2(-8, 2) * m, a + Vector2(6, 5) * m, b + Vector2(14, 3) * m, b + Vector2(8, -1) * m]), Color("8d6443")); draw_line(a + Vector2(-8, 2) * m, b + Vector2(8, -1) * m, Color("c49a6c"), 1.6 * m, true)
		elif kind == "ladder":
			for x: float in [-5.5, 5.5]: draw_line(a + Vector2(x, 0) * m, b + Vector2(x, -8) * m, Color("4b2f1e"), 4.0 * m, true); draw_line(a + Vector2(x, 0) * m, b + Vector2(x, -8) * m, Color("c49a6c"), 2.2 * m, true)
			var y := a.y - 7.0 * m
			while y > b.y - 6.0 * m: draw_line(Vector2(a.x - 5.5 * m, y), Vector2(a.x + 5.5 * m, y), Color("b98d60"), 2.0 * m, true); y -= 9.0 * m


## Gold light out of an open safe.
class Rays extends Node2D:
	var a := 0.0; var t := 0.0
	func _init() -> void: var x := CanvasItemMaterial.new(); x.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; material = x
	func step(d: float) -> void: visible = a > 0.0; t += d; if visible: queue_redraw()
	func _draw() -> void:
		var c := Color(1.0, 0.72, 0.30, 0.34 * a); var o := Color(1.0, 0.55, 0.20, 0.0)
		for i in 11: var u := -PI * 0.98 + PI * 0.96 * (i + 0.5) / 11.0 + 0.07 * sin(t * 0.7 + i * 1.9); var s := 0.055 + 0.035 * sin(t * 0.9 + i * 2.3); var l := 210.0 + 70.0 * sin(i * 2.7 + t * 0.4); draw_polygon(PackedVector2Array([Vector2.from_angle(u) * 6.0, Vector2.from_angle(u - s) * l, Vector2.from_angle(u + s) * l]), PackedColorArray([c, o, o]))


class Flash extends Node2D:
	var a := 0.0
	func step(d: float) -> void: a = move_toward(a, 0.0, d * 5.5); visible = a > 0.0; queue_redraw()
	func _draw() -> void: draw_rect(Rect2(-2000, -2400, 6000, 4000), Color(1.0, 0.90, 0.68, a))


class Badge extends Node2D:
	func _draw() -> void:
		var v := PackedVector2Array(); for i in 10: v.append(Vector2(-3.0, -14.2) + Vector2.from_angle(-PI / 2 + i * TAU / 10.0) * (1.7 if i % 2 == 0 else 0.75))
		draw_colored_polygon(v, Color("f0cf73"))


class Shout extends Node2D:
	var s := ""; var who: Node2D; var up := 50.0; var k := 1.0
	func place(on: Node2D) -> void: if is_instance_valid(who): position = on.to_local(who.global_position) - Vector2(0, up)
	func _draw() -> void:
		var f := Kit.serif(); var long := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x * 0.25 * k; var h := 17.0 * k; draw_colored_polygon(PackedVector2Array([Vector2(-4, -1) * k, Vector2(4, -1) * k, Vector2(0, 5) * k]), Color("f4e9d2")); draw_style_box(Kit.flat(Color("f4e9d2"), int(5 * k)), Rect2(-long / 2 - 6 * k, -h, long + 12 * k, h)); draw_set_transform(Vector2(-long / 2, -4.6 * k), 0.0, Vector2.ONE * 0.25 * k); draw_string(f, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color("4a1f16")); draw_set_transform(Vector2.ZERO)
