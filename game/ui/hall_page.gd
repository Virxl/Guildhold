class_name HallPage extends VBoxContainer
## The page Guild once there is a hall: two tabs, the hall and the members. The hall is six cards, and beside them who gave what.
## It is built once. After that only the words and bars that have changed are.

const HEAD := 36.0
const GAP := 12.0
const SIDE := 288.0
const CARD := Color("1e2949")
const YOU := Color("f3dda8")          # your donations
const THEY := Color("6f9cf0")         # and the members'
var hall: Hall
var panels: Panels
var game: Game
var u: Dictionary
var cards: Array[Card] = []
var rows: Array[Row] = []
var tabs: Array[RaidBits.Tab] = []
var total: Label
var yours: Label
var theirs: Label
var list: VBoxContainer
var version := -1


func setup(h: Hall, p: Panels) -> void:
	hall = h; panels = p; game = h.game; u = Hall.data.ui; add_theme_constant_override("separation", int(GAP)); size_flags_horizontal = SIZE_EXPAND_FILL
	var top := Kit.row(28); top.custom_minimum_size.y = HEAD; add_child(top); var on := h.tab != "members"
	for q: Array in [["hall", u.hall], ["members", u.members]]: var t := RaidBits.Tab.new(q[1], (q[0] == "hall") == on); t.pressed.connect(_turn.bind(q[0])); top.add_child(t); tabs.append(t)
	top.add_child(Kit.gap(6)); var say := RaidBits.short(Kit.text(u.how if on else Hud.words.gang_panel.sub, 15, Pal.CREAM if on else Pal.MUTED)); say.size_flags_horizontal = SIZE_EXPAND_FILL; say.size_flags_vertical = SIZE_SHRINK_CENTER; say.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; top.add_child(say)
	if p.fixed == Vector2.ZERO: var x := Kit.Icon.new("close", "Close"); x.pressed.connect(p.shut); top.add_child(x)
	if not on: (game.feature("crew") as Crew).people(game.members(), p); return
	var room := p.page - Vector2(0, HEAD + GAP + (18.0 if p.fixed != Vector2.ZERO else 0.0)); var tall := clampf(floorf((room.y - GAP) / 2.0), 204.0, 400.0); var body := Kit.row(int(GAP) + 2); add_child(body)
	var grid := PageBits.Tiles.new(3, tall, GAP); body.add_child(grid); var all: Array[Control] = []; var wide := floorf((room.x - SIDE - GAP * 3.0 - 2.0) / 3.0)
	for k in Hall.N: var c := Card.new(self, k, Vector2(wide, tall)); cards.append(c); all.append(c)
	grid.put(all); body.add_child(_side(tall * 2.0 + GAP)); hall.seen = true; refresh(true); p.live.append(refresh); h.raised.connect(_raised)
	for k in h.fresh: cards[k].rise()
	h.fresh.clear()


func _turn(to: String) -> void:
	if to == hall.tab: return
	hall.tab = to; panels.wants.emit("sound", "page"); panels.open("company")


## What everybody has built together, and the last donations.
func _side(tall: float) -> Control:
	var v := Kit.col(int(GAP)); v.custom_minimum_size = Vector2(SIDE, tall); var a := Kit.col(6); v.add_child(_box(a)); var h := Kit.row(8); a.add_child(h); h.add_child(Kit.text(u.together, 17, Pal.CREAM, "bold")); h.add_child(Kit.push()); total = Kit.text("", 17, YOU, "bold"); h.add_child(total)
	var two := Kit.row(8); a.add_child(two); yours = _told(two, YOU); two.add_child(Kit.gap(6)); theirs = _told(two, THEY)
	list = Kit.col(9); list.add_child(Kit.text(u.lately, 17, Pal.CREAM, "bold")); var b := _box(list); b.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(b)
	for i in mini(int((tall - 84.0 - GAP - 56.0) / 47.0), int(Hall.num.log)): var r := Row.new(self); rows.append(r); list.add_child(r)
	return v
