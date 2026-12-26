class_name LogArt extends ThumbDraw
## The things of the collection log, each drawn in a box from -16 to 16. Light comes from the upper left.

static var gear: GDScript = load("res://ui/gear_icon.gd") if ResourceLoader.exists("res://ui/gear_icon.gd") else null        # equipment and materials look as they do on their own page
var what := ""


## Something to draw, made to fit into z.
static func stand(k: String, z: Vector2) -> Node2D:
	var n: Node2D; var f := Rect2(-16, -16, 32, 32)
	if k.begins_with("boss:"):
		var i := int(k.get_slice(":", 1)); var kind: String = ["goblin", "spider", "serpent", "troll", "skeleton", "dragon"][i % 6]; var b := Monster.new().make(kind, i >= 6); var s := Monster.span(kind, i >= 6); b.shade.visible = false; for l in b.lights: l.visible = false
		b.t = 0.6; b.step(0.0); n = b; f = Rect2(s.x, -Monster.tall(kind, i >= 6), s.y - s.x, Monster.tall(kind, i >= 6))
	elif k.begins_with("h_") or (k.begins_with("s") and k.substr(1).is_valid_int()): var t := ThumbArt.new().build(k); n = t; f = t.frame
	else: var a := LogArt.new(); a.what = k; n = a
	var q := minf(z.x / f.size.x, z.y / f.size.y) * 0.95; var on := Node2D.new(); on.scale = Vector2(q, q); on.position = z / 2 - f.get_center() * q; on.add_child(n); return on


func _draw() -> void:
	var a := what.split(":")
	match a[0]:
		"gear":
			if gear: gear.call("paint", self, a[1], Vector2.ZERO, 32.0, false)
			else: gem(0, 0, 12, BLUE)
		"level": _level()
		"wins": for s: float in [-1.0, 1.0]: put(0, 0, 0.0, 1.0, s < 0); _sword()
		"find": call("_" + a[1])


func _curve(p: Array, c: Color) -> void: draw_colored_polygon(Limb.curve(p), c)


# ---- the guild

func _sword() -> void:
	poly([15, -15, 13.4, -8.4, -4.6, 9, -9, 4.6, 8.4, -13.4], STEEL.lightened(0.3)); poly([15, -15, 13.4, -8.4, -4.6, 9, -6.8, 6.8], STEEL.darkened(0.25)); line(-7.8, 5.6, 9.4, -12, SHINE, 1.3); path([-12, 2, -2, 12], GOLD_D, 3.2); path([-7.6, 7.6, -12, 12], TIMBER, 3.2); dot(-13.2, 13.2, 2.7, GOLD)


func _level() -> void:
	line(-12, -14, 12, -14, GOLD_D, 2.6); poly([-10, -14, 10, -14, 10, 13, 0, 7, -10, 13], BLUE); poly([2, -14, 10, -14, 10, 13, 2, 8.2], BLUE.darkened(0.28)); for x: float in [-9.0, 9.0]: line(x, -14, x, 11.6, GOLD, 1.2)
	crown(0, -3.4, 5.4); for x: float in [-12.4, 12.4]: dot(x, -14, 2.0, GOLD)


# ---- found on quests

func _horseshoe() -> void:
	for q: Array in [[7.4, Color("4a546c"), 0.7], [6.6, Color("9aa8c0"), 0.0]]: ring(q[2], -2.0 + q[2], 9.4, q[1], q[0], PI * 0.86, PI * 2.14); path([-8.8 + q[2], 1 + q[2], -7.4 + q[2], 11 + q[2]], q[1], q[0] - 1.0); path([8.8 + q[2], 1 + q[2], 7.4 + q[2], 11 + q[2]], q[1], q[0] - 1.0)
	for i in 7: var a := PI * 0.80 + i * PI * 0.233; dot(cos(a) * 9.4, -2 + sin(a) * 9.4, 1.2, DARK)
