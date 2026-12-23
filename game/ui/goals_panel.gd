class_name GoalsPanel extends VBoxContainer
## The goals as cards: what is done first, then what is nearest. While you look the cards stay where they are: only one that is done or collected changes places with another, so that the finished ones are always first.

const LEAST := 108.0                 # how tall a card is, at the least and at the most
const MOST := 128.0
const WIDE := 320.0                  # and about how wide
var goals: Goals
var panels: Panels
var rows: Array[Row] = []            # in the order they are shown
var grid := PageBits.Tiles.new(3, 120.0)
var all := All.new()
var sub: Label
var shown := ""
var bar: ScrollContainer


func setup(g: Goals, p: Panels) -> void:
	goals = g; panels = p; add_theme_constant_override("separation", 12); p._head(g.ui.title, " "); var head := p.body.get_child(-1); p.body.move_child(head, 0); sub = head.get_child(0).get_child(1); sub.add_theme_font_size_override("font_size", 15)
	head.add_child(all); head.move_child(all, 1); all.pressed.connect(func() -> void: take("", all)); grid.cols = clampi(int((p.page.x + 10.0) / WIDE), 2, 5); bar = p._scroll(grid, 100.0); add_child(bar); bar.get_v_scroll_bar().custom_minimum_size.x = 5; refresh()


func take(id_: String, from: Control) -> void:
	panels.wants.emit("goal", id_); var main: Node = panels; while main and not main.has_method("_do"): main = main.get_parent()
	if main and GoalsCoins.take(main, id_, from.get_global_rect().get_center()).steps > 0:
		for r in rows: if id_ == r.t.id or (id_ == "" and r.g.done): r.flash()
		refresh()


func refresh() -> void:
	var now_ := goals.list(); var done := now_.filter(func(g: Dictionary) -> bool: return g.done).size(); var key := "%d %d %d" % [goals.serial, done, now_.size()]
	var s: String = goals.ui.raised % goals.income() if goals.income() > 0 else str(goals.ui.head); if sub.text != s: sub.text = s
	if key != shown:
		var first := shown == ""; shown = key; var cards: Array[Control] = []; var next: Array[Row] = rows.filter(func(r: Row) -> bool: return now_.any(func(g: Dictionary) -> bool: return g.id == r.t.id))
		for g: Dictionary in now_:
			if next.any(func(r: Row) -> bool: return r.t.id == g.id): continue
			var r := Row.new(); r.setup(goals, g.t); r.collect.connect(func() -> void: take(r.t.id, r.button)); next.append(r)
		var at := next.size() - 1
		for k in done:
			if goals.done(next[k].t): continue
			while not goals.done(next[at].t): at -= 1
			var r := next[k]; next[k] = next[at]; next[at] = r
		cards.assign(next)
		rows = next; var many := ceilf(rows.size() / float(grid.cols)); var tall := panels.page.y - 62.0 - 12.0 - (16.0 if panels.fixed != Vector2.ZERO else 0.0); grid.tall = clampf(floorf((tall - grid.gap * (many - 1.0)) / maxf(1.0, many)), LEAST, MOST); bar.custom_minimum_size.y = tall; bar.get_child(0).add_theme_constant_override("margin_right", 10 if many * (grid.tall + grid.gap) - grid.gap > tall + 1.0 else 0); grid.put(cards, not first and goals.game.settings.motion)
	all.visible = done > 1; if done > 1: all.put(goals.ui.collect_all, goals.reward_text(goals.all_pay()), panels.page.x - 330.0)
	for r in rows: r.show_goal()


