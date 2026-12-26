class_name Town extends Build
## The next town along the road, behind the mist. Its windows light one by one after the raid.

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


func _paint() -> void:
	var x := 0.0; var i := 0; var found: Array[Rect2] = []
	while x < wide - 30:
		var r := Pal.hash1(n * 9.1 + i * 3.7); var w := 34.0 + r * 24; var h := 26.0 + Pal.hash1(n * 5.3 + i * 8.9) * 20; var church := i == 3
		var face := [PLASTER, Color("e3cda6"), Color("e8d9c8"), Color("d9c49c")][int(r * 3.99)] as Color; var top := [SLATE, SLATE.darkened(0.12), Color("5a8fb0")][i % 3] as Color
		if church:
			w = 40; h = 30; stones(x, 0, w, h, Color("c9c4bc"), 3.0, 5.0); roof(x - 3, x + w + 3, -h, 18, 6, 6, top); stones(x + 12, 0, 16, 56, Color("d6d1c8"), 7.0, 5.0); poly([x + 8, -55, x + 20, -86, x + 32, -55], top); poly([x + 8, -55, x + 20, -86, x + 18, -55], top.lightened(0.28)); found.append(Rect2(x + 17, -48, 6, 9))
		else:
			stones(x, 0, w, 7, Color("b9b2a6"), x, 3.5); wall(x, -6, w, h, face, 3 + i % 2)
			if i % 2 == 1: gable(x - 3, x + w + 3, -h - 5, w * 0.62, top, face)
			else: roof(x - 4, x + w + 4, -h - 5, 17, 7, 7, top); chimney(x + w * 0.66, -h - 14, 6, 14)
			door(x + w * 0.5, 0, 8, 15)
		found.append(Rect2(x + w * 0.14, -h * 0.86, 7, 8)); found.append(Rect2(x + w * 0.68, -h * 0.86, 7, 8))
		if r > 0.4: found.append(Rect2(x + w * 0.14, -13, 6, 6))
		x += w + 7 + r * 13; i += 1
	wins = found
	for j in wins.size():
		var q := wins[(j * 7) % wins.size()] if wins.size() % 7 != 0 else wins[j]
		box(q.position.x - 1.2, q.position.y - 1.2, q.size.x + 2.4, q.size.y + 2.4, BEAM.darkened(0.2)); box(q.position.x, q.position.y, q.size.x, q.size.y, Pal.EMBER.lightened(0.12 * Pal.hash1(j * 2.0)) if j < lit else Color("6f8bab"))
	if lit > 0 and lamps.get_child_count() == 0: set_lit.call_deferred(lit)
