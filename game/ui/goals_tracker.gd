class_name GoalsTracker extends Button
## The one goal that is nearest, small and quiet under your cash. When it is done it lights up, and a click collects it.
## It also keeps the button at the right up to date and moves whoever is speaking out of its way.

const AT := Vector2(24, 112)
const TALL := 48.0
const WIDE := 236.0
const STAY := 8.0                    # it does not jump to another goal more often than this
var main: Control
var game: Game
var goals: Goals
var on := {}                         # the goal it shows: see Goals.goal
var many := 0                        # how many are done, when they can be collected together
var a := ""
var b := ""
var share := 0.0
var lit := false
var since := 0.0
var turn := 1.0                      # below 1 the words are sliding in
var glow := 0.0
var _rang := -99.0


func setup(m: Control) -> void:
	main = m; game = m.game; goals = game.feature("goals"); visible = false; position = AT; size = Vector2(WIDE, TALL); focus_mode = FOCUS_NONE; mouse_default_cursor_shape = CURSOR_POINTING_HAND; m.hud.add_child(self)
	for s in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw); mouse_exited.connect(queue_redraw); pressed.connect(_press)


func _press() -> void:
	if not main.watching.is_empty(): return
	if not lit:
		if main.opener != "goals": main._toggle("goals")
		return
	GoalsCoins.take(main, "" if many > 0 else str(on.id), global_position + size / 2); on = {}; tick(); turn = 0.0; main.panels.refresh()


## Four times a second.
func tick() -> void:
	var list := goals.list(); var done := list.filter(func(g: Dictionary) -> bool: return g.done); var icon: Kit.Icon = main.icons.goals; icon.visible = goals.open(); icon.mark = not done.is_empty() and main.opener != "goals"; icon.queue_redraw()
	visible = not list.is_empty(); mouse_filter = MOUSE_FILTER_STOP if main.watching.is_empty() else MOUSE_FILTER_IGNORE
	main.rail.reset_size(); main.rail.position.y = roundf((main._tall() - main.rail.size.y) / 2)        # it grows as more buttons come
	if list.is_empty(): on = {}; return
	var t := Time.get_ticks_msec() / 1000.0; var best: Dictionary = list[0]; var was: Array = list.filter(func(g: Dictionary) -> bool: return g.id == on.get("id", "")); var same := false
	if not was.is_empty() and was[0].done == best.done: same = best.done or t - since < STAY or best.eta > was[0].eta * 0.5
	var next: Dictionary = was[0] if same else best
	if next.id != on.get("id", "") or next.goal != on.get("goal", 0.0): since = t; turn = 0.0 if game.settings.motion and not on.is_empty() else minf(turn, 1.0)
	on = next; many = done.size() if done.size() >= int(goals.num.together) else 0
	if on.done and not lit and t - _rang > 20.0: _rang = t; main.sound.say("goal")
	lit = on.done; share = on.share
	a = on.says if many == 0 else goals.ui.done_many % many
	b = goals.progress(on) if not lit else goals.ui.collect_what % goals.reward_text(goals.reward(on.t) if many == 0 else goals.all_pay())
	if many > 0: b = goals.ui.collect_all
	tooltip_text = goals.ui.reward % goals.reward_text(goals.reward(on.t)) if not lit else ("" if many == 0 else goals.reward_text(goals.all_pay()))
	size = Vector2(maxf(WIDE, 40.0 + maxf(_wide(a, false, 14), _wide(b, true, 14) if lit else 0.0)), TALL); queue_redraw()
static func _wide(s: String, bold: bool, fs: int) -> float: return Kit.sans(bold).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


func _process(d: float) -> void:
	if main == null: return
	var y := AT.y + (TALL + 12.0 if visible else 0.0); main.speech.position.y = y; if main.visits: main.visits.offer.position.y = y
	modulate.a = 0.0 if main.card.visible and main.card.get_rect().intersects(Rect2(position, size)) else 1.0
	if not visible: return
	if turn < 1.0: turn = minf(1.0, turn + d * 4.0) if game.settings.motion else 1.0; queue_redraw()
	if lit and game.settings.motion: glow = fmod(glow + d, 3.0); queue_redraw()


func _draw() -> void:
	var over := is_hovered(); var r := Rect2(Vector2.ZERO, size); var e := 1.0 - pow(1.0 - turn, 3.0); var x := 13.0 - 16.0 * (1.0 - e)
	if lit:
		var box := Kit.flat(Pal.EMBER.lightened(0.18) if over else Color("f3ad55"), 4, Color("7c5220")); box.shadow_color = Color(1.0, 0.72, 0.32, 0.34 + 0.16 * sin(glow * TAU / 3.0)); box.shadow_size = 14; draw_style_box(box, r); draw_rect(Rect2(4, 1, size.x - 8, 1), Color(1, 0.93, 0.78, 0.6)); draw_rect(Rect2(4, size.y - 3, size.x - 8, 2), Color("b87a34"))
		if glow < 0.7 and game.settings.motion: var gx := lerpf(6.0, size.x - 34.0, glow / 0.7); draw_colored_polygon(PackedVector2Array([Vector2(gx + 12, 2), Vector2(gx + 28, 2), Vector2(gx + 16, size.y - 4), Vector2(gx, size.y - 4)]), Color(1, 1, 1, 0.22 * sin(glow / 0.7 * PI)))
		draw_string(Kit.sans(), Vector2(x, 20), a, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("4a2f0e", e)); draw_string(Kit.sans(true), Vector2(x, 38), b, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("231605", e)); return
	draw_style_box(Kit.flat(Color(Color("48342a") if over else Color("2a1c15"), 0.86 if over else 0.62), 4, Color(Color("8f7459") if over else Color("6f5643"), 0.8)), r)
	draw_string(Kit.sans(), Vector2(x, 20), a, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Pal.CREAM, e)); var w := _wide(b, false, 13); draw_string(Kit.sans(), Vector2(size.x - 13 - w, 38), b, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(Pal.MUTED, e))
	var long := size.x - 26.0 - w - 12.0; draw_rect(Rect2(13, 32, long, 4), Color("5d483b")); draw_rect(Rect2(13, 32, long * share * e, 4), Color("d9b36c"))
