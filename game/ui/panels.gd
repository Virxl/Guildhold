class_name Panels extends PanelContainer
## The one floating panel. It holds one thing at a time and is always beside the button that opened it.

signal closed
signal wants(what: String, arg: Variant)

const PAGES: Array[String] = ["yard", "raid", "company", "goals", "settings"]
var page := Vector2(952, 500)        # the room inside a page
var fixed := Vector2.ZERO            # in the window: how large the page is. Zero for a floating panel
var pop: Panels                      # in the window: where everything that is not a page opens
var back: Panels                     # and the way from there to the pages
var shop: Shop                       # the grid of upgrades while it is shown

var game: Game
var kind := ""
var body: VBoxContainer
var live: Array[Callable] = []       # small updates while the panel is open
var more := false                    # the settings few people look for
var room := 330.0                    # how tall a list may grow


func setup(g: Game) -> void:
	game = g; visible = false
	add_theme_stylebox_override("panel", Kit.panel())


func open(k: String, arg: Variant = null) -> void:
	if pop and k not in PAGES: pop.open(k, arg); return
	if back and k in PAGES: shut(); wants.emit("page", k); if back.kind == k: back.open(k)
	if back and k in PAGES: return
	var again := visible and kind == k; kind = k; shop = null; live.clear(); var whole := fixed != Vector2.ZERO
	for c in get_children(): remove_child(c); c.queue_free()
	body = Kit.col(12)
	if whole: add_theme_stylebox_override("panel", Backing.new()); add_child(Kit.pad(body, 24, 16, 24, 0)); custom_minimum_size = Vector2.ZERO; clip_contents = true; page = fixed - Vector2(48, 16)
	else: add_child(Kit.pad(body, 24, 18, 24, 22)); add_child(Kit.Trim.new()); custom_minimum_size = Vector2(page.x + 48.0 if k in PAGES else 456.0, 0)
	match k:
		"yard": shop = Shop.new(); body.add_child(shop); shop.setup(game, self)
		"company": _company()
		"settings": _settings()
		"class": (game.feature("crew") as Crew).classes(self)
		"rebuild": _rebuild()
		"away": _away(arg)
		"lit": _lit(arg)
	for f in game.features: f.panel(k, body, self)
	visible = true; _keep_on_screen(body); if whole: custom_minimum_size = fixed; size = fixed        # whatever is in it, a page is as large as its place
	else: reset_size()
	if again: return        # the same page, built anew because something in it has changed: no blinking
	body.modulate.a = 0; body.create_tween().tween_property(body, "modulate:a", 1.0, 0.14)


## On a very short screen the whole panel scrolls, so its last button can always be reached.
func _keep_on_screen(of: Control) -> void:
	await get_tree().process_frame; await get_tree().process_frame
	if not is_instance_valid(of) or of != body or not visible: return
	var w := get_window(); var most := w.size.y / w.content_scale_factor - (112.0 if game.settings.strip else 44.0)
	if fixed != Vector2.ZERO: most = page.y
	if of.size.y <= most + 1.0: return
	var pad := of.get_parent(); pad.remove_child(of); pad.add_child(_scroll(of, most)); reset_size()


## touched is false when nobody closed it.
func shut(touched := true) -> void:
	if not visible or fixed != Vector2.ZERO: return
	if touched: game.touch()
	visible = false; kind = ""; live.clear(); closed.emit()


func refresh() -> void:
	if not visible: return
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
	h.add_child(v); body.add_child(h); if fixed != Vector2.ZERO: return
	var x := Kit.Icon.new("close", "Close"); x.size_flags_vertical = SIZE_SHRINK_BEGIN; x.pressed.connect(shut); h.add_child(x)


func _scroll(inner: Control, tall: float) -> ScrollContainer:
	var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.custom_minimum_size = Vector2(0, tall); inner.size_flags_horizontal = SIZE_EXPAND_FILL; s.add_child(Kit.pad(inner, 0, 0, 10, 0)); (s.get_child(0) as Control).size_flags_horizontal = SIZE_EXPAND_FILL
	_thin_bar(s.get_v_scroll_bar())
	return s


