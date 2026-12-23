class_name Start extends Control
## Everything before the hideout: choosing a character, making a new one, and a few lines about why you came.

signal darkness                                   # the moment in the opening when the dust closes in
signal chosen(what: String, who: Dictionary)      # "play", "new", "keep", "deleted" or "quit"; who.slot says which character

var game: Game
var words: Dictionary
var who := {}
var page := ""
var stage := Control.new()          # 1280 by 720, kept in the middle
var veil := ColorRect.new()
var cast: Array = []                # the characters there are, null where there is room
var slot := 0                       # the one being made
var keep := false                   # an older hideout without a face: make the character, keep the hideout
var looks: Array[Dictionary] = []   # the six to choose from
var picked := 0
var littles: Array[Little] = []
var name_edit: LineEdit
var go: Button
var line_n := 0
var told: Label
var busy := false


func setup(g: Game, all: Array) -> void:
	game = g; cast = all; words = g.first; set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_STOP
	veil.set_anchors_preset(PRESET_FULL_RECT); veil.mouse_filter = MOUSE_FILTER_IGNORE; veil.color = Color(0.06, 0.025, 0.02, 0.0); add_child(veil); stage.size = Vector2(1280, 720); stage.mouse_filter = MOUSE_FILTER_PASS; add_child(stage); resized.connect(_fit)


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
	create_tween().tween_property(veil, "color:a", {title = 0.46, maker = 0.70, opening = 0.62}[p], 0.5); create_tween().tween_property(stage, "modulate:a", 1.0, 0.35)


func _at(c: Control, x: float, y: float, w := 0.0, h := 0.0) -> Control:
	stage.add_child(c); c.position = Vector2(x, y); if w > 0: c.custom_minimum_size = Vector2(w, h); c.size = Vector2(w, h)
	return c


# ---- your characters

const CARD := Vector2(300, 420)


func _title() -> void:
	var t := Kit.text("Twelve Riders", 62, Color("fbeed3"), "serif"); var wide := Kit.serif().get_string_size(t.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 62).x; var x := (1280.0 - wide) / 2; t.add_theme_color_override("font_shadow_color", Color(0.06, 0.02, 0.02, 0.6)); t.add_theme_constant_override("shadow_outline_size", 3); t.add_theme_constant_override("shadow_offset_y", 3); t.add_theme_constant_override("shadow_offset_x", 0); _at(t, x, 34)
	_at(Kit.Flourish.new(230), 525, 118, 230, 16)
	var here := range(cast.size()).filter(func(i: int) -> bool: return cast[i] != null); here.sort_custom(func(a: int, b: int) -> bool: return cast[a].last_seen > cast[b].last_seen)        # played last comes first
	var sub := Kit.text("%s  ·  %s" % [words.title.choose, words.title.count % [here.size(), cast.size()]] if not here.is_empty() else words.title.none, 19, Color("e4dcd9")); sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _at(sub, 340, 140, 600, 28)
	var n := here.size() + int(here.size() < cast.size()); var left := (1280.0 - n * CARD.x - (n - 1) * 24.0) / 2; var first_: Button
	if here.size() < cast.size(): first_ = _new_card(left); left += CARD.x + 24
	for k in here.size(): var b := _card(here[k], left); left += CARD.x + 24; if k == 0: first_ = b
	var q := Kit.button(words.title.quit, "quiet", 15); q.pressed.connect(func() -> void: chosen.emit("quit", {})); _at(q, 590, 632, 100, 38); first_.grab_focus.call_deferred()


## A sheet of paper that can be clicked anywhere; the button on it does the same.
func _frame(x: float, act: Callable) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _sheet(x, false)); p.mouse_default_cursor_shape = CURSOR_POINTING_HAND; _at(p, x, 186, CARD.x, CARD.y); p.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: act.call())
	for over in [true, false]: (p.mouse_entered if over else p.mouse_exited).connect(func() -> void: p.add_theme_stylebox_override("panel", _sheet(x, over)))
	return p


func _sheet(x: float, over: bool) -> Kit.Sheet: var s := Kit.Sheet.new(); s.seed_ = x * 0.37; s.shade = 14; s.c = Kit.PAPER.lightened(0.16) if over else Kit.PAPER; return s


