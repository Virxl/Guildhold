class_name StationCard extends PanelContainer
## Everything about one business, right beside it: what it does, what it makes, and the one button to improve it.

signal buy(k: int, n: int)

const WIDE := 332.0
var game: Game
var k := -1
var name_: Label
var line: Label
var now_: Label
var then: Label
var level: Label
var thin: Kit.Thin
var one: Kit.Buy
var many: Kit.Buy
var need: Label
var many_n := 1
var have: Label                      # the improvements chosen for it
var pick: Improve.Pick               # one waiting to be chosen
var side := -1                       # 1 when it stands beside the business. Settled when it opens, so that it does not jump when a choice appears


func setup(g: Game) -> void:
	game = g; visible = false; mouse_filter = MOUSE_FILTER_STOP; add_theme_stylebox_override("panel", Kit.panel()); custom_minimum_size.x = WIDE
	var v := Kit.col(8); add_child(Kit.pad(v, 20, 14, 20, 18)); add_child(Kit.Trim.new()); var h := Kit.row(6); v.add_child(h); name_ = Kit.text("", 23, Pal.CREAM, "serif"); name_.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(name_); var x := Kit.Icon.new("close", "Close"); x.pressed.connect(shut); h.add_child(x)
	line = Kit.wrap("", 14, Pal.MUTED); v.add_child(line); v.add_child(Kit.gap(0, 1))
	var r := Kit.row(8); now_ = Kit.text("", 19, Pal.CREAM, "bold"); then = Kit.text("", 19, Pal.GOOD, "bold"); r.add_child(now_); r.add_child(then); v.add_child(r)
	level = Kit.text("", 14, Pal.MUTED); v.add_child(level); thin = Kit.Thin.new(4.0, Color("c0a79b")); v.add_child(thin)
	have = Kit.text("", 13, Pal.MUTED); have.mouse_filter = MOUSE_FILTER_PASS; have.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; v.add_child(have); pick = Improve.Pick.new(g.feature("improve")); pick.chosen.connect(refresh); v.add_child(pick); v.add_child(Kit.gap(0, 1))
	one = Kit.Buy.new(); one.custom_minimum_size = Vector2(0, 44); one.pressed.connect(func() -> void: buy.emit(k, 1)); v.add_child(one); many = Kit.Buy.new(); many.custom_minimum_size = Vector2(0, 38); many.pressed.connect(func() -> void: buy.emit(k, many_n)); v.add_child(many); need = Kit.text("", 13, Pal.MUTED); v.add_child(need)


func show_station(i: int) -> void:
	k = i; side = -1; var fresh := not visible; visible = true; refresh(); reset_size()
	if fresh: modulate.a = 0.0; create_tween().tween_property(self, "modulate:a", 1.0, 0.15)


func shut() -> void: visible = false; k = -1


func refresh() -> void:
	if not visible or k < 0: return
	var tall := pick.visible; pick.put(k); have.text = pick.of.names(k); have.visible = have.text != ""; have.tooltip_text = pick.of.details(k); level.mouse_filter = MOUSE_FILTER_PASS; level.tooltip_text = have.tooltip_text; if tall != pick.visible: reset_size()
	var r := game.rules; var lv := r.lv[k]; name_.text = game.content.stations[k].name; line.text = game.first.cards[k]; var now_rate := r.station_rate(k); var price := r.price(k); var can := r.can_afford(k, 1); var next := r.station_rate_after(k) if price < Rules.MAX_VALUE else now_rate
	now_.visible = lv > 0; now_.text = Kit.cash(now_rate); then.text = ("→ %s a second" if lv > 0 else "Makes %s a second") % Kit.cash(next); var left := r.to_next_doubling(k); level.text = "Level %d  ·  makes twice as much at %d" % [lv, lv + left]; level.visible = lv > 0; thin.visible = lv > 0; thin.put(1.0 - left / float(Rules.DOUBLE_EVERY))
	many_n = Panels.buy_count(r, k); var bulk := lv > 0 and many_n > 1; one.put("Open" if lv == 0 else "Upgrade to level %d" % (lv + 1), Kit.cost(price), "wait" if not can else ("soft" if bulk else "go")); many.visible = bulk
	if bulk: many.put("Upgrade to level %d" % (lv + many_n), Kit.cost(r.price_n(k, many_n)), "go")
	var short := price - r.bank; need.visible = not can; if not can: need.text = "%s more needed%s" % [Kit.cost(short), "" if r.rate() <= 0.0 else ", about %s" % Game.span(ceilf(short / r.rate()))]


