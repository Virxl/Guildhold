class_name Start extends Control
## Everything before the guild town: choosing a character, making a new one, and a few lines about why you came.

signal darkness                                   # the moment in the opening when the storm closes in
signal chosen(what: String, who: Dictionary)      # "play", "new", "keep", "deleted" or "quit"; who.slot says which character

var game: Game
var words: Dictionary
var who := {}
var page := ""
var stage := Control.new()          # 1280 by 720, kept in the middle
var veil := ColorRect.new()
var cast: Array = []                # the characters there are, null where there is room
var slot := 0                       # the one being made
var keep := false                   # an older town without a face: make the character, keep the town
var looks: Array[Dictionary] = []   # the six people to choose from
var picked := 0
var people: Array[Little] = []
var littles: Array[Role] = []        # the three classes
var view_: Person.Portrait
const GOLD := Color("e3b65a")
var name_edit: LineEdit
var go: Button
var line_n := 0
var told: Label
var busy := false
var telling: Tween
var no_: Button                      # the way out of the question whether to delete
var back_: Button; var again_: Button


func setup(g: Game, all: Array) -> void:
	game = g; cast = all; words = g.first; set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_STOP
	veil.set_anchors_preset(PRESET_FULL_RECT); veil.mouse_filter = MOUSE_FILTER_IGNORE; veil.color = Color(0.025, 0.045, 0.11, 0.0); add_child(veil); stage.size = Vector2(1280, 720); stage.mouse_filter = MOUSE_FILTER_PASS; add_child(stage); resized.connect(_fit)


func _fit() -> void: stage.position = ((size - stage.size) / 2).round(); stage.queue_redraw()


func open(p: String) -> void:
	page = p; busy = true
	if stage.get_child_count() > 0: var t := create_tween(); t.tween_property(stage, "modulate:a", 0.0, 0.22); await t.finished
	for c in stage.get_children(): stage.remove_child(c); c.queue_free()
	_fit(); busy = false
	match p:
		"title": _title()
		"maker": _maker()
		"opening": _opening()
	create_tween().tween_property(veil, "color:a", {title = 0.30, maker = 0.50, opening = 0.62}[p], 0.5); create_tween().tween_property(stage, "modulate:a", 1.0, 0.35)


func _at(c: Control, x: float, y: float, w := 0.0, h := 0.0) -> Control:
	stage.add_child(c); c.position = Vector2(x, y); if w > 0: c.custom_minimum_size = Vector2(w, h); c.size = Vector2(w, h)
	return c


# ---- your characters

const CARD := Vector2(300, 420)


func _title() -> void:
	var back := Shade.new(); back.mouse_filter = MOUSE_FILTER_IGNORE; _at(back, -700, -20, 2680, 210)
	var t := Kit.text("Guildhold", 76, Color("fff3d6"), "serif"); var wide := Kit.serif().get_string_size(t.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 76).x; var x := (1280.0 - wide) / 2; t.add_theme_color_override("font_shadow_color", Color(0.02, 0.04, 0.12, 0.75)); t.add_theme_constant_override("shadow_outline_size", 3); t.add_theme_constant_override("shadow_offset_y", 3); t.add_theme_constant_override("shadow_offset_x", 0); _at(t, x, 14)
	_at(Rule.new(), 440, 114, 400, 16)
	var here := range(cast.size()).filter(func(i: int) -> bool: return cast[i] != null); here.sort_custom(func(a: int, b: int) -> bool: return cast[a].last_seen > cast[b].last_seen)        # played last comes first
	var sub := Kit.text("%s  ·  %s" % [words.title.choose, words.title.count % [here.size(), cast.size()]] if not here.is_empty() else words.title.none, 19, Pal.CREAM); if _broken(): sub.text = words.title.broken; sub.add_theme_color_override("font_color", Pal.EMBER)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _at(sub, 240, 140, 800, 28)
	var n := here.size() + int(here.size() < cast.size()); var left := (1280.0 - n * CARD.x - (n - 1) * 24.0) / 2; var first_: Button
	if here.size() < cast.size(): first_ = _new_card(left); left += CARD.x + 24
	for k in here.size(): var b := _card(here[k], left); left += CARD.x + 24; if k == 0: first_ = b
	var q := Kit.button(words.title.quit, "soft", 15); q.pressed.connect(func() -> void: chosen.emit("quit", {})); _at(q, 590, 632, 100, 38); var ver := Kit.text((Hud.words.update.done if Updater.just_done() else Hud.words.update.here) % Updater.now_(), 14, Pal.GOOD if Updater.just_done() else Pal.MUTED); ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _at(ver, 440, 682, 400, 22); first_.grab_focus.call_deferred()


