class_name ShopCard extends Button
## One thing you can buy: its picture, its level, what it gives now, what one press adds, how far it is to the next bonus, and the price. The whole card is the button.
## It draws itself, and only when something on it has changed. What it says is worked out in ShopGoods.

enum {OPEN, NEXT, LATER, DONE}        # yours already, the next one you can open, still far off, and nothing left to buy

const TALL := 154.0
const PIC := 66.0
const PAD := 10.0
const GAIN := Color("a9e08f")
const DARK := Pal.ON
const COIN := 17.0             # the room a coin takes before an amount

static var boxes := {}
static var brief := false        # "/s" instead of "a second", on all cards alike, as soon as one of them has no room for more
static var across := 170.0       # how wide the words on a card may be

var id := ""
var kind := ""                 # business, clicks, gear or perks
var title := ""
# what it says
var state := OPEN
var badge := ""
var now_ := ""                 # what it gives, with a %s for the number while that counts up
var plain := ""                # the same in fewer letters, for when both do not fit
var amount := 0.0
var money := false             # that number is gold: a coin stands before it
var gain := ""
var note := ""                 # the next bonus
var part := 0.0                # how far it is to it
var many := ""
var cost := ""
var can := false
var fill := 0.0                # how much of the price you have
var n := 1                     # how many a press buys
var key := []                  # what all of that was worked out from
var stamp := -1
var best := false
var motion := true
# what moves
var seen_amount := 0.0
var seen_part := 0.0
var flash := 0.0
var asked := false             # the step you are on wants this one
var called := 0.0              # it was pointed out just now
var no := 0.0                  # you cannot pay for it
var t := 0.0
var pop_ := 0.0
var home := Vector2.ZERO       # where it belongs in the grid
var thumb: Thumb
var top := Control.new()       # all that lies over the picture


