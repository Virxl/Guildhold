class_name Panels extends PanelContainer
## The one floating panel. It holds one thing at a time and is always beside the button that opened it.

signal closed
signal wants(what: String, arg: Variant)

var game: Game
var kind := ""
var body: VBoxContainer
var live: Array[Callable] = []       # small updates while the panel is open
var shown_best := -1
var picked := -1
var tab := 0                         # the gang: people or the job
var room := 330.0                    # how tall a list may grow


func setup(g: Game) -> void:
	game = g; visible = false
	add_theme_stylebox_override("panel", Kit.panel())


func open(k: String, arg: Variant = null) -> void:
	kind = k; live.clear()
	for c in get_children(): remove_child(c); c.queue_free()
	body = Kit.col(12); add_child(Kit.pad(body, 24, 18, 24, 22)); add_child(Kit.Trim.new()); custom_minimum_size = Vector2(456, 0)
	match k:
		"yard": _yard()
		"company": _company()
		"road": _road()
		"settings": _settings()
		"rebuild": _rebuild()
		"away": _away(arg)
		"lit": _lit(arg)
	for f in game.features: f.panel(k, body, self)
	visible = true; reset_size(); _keep_on_screen(body); modulate.a = 0; create_tween().tween_property(self, "modulate:a", 1.0, 0.14)


## On a very short screen the whole panel scrolls, so its last button can always be reached.
func _keep_on_screen(of: Control) -> void:
	await get_tree().process_frame; await get_tree().process_frame
	if not is_instance_valid(of) or of != body or not visible: return
	var w := get_window(); var most := w.size.y / w.content_scale_factor - (112.0 if game.settings.strip else 44.0)
	if of.size.y <= most: return
	var pad := of.get_parent(); pad.remove_child(of); pad.add_child(_scroll(of, most)); reset_size()


## touched is false when nobody closed it: Sunday came while it was open.
func shut(touched := true) -> void:
	if not visible: return
	if touched: game.touch()
	visible = false; kind = ""; live.clear(); closed.emit()


func refresh() -> void:
	if not visible: return
	if kind == "yard" and (shown_best != game.rules.best or can_rebuild_shown != game.rules.can_renew()): open("yard"); return
	if kind == "company" and int(game.page().get("id", -1)) != page_id: open("company"); return
	for f in live: f.call()


var page_id := -1
## A question for you: who is speaking, what they say, and either two answers to choose from or how it went.
func _page(p: Dictionary, box: Control, title := "") -> void:
	var m := game.members(); var flame := Pal.EMBER; var who: String = p.who
	for i in 11: if game.content.company[i].name == p.who: flame = m[i + 1].flame; who = "%s, %s" % [p.who, str(game.content.company[i].trade).to_lower()]
	var v := Kit.col(7); var h := Kit.row(8); h.add_child(Kit.Dot.new(flame)); h.add_child(Kit.text(title if title != "" else (game.story.ui.book if game.settings.solo else who), 13, Pal.MUTED)); v.add_child(h)
	v.add_child(Kit.wrap(p.says, 16 if p.reply == "" else 14, Pal.CREAM if p.reply == "" else Pal.MUTED, "serif"))
	if p.reply != "": v.add_child(Kit.wrap(p.reply, 16, Pal.CREAM, "serif"))
	if p.options.size() == 2:
		var r := Kit.row(8)
		for i in 2:
			var c: String = ["a", "b"][i]; var b := Kit.button(p.options[i], "go" if p.pick == c else "soft"); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.pressed.connect(func() -> void: wants.emit("pattern", [int(p.n) % 12, c])); r.add_child(b)
		v.add_child(r)
	box.add_child(v)


