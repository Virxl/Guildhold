class_name RaidPanel extends VBoxContainer
## The Raid page: the boss you are getting ready for, all of them in a list, or one you have beaten before. Raid.view says which.
## Everything fits the room there is without scrolling. The page is built again only when it is about something else; all other changes happen in place.

const COLUMNS := 4

var raid: Raid
var panels: Panels
var game: Game
var u: Dictionary
var stale := false
var was := []
var room := Vector2.ZERO        # what the page may take up
var small := false              # the strip has less height
var hero: RaidBits.Hero


func _init(r: Raid, p: Panels) -> void:
	raid = r; panels = p; game = r.game; u = r.words.ui; room = p.page - Vector2(0, 18 if p.fixed != Vector2.ZERO else 0); small = room.y < 600.0; add_theme_constant_override("separation", 12 if not small else 8); custom_minimum_size.x = room.x; size_flags_horizontal = SIZE_EXPAND_FILL
	if game.road.is_empty() and game.week_n == 0: raid.view = Raid.NEXT        # nothing to look back on yet
	_top()
	if raid.view == Raid.ALL: _all()
	elif raid.view >= 0: _old(raid.view)
	else: _next()
	was = _now(); panels.live.append(_check)


## What the page is about. When this changes it is built again, once.
func _now() -> Array: return [raid.view, raid.target(), raid.star(raid.target()), game.week_n, raid.open()]
func _check() -> void: if not stale and was != _now(): stale = true; panels.open.call_deferred("raid")
func _look(at: int) -> void: panels.wants.emit("sound", "page"); raid.look(at, panels)


const HEAD := 36.0
func _top() -> void:
	var h := Kit.row(28); h.custom_minimum_size.y = HEAD; add_child(h)
	if game.week_n == 0: h.add_child(Kit.text(u.first, 26, Pal.CREAM, "serif"))
	else:
		var a := RaidBits.Tab.new(u.next, raid.view == Raid.NEXT); a.pressed.connect(_look.bind(Raid.NEXT)); h.add_child(a)
		var b := RaidBits.Tab.new(u.back if raid.view >= 0 else u.all, raid.view != Raid.NEXT); b.pressed.connect(_look.bind(Raid.ALL)); h.add_child(b)
		if raid.view == Raid.NEXT: panels.live.append(func() -> void: b.put(raid.easy().any(func(n: int) -> bool: return raid.ready(n))))
	h.add_child(Kit.push()); if raid.view == Raid.ALL: _count(h)
	if panels.fixed == Vector2.ZERO: var x := Kit.Icon.new("close", "Close"); x.pressed.connect(panels.shut); h.add_child(x)


# ---- the next raid

func _next() -> void:
	var n := raid.target(); var gap := float(get_theme_constant("separation")); var go_h := 64.0 if not small else 50.0; var ask_h := (76.0 if not small else 62.0) if n < 24 or raid.aim >= 0 else 0.0
	var left := room.y - HEAD - go_h - ask_h - gap * (4.0 if ask_h > 0.0 else 3.0); var card_h := clampf(left * (0.435 if not small else 0.45), 144.0, 236.0); hero = RaidBits.Hero.new(raid, n, Vector2(room.x, clampf(floorf(left - card_h), 150.0, room.x * 0.46))); add_child(hero); panels.live.append(hero.refresh)
	var h := Kit.row(int(gap) + 2); add_child(h); for b in Raid.BARS: var c := RaidBits.Card.new(raid, b, n, floorf(card_h)); c.buy.bought.connect(_train.bind(c)); c.refresh(true); h.add_child(c); panels.live.append(c.refresh)
	var go := RaidBits.Go.new(u.start, go_h); go.pressed.connect(func() -> void: panels.wants.emit("raid", null)); go.put(raid.ready(), _missing(), game.settings.motion, true); add_child(go); panels.live.append(func() -> void: go.put(raid.ready(), _missing(), game.settings.motion))
	if raid.aim >= 0: _going_back(ask_h); return
	if ask_h == 0.0: return
	var ask := RaidBits.Ask.new(game, u.how, ask_h); add_child(ask); ask.put(game.page()); panels.live.append(func() -> void: ask.put(game.page()))
	ask.chose.connect(func(c: String) -> void: game.touch(); game.patterns[n % 12] = c; panels.wants.emit("sound", "tick"); ask.put(game.page()); game.save())