## Take everything at once, and what that is.
class All extends Button:
	var a := ""; var b := ""
	func _init() -> void: Kit.paint(self, "go"); size_flags_vertical = SIZE_SHRINK_CENTER; mouse_default_cursor_shape = CURSOR_POINTING_HAND; visible = false
	func put(word: String, pay: String, most: float) -> void:
		var f := Kit.sans(); while f.get_string_size(pay, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > most - 32.0 and pay.contains(", "): pay = pay.left(pay.rfind(", "))
		if word == a and pay == b: return
		a = word; b = pay; custom_minimum_size = Vector2(maxf(200.0, 32.0 + f.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x), 54); queue_redraw()
	func _draw() -> void: draw_string(Kit.sans(true), Vector2(0, 23), a, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Color("231605")); draw_string(Kit.sans(), Vector2(0, 42), b, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color("4a2f0e"))


## What to do, how far you are, and what it pays.
class Row extends Control:
	signal collect
	const LEFT := 72.0; const ASK := 104.0
	var goals: Goals; var t: Dictionary; var g := {}; var pay := ""; var button := Kit.button("", "go", 15); var medal: PageBits.Medal; var meter := PageBits.Meter.new(8.0); var shine := 0.0
	func setup(of: Goals, track: Dictionary) -> void:
		goals = of; t = track; mouse_filter = MOUSE_FILTER_PASS; set_process(false); medal = PageBits.Medal.new(t.id, 46.0); add_child(medal); medal.position = Vector2(14, 14); add_child(meter); meter.motion = goals.game.settings.motion
		button.text = goals.ui.collect; button.pressed.connect(func() -> void: collect.emit()); add_child(button); resized.connect(_fit)
	func _fit() -> void: meter.position = Vector2(LEFT, 45); meter.size = Vector2(_long(), 8); button.size = Vector2(ASK, 34); button.position = Vector2(size.x - ASK - 12.0, size.y - 45.0); queue_redraw()
	func _long() -> float: return maxf(40.0, size.x - LEFT - 14.0 - (0.0 if g.is_empty() else Kit.sans().get_string_size(goals.progress(g), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 12.0))
	## How large the letters of the goal can be. Every goal there is fits at 14: dev/goalsclick.gd looks at all of them.
	static func fit(says: String, wide: float) -> int:
		var z := 16
		while z > 14 and Kit.sans(true).get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > wide: z -= 1
		return z
	func show_goal() -> void:
		var x := goals.goal(t); var p := goals.reward_text(goals.reward(t)); button.visible = x.done; if p == pay and x.hash() == g.hash(): return
		var other: bool = g.is_empty() or x.goal != g.goal; g = x; pay = p; meter.tint(Pal.EMBER if x.done else Color("c9a56a")); medal.tint(Color("ffc97c") if x.done else PageBits.GOLD); meter.size.x = _long(); meter.put(x.share, other); queue_redraw()
	func flash() -> void: if goals.game.settings.motion: shine = 1.0; set_process(true); z_index = 1
	func _process(d: float) -> void: shine = maxf(0.0, shine - d / 0.8); queue_redraw(); if shine <= 0.0: set_process(false); z_index = 0
	func _draw() -> void:
		if g.is_empty(): return
		var r := Rect2(Vector2.ZERO, size); draw_style_box(PageBits.board(0, 0, Color("453021") if g.done else PageBits.BOARD, Color("d9a45c") if g.done else Color("4d3a2f")), r); var wide := size.x - LEFT - 12.0
		draw_string(Kit.sans(true), Vector2(LEFT, 32), g.says, HORIZONTAL_ALIGNMENT_LEFT, -1, fit(g.says, wide), Pal.CREAM); draw_string(Kit.sans(), Vector2(0, 54), goals.progress(g), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 14.0, 14, Pal.CREAM if g.done else Pal.MUTED)
		var base := size.y - 22.0; draw_string(Kit.sans(), Vector2(14, base), goals.ui.pays, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.MUTED); var room := size.x - LEFT - (ASK + 22.0 if g.done else 12.0); var f := Kit.sans(true)
		if f.get_string_size(pay, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x <= room: draw_string(f, Vector2(LEFT, base), pay, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, PageBits.GOLD)
		else:        # the cash above, and what lasts below it
			var two := pay.replace(", ", "\n") if pay.count(", ") == 1 else pay; draw_multiline_string(f, Vector2(LEFT, base - 9.0), two, HORIZONTAL_ALIGNMENT_LEFT, room, 14, 2, PageBits.GOLD)
		if shine > 0.0: draw_style_box(Kit.flat(Color(1.0, 0.78, 0.38, 0.45 * shine), 5, Color(1.0, 0.88, 0.60, shine)), r)