func _thin_bar(bar: ScrollBar) -> void:
	bar.add_theme_stylebox_override("scroll", StyleBoxEmpty.new()); var wide := bar is HScrollBar
	for n in ["grabber", "grabber_highlight", "grabber_pressed"]: bar.add_theme_stylebox_override(n, Kit.flat(Color("56453c"), 3, Color.TRANSPARENT, 0 if wide else 3, 2 if wide else 0))


# ---- moving the hideout

func _gain() -> int:
	var r := game.rules; return int(round(((1.0 + 0.05 * r.insight_total()) / (1.0 + 0.05 * r.insight) - 1.0) * 100.0))


## As many levels as you can afford, stopping at the next doubling.
static func buy_count(r: Rules, k: int) -> int:
	if r.lv[k] == 0: return 1
	var n := r.to_next_doubling(k)
	while n > 1 and not r.can_afford(k, n): n -= 1
	return n


## What you gain, what you keep and what you lose. Then the plans side by side: one click, and the hideout has moved.
func _rebuild() -> void:
	var r := game.rules; var perks: Perks = game.feature("perks"); var w: Dictionary = perks.data.words; var mine: Dictionary = Hud.words.move; custom_minimum_size.x = 792; _head(mine.title)
	var top := Kit.row(14); top.alignment = BoxContainer.ALIGNMENT_CENTER; var gain := Kit.text("", 42, Pal.EMBER, "serif"); var exp_ := Kit.text("+%d" % int(perks.data.experience), 42, Pal.CREAM, "serif")
	for q: Array in [[gain, mine.income], [exp_, mine.exp]]:
		if q[0] == exp_: top.add_child(Kit.gap(22))
		var t := Kit.text(q[1], 16, Pal.CREAM.darkened(0.06)); t.size_flags_vertical = SIZE_SHRINK_CENTER; top.add_child(q[0]); top.add_child(t)
	body.add_child(PageBits.box(top, 16, 8)); live.append(func() -> void: gain.text = _percent(_gain()))
	var facts := Kit.row(24); body.add_child(facts); _fact(facts, w.keep).text = w.keep_perks if perks.spent() > 0 else w.keep_all; _fact(facts, w.lose).text = w.lose_some if r.keep_share > 0.0 or r.start_built > 0 else w.lose_all; perks.say_way_back(_fact(facts, w.time))
	var two := int(perks.levels.second) > 0; body.add_child(Kit.rule()); body.add_child(Kit.text(w.pick_two if two else w.pick, 16, Pal.CREAM, "bold")); var grid := PageBits.Tiles.new(3, 206.0, 12.0); body.add_child(grid); var all: Array[Control] = []
	for i in 3:
		var p: Dictionary = game.content.plans[i]; var on := two and perks.second == i + 1; var b := Button.new(); b.mouse_default_cursor_shape = CURSOR_POINTING_HAND; Kit.card(b, on); all.append(b); var v := Kit.col(0); v.add_child(PageBits.Medal.new(["small", "best", "tag"][i], 58.0)); v.add_child(Kit.gap(0, 7))
		v.add_child(PageBits.centred(Kit.wrap(p.title, 16, Pal.CREAM, "bold"))); v.add_child(Kit.gap(0, 2)); v.add_child(PageBits.centred(Kit.wrap(p.effect, 14, Pal.MUTED))); v.add_child(PageBits.down()); v.add_child(PageBits.mark(mine.picked, true) if on else PageBits.mark(mine.choose_two if two else mine.choose, false, not two)); PageBits.fill(b, v, 14, 12)
		b.pressed.connect(func() -> void:
			if two and perks.second in [0, i + 1]: perks.second = 0 if perks.second == i + 1 else i + 1; open("rebuild")
			else: wants.emit("rebuild", i + 1))
	grid.put(all)
	for f in live: f.call()


