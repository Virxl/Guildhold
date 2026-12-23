extends Control
## Everything on screen. By default a normal window with the whole scene in it; as an option, a strip along the bottom
## of the desktop. Both have the same few controls and at most one panel.

const NAME := "Twelve Riders"        # the window says this; config/name in project.godot stays, because it decides the save folder
const BAR := 46.0
const TALL := 760.0
const HEAD := 64.0            # room above the scene for the blast
const SIZES: Array[float] = [0.8, 1.0, 1.25]

var game: Game
var world: World
var view: SubViewport
var pic: Sprite2D
var bar: Control
var bar_row: Control
var panels: Panels
var supplies: Label
var rate: Label
var pill: Kit.Pill
var shifts: Hud.Job
var clock: Button              # in the strip: the raid, how far along it is, and the way to it
var icons := {}
var caption: VBoxContainer
var cap_tween: Tween
var cap_title: Label
var cap_line: Label
var hint: Label
var tag: PanelContainer
var tag_text: Label
var W := 1920.0
var K := 1.0                  # size setting
var shown := 0.0
var slow := 0.0
var saved := 0.0
var arrived := false
var watching := {}
var opener := ""
var args := OS.get_cmdline_user_args()
# the full window
var big := true
var vista: Vista
var hud: Control
var purse: Control
var rail: PanelContainer
var act: HBoxContainer
var head: Hud.Head
var tap: Hud.Tap                         # the sign on the strongbox
var coins: Hud.Coins
var seen := Rect2(0, 0, 1280, 720)       # the part of the world on screen
var asleep := false
var pic_h := 720.0
var pic_w := 1280.0                      # how wide the picture is drawn
var settling := false                    # the window is being set up, so its size is not the player's choice
var head_x := 0.0
var last_input := 0
var said := ""                           # a line about what just happened in the hideout
var said_until := 0.0
# before and during the first hours
static var held: FileAccess                # so that two copies never share one save
static var slot := -1                    # which of the three characters; the one played last to begin with
var base := ""                           # the first save file; the others are named after it
static var inside := false               # past the title: changing the view does not bring it back
var front: Start
var sound: Sound
var card: StationCard
var plaque: StationCard.Plaque
var speech: StationCard.Speech
var tracker: GoalsTracker                 # the nearest goal, under the cash
var visits: Visits                        # what comes by on the road
var goal_shown := ""
var talker := -1                         # who has something to say
var talk_at := 0.0
var done_until := 0.0                    # a step was just met: let it be seen
var done_step := {}


func _ready() -> void:
	theme = Kit.tips(); get_window().title = NAME
	get_tree().auto_accept_quit = false
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
	game = Game.new(content)
	for a in args: if a.begins_with("--save="): game.path = a.trim_prefix("--save=")
	if held == null:
		var lock := game.path + ".lock"        # Windows will not delete a file another program holds open, and lets go of it even after a crash
		if FileAccess.file_exists(lock) and DirAccess.remove_absolute(lock) != OK:
			print("already open"); asked = true; inside = false
			for f in ["set_process", "set_process_input", "set_process_unhandled_input"]: call(f, false)
			if "--offscreen" not in args: OS.alert(Game.new(content).first.ui.twice, NAME)
			get_tree().quit(); return
		held = FileAccess.open(lock, FileAccess.WRITE)
	base = game.path
	if slot < 0: slot = Game.newest(base)
	game.path = Game.slot_path(base, slot)
	var fresh := not FileAccess.file_exists(game.path)
	game.start(); if fresh and "--strip" in args: game.settings.strip = true
	if not inside and game.loaded and not game.made: game.settings.strip = false        # somebody from before: ask who they are first
	sound = Sound.new(); add_child(sound); sound.setup(game, "--offscreen" in args); big = not game.settings.strip; _window(); _build(); _apply(); arrived = _due(); if big: get_window().size_changed.connect(_sized); vista.set_road(game.road.size())
	if big and not inside: _front(); return
	inside = true; _people(); world.set_yard(_owned(), true); _week()
	shown = game.rules.bank; _welcome()


func _hear(k: String) -> void: sound.cue(k)


func _people() -> void:
	world.set_people(game.members().slice(0, game.crew + 1))
	if big and game.made: vista.banner.show_mark(Pal.CLOAKS[game.me.cloak], game.first.maker.classes[game.me.role].emblem)


## The title, over the hideout on a clear evening.
func _front() -> void:
	hud.visible = false; var n := game.week_n if game.made else 0; var w := game.week_info(n); world.set_week(w, n, 1.0, 10); vista.show_lit(true, w, n, 10); vista.set_road(maxi(game.road.size(), 7) if game.made else 9)
	if game.made: _people(); world.set_yard(_owned(), true)
	else: world.set_yard(9, true); world.set_people(game.members().slice(1, 8))
	front = Start.new(); add_child(front); front.size = size; front.setup(game, Game.characters(base, game.content)); front.chosen.connect(_chosen); front.darkness.connect(func() -> void: vista.go_dark(); sound.title(false); sound.rest += 60.0; sound.say("dark")); front.open("title"); _apply(); sound.title(true)


func _chosen(what: String, who: Dictionary) -> void:
	if what == "quit": _quit(); return
	if inside: return
	if what == "deleted": slot = -1; get_tree().reload_current_scene(); return
	slot = int(who.slot); who.erase("slot"); game.use(Game.slot_path(base, slot))
	if what == "new" and not game.begin(who): OS.alert(game.first.ui.not_kept, NAME); front.page = ""; front.open("title"); return
	inside = true; var dark := create_tween().set_parallel(); dark.tween_property(pic, "modulate", Color.BLACK, 0.5); dark.tween_property(front, "modulate:a", 0.0, 0.4); await dark.finished
	front.queue_free(); front = null; sound.title(false)
	if what == "keep": game.me = who.duplicate(); game.made = true
	arrived = game.crew > 0; vista.show_lit(false, game.week_info(), game.week_n, 0); vista.set_road(game.road.size()); world.set_yard(0, true); world.set_yard(_owned(), true); _week(); _people(); shown = game.rules.bank; hud.visible = true; hud.modulate.a = 0.0
	if what == "new" and game.settings.motion: var p := world.people[0]; p.position.x = -30.0; p.set_job(Person.Job.WALK); p.goal = 112.0; p.speed = 46.0
	_welcome(); create_tween().tween_property(pic, "modulate", Color.WHITE, 1.2)
	if not watching.is_empty(): return        # Sunday was waiting
	var t := create_tween(); t.tween_interval(0.7); t.tween_property(hud, "modulate:a", 1.0, 0.8)


func _welcome() -> void:
	game.goal_step()        # an older hideout has done much of it already
	_unlock(); _returned(game.visit())


func _due() -> bool: return game.crew > 0
static func lower(s: String) -> String: return s if s.begins_with("The ") else s.left(1).to_lower() + s.substr(1)
static func the(s: String) -> String: return "the " + lower(s.trim_prefix("The "))
func _owned() -> int: return game.rules.best + 1


# ---- window

const LEAST := Vector2i(960, 560)


