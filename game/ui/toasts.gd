class_name Toasts extends Control
## Small notes about what has just happened: at the most three, one under the other on the sky, and only the newest while a page is open. A click on one goes to its page.

const MOST := 3
const WIDE := 262.0
const STAY := 6.0
signal chosen(page: String)
var all: Array[Toast] = []
var motion := true
var hold := false                    # something lies over them: they wait until they can be read


func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE
## glyph is one of PageBits.glyph, or "e:sword" for an emblem. page is where a click leads, "" for nowhere.
func add(glyph: String, title: String, line := "", page := "", stay := STAY) -> void:
	for t in all: if t.title == title and t.line == line: t.left = stay; t.many += 1; t.queue_redraw(); return
	var t := Toast.new(glyph, title, line, page, stay); t.motion = motion; t.pressed.connect(func() -> void: t.left = 0.0; if t.page != "": chosen.emit(t.page)); add_child(t); all.append(t)
	while all.size() > MOST: var o: Toast = all.pop_front(); remove_child(o); o.queue_free()


## Where they are: under each other from this point, or one alone in a slot of the bar on top.
func place(at: Vector2, one: bool) -> void:
	var y := at.y
	for i in all.size():
		var t := all[i]; t.visible = not one or i == all.size() - 1; if not t.visible: continue
		var to := Vector2(at.x, y); t.position = to if not motion or t.age < 0.02 or absf(to.x - t.position.x) > 1.0 else t.position.lerp(to, 0.25); y += t.size.y + 6.0


func _process(d: float) -> void:
	if all.is_empty(): return
	for t in all: t.age += d; t.left -= 0.0 if hold or t.is_hovered() else d; t.modulate.a = minf(clampf(t.age / 0.2, 0.0, 1.0), clampf(t.left / 0.4, 0.0, 1.0)) if motion else 1.0
	for t: Toast in all.filter(func(x: Toast) -> bool: return x.left <= 0.0): all.erase(t); t.queue_free()


class Toast extends Button:
	var glyph := ""; var title := ""; var line := ""; var page := ""; var left := 0.0; var age := 0.0; var many := 1; var motion := true; var rows: PackedStringArray = []
	func _init(g: String, a: String, b: String, to: String, stay: float) -> void:
		glyph = g; title = a; line = b; page = to; left = stay; Hud._bare(self); focus_mode = FOCUS_NONE; mouse_default_cursor_shape = CURSOR_POINTING_HAND if to != "" else CURSOR_ARROW
		for q: Array in [[title, true], [line, false]]: if q[0] != "": for s in _cut(q[0], q[1], WIDE - 56.0): rows.append(("*" if q[1] else " ") + s)
		size = Vector2(WIDE, maxf(44.0, 14.0 + rows.size() * 18.0))
	static func _cut(s: String, bold: bool, wide: float) -> PackedStringArray:
		var out: PackedStringArray = []; var now := ""
		for w in s.split(" "):
			var next := w if now == "" else now + " " + w
			if Kit.sans(bold).get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > wide and now != "": out.append(now); now = w
			else: now = next
		out.append(now); return out
	func _draw() -> void:
		var s := Kit.tab(1 if is_hovered() and page != "" else 0); s.bg.a = 0.95; draw_style_box(s, Rect2(Vector2.ZERO, size)); var m := Vector2(25, minf(size.y / 2, 26.0)); draw_circle(m, 15.0, Pal.DEEP, true, -1, true); draw_arc(m, 15.0, 0, TAU, 36, Pal.GOLD_D, 1.4, true)
		if glyph.begins_with("e:"): Kit.emblem(self, glyph.trim_prefix("e:"), m, 0.62, PageBits.GOLD)
		else: PageBits.glyph(self, glyph, m, 0.62, PageBits.GOLD)
		var y := (size.y - rows.size() * 18.0) / 2.0 + 14.0
		for q in rows: draw_string(Kit.sans(q[0] == "*"), Vector2(48, y), q.substr(1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.CREAM if q[0] == "*" else Pal.MUTED); y += 18.0
		if many > 1: draw_string(Kit.sans(true), Vector2(0, 19), "×%d" % many, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10, 14, PageBits.GOLD)