func _head(title: String, sub := "") -> void:
	var h := Kit.row(8); var v := Kit.col(0); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_child(Kit.text(title, 28, Pal.CREAM, "serif"))
	if sub != "": v.add_child(Kit.wrap(sub, 13, Pal.MUTED))
	h.add_child(v); var x := Kit.Icon.new("close", "Close"); x.size_flags_vertical = SIZE_SHRINK_BEGIN; x.pressed.connect(shut); h.add_child(x); body.add_child(h)


func _scroll(inner: Control, tall: float) -> ScrollContainer:
	var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.custom_minimum_size = Vector2(0, tall); inner.size_flags_horizontal = SIZE_EXPAND_FILL; s.add_child(Kit.pad(inner, 0, 0, 10, 0)); (s.get_child(0) as Control).size_flags_horizontal = SIZE_EXPAND_FILL
	_thin_bar(s.get_v_scroll_bar())
	return s


func _thin_bar(bar: ScrollBar) -> void:
	bar.add_theme_stylebox_override("scroll", StyleBoxEmpty.new()); var wide := bar is HScrollBar
	for n in ["grabber", "grabber_highlight", "grabber_pressed"]: bar.add_theme_stylebox_override(n, Kit.flat(Color("56453c"), 3, Color.TRANSPARENT, 0 if wide else 3, 2 if wide else 0))


# ---- the hideout

var can_rebuild_shown := false
func _yard() -> void:
	var r := game.rules; shown_best = r.best; can_rebuild_shown = r.can_renew()
	_head("Your hideout"); var sub := Kit.text("", 13, Pal.MUTED); (body.get_child(0).get_child(0) as VBoxContainer).add_child(sub)
	if game.yard_high >= 0: body.add_child(Kit.wrap(game.story.yard[game.yard_high], 15, Pal.CREAM.darkened(0.10), "serif"))
	live.append(func() -> void: sub.text = "%s a second" % Kit.cash(r.rate()))
	if can_rebuild_shown:
		var b := Kit.row(12); var t := Kit.col(0); t.size_flags_horizontal = SIZE_EXPAND_FILL; t.add_child(Kit.text("The law is getting close", 14, Pal.CREAM, "bold")); var gain := Kit.text("", 13, Pal.EMBER); t.add_child(gain); b.add_child(t)
		var go := Kit.button("Compare plans"); go.size_flags_vertical = SIZE_SHRINK_CENTER; go.pressed.connect(func() -> void: open("rebuild")); b.add_child(go)
		live.append(func() -> void: gain.text = "+%d%% income for good, and %d experience" % [_gain(), int(game.feature("perks").data.experience)]); var box := PanelContainer.new(); box.add_theme_stylebox_override("panel", Kit.flat(Color("33241a"), 4, Color("7a5c38"), 14, 10)); box.add_child(b); body.add_child(box)
	var list := Kit.col(0); var top := mini(r.best + 1, 19) if r.renewals > 0 or r.best > 0 else 0
	for k in range(top, -1, -1): list.add_child(_station(k, k == top))
	body.add_child(_scroll(list, minf(66.0 * (top + 1), room - (74.0 if r.can_renew() else 0.0) - (24.0 if game.yard_high >= 0 else 0.0))))
	for f in live: f.call()


func _gain() -> int:
	var r := game.rules; return int(round(((1.0 + 0.05 * r.insight_total()) / (1.0 + 0.05 * r.insight) - 1.0) * 100.0))