## A normal window. It opens where it was left, or centred at four fifths of the screen.
func _open_window() -> void:
	var w := get_window(); var st := game.settings; var n := DisplayServer.get_screen_count(); var s: int = st.screen if st.screen >= 0 and st.screen < n else DisplayServer.get_primary_screen(); var u := DisplayServer.screen_get_usable_rect(s)
	w.mouse_passthrough_polygon = PackedVector2Array(); w.always_on_top = false; w.unresizable = false; w.borderless = false; w.transparent = false; w.transparent_bg = false; w.min_size = LEAST; Engine.max_fps = st.win_fps
	settling = true; get_tree().create_timer(0.5).timeout.connect(_settled)
	if st.full:
		if w.current_screen != s and not "--offscreen" in args: w.mode = Window.MODE_WINDOWED; w.current_screen = s
		w.mode = Window.MODE_FULLSCREEN
	else:
		if w.mode != Window.MODE_WINDOWED: w.mode = Window.MODE_WINDOWED
		var most := u.size - Vector2i(16, 48); var z := Vector2i(st.win_w, st.win_h)
		if z.x < LEAST.x or z.y < LEAST.y: var x := int(minf(u.size.x * 0.80, (u.size.y * 0.86) * 16.0 / 9.0)); z = Vector2i(x, int(x * 9.0 / 16.0))
		z = z.min(most); w.size = z; w.position = u.position + (u.size - z) / 2 + Vector2i(0, 14)
		if st.maxed: w.mode = Window.MODE_MAXIMIZED
	if "--offscreen" in args: w.mode = Window.MODE_WINDOWED; w.size = Vector2i(1600, 900); w.position = Vector2i(20000, 0)
	for a in args: if a.begins_with("--window="): var p := a.trim_prefix("--window=").split("x"); w.size = Vector2i(int(p[0]), int(p[1]))
	_measure()


func _settled() -> void: settling = false


func _measure() -> void:
	var w := get_window(); K = clampf(minf(w.size.x / 1280.0, w.size.y / 720.0), 0.75, 2.6); w.content_scale_factor = K; W = w.size.x / K; size = Vector2(W, _tall())
	var h := 1280.0 * w.size.y / w.size.x; var wide := 1280.0        # wide windows see more land, tall ones more sky
	if h < 640.0: h = 640.0; wide = h * w.size.x / w.size.y
	h = minf(h, 2400.0)
	if wide > 2080.0: wide = 2080.0; h = 585.0        # wider than any screen: the picture stays whole, with dark at both ends
	seen = Rect2(640.0 - wide / 2, 720.0 - h, wide, h)


func _sized() -> void:
	var w := get_window()
	if w.mode == Window.MODE_MINIMIZED or w.size.x < 64 or w.size.y < 64: return
	if not settling and not "--offscreen" in args:
		game.settings.screen = w.current_screen
		if w.mode == Window.MODE_MAXIMIZED: game.settings.maxed = true
		elif w.mode == Window.MODE_WINDOWED: game.settings.maxed = false; game.settings.win_w = w.size.x; game.settings.win_h = w.size.y
	_measure(); _apply()


func _window() -> void:
	RenderingServer.set_default_clear_color(Color("160f0b") if big else Color.BLACK)
	if big: _open_window(); return
	var ww := get_window()
	if ww.mode != Window.MODE_WINDOWED: ww.mode = Window.MODE_WINDOWED
	ww.min_size = Vector2i.ZERO; ww.borderless = true; ww.unresizable = true; ww.transparent = true; ww.transparent_bg = true
	K = SIZES[clampi(game.settings.size, 0, 2)]; var w := get_window(); var n := DisplayServer.get_screen_count()
	var s: int = game.settings.screen if game.settings.screen >= 0 and game.settings.screen < n else DisplayServer.get_primary_screen()
	var u := DisplayServer.screen_get_usable_rect(s); var tall := mini(int(TALL * K), u.size.y)
	w.always_on_top = game.settings.top; w.size = Vector2i(u.size.x, tall); w.position = Vector2i(u.position.x, u.end.y - tall); w.content_scale_factor = K
	if "--offscreen" in args: w.always_on_top = false; w.position = Vector2i(20000, 0)      # tests draw out of sight
	W = u.size.x / K; size = Vector2(W, tall / K); Engine.max_fps = game.settings.fps


func _tall() -> float: return get_window().size.y / K


## Only the strip and the open panel take clicks. Everything else goes to whatever is behind.
func _region() -> void:
	if big: return
	var t := _tall(); var top := t - BAR - (0.0 if game.settings.folded else (World.H + HEAD if not watching.is_empty() else World.H - 6.0)); var p := PackedVector2Array([Vector2(0, top)])
	if panels.visible:
		var r := Rect2(panels.position, panels.size).grow(3)
		if r.position.y < top: p.append_array([Vector2(r.position.x, top), r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, top)])
	p.append_array([Vector2(W, top), Vector2(W, t), Vector2(0, t)])
	for i in p.size(): p[i] *= K
	if get_window().mouse_passthrough_polygon != p: get_window().mouse_passthrough_polygon = p


func _shadowed(l: Label, a := 0.6, r := 5) -> Label: l.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.06, a)); l.add_theme_constant_override("shadow_offset_x", 0); l.add_theme_constant_override("shadow_offset_y", 1); l.add_theme_constant_override("shadow_outline_size", r); return l


## A soft darkness behind words that lie on the picture. Drawn under the letters.
func _veil(on: Control, where: Callable) -> void:
	var v := Control.new(); v.show_behind_parent = true; v.top_level = false; v.mouse_filter = MOUSE_FILTER_IGNORE; on.add_child(v, false, Node.INTERNAL_MODE_BACK); on.draw.connect(v.queue_redraw)
	v.draw.connect(func() -> void: v.draw_texture_rect(Pal.glow_tex(), where.call(), false, Color(0.09, 0.04, 0.03, 0.80)))


