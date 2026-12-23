class_name GoalsPanel extends VBoxContainer
## The list of goals: what is done first, then what is nearest. The order stays as it is while you look, until something is done or collected.

const ROW := 64.0
const SIDE := 176.0
const SEEN := 5.5                   # rows in view: the last is cut, so that you see there is more
const NUM := 98.0
var goals: Goals
var panels: Panels
var rows: Array[Row] = []
var list := Kit.col(0)
var all: Kit.Buy
var sub: Label
var shown := ""
var bar: ScrollContainer


func setup(g: Goals, p: Panels) -> void:
	goals = g; panels = p; add_theme_constant_override("separation", 12); p.custom_minimum_size.x = 540; p._head(g.ui.title, " "); var head := p.body.get_child(-1); p.body.move_child(head, 0); sub = head.get_child(0).get_child(1)
	all = Kit.Buy.new(); all.custom_minimum_size = Vector2(0, 44); all.size_flags_vertical = SIZE_FILL; all.pressed.connect(func() -> void: take("", all)); add_child(Kit.pad(all, 0, 0, 10, 0))
	bar = p._scroll(list, minf(ROW * SEEN, p.room + 20.0)); add_child(bar); bar.get_v_scroll_bar().custom_minimum_size.x = 5; refresh()


func take(id_: String, from: Control) -> void:
	panels.wants.emit("goal", id_); if GoalsCoins.take(panels.get_parent(), id_, from.get_global_rect().get_center()).steps > 0: refresh()


func refresh() -> void:
	var now_ := goals.list(); var done := now_.filter(func(g: Dictionary) -> bool: return g.done).size(); var key := "%d %d %d" % [goals.serial, done, now_.size()]
	sub.text = goals.ui.lasting % goals.income() if goals.income() > 0 else str(goals.ui.head)
	if key != shown:
		shown = key; for c in list.get_children(): list.remove_child(c); c.queue_free()
		rows.clear()
		for g: Dictionary in now_: var r := Row.new(); r.collect.connect(func() -> void: take(g.id, r.button)); r.setup(goals, g.t); list.add_child(r); rows.append(r)
		all.get_parent().visible = done > 1; var tall := minf(ROW * (SEEN if now_.size() > 6 else float(now_.size())), panels.room + (20.0 if done < 2 else -36.0)); if bar.custom_minimum_size.y != tall: bar.custom_minimum_size.y = tall; panels.reset_size()
	if done > 1: all.put(goals.ui.collect_all, goals.reward_text(goals.all_pay()), "go")
	for r in rows: r.show_goal(done)


## What to do, how far you are, and what it pays.
class Row extends Control:
	signal collect
	var goals: Goals; var t: Dictionary; var g := {}; var pay := ""; var button := Button.new()
	func setup(of: Goals, track: Dictionary) -> void:
		goals = of; t = track; custom_minimum_size = Vector2(0, ROW); mouse_filter = MOUSE_FILTER_PASS
		button.mouse_default_cursor_shape = CURSOR_POINTING_HAND; button.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE); button.offset_left = -SIDE; button.offset_top = 8; button.offset_bottom = -8; button.pressed.connect(func() -> void: collect.emit()); add_child(button)
		button.draw.connect(func() -> void:
			var c := Color("231605") if button.get_meta("kind", "") == "go" else Pal.CREAM
			button.draw_string(Kit.sans(true), Vector2(0, 20), goals.ui.collect, HORIZONTAL_ALIGNMENT_CENTER, button.size.x, 14, c); button.draw_string(Kit.sans(), Vector2(0, 38), pay, HORIZONTAL_ALIGNMENT_CENTER, button.size.x, 13, c))
	func show_goal(done: int) -> void:
		var x := goals.goal(t); var p := goals.reward_text(goals.reward(t)); button.visible = x.done
		var kind := "go" if done == 1 else "soft"; if x.done and button.get_meta("kind", "") != kind: Kit.paint(button, kind); button.set_meta("kind", kind)
		if p != pay or x.hash() != g.hash(): g = x; pay = p; queue_redraw(); button.queue_redraw()
	func _draw() -> void:
		if g.is_empty(): return
		var w := size.x - SIDE - 24.0; var c := Pal.CREAM if g.done else Pal.CREAM.darkened(0.06)
		if get_index() > 0: draw_rect(Rect2(0, 0, size.x, 1), Pal.LINE)
		draw_string(Kit.sans(true), Vector2(0, 26), g.says, HORIZONTAL_ALIGNMENT_LEFT, size.x - SIDE - 8.0, 15, c)
		var s := goals.progress(g); var sw := Kit.sans().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x; draw_string(Kit.sans(), Vector2(w - sw, 48), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.MUTED)
		var long := w - NUM; draw_rect(Rect2(0, 41, long, 4), Pal.LINE); draw_rect(Rect2(0, 41, long * g.share, 4), Pal.EMBER if g.done else Color("c9a56a"))
		if not g.done: draw_string(Kit.sans(), Vector2(size.x - SIDE, 37), pay, HORIZONTAL_ALIGNMENT_CENTER, SIDE, 14, Color("e9c48a") if pay.begins_with("+") else Pal.MUTED)