static func _told(to: Control, c: Color) -> Label: to.add_child(Spot.new(c)); var l := Kit.text("", 14, Pal.CREAM); to.add_child(l); return l
func _box(inner: Control) -> PanelContainer: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Kit.flat(Color("161f39"), 6, Pal.LINE, 14, 11)); p.add_child(inner); return p


func _raised(k: int) -> void:
	hall.fresh.erase(k); cards[k].rise(); refresh()


func donate(k: int) -> bool:
	game.touch(); var was := hall.lv[k]
	if not hall.pay(k): return false
	if hall.lv[k] == was: panels.wants.emit("sound", "coin"); cards[k].pop()
	refresh(); return true


func refresh(first := false) -> void:
	for c in cards: c.refresh(first)
	if version != hall.version:
		version = hall.version; var n := hall.levels(); total.text = u.level_one if n == 1 else u.levels % n; yours.text = u.you % Hall.sum(hall.mine_all); theirs.text = u.others % Hall.sum(hall.others_all)
	for i in rows.size(): rows[i].put(hall.log_[i] if i < hall.log_.size() else {})


## A small round spot in the colour of a share.
class Spot extends Control:
	var c := Color.WHITE
	func _init(col: Color) -> void: c = col; custom_minimum_size = Vector2(10, 10); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func _draw() -> void: draw_circle(size / 2, 5.0, c, true, -1, true)


## One line of who donated what.
class Row extends HBoxContainer:
	var page: HallPage; var who := -1; var face: Control; var says: Label; var when: Label
	func _init(of: HallPage) -> void:
		page = of; add_theme_constant_override("separation", 10); var t := Kit.col(-2); t.size_flags_horizontal = SIZE_EXPAND_FILL; t.size_flags_vertical = SIZE_SHRINK_CENTER; says = RaidBits.short(Kit.text("", 14, Pal.CREAM)); when = Kit.text("", 14, Pal.FAINT); t.add_child(says); t.add_child(when); add_child(t); visible = false
	func put(e: Dictionary) -> void:
		visible = not e.is_empty(); if e.is_empty(): return
		if e.who != who:
			who = e.who; if face: remove_child(face); face.queue_free()
			var m: Dictionary = page.game.members()[who]; m.i = who; face = Kit.Face.new(m, 38.0); add_child(face); move_child(face, 0)
		var s := page.hall.line(e); if says.text != s: says.text = s
		s = page.hall.ago(e); if when.text != s: when.text = s
		s = page.u.all_given % [page.u.you_name if who == 0 else str(page.game.content.company[who - 1].name), Hall.sum(page.hall.mine_all) if who == 0 else page.hall.given[who - 1]]; if tooltip_text != s: tooltip_text = s; mouse_filter = MOUSE_FILTER_PASS