func _new_card(x: float) -> Button:
	var act := func() -> void: _new()
	var p := _frame(x, act); var v := Kit.col(12); v.mouse_filter = MOUSE_FILTER_IGNORE; v.alignment = BoxContainer.ALIGNMENT_CENTER; var m := Kit.pad(v, 20, 20, 20, 20); m.mouse_filter = MOUSE_FILTER_IGNORE; p.add_child(m); v.add_child(Kit.push()); v.get_child(0).size_flags_vertical = SIZE_EXPAND_FILL
	var plus := Control.new(); plus.custom_minimum_size = Vector2(0, 96); plus.mouse_filter = MOUSE_FILTER_IGNORE; plus.draw.connect(func() -> void: var c := plus.size / 2; plus.draw_circle(c, 40, Color(Kit.PRINT, 0.07), true, -1, true); plus.draw_arc(c, 40, 0, TAU, 64, Kit.PRINT_2, 1.8, true); plus.draw_line(c - Vector2(14, 0), c + Vector2(14, 0), Kit.PRINT, 2.8, true); plus.draw_line(c - Vector2(0, 14), c + Vector2(0, 14), Kit.PRINT, 2.8, true)); v.add_child(plus)
	var t := Kit.text(words.title["new"], 24, Kit.PRINT, "serif"); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t); var fill := Kit.gap(); fill.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(fill)
	var b := Kit.button(words.title.create, "print", 16); b.custom_minimum_size.y = 42; b.pressed.connect(act); v.add_child(b); return b


func _card(i: int, x: float) -> Button:
	var g: Game = cast[i]; var act := func() -> void: _play(i)
	var p := _frame(x, act); var v := Kit.col(2); v.mouse_filter = MOUSE_FILTER_IGNORE; var m := Kit.pad(v, 18, 18, 18, 18); m.mouse_filter = MOUSE_FILTER_IGNORE; p.add_child(m); var fire := Pal.FLAMES[g.me.flame]
	var stand := Control.new(); stand.custom_minimum_size = Vector2(264, 196); stand.clip_contents = true; stand.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(stand)
	stand.draw.connect(func() -> void: var z := stand.size; stand.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(z.x, 0), z, Vector2(0, z.y)]), PackedColorArray([Color("6f4038"), Color("6f4038"), Color("e39a58"), Color("e39a58")])); stand.draw_texture_rect(Pal.glow_tex(), Rect2(z.x / 2 - 150, z.y - 210, 300, 260), false, Color(1.0, 0.80, 0.50, 0.30)))
	var floor_ := Kit.Ledge.new(); floor_.position = Vector2(0, 178); floor_.size = Vector2(264, 18); stand.add_child(floor_)
	var pic := Person.Portrait.new(Vector2(264, 196), 5.4, Vector2(134, 182)); pic.size = Vector2(264, 196); stand.add_child(pic); pic.show_person(Person.new().setup("", Pal.CLOAKS[g.me.cloak], fire, 0, {skin = g.me.skin, hair = g.me.hair, tint = g.me.tint, hat = g.me.hat, beard = g.me.beard}), 0.6, false)
	var rim := Control.new(); rim.size = Vector2(264, 196); rim.mouse_filter = MOUSE_FILTER_IGNORE; rim.draw.connect(func() -> void: rim.draw_rect(Rect2(Vector2(1, 1), rim.size - Vector2(2, 2)), Kit.PRINT, false, 2.0)); stand.add_child(rim)
	v.add_child(Kit.gap(0, 3)); var days := g.today() - int(floorf((g.last_seen + float(Time.get_time_zone_from_system().bias) * 60.0) / 86400.0))
	v.add_child(Kit.text(g.me.name if g.made else words.title.unnamed, 25, Kit.PRINT, "serif")); var was := Kit.row(7); was.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(was)
	if g.made: was.add_child(Kit.Mark.new(words.maker.trades[g.me.trade].emblem, Color("6b2d1c"), 19))
	was.add_child(Kit.text(words.maker.trades[g.me.trade].name if g.made else words.title.unnamed_help, 16, Kit.PRINT))
	v.add_child(Kit.gap(0, 1)); v.add_child(Kit.text(words.title.week % [g.week_n + 1, g.week_info().tower], 14, Kit.PRINT_2)); v.add_child(Kit.text(words.title.today if days <= 0 else (words.title.yesterday if days == 1 else words.title.days % days), 14, Kit.PRINT_2))
	var fill := Kit.gap(); fill.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(fill); var h := Kit.row(8); h.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(h)
	var b := Kit.button(words.title.play if g.made else words.title.finish, "print", 16); b.custom_minimum_size.y = 42; b.size_flags_horizontal = SIZE_EXPAND_FILL; b.pressed.connect(act); h.add_child(b); var d := Kit.button(words.title.delete, "note", 14); d.pressed.connect(func() -> void: _sure(i)); h.add_child(d); return b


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


