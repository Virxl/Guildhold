class_name Thumb extends Control
## The small picture on a card. Kinds: "s0" to "s19" for the businesses, "crowbar", "luck", "guns", "tools", "horses", "h_yard" and the other buildings of the guild hall, and the ids of the perks.
## A business may have "@" and its look after it, 0 to 3: "s4@1".
## It is drawn once by ThumbOven, at the exact size it has on the screen, and is a plain texture from then on.

const FADE := 0.34
var kind := ""
var locked := false
var radius := 0.0: set = _set_radius            # round corners, like the card's
var round_bottom := true: set = _set_bottom     # off: only the upper corners are round
var hot := 0.0: set = _set_hot                  # 0 to 1: brighter while the mouse is over the card
var pic: Texture2D                              # what is shown
var before: Texture2D                           # what fades out under it
var mix_ := 1.0
var key := ""
var fading: Tween


func _init(k: String, z := Vector2(96, 72)) -> void: kind = k; custom_minimum_size = z; mouse_filter = MOUSE_FILTER_IGNORE
func put(dim: bool) -> void: if dim != locked: locked = dim; _ask()
func show_kind(k: String) -> void: if k != kind: kind = k; _ask()
func _set_radius(r: float) -> void: if r != radius: radius = r; _ask()
func _set_bottom(on: bool) -> void: if on != round_bottom: round_bottom = on; _ask()
func _set_hot(x: float) -> void:
	x = clampf(x, 0.0, 1.0)
	if x != hot: hot = x; queue_redraw()


## Every kind there is a picture for.
static func kinds() -> Array[String]:
	var out: Array[String] = []
	for i in 20: out.append("s%d" % i)
	out.append_array(["crowbar", "luck", "guns", "tools", "horses"]); out.append_array(ThumbArt.HALLS)
	for u: Dictionary in Clicks.data.ups: if str(u.id) not in out: out.append(str(u.id))        # one without a picture of its own shows a gold coin
	for p: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://play/perks.json")).perks: out.append(str(p.id))
	return out


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_ENTER_TREE:
			if not get_viewport().size_changed.is_connected(_ask): get_viewport().size_changed.connect(_ask)
		NOTIFICATION_READY, NOTIFICATION_RESIZED, NOTIFICATION_VISIBILITY_CHANGED: _ask()
		NOTIFICATION_EXIT_TREE:
			if get_viewport().size_changed.is_connected(_ask): get_viewport().size_changed.disconnect(_ask)


## Pixels of the screen for one unit of the window.
func _dense() -> float: return maxf(0.25, get_viewport().get_final_transform().get_scale().x)
func pixels() -> Vector2i: return Vector2i((size.max(Vector2(8, 8)) * _dense() - Vector2(0.02, 0.02)).ceil()).clampi(8, 1600)
func wants() -> String: var z := pixels(); return "%s %d %d %d %d %d" % [kind, z.x, z.y, int(locked), roundi(radius * _dense() * 4.0), int(round_bottom)]


func _ask() -> void:
	if not is_inside_tree() or not is_visible_in_tree() or size.x < 4.0 or size.y < 4.0: return
	var k := wants()
	if k == key: return
	var have := ThumbOven.ready_made(k)
	if have: take(k, have)
	else: ThumbOven.order(self)


## The picture is ready. Between open and locked it fades; a new size simply takes the place of the old one.
func take(k: String, t: Texture2D) -> void:
	var turn := pic != null and key != "" and (key.get_slice(" ", 3) != k.get_slice(" ", 3) or key.get_slice(" ", 0) != k.get_slice(" ", 0))
	if fading: fading.kill(); fading = null
	before = pic if turn else null; pic = t; key = k; _set_mix(0.0 if turn else 1.0)
	if turn: fading = create_tween(); fading.tween_method(_set_mix, 0.0, 1.0, FADE).set_trans(Tween.TRANS_SINE)
func _set_mix(x: float) -> void:
	mix_ = x; queue_redraw()
	if x >= 1.0: before = null


func _draw() -> void:
	if pic == null:
		var s := Kit.flat(ThumbScene.plain(kind, locked), 0); s.corner_radius_top_left = int(radius); s.corner_radius_top_right = int(radius)
		if round_bottom: s.corner_radius_bottom_left = int(radius); s.corner_radius_bottom_right = int(radius)
		draw_style_box(s, Rect2(Vector2.ZERO, size)); return
	var r := Rect2(Vector2.ZERO, Vector2(pic.get_size()) / _dense())
	if absf(r.size.x - size.x) > 1.0 or absf(r.size.y - size.y) > 1.0: r.size = size        # for a moment, until the new size is ready
	var h := hot * (0.5 if locked else 1.0); var c := Color(1.0 + 0.17 * h, 1.0 + 0.12 * h, 1.0 + 0.05 * h)
	if before: draw_texture_rect(before, r, false, c)
	draw_texture_rect(pic, r, false, Color(c, mix_))
	if h > 0.0: var w := r.size.y * 1.5; draw_texture_rect(Pal.glow_tex(), Rect2((r.size.x - w) / 2.0, r.size.y * 0.5 - w / 2.0, w, w).intersection(r) if w <= r.size.y else Rect2((r.size.x - r.size.y) / 2.0, 0, r.size.y, r.size.y), false, Color(1.0, 0.85, 0.58, 0.16 * h))