## The donations for the next level, yours and the members' in two tones, with the count on it.
class Shares extends Control:
	var a := 0.0; var b := 0.0; var a_to := 0.0; var b_to := 0.0; var says := ""; var flash := 0.0
	func _init(h: float) -> void: custom_minimum_size = Vector2(0, h); mouse_filter = MOUSE_FILTER_IGNORE; set_process(false)
	func put(x: float, y: float, s: String, now: bool) -> void:
		if x == a_to and y == b_to and s == says and not now: return
		a_to = x; b_to = y; says = s; if now or x + y < a + b: a = x; b = y
		set_process(true); queue_redraw()
	func _process(d: float) -> void:
		var f := 1.0 - exp(-d * 9.0); a = lerpf(a, a_to, f); b = lerpf(b, b_to, f); flash = maxf(0.0, flash - d * 2.4); queue_redraw()
		if absf(a - a_to) + absf(b - b_to) < 0.002 and flash <= 0.0: a = a_to; b = b_to; set_process(false)
	func _draw() -> void:
		var r := int(size.y / 2.0); draw_style_box(Kit.flat(Color("0a0f1e"), r, Pal.LINE), Rect2(Vector2.ZERO, size)); var w := size.x - 4.0; var h := size.y - 4.0; var both := a + b
		if both > 0.0: draw_style_box(Kit.flat(HallPage.THEY, r - 2), Rect2(2, 2, maxf(h, w * both), h))
		if a > 0.0:
			var s := Kit.flat(HallPage.YOU.lerp(Color.WHITE, flash), r - 2); if b > 0.0 and w * a < w * both - h: s.corner_radius_top_right = 0; s.corner_radius_bottom_right = 0
			draw_style_box(s, Rect2(2, 2, maxf(h if b <= 0.0 else 6.0, w * a), h))
		var f := Kit.sans(true); var y := size.y / 2.0 + 5.0; draw_string_outline(f, Vector2(0, y), says, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, 6, Color("0a0f1e")); draw_string(f, Vector2(0, y), says, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Pal.CREAM)