## A dark board behind a line of words that lies on a bright sky, as wide as the words.
func _plate(on: Label, fs: int) -> void:
	var v := Control.new(); v.show_behind_parent = true; v.mouse_filter = MOUSE_FILTER_IGNORE; on.add_child(v, false, Node.INTERNAL_MODE_BACK); on.draw.connect(v.queue_redraw)
	v.draw.connect(func() -> void:
		if on.text == "": return
		var tw := on.get_theme_font("font").get_string_size(on.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; var x := (on.size.x - tw) / 2 if on.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else 0.0; var s := Kit.tab(0); s.bg.a = 0.90; v.draw_style_box(s, Rect2(x - 18, -7, tw + 36, on.size.y + 13)))


func _build_window() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	view = SubViewport.new(); view.disable_3d = true; view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(view)
	vista = Vista.new(); world = vista; view.add_child(world); world.setup(W); world.scene_line.connect(_caption); world.scene_done.connect(_scene_done); world.cue.connect(_hear)
	pic = Sprite2D.new(); pic.texture = view.get_texture(); pic.centered = false; pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; add_child(pic)
	caption = Kit.col(2); caption.alignment = BoxContainer.ALIGNMENT_CENTER; cap_title = _shadowed(Kit.text("", 34, Pal.CREAM, "serif"), 0.55, 3); cap_line = _shadowed(Kit.text("", 19, Pal.CREAM.darkened(0.05), "serif"), 0.55, 3);
	for l: Label in [cap_title, cap_line]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; caption.add_child(l)
	caption.modulate.a = 0; caption.mouse_filter = MOUSE_FILTER_IGNORE; add_child(caption); _veil(cap_title, func() -> Rect2: return Rect2(cap_title.size.x / 2 - 620, -70, 1240, 230))
	hud = Control.new(); hud.mouse_filter = MOUSE_FILTER_IGNORE; add_child(hud); bar = hud; bar_row = hud
	purse = Kit.row(14); purse.position = Vector2(28, 12); hud.add_child(purse); purse.add_child(Kit.Bundle.new()); var v := Kit.col(-4); purse.add_child(v); var word := _shadowed(Kit.text("Cash", 14, Pal.MUTED)); v.add_child(Kit.pad(word, 0, 0, 0, 3)); supplies = _shadowed(Kit.text("$0", 34, Pal.CREAM, "serif")); rate = _shadowed(Kit.text("", 14, Pal.MUTED)); v.add_child(supplies); v.add_child(rate)
	head = Hud.Head.new(); head.position.y = 12; head.pressed.connect(func() -> void: _toggle("raid")); hud.add_child(head); tap = Hud.Tap.new(); tap.pressed.connect(_gather); hud.add_child(tap)
	rail = PanelContainer.new(); rail.add_theme_stylebox_override("panel", StyleBoxEmpty.new()); var list := Kit.col(8); rail.add_child(list); hud.add_child(rail)
	for i: Array in [["raid", "Raid", "The next raid  (1)"], ["yard", "Hideout", "Your hideout  (2)"], ["company", "Gang", "Your gang  (3)"], ["goals", "Goals", "Your goals  (4)"], ["settings", "Settings", "Settings  (5)"]]:
		var b := Kit.Icon.new(i[0], i[2]); b.word = i[1]; b.main = i[0] == "raid"; b.custom_minimum_size = Vector2(98, 74); b.add_theme_stylebox_override("normal", Kit.tab(0)); b.add_theme_stylebox_override("hover", Kit.tab(1)); b.add_theme_stylebox_override("pressed", Kit.tab(0)); b.pressed.connect(func() -> void: _toggle(i[0])); icons[i[0]] = b; list.add_child(b)
	act = Kit.row(10); act.alignment = BoxContainer.ALIGNMENT_CENTER; hud.add_child(act)
	plaque = StationCard.Plaque.new(); plaque.pressed.connect(_lead); act.add_child(plaque)
	pill = Kit.Pill.new(); pill.fs = 16; pill.custom_minimum_size = Vector2(460, 56); pill.tooltip_text = "The best upgrade you can buy next  (Space)"; pill.pressed.connect(func() -> void: _do("buy", -1)); act.add_child(pill)
	shifts = Hud.Job.new(); shifts.pressed.connect(func() -> void: _do("shifts", null)); act.add_child(shifts)
	hint = _shadowed(Kit.text("", 19, Pal.CREAM, "serif"), 0.6, 3); hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; hint.modulate.a = 0; hud.add_child(hint)
	_plate(hint, 19)
	tag = PanelContainer.new(); tag.add_theme_stylebox_override("panel", Kit.flat(Color("23160f", 0.95), 3, Color("7a5f48"), 10, 4)); tag_text = Kit.text("", 14); tag.add_child(tag_text); tag.visible = false; tag.mouse_filter = MOUSE_FILTER_IGNORE; add_child(tag)
	card = StationCard.new(); add_child(card); card.setup(game); card.buy.connect(func(k: int, n: int) -> void: _buy(k, n)); speech = StationCard.Speech.new(); add_child(speech); speech.position = Vector2(24, 112)
	panels = Panels.new(); add_child(panels); panels.setup(game); panels.wants.connect(_do); panels.closed.connect(func() -> void: opener = ""; _icons())
	visits = Visits.new(); add_child(visits); visits.setup(self); coins = Hud.Coins.new(); add_child(coins)
	tracker = GoalsTracker.new(); tracker.setup(self)


## What is on screen depends on how far you have come. Nothing appears before it means something.
func _unlock() -> void:
	if not big: return
	var r := game.rules; var old := game.road.size() > 0 or r.renewals > 0; var steps := not game.goal_now().is_empty()
	purse.visible = game.clicks > 0 or r.bank > 0.0 or r.lv[0] > 1 or old; rate.visible = "stone" in game.met or r.lv[0] > 1 or r.best > 0 or old
	icons.yard.visible = r.best >= 1 or old; icons.company.visible = game.crew > 0; icons.raid.visible = game.feature("raid").open()
	plaque.visible = steps; pill.visible = not steps; shifts.visible = arrived; tap.visible = watching.is_empty() and not (card.visible and card.k == 0)


## Show where the current step is done.
func _lead() -> void:
	game.touch(); var g: String = game.goal_now().get("id", ""); var at: int = {pick = 0, pick5 = 0, cart = 1, saw = 2, crew = int(game.rules.best_buy().k), gang = int(game.rules.best_buy().k)}.get(g, -1)
	if g == "shift": _do("shifts", null); return
	if at >= 0: _show_card(at)
	elif g == "stone": _gather()
	elif g == "prep" and opener != "raid": _toggle("raid")


func _show_card(k: int) -> void:
	if panels.visible: panels.shut()
	sound.say("tick"); card.show_station(k); _place_card()


func _place_card() -> void:
	speech.position.x = 24.0
	if not card.visible: return
	if panels.visible or not watching.is_empty(): card.shut(); return
	var foot := world.slot(card.k); var tall := world._reach(card.k).y if card.k < world.stations.size() else 48.0
	card.place(_to_ui(foot - Vector2(0, 40)), 46.0 * W / seen.size.x, _to_ui(foot - Vector2(0, tall)).y, Rect2(16, 100, W - 132, _tall() - 206))
	if speech.visible and card.get_rect().intersects(speech.get_rect()): speech.position.x = card.position.x + card.size.x + 10.0        # whoever is talking makes room


func _buy(k: int, n: int) -> void:
	if not watching.is_empty(): return
	game.touch(); var r := game.rules
	var raised := r.lv[k] == 0
	if not game.buy(k, n): return
	sound.say("build" if raised else "coin")
	world.set_yard(_owned()); world.strike(world.slot(k) + Vector2(0, -26)); var line := game.discover(k)
	if line != "" and k > 0 and game.goal_now().is_empty(): said = line; said_until = Time.get_ticks_msec() / 1000.0 + 9.0
	slow = 1.0; card.refresh(); panels.refresh()


## One goal at a time. When it is met, say so, and leave a breath before the next.
func _goals() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	if t > done_until:
		var met := game.goal_step(); done_step = met if met.get("id", "") == goal_shown else {}
		if not done_step.is_empty(): done_until = t + 2.2; sound.say("goal")
	var g := game.goal_now() if done_step.is_empty() else done_step
	goal_shown = g.get("id", ""); if g.is_empty(): return
	plaque.put(g.title, "Done" if not done_step.is_empty() else game.goal_help(g), 1.0 if not done_step.is_empty() else game.goal_share(g.id), not done_step.is_empty())


## The next plot, and the little arrow over what is worth doing.
func _point() -> void:
	if not big: return
	var r := game.rules; var k := r.best + 1; var steps: String = game.goal_now().get("id", ""); var open_ := k < Rules.STATIONS and (r.renewals > 0 or (k == 1 and "pick5" in game.met) or (k > 1 and r.bank + r.rate() * 240.0 >= r.price(k)))
	vista.set_plot(k if open_ else (k if vista.plot_k == k else -1), open_ and r.can_afford(k, 1)); var q := int(r.best_buy().k); var at := -1
	if steps == "pick" and r.can_afford(0, 1): at = 0
	elif steps != "stone" and q >= 0 and r.can_afford(q, 1): at = q
	if at >= world.stations.size() and at != vista.plot_k: at = -1        # not marked out yet
	if steps in ["pick", "pick5"]: at = 0 if r.can_afford(0, 1) else -1        # the arrow and the words agree
	if at == card.k and card.visible or visits.showing(): at = -1        # one sign at a time
	vista.set_nudge(at); if at == 0: vista.nudge.position.x += 20.0        # clear of the sign on the strongbox


## One of the eleven walks in. Close behind each other only if you have been away.
func _arrivals(quiet := false) -> void:
	if game.crew >= 11 or not (game.crew_due() if not quiet else game.crew_due(true)): return
	game.crew += 1; game.crew_at = game.now(); arrived = true; var m: Dictionary = game.members()[game.crew]; world.add_person(m, (seen.position.x if big else 0.0) - 24.0 if not quiet else world.tower_x * (0.1 + 0.07 * game.crew))
	if quiet: return
	sound.say("arrive")
	var line: String = game.first.arrivals.get(m.name, "")
	if big and watching.is_empty(): m.i = game.crew; speech.say(m, line)
	elif line != "": said = "%s: %s" % [m.name, line]; said_until = Time.get_ticks_msec() / 1000.0 + 10.0


## Now and then somebody has something new to say, and shows it. Special moments are said straight away.
func _talk() -> void:
	if not big or not watching.is_empty() or speech.visible: return
	var hour := int(Time.get_datetime_dict_from_unix_time(int(game.now() + float(Time.get_time_zone_from_system().bias) * 60.0)).hour); var r := game.rules
	for q: Array in [["company_complete", game.crew == 11 and game.now() - game.crew_at > 40.0], ["first_rebuild", r.renewals > 0], ["yard_ten", r.best >= 9], ["all_twenty", r.best >= 19], ["midnight", hour == 0 and game.crew >= 4], ["early", hour in [5, 6]]]:
		if q[1]: if _moment(q[0]): return
	var t := game.now()
	if talker < 0 and t > talk_at and game.crew > 0 and not visits.showing():
		talk_at = t + 150.0; var who := range(1, game.crew + 1); who.shuffle()
		for i: int in who: if not game.news(game.members()[i].name).is_empty(): talker = i; break
	vista.set_talker(world.people[talker] if talker > 0 and talker < world.people.size() else null)


func _moment(id: String) -> bool:
	if not big: return false
	var m := game.moment(id)
	if m.is_empty(): return false
	_speak(m.i, m.says); return true


func _speak(i: int, line: String) -> void:
	if line == "": return
	var m: Dictionary = game.members()[i]; m.i = i; speech.say(m, line)


func _ask(i: int) -> void:
	if i <= 0 or i > game.crew: return
	sound.say("tick"); _speak(i, game.listen(game.members()[i].name)); if i == talker: talker = -1; talk_at = game.now() + 90.0; vista.set_talker(null)
	var p := world.people[i]; if p.job == Person.Job.WALK: p.goal = p.position.x; p.wait = 3.0


func _layout() -> void:
	var t := _tall(); var px := get_window().size; pic_w = minf(W, t * seen.size.x / seen.size.y); px = Vector2i(int(px.x * pic_w / W), int(px.y * minf(1.0, pic_w * seen.size.y / seen.size.x / t))); var over := clampf(2880.0 / px.x, 1.0, 1.5); var z := Vector2i((Vector2(px) * over).round()); size = Vector2(W, t)
	if view.size != z: view.size = z
	var k := Vector2(z) / seen.size; world.scale = k; world.position = -seen.position * k; vista.fit(seen, px); pic_h = minf(t, pic_w * seen.size.y / seen.size.x + 0.5); pic.scale = Vector2(pic_w, pic_h) / Vector2(z); pic.position = Vector2((W - pic_w) / 2, t - pic_h)
	hud.size = Vector2(W, t); if front: front.size = Vector2(W, t); front._fit()
	rail.reset_size(); rail.position = Vector2(W - rail.size.x - 20, (t - rail.size.y) / 2).round(); caption.position = Vector2(W * 0.08, t - 112); caption.size = Vector2(W * 0.84, 96)
	hint.size = Vector2(minf(1120.0, W - 40.0), 26); panels.room = clampf(t - 246.0, 200.0, 528.0); if panels.visible and panels.kind == "yard": panels.open("yard")
	_place()


## Where the main action sits: in the middle of whatever a panel leaves free.
func _place_act(d: float) -> void:
	var free := panels.position.x if panels.visible and opener in ["raid", "yard", "company", "goals", "settings"] else W
	plaque.custom_minimum_size.x = clampf(free - 32.0 - (shifts.size.x + 10.0 if shifts.visible else 0.0), 400.0, 540.0)        # never behind the panel
	pill.custom_minimum_size.x = clampf(free - 40.0 - (shifts.size.x + 10.0 if shifts.visible else 0.0), 330.0, 460.0)
	act.reset_size(); var to := Vector2(maxf(14.0, free / 2 - act.size.x / 2), _tall() - 22.0 - act.size.y); act.position = to if act.position == Vector2.ZERO or not game.settings.motion else act.position.lerp(to, 1.0 - exp(-d * 12.0)); hint.position = Vector2(free / 2 - hint.size.x / 2, _tall() * 0.5 - 116)        # what is seen in the hideout is written in the open sky
	var left := purse.position.x + purse.get_combined_minimum_size().x + 16.0; head.size.x = clampf(free - left - 12.0, 250.0, 420.0); var mid := maxf(left + head.size.x / 2, free / 2) if free < W else W / 2; head_x = mid if head_x == 0.0 or not game.settings.motion else lerpf(head_x, mid, 1.0 - exp(-d * 12.0)); head.position.x = roundf(head_x - head.size.x / 2)
	var box := _to_ui(world.slot(0) + Vector2(-16, -40)); tap.position = Vector2(maxf(5.0, box.x - tap.size.x / 2) - maxf(0.0, 10.0 - box.x) * 8.0, box.y - tap.size.y - 4); tap.tip = box.x - tap.position.x
	vista.cam_to = 200.0 if panels.visible and opener in ["raid", "company"] else 0.0


func _build() -> void:
	if big: _build_window(); return
	mouse_filter = MOUSE_FILTER_IGNORE; var t := _tall()
	view = SubViewport.new(); view.transparent_bg = true; view.disable_3d = true; view.size = Vector2i(int(W * 2), int((World.H + HEAD) * 2)); view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(view)
	world = World.new(); world.scale = Vector2(2, 2); world.position.y = HEAD * 2; view.add_child(world); world.setup(W); world.scene_line.connect(_caption); world.scene_done.connect(_scene_done); world.cue.connect(_hear)
	pic = Sprite2D.new(); pic.texture = view.get_texture(); pic.centered = false; pic.scale = Vector2(0.5, 0.5); pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; pic.offset.y = -HEAD * 2; var m := ShaderMaterial.new(); m.shader = load("res://shaders/strip.gdshader"); pic.material = m; add_child(pic)
	caption = Kit.col(2); caption.alignment = BoxContainer.ALIGNMENT_CENTER; cap_title = Kit.text("", 30, Pal.CREAM, "serif"); cap_line = Kit.text("", 17, Pal.CREAM.darkened(0.08), "serif")
	for l: Label in [cap_title, cap_line]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.06, 0.75)); l.add_theme_constant_override("shadow_offset_x", 0); l.add_theme_constant_override("shadow_offset_y", 1); l.add_theme_constant_override("shadow_outline_size", 7); caption.add_child(l)
	caption.modulate.a = 0; caption.mouse_filter = MOUSE_FILTER_IGNORE; add_child(caption)
	hint = Kit.text("", 17, Pal.CREAM, "serif"); hint.modulate.a = 0; hint.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.06, 0.8)); hint.add_theme_constant_override("shadow_offset_x", 0); hint.add_theme_constant_override("shadow_offset_y", 1); hint.add_theme_constant_override("shadow_outline_size", 1); add_child(hint); _plate(hint, 17)
	tag = PanelContainer.new(); tag.add_theme_stylebox_override("panel", Kit.flat(Color("23160f", 0.95), 3, Color("7a5f48"), 9, 3)); tag_text = Kit.text("", 14); tag.add_child(tag_text); tag.visible = false; tag.mouse_filter = MOUSE_FILTER_IGNORE; add_child(tag)
	bar = Control.new(); add_child(bar); bar.draw.connect(_draw_bar); var h := Kit.row(0); h.set_anchors_preset(PRESET_FULL_RECT); var pad := Kit.pad(h, 22, 2, 12, 0); pad.set_anchors_preset(PRESET_FULL_RECT); bar.add_child(pad); bar_row = pad
	h.add_child(Kit.Bundle.new(0.62)); h.add_child(Kit.gap(9)); supplies = Kit.text("$0", 21, Pal.CREAM, "serif"); supplies.custom_minimum_size.x = 98; h.add_child(supplies); rate = Kit.text("", 14, Pal.MUTED); rate.custom_minimum_size.x = 172; h.add_child(rate)
	pill = Kit.Pill.new(); pill.tooltip_text = "The best upgrade you can buy next"; pill.pressed.connect(func() -> void: _do("buy", -1)); h.add_child(pill); h.add_child(Kit.gap(10)); shifts = Hud.Job.new(true); shifts.pressed.connect(func() -> void: _do("shifts", null)); h.add_child(shifts)
	h.add_child(Kit.push()); clock = Kit.button("", "quiet", 14); clock.size_flags_vertical = SIZE_SHRINK_CENTER; clock.pressed.connect(func() -> void: _toggle("raid")); h.add_child(clock); h.add_child(Kit.gap(14))
	for i: Array in [["raid", "The next raid"], ["yard", "Your hideout"], ["company", "Your gang"], ["goals", "Your goals"], ["settings", "Settings"]]:
		var b := Kit.Icon.new(i[0], i[1]); b.pressed.connect(func() -> void: _toggle(i[0])); icons[i[0]] = b; h.add_child(b)
	var f := Kit.Icon.new("fold", "Hide the scene"); f.pressed.connect(func() -> void: _do("set", ["folded", not game.settings.folded])); icons.fold = f; h.add_child(f)
	panels = Panels.new(); add_child(panels); panels.setup(game); panels.wants.connect(_do); panels.closed.connect(func() -> void: opener = ""; _icons())