func _station(k: int, first: bool) -> Control:
	var r := game.rules; var v := Kit.col(0)
	if not first: v.add_child(Kit.rule())
	var h := Kit.row(12); var t := Kit.col(1); t.size_flags_horizontal = SIZE_EXPAND_FILL; t.size_flags_vertical = SIZE_SHRINK_CENTER
	var name_ := Kit.text(game.content.stations[k].name, 15, Pal.CREAM if r.lv[k] > 0 else Pal.MUTED, "bold"); var line := Kit.text("", 13, Pal.MUTED); t.add_child(name_); t.add_child(line)
	var thin := Kit.Thin.new(3.0, Color("a99287")); t.add_child(Kit.gap(0, 3)); t.add_child(thin); h.add_child(t)
	var b := Kit.Buy.new(); b.pressed.connect(func() -> void: wants.emit("buy", k)); h.add_child(b); v.add_child(Kit.pad(h, 0, 10, 0, 10))
	var f: Improve = game.feature("improve"); var ask := Kit.link(Improve.data.ui.choose); ask.add_theme_color_override("font_color", Color("cdbf9c")); t.add_child(ask); var pick := Improve.Pick.new(f); v.add_child(pick); pick.chosen.connect(refresh)
	ask.pressed.connect(func() -> void:        # the strip has no cards, so there you choose here
		if game.settings.strip: pick.set_meta("open", true); refresh(); pick.reveal()
		else: wants.emit("show", k))
	live.append(func() -> void:
		var lv := r.lv[k]; var n := buy_count(r, k); var ok := r.can_afford(k, n)
		line.text = ("%s a second" % Kit.cash(r.station_rate(k)) + "  ·  level %d" % lv) if lv > 0 else game.content.stations[k].line
		thin.visible = lv > 0; thin.put(fmod(lv, 25) / 25.0)
		b.put("Open" if lv == 0 else ("To level %d" % (lv + n) if n > 1 else "Upgrade"), Kit.cost(r.price_n(k, n)), ("go" if int(r.best_buy().k) == k else "soft") if ok else "wait")
		ask.visible = f.waiting(k) != Improve.NONE and not pick.has_meta("open"); if pick.has_meta("open"): pick.put(k)
		v.tooltip_text = game.content.stations[k].line + ("\n" + str(game.story.yard[k]) if k <= game.yard_high else "") + ("" if lv == 0 else "\nMakes twice as much at level %d." % (lv + r.to_next_doubling(k))) + ("" if lv == 0 else "\n" + f.details(k)))
	return v


## As many levels as you can afford, stopping at the next doubling.
static func buy_count(r: Rules, k: int) -> int:
	if r.lv[k] == 0: return 1
	var n := r.to_next_doubling(k)
	while n > 1 and not r.can_afford(k, n): n -= 1
	return n


## What you lose, what you keep, what you gain and how long it takes to catch up. Then the plans.
func _rebuild() -> void:
	var r := game.rules; var perks: Perks = game.feature("perks"); var w: Dictionary = perks.data.words; _head(game.content.ui.rebuild_title)
	var rows := Kit.col(5); body.add_child(rows); var gain := _fact(rows, w.gain, Pal.EMBER); _fact(rows, w.keep).text = w.keep_perks if perks.spent() > 0 else w.keep_all; _fact(rows, w.lose).text = w.lose_some if r.keep_share > 0.0 or r.start_built > 0 else w.lose_all
	var start := _fact(rows, w.start); perks.say_way_back(_fact(rows, w.time))
	live.append(func() -> void: var h := r.start_supplies(); gain.text = w.gain_all % [_gain(), int(perks.data.experience)]; start.text = w.start_all % [Game.fmt(h), Perks._num(h / maxf(r.rate(), 1e-9) / 3600.0)])
	var two := int(perks.levels.second) > 0; body.add_child(Kit.text(w.pick_two if two else w.pick, 13, Pal.MUTED))
	for i in 3:
		var p: Dictionary = game.content.plans[i]; var act := func() -> void:
			if two and perks.second in [0, i + 1]: perks.second = 0 if perks.second == i + 1 else i + 1; open("rebuild")
			else: wants.emit("rebuild", i + 1)
		body.add_child(_choice(p.title, p.effect, p.builder, act, two and perks.second == i + 1))
	for f in live: f.call()


func _fact(rows: Control, name_: String, c := Pal.CREAM) -> Label:
	var h := Kit.row(10); var a := Kit.text(name_, 13, Pal.MUTED); a.custom_minimum_size.x = 96; a.size_flags_vertical = SIZE_SHRINK_BEGIN; h.add_child(a); var b := Kit.wrap("", 14, c); h.add_child(b); rows.add_child(h); return b