## "+1,368%", and from a hundred times as much on "×24.0 K".
static func _percent(x: int) -> String: return "+%s%%" % Goals.count(x) if x < 10000 else "×" + Game.fmt(x / 100.0 + 1.0)


func _fact(row: Control, name_: String) -> Label:
	var v := Kit.col(1); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.size_flags_stretch_ratio = 1.0; v.custom_minimum_size.x = 200; v.add_child(Kit.text(name_, 14, PageBits.GOLD, "bold")); var b := Kit.wrap("", 15, Pal.CREAM); v.add_child(b); row.add_child(v); return b


# ---- the gang

func _company() -> void:
	_head("Your gang", Hud.words.gang_panel.sub); (game.feature("crew") as Crew).people(game.members(), self)


# ---- moments

## The gang at the hideout, and what it has made while you were gone.
func _away(a: Dictionary) -> void:
	var w: Dictionary = Hud.words.away; custom_minimum_size.x = 560; body.add_theme_constant_override("separation", 0); var frame := PanelContainer.new(); frame.add_theme_stylebox_override("panel", Kit.flat(Color("1d1410"), 2, Color("6f5643"), 1, 1)); frame.add_child(PageBits.Homecoming.new(game, Vector2(510, 148))); body.add_child(frame); body.add_child(Kit.gap(0, 14))
	body.add_child(PageBits.centred(Kit.text(game.content.ui.away_title, 34, Pal.CREAM, "serif"))); body.add_child(PageBits.centred(Kit.text(w.sub % Perks.about(a.hours * 3600.0), 15, Pal.MUTED))); body.add_child(Kit.gap(0, 14)); body.add_child(PageBits.centred(Kit.text(w.made, 15, Pal.CREAM)))
	var h := Kit.row(14); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(Kit.Bundle.new(1.15)); var sum := Kit.text("+" + Kit.cash(a.supplies), 48, Pal.EMBER, "serif"); h.add_child(sum); body.add_child(h); body.add_child(Kit.gap(0, 14))
	var b := Kit.button("Continue", "go", 17); b.custom_minimum_size.y = 46; b.pressed.connect(shut); body.add_child(b)
	if not game.settings.motion: return
	sum.custom_minimum_size.x = sum.get_minimum_size().x; sum.text = "+$0"; sum.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; var t := sum.create_tween(); t.tween_interval(0.3); t.tween_method(func(x: float) -> void: sum.text = "+" + Kit.cash(x), 0.0, float(a.supplies), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); t.tween_callback(func() -> void: wants.emit("sound", "coin"))


## How the mystery ends, after the last job.
func _closing(box: Control, clue := true) -> void:
	box.add_child(Kit.text(game.story.ui.closing, 13, Pal.EMBER))
	for line: String in ([game.content.weeks[11].clue] if clue else []) + game.story.closing: box.add_child(Kit.wrap(line, 15, Pal.CREAM, "serif"))


## How the raid went.
func _lit(e: Dictionary) -> void:
	body.add_child(RaidCard.new(e, self)); var b := Kit.button((game.feature("raid") as Raid).words.card.go, "go", 17); b.custom_minimum_size.y = 46; b.pressed.connect(shut); body.add_child(b)


# ---- settings

