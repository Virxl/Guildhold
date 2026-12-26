class_name Bunting extends Build
## What a town event looks like in the street: poles with small flags between them, lanterns, and a board with the picture of the event. It stands still.

const POLES: Array[float] = [114.0, 236.0, 358.0, 480.0, 596.0]        # between the houses at the road
const HIGH := 104.0
var colours: Array[Color] = []
var board: Node2D


func dress(e: Dictionary) -> void:
	colours.assign(e.colours.map(func(s: String) -> Color: return Color(s))); if board: board.queue_free()
	board = LogArt.stand("find:fest_" + str(e.id), Vector2(26, 26)); board.position += Vector2(POLES[0] - 13.0, 604.0 - 62.0); add_child(board); queue_redraw()


func _paint() -> void:
	if colours.is_empty(): return
	var foot := 606.0; var top := foot - HIGH
	for i in POLES.size() - 1:        # the ropes hang a little, with a flag every few steps
		var a := Vector2(POLES[i], top + 4.0); var b := Vector2(POLES[i + 1], top + 4.0); var last := a; var n := 8
		for j in range(1, n + 1): var q := a.lerp(b, j / float(n)); q.y += 60.0 * (j / float(n)) * (1.0 - j / float(n)); line(last.x, last.y, q.x, q.y, Color("e9dcc0"), 1.1); last = q
		for j in n:
			var u := (j + 0.5) / n; var q := a.lerp(b, u); q.y += 60.0 * u * (1.0 - u); var c := colours[(i * n + j) % colours.size()]; poly([q.x - 5.0, q.y, q.x + 5.0, q.y, q.x, q.y + 12.0], c); poly([q.x, q.y, q.x + 5.0, q.y, q.x, q.y + 12.0], c.darkened(0.18))
	for i in POLES.size():
		var x := POLES[i]; box(x - 1.8, top, 3.6, HIGH, Pal.WOOD_D); box(x - 1.8, top, 1.3, HIGH, Pal.WOOD_L); dot(x, top - 2.0, 2.8, Color("f0bd52")); if i == 0: continue
		line(x, top + 14.0, x + 9.0, top + 14.0, Pal.WOOD_D, 1.6); line(x + 8.0, top + 14.0, x + 8.0, top + 18.0, Pal.WOOD_D, 0.9); box(x + 4.6, top + 18.0, 6.8, 9.0, Color("ffd569")); frame_(x + 4.6, top + 18.0, 6.8, 9.0, Pal.WOOD_D, 1.1); box(x + 3.6, top + 16.8, 8.8, 1.8, Pal.WOOD_D)
	var m := Vector2(POLES[0], foot - 49.0); box(m.x - 17.0, m.y - 17.0, 34.0, 34.0, Pal.WOOD_D); box(m.x - 15.2, m.y - 15.2, 30.4, 30.4, Color("f3e2b8"))