func _apply() -> void:
	if big:
		_layout(); Engine.max_fps = game.settings.win_fps
		if front == null and arrived and world.motion and not game.settings.motion: _people()
		world.set_motion(game.settings.motion); return
	var t := _tall(); size = Vector2(W, t); pic.position = Vector2(0, t - BAR - World.H); pic.visible = not game.settings.folded; view.render_target_update_mode = SubViewport.UPDATE_DISABLED if game.settings.folded else SubViewport.UPDATE_ALWAYS
	bar.position = Vector2(0, t - BAR); bar.size = Vector2(W, BAR); caption.position = Vector2(W * 0.03, t - BAR - World.H + 10); caption.size = Vector2(W * 0.40, 90); hint.position = Vector2(34, t - BAR - 122)
	world.awake = not game.settings.folded; world.process_mode = Node.PROCESS_MODE_DISABLED if game.settings.folded else Node.PROCESS_MODE_INHERIT; 
	if arrived and world.motion and not game.settings.motion: _people()        # nobody freezes halfway in
	world.set_motion(game.settings.motion); (icons.fold as Kit.Icon).on = game.settings.folded; (icons.fold as Kit.Icon).tooltip_text = "Show the scene" if game.settings.folded else "Hide the scene"; icons.fold.queue_redraw()