func _settings() -> void:
	var w: Dictionary = Hud.words.settings; _head("Settings"); var s := game.settings; var all := Kit.col(14); all.custom_minimum_size.x = 780; all.size_flags_horizontal = SIZE_SHRINK_BEGIN; var top := Kit.row(14); all.add_child(top); var a := _side(top); var b := _side(top)
	var snd := _group(a, w.sound); _pick(snd, "Music", ["Off", "Quiet", "Full"], s.music, "music", [0, 1, 2]); _pick(snd, "Sounds", ["Off", "Quiet", "Full"], s.sounds, "sounds", [0, 1, 2])
	var see := _group(b, w.display); _pick(see, "View", ["Window", "Desktop strip"], int(s.strip), "strip", [false, true]); if not s.strip: _pick(see, "Full screen", ["Off", "On"], int(s.full), "full", [false, true])
	_pick(see, "Animation", ["Off", "On"], int(s.motion), "motion", [false, true]); var me_ := _group(a, w.game); var h := Kit.row(10); me_.add_child(h)
	if not s.strip: h.add_child(_do_it("Change character", "leave", null))
	h.add_child(_do_it("Quit", "quit", null)); if more: _more(all)
	var m := Kit.link(w.less if more else w.more); m.pressed.connect(func() -> void: more = not more; open("settings")); all.add_child(m)
	if more and fixed == Vector2.ZERO: body.add_child(_scroll(all, minf(all.get_combined_minimum_size().y, page.y - 60.0)))
	else: body.add_child(all)


func _side(row: Control) -> VBoxContainer: var v := Kit.col(14); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.custom_minimum_size.x = 380; row.add_child(v); return v
func _do_it(word: String, what: String, arg: Variant) -> Button: var b := Kit.button(word, "soft", 14); b.custom_minimum_size.y = 38; b.pressed.connect(func() -> void: wants.emit(what, arg)); return b
func _group(col: Control, name_: String) -> VBoxContainer: var v := Kit.col(10); v.add_child(Kit.text(name_, 19, Pal.CREAM, "serif")); col.add_child(PageBits.box(v, 18, 14)); return v


func _more(all: Control) -> void:
	var w: Dictionary = Hud.words.settings; var s := game.settings; var row := Kit.row(14); all.add_child(row); var v := _group(_side(row), w.advanced); var t := _group(_side(row), w.tools)
	if s.strip: _pick(v, "Size", ["Small", "Medium", "Large"], s.size, "size", [0, 1, 2]); _pick(v, "Always on top", ["Off", "On"], int(s.top), "top", [false, true])
	var rate_ := "fps" if s.strip else "win_fps"; _pick(v, "Frame rate", ["15", "30", "60"], [15, 30, 60].find(s[rate_]), rate_, [15, 30, 60]); _pick(v, "Sound in background", ["Off", "On"], int(not s.hush), "hush", [true, false])
	if DisplayServer.get_screen_count() > 1: var b := _do_it("Move to the other screen", "screen", null); b.size_flags_horizontal = SIZE_SHRINK_BEGIN; v.add_child(b)
	var grid := GridContainer.new(); grid.columns = 2; t.add_child(grid)
	for q: Array in [["+1 hour", "skip", 3600.0], ["+8 hours", "skip", 28800.0], ["+1 day", "skip", 86400.0], ["Ready for raid", "ready", null]]: var b := _do_it(q[0], q[1], q[2]); b.size_flags_horizontal = SIZE_EXPAND_FILL; grid.add_child(b)


## One setting: its name, and what it can be.
func _pick(box: Control, name_: String, opts: Array, now_: int, key: String, values: Array) -> void:
	var h := Kit.row(4); var l := Kit.text(name_, 15); l.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(l); h.add_child(Kit.push()); h.add_child(PageBits.Choice.new(opts, now_, func(i: int) -> void: wants.emit("set", [key, values[i]]))); box.add_child(h)


## Behind a page: dark boards from edge to edge, with a thin light line on top.
class Backing extends StyleBox:
	func _draw(ci: RID, r: Rect2) -> void:
		RenderingServer.canvas_item_add_rect(ci, r, Color("1c130f")); RenderingServer.canvas_item_add_rect(ci, Rect2(r.position, Vector2(r.size.x, 2)), Color("6f5643")); RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([r.position + Vector2(0, 2), r.position + Vector2(r.size.x, 2), r.position + Vector2(r.size.x, 60), r.position + Vector2(0, 60)]), PackedColorArray([Color(0.30, 0.19, 0.12, 0.35), Color(0.30, 0.19, 0.12, 0.35), Color(0.30, 0.19, 0.12, 0.0), Color(0.30, 0.19, 0.12, 0.0)]))
