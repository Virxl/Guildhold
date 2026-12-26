class_name FestivalSign extends Button
## The town event, small in the town: its picture, its name and the time that is left. Gold when a reward waits. A click opens its card. It also hangs the flags in the street.

const TALL := 56.0
const LOW := 44.0                    # where it lies under something else
var main: Control
var f: Festival
var name_ := ""; var line := ""; var lit := false; var pic: LogIcon; var flags: Bunting; var hung := ""


func setup(m: Control) -> void:
	main = m; f = m.game.feature("festival"); Hud._bare(self); focus_mode = FOCUS_NONE; mouse_default_cursor_shape = CURSOR_POINTING_HAND; visible = false; size = Vector2(196, TALL); tooltip_text = Festival.ui.sign; m.act.add_child(self); pic = LogIcon.new("find:fest_harvest", Vector2(36, 36)); add_child(pic)
	flags = Bunting.new(); flags.visible = false; m.vista.banner.get_parent().add_child(flags); mouse_entered.connect(queue_redraw); mouse_exited.connect(queue_redraw)
	pressed.connect(func() -> void: if main.watching.is_empty(): main.game.touch(); main.sound.say("tick"); main.panels.open("festival"))
	f.began.connect(func() -> void: if main.watching.is_empty() and main.front == null: main.note("bags", Festival.ui.began % f.on.name, f.on.short, "", 9.0))
	f.paid.connect(func(x: float) -> void: main.note("cash", Festival.ui.paid, "+" + Kit.cash(x)))


## Four times a second.
func tick() -> void:
	visible = not f.on.is_empty() and main.watching.is_empty(); flags.visible = not f.on.is_empty(); if f.on.is_empty(): return
	if hung != f.on.id: hung = f.on.id; flags.dress(f.on); pic.what = "find:fest_" + hung; pic._ask()
	var b: String = Festival.ui.ready if f.waiting() > 0 else Festival.ui.left % Game.span(f.left()); if name_ == f.on.name and b == line and lit == (f.waiting() > 0): return
	name_ = f.on.name; line = b; lit = f.waiting() > 0; queue_redraw()


## Beside the next goal where there is room, or else in the list at the upper left. Says where that list goes on.
func place(free: Rect2, x: float, y: float, foot: float) -> float:
	if visible and Phone.on and main.clan.visible and main.clan.slim: visible = false        # there is no room for both: the gold that waits comes first
	if not visible: return y
	var at: float = x + main.shifts.size.x + 10.0 + GoalsTracker.WIDE + 10.0; var room := free.end.x - 12.0 - at; var beside := not Phone.on and room >= 160.0; var z := Vector2(minf(room, 204.0), TALL) if beside else Vector2(196.0, LOW); if size != z: size = z; queue_redraw()
	pic.position = Vector2(10, (size.y - pic.size.y) / 2.0); position = Vector2(at, foot) if beside else Vector2(x, y); if beside: return y
	y += size.y + 8.0; if Phone.on and main.head.position.x < position.x + size.x + 8.0: main.head.position.y = maxf(main.head.position.y, y)        # with large text there is little sky
	return y


func _draw() -> void:
	draw_style_box(Kit.over_town(is_hovered(), lit), Rect2(Vector2.ZERO, size)); var y := size.y / 2.0; var w := size.x - 62.0
	draw_string(Kit.sans(true), Vector2(54, y - 4), Kit.cut(name_, w, 14, true), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.CREAM); draw_string(Kit.sans(lit), Vector2(54, y + 14), line, HORIZONTAL_ALIGNMENT_LEFT, w, 14, Color("ffd67a") if lit else Pal.MUTED)