func _icons() -> void: for k: String in ["raid", "yard", "company", "goals", "settings"]: icons[k].on = opener == k; icons[k].queue_redraw()


## The top edge of the bar is the week itself: a thin amber line with ten small marks, one for each step of being ready.
func _draw_bar() -> void:
	bar.draw_rect(Rect2(0, 0, W, BAR), Pal.INK); bar.draw_rect(Rect2(0, 0, W, 3), Color("3a2c25")); var v: float = game.feature("raid").share(); bar.draw_rect(Rect2(0, 0, W * v, 3), Pal.EMBER)
	for i in range(1, 10): bar.draw_rect(Rect2(W * i / 10.0 - 1, 0, 2, 7), Pal.EMBER if v >= i / 10.0 else Color("7b665c"))


func _clock(raid: Raid) -> void:
	var yes := raid.ready(); var w := Hud.words; var pc: String = w.percent % int(raid.share() * 100.0); var s: String = w.start if yes else (w.next % game.week_info(raid.target()).tower + "  ·  " + pc if W > 1560.0 else pc); clock.visible = raid.open()
	if s != clock.text: clock.text = s; Kit.paint(clock, "go" if yes else "quiet")


func _toggle(k: String) -> void:
	if not watching.is_empty(): return
	game.touch()
	if panels.visible and opener == k: panels.shut(); return
	if card: card.shut()
	sound.say("page"); opener = k; panels.open(k); _icons(); _place()


func _place() -> void:
	if not panels.visible: return
	panels.reset_size()
	if big:
		var z := panels.size; var y := maxf(10.0, (_tall() - 86.0 - z.y) / 2) if _tall() - z.y > 106.0 else maxf(10.0, (_tall() - z.y) / 2); var x_ := rail.position.x - z.x - 12
		if panels.kind == "away": x_ = maxf((W - z.x) / 2, speech.position.x + speech.size.x + 12.0 if speech.visible else 0.0)
		elif panels.kind == "lit": x_ = W * 0.045
		panels.position = Vector2(x_, y).round(); return
	var x := W - panels.size.x - 14; panels.position = Vector2(x, maxf(4, _tall() - BAR - panels.size.y - (12 if game.settings.folded else 26))).round()


# ---- each frame

