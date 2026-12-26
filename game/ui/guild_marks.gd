class_name GuildMarks extends Control
## How often a guild was first, second or third in the weekly ranking: a small gold, silver or bronze medal for each, with the count beside it. Takes no room if there is none.

const COLOURS: Array[Color] = [Color("f0bf55"), Color("cfd8e6"), Color("d08a55")]
const SIZE := 14
var medals: Array = [0, 0, 0]; var z := 18.0


func _init(high := 18.0, all: Variant = null) -> void: z = high; mouse_filter = MOUSE_FILTER_PASS; size_flags_vertical = SIZE_SHRINK_CENTER; put(all)
func put(all: Variant) -> void:
	var to := range(3).map(func(i: int) -> int: return GuildState._whole(all[i], 9999) if all is Array and i < all.size() else 0); visible = to.any(func(x: int) -> bool: return x > 0); if to == medals and custom_minimum_size.x > 0.0: return
	medals = to; var w := 0.0; var says: Array = [GuildBits.words().medals_tip]
	for i in 3: if medals[i] > 0: w += _wide(i) + (6.0 if w > 0.0 else 0.0); says.append(GuildBits.words().medals_line % [place(i + 1), medals[i]])
	custom_minimum_size = Vector2(ceilf(w), z); tooltip_text = "\n".join(says); queue_redraw()
func _wide(i: int) -> float: return z * 0.8 + 3.0 + Kit.sans(true).get_string_size(str(medals[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
func _draw() -> void:
	var x := 0.0; for i in 3: if medals[i] > 0: medal(self, Vector2(x + z * 0.4, size.y / 2.0), z, i); draw_string(Kit.sans(true), Vector2(x + z * 0.8 + 3.0, size.y / 2.0 + SIZE * 0.36), str(medals[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, COLOURS[i]); x += _wide(i) + 6.0


## A disc on two short ribbons. m is the middle of all of it, z how high it is.
static func medal(on: CanvasItem, m: Vector2, z: float, i: int) -> void:
	var c := COLOURS[i]; var top := m.y - z / 2.0; var r := z * 0.32; var d := Vector2(m.x, m.y + z / 2.0 - r - 0.5)
	for s: float in [-1.0, 1.0]: on.draw_colored_polygon(PackedVector2Array([Vector2(m.x + s * z * 0.36, top), Vector2(m.x + s * z * 0.12, top), Vector2(m.x - s * z * 0.06, d.y), Vector2(m.x + s * z * 0.16, d.y)]), Color("5b7fd0") if s < 0.0 else Color("42609f"))
	on.draw_circle(d, r + 0.5, c.darkened(0.45), true, -1, true); on.draw_circle(d, r - 0.6, c, true, -1, true); on.draw_circle(d, r * 0.52, c.darkened(0.16), true, -1, true); on.draw_arc(d, r * 0.72, PI, PI * 1.6, 10, Color(1, 1, 1, 0.75), maxf(1.0, z * 0.05), true)
## 1st, 2nd, 3rd, 4th, 11th, 21st.
static func place(n: int) -> String: return GuildBits.words().places[n % 10 - 1 if n % 10 in [1, 2, 3] and n % 100 not in [11, 12, 13] else 3] % n


## One medal without a count, for a place in a list. From the fourth on there is only room left free.
class One extends Control:
	var i := 0
	func _init(place_: int, z := 20.0) -> void: i = place_ - 1; custom_minimum_size = Vector2(z * 0.8, z); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func _draw() -> void: if i >= 0 and i < 3: GuildMarks.medal(self, size / 2.0, custom_minimum_size.y, i)


## A name with the medals right behind it. A long name is cut short, the medals never are.
class Name extends Container:
	var name_: Label; var marks: GuildMarks
	func _init(l: Label, all: Variant = null, high := 18.0) -> void: name_ = l; marks = GuildMarks.new(high, all); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_horizontal = SIZE_EXPAND_FILL; add_child(l); add_child(marks); marks.visibility_changed.connect(queue_sort)
	func _get_minimum_size() -> Vector2: return Vector2(60.0 + (marks.custom_minimum_size.x + 9.0 if marks.visible else 0.0), maxf(name_.get_combined_minimum_size().y, marks.custom_minimum_size.y))
	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN: return
		var m := marks.custom_minimum_size.x + 9.0 if marks.visible else 0.0; var f := name_.get_theme_font("font"); var w := minf(size.x - m, ceilf(f.get_string_size(name_.text, HORIZONTAL_ALIGNMENT_LEFT, -1, name_.get_theme_font_size("font_size")).x) + 2.0)
		fit_child_in_rect(name_, Rect2(0, 0, w, size.y)); fit_child_in_rect(marks, Rect2(w + 9.0, 0, marks.custom_minimum_size.x, size.y))