func _init(what: String, sort: String, name_: String) -> void:
	id = what; kind = sort; title = name_; name = "card_" + what; tooltip_text = name_; focus_mode = FOCUS_ALL; mouse_default_cursor_shape = CURSOR_POINTING_HAND; action_mode = ACTION_MODE_BUTTON_PRESS; keep_pressed_outside = false
	for s in ["normal", "pressed", "hover", "disabled", "focus", "hover_pressed"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
	top.mouse_filter = MOUSE_FILTER_IGNORE; top.set_anchors_preset(PRESET_FULL_RECT); top.draw.connect(_over); set_process(false)
	for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: s.connect(_touched)


func fit(w: float) -> void:
	size = Vector2(w, TALL); custom_minimum_size = size; pivot_offset = size / 2
	if thumb == null:
		thumb = Thumb.new(id, Vector2(w - 2, PIC)); thumb.position = Vector2(1, 1); if "radius" in thumb: thumb.set("radius", 7.0); thumb.set("round_bottom", false)
		thumb.put(state in [NEXT, LATER]); add_child(thumb); add_child(top)
	thumb.custom_minimum_size = Vector2(w - 2, PIC); thumb.size = thumb.custom_minimum_size; queue_redraw(); top.queue_redraw()


func _touched() -> void: _hot(); queue_redraw(); top.queue_redraw()
func _hot() -> void: if thumb and "hot" in thumb: thumb.set("hot", 1.0 if is_hovered() and state != LATER else 0.0)


## Only what is different is drawn again. counted: the number runs up to its new value.
func put(s: int, level: String, says: String, short_: String, x: float, more: String, bonus: String, share: float) -> void:
	if s != state: state = s; mouse_default_cursor_shape = CURSOR_POINTING_HAND if s in [OPEN, NEXT] else CURSOR_ARROW; if thumb: thumb.put(s in [NEXT, LATER]); _hot(); top.queue_redraw()
	if level != badge: badge = level; top.queue_redraw()
	if says == now_ and short_ == plain and x == amount and more == gain and bonus == note and share == part: return
	now_ = says; plain = short_; gain = more; note = bonus; amount = x; part = share
	if not brief and kind == "business" and s == OPEN and wide(now_ % Kit.num(x)) + COIN + wide(gain, true) + 6.0 > across: brief = true
	if stamp < 0 or not motion or not is_visible_in_tree(): seen_amount = amount; seen_part = part
	else: set_process(true)
	queue_redraw()


func price(count: String, s: String, yes: bool, have: float) -> void:
	have = 1.0 if yes else floorf(clampf(have, 0.0, 1.0) * 170.0) / 170.0
	if count == many and s == cost and yes == can and have == fill: return
	if yes != can: top.queue_redraw()
	many = count; cost = s; can = yes; fill = have; queue_redraw()


func mark(yes: bool) -> void: if yes != best: best = yes; top.queue_redraw()
func ask_for(yes: bool) -> void:
	if yes == asked: return
	asked = yes; t = 0.0; set_process(true); top.queue_redraw()


## Pressed in, and back.
func press_in() -> void:
	flash = 1.0; top.queue_redraw(); if not motion: flash = 0.0; return
	set_process(true); pop_ = 1.0
func shake() -> void: if motion: no = 1.0; set_process(true)
func call_out() -> void: called = 1.0; t = 0.0; set_process(true); top.queue_redraw()


func _process(d: float) -> void:
	var busy := false
	if seen_amount != amount or seen_part != part:
		var k := 1.0 - exp(-d * 13.0); seen_amount = amount if absf(amount - seen_amount) < absf(amount) * 0.004 else lerpf(seen_amount, amount, k)
		if part < seen_part - 0.001:        # past the bonus: the bar runs full and starts again
			seen_part = minf(1.0, seen_part + d * 5.0); if seen_part >= 1.0: seen_part = 0.0
		else: seen_part = part if absf(part - seen_part) < 0.004 else lerpf(seen_part, part, k)
		if not motion: seen_amount = amount; seen_part = part
		queue_redraw(); busy = true
	if flash > 0.0: flash = maxf(0.0, flash - d * 3.2); top.queue_redraw(); busy = true
	if called > 0.0: called = maxf(0.0, called - d / 1.6); top.queue_redraw(); busy = true
	if pop_ > 0.0: pop_ = maxf(0.0, pop_ - d * 6.0); scale = Vector2.ONE * (1.0 - 0.045 * sin(PI * minf(1.0, pop_ * 1.15))); busy = true; if pop_ == 0.0: scale = Vector2.ONE
	if no > 0.0: no = maxf(0.0, no - d * 3.6); position.x = home.x + sin(no * 22.0) * 3.0 * no; busy = true; if no == 0.0: position = home
	if asked: t += d; busy = motion; top.queue_redraw()
	if not busy: set_process(false)


# ---- drawing

static func box(name_: String, bg: Color, r := 6, edge := Color.TRANSPARENT, low := 0) -> StyleBoxFlat:
	if boxes.has(name_): return boxes[name_]
	var s := Kit.flat(bg, r, edge); boxes[name_] = s
	if low > 0: s.border_width_bottom = low
	return s
static func wide(s: String, bold := false, z := 14) -> float: return Kit.sans(bold).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x


func says(short_ := false) -> String:
	var f := plain if short_ else now_
	if not f.contains("%s"): return f
	return f % (Kit.num(seen_amount) if money else Kit.cash(seen_amount))


## The same, as short as it has to be to leave room for what a press adds.
func line() -> String:
	var a := says(); return says(true) if plain != "" and ((brief and kind == "business" and state == OPEN) or wide(a) + (wide(gain, true) if gain != "" else 0.0) + (COIN if money else 0.0) + 6.0 > size.x - PAD * 2.0) else a


## What the card looks like as a whole: "later" is locked, "done" has nothing left, "can" is one you can pay for, "wait" one you cannot yet.
func look() -> String: return "later" if state == LATER else "done" if state == DONE else "can" if can else "wait"
const BACK := {later = Color("0e1528"), done = Color("16302f"), can = Color("273562"), wait = Color("18213c")}


func _draw() -> void:
	var w := size.x; var r := Rect2(Vector2.ZERO, size); var over := is_hovered() and state != LATER; var in_ := w - PAD * 2.0; var sans := Kit.sans(); var bold := Kit.sans(true); var left := HORIZONTAL_ALIGNMENT_LEFT; var how := look()
	draw_style_box(box(how + ("_over" if over else ""), BACK[how].lightened(0.06) if over else BACK[how], 8), r)
	if how != "later": Kit.light(get_canvas_item(), Rect2(0, PIC, w, size.y - PIC), Color(0.62, 0.76, 1.0, 0.13 if how == "can" else 0.06), Color(0, 0, 0, 0), 0.8)
	var y := PIC + 17.5; var c := Pal.CREAM if how in ["can", "done"] else Color("dfe3ee") if how == "wait" else Pal.FAINT
	# the name, on two lines if it must be
	if kind == "perks" and wide(title, true, 15) > in_:
		var cut := title.length() - 1; while cut > 0 and (title[cut] != " " or wide(title.left(cut), true, 15) > in_): cut -= 1
		draw_string(bold, Vector2(PAD, y - 1.0), title.left(cut), left, in_, 15, c); y += 16.5; draw_string(bold, Vector2(PAD, y - 1.0), title.substr(cut + 1), left, in_, 15, c)
	else: draw_string(bold, Vector2(PAD, y), title, left, in_, 15, c)
	if state == LATER and kind != "perks": _wrapped(note); return
	# what it gives, and what a press adds
	y += 18.0; var a := line(); var g := wide(gain, true) if gain != "" else 0.0; var x := PAD
	if money: Kit.coin(self, Vector2(PAD + 6.0, y - 5.0), 6.5); x += COIN
	draw_string(sans, Vector2(x, y), a, left, in_ - g - (x - PAD), 14, GAIN if state == NEXT or (kind == "perks" and badge == "" and gain == "" and state == OPEN) else Pal.MUTED if state != LATER else Pal.FAINT)
	if g > 0.0: draw_string(bold, Vector2(w - PAD - g, y), gain, left, -1, 14, GAIN if state != LATER else Pal.FAINT)
	# the way to the next bonus
	if state in [OPEN, DONE] and kind != "perks" and (note != "" or part > 0.0):
		var tw := wide(note); var b := Rect2(PAD, PIC + 44.0, in_ - (tw + 9.0 if note != "" else 0.0), 6.0); draw_style_box(box("track", Pal.DEEP, 3), b)
		if seen_part > 0.0: draw_style_box(box("bar_done" if state == DONE else "bar", Color("7cc277") if state == DONE else Color("6f9be0"), 3), Rect2(b.position, Vector2(maxf(6.0, b.size.x * minf(1.0, seen_part)), b.size.y)))
		if note != "": draw_string(sans, Vector2(w - PAD - tw, PIC + 51.5), note, left, -1, 14, Color("adb9d8"))
	_price(Rect2(7.0, size.y - 33.0, w - 14.0, 26.0), over)


## When a locked card opens, in the middle of it.
func _wrapped(s: String) -> void: if s != "": draw_multiline_string(Kit.sans(), Vector2(PAD, size.y - (24.0 if wide(s) <= size.x - PAD * 2.0 else 34.0)), s, HORIZONTAL_ALIGNMENT_CENTER, size.x - PAD * 2.0, 14, 2, Pal.FAINT)


func _price(b: Rect2, over: bool) -> void:
	var bold := Kit.sans(true); var y := b.position.y + 18.0
	if state == DONE or state == LATER:
		var x := b.get_center().x - wide(cost, state == DONE) / 2.0
		if state == DONE: x += 9.0; draw_style_box(box("quiet", Color("4d8f5c", 0.30), 6), b); draw_polyline(PackedVector2Array([Vector2(x - 19, y - 5), Vector2(x - 14, y), Vector2(x - 6, y - 10)]), Pal.GOOD, 2.2, true)
		draw_string(bold if state == DONE else Kit.sans(), Vector2(x, y), cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.GOOD if state == DONE else Pal.FAINT); return
	if can: draw_style_box(Kit.plate("go", "hover" if over else "normal"), b)
	else:
		draw_style_box(box("wait_", Pal.DEEP, 6, Pal.LINE), b)
		if fill > 0.03:
			var x := maxf(8.0, (b.size.x - 2.0) * fill); draw_style_box(box("fill", Color("33426f"), 5), Rect2(b.position + Vector2(1, 1), Vector2(x, b.size.y - 2.0)))
	var c := DARK if can else Color("d3d8e6"); draw_string(Kit.sans(), Vector2(b.position.x + 10.0, y - 0.5), many, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.ON_2 if can else Pal.MUTED)
	if kind == "perks": draw_string(bold, Vector2(b.position.x, y - 0.5), cost, HORIZONTAL_ALIGNMENT_RIGHT, b.size.x - 10.0, 14, c)
	else: Kit.priced(self, Vector2(b.end.x - 10.0, y - 0.5), cost, 14, c, 1.0 if can else 0.75)


## Rounded at the top only, like the picture under it.
static func _top_box(name_: String, c: Color) -> StyleBoxFlat: var s := box(name_, c, 7); s.corner_radius_bottom_left = 0; s.corner_radius_bottom_right = 0; return s


## A lock over the picture.
func _lock(m: Vector2) -> void:
	top.draw_circle(m, 18.0, Color(Pal.DEEP, 0.80), true, -1, true); top.draw_arc(m, 18.0, 0, TAU, 40, Color("4a5a88"), 1.4, true); m.y -= 0.5
	var c := Color("b3bedb"); top.draw_arc(m + Vector2(0, -3.4), 4.2, PI, TAU, 16, c, 2.0, true)
	for x: float in [-4.2, 4.2]: top.draw_line(m + Vector2(x, -3.6), m + Vector2(x, 0), c, 2.0, true)
	top.draw_style_box(box("lock", c, 2), Rect2(m + Vector2(-7, -0.8), Vector2(14, 10))); top.draw_circle(m + Vector2(0, 4.0), 1.7, Pal.DEEP, true, -1, true)


## Over the picture: the level, the mark, the frame, and light.
func _over() -> void:
	var w := size.x; var r := Rect2(Vector2.ZERO, size); var bold := Kit.sans(true); var over := is_hovered() and state != LATER; var how := look(); var low: Color = BACK[how]
	if how == "later": top.draw_style_box(_top_box("shut", Color(0.03, 0.05, 0.11, 0.52)), Rect2(1, 1, w - 2, PIC)); _lock(Vector2(w / 2, PIC / 2 - 2.0))
	top.draw_polygon(PackedVector2Array([Vector2(1, PIC - 14), Vector2(w - 1, PIC - 14), Vector2(w - 1, PIC + 1), Vector2(1, PIC + 1)]), PackedColorArray([Color(low, 0), Color(low, 0), low, low]))
	if badge != "": var tw := wide(badge, true); top.draw_style_box(box("badge", Color(Pal.DEEP, 0.86), 6), Rect2(6, 6, tw + 14, 21)); top.draw_string(bold, Vector2(13, 21.5), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.GOOD if how == "done" else Pal.CREAM)
	if best and not asked and state in [OPEN, NEXT]:
		var s: String = Shop.words.best; var tw := wide(s, true); var b := Rect2(w - tw - 34, 6, tw + 28, 21); top.draw_style_box(box("best", Pal.BEST, 6), b); top.draw_colored_polygon(Kit.star(b.position + Vector2(12, 10.8), 5.8), Color("0c2747")); top.draw_string(bold, Vector2(b.position.x + 21, 21.5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("0c2747"))
	var blue := best and state in [OPEN, NEXT]; var frame := how + ("_best" if blue else "") + ("_over" if over else "")
	var line := box("frame_" + frame, Color(0, 0, 0, 0), 8, Pal.BEST if blue else {later = Color("232d4b"), done = Color("4f8f64"), can = Pal.EMBER if over else Pal.GOLD, wait = Color("5a6a9c") if over else Color("34406a")}[how]); line.draw_center = false; if blue: line.set_border_width_all(2)
	top.draw_style_box(line, r)
	if asked or called > 0.0:
		var u := 0.5 - 0.5 * cos(t * 3.4) if motion and asked else 0.6
		if called > 0.0: u = maxf(u, sin(PI * called) if motion else 1.0)
		var s := Kit.flat(Color(0, 0, 0, 0), 9, Pal.EMBER); s.draw_center = false; s.set_border_width_all(2); s.set_expand_margin_all(1.5); s.shadow_color = Color(1.0, 0.66, 0.26, 0.16 + 0.24 * u); s.shadow_size = int(6 + 5 * u); top.draw_style_box(s, r)
	if asked:
		var m := Vector2(w / 2, 1.0 + (3.0 * sin(t * 3.4) if motion else 0.0)); var v := PackedVector2Array([m + Vector2(-5, -11), m + Vector2(5, -11), m + Vector2(5, 0), m + Vector2(12, 0), m + Vector2(0, 13), m + Vector2(-12, 0), m + Vector2(-5, 0)])
		top.draw_colored_polygon(v, Pal.EMBER); v.append(v[0]); top.draw_polyline(v, Pal.ON_2, 1.6, true)
	if has_focus(true): var s := box("focus", Color(0, 0, 0, 0), 9, Pal.CREAM); s.draw_center = false; s.set_border_width_all(2); s.set_expand_margin_all(3.0); top.draw_style_box(s, r)
	if flash > 0.0: var s := Kit.flat(Color(1.0, 0.86, 0.52, 0.34 * flash * flash), 8); top.draw_style_box(s, r)


func _make_custom_tooltip(_s: String) -> Object:
	var shop := get_parent(); while shop and not shop is Shop: shop = shop.get_parent()
	return (shop as Shop).goods.tip(self) if shop else null