func _base() -> String: return (get_parent() as Node).get("base")


## Asks before a character is deleted. Nothing else can be pressed meanwhile.
func _sure(i: int) -> void:
	var over := ColorRect.new(); over.color = Color(0.06, 0.025, 0.02, 0.62); over.position = -stage.position; over.size = size; stage.add_child(over)
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Kit.panel()); var v := Kit.col(10); p.add_child(Kit.pad(v, 26, 22, 26, 22)); p.add_child(Kit.Trim.new()); v.add_child(Kit.text(words.title.sure % (cast[i].me.name if cast[i].made else words.title.this), 22, Pal.CREAM, "serif")); v.add_child(Kit.wrap(words.title.lost, 15, Color("d8cec9"))); v.add_child(Kit.gap(0, 4)); var h := Kit.row(10); v.add_child(h); h.add_child(Kit.push())
	var no := Kit.button(words.title.no, "soft", 15); no.pressed.connect(func() -> void: p.queue_free(); over.queue_free()); h.add_child(no)
	var yes := Kit.button(words.title.delete, "go", 15); yes.pressed.connect(func() -> void:
		if cast[i].remove(): page = "gone"; chosen.emit("deleted", {})
		else: OS.alert(words.title.stuck, "Twelve Riders"))
	h.add_child(yes); _at(p, 420, 280, 440, 0); (func() -> void: p.size = Vector2(440, 0)).call_deferred(); no.grab_focus.call_deferred()


# ---- who are you?

## Six little people to choose from, one for each old trade. Shuffle gives all of them a new look.
func shuffle(first_time := false) -> void:
	var r := RandomNumberGenerator.new(); r.randomize(); looks.clear(); var skins := range(Pal.SKINS.size()); var hairs := range(1, 7); var cloaks := range(12)
	for a: Array in [skins, hairs, cloaks]: a.shuffle()
	for i in 6: looks.append({trade = i, skin = skins[i], hair = hairs[i], tint = r.randi_range(0, 6 if r.randf() < 0.8 else 7), hat = [1, 3, 1, 3, 2, 4][r.randi() % 6] if r.randf() < 0.8 else 0, beard = r.randi_range(1, 2) if r.randf() < 0.35 else 0, cloak = cloaks[i], flame = r.randi_range(0, 11)})
	if first_time: who = {name = words.names.given[r.randi() % words.names.given.size()], company = ""}; picked = r.randi() % 6


## One little person on the ground, with their old trade below.
class Little extends Button:
	var on := false; var pic: Person.Portrait
	func _init(word: String, emblem: String) -> void:
		custom_minimum_size = Vector2(148, 232); mouse_default_cursor_shape = CURSOR_POINTING_HAND; tooltip_text = word
		for n in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(n, StyleBoxEmpty.new())
		pic = Person.Portrait.new(Vector2(148, 186), 5.0, Vector2(75, 170)); pic.size = Vector2(148, 186); add_child(pic); label = Kit.text(word, 16, Pal.MUTED); label.mouse_filter = MOUSE_FILTER_IGNORE; mark_ = Kit.Mark.new(emblem, Pal.MUTED, 20); var foot := Kit.row(6); foot.alignment = BoxContainer.ALIGNMENT_CENTER; foot.position = Vector2(0, 194); foot.size = Vector2(148, 26); foot.mouse_filter = MOUSE_FILTER_IGNORE; foot.add_child(mark_); foot.add_child(label); add_child(foot)
		for sig: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: sig.connect(queue_redraw)
	var label: Label; var mark_: Kit.Mark
	func put(yes: bool) -> void: on = yes; label.add_theme_color_override("font_color", Pal.EMBER if yes else Pal.CREAM); mark_.c = Pal.EMBER if yes else Pal.MUTED; mark_.queue_redraw(); pic.modulate = Color.WHITE if yes else Color(0.82, 0.76, 0.74); queue_redraw()
	func _draw() -> void:
		draw_set_transform(Vector2(74, 173), 0.0, Vector2(1, 0.22)); draw_circle(Vector2.ZERO, 42, Color(0.05, 0.02, 0.01, 0.45), true, -1, true); draw_set_transform(Vector2.ZERO)
		if on: draw_style_box(Kit.flat(Color("493528", 0.92), 4, Pal.EMBER), Rect2(Vector2.ZERO, size))
		elif is_hovered() or has_focus(): draw_style_box(Kit.flat(Color("392a20", 0.75), 4, Color("8f7459")), Rect2(Vector2.ZERO, size))