func _die(x: float, y: float, r: float, turn: float, n: int) -> void:
	put(x, y, turn); rr(-r, -r, r * 2, r * 2, 2.4, Color("8f5a30")); rr(-r, -r, r * 2 - 1.6, r * 2 - 1.6, 2.2, Color("cf9a62")); for p: Array in ([[0, 0], [-1, -1], [1, 1], [-1, 1], [1, -1]] if n == 5 else [[0, 0], [-1, -1], [1, 1]]): dot(p[0] * r * 0.52 - 0.6, p[1] * r * 0.52 - 0.6, r * 0.17, Color("4a2c18"))
func _dice() -> void: _die(5.6, -5.4, 7.4, 0.35, 3); _die(-5.4, 5.6, 8.0, -0.22, 5)
func _spoon() -> void: put(0, 0, PI / 4); rr(-1.5, -3, 3.4, 20, 1.6, Color("7f8ca6")); rr(-1.7, -3, 2.4, 20, 1.2, Color("dfe7f5")); oval(0.4, -9.4, 5.8, 8.0, Color("7f8ca6")); oval(0, -9.8, 5.6, 7.8, Color("dfe7f5")); oval(0.6, -9.2, 4.0, 6.0, Color("a7b4cc")); oval(-1.6, -12, 1.2, 2.4, Color("ffffff"), 0.3); dot(0.2, 16.4, 2.4, Color("dfe7f5"))
func _key() -> void: put(0, 0, PI / 4); ring(0, -9, 5.2, Color("6b4a22"), 4.4); ring(-0.3, -9.4, 5.2, Color("c08a45"), 3.0); box(-1.6, -4, 3.4, 20, Color("6b4a22")); box(-1.6, -4, 2.4, 20, Color("c08a45")); for y: float in [8.0, 13.0]: box(1, y, 6, 2.8, Color("a87436")); box(-2.6, -3.4, 5.2, 2.2, Color("dba95c"))
func _horn() -> void: _curve([-13, -11, -3, -13, -1, -5, 4, 3, 14, 6, 8, 11, -3, 10, -11, 1], Color("d9bd8c")); _curve([-1, -5, 4, 3, 14, 6, 8, 11, -3, 10, 1, 6, -4, -3], Color("9a7446")); path([-12, -8, -8, 0, -2, 6], Color("f7e6c0"), 1.5); put(-8, -12, -0.12); oval(0, 0, 6.6, 3.0, GOLD_D); oval(0, -0.6, 6.2, 2.4, GOLD); oval(0, -0.6, 4.8, 1.5, DARK); put(); dot(14, 6, 2.0, GOLD); path([-6.6, 4.6, -0.6, -1.6], GOLD, 2.2)
func _bell() -> void: ring(0, -12.4, 2.6, Color("7d4a22"), 2.0); _curve([-3, -11, 3, -11, 7, -5, 8, 4, 13, 10, 0, 11.4, -13, 10, -8, 4, -7, -5], Color("c8843c")); _curve([1, -11, 3, -11, 7, -5, 8, 4, 13, 10, 3, 11.2, 4, 0], Color("8a5424")); path([-4.6, -6, -5.4, 2, -8, 7], Color("f3c07a"), 1.7); path([-11.4, 9, 11.4, 9], Color("e3a358"), 1.4); dot(0, 13, 2.8, Color("7d4a22"))
func _chess() -> void:        # a knight
	poly([-9, 15, 9, 15, 8, 11, -8, 11], Color("b99a6a")); poly([-7, 11, 7, 11, 5.6, 8, -5.6, 8], Color("e8d2a4")); _curve([-5, 8, -4, 1, -1, -3, -8, 1, -11, -2, -8, -8, -1, -13, 2, -15, 4, -12, 8, -7, 8, 2, 6, 8], Color("f0dfb8")); _curve([4, -12, 8, -7, 8, 2, 6, 8, 1, 8, 4, 0, 4, -7], Color("c0a06c")); dot(-3, -7.6, 1.2, DARK); path([5.4, -10, 7, -5, 7, 1], Color("8d6f42"), 1.1)
