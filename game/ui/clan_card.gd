class_name ClanCard extends Button
## Your clan, always in sight over the town: its banner, its level, and the three tasks everybody works on now. Gold when a reward waits. A click opens the clan, or collects.

const WIDE := 300.0
const HEAD := 50.0
const ROW := 36.0
signal act(what: String, arg: Variant)
var slim := false        # on a phone beside the upgrades: only the gold that waits. The tasks are on the page Clan
var key := ""; var lit := false; var name_ := ""; var level := ""; var cloth := [0, 0]; var rows := []; var pay := ""


func _init() -> void:
	Hud._bare(self); focus_mode = FOCUS_NONE; visible = false; size = Vector2(WIDE, HEAD); mouse_default_cursor_shape = CURSOR_POINTING_HAND
	pressed.connect(func() -> void: act.emit("guild_collect" if lit else "page", null if lit else "company"))


func put(g: Guild) -> void:
	if not g.has() or g.game.first_raid_alone(): visible = false; return
	var w: Dictionary = Hud.words.clan_card; var s := g.state(); var now := g.now(); var all := []; lit = not g.waiting.is_empty(); var gold := 0.0
	for q: Dictionary in s.goals:
		var n := int(q.need); var done: bool = float(q.done) > 0.0
		if done: all.append([str(GuildState.data.goals[q.kind].icon), w.next % Perks.about(maxf(0.0, float(q.done) + float(GuildState.num.goal_rest) - now)), "", -1.0])
		else: var have := mini(GuildState.total(q.by), n); all.append([str(GuildState.data.goals[q.kind].icon), w.tasks[q.kind], "%s / %s" % [Kit.num(have), Kit.num(n)], snappedf(have / maxf(1.0, n), 0.004)])
	for m: Dictionary in g.waiting: gold += g.goal_gold(m.minutes)
	var p: String = w.collect % Kit.cash(gold) if lit else ""; var k := str([s.name, s.level(), s.colour, s.crest, all, p]); visible = true; if k == key: return
	if slim and not lit: visible = false; key = ""; return
	if slim: size = Vector2(WIDE, 46); all.clear()
	key = k; name_ = s.name; level = w.level % s.level(); cloth = [s.colour, s.crest]; rows = all; pay = p; if not slim: size = Vector2(WIDE, HEAD + ROW * rows.size() + (44.0 if lit else 6.0))
	tooltip_text = w.tip_collect if lit else w.tip; queue_redraw()


func _draw() -> void:
	if slim: draw_style_box(Kit.over_town(false, true), Rect2(Vector2.ZERO, size)); GuildCrest.paint(self, Rect2(11, 7, 24, 32), cloth[0], cloth[1]); draw_string(Kit.sans(true), Vector2(46, 29), pay, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("ffe2a0")); return
	var over := is_hovered(); draw_style_box(Kit.over_town(over), Rect2(Vector2.ZERO, size)); GuildCrest.paint(self, Rect2(12, 8, 27, 36), cloth[0], cloth[1])
	var tw := Kit.sans().get_string_size(level, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x; draw_string(Kit.serif(), Vector2(50, 33), name_, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 72 - tw, 20, Pal.CREAM); draw_string(Kit.sans(), Vector2(WIDE - 14 - tw, 32), level, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.MUTED)
	for i in rows.size():
		var r: Array = rows[i]; var y := HEAD + i * ROW; var on: bool = r[3] >= 0.0; var c := Pal.CREAM if on else Pal.FAINT; var wide := Kit.sans().get_string_size(r[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		_sign(r[0], Vector2(26, y + 15), PageBits.GOLD if on else Pal.FAINT)
		draw_string(Kit.sans(), Vector2(50, y + 15), r[1], HORIZONTAL_ALIGNMENT_LEFT, WIDE - 72 - wide, 14, c); if not on: continue
		draw_string(Kit.sans(), Vector2(WIDE - 14 - wide, y + 15), r[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.MUTED); PageBits.bar(self, Rect2(50, y + 21, WIDE - 64, 6), r[3], Color("6f9be0"))
	if pay == "": return
	var b := Rect2(10, size.y - 42, WIDE - 20, 34); draw_style_box(Kit.plate("pay", "hover" if over else "normal"), b); draw_string(Kit.sans(true), Vector2(b.position.x, b.position.y + 23), pay, HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 15, Color("ffe2a0"))

func _sign(kind: String, m: Vector2, c: Color) -> void:
	if kind == "guns": kind = "e:sword"
	if kind.begins_with("e:"): Kit.emblem(self, kind.trim_prefix("e:"), m, 0.72, c)
	else: PageBits.glyph(self, kind, m, 0.68, c); draw_set_transform(Vector2.ZERO)