func _process(d: float) -> void:
	if front: slow += d; if slow > 0.25: slow = 0.0; _doze()
	if front or (big and not inside): return
	if absf(game.now() - game.last_seen) > 60.0: _returned(game.advance(game.now()))        # the PC slept, or its clock was changed. Not a visit: nobody touched anything
	else: game.advance(game.now())
	if not big: (pic.material as ShaderMaterial).set_shader_parameter("fade", 0.12 if not watching.is_empty() else 0.36)
	var r := game.rules; var b := r.bank
	shown = b if absf(b - shown) < maxf(1.0, b * 0.001) else lerpf(shown, b, 1.0 - exp(-d * 9.0)); supplies.text = Kit.cash(floorf(shown) if shown < 1000 else shown); slow += d; saved += d
	var q := r.best_buy(); var k: int = q.k
	if k >= 0:
		var n := Panels.buy_count(r, k); var c := r.price_n(k, n); pill.put(("Open " if r.lv[k] == 0 else "Upgrade ") + the(game.content.stations[k].name), "" if r.lv[k] == 0 else "to level %d" % (r.lv[k] + n), Kit.cost(c), b / maxf(c, 0.01), r.can_afford(k, n))
	if slow > 0.25:
		var raid: Raid = game.feature("raid"); slow = 0; rate.text = "+%s a second" % Kit.cash(r.rate()); shifts.visible = arrived; shifts.put(game)
		bar.queue_redraw(); panels.refresh(); if big: head.motion = game.settings.motion; tap.motion = game.settings.motion; head.put(raid, opener == "raid"); tap.put("+" + Kit.cash(game.click_worth()), game.goal_now().get("id", "") == "stone"); _doze()
		else: _clock(raid)
		(icons.raid as Kit.Icon).mark = (raid.ready() or game.unread()) and opener != "raid"; icons.raid.queue_redraw(); (icons.yard as Kit.Icon).mark = r.can_renew() and opener != "yard"; icons.yard.queue_redraw(); (icons.company as Kit.Icon).mark = arrived and game.features.any(func(f: Feature) -> bool: return f.mark("company")); icons.company.queue_redraw(); _hints()
		if tracker: tracker.tick()
		else: icons.goals.visible = game.feature("goals").open(); icons.goals.mark = game.feature("goals").mark("goals") and opener != "goals"; icons.goals.queue_redraw()
		if world.stations.size() != _owned(): world.set_yard(_owned())
		var posts := game.feature("crew"); if posts: world.set_posts(posts.call("posts"))
		if watching.is_empty(): _week()
		if watching.is_empty(): _arrivals()
		if big: _unlock(); _goals(); _point(); card.refresh(); _talk()
		if watching.is_empty() and game.unseen >= 0: _returned({})
	if saved > 20.0: saved = 0; _save()
	_place(); _region(); _hover()
	if big: _place_act(d); _place_card(); visits.tick()


func _week() -> void: var raid: Raid = game.feature("raid"); var n := raid.target(); world.set_week(game.week_info(n), n, raid.share(), 0)


func _hints() -> void:
	var u: Dictionary = game.content.ui; var s := ""; var age := game.now() - game.started; var r := game.rules
	if big: pass        # the plaque says it
	elif r.renewals == 0 and r.best == 0 and r.lv[0] == 1: s = u.welcome_2 if r.can_afford(0, 1) else u.welcome_1
	if said != "" and Time.get_ticks_msec() / 1000.0 < said_until: s = said
	if big and panels.visible: s = ""
	if s != "" and hint.text != s: hint.text = s
	var to := 1.0 if s != "" and watching.is_empty() and not _folded() else 0.0
	if big: vista.beckon.set_meta("on", watching.is_empty() and (tap.is_hovered() or (game.clicks < 10 and r.best == 0 and r.lv[0] == 1)))
	if absf(hint.modulate.a - to) > 0.01: create_tween().tween_property(hint, "modulate:a", to, 0.25)


## No need to draw what nobody can see, or to draw fast behind other windows.
func _doze() -> void:
	var w := get_window(); var low := w.mode == Window.MODE_MINIMIZED
	if low != asleep: asleep = low; view.render_target_update_mode = SubViewport.UPDATE_DISABLED if low else SubViewport.UPDATE_ALWAYS; world.awake = not low; view.process_mode = Node.PROCESS_MODE_DISABLED if low else Node.PROCESS_MODE_INHERIT        # Sunday waits too
	var busy := (not watching.is_empty() and panels.kind != "lit") or (w.has_focus() and Time.get_ticks_msec() - last_input < 6000)
	Engine.max_fps = 5 if low else (game.settings.win_fps if busy else mini(30, game.settings.win_fps))


## Full speed the moment you move the mouse. Half of it when you are only watching.
func _input(_e: InputEvent) -> void:
	last_input = Time.get_ticks_msec()
	if big and not asleep and Engine.max_fps < game.settings.win_fps: Engine.max_fps = game.settings.win_fps


func _to_world(at: Vector2) -> Vector2: return vista.through(seen.position + (at - pic.position) * seen.size / Vector2(pic_w, pic_h)) + Vector2(vista.cam, 0) if big else at - pic.position
func _to_ui(p: Vector2) -> Vector2: return pic.position + (vista.onto(p - Vector2(vista.cam, 0)) - seen.position) * Vector2(pic_w, pic_h) / seen.size if big else pic.position + p


## What is under the mouse in the full window: a person, a business, this week's target, or an old job on the horizon.
func _under(m: Vector2, folk_too: bool) -> Dictionary:
	var v := visits.under(m); if not v.is_empty(): return v
	if folk_too:
		var best := -1; var near := 99.0        # whoever is nearest, but rather somebody with something to say, and rather anybody than yourself
		var middle := world.stations.any(func(st: Station) -> bool: return absf(st.position.x - m.x) < 26 and m.y < st.position.y + 10 and m.y > st.position.y - world._reach(st.k).y)        # the middle of a building is the building, whoever stands there
		for i in world.people.size():
			var p := world.people[i]; var away := absf(p.position.x - m.x)
			if middle and i != talker: continue
			if away < 12 and m.y < p.position.y + 5 and m.y > p.position.y - 42 and away + (30.0 if i == 0 else (0.0 if i == talker else 15.0)) < near: best = i; near = away + (30.0 if i == 0 else (0.0 if i == talker else 15.0))
		if best >= 0: var p := world.people[best]; return {what = "person", i = best, say = p.who, at = p.position - Vector2(0, 46)}
	if vista.plot_k >= 0 and vista.plot.visible: var q := world.slot(vista.plot_k); if absf(q.x - m.x) < 40 and m.y < q.y + 8 and m.y > q.y - 46: return {what = "plot", k = vista.plot_k, say = "Empty plot  ·  %s" % lower(str(game.content.stations[vista.plot_k].name)).trim_prefix("The "), at = q - Vector2(0, 50)}
	for i in range(world.stations.size() - 1, -1, -1):        # what stands in front of you on a higher step comes first
		var st := world.stations[i]; var r := world._reach(st.k); if absf(st.position.x - m.x) < r.x and m.y < st.position.y + 10 and m.y > st.position.y - r.y: return {what = "stone" if st.k == 0 else "station", k = st.k, say = ("%s  ·  level %d" % [game.content.stations[st.k].name, game.rules.lv[st.k]]) if st.k > 0 else (Hud.words.box % Kit.cash(game.click_worth()) if _gathers(m) else game.first.ui.sharpen % game.rules.lv[0]), at = st.position - Vector2(0, r.y - 14.0 if st.k < 10 else r.y - 2.0)}
	for i in vista.marks.size():
		var b := vista.marks[i] + Vector2(vista.cam * 0.78, 0)
		if absf(b.x - m.x) < 13 and absf(b.y - 10 - m.y) < 22: return {what = "old", n = game.road.size() - 1 - i, say = game.week_info(game.road[game.road.size() - 1 - i].n).tower, at = b - Vector2(0, 30)}
	if absf(m.x - world.tower_x) < 124 and m.y < world.base + 8 and m.y > world.base - 330: return {what = "tower", say = "Next raid: %s" % game.week_info(game.feature("raid").target()).tower, at = Vector2(world.tower_x, world.base - 350)}
	return {}