func _mirror() -> void: put(0, 0, 0.5); rr(-2, 3, 4, 14, 1.8, GOLD_D); rr(-2, 3, 2.6, 14, 1.2, GOLD); oval(0, -5.4, 8.4, 9.8, GOLD_D); oval(-0.3, -5.8, 8.0, 9.4, GOLD); oval(0, -5.4, 6.2, 7.6, Color("8fc3e6")); poly([-4.6, -8, 1.4, -12.6, 4, -11, -5, -3.6], Color("def3ff")); dot(0, 16.6, 2.2, GOLD)
func _map() -> void: poly([-14, -9, -5, -12, 5, -9, 14, -12, 14, 9, 5, 12, -5, 9, -14, 12], Color("e6cf9c")); poly([-5, -12, 5, -9, 5, 12, -5, 9], Color("cfb27a")); path([-10, 6, -6, 1, -1, 3, 3, -3], Color("8a5a34"), 1.4); poly([-11, -3, -8.6, -7, -6.2, -3], Color("7f9a58")); for s: float in [-1.0, 1.0]: line(8.6 - 2.6, -3 - 2.6 * s, 8.6 + 2.6, -3 + 2.6 * s, RED, 1.8)
func _goblet() -> void: _curve([-9, -13, 9, -13, 8, -3, 3, 3, -3, 3, -8, -3], GOLD); _curve([2, -13, 9, -13, 8, -3, 3, 3, 0, 3, 4, -4], GOLD_D); oval(0, -12.4, 8.8, 2.4, GOLD_L); oval(0, -12.2, 7.2, 1.6, Color("7c1f2c")); box(-1.6, 2, 3.2, 8, GOLD_D); oval(0, 5, 2.8, 1.6, GOLD); poly([-7.4, 14.6, 7.4, 14.6, 2.4, 9.6, -2.4, 9.6], GOLD); poly([1, 14.6, 7.4, 14.6, 2.4, 9.6, 1, 9.6], GOLD_D); gem(0, -5, 3.4, RED); path([-6.8, -9, -6, -3.6], GOLD_L, 1.4)


# ---- found in the chest

func _coin() -> void: dot(1.2, 1.0, 13, Color("5c4a2c")); dot(0, 0, 13, Color("a88a50")); ring(0, 0, 10.6, Color("6d572f"), 1.3); ring(0, 0, 12.0, Color("dcc284"), 1.2, PI * 0.9, PI * 1.6); poly([-4.6, 6.4, -3.6, 1, -5, -2.6, -3, -7, 2, -7.6, 4.4, -3, 3.4, 1, 5, 6.4], Color("6d572f"))
func _pearl() -> void:
	_curve([-14, 4, -8, 12, 0, 14, 8, 12, 14, 4, 0, 7], Color("a8829c")); for i in 5: var a := PI * (0.16 + 0.17 * i); line(0, 14, cos(a) * 14, 14 - sin(a) * 9.4, Color("7d5c74"), 1.2)
	dot(0.5, -0.6, 8.6, Color("9fa6c4")); dot(0, -1.2, 8.4, Color("f1ecf6")); _curve([4, -8, 8, -2, 5, 5, -2, 7, 4, 1], Color("cfc6e0")); oval(-3, -4.6, 2.6, 1.8, Color.WHITE, -0.6)