## A panel that can be clicked anywhere; the button on it does the same.
func _frame(x: float, act: Callable) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", board(false)); p.mouse_default_cursor_shape = CURSOR_POINTING_HAND; _at(p, x, 186, CARD.x, CARD.y); p.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: act.call())
	for over in [true, false]: (p.mouse_entered if over else p.mouse_exited).connect(func() -> void: p.add_theme_stylebox_override("panel", board(over)))
	return p


## Deep navy in a thin gold edge.
static func board(over := false, a := 0.95) -> StyleBoxFlat:
	var s := Kit.flat(Color(Color("222c50") if over else Color("182040"), a), 10, GOLD if over else Color("a5854a")); s.set_border_width_all(2 if over else 1); s.shadow_color = Color(0.0, 0.01, 0.05, 0.45); s.shadow_size = 16; s.shadow_offset = Vector2(0, 5); return s


## The sky behind the title, a little darker, so that the letters stand out.
class Shade extends Control:
	func _draw() -> void: var c := Color(0.03, 0.06, 0.16, 0.62); draw_rect(Rect2(0, -900, size.x, 900), c); var o := Color(c, 0.0); draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([c, c, o, o]))


## A thin gold line with a diamond in the middle.
class Rule extends Control:
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var m := size / 2; var o := Color(GOLD, 0.0)
		for d: float in [-1.0, 1.0]: draw_polyline_colors(PackedVector2Array([m + Vector2(14 * d, 0), m + Vector2(m.x * d, 0)]), PackedColorArray([GOLD, o]), 1.6, true)
		draw_colored_polygon(PackedVector2Array([m + Vector2(-6, 0), m + Vector2(0, -6), m + Vector2(6, 0), m + Vector2(0, 6)]), GOLD)


## The valley behind somebody: sky, mountains, a far castle and grass to stand on. low is how much of it is grass.
class Vale extends Control:
	var low := 0.16; var plain := false
	func _init(low_ := 0.16, plain_ := false) -> void: low = low_; plain = plain_; mouse_filter = MOUSE_FILTER_IGNORE; clip_contents = true
	func _p(a: Array, c: Color) -> void:
		var v := PackedVector2Array(); for i in range(0, a.size(), 2): v.append(Vector2(a[i] * size.x, a[i + 1] * size.y))
		draw_colored_polygon(v, c)
	func _draw() -> void:
		var z := size; var top := Color("5b9bd0"); var sky := Color("cfe6ef"); draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(z.x, 0), z, Vector2(0, z.y)]), PackedColorArray([top, top, sky, sky]))
		if plain: draw_texture_rect(Pal.glow_tex(), Rect2(-z.x * 0.2, z.y * 0.3, z.x * 1.4, z.y * 1.2), false, Color(1, 1, 0.94, 0.5)); return
		var g := 1.0 - low; draw_texture_rect(Pal.glow_tex(), Rect2(z.x * 0.45, z.y * 0.05, z.x * 0.9, z.x * 0.9), false, Color(1.0, 0.95, 0.76, 0.75))
		_p([0, g - 0.16, 0.12, g - 0.34, 0.20, g - 0.26, 0.34, g - 0.46, 0.50, g - 0.22, 0.64, g - 0.36, 0.80, g - 0.20, 0.90, g - 0.28, 1, g - 0.18, 1, 1, 0, 1], Color("93b3cd")); _p([0.34, g - 0.46, 0.28, g - 0.375, 0.32, g - 0.39, 0.35, g - 0.37, 0.40, g - 0.375], Color("eef6fa")); _p([0.12, g - 0.34, 0.085, g - 0.287, 0.12, g - 0.297, 0.155, g - 0.302], Color("eef6fa"))
		var k := Color("7f98b8"); for q: Array in [[0.80, 0.035, 0.20], [0.845, 0.05, 0.27], [0.90, 0.035, 0.21]]: _p([q[0], g - 0.08, q[0], g - q[2], q[0] + q[1], g - q[2], q[0] + q[1], g - 0.08], k); _p([q[0] - 0.008, g - q[2], q[0] + q[1] / 2, g - q[2] - 0.075, q[0] + q[1] + 0.008, g - q[2]], Color("4d74a6"))
		_p([0, g - 0.08, 0.2, g - 0.13, 0.45, g - 0.07, 0.72, g - 0.12, 1, g - 0.09, 1, 1, 0, 1], Color("86b56e")); _p([0, g - 0.02, 0.3, g - 0.05, 0.65, g - 0.015, 1, g - 0.04, 1, 1, 0, 1], Color("6aa256")); _p([0, g + 0.04, 0.5, g + 0.015, 1, g + 0.04, 1, 1, 0, 1], Color("558d49"))