## The left of it is the strongbox, the right is the crowbar to improve.
func _gathers(m: Vector2) -> bool: return m.x < world.slot(0).x + 8.0 or game.goal_now().get("id", "") == "stone"


func _hover_window() -> void:
	if not watching.is_empty(): return
	tag.visible = false; var at := get_local_mouse_position(); var over := get_viewport().gui_get_hovered_control()
	if over != null or not Rect2(Vector2.ZERO, size).has_point(at): Input.set_default_cursor_shape(Input.CURSOR_ARROW); return
	var u := _under(_to_world(at), true); var hand: bool = not u.is_empty() and (u.what != "person" or u.i > 0); Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hand else Input.CURSOR_ARROW)
	if u.is_empty(): return
	tag_text.text = u.say; tag.reset_size(); tag.position = (_to_ui(u.at) - Vector2(tag.size.x / 2, tag.size.y)).clamp(Vector2(4, 4), Vector2(W - tag.size.x - 4, _tall())).round(); tag.visible = true


func _click_window(at: Vector2) -> void:
	var u := _under(_to_world(at), false)
	if u.get("what", "") != "stone":        # a person in the way of the strongbox is not who you meant
		var q := _under(_to_world(at), true); if q.get("what", "") == "person" and q.i > 0: _ask(q.i); return
	match u.get("what", ""):
		"stone":
			if _gathers(_to_world(at)): _gather()
			else: _show_card(0)
		"visit": visits.press()
		"station", "plot": _show_card(u.k)
		"tower": if opener != "raid": _toggle("raid")
		"old": panels.shut(); _toggle("raid"); (game.feature("raid") as Raid).look(int(game.road[u.n].n), panels)
		_:
			card.shut(); visits.offer.shut()
			if panels.visible and panels.kind != "lit": panels.shut()