## You chose an older target: the way back to the new one.
func _going_back(tall: float) -> void:
	var p := PanelContainer.new(); p.custom_minimum_size.y = tall; p.add_theme_stylebox_override("panel", Kit.flat(Color("141b31"), 5, Color("33426f"), 16, 8)); add_child(p); var h := Kit.row(14); h.set_anchors_preset(PRESET_FULL_RECT); var hold := Control.new(); hold.add_child(h); p.add_child(hold); var n := raid.aim
	var l := Kit.wrap(u.going_back % [_lower(game.week_info(n).tower), u.star_name[raid.stars_of(n)]], 16); l.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(l); var b := Kit.button(u.instead % _lower(game.week_info(game.week_n).tower), "soft", 15); b.custom_minimum_size.y = 40; b.size_flags_vertical = SIZE_SHRINK_CENTER; b.pressed.connect(_choose.bind(-1)); h.add_child(b)


func _train(c: RaidBits.Card) -> void:
	game.touch(); var many := raid.buy_count(c.b); var had := raid.have(c.b)
	if raid.met(c.b) or not raid.train(c.b, many): return
	c.pop(raid.have(c.b) - had); hero.pop(); panels.wants.emit("sound", "coin"); if raid.met(c.b): panels.wants.emit("sound", "goal")
	panels.refresh()


func _missing() -> String:
	if not raid.open(): return u.small % Raid.FROM_CREW
	if raid.rest() > 0.0 and range(Raid.BARS).all(func(b: int) -> bool: return raid.met(b)): return u.rest % Game.span(raid.rest())
	var out := []
	for b in Raid.BARS: var x := raid.need(raid.target(), b) - raid.have(b); if x > 0: out.append("%d %s" % [x, raid.words.bars[b].one if x == 1 else raid.words.bars[b].name])
	return u.ready if out.is_empty() else u.missing[out.size() - 1] % out


static func _lower(s: String) -> String: return "the " + s.trim_prefix("The ")
func _choose(n: int) -> void: raid.choose(n); game.touch(); _look(Raid.NEXT)


# ---- all of them

func _count(h: Control) -> void:
	var rounds := game.week_n / 12 + 1; if raid.round_ < 0 or raid.round_ >= rounds: raid.round_ = rounds - 1
	var from := raid.round_ * 12
	if rounds > 1:
		for d: int in [-1, 1]:
			var a := Kit.Arrow.new(d); a.size_flags_vertical = SIZE_SHRINK_CENTER; a.disabled = raid.round_ + d < 0 or raid.round_ + d >= rounds; a.modulate.a = 0.35 if a.disabled else 1.0; a.pressed.connect(func() -> void: raid.round_ += d; _look(Raid.ALL)); h.add_child(a)
			if d < 0: h.add_child(Kit.text(u.round % [raid.round_ + 1, rounds], 16))
	var s := Kit.row(8); s.add_child(RaidBits.one_star(22.0)); s.add_child(Kit.text(u.won % [range(from, from + 12).reduce(func(a: int, n: int) -> int: return a + raid.stars_of(n), 0), 12 * Raid.STARS], 17, Pal.CREAM, "bold")); h.add_child(s)