## One of three narrow cards side by side.
func _part(title: String, line: String, side: String, act: Callable, on: bool) -> Button:
	var b := _choice("", "", "", act, on); b.custom_minimum_size = Vector2(0, 84); b.size_flags_horizontal = SIZE_EXPAND_FILL; for c in b.get_children(): b.remove_child(c); c.queue_free()
	var v := Kit.col(2); var h := Kit.row(4); h.add_child(Kit.text(title, 14, Pal.CREAM, "bold")); h.add_child(Kit.push()); h.add_child(Kit.Tick.new() if on else Kit.text(side, 12, Pal.FAINT)); v.add_child(h); v.add_child(Kit.wrap(line, 12, Pal.MUTED)); v.mouse_filter = MOUSE_FILTER_IGNORE; h.mouse_filter = MOUSE_FILTER_IGNORE
	var m := Kit.pad(v, 11, 9, 9, 6); m.set_anchors_preset(PRESET_FULL_RECT); m.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(m); return b


func _choice(title: String, line: String, side: String, act: Callable, on := false) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(0, 58); b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	Kit.card(b, on)
	var h := Kit.row(8); var t := Kit.col(1); t.size_flags_horizontal = SIZE_EXPAND_FILL; t.size_flags_vertical = SIZE_SHRINK_CENTER; t.add_child(Kit.text(title, 15, Pal.CREAM, "bold")); t.add_child(Kit.text(line, 13, Pal.MUTED)); h.add_child(t); var s := Kit.text(side, 13, Pal.FAINT); h.add_child(s)
	if on: h.add_child(Kit.Tick.new())
	var m := Kit.pad(h, 14, 0, 14, 0); m.set_anchors_preset(PRESET_FULL_RECT); m.mouse_filter = MOUSE_FILTER_IGNORE; h.mouse_filter = MOUSE_FILTER_IGNORE; t.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(m); b.pressed.connect(act); b.set_meta("side", s); return b


# ---- the gang

func _company() -> void:
	if tab == 1 and not visible and game.unread() and game.goal_now().get("id", "") != "part": tab = 0        # somebody has a question: that comes first, and the job has no room for it
	var w := game.week_info(); var h := game.part_hours(); var sum := maxf(1.0, h.walls + h.gate + h.beacon); var m := game.members()
	_head(game.me.company if game.me.company != "" else "Your gang", "This week's job: %s, %s" % [w.tower, w.town]); var p := game.page(); page_id = int(p.get("id", -1))
	var orders: Variant = game.feature("orders"); var names := ["People", "Job"]; var due := 0        # the third tab fills itself: see play/orders.gd
	if orders != null and orders.ready(): due = orders.waiting(); names.append("Favors (%d)" % due if due > 0 else "Favors")
	elif tab == 2: tab = 0
	if not p.is_empty() and game.crew > 0 and (tab == 0 or page_id > game.page_seen): _page(p, body); body.add_child(Kit.rule()); game.page_seen = maxi(game.page_seen, page_id)
	var tabs := Kit.row(6); body.add_child(tabs)
	for i in names.size():
		var b := Kit.button(names[i], "quiet", 15); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.custom_minimum_size.y = 36; b.pressed.connect(func() -> void: tab = i; open("company")); Kit.card(b, tab == i); b.add_theme_color_override("font_color", Pal.EMBER if (i == 2 and due > 0) or (i == 1 and tab != 1 and game.feature("heist").mark("company")) else (Pal.CREAM if tab == i else Pal.MUTED)); tabs.add_child(b)
	if tab == 0: _people(m)
	elif tab == 1: _tower(h, sum)
	for f in live: f.call()


