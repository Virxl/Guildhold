class_name Panels extends PanelContainer
## The one floating panel. It holds one thing at a time and is always beside the button that opened it.

signal closed
signal wants(what: String, arg: Variant)

var game: Game
var kind := ""
var body: VBoxContainer
var live: Array[Callable] = []       # small updates while the panel is open
var shown_best := -1
var more := false                    # the settings few people look for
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
		"settings": _settings()
		"class": (game.feature("crew") as Crew).classes(self)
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


## touched is false when nobody closed it.
func shut(touched := true) -> void:
	if not visible: return
	if touched: game.touch()
	visible = false; kind = ""; live.clear(); closed.emit()


func refresh() -> void:
	if not visible: return
	if kind == "yard" and (shown_best != game.rules.best or can_rebuild_shown != game.rules.can_renew()): open("yard"); return
	for f in live: f.call()


## A question for you: who is speaking, what they say, and either two answers to choose from or how it went.
func _page(p: Dictionary, box: Control, title := "") -> void:
	var m := game.members(); var flame := Pal.EMBER; var who: String = p.who
	for i in 11: if game.content.company[i].name == p.who: flame = m[i + 1].flame; who = "%s, %s" % [p.who, str(game.content.company[i].trade).to_lower()]
	var v := Kit.col(7); var h := Kit.row(8); h.add_child(Kit.Dot.new(flame)); h.add_child(Kit.text(title if title != "" else who, 14, Pal.MUTED)); v.add_child(h)
	v.add_child(Kit.wrap(p.says, 15, Pal.CREAM if p.reply == "" else Pal.MUTED, "serif"))
	if p.reply != "": v.add_child(Kit.wrap(p.reply, 15, Pal.CREAM, "serif"))
	if p.options.size() == 2:
		var r := Kit.row(8)
		for i in 2:
			var c: String = ["a", "b"][i]; var b := Kit.button(p.options[i], "soft", 14); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.pressed.connect(func() -> void: wants.emit("pattern", [int(p.n) % 12, c])); r.add_child(b)
			if p.pick == c: var s := Kit.flat(Color("5c4536"), 4, Color("d3b277"), 14, 6); s.set_border_width_all(2); b.add_theme_stylebox_override("normal", s); b.text = "✓  " + b.text        # chosen, and still yours to change
			elif p.pick != "": Kit.paint(b, "quiet")
		v.add_child(r)
	box.add_child(v)


func _head(title: String, sub := "") -> void:
	var h := Kit.row(8); var v := Kit.col(0); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_child(Kit.text(title, 28, Pal.CREAM, "serif"))
	if sub != "": v.add_child(Kit.wrap(sub, 14, Pal.MUTED))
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
	var r := game.rules; shown_best = r.best; can_rebuild_shown = r.can_renew(); custom_minimum_size.x = 500
	_head("Your hideout"); var sub := Kit.text("", 16, Pal.EMBER, "bold"); (body.get_child(0).get_child(0) as VBoxContainer).add_child(sub); live.append(func() -> void: sub.text = "+%s a second" % Kit.cash(r.rate()))
	if can_rebuild_shown:
		var w: Dictionary = Hud.words.move; var b := Kit.row(12); var t := Kit.col(0); t.size_flags_horizontal = SIZE_EXPAND_FILL; t.add_child(Kit.text(w.ready, 15, Pal.CREAM, "bold")); var gain := Kit.text("", 14, Pal.EMBER); t.add_child(gain); b.add_child(t)
		var go := Kit.button(w.look, "soft", 14); go.size_flags_vertical = SIZE_SHRINK_CENTER; go.pressed.connect(func() -> void: open("rebuild")); b.add_child(go)
		live.append(func() -> void: gain.text = w.gain % _gain()); var box := PanelContainer.new(); box.add_theme_stylebox_override("panel", Kit.flat(Color("33241a"), 4, Color("7a5c38"), 14, 10)); box.add_child(b); body.add_child(box)
	var list := Kit.col(0); var top := mini(r.best + 1, 19) if r.renewals > 0 or r.best > 0 or game.settings.strip else 0
	for k in range(top, -1, -1): list.add_child(_station(k, k == top))
	for f in live: f.call()
	var most := room - (74.0 if can_rebuild_shown else 0.0); var tall := list.get_combined_minimum_size().y; var row := tall / (top + 1.0); body.add_child(_scroll(list, tall if tall <= most else (floorf(most / row - 0.5) + 0.5) * row))        # half a row at the end says that there is more


func _gain() -> int:
	var r := game.rules; return int(round(((1.0 + 0.05 * r.insight_total()) / (1.0 + 0.05 * r.insight) - 1.0) * 100.0))