func _bar() -> void: poly([-15, 9, -9, -4, 9, -8, 15, 4, 12, 9, -10, 13], GOLD_D); poly([-9, -4, 9, -8, 13, 0, -6, 4.6], GOLD_L); poly([-15, 9, -9, -4, -6, 4.6, -10, 13], GOLD); poly([-6, 4.6, 13, 0, 15, 4, 12, 9, -10, 13], Color("cf8f2c")); poly([-3, -2.6, 6.4, -4.8, 8, -1.6, -1.6, 0.8], GOLD)
func _candle() -> void: rr(-2.6, -13, 5.2, 12, 1.4, Color("f4ead0")); box(0.6, -12, 2, 11, Color("d3c29a")); _curve([0, -17, 2, -13.6, 0, -11.6, -2, -13.6], Color("ffb63c")); var s := Color("dfe7f5"); var d := Color("7f8ca6"); oval(0, -1, 7, 2.2, d); oval(0, -1.6, 6.6, 1.8, s); box(-1.7, 0, 3.4, 11, d); box(-1.7, 0, 1.8, 11, s); oval(0, 4.6, 3.4, 2.2, s); poly([-8.6, 15, 8.6, 15, 3, 10, -3, 10], s); poly([1, 15, 8.6, 15, 3, 10, 1, 10], d)
func _ruby() -> void: gem(0, 0.6, 14, Color("d42c44")); glint(-6, -8, 4)
func _crown() -> void: crown(0, 0, 12.4); box(-12.4, 7.4, 24.8, 5.4, GOLD_D); box(-12.4, 7.4, 24.8, 3.6, GOLD); gem(0, 9.6, 3.0, RED); for x: float in [-8.0, 8.0]: gem(x, 9.6, 2.4, BLUE)


# ---- keepsakes of the town events

func _fest_harvest() -> void:
	ring(0, 0, 11.4, Color("6b4524"), 2.6, PI, TAU); ring(-0.4, -0.4, 11.4, PLANK, 1.4, PI, TAU); for q: Array in [[-7.0, -3.0, 4.6, RED], [6.6, -3.2, 4.8, Color("e0862c")], [0.0, -5.0, 5.2, GOLD], [-2.6, -1.6, 3.8, GREEN]]: dot(q[0], q[1], q[2], q[3].darkened(0.22)); dot(q[0] - 0.7, q[1] - 0.7, q[2] - 1.0, q[3])
	poly([-13, 0, 13, 0, 9.6, 14, -9.6, 14], Color("b57a42")); poly([3, 0, 13, 0, 9.6, 14, 3, 14], Color("8d5a2e")); for y: float in [4.0, 8.6]: path([-12.0 + y * 0.24, y, 12.0 - y * 0.24, y], Color("6b4524"), 1.1)
	for x: float in [-8.0, -3.0, 2.0, 7.0]: line(x, 1, x * 0.8, 13.6, Color("d9a566"), 1.2)
	rr(-14, -1.6, 28, 3.6, 1.6, Color("d9a566")); rr(-14, 0.6, 28, 1.4, 0.7, Color("8d5a2e"))
func _fest_hunt() -> void:
	put(0, 0, 0.6); path([-3, -15, 5, -9, 7.6, 0, 5, 9, -3, 15], Color("5a3820"), 3.6); path([-3.6, -14.6, 4.2, -8.8, 6.8, 0, 4.2, 8.8, -3.6, 14.6], Color("a86f40"), 1.8); line(-3, -15, -3, 15, Color("efe6d0"), 0.9); path([6.6, -2.8, 7.2, 2.8], RED, 3.6)
	line(-14, 0, 13, 0, Color("d9bd8c"), 1.7); poly([16, 0, 10.6, -3, 10.6, 3], STEEL.lightened(0.2)); poly([-15, -2.6, -9, -2.6, -7, 0, -9, 2.6, -15, 2.6, -13, 0], BLUE)
func _fest_mining() -> void:
	ring(0, -9.4, 5.6, STEEL, 1.8, PI, TAU); poly([-6.4, -9, 6.4, -9, 4, -13, -4, -13], IRON.lightened(0.15)); rr(-7.6, -9.6, 15.2, 3.4, 1.2, IRON); rr(-6.4, -6.4, 12.8, 14, 1.6, Color("ffd569")); oval(0, 1.4, 3.0, 5.0, Color("ff9c38")); oval(0, 2.8, 1.6, 3.0, Color("fff4c4"))
	for x: float in [-6.4, 0.0, 6.4]: line(x, -7, x, 8, IRON, 1.5)
	rr(-8.4, 7.4, 16.8, 6.6, 1.6, IRON); rr(-8.4, 7.4, 16.8, 2.0, 1.0, IRON.lightened(0.3)); rr(-10, 13, 20, 2.4, 1.0, DARK.lightened(0.1))