static func edge_(z: Vector2, c := GOLD, w := 1.5) -> Control: var e := Control.new(); e.size = z; e.mouse_filter = MOUSE_FILTER_IGNORE; e.draw.connect(func() -> void: e.draw_rect(Rect2(Vector2.ONE * w / 2, z - Vector2.ONE * w), c, false, w)); return e


func _new_card(x: float) -> Button:
	var act := func() -> void: _new()
	var p := _frame(x, act); var v := Kit.col(12); v.mouse_filter = MOUSE_FILTER_IGNORE; v.alignment = BoxContainer.ALIGNMENT_CENTER; var m := Kit.pad(v, 20, 20, 20, 20); m.mouse_filter = MOUSE_FILTER_IGNORE; p.add_child(m); v.add_child(Kit.push()); v.get_child(0).size_flags_vertical = SIZE_EXPAND_FILL
	var plus := Control.new(); plus.custom_minimum_size = Vector2(0, 96); plus.mouse_filter = MOUSE_FILTER_IGNORE; plus.draw.connect(func() -> void: var c := plus.size / 2; plus.draw_circle(c, 40, Color(GOLD, 0.10), true, -1, true); plus.draw_arc(c, 40, 0, TAU, 64, GOLD, 1.8, true); plus.draw_line(c - Vector2(14, 0), c + Vector2(14, 0), Pal.CREAM, 2.8, true); plus.draw_line(c - Vector2(0, 14), c + Vector2(0, 14), Pal.CREAM, 2.8, true)); v.add_child(plus)
	var t := Kit.text(words.title["new"], 24, Pal.CREAM, "serif"); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t); var fill := Kit.gap(); fill.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(fill)
	var b := Kit.button(words.title.create, "go", 16); b.custom_minimum_size.y = 42; b.pressed.connect(act); v.add_child(b); return b


func _card(i: int, x: float) -> Button:
	var g: Game = cast[i]; var act := func() -> void: _play(i)
	var p := _frame(x, act); var v := Kit.col(2); v.mouse_filter = MOUSE_FILTER_IGNORE; var m := Kit.pad(v, 18, 18, 18, 18); m.mouse_filter = MOUSE_FILTER_IGNORE; p.add_child(m); var fire := Pal.FLAMES[g.me.flame]
	var stand := Control.new(); stand.custom_minimum_size = Vector2(264, 196); stand.clip_contents = true; stand.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(stand)
	var land := Vale.new(); land.size = Vector2(264, 196); stand.add_child(land)
	var pic := Person.Portrait.new(Vector2(264, 196), 4.7, Vector2(128, 182)); pic.size = Vector2(264, 196); stand.add_child(pic); pic.show_person(Person.new().setup("", Pal.CLOAKS[g.me.cloak], fire, 0, g.members()[0].look).armed(), 0.0, false)
	stand.add_child(edge_(Vector2(264, 196), Color("a5854a")))
	v.add_child(Kit.gap(0, 3))
	v.add_child(Kit.text(g.me.name if g.made else words.title.unnamed, 25, Pal.CREAM, "serif")); var was := Kit.row(7); was.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(was)
	if g.made: was.add_child(Kit.Mark.new(words.maker.classes[g.me.role].emblem, GOLD, 19))
	was.add_child(Kit.text(words.maker.classes[g.me.role].name if g.made else words.title.unnamed_help, 16, Pal.CREAM))
	var raid: Raid = g.feature("raid"); var wins := g.road.size(); v.add_child(Kit.gap(0, 1)); v.add_child(Kit.text(Hud.words.title.next % g.week_info(raid.target()).tower, 15, Pal.MUTED))
	if wins > 0: var h_ := Kit.row(6); h_.mouse_filter = MOUSE_FILTER_IGNORE; h_.add_child(Kit.Mark.new("star", GOLD, 17)); h_.add_child(Kit.text(Hud.words.title.raid if wins == 1 else Hud.words.title.raids % wins, 15, Pal.MUTED)); v.add_child(h_)
	var fill := Kit.gap(); fill.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(fill); var h := Kit.row(8); h.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(h)
	var b := Kit.button(words.title.play if g.made else words.title.finish, "go", 16); b.custom_minimum_size.y = 42; b.size_flags_horizontal = SIZE_EXPAND_FILL; b.pressed.connect(act); h.add_child(b); var d := Kit.button(words.title.delete, "quiet", 14); d.pressed.connect(func() -> void: _sure(i)); h.add_child(d); return b