func _people(m: Array) -> void:
	var c := game.feature("crew"); if c != null and c.get("opened"): c.call("people", m, self); return        # see play/crew.gd
	var list := GridContainer.new(); list.columns = 2; list.add_theme_constant_override("h_separation", 14); list.add_theme_constant_override("v_separation", 9); body.add_child(list)
	for i in game.crew + 1:
		m[i].i = i; var r := Kit.row(9); r.size_flags_horizontal = SIZE_EXPAND_FILL; r.add_child(Kit.Face.new(m[i], 46)); var v := Kit.col(-1); v.size_flags_vertical = SIZE_SHRINK_CENTER; v.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_child(Kit.text(m[i].name, 14, Pal.CREAM, "bold")); v.add_child(Kit.text("%s  ·  %d h" % [m[i].trade, int(maxf(40.0 * game.week_done(), game.effort_of(i, game.now())))], 13, Pal.MUTED)); r.add_child(v); list.add_child(r)
	if game.crew < 11: body.add_child(Kit.wrap("%d more %s will join as your hideout grows." % [11 - game.crew, "person" if game.crew == 10 else "people"], 14, Pal.MUTED))
	else: body.add_child(Kit.wrap("This shows the hours each person has worked this week. Hours go towards the job. Cash goes towards your hideout.", 13, Pal.FAINT))


func _tower(h: Dictionary, sum: float) -> void:
	custom_minimum_size.x = 540; var f: Heist = game.feature("heist"); var u: Dictionary = f.ui; var w := game.week_info(); var top := Kit.col(5); body.add_child(top)
	var head := Kit.row(8); head.add_child(Kit.text(w.tower, 19, Pal.CREAM, "serif")); var town := Kit.text(w.town, 14, Pal.MUTED); town.size_flags_vertical = SIZE_SHRINK_CENTER; head.add_child(town); head.add_child(Kit.push()); var when := Kit.text("", 13, Pal.MUTED); when.size_flags_vertical = SIZE_SHRINK_CENTER; head.add_child(when); top.add_child(head)
	var line := Kit.row(10); var stage := Kit.text("", 13, Pal.CREAM.darkened(0.06)); var bar := Kit.Thin.new(4.0, Color("c0a79b")); bar.size_flags_horizontal = SIZE_EXPAND_FILL; line.add_child(stage); line.add_child(bar); line.tooltip_text = u.ready_tip; top.add_child(line)
	live.append(func() -> void: var s: int = f.grade(); stage.text = u.ready % s; bar.put(s / 10.0); when.text = u.when % Game.span(game.week_end - game.now()))
	if f.ready():
		if not f.job(self): return        # choosing somebody for a place: one thing at a time
		body.add_child(Kit.rule())
	var part := Kit.col(5); body.add_child(part); var ask := Kit.row(10); ask.add_child(Kit.text(u.work, 14, Pal.CREAM, "bold")); ask.add_child(Kit.text(u.work_line, 13, Pal.FAINT)); part.add_child(ask)
	var parts := Kit.row(8); part.add_child(parts)
	for q in Game.PARTS: var b := _part(game.content.parts[q].name, u.parts[q], "%d%%" % int(round(100.0 * h[q] / sum)), func() -> void: wants.emit("part", q), game.part == q); b.custom_minimum_size.y = 56; parts.add_child(b)
	if game.part == "auto" and game.rules.twist == "": return
	var foot := Kit.row(8); part.add_child(foot)
	if game.rules.twist != "": foot.add_child(Kit.text(u.this_week % Heist._small(u.parts[game.rules.twist]), 13, Pal.GOOD))
	foot.add_child(Kit.push())
	if game.part != "auto": var auto := Kit.link(u.auto); auto.pressed.connect(func() -> void: wants.emit("part", "auto")); foot.add_child(auto)


# ---- past jobs

