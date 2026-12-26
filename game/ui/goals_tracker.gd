class_name GoalsTracker extends Button
## The one goal that is nearest, small and quiet beside the quests. When it is done it lights up, and a click collects it.

const TALL := 56.0
static var WIDE := 214.0             # on a phone what is left of the town beside the quests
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
var log_ := false                    # what waits is a reward of the collection log
var _rang := -99.0
var ready_ := 0                      # how many are done


func setup(m: Control) -> void:
	main = m; game = m.game; goals = game.feature("goals"); visible = false; size = Vector2(WIDE, TALL); focus_mode = FOCUS_NONE; mouse_default_cursor_shape = CURSOR_POINTING_HAND; m.act.add_child(self)
	for s in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw); mouse_exited.connect(queue_redraw); pressed.connect(_press)


func _press() -> void:
	if not main.watching.is_empty(): return
	if log_: GoalsPanel.on_log = true; main._go("goals"); return
	if not lit:
		GoalsPanel.on_log = false; if main.opener != "goals": main._toggle("goals")
		return
	GoalsCoins.take(main, "" if many > 0 else str(on.id), global_position + size / 2); on = {}; tick(); turn = 0.0; main.panels.refresh()


## Four times a second.
func tick() -> void:
	var list := goals.list(); var done := list.filter(func(g: Dictionary) -> bool: return g.done)
	ready_ = done.size(); visible = not list.is_empty(); mouse_filter = MOUSE_FILTER_STOP if main.watching.is_empty() else MOUSE_FILTER_IGNORE
	var kept: Collection = game.feature("collection"); log_ = done.is_empty() and kept.open() and not kept.waiting().is_empty() and main.opener != "goals"
	if log_: visible = true; on = {}; many = 0; lit = true; a = Hud.words.aim.log; b = Hud.words.aim.open; tooltip_text = ""; queue_redraw(); return
	if list.is_empty(): on = {}; return
	if done.is_empty() and game.goal_now().get("id", "") != "": visible = false; on = {}; lit = false; many = 0; return        # one thing to do at a time: the step above says what
	var t := Time.get_ticks_msec() / 1000.0; var best: Dictionary = list[0]; var was: Array = list.filter(func(g: Dictionary) -> bool: return g.id == on.get("id", "")); var same := false
	if not was.is_empty() and was[0].done == best.done: same = best.done or t - since < STAY or best.eta > was[0].eta * 0.5
	var next: Dictionary = was[0] if same else best
	if next.id != on.get("id", "") or next.goal != on.get("goal", 0.0): since = t; turn = 0.0 if game.settings.motion and not on.is_empty() else minf(turn, 1.0)
	on = next; many = done.size() if done.size() >= int(goals.num.together) else 0
	if on.done and not lit: glow = 0.0
	if on.done and not lit and t - _rang > 20.0: _rang = t; main.sound.say("goal")
	lit = on.done; share = on.share
	a = says(on) if many == 0 else goals.ui.done_many % many; if Phone.on: a = Kit.cut(a, WIDE - 24.0)
	var pay: String = goals.reward_text(goals.reward(on.t) if many == 0 else goals.all_pay(done)); b = goals.progress(on) if not lit else goals.ui.collect_what % pay
	if many > 0: b = goals.ui.collect_all
	elif lit and _wide(b, true, 14) > WIDE - 26.0: b = goals.ui.collect_some        # what it is stands beside the cash a moment later
	tooltip_text = goals.ui.reward % pay if not lit else ("" if many == 0 else pay)
	if a != str(on.says) and many == 0: tooltip_text = "%s\n%s" % [on.says, tooltip_text]
	size = Vector2(WIDE, TALL); queue_redraw()
## The goal in the few words there is room for.
func says(g: Dictionary) -> String:
	var t: Dictionary = g.t; if g.goal == 1.0 and t.has("one"): return t.get("short_one", t.one)
	return str(t.get("short", t.says)) % goals.number(t, g.goal)
static func _wide(s: String, bold: bool, fs: int) -> float: return Kit.sans(bold).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


func _process(d: float) -> void:
	if main == null: return
	if not visible: return
	if turn < 1.0: turn = minf(1.0, turn + d * 4.0) if game.settings.motion else 1.0; queue_redraw()
	if lit and glow < 0.7 and game.settings.motion: glow = minf(0.7, glow + d); queue_redraw()        # light runs over it once, then it stands still


func _draw() -> void:
	var over := is_hovered(); var r := Rect2(Vector2.ZERO, size); var e := 1.0 - pow(1.0 - turn, 3.0); var x := 13.0 - 16.0 * (1.0 - e)
	if lit:
		draw_style_box(Kit.over_town(over, true), r)
		if glow < 0.7 and game.settings.motion: var gx := lerpf(6.0, size.x - 34.0, glow / 0.7); draw_colored_polygon(PackedVector2Array([Vector2(gx + 12, 2), Vector2(gx + 28, 2), Vector2(gx + 16, size.y - 4), Vector2(gx, size.y - 4)]), Color(1, 0.9, 0.6, 0.22 * sin(glow / 0.7 * PI)))
		draw_string(Kit.sans(), Vector2(x, 23), a, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Pal.CREAM, e)); draw_string(Kit.sans(true), Vector2(x, 43), b, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("ffd67a", e)); return
	draw_style_box(Kit.over_town(over), r)
	draw_string(Kit.sans(), Vector2(x, 23), a, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Pal.CREAM, e)); var w := _wide(b, false, 14); draw_string(Kit.sans(), Vector2(size.x - 13 - w, 43), b, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Pal.MUTED, e))
	var long := size.x - 26.0 - w - 12.0; PageBits.bar(self, Rect2(13, 35, long, 7), share * e, Color("6f9be0"))