func _play(i: int) -> void:
	if page != "title" or busy: return
	slot = i
	if cast[i].made: page = "gone"; chosen.emit("play", {slot = i})
	else: keep = true; who = {}; open("maker")


## The first free place, but rather one with nothing in it at all than one with a file that could not be read.
func _new() -> void:
	if page != "title" or busy or cast.count(null) == 0: return
	keep = false; who = {}; slot = cast.find(null)
	for i in cast.size(): if cast[i] == null and not FileAccess.file_exists(Game.slot_path(_base(), i)): slot = i; break
	open("maker")


## A place that looks empty, but has a file that cannot be read. Nobody should think that their character was never there.
func _broken() -> bool: return range(cast.size()).any(func(i: int) -> bool: var p := Game.slot_path(_base(), i); return cast[i] == null and (FileAccess.file_exists(p) or FileAccess.file_exists(p + ".bak")))
func _base() -> String: return (get_parent() as Node).get("base")


## Asks before a character is deleted. Nothing else can be pressed meanwhile.
func _sure(i: int) -> void:
	var over := ColorRect.new(); over.color = Color(0.025, 0.045, 0.11, 0.62); over.position = -stage.position; over.size = size; stage.add_child(over)
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Kit.panel()); var v := Kit.col(10); p.add_child(Kit.pad(v, 26, 22, 26, 22)); p.add_child(Kit.Trim.new()); v.add_child(Kit.text(words.title.sure % (cast[i].me.name if cast[i].made else words.title.this), 22, Pal.CREAM, "serif")); v.add_child(Kit.wrap(words.title.lost, 15, Pal.CREAM)); v.add_child(Kit.gap(0, 4)); var h := Kit.row(10); v.add_child(h); h.add_child(Kit.push())
	var no := Kit.button(words.title.no, "soft", 15); no.pressed.connect(func() -> void: p.queue_free(); over.queue_free(); no_ = null); no_ = no; h.add_child(no)
	var yes := Kit.button(words.title.delete, "go", 15); yes.pressed.connect(func() -> void:
		if cast[i].remove(): page = "gone"; chosen.emit("deleted", {})
		else: OS.alert(words.title.stuck, "Guildhold"))
	h.add_child(yes); _at(p, 420, 280, 440, 0); (func() -> void: p.size = Vector2(440, 0)).call_deferred(); no.grab_focus.call_deferred()


# ---- a new character

## Six people to choose from, as different as they can be. Shuffle draws six others. What they wear is up to the class.
func shuffle(first_time := false) -> void:
	var r := RandomNumberGenerator.new(); r.randomize(); looks.clear(); var skins := range(Pal.SKINS.size()); var hairs := range(1, 7); var cloaks := range(12); var hats := range(5); hats.append(r.randi_range(1, 4)); var tints := range(8)
	for a: Array in [skins, hairs, cloaks, hats, tints]: a.shuffle()
	for i in 6: looks.append({skin = skins[i], hair = hairs[i], tint = tints[i], hat = hats[i], beard = r.randi_range(1, 2) if hairs[i] in [1, 2] and r.randf() < 0.75 else 0, cloak = cloaks[i], flame = r.randi_range(0, 11)})
	if first_time: who = {name = words.names.given[r.randi() % words.names.given.size()], company = "", role = 0}; picked = 0


## One of the six, as a small picture.
class Little extends Button:
	const Z := Vector2(98, 112)
	var on := false; var pic: Person.Portrait; var rim := Control.new()
	func _init() -> void:
		custom_minimum_size = Z; mouse_default_cursor_shape = CURSOR_POINTING_HAND; clip_contents = true
		for n in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(n, StyleBoxEmpty.new())
		var land := Vale.new(0.16, true); land.size = Z; add_child(land); pic = Person.Portrait.new(Z, 3.9, Vector2(48, 144)); pic.size = Z; add_child(pic); rim.size = Z; rim.mouse_filter = MOUSE_FILTER_IGNORE; add_child(rim)
		rim.draw.connect(func() -> void: var w := 3.0 if on else 2.0 if is_hovered() or has_focus() else 1.0; rim.draw_rect(Rect2(Vector2.ONE * w / 2, Z - Vector2.ONE * w), Pal.EMBER if on else Pal.CREAM if w > 1.0 else Color("6f7fa8"), false, w); if on and has_focus(): rim.draw_rect(Rect2(Vector2.ONE * 4, Z - Vector2.ONE * 8), Pal.CREAM, false, 1.0))
		for sig: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: sig.connect(rim.queue_redraw)
	func put(yes: bool) -> void: on = yes; pic.modulate = Color.WHITE if yes else Color(0.90, 0.92, 0.96); rim.queue_redraw()