## A print of a finished job on worn paper, with the town's name under it.
class Mini extends Control:
	const SIZE_ := Vector2(136, 116); const PIC := Rect2(8, 8, 120, 80)
	var on := false; var town := ""
	func _init(info: Dictionary, entry: Dictionary, chosen: bool) -> void:
		on = chosen; town = info.town; custom_minimum_size = SIZE_; mouse_filter = MOUSE_FILTER_PASS
		var pic := Control.new(); pic.position = PIC.position; pic.size = PIC.size; pic.clip_contents = true; pic.mouse_filter = MOUSE_FILTER_IGNORE; add_child(pic)
		pic.draw.connect(func() -> void: var z := pic.size; pic.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(z.x, 0), z, Vector2(0, z.y)]), PackedColorArray([Color("7a3f3a"), Color("7a3f3a"), Color("f0a55c"), Color("f0a55c")])); pic.draw_rect(Rect2(0, z.y - 10, z.x, 10), Color("6d4027")); pic.draw_rect(Rect2(0, z.y - 10, z.x, 1), Color("a9683d")))
		var t := Tower.new(); pic.add_child(t); t.position = Vector2(PIC.size.x / 2 - 1, PIC.size.y - 8); t.scale = Vector2.ONE * 0.56; t.show_state.call_deferred(info.silhouette, 1.0, entry.stage, true, entry.n)
		var rim := Control.new(); rim.position = PIC.position; rim.size = PIC.size; rim.mouse_filter = MOUSE_FILTER_IGNORE; rim.draw.connect(func() -> void: rim.draw_rect(Rect2(Vector2(0.5, 0.5), rim.size - Vector2.ONE), Color(Kit.PRINT, 0.8), false, 1.0)); add_child(rim)
	func _draw() -> void:
		var s := Kit.Sheet.new(); s.shade = 3; s.seed_ = size.x + town.length(); s.c = Kit.PAPER if on else Kit.PAPER.darkened(0.16); draw_style_box(s, Rect2(Vector2.ZERO, size)); draw_string(Kit.serif(), Vector2(4, 106), town, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 14, Kit.PRINT)
		if on: var b := Kit.flat(Color(0, 0, 0, 0), 3, Pal.EMBER); b.draw_center = false; b.set_border_width_all(2); draw_style_box(b, Rect2(Vector2(-1, -1), size + Vector2(2, 2)))


func _road() -> void:
	custom_minimum_size.x = 540; var n := game.road.size()
	_head("Past jobs", "None yet. The first is on Sunday." if n == 0 else "%d %s done" % [n, "job" if n == 1 else "jobs"])
	if n == 0: return
	if picked < 0 or picked >= n: picked = n - 1
	var s := ScrollContainer.new(); s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.custom_minimum_size = Vector2(0, Mini.SIZE_.y + 14); var h := Kit.row(8); s.add_child(Kit.pad(h, 2, 2, 2, 2)); _thin_bar(s.get_h_scroll_bar())
	for i in n:
		var e: Dictionary = game.road[i]; var m := Mini.new(game.week_info(e.n), e, i == picked); var b := Button.new(); b.flat = true; b.set_anchors_preset(PRESET_FULL_RECT); b.mouse_default_cursor_shape = CURSOR_POINTING_HAND; b.tooltip_text = game.week_info(e.n).tower
		for st in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		var ring := Kit.flat(Color(0, 0, 0, 0), 3, Pal.CREAM); ring.draw_center = false; b.add_theme_stylebox_override("focus", ring); b.pressed.connect(func() -> void: picked = i; open("road")); m.add_child(b); h.add_child(m)
	body.add_child(s); (func() -> void: if is_instance_valid(s): s.scroll_horizontal = maxi(0, int(picked * (Mini.SIZE_.x + 8) - 172))).call_deferred()
	var e: Dictionary = game.road[picked]; var w := game.week_info(e.n); var t := Kit.col(4); t.add_child(Kit.text("%s, %s" % [w.tower, w.town], 17, Pal.CREAM, "serif")); t.add_child(Kit.text("%s, %d of 10  ·  done by you and %s" % [game.content.stages[maxi(0, e.stage - 1)], maxi(1, e.stage), "eleven recruits" if e.solo else "your gang"], 13, Pal.MUTED)); t.add_child(Kit.gap(0, 4)); t.add_child(Kit.wrap(w.homecoming, 14, Pal.CREAM.darkened(0.08), "serif")); 
	if w.clue != "": t.add_child(Kit.wrap(w.clue, 14, Pal.MUTED, "serif"))
	body.add_child(t)
	if int(e.n) % 12 == 11 and int(e.n) < 12: var c := Kit.col(6); _closing(c, false); body.add_child(_scroll(c, 184))
	var p := game.page_of(e.n, 1.0)
	if not p.is_empty(): body.add_child(Kit.rule()); _page(p, body, game.story.ui.book)
	var b := Kit.button("Watch it again"); b.size_flags_horizontal = SIZE_SHRINK_BEGIN; b.pressed.connect(func() -> void: wants.emit("watch", picked)); body.add_child(b)