## One business: its name, what it earns, how far it is from doubling, and one button.
func _station(k: int, first: bool) -> Control:
	var r := game.rules; var v := Kit.col(0)
	if not first: v.add_child(Kit.rule())
	var h := Kit.row(16); var t := Kit.col(2); t.size_flags_horizontal = SIZE_EXPAND_FILL; t.size_flags_vertical = SIZE_SHRINK_CENTER; var a := Kit.row(8); t.add_child(a); a.add_child(Kit.text(game.content.stations[k].name, 16, Pal.CREAM if r.lv[k] > 0 else Pal.MUTED, "bold")); a.add_child(Kit.push()); var makes := Kit.text("", 14, Pal.CREAM); a.add_child(makes)
	var c := Kit.row(8); var line := Kit.text("", 14, Pal.MUTED); c.add_child(line); c.add_child(Kit.push()); var next := Kit.text("", 14, Pal.MUTED); c.add_child(next); t.add_child(c); var thin := Kit.Thin.new(5.0, Color("c0a79b")); t.add_child(Kit.gap(0, 1)); t.add_child(thin); h.add_child(t)
	var b := Kit.Buy.new(); b.custom_minimum_size = Vector2(176, 44); b.pressed.connect(func() -> void: wants.emit("buy", k)); h.add_child(b); v.add_child(Kit.pad(h, 0, 11, 0, 11)); var f: Improve = game.feature("improve")
	live.append(func() -> void:
		var lv := r.lv[k]; var n := buy_count(r, k); var ok := r.can_afford(k, n); thin.visible = lv > 0; thin.put(fmod(lv, Rules.DOUBLE_EVERY) / Rules.DOUBLE_EVERY)
		makes.text = "" if lv == 0 else "+%s a second" % Kit.cash(r.station_rate(k)); line.text = Hud.words.level % lv if lv > 0 else game.content.stations[k].line; next.text = "" if lv == 0 else Hud.words.doubles % (lv + r.to_next_doubling(k))
		b.put("Open" if lv == 0 else "To level %d" % (lv + n), Kit.cost(r.price_n(k, n)), ("go" if int(r.best_buy().k) == k else "soft") if ok else "wait"); v.tooltip_text = game.content.stations[k].line + ("" if lv == 0 or f.names(k) == "" else "\n" + f.details(k)))
	return v


## As many levels as you can afford, stopping at the next doubling.
static func buy_count(r: Rules, k: int) -> int:
	if r.lv[k] == 0: return 1
	var n := r.to_next_doubling(k)
	while n > 1 and not r.can_afford(k, n): n -= 1
	return n


## What you gain, what you keep and what you lose. Then the plans: one click, and the hideout has moved.
func _rebuild() -> void:
	var r := game.rules; var perks: Perks = game.feature("perks"); var w: Dictionary = perks.data.words; custom_minimum_size.x = 500; _head(Hud.words.move.title)
	var rows := Kit.col(8); body.add_child(rows); var gain := _fact(rows, w.gain, Pal.EMBER); _fact(rows, w.keep).text = w.keep_perks if perks.spent() > 0 else w.keep_all; _fact(rows, w.lose).text = w.lose_some if r.keep_share > 0.0 or r.start_built > 0 else w.lose_all
	perks.say_way_back(_fact(rows, w.time)); live.append(func() -> void: gain.text = Hud.words.move.gain_all % [_gain(), int(perks.data.experience)])
	var two := int(perks.levels.second) > 0; body.add_child(Kit.rule()); body.add_child(Kit.text(w.pick_two if two else w.pick, 15, Pal.CREAM, "bold"))
	for i in 3:
		var p: Dictionary = game.content.plans[i]; var act := func() -> void:
			if two and perks.second in [0, i + 1]: perks.second = 0 if perks.second == i + 1 else i + 1; open("rebuild")
			else: wants.emit("rebuild", i + 1)
		body.add_child(_choice(p.title, p.effect, act, two and perks.second == i + 1))
	for f in live: f.call()


func _fact(rows: Control, name_: String, c := Pal.CREAM) -> Label:
	var h := Kit.row(10); var a := Kit.text(name_, 15, Pal.MUTED); a.custom_minimum_size.x = 104; a.size_flags_vertical = SIZE_SHRINK_BEGIN; h.add_child(a); var b := Kit.wrap("", 15, c); h.add_child(b); rows.add_child(h); return b


func _choice(title: String, line: String, act: Callable, on := false) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(0, 62); b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	Kit.card(b, on)
	var h := Kit.row(8); var t := Kit.col(1); t.size_flags_horizontal = SIZE_EXPAND_FILL; t.size_flags_vertical = SIZE_SHRINK_CENTER; t.add_child(Kit.text(title, 16, Pal.CREAM, "bold")); t.add_child(Kit.text(line, 14, Pal.MUTED)); h.add_child(t)
	if on: h.add_child(Kit.Tick.new())
	var m := Kit.pad(h, 14, 0, 14, 0); m.set_anchors_preset(PRESET_FULL_RECT); m.mouse_filter = MOUSE_FILTER_IGNORE; h.mouse_filter = MOUSE_FILTER_IGNORE; t.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(m); b.pressed.connect(act); return b