## Above the building, so the ground next to it stays free; beside it when there is no room above. top is the building's highest point.
func place(at: Vector2, half: float, top: float, box: Rect2) -> void:
	reset_size(); var x := at.x - size.x * 0.32; var y := top - size.y - 10.0
	if side < 0: side = int(y < box.position.y)
	if side == 1:
		x = at.x + half + 14.0; y = at.y - size.y * 0.62
		if x + size.x > box.end.x: x = at.x - half - 14.0 - size.x
	position = Vector2(clampf(x, box.position.x, maxf(box.position.x, box.end.x - size.x)), clampf(y, box.position.y, maxf(box.position.y, box.end.y - size.y))).round()


## The step you are on, in one line and one line of help. Clicking it shows you where.
class Plaque extends Button:
	var title := ""; var help := ""; var v := 0.0; var done := false
	func _init() -> void: custom_minimum_size = Vector2(540, 74); focus_mode = FOCUS_NONE; mouse_default_cursor_shape = CURSOR_POINTING_HAND; size_flags_vertical = SIZE_SHRINK_CENTER; add_theme_stylebox_override("normal", Kit.panel()); add_theme_stylebox_override("hover", Kit.panel(true)); add_theme_stylebox_override("pressed", Kit.panel()); var ring := Kit.flat(Color(0, 0, 0, 0), 6, Pal.CREAM); ring.draw_center = false; add_theme_stylebox_override("focus", ring); add_child(Kit.Trim.new()); (get_child(0) as Control).set_anchors_preset(PRESET_FULL_RECT)
	func put(a: String, b: String, share: float, met: bool) -> void:
		share = snappedf(clampf(share, 0, 1), 0.004)
		if a == title and b == help and share == v and met == done: return
		title = a; help = b; v = share; done = met; queue_redraw()
	func _draw() -> void:
		var m := Vector2(34, 35); draw_circle(m, 15.5, Color("1f1510"), true, -1, true); draw_arc(m, 15.5, 0, TAU, 40, Color("6f5643"), 2.4, true)
		if done: draw_arc(m, 15.5, 0, TAU, 40, Pal.GOOD, 2.6, true); draw_polyline(PackedVector2Array([m + Vector2(-6, 0.5), m + Vector2(-1.5, 5), m + Vector2(7, -5)]), Pal.GOOD, 2.6, true)
		else:
			if v > 0.0: draw_arc(m, 15.5, -PI / 2, -PI / 2 + TAU * v, 40, Pal.EMBER, 2.8, true)
			draw_colored_polygon(Kit.star(m + Vector2(0, 0.6), 8.6), Pal.EMBER)
		draw_string(Kit.serif(), Vector2(64, 32), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 84, 21, Pal.GOOD if done else Pal.CREAM); draw_string(Kit.sans(), Vector2(64, 54), help, HORIZONTAL_ALIGNMENT_LEFT, size.x - 80, 14, Pal.MUTED)


## Somebody has something to say: their face, their name and one line.
class Speech extends PanelContainer:
	var until := 0.0
	func _init() -> void: visible = false; mouse_filter = MOUSE_FILTER_STOP; add_theme_stylebox_override("panel", Kit.panel()); custom_minimum_size.x = 392
	func say(m: Dictionary, line_: String) -> void:
		for c in get_children(): remove_child(c); c.queue_free()
		var h := Kit.row(14); add_child(Kit.pad(h, 14, 13, 18, 13)); add_child(Kit.Trim.new()); h.add_child(Kit.Face.new(m, 72)); var v := Kit.col(2); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(v); var n := Kit.row(8); v.add_child(n); n.add_child(Kit.text(m.name, 15, Pal.CREAM, "bold")); n.add_child(Kit.text(m.trade, 13, Pal.FAINT)); var l := Kit.wrap(line_, 16, Pal.CREAM, "serif"); l.custom_minimum_size.x = 272; v.add_child(l)
		visible = true; reset_size(); modulate.a = 0.0; create_tween().tween_property(self, "modulate:a", 1.0, 0.3); until = Time.get_ticks_msec() / 1000.0 + 14.0
	func _process(_d: float) -> void: if visible and Time.get_ticks_msec() / 1000.0 > until: visible = false
	func _gui_input(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed: visible = false; accept_event()