# ---- moments

func _away(a: Dictionary) -> void:
	var u: Dictionary = game.content.ui; _head(u.away_title, "You were gone %s" % Game.span(a.hours * 3600))
	body.add_child(Kit.text("+" + Kit.cash(a.supplies), 26, Pal.EMBER, "serif")); var m := game.members(); var k := 0
	for i: int in a.shifts:
		if k >= 3: break
		var r := Kit.row(10); r.add_child(Kit.Dot.new(m[i + 1].flame)); r.add_child(Kit.wrap("%s %s." % [m[i + 1].name, m[i + 1].away_line], 14, Pal.CREAM.darkened(0.06))); body.add_child(r); k += 1
	if game.unread() and int(game.page().id) > game.page_shown and not game.settings.solo: game.page_shown = int(game.page().id); body.add_child(Kit.text(game.story.ui.away % game.page().who, 14, Pal.CREAM.darkened(0.06)))
	if a.shifts.size() > 3: body.add_child(Kit.text("%d others helped out too" % (a.shifts.size() - 3), 13, Pal.MUTED))
	var b := Kit.button("Back to work", "go", 14); b.custom_minimum_size.y = 36; b.pressed.connect(shut); body.add_child(b)


## How the mystery ends, after the last job.
func _closing(box: Control, clue := true) -> void:
	box.add_child(Kit.text(game.story.ui.closing, 13, Pal.EMBER))
	for line: String in ([game.content.weeks[11].clue] if clue else []) + game.story.closing: box.add_child(Kit.wrap(line, 15, Pal.CREAM, "serif"))


func _lit(all: Array) -> void:
	var e: Dictionary = all[-1]; var w := game.week_info(e.n); var own := 0; var shared := 0; var tools := 0
	for x: Dictionary in all: own += x.own; shared += x.shared; tools += x.tools
	_head(w.tower, game.content.ui.lit if all.size() == 1 else "%d jobs were done while you were away." % all.size()); 
	if all.any(func(x: Dictionary) -> bool: return int(x.n) == 11): _closing(body)
	elif w.clue != "": body.add_child(Kit.wrap(w.clue, 15, Pal.CREAM, "serif"))
	body.add_child(Kit.rule())
	for r: Array in [["Your work", own], ["From the gang, ready %d of 10" % e.stage if all.size() == 1 else "From the gang", shared]]:
		var h := Kit.row(); h.add_child(Kit.text(r[0], 14, Pal.MUTED)); h.add_child(Kit.push()); h.add_child(Kit.text("+%d gold %s" % [r[1], "bar" if int(r[1]) == 1 else "bars"], 14, Pal.CREAM, "bold")); body.add_child(h)
	if tools > 0: body.add_child(Kit.text("%s. Permanent income bonus +%d%%." % ["Better gear" if tools == 1 else "Better gear, %d times over" % tools, int(round((pow(1.12, tools) - 1) * 100))], 14, Pal.EMBER))
	else: body.add_child(Kit.text("%d gold bars saved. The next better gear costs %d." % [int(game.rules.marks), Rules.TOOL_COST0 + Rules.TOOL_COST_STEP * game.rules.tools], 14, Pal.MUTED))
	var b := Kit.button("On to %s" % str(game.week_info().tower).replace("The ", "the "), "go", 14); b.custom_minimum_size.y = 36; b.pressed.connect(shut); body.add_child(b)


