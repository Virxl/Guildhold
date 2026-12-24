class_name GuildCrest extends Control
## The banner of a clan: a cloth in its color, perhaps with a pattern, and its crest on it. GuildCrest.paint() draws one anywhere, at any size.

const COLOURS: Array[int] = [0, 5, 2, 3, 8, 1, 6, 10]        # which of Pal.CLOAKS there are to choose from
var colour := 0; var crest := 0; var pattern := ""; var moves := false; var t := 0.0; var glow := 0.0


func _init(z: Vector2, c := 0, sign_ := 0, motion := false, cut := "") -> void: custom_minimum_size = z; colour = c; crest = sign_; pattern = cut; moves = motion; mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER; size_flags_horizontal = SIZE_SHRINK_CENTER; set_process(motion)
func put(c: int, sign_: int, cut := "") -> void: if c != colour or sign_ != crest or cut != pattern: colour = c; crest = sign_; pattern = cut; queue_redraw()
func shine() -> void: glow = 1.0; set_process(true)
func _process(d: float) -> void: t += d; glow = maxf(0.0, glow - d * 0.5); queue_redraw(); if not moves and glow <= 0.0: set_process(false)
func _draw() -> void:
	if glow > 0.0: draw_texture_rect(Pal.glow_tex(), Rect2(Vector2.ZERO, size).grow(size.x * 0.7), false, Color(1.0, 0.85, 0.5, glow * 0.8))
	paint(self, Rect2(Vector2.ZERO, size), colour, crest, t, pattern)


static func cloth(c: int) -> Color: var x := Pal.CLOAKS[clampi(c, 0, Pal.CLOAKS.size() - 1)]; return Color.from_hsv(x.h, minf(1.0, x.s * 1.22), minf(1.0, x.v * 1.08))
static func paint(on: CanvasItem, r: Rect2, c: int, sign_: int, time := 0.0, cut := "") -> void:
	var w := r.size.x; var rod := maxf(2.0, w * 0.045); var top := r.position.y + rod * 1.4; var a := r.position.x + w * 0.09; var b := r.end.x - w * 0.09; var notch := w * 0.20; var foot := r.end.y - 1.0; var n := 24 if w > 90.0 else 12; var col := cloth(c); var up := PackedVector2Array(); var low := PackedVector2Array(); var light: Array[Color] = []
	for i in n + 1:        # the cloth hangs in soft folds
		var u := i / float(n); var fold := sin(u * TAU * 1.5 + 0.7 + time * 0.9); up.append(Vector2(lerpf(a, b, u), top)); low.append(Vector2(lerpf(a, b, u), foot - notch * (1.0 - absf(u * 2.0 - 1.0)) + sin(u * 4.0 + time * 1.3) * w * 0.006)); light.append(col.lightened(0.10 + 0.10 * fold) if fold > 0.0 else col.darkened(-0.16 * fold))
	for i in n: on.draw_polygon(PackedVector2Array([up[i], up[i + 1], low[i + 1], low[i]]), PackedColorArray([light[i].darkened(0.10), light[i + 1].darkened(0.10), light[i + 1], light[i]]))
	if cut != "":        # a second tone on the cloth
		var rows := 6 if cut == "checks" else 1
		for i in n:
			var u := (i + 0.5) / n; for q in rows:
				if not (u > 0.5 if cut == "split" else int(u * 6.0) % 2 == 1 if cut == "stripes" else (int(u * 4.0) + q) % 2 == 1): continue
				var y0 := q / float(rows); var y1 := (q + 1) / float(rows); var tone := light[i].darkened(0.46); on.draw_colored_polygon(PackedVector2Array([up[i].lerp(low[i], y0), up[i + 1].lerp(low[i + 1], y0), up[i + 1].lerp(low[i + 1], y1), up[i].lerp(low[i], y1)]), tone)
	var line := maxf(1.2, w * 0.022); var gold := Color("e2bd72"); var edge := PackedVector2Array([up[0]]); edge.append_array(low); edge.append(up[n]); on.draw_polyline(edge, gold, line, true)
	if w > 40.0:        # a second fine line inside
		var inner := PackedVector2Array(); var m := w * 0.055; inner.append(Vector2(a + m, top + m)); inner.append(Vector2(a + m, foot - m * 1.55)); inner.append(Vector2((a + b) / 2.0, foot - notch - m * 1.05)); inner.append(Vector2(b - m, foot - m * 1.55)); inner.append(Vector2(b - m, top + m)); inner.append(inner[0]); on.draw_polyline(inner, Color(gold, 0.45), maxf(1.0, line * 0.5), true)
	on.draw_line(Vector2(r.position.x + rod, top), Vector2(r.end.x - rod, top), Color("6b4a2c"), rod * 1.5, true); on.draw_line(Vector2(r.position.x + rod, top - rod * 0.3), Vector2(r.end.x - rod, top - rod * 0.3), Color("a87a50"), rod * 0.5, true); for x: float in [r.position.x + rod, r.end.x - rod]: on.draw_circle(Vector2(x, top), rod * 1.15, gold, true, -1, true)
	var mid := Vector2((a + b) / 2.0, top + (foot - notch - top) * 0.50); var k := w * 0.56 / 32.0; sign_on(on, sign_, mid + Vector2(0, 1.6) * k, k, Color(0.02, 0.03, 0.09, 0.45)); sign_on(on, sign_, mid, k, Color("fbeecb"))


## A crest alone, in a box 32 wide and 32 high.
static func sign_on(on: CanvasItem, n: int, m: Vector2, k: float, c: Color) -> void:
	var all: Array = GuildState.data.crests; var kind: String = all[clampi(n, 0, all.size() - 1)]
	match kind:
		"star": on.draw_colored_polygon(Kit.star(m + Vector2(0, 1) * k, 15.0 * k, 0.44), c)
		"crown":
			var v := PackedVector2Array(); for q: Array in [[-13, -7], [-6.6, 0.4], [0, -11], [6.6, 0.4], [13, -7], [10.6, 7], [-10.6, 7]]: v.append(m + Vector2(q[0], q[1]) * k)
			on.draw_colored_polygon(v, c); for q: Array in [[-13, -8.4], [0, -12.4], [13, -8.4]]: on.draw_circle(m + Vector2(q[0], q[1]) * k, 2.3 * k, c, true, -1, true)
			on.draw_rect(Rect2(m + Vector2(-10.6, 8.8) * k, Vector2(21.2, 3.4) * k), c)
		_: Kit.emblem(on, kind, m, k, c)