## The button: a coin and the price. Held down it goes on, until a level is reached.
class Give extends Button:
	signal gave
	var word := ""; var cost := ""; var can := false; var near := 0.0; var held := -1.0
	func _init(h: float, w: String) -> void: word = w; custom_minimum_size = Vector2(0, h); mouse_default_cursor_shape = CURSOR_POINTING_HAND; Kit.paint(self, "wait"); button_down.connect(func() -> void: held = 0.0; gave.emit()); button_up.connect(func() -> void: held = -1.0)
	func put(price: String, ok: bool, share: float) -> void:
		share = snappedf(clampf(share, 0.0, 1.0), 0.01); if price == cost and ok == can and share == near: return
		if ok != can: Kit.paint(self, "go" if ok else "wait")
		cost = price; can = ok; near = share; queue_redraw()
	func _process(d: float) -> void:
		if held < 0.0: return
		if not is_visible_in_tree(): held = -1.0; return
		held += minf(d, 0.1); if held > 0.45: held -= 0.16; gave.emit()
	func _draw() -> void:
		var c := Color("2b1b04") if can else Pal.MUTED; var y := size.y / 2 + 5.5; var f := Kit.sans(true); draw_string(f, Vector2(14, y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c); draw_string(f, Vector2(0, y), cost, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 14, 16, c)
		var m := Vector2(size.x - 14 - f.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x - 13, size.y / 2 - (1 if can else 0)); draw_circle(m, 8.0, Color("5c3a0c"), true, -1, true); draw_circle(m, 6.8, Color("ffd878"), true, -1, true); draw_circle(m, 4.6, Color("d79a35"), true, -1, true)
		if not can: draw_rect(Rect2(5, size.y - 5, size.x - 10, 2), Color("0a0f1e")); draw_rect(Rect2(5, size.y - 5, (size.x - 10) * near, 2), HallPage.YOU)


## One building: what it gives everybody now and next, who has given how much, and the button.
class Card extends PanelContainer:
	var page: HallPage; var hall: Hall; var k := 0; var small := false; var glow := 0.0; var shown := -1; var last := -1
	var thumb: Thumb; var level: Label; var now_: Label; var next: Label; var bar: Shares; var you: Label; var they: Label; var share: Control; var wants: Label; var give: Give; var full: Control; var plate: Up
	func _init(of: HallPage, n: int, z: Vector2) -> void:
		page = of; hall = of.hall; k = n; small = z.y < 262.0; clip_contents = true; mouse_filter = MOUSE_FILTER_PASS; set_process(false); _look(); var b: Dictionary = Hall.data.buildings[k]; var u := of.u; var v := Kit.col(0); add_child(v)
		var kind: String = b.pic if b.pic in Thumb.kinds() else b.stand_in; var h := Kit.row(8 if not small else 5); var t := RaidBits.short(Kit.text(b.name, 17 if not small else 15, Pal.CREAM, "bold")); t.size_flags_horizontal = SIZE_EXPAND_FILL; level = Kit.text("", 14, YOU, "bold"); level.size_flags_vertical = SIZE_SHRINK_CENTER
		thumb = Thumb.new(kind, Vector2(z.x - 2.0, clampf(z.y - 206.0, 56.0, 170.0)) if not small else Vector2(36, 27)); thumb.radius = 5.0 if not small else 3.0
		if small: h.add_child(thumb)
		else: thumb.round_bottom = false; v.add_child(thumb)
		h.add_child(t); h.add_child(level); var w := Kit.col(0); w.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(Kit.pad(w, 12 if not small else 9, 8, 12 if not small else 9, 12 if not small else 9)); (v.get_child(-1) as Control).size_flags_vertical = SIZE_EXPAND_FILL
		w.add_child(h); w.add_child(Kit.gap(0, 3)); now_ = Kit.wrap("", 15, Pal.CREAM); next = Kit.wrap("", 14, Pal.MUTED); for l: Label in [now_, next]: l.add_theme_constant_override("line_spacing", -2); w.add_child(l)
		w.add_child(PageBits.down()); bar = Shares.new(20.0); w.add_child(bar); w.add_child(Kit.gap(0, 4)); share = Kit.row(6); share.custom_minimum_size.y = 20; w.add_child(share); you = HallPage._told(share, YOU); share.add_child(Kit.gap(6)); they = HallPage._told(share, THEY); wants = PageBits.centred(Kit.text("", 14, Pal.EMBER, "bold")); wants.custom_minimum_size.y = 20; w.add_child(wants); w.add_child(Kit.gap(0, 5))
		var tall := 38.0 if not small else 34.0; give = Give.new(tall, u.donate); give.gave.connect(_give); w.add_child(give); full = PageBits.mark(u.full, true); full.custom_minimum_size.y = tall; w.add_child(full); PageBits.through(v); plate = Up.new(self); add_child(plate)
	func _look() -> void: var s := Kit.flat(CARD.lerp(Color("4a5f9c"), glow * 0.6), 6, Pal.LINE.lerp(Color("ffe2a0"), glow)); s.set_content_margin_all(1); s.shadow_color = Color(0, 0, 0.02, 0.35); s.shadow_size = 5; s.shadow_offset = Vector2(0, 2); add_theme_stylebox_override("panel", s)
	func _give() -> void: if not page.donate(k): give.held = -1.0
	func refresh(first := false) -> void:
		var g := hall.game; var top := hall.full(k)
		if shown != hall.version:
			shown = hall.version; var l := hall.lv[k]; var u := page.u; var n := hall.need(k); var left := hall.yours(k) - hall.mine[k]; var mine_only := not top and hall.others[k] >= hall.room(k) and left > 0
			level.text = u.level % l if l > 0 else ""; now_.text = hall.now_(k); now_.add_theme_color_override("font_color", Pal.CREAM if l > 0 else Pal.FAINT); next.text = hall.then_(k); next.visible = not top; give.visible = not top; full.visible = top; bar.visible = not top
			bar.put(hall.mine[k] / float(n), hall.others[k] / float(n), u.of % [hall.mine[k] + hall.others[k], n], first or not motion() or l != last); you.text = u.you % hall.mine[k]; they.text = u.others % hall.others[k]; wants.text = u.yours % left; wants.visible = mine_only; share.visible = not mine_only and not top
			tooltip_text = u.tip_full % Hall.name_(k) if top else u.tip % [l + 1, n, hall.yours(k)]; last = l
		if not top: var p := hall.price(k); give.put(Kit.cost(p), hall.can_pay(k), g.rules.bank / p)
	func motion() -> bool: return hall.game.settings.motion
	## Your donation lands on the bar.
	func pop() -> void:
		if not motion(): return
		bar.flash = 1.0; bar.set_process(true); var l := RaidBits.shade(Kit.text("+1", 20, YOU, "bold")); add_child(l); l.top_level = true; var at := bar.get_global_rect(); l.global_position = Vector2(at.position.x + clampf(at.size.x * bar.a_to, 8.0, at.size.x - 24.0), at.position.y - 24.0)
		var t := l.create_tween().set_parallel(); t.tween_property(l, "global_position:y", at.position.y - 54.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); t.tween_property(l, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN); t.chain().tween_callback(l.queue_free)
	## A new level: the card lights up and says what everybody has now.
	func rise() -> void:
		give.held = -1.0; page.panels.wants.emit("sound", "cheer"); plate.say(hall.lv[k], hall.now_(k), motion()); if motion(): glow = 1.0; set_process(true); thumb.pivot_offset = thumb.size * Vector2(0.5, 1.0); thumb.scale = Vector2.ONE * 1.12; thumb.create_tween().tween_property(thumb, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	func _process(d: float) -> void: glow = maxf(0.0, glow - d * 0.9); thumb.hot = glow; _look(); if glow <= 0.0: set_process(false)


## Lies over a card for a moment when its building has a new level. The button stays free.
class Up extends Control:
	var a: Label; var b: Label; var c: Label; var way: Tween; var card: Card; var turn := 0.0
	## The picture stays in view above it.
	func head() -> float: return card.thumb.custom_minimum_size.y + 1.0 if not card.small else 41.0
	func _init(of: Card) -> void:
		card = of; visible = false; mouse_filter = MOUSE_FILTER_IGNORE; clip_contents = true; var v := Kit.col(0); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.set_anchors_preset(PRESET_FULL_RECT); v.offset_left = 10; v.offset_right = -10; v.offset_top = head(); v.offset_bottom = -52.0 if not of.small else -44.0; v.mouse_filter = MOUSE_FILTER_IGNORE; add_child(v)
		a = PageBits.centred(Kit.text("", 32 if not of.small else 28, YOU, "serif")); b = PageBits.centred(Kit.text(of.page.u.up, 15, Pal.CREAM)); c = PageBits.centred(Kit.wrap("", 19 if not of.small else 17, Color("ffffff"), "bold")); for l: Label in [a, b, c]: v.add_child(l)
	func say(l: int, s: String, motion: bool) -> void:
		a.text = card.page.u.level % l; c.text = s; visible = true; modulate.a = 1.0; if way: way.kill()
		way = create_tween(); if motion: modulate.a = 0.0; way.tween_property(self, "modulate:a", 1.0, 0.12); a.pivot_offset = Vector2(card.size.x / 2.0 - 12.0, 24); a.scale = Vector2.ONE * 1.5; a.create_tween().tween_property(a, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		way.tween_interval(2.8); if motion: way.tween_property(self, "modulate:a", 0.0, 0.4)
		way.tween_callback(hide)
	func _process(d: float) -> void: if visible and card.motion(): turn += d * 0.25; queue_redraw()
	func _draw() -> void:
		var z := Vector2(size.x, size.y - (52.0 if not card.small else 44.0) - head()); draw_set_transform(Vector2(0, head())); draw_style_box(Kit.flat(Color("223a78"), 4, YOU), Rect2(Vector2.ZERO, z)); var m := z * Vector2(0.5, 0.42); var far := z.length()
		for i in 12: var q := turn + i * TAU / 12.0; var p := Geometry2D.intersect_polygons(PackedVector2Array([m, m + Vector2.from_angle(q) * far, m + Vector2.from_angle(q + 0.24) * far]), PackedVector2Array([Vector2(2, 2), Vector2(z.x - 2, 2), z - Vector2(2, 2), Vector2(2, z.y - 2)])); if not p.is_empty(): draw_colored_polygon(p[0], Color(1.0, 0.9, 0.6, 0.07))