func _all() -> void:
	var from := raid.round_ * 12; var gap := 12.0 if not small else 8.0; var g := GridContainer.new(); g.columns = COLUMNS; for s in ["h_separation", "v_separation"]: g.add_theme_constant_override(s, int(gap))
	add_child(g); var rows := 12 / COLUMNS; var z := Vector2(floorf((room.x - gap * (COLUMNS - 1)) / COLUMNS), 0); z.y = minf(floorf((room.y - HEAD - get_theme_constant("separation") - gap * (rows - 1)) / rows), z.x * 1.1)
	for n in range(from, from + 12):
		var w := game.week_info(n); var known := n <= game.week_n; var c := RaidBits.Cell.new(w, n, raid.stars_of(n), w.tower if known or n >= 12 else u.unknown, known, n == game.week_n, z); g.add_child(c)
		c.tooltip_text = ("%s, %s" % [w.tower, w.town]) if known else u.unknown_tip
		if known: c.pressed.connect(func() -> void: if n == game.week_n: _choose(-1) else: _look(n))
		if n == game.week_n: c.put(u.here, true)
		elif c.all: c.put(u.all_done)
		elif known: panels.live.append(func() -> void: c.put(u.full if raid.ready(n) else u.percent % mini(99, int(raid.share(n) * 100.0)), raid.ready(n)))


# ---- one you have beaten before

func _old(n: int) -> void:
	var gap := float(get_theme_constant("separation")); var more := raid.star(n) <= Raid.STARS; var go_h := 58.0 if not small else 46.0; var left := room.y - HEAD - go_h - gap * 3.0; var low := clampf(left * 0.44, 156.0, 330.0); var w := game.week_info(n)
	hero = RaidBits.Hero.new(raid, n, Vector2(room.x, clampf(floorf(left - low), 150.0, room.x * 0.46))); add_child(hero); panels.live.append(hero.refresh); var h := Kit.row(int(gap) + 2); h.custom_minimum_size.y = low; add_child(h)
	var t := Kit.col(8 if not small else 4); t.add_child(Kit.text(u.story, 18, Pal.CREAM, "serif")); for s: String in [w.homecoming, w.clue]: if s != "": t.add_child(Kit.wrap(s, 16, Pal.CREAM, "serif"))
	var p := game.page_of(n, 1.0)
	if not p.is_empty(): t.add_child(Kit.gap(0, 2)); t.add_child(Kit.rule()); t.add_child(Kit.gap(0, 2)); panels._page(p, t, game.story.ui.book)
	if n == 11: t.add_child(Kit.gap(0, 2)); panels._closing(t, false)
	var a := _box(h, 2.0); a.add_child(panels._scroll(t, low - 28.0))
	if more: var v := Kit.col(4); _box(h, 1.0).add_child(v); for b in Raid.BARS: var bar := RaidBits.Tell.new(raid, b, n); bar.refresh(true); v.add_child(bar); panels.live.append(bar.refresh)
	var row := Kit.row(int(gap)); add_child(row); if more: var go := Kit.button(u.choose_star % u.star_name[raid.stars_of(n)], "go", 20 if not small else 17); go.pressed.connect(_choose.bind(n)); go.size_flags_horizontal = SIZE_EXPAND_FILL; row.add_child(go)
	var at := -1; for i in game.road.size(): if int(game.road[i].n) == n: at = i
	if at >= 0:
		var again := Kit.button(u.watch, "soft", 16); again.custom_minimum_size.x = 200; again.size_flags_horizontal = SIZE_FILL if more else SIZE_EXPAND_FILL
		again.pressed.connect(func() -> void: panels.wants.emit("watch", at)); row.add_child(again)
	for b: Button in row.get_children(): b.custom_minimum_size.y = go_h


func _box(h: Control, part: float) -> PanelContainer: var p := PanelContainer.new(); p.size_flags_horizontal = SIZE_EXPAND_FILL; p.size_flags_stretch_ratio = part; p.add_theme_stylebox_override("panel", Kit.flat(Color("1a2138"), 5, Color("46557d"), 18, 14)); h.add_child(p); return p
