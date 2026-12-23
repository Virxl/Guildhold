class_name Tower extends Art
## The next raid boss, where it waits for the guild. What the guild gets ready for the fight stands in front of it.
## The monster itself is Monster; here is where it stands, which of its two forms it has, and the gold it leaves behind.

var shape := "goblin"
var built := 0.0          # 0 to 1: how much is ready
var grade := 0            # 0 to 10
var finished := false     # beaten
var number := 0
var beast: Monster
var gear := true          # stakes and shields appear as the guild gets ready
var led := false          # a raid goes on, or a picture is taken: somebody else moves the monster
var seed_ := 1.0
var close := false        # seen from near by
var next_roar := 9.0


## The second time round it is the meaner form.
static func second(n: int) -> bool: return n % 12 >= 6
func grim() -> bool: return second(number)
func top() -> float: return Monster.tall(shape, grim())
func span() -> Vector2: return Monster.span(shape, grim())
## Where blows land and where the gold comes from.
func mouth() -> Vector2: return beast.heart() if beast else Vector2(0, -40)


func show_state(s: String, progress: float, stage: int, done: bool, n: int) -> void:
	var p := 1.0 if done else snappedf(clampf(progress, 0.0, 1.0), 0.05)
	if beast and s == shape and is_equal_approx(p, built) and done == finished and second(n) == grim() and not beast.fallen: number = n; grade = stage; return
	if beast == null or s != shape or second(n) != grim() or (beast.fallen and not done): _monster(s, n)
	shape = s; built = p; grade = stage; finished = done; number = n; seed_ = 20.0 + n; beast.visible = not done; queue_redraw()


func _monster(s: String, n: int) -> void:
	if beast: remove_child(beast); beast.queue_free()
	beast = Monster.new().make(s, second(n)); add_child(beast)


func _process(d: float) -> void:
	if led or beast == null or finished or not is_visible_in_tree(): return
	var w := get_parent(); if w is World and (not w.motion or w.playing): return
	beast.step(d); next_roar -= d
	if next_roar < 0.0: next_roar = randf_range(11.0, 22.0); beast.do("roar")


func _draw() -> void:
	if finished: _gold(); return
	if gear: _gear()


## What is left: a heap of gold with the guild's banner on top.
func _gold() -> void:
	var g := Color("f0bd4e"); var d := Color("b87a26")
	line(16, -20, 22, -86, Color("5a3d28"), 3.0); line(15.4, -20, 21.4, -86, Color("8c6340"), 1.2); dot(22, -87, 2.6, g)
	poly([21, -84, -14, -79, -7, -66, -16, -53, 18.6, -57], Color("27407a")); poly([21, -84, -14, -79, -12.4, -76, 20.6, -80.6], Color("d9a94a")); poly([18.8, -60.4, -15, -56, -16, -53, 18.6, -57], Color("d9a94a")); draw_colored_polygon(Kit.star(Vector2(5, -69), 6.4, 0.46), Color("f4cf73"))
	var v := PackedVector2Array(); for i in 25: var u := i / 12.0 - 1.0; v.append(Vector2(u * 56.0, -30.0 * pow(1.0 - u * u, 1.25) - 1.6 * Pal.hash1(i * 3.7)))
	v.append(Vector2(56, 3)); v.append(Vector2(-56, 3)); draw_colored_polygon(v, d); draw_polyline(v.slice(0, 25), Color("5e3a17"), 1.4, true)
	for i in 150:
		var u := Pal.hash1(i * 1.7 + seed_) * 2.0 - 1.0; var h := 30.0 * pow(maxf(0.0, 1.0 - u * u), 1.25); var y := -h * sqrt(Pal.hash1(i * 4.3)) + 1.0; var up := clampf(-y / 30.0, 0.0, 1.0); var c := d.lerp(g, 0.35 + 0.65 * up)
		draw_set_transform(Vector2(u * 55.0, y), 0.5 * (Pal.hash1(i * 9.1) - 0.5), Vector2(1.0, 0.5)); draw_circle(Vector2.ZERO, 3.4, Color("7c4d18"), true, -1, true); draw_circle(Vector2(-0.2, -0.7), 2.8, c, true, -1, true)
		if i % 4 == 0: draw_circle(Vector2(-0.9, -1.4), 1.0, c.lightened(0.45), true, -1, true)
	draw_set_transform(Vector2.ZERO)
	for q: Array in [[-24, -16, "d6455a"], [9, -27, "58b8e8"], [33, -13, "7fd08a"], [-6, -9, "b58af0"]]: var c := Color(q[2]); poly([q[0] - 4, q[1], q[0] - 2, q[1] - 4, q[0] + 2, q[1] - 4, q[0] + 4, q[1], q[0], q[1] + 5], c.darkened(0.2)); poly([q[0] - 2, q[1] - 4, q[0] + 2, q[1] - 4, q[0] + 1, q[1], q[0], q[1] + 5, q[0] - 1.4, q[1]], c.lightened(0.2))
	crate(-50, 3, 20, 11, Color("6b4630")); poly([-51, -8, -49, -15, -43, -18, -36, -18, -30, -15, -29, -8], Color("7d5238")); for x: float in [-48, -34]: box(x, -16, 2.4, 19, Color("d9a94a")); box(-42.6, -9.6, 5.4, 5.4, Color("d9a94a")); dot(-40, -7, 1.1, Color("33241f"))


## A row of sharpened stakes, then shields, spears and the banner, on the side the guild comes from.
func _gear() -> void:
	var x0 := span().x - 6.0
	for i in 5:
		if built < 0.12 + i * 0.16: break
		var x := x0 - 4.0 - i * 8.0; line(x - 5, 7, x + 9, -14, Color("2c1d15"), 4.4); line(x - 5, 7, x + 7.4, -11.6, Color("8c6340"), 3.0); line(x - 5.4, 6, x + 6.6, -12, Color("b98a5c"), 1.0); poly([x + 5.4, -12.6, x + 11, -18, x + 9, -10.4], Color("d8b98c"))
	if built >= 0.45: line(x0 - 40, 1, x0 + 2, 1, Color("5a3d28"), 2.6)
	if built >= 0.70: _shield(x0 - 12, 0, Color("27407a")); _shield(x0 - 30, 1, Color("7a2c38"))
	if built >= 0.90: line(x0 - 44, 7, x0 - 44, -46, Color("5a3d28"), 2.4); poly([x0 - 43, -45, x0 - 22, -42, x0 - 27, -35, x0 - 22, -28, x0 - 43, -29], Color("27407a")); line(x0 - 43, -44, x0 - 22, -41, Color("d9a94a"), 1.4); draw_colored_polygon(Kit.star(Vector2(x0 - 35, -36), 3.8, 0.46), Color("f4cf73"))
func _shield(x: float, y: float, c: Color) -> void:
	var v := Limb.curve([x - 7, y - 11, x, y - 13, x + 7, y - 11, x + 6, y - 2, x, y + 5, x - 6, y - 2]); draw_colored_polygon(v, c); v.append(v[0]); draw_polyline(v, Color("d9a94a"), 1.6, true); draw_circle(Vector2(x, y - 5), 2.0, Color("e8c676"), true, -1, true)
