class_name Town extends Art
## The town behind the dust. Its windows light one by one after the job.

var wins: Array[Rect2] = []
var lit := 0
var warm := 0              # on the second journey a few windows are lit all week
var wide := 480.0
var n := 0
var land := 0
var lamps: Node2D


func _ready() -> void: lamps = Node2D.new(); add_child(lamps)


func setup(width: float, week: int, which_land: int) -> void:
	wide = width; n = week; land = which_land; wins.clear(); set_lit(0); queue_redraw()


func set_lit(count: int) -> void:
	lit = maxi(count, warm)
	for c in lamps.get_children(): c.queue_free()
	for i in mini(lit, wins.size()):
		if i % 2 == 0: lamps.add_child(Pal.glow(wins[i].get_center(), 26, Pal.EMBER, 0.34))
	queue_redraw()


func _draw() -> void:
	var x := 0.0; var i := 0; var found: Array[Rect2] = []
	while x < wide - 30:
		var r := Pal.hash1(n * 9.1 + i * 3.7); var w := 34.0 + r * 24; var h := 30.0 + Pal.hash1(n * 5.3 + i * 8.9) * 24; var church := i == 3
		if church: w = 38; h = 34
		var wall := [Color("9a6a4c"), Color("8a5644"), Color("a88a68"), Color("7d5a4a")][int(r * 3.99)] as Color; var roof := Color("5a3329")
		box(x, -h, w, h, wall); var y := -h + 4.0
		while y < 0.0: line(x, y, x + w, y, wall.darkened(0.12), 0.8); y += 4.0
		box(x + w * 0.68, -h, w * 0.32, h, Color(0.14, 0.04, 0.06, 0.22))
		if church: poly([x - 3, -h, x + w / 2, -h - 22, x + w + 3, -h], roof); poly([x - 3, -h, x + w / 2, -h - 22, x + w / 2, -h - 17, x + 4, -h], roof.lightened(0.2)); box(x + 12, -h - 40, 14, 26, wall.lightened(0.07)); poly([x + 10, -h - 40, x + 19, -h - 60, x + 28, -h - 40], roof); line(x + 19, -h - 60, x + 19, -h - 70, Pal.CREAM, 1.4); line(x + 16, -h - 66, x + 22, -h - 66, Pal.CREAM, 1.4); found.append(Rect2(x + 16, -h - 34, 6, 9))
		elif i % 4 == 1: poly([x - 3, -h, x + w * 0.2, -h - 15, x + w * 0.8, -h - 15, x + w + 3, -h], roof); poly([x - 3, -h, x + w * 0.2, -h - 15, x + w * 0.5, -h - 15, x + w * 0.4, -h], roof.lightened(0.12))
		else: box(x - 2, -h - 11, w + 4, 12, wall.lightened(0.05)); box(x - 3, -h - 13, w + 6, 2.6, wall.lightened(0.26)); box(x + 5, -h - 7, w - 10, 6, Color("e2c795").darkened(0.12)); for q in 4: line(x + 9 + q * (w - 18) / 4.0, -h - 4, x + 9 + (q + 0.6) * (w - 18) / 4.0, -h - 4, Color("4a1f16"), 1.6)
		if not church: poly([x - 4, -14, x, -18, x + w, -18, x + w + 4, -14], roof.lightened(0.10)); for q: float in [x - 2, x + w * 0.5, x + w + 2]: line(q, -14, q, 0, wall.lightened(0.2), 1.6)
		found.append(Rect2(x + w * 0.16, -h * 0.90, 7, 8)); found.append(Rect2(x + w * 0.64, -h * 0.90, 7, 8))
		if r > 0.4: found.append(Rect2(x + w * 0.18, -11, 7, 7))
		if i == 5: for q: float in [x + w + 5, x + w + 21]: line(q, 0, q + (2 if q < x + w + 10 else -2), -40, Pal.WOOD, 2.6)
		if i == 5: line(x + w + 5, -8, x + w + 20, -34, Pal.WOOD_D, 1.4); box(x + w + 1, -62, 25, 22, Color("8a5c3e")); box(x + w + 1, -62, 7, 22, Color("a97650")); poly([x + w - 1, -62, x + w + 13.5, -72, x + w + 28, -62], roof); x += 28
		x += w + 5 + r * 13; i += 1
	wins = found
	for j in wins.size():
		var q := wins[(j * 7) % wins.size()] if wins.size() % 7 != 0 else wins[j]
		draw_rect(q, Pal.EMBER.lightened(0.12 * Pal.hash1(j * 2.0)) if j < lit else Color("27201d"))
	if lit > 0 and lamps.get_child_count() == 0: set_lit.call_deferred(lit)