func _fest_training() -> void:
	put(0, 0, PI / 4); rr(-2.8, -18, 5.6, 25, 2.6, Color("8d5a2e")); rr(-2.8, -18, 3.4, 25, 1.7, Color("d2985c")); line(1.4, -14, 1.4, 5, Color("6b4524"), 0.8); rr(-8, 5.6, 16, 3.6, 1.6, Color("6b4524")); rr(-8, 5.6, 16, 1.8, 0.9, Color("b57a42")); rr(-1.8, 9, 3.6, 8, 1.4, RED); for y: float in [11.0, 13.6]: line(-1.8, y, 1.8, y - 1.0, Color("7c1f2c"), 0.9)
	dot(0, 17.6, 2.4, Color("8d5a2e"))
func _fest_fair() -> void:
	path([-13, -4, -15.4, 6], BLUE, 1.8); path([13, -4, 15.4, 6], RED, 1.8); _curve([-13.6, -8, -5, -8.6, 0, -5.6, 5, -8.6, 13.6, -8, 12.4, 3, 6, 6.6, 0, 1.6, -6, 6.6, -12.4, 3], GOLD); _curve([0, -5.6, 5, -8.6, 13.6, -8, 12.4, 3, 6, 6.6, 0, 1.6], RED)
	for s: float in [-1.0, 1.0]: oval(6.4 * s, -1.4, 3.6, 2.4, DARK, -0.25 * s); gem(0, -8.6, 2.8, BLUE)
	for q: Array in [[-6.0, -13.0, -0.4, BLUE], [0.0, -14.6, 0.0, GREEN], [6.0, -13.0, 0.4, PURPLE]]: oval(q[0], q[1], 2.0, 4.6, q[3], q[2])
func _fest_treasure() -> void:
	rr(-12, -1, 24, 13, 1.6, PLANK.darkened(0.12)); box(-12, 4, 24, 1.0, TIMBER); box(-12, 8, 24, 1.0, TIMBER); _curve([-12.6, -1.6, -11, -9, 0, -11.4, 11, -9, 12.6, -1.6, 0, -1.8], PLANK); path([-10, -7.6, 0, -9.8, 10, -7.6], PLANK.lightened(0.25), 1.2)
	for x: float in [-9.4, 7.0]: box(x, -9.0, 2.6, 21, GOLD_D); box(x, -9.0, 1.3, 21, GOLD)
	rr(-13, -2.6, 26, 3.2, 1.0, GOLD); rr(-3.2, -3.6, 6.4, 7.6, 1.4, GOLD_L); dot(0, -0.6, 1.4, DARK); box(-0.6, -0.4, 1.2, 3, DARK)
func _fest_trade() -> void:
	line(0, -13, 0, 12, GOLD_D, 2.8); line(-0.6, -13, -0.6, 12, GOLD, 1.3); poly([-7, 15, 7, 15, 3.4, 11, -3.4, 11], GOLD); path([-11, -8.6, 0, -11, 11, -6.4], GOLD_D, 2.4); path([-11, -9.2, 0, -11.6, 11, -7.0], GOLD_L, 1.0); dot(0, -13.4, 2.2, GOLD)
	for q: Array in [[-11.0, -8.6, 3.0], [11.0, -6.4, 5.2]]: line(q[0], q[1], q[0] - 4.6, q[2], STEEL, 0.9); line(q[0], q[1], q[0] + 4.6, q[2], STEEL, 0.9); _curve([q[0] - 5.4, q[2], q[0] + 5.4, q[2], q[0] + 2.6, q[2] + 3.6, q[0] - 2.6, q[2] + 3.6], GOLD)
	coin(-11, 0.6, 2.9); coin(10, 3.2, 2.5); coin(12.4, 2.0, 2.5)
func _fest_build() -> void: put(-6.4, 9.6, 0.62, 0.74); hammer(26.0)