## One class: its sign, its name, and the two things it is good for.
class Role extends Button:
	const Z := Vector2(203, 164)
	var on := false; var label: Label; var mark_: Kit.Mark
	func _init(c: Dictionary) -> void:
		custom_minimum_size = Z; mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for n in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(n, StyleBoxEmpty.new())
		mark_ = Kit.Mark.new(c.emblem, Pal.MUTED, 30); mark_.position = Vector2(Z.x / 2 - 15, 14); add_child(mark_); label = Kit.text(c.name, 23, Pal.CREAM, "serif"); label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; label.position = Vector2(0, 48); label.size = Vector2(Z.x, 32); add_child(label)
		var l := Kit.wrap("%s\n%s" % [c.raid, c.daily], 14, Pal.CREAM); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_constant_override("line_spacing", 5); l.position = Vector2(6, 88); l.size = Vector2(Z.x - 12, 60); add_child(l)
		for sig: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: sig.connect(queue_redraw)
	func put(yes: bool) -> void: on = yes; label.add_theme_color_override("font_color", Pal.EMBER if yes else Pal.CREAM); mark_.c = Pal.EMBER if yes else Pal.MUTED; mark_.queue_redraw(); queue_redraw()
	func _draw() -> void:
		var near := is_hovered() or has_focus(); var s := Kit.flat(Color("2c3a68") if on else Color("263258") if near else Color("1f2849"), 8, Pal.EMBER if on else Pal.CREAM if near else Color("55659a")); if on: s.set_border_width_all(2)
		draw_style_box(s, Rect2(Vector2.ZERO, size))


func _maker() -> void:
	if who.is_empty(): shuffle(true)
	var m: Dictionary = words.maker; var mine: Dictionary = Hud.words.maker; var top := Shade.new(); top.mouse_filter = MOUSE_FILTER_IGNORE; _at(top, -700, -20, 2680, 150)
	var t := Kit.text(m.title, 40, Color("fff3d6"), "serif"); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _at(t, 340, 30, 600, 52)
	var p := Panel.new(); p.add_theme_stylebox_override("panel", board()); p.mouse_filter = MOUSE_FILTER_IGNORE; _at(p, 130, 104, 1020, 528)
	# on the left, whoever is chosen, and the name
	var z := Vector2(300, 372); var stand := Control.new(); stand.clip_contents = true; stand.mouse_filter = MOUSE_FILTER_IGNORE; _at(stand, 156, 130, z.x, z.y); var land := Vale.new(0.18); land.size = z; stand.add_child(land); var sh := Pal.shadow(Vector2(146, 346), 170, 34, 0.5); sh.show_behind_parent = false; stand.add_child(sh); view_ = Person.Portrait.new(z, 7.6, Vector2(142, 344)); view_.size = z; stand.add_child(view_); stand.add_child(edge_(z, Color("a5854a")))
	_at(Kit.text(m.name, 15, Pal.MUTED, "bold"), 156, 516); var e := LineEdit.new(); name_edit = e; e.text = who.name; e.max_length = 16; e.add_theme_font_override("font", Kit.serif()); e.add_theme_font_size_override("font_size", 23); e.add_theme_color_override("font_color", Pal.CREAM); e.add_theme_color_override("caret_color", Pal.EMBER)
	e.add_theme_stylebox_override("normal", Kit.flat(Color("0f1530"), 6, Color("6f7fa8"), 14, 4)); e.add_theme_stylebox_override("focus", Kit.flat(Color(0, 0, 0, 0), 6, Pal.EMBER, 14, 4)); e.text_changed.connect(func(s: String) -> void: who.name = s; _ready_()); e.text_submitted.connect(func(_s: String) -> void: if not go.disabled: _set_out()); _at(e, 156, 546, 300, 54)
	# on the right, the six and the three classes
	_at(Kit.text(m.get("look", "Look"), 18, Pal.CREAM, "bold"), 486, 136); var again := Kit.button(mine.shuffle, "soft", 14); again.pressed.connect(func() -> void: shuffle(); _dress(true)); _at(again, 984, 128, 140, 36)
	people.clear(); for i in 6: var b := Little.new(); b.pressed.connect(func() -> void: picked = i; _dress()); _at(b, 486 + i * 108, 174, Little.Z.x, Little.Z.y); people.append(b)
	_at(Kit.text(m.get("role", "Class"), 18, Pal.CREAM, "bold"), 486, 302)
	littles.clear(); for i in 3: var b := Role.new(m.classes[i]); b.pressed.connect(func() -> void: who.role = i; _dress(true)); _at(b, 486 + i * 217.5, 338, Role.Z.x, Role.Z.y); littles.append(b)
	var back := Kit.button(m.back, "soft", 16); back_ = back; again_ = again; back.pressed.connect(func() -> void: open("title")); _at(back, 486, 546, 140, 54); go = Kit.button(m.go, "go", 20); go.pressed.connect(_set_out); _at(go, 824, 546, 300, 54); _dress(true)