# ---- settings

func _settings() -> void:
	_head("Settings"); var s := game.settings
	_pick("View", ["Window", "Desktop strip"], int(s.strip), func(i: int) -> void: wants.emit("set", ["strip", i == 1]))
	if s.strip: _pick("Size", ["Small", "Medium", "Large"], s.size, func(i: int) -> void: wants.emit("set", ["size", i]))
	else: _pick("Full screen", ["Off", "On"], int(s.full), func(i: int) -> void: wants.emit("set", ["full", i == 1]))
	var rate_ := "fps" if s.strip else "win_fps"; _pick("Frame rate", ["15", "30", "60"], [15, 30, 60].find(s[rate_]), func(i: int) -> void: wants.emit("set", [rate_, [15, 30, 60][i]]))
	_pick("Music", ["Off", "Quiet", "Full"], s.music, func(i: int) -> void: wants.emit("set", ["music", i])); _pick("Sounds", ["Off", "Quiet", "Full"], s.sounds, func(i: int) -> void: wants.emit("set", ["sounds", i])); _pick("Sound in background", ["Off", "On"], int(not s.hush), func(i: int) -> void: wants.emit("set", ["hush", i == 0]))
	_pick("Animation", ["Off", "On"], int(s.motion), func(i: int) -> void: wants.emit("set", ["motion", i == 1]))
	if s.strip: _pick("Always on top", ["Off", "On"], int(s.top), func(i: int) -> void: wants.emit("set", ["top", i == 1]))
	_pick("Gang", ["Recruits", "Named gang"], int(not s.solo), func(i: int) -> void: wants.emit("set", ["solo", i == 0]))
	if DisplayServer.get_screen_count() > 1:
		var b := Kit.link("Move to the other screen"); b.pressed.connect(func() -> void: wants.emit("screen", null)); body.add_child(b)
	body.add_child(Kit.rule()); body.add_child(Kit.text("Playtest tools", 13, Pal.MUTED)); var h := Kit.row(6)
	for t: Array in [["+1 hour", 3600.0], ["+8 hours", 28800.0], ["+1 day", 86400.0]]: var b := Kit.button(t[0]); b.pressed.connect(func() -> void: wants.emit("skip", t[1])); h.add_child(b)
	var l := Kit.button("To Sunday"); l.pressed.connect(func() -> void: wants.emit("sunday", null)); h.add_child(l); body.add_child(h)
	body.add_child(Kit.rule()); var q := Kit.row(); q.add_child(Kit.text("Saved on this PC.", 13, Pal.FAINT)); q.add_child(Kit.push())
	if not s.strip: var c := Kit.button("Change character"); c.pressed.connect(func() -> void: wants.emit("leave", null)); q.add_child(c)
	var x := Kit.button("Quit"); x.pressed.connect(func() -> void: wants.emit("quit", null)); q.add_child(x); body.add_child(q)


func _pick(name_: String, opts: Array, now_: int, act: Callable) -> void:
	var h := Kit.row(4); h.add_child(Kit.text(name_, 14)); h.add_child(Kit.push())
	for i in opts.size():
		var b := Kit.button(opts[i], "soft" if i == now_ else "quiet", 12); b.pressed.connect(func() -> void: act.call(i)); h.add_child(b)
	body.add_child(h)