# ---- the gang

func _company() -> void:
	custom_minimum_size.x = 600; _head("Your gang", Hud.words.gang_panel.sub); (game.feature("crew") as Crew).people(game.members(), self)
	for f in live: f.call()


# ---- moments

func _away(a: Dictionary) -> void:
	var u: Dictionary = game.content.ui; _head(u.away_title, "The last %s" % Game.span(a.hours * 3600))
	body.add_child(Kit.text("+" + Kit.cash(a.supplies), 26, Pal.EMBER, "serif"))
	var b := Kit.button("Continue", "go", 14); b.custom_minimum_size.y = 36; b.pressed.connect(shut); body.add_child(b)


## How the mystery ends, after the last job.
func _closing(box: Control, clue := true) -> void:
	box.add_child(Kit.text(game.story.ui.closing, 13, Pal.EMBER))
	for line: String in ([game.content.weeks[11].clue] if clue else []) + game.story.closing: box.add_child(Kit.wrap(line, 15, Pal.CREAM, "serif"))


## How the raid went.
func _lit(e: Dictionary) -> void:
	body.add_child(RaidCard.new(e, self)); var b := Kit.button((game.feature("raid") as Raid).words.card.go, "go", 17); b.custom_minimum_size.y = 46; b.pressed.connect(shut); body.add_child(b)


# ---- settings

func _settings() -> void:
	_head("Settings"); var s := game.settings
	if not s.strip: _pick("Full screen", ["Off", "On"], int(s.full), func(i: int) -> void: wants.emit("set", ["full", i == 1]))
	_pick("Music", ["Off", "Quiet", "Full"], s.music, func(i: int) -> void: wants.emit("set", ["music", i])); _pick("Sounds", ["Off", "Quiet", "Full"], s.sounds, func(i: int) -> void: wants.emit("set", ["sounds", i]))
	_pick("Animation", ["Off", "On"], int(s.motion), func(i: int) -> void: wants.emit("set", ["motion", i == 1])); _pick("View", ["Window", "Desktop strip"], int(s.strip), func(i: int) -> void: wants.emit("set", ["strip", i == 1]))
	if more: _more()
	var m := Kit.link(Hud.words.settings.less if more else Hud.words.settings.more); m.pressed.connect(func() -> void: more = not more; open("settings")); body.add_child(m)
	body.add_child(Kit.rule()); var q := Kit.row()
	if not s.strip: var c := Kit.button("Change character", "soft", 14); c.pressed.connect(func() -> void: wants.emit("leave", null)); q.add_child(c)
	q.add_child(Kit.push()); var x := Kit.button("Quit", "soft", 14); x.pressed.connect(func() -> void: wants.emit("quit", null)); q.add_child(x); body.add_child(q)


func _more() -> void:
	var s := game.settings; body.add_child(Kit.rule())
	if s.strip: _pick("Size", ["Small", "Medium", "Large"], s.size, func(i: int) -> void: wants.emit("set", ["size", i])); _pick("Always on top", ["Off", "On"], int(s.top), func(i: int) -> void: wants.emit("set", ["top", i == 1]))
	var rate_ := "fps" if s.strip else "win_fps"; _pick("Frame rate", ["15", "30", "60"], [15, 30, 60].find(s[rate_]), func(i: int) -> void: wants.emit("set", [rate_, [15, 30, 60][i]])); _pick("Sound in background", ["Off", "On"], int(not s.hush), func(i: int) -> void: wants.emit("set", ["hush", i == 0]))
	if DisplayServer.get_screen_count() > 1:
		var b := Kit.link("Move to the other screen"); b.pressed.connect(func() -> void: wants.emit("screen", null)); body.add_child(b)
	body.add_child(Kit.text("Playtest tools", 14, Pal.MUTED)); var h := Kit.row(6)
	for t: Array in [["+1 hour", 3600.0], ["+8 hours", 28800.0], ["+1 day", 86400.0]]: var b := Kit.button(t[0], "soft", 14); b.pressed.connect(func() -> void: wants.emit("skip", t[1])); h.add_child(b)
	var l := Kit.button("Ready for raid", "soft", 14); l.pressed.connect(func() -> void: wants.emit("ready", null)); h.add_child(l); body.add_child(h)


func _pick(name_: String, opts: Array, now_: int, act: Callable) -> void:
	var h := Kit.row(4); h.add_child(Kit.text(name_, 15)); h.add_child(Kit.push())
	for i in opts.size():
		var b := Kit.button(opts[i], "soft" if i == now_ else "quiet", 14); b.pressed.connect(func() -> void: act.call(i)); h.add_child(b)
	body.add_child(h)