## Show who is chosen. again also draws the six again, in the clothes of the class.
func _dress(again := false) -> void:
	for k: String in looks[picked]: who[k] = looks[picked][k]
	for i in people.size():
		people[i].put(i == picked); if again: people[i].pic.show_person(_person(looks[i].merged({role = who.role})), 0.0, false)
	for i in littles.size(): littles[i].put(i == who.role)
	view_.show_person(_person(who).armed(), 0.0, false); _ready_()


func _person(q: Dictionary) -> Person: return Person.new().setup("", Pal.CLOAKS[q.cloak], Pal.FLAMES[q.flame], 0, q)
func _ready_() -> void: go.disabled = GuildState.clean(who.name) == ""        # signs that cannot be seen are no name


func _set_out() -> void:
	if page != "maker" or busy or go.disabled: return
	who.name = GuildState.clean(who.name)
	who.slot = slot
	if keep: page = "gone"; chosen.emit("keep", who)
	else: open("opening")


# ---- why you came

func _opening() -> void:
	line_n = -1; told = Kit.wrap("", 27, Color("fff3d6"), "serif"); told.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; told.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.06, 0.8)); told.add_theme_constant_override("shadow_outline_size", 8); told.modulate.a = 0; _at(told, 120, 250, 1040, 120)
	var next := Kit.text(words.ui.next, 14, Pal.MUTED); next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _at(next, 440, 640, 400, 22); var skip := Kit.button(words.ui.skip, "quiet", 14); skip.pressed.connect(_leave); _at(skip, 1130, 632); _say_next()


func _say_next() -> void:
	if busy: if telling and telling.is_valid(): telling.kill(); told.modulate.a = 1.0; busy = false        # a click while a line fades in goes on at once
	line_n += 1
	if line_n >= words.opening.size(): _leave(); return
	if line_n == 1: darkness.emit()
	busy = true; var t := create_tween(); telling = t; if told.modulate.a > 0.0: t.tween_property(told, "modulate:a", 0.0, 0.25)
	t.tween_callback(func() -> void: told.text = str(words.opening[line_n]).replace("{name}", who.name)); t.tween_property(told, "modulate:a", 1.0, 0.6); t.tween_callback(func() -> void: busy = false)


func _leave() -> void:
	if page == "gone": return
	page = "gone"; chosen.emit("new", who)


func _gui_input(e: InputEvent) -> void:
	if page == "opening" and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _say_next(); accept_event()


## Enter goes on, whatever was clicked last: only Back and Shuffle keep it for themselves. Space picks a look or a class.
func _input(e: InputEvent) -> void:
	if page != "maker" or not (e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER, KEY_KP_ENTER]) or get_viewport().gui_get_focus_owner() in [back_, again_]: return
	_set_out(); get_viewport().set_input_as_handled()
func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo(): return
	if page == "opening":
		if e.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]: _say_next(); get_viewport().set_input_as_handled()
		elif e.keycode == KEY_ESCAPE: _leave(); get_viewport().set_input_as_handled()
	elif page == "title" and e.keycode == KEY_ESCAPE and is_instance_valid(no_): no_.pressed.emit(); get_viewport().set_input_as_handled()
	elif page == "maker" and e.keycode == KEY_ESCAPE: open("title"); get_viewport().set_input_as_handled()