## One blow at the strongbox.
func _gather() -> void:
	var x := game.click(); if x <= 0.0: return
	sound.say("stone"); world.strike(world.slot(0) + Vector2(randf_range(-22, 4), randf_range(-22, -10))); _float("+" + Kit.cash(x), world.slot(0) + Vector2(randf_range(-20, 4), -66))
	if game.settings.motion and not world.stations.is_empty(): var s := world.stations[0]; var z := vista._size(0); s.scale = Vector2(1.05, 0.92) * z; s.create_tween().tween_property(s, "scale", Vector2.ONE * z, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A small number that rises and fades.
func _float(s: String, at: Vector2, fs := 18) -> void:
	var l := _shadowed(Kit.text(s, fs, Color("ffe2ac"), "serif"), 0.7, 4); add_child(l); l.position = _to_ui(at) - Vector2(10, 12); var t := l.create_tween().set_parallel(); t.tween_property(l, "position:y", l.position.y - 34, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); t.tween_property(l, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN); t.chain().tween_callback(l.queue_free)


## The money bags of a raid: a hand over each, and a few words until you have clicked one for the first time.
func _bag_under(at: Vector2) -> Stuff.MoneyBag: return world.bag_at(_to_world(at)) if not watching.is_empty() and not watching.again and not panels.visible else null
func _hover_bags() -> void:
	tag.visible = false; if world.show_ == null: return
	var over := _bag_under(get_local_mouse_position()); for b in world.show_.bags: b.hot = b == over
	var hand := CURSOR_POINTING_HAND if over else CURSOR_ARROW; mouse_default_cursor_shape = hand; if big: Input.set_default_cursor_shape(hand as Input.CursorShape)
	if watching.again or panels.visible or world.show_.bags.is_empty() or world.show_.bags[0].age < 0.8 or game.road.any(func(e: Dictionary) -> bool: return e.get("bags", 0) > 0): return
	var first := world.show_.bags[0]; tag_text.text = world.show_.words.bags; tag_text.add_theme_font_size_override("font_size", 18); tag.reset_size(); tag.position = (_to_ui(first.position - Vector2(0, 40)) - Vector2(tag.size.x / 2, tag.size.y)).clamp(Vector2(4, 4), Vector2(W, _tall()) - tag.size - Vector2(4, 4)).round(); tag.visible = true


func _grab(at: Vector2) -> void:
	var b := _bag_under(at); if b == null: return
	var x: float = game.feature("raid").grab(watching.entry); if x <= 0.0: return
	world.show_.take(b); sound.say("bag"); _float("+" + Kit.cash(x), b.position - Vector2(12, 46) * b.m, 27)


func _hover() -> void:
	if not watching.is_empty(): _hover_bags(); return
	if big: _hover_window(); return
	var m := get_local_mouse_position() - pic.position; tag.visible = false
	if game.settings.folded or m.y < 40 or m.y > World.H or (panels.visible and Rect2(panels.position, panels.size).has_point(m + pic.position)): mouse_default_cursor_shape = CURSOR_ARROW; return
	var s := ""; var at := Vector2.ZERO
	for p in world.people: if absf(p.position.x - m.x) < 9 and m.y > World.G - 30: s = p.who; at = p.position - Vector2(0, 38)
	if s == "":
		for st in world.stations: if absf(st.position.x - m.x) < 34 and m.y > st.position.y - (70 if st.k < 10 else 120): s = "%s  ·  level %d" % [game.content.stations[st.k].name, game.rules.lv[st.k]]; at = Vector2(st.position.x, st.position.y - (80 if st.k < 10 else 142))
	if s == "" and absf(m.x - world.tower_x) < 56: s = "Next raid: %s" % game.week_info(game.feature("raid").target()).tower; at = Vector2(world.tower_x, World.G - 150)
	if s == "": return
	tag_text.text = s; tag.reset_size(); tag.position = (pic.position + at - Vector2(tag.size.x / 2, tag.size.y)).clamp(Vector2(4, 0), Vector2(W - tag.size.x - 4, _tall())).round(); tag.visible = true


func _unhandled_input(e: InputEvent) -> void:
	if front or (big and not inside): return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var m: Vector2 = e.position - pic.position; game.touch()
		if not watching.is_empty(): _grab(e.position); return
		if big: _click_window(e.position); return
		if m.y > 60 and m.y < World.H:
			if absf(m.x - world.slot(0).x) < 48:
				if game.click() > 0.0: sound.say("stone"); world.strike(world.slot(0) + Vector2(randf_range(-20, 4), randf_range(-18, -8)))
			elif m.x < world.tower_x - 70:
				for st in world.stations: if absf(st.position.x - m.x) < 34 and opener != "yard": _toggle("yard"); break
			elif absf(m.x - world.tower_x) < 70 and opener != "raid": _toggle("raid")
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:
				if not watching.is_empty() and not panels.visible: world.hurry()
				elif big and visits.offer.visible: visits.offer.shut()
				elif card and card.visible: card.shut()
				else: panels.shut()
			KEY_SPACE:
				if get_viewport().gui_get_focus_owner() is BaseButton: pass
				elif big and card.visible: _buy(card.k, Panels.buy_count(game.rules, card.k))
				elif big and plaque.visible: _lead()
				else: _do("buy", -1)
			KEY_1: if icons.raid.visible: _toggle("raid")
			KEY_2: if icons.yard.visible: _toggle("yard")
			KEY_3: if icons.company.visible: _toggle("company")
			KEY_4: if icons.goals.visible: _toggle("goals")
			KEY_5: _toggle("settings")
			KEY_T: if big and watching.is_empty() and talker > 0: _ask(talker)
			KEY_E: if big and watching.is_empty(): visits.press(true)
			KEY_F11: if big: _do("set", ["full", not game.settings.full])


# ---- doing things

func _do(what: String, arg: Variant) -> void:
	if what == "sound": sound.say(arg); return
	if not watching.is_empty() and what != "quit": return
	game.touch(); var r := game.rules
	match what:
		"buy":
			var k: int = int(r.best_buy().k) if int(arg) < 0 else int(arg)
			var raised := k >= 0 and r.lv[k] == 0
			if k >= 0 and game.buy(k, Panels.buy_count(r, k)):
				sound.say("build" if raised else "coin")
				world.set_yard(_owned())
				if k < world.stations.size(): world.strike(world.slot(k) + Vector2(0, -26))
				var line := game.discover(k); if line != "" and game.goal_now().is_empty(): said = line; said_until = Time.get_ticks_msec() / 1000.0 + 9.0
				panels.refresh()
		"shifts":
			var got := game.take_shifts(); slow = 1.0; if got.count == 0: return
			sound.say("coin"); if not big: return
			var at := shifts.get_global_rect(); _float("+" + Kit.cash(got.supplies), _to_world(at.get_center() - Vector2(0, 44)))
			if game.settings.motion: coins.fly(at.get_center(), purse.position + Vector2(22, 34), mini(18, 7 + 3 * int(got.count))); get_tree().create_timer(0.7).timeout.connect(sound.say.bind("coin"))
		"ask": _ask(int(arg))
		"role": game.set_role(int(arg)); sound.say("tick"); if big: vista.banner.show_mark(Pal.CLOAKS[game.me.cloak], game.first.maker.classes[game.me.role].emblem)
		"show": _show_card(int(arg))
		"rebuild":
			if game.renew(int(arg)): sound.say("rebuild"); panels.shut(); world.set_yard(0); world.set_yard(_owned()); shown = r.bank; _save(); if game.feature("perks").can_spend(): opener = "yard"; panels.open("perks")
		"raid": var e: Dictionary = game.feature("raid").start(); if not e.is_empty(): _save(); _show_raid(e, false)
		"pattern": game.patterns[int(arg[0])] = arg[1]; panels.open(panels.kind); _save()
		"set":
			var had: Variant = game.settings[arg[0]]; game.settings[arg[0]] = arg[1]
			if arg[0] in ["size", "strip"]:
				if arg[1] != had and not _resize(): game.settings[arg[0]] = had
				return
			sound.levels(); sound.say("tick")
			if big and arg[0] != "full": _apply()
			else: _window(); _apply()
			if panels.kind == "settings": panels.open("settings")
			_save()
		"screen": var n := DisplayServer.get_screen_count(); var was: int = game.settings.screen; game.settings.screen = (get_window().current_screen + 1) % n; if not _resize(): game.settings.screen = was
		"skip": game.skip += float(arg); var a := game.visit(); panels.shut(); _returned(a)
		"ready": var raid: Raid = game.feature("raid"); for b in Raid.BARS: raid.lv[b] += raid.short(b)        # playtest
			
		"watch": var e: Dictionary = game.road[int(arg)]; panels.shut(); _show_raid(e, true)
		"quit": _quit()
		"leave":
			if game.save(): inside = false; get_tree().reload_current_scene()
			else: OS.alert(game.first.ui.not_saved, NAME)


## Start again in the new shape, but only once everything is safely on disk.
func _resize() -> bool:
	if front: return false
	return game.save() and get_tree().reload_current_scene() == OK


func _folded() -> bool: return not big and game.settings.folded


var pending := {}
func _returned(a: Dictionary) -> void:
	if not watching.is_empty(): return
	if game.unseen >= 0 and a.get("hours", 0.0) > 0.25: pending = a.duplicate(true)        # what you came back to can wait until the job is done
	if game.unseen >= 0 and big and get_window().mode == Window.MODE_MINIMIZED: return        # it waits until you can see it
	if game.unseen >= 0: _show_raid(game.road[-1], false); _save(); return
	if not a.is_empty() and a.hours > 0.5: while game.crew < 11 and game.crew_due(true): _arrivals(true)
	if not a.is_empty() and a.hours > 6.0 and game.crew > 0: (func() -> void: if not _moment("week_away" if a.hours > 120.0 else "first_night") and a.hours > 120.0: _moment("first_night")).call_deferred()
	if not a.is_empty() and a.hours > 0.25 and a.supplies > 0: opener = "away"; panels.open("away", a); _icons()
	_save()


func _show_raid(e: Dictionary, again: bool) -> void:
	if not watching.is_empty(): return
	if again and _folded(): game.settings.folded = false; _apply()
	panels.shut(false); watching = {entry = e, again = again}; var fade := create_tween(); fade.tween_property(bar_row, "modulate:a", 0.0, 0.6); fade.tween_callback(bar_row.hide)        # the raid has the screen to itself, and no button is in the way of a click
	arrived = true; if card: card.shut(); speech.visible = false
	if _folded(): _scene_done(); return
	sound.scene(true)
	if big: vista.set_road(game.road.find(e)); vista.cam_to = 0.0
	var stage := mini(10, 4 + int(e.star) * 2); world.set_week(game.week_info(e.n), e.n, 1.0, stage); world.bags_left = 0 if again else maxi(0, Raid.BAGS - int(e.bags)); world.play_raid(game.week_info(e.n), e.n, int(e.star))


func _caption(title: String, line: String) -> void:
	if cap_tween: cap_tween.kill()
	cap_title.text = title; cap_line.text = line
	cap_tween = create_tween(); cap_tween.tween_property(caption, "modulate:a", 1.0, 0.4); cap_tween.tween_interval(2.4 if line == "" else 3.6); cap_tween.tween_property(caption, "modulate:a", 0.0, 0.7)


func _scene_done() -> void:
	var w := watching
	if not w.again: opener = "lit"; panels.open("lit", w.entry); await panels.closed; game.unseen = -1
	var fade := create_tween(); fade.tween_property(pic, "modulate", Color(0, 0, 0, 1), 0.6); await fade.finished
	world.end_raid(); watching = {}; tag.visible = false; tag_text.add_theme_font_size_override("font_size", 13 if big else 12); mouse_default_cursor_shape = CURSOR_ARROW; _week(); sound.scene(false)
	if big: vista.set_road(game.road.size())
	_save(); bar_row.show(); create_tween().tween_property(bar_row, "modulate:a", 1.0, 0.6); create_tween().tween_property(pic, "modulate", Color.WHITE, 0.9)
	if game.unseen < 0 and not pending.is_empty(): var rep := pending; pending = {}; _returned(rep)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: _quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_FOCUS_OUT: slow = 1.0


## Says so if it did not work, once.
var unsaved := false
func _save() -> void:
	if game.save(): unsaved = false
	elif not unsaved: unsaved = true; said = game.first.ui.not_saved; said_until = Time.get_ticks_msec() / 1000.0 + 30.0


var asked := false
func _quit() -> void:
	if game and not front and (inside or not big) and not game.save() and not asked: asked = true; OS.alert(game.first.ui.not_saved, NAME); return        # a second try closes all the same
	get_tree().quit()