func _maker() -> void:
	if who.is_empty(): shuffle(true)
	var m: Dictionary = words.maker; var t := Kit.text(m.title, 38, Pal.CREAM, "serif"); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _at(t, 340, 84, 600, 48)
	littles.clear(); var row := Kit.row(12); _at(row, 166, 172, 948, 232)
	for i in 6: var b := Little.new(words.maker.trades[i].name, words.maker.trades[i].emblem); b.pressed.connect(func() -> void: picked = i; _dress()); row.add_child(b); littles.append(b)
	var l := Kit.text(m.name, 15, Color("d8cec9")); _at(l, 490, 440, 300, 22); var e := LineEdit.new(); name_edit = e; e.text = who.name; e.max_length = 16; e.alignment = HORIZONTAL_ALIGNMENT_CENTER; e.add_theme_font_override("font", Kit.serif()); e.add_theme_font_size_override("font_size", 22); e.add_theme_color_override("font_color", Pal.CREAM); e.add_theme_color_override("caret_color", Pal.EMBER)
	e.add_theme_stylebox_override("normal", Kit.flat(Color("1e140e"), 4, Color("7a5f48"), 12, 4)); e.add_theme_stylebox_override("focus", Kit.flat(Color(0, 0, 0, 0), 4, Pal.EMBER, 12, 4)); e.text_changed.connect(func(s: String) -> void: who.name = s; _dress()); e.text_submitted.connect(func(_s: String) -> void: if not go.disabled: _set_out()); _at(e, 490, 466, 300, 46)
	go = Kit.button(m.go, "go", 18); go.pressed.connect(_set_out); _at(go, 490, 530, 300, 48)
	var foot := Kit.row(10); foot.alignment = BoxContainer.ALIGNMENT_CENTER; _at(foot, 490, 592, 300, 38); var back := Kit.button(m.back, "quiet", 15); back.pressed.connect(func() -> void: open("title")); foot.add_child(back); var again := Kit.button(m.shuffle, "quiet", 15); again.pressed.connect(func() -> void: shuffle(); _dress(true)); foot.add_child(again); _dress(true)


## Show who is chosen. new_looks also draws the six again.
func _dress(new_looks := false) -> void:
	for i in 6:
		var b: Little = littles[i]; var q: Dictionary = looks[i]; b.put(i == picked)
		if new_looks: b.pic.show_person(Person.new().setup("", Pal.CLOAKS[q.cloak], Pal.FLAMES[q.flame], 0, q), 0.6, false)
	for k: String in looks[picked]: who[k] = looks[picked][k]
	go.disabled = who.name.strip_edges() == ""


func _set_out() -> void:
	who.name = who.name.strip_edges()
	who.slot = slot
	if keep: page = "gone"; chosen.emit("keep", who)
	else: open("opening")


# ---- why you came

func _opening() -> void:
	line_n = -1; told = Kit.wrap("", 27, Color("fbeed3"), "serif"); told.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; told.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.06, 0.8)); told.add_theme_constant_override("shadow_outline_size", 8); told.modulate.a = 0; _at(told, 120, 250, 1040, 120)
	var next := Kit.text(words.ui.next, 14, Color("c9b8b0")); next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _at(next, 440, 640, 400, 22); var skip := Kit.button(words.ui.skip, "quiet", 14); skip.pressed.connect(_leave); _at(skip, 1130, 632); _say_next()


func _say_next() -> void:
	if busy: return
	line_n += 1
	if line_n >= words.opening.size(): _leave(); return
	if line_n == 1: darkness.emit()
	busy = true; var t := create_tween(); if told.modulate.a > 0.0: t.tween_property(told, "modulate:a", 0.0, 0.25)
	t.tween_callback(func() -> void: told.text = str(words.opening[line_n]).replace("{name}", who.name)); t.tween_property(told, "modulate:a", 1.0, 0.6); t.tween_callback(func() -> void: busy = false)


func _leave() -> void:
	if page == "gone": return
	page = "gone"; chosen.emit("new", who)


func _gui_input(e: InputEvent) -> void:
	if page == "opening" and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _say_next(); accept_event()


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo(): return
	if page == "opening":
		if e.keycode in [KEY_SPACE, KEY_ENTER]: _say_next(); get_viewport().set_input_as_handled()
		elif e.keycode == KEY_ESCAPE: _leave(); get_viewport().set_input_as_handled()
	elif page == "maker" and e.keycode == KEY_ESCAPE: open("title"); get_viewport().set_input_as_handled()
