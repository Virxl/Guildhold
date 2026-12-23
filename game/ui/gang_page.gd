class_name GangPage extends VBoxContainer
## The gang: a grid of twelve cards, you first. It is built once and then only the words and bars that have changed are.

const COLS := 4
const GAP := 10.0
var crew: Crew
var game: Game
var panels: Panels
var cards: Array[Card] = []
var totals: Array[Label] = []
var mine: Label
var asked := -1                      # who you clicked last, while they are speaking
var said := -1.0                     # and the speech it belongs to


func setup(c: Crew, p: Panels) -> void:
	crew = c; game = c.game; panels = p; var w: Dictionary = Hud.words.gang_panel; var raid: Raid = game.feature("raid"); add_theme_constant_override("separation", 12); size_flags_horizontal = SIZE_EXPAND_FILL
	var h := Kit.row(9); add_child(PageBits.box(h, 16, 7))
	for b in 3: h.add_child(RaidBits.Sign.new(["guns", "tools", "horses"][b], 28, PageBits.GOLD)); var l := Kit.text("", 16, Pal.CREAM, "bold"); l.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(l); totals.append(l); h.add_child(Kit.gap(16))
	h.add_child(Kit.push()); mine = Kit.text(w.you % game.role_name(game.me.role), 15, Pal.CREAM); mine.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(Kit.Mark.new(game.first.maker.classes[game.me.role].emblem, PageBits.GOLD, 20)); h.add_child(mine); h.add_child(Kit.gap(4)); var b := Kit.button(w.change, "soft", 14); b.custom_minimum_size.y = 34; b.pressed.connect(func() -> void: panels.open("class")); h.add_child(b)
	var tall := clampf(floorf((panels.page.y - 62.0 - 12.0 - 50.0 - 12.0 - (18.0 if panels.fixed != Vector2.ZERO else 0.0) - GAP * 2) / 3.0), 112.0, 230.0); var grid := PageBits.Tiles.new(COLS, tall, GAP); add_child(grid); var m := game.members(); var all: Array[Control] = []
	for i in m.size(): m[i].i = i; var x := Card.new(self, m[i], i, tall); x.pressed.connect(_press.bind(i)); cards.append(x); all.append(x)
	grid.put(all); refresh(); panels.live.append(refresh)


func _press(i: int) -> void:
	if i == 0: panels.open("class"); return
	if i > game.crew: return
	asked = i; said = -1.0; panels.wants.emit("ask", i)


func refresh() -> void:
	var raid: Raid = game.feature("raid")
	for b in 3: var s: String = Hud.words.gang_panel.adds % [raid.words.bars[b].name, raid.gang(b)]; if totals[b].text != s: totals[b].text = s
	for c in cards: c.refresh()


## What somebody says when you click them appears on their own card. False if it belongs in its usual place.
func place(s: StationCard.Speech) -> bool:
	if not s.visible: asked = -1
	if asked < 1 or not is_visible_in_tree(): return false
	if said < 0.0: said = s.until
	if s.until != said: asked = -1; return false
	var r := cards[asked].get_global_rect(); s.custom_minimum_size = r.size; s.size = r.size; s.position = Vector2(r.position.x, clampf(r.get_center().y - s.size.y / 2, 8.0, get_viewport_rect().size.y - s.size.y - 8.0)).round(); return true


## One person: their face, what they do, how far along they are and what they add to raids. Those still to come are only a shape.
class Card extends Button:
	var page: GangPage; var m: Dictionary; var i := 0; var here := false; var built := false; var small := false; var level: Label; var adds: Label; var bar: PageBits.Meter; var had := 0; var next := false; var shine := 0.0; var body: Control; var wait_: Label
	func _init(of: GangPage, who: Dictionary, n: int, tall: float) -> void: page = of; m = who; i = n; small = tall < 150.0; clip_contents = true; set_process(false)
	func _build() -> void:
		built = true; if body: remove_child(body); body.queue_free()
		var w: Dictionary = Hud.words.gang_panel; var crew := page.crew; var game := page.game; var classes: Array = game.first.maker.classes; disabled = not here; mouse_default_cursor_shape = CURSOR_POINTING_HAND if here else CURSOR_ARROW; Kit.card(self, i == 0); add_theme_stylebox_override("disabled", Kit.flat(Color("211611"), 4, Color("3d2d25"))); focus_mode = FOCUS_ALL if here else FOCUS_NONE
		var v := Kit.col(0); var top := Kit.row(12); v.add_child(top); var z := 56.0 if small else 100.0; var face := Kit.Face.new(m, z); face.size_flags_vertical = SIZE_SHRINK_BEGIN; top.add_child(face); var t := Kit.col(0 if small else 1); t.size_flags_horizontal = SIZE_EXPAND_FILL; t.size_flags_vertical = SIZE_SHRINK_CENTER; top.add_child(t)
		wait_ = null; level = null
		if not here:
			(face.get_child(0) as Control).modulate = Color("1a100c"); face.self_modulate = Color("5d4c42"); (face.get_child(1) as Control).modulate = Color("5d4c42"); t.add_child(Kit.text(w.later, 15, Pal.FAINT, "bold")); wait_ = Kit.wrap("", 14, Pal.MUTED); t.add_child(wait_)
			bar = PageBits.Meter.new(6.0); v.add_child(PageBits.down()); v.add_child(bar); if not next: v.alignment = BoxContainer.ALIGNMENT_CENTER; v.get_child(1).visible = false
		else:
			var role: Dictionary = classes[int(m.role)]; t.add_child(RaidBits.short(Kit.text(m.name, 16, Pal.CREAM, "bold")))
			if i == 0: t.add_child(Kit.text(w.self, 14, Pal.MUTED))
			elif m.trade != role.name or small: t.add_child(RaidBits.short(Kit.text(m.trade, 14, Pal.MUTED)))
			var h := Kit.row(6); h.add_child(Kit.Mark.new(role.emblem, PageBits.GOLD, 17)); h.add_child(Kit.text(role.name, 14, PageBits.GOLD)); v.add_child(PageBits.down())
			if i == 0:
				if not small: t.add_child(h)
				else: t.add_child(h); t.get_child(1).visible = false
				for s: String in [role.raid, role.daily]: v.add_child(RaidBits.short(Kit.text(s, 14, Pal.CREAM)))
			else:
				if not small: t.add_child(h)
				var foot := Kit.row(6); v.add_child(foot); level = Kit.text("", 14, Pal.CREAM); foot.add_child(level); foot.add_child(Kit.push()); foot.add_child(RaidBits.Sign.new(["guns", "tools", "horses"][int(m.role)], 20, PageBits.GOLD)); adds = Kit.text("", 14, PageBits.GOLD, "bold"); foot.add_child(adds); v.add_child(Kit.gap(0, 3 if small else 6)); bar = PageBits.Meter.new(7.0); bar.motion = game.settings.motion; v.add_child(bar)
				tooltip_text = w.adds_tip % [m.name, Raid.LEVELS_EACH]
		body = Kit.pad(v, 9 if small else 12, 8 if small else 12, 9 if small else 12, 9 if small else 12); body.set_anchors_preset(PRESET_FULL_RECT); add_child(body); PageBits.through(body); had = 0
	func refresh() -> void:
		var game := page.game; var crew := page.crew; var yes := i <= game.crew; var soon := i == game.crew + 1
		if yes != here or soon != next or not built: var came := built and yes and not here; here = yes; next = soon; _build(); if came: _flash()
		if not here:
			var w: Dictionary = Hud.words.gang_panel; bar.visible = next; wait_.visible = next; if not next: return
			var left := Game.ARRIVE[game.crew] - game.upgrades(); var s: String = w.soon if left <= 0 else (w.after_one if left == 1 else w.after % left); if wait_.text != s: wait_.text = s
			var from := Game.ARRIVE[game.crew - 1] if game.crew > 0 else 0; bar.put((game.upgrades() - from) / float(Game.ARRIVE[game.crew] - from), bar.v == 0.0); return
		if level == null: return
		var l := crew.overall(i - 1); if l != had: level.text = Hud.words.gang_panel.level % l; adds.text = "+%d" % (page.game.feature("raid") as Raid).member(i - 1); if had > 0: _flash()
		var fresh := had != l; had = l; bar.put(crew.progress(i - 1), fresh)
	func _flash() -> void: if page.game.settings.motion: shine = 1.0; set_process(true)
	func _process(d: float) -> void: shine = maxf(0.0, shine - d / 0.9); queue_redraw(); if shine <= 0.0: set_process(false)
	func _draw() -> void: if shine > 0.0: draw_style_box(Kit.flat(Color(1.0, 0.75, 0.35, 0.30 * shine), 4, Color(1.0, 0.85, 0.55, shine)), Rect2(Vector2.ZERO, size))
