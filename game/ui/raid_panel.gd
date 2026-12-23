class_name RaidPanel extends VBoxContainer
## The Raid panel: the target you are getting ready for, the list of all of them, or one you have robbed before. Raid.view says which.

const WIDE := 492.0
const COLUMNS := 3

var raid: Raid
var panels: Panels
var game: Game
var u: Dictionary
var stale := false
var was := []


func _init(r: Raid, p: Panels) -> void:
	raid = r; panels = p; game = r.game; u = r.words.ui; add_theme_constant_override("separation", 14); custom_minimum_size.x = WIDE; p.custom_minimum_size.x = WIDE + 48.0; size_flags_horizontal = SIZE_EXPAND_FILL
	if game.road.is_empty() and game.week_n == 0: raid.view = Raid.NEXT        # nothing to look back on yet
	_top()
	if raid.view == Raid.ALL: _all()
	elif raid.view >= 0: _old(raid.view)
	else: _next()
	was = _now(); panels.live.append(_check)


## What the panel is about. When this changes it is built again, once.
func _now() -> Array: var p := game.page(); return [raid.view, raid.target(), raid.star(raid.target()), game.week_n, raid.open(), p.get("id", -1) if raid.view == Raid.NEXT and raid.aim < 0 else -1]
func _check() -> void: if not stale and was != _now(): stale = true; panels.open.call_deferred("raid")
func _look(at: int) -> void: panels.wants.emit("sound", "page"); raid.look(at, panels)


func _top() -> void:
	var h := Kit.row(28); add_child(h)
	if game.week_n == 0: h.add_child(Kit.text(u.first, 24, Pal.CREAM, "serif"))
	else:
		var a := RaidBits.Tab.new(u.next, raid.view == Raid.NEXT); a.pressed.connect(_look.bind(Raid.NEXT)); h.add_child(a)
		var b := RaidBits.Tab.new(u.back if raid.view >= 0 else u.all, raid.view != Raid.NEXT); b.pressed.connect(_look.bind(Raid.ALL)); h.add_child(b)
		if raid.view == Raid.NEXT: panels.live.append(func() -> void: b.put(raid.easy().any(func(n: int) -> bool: return raid.ready(n))))
	h.add_child(Kit.push()); var x := Kit.Icon.new("close", "Close"); x.pressed.connect(panels.shut); h.add_child(x)


## The target with its name and stars, and what the next star here brings.
func _poster(n: int) -> void:
	var w := game.week_info(n); var got := raid.stars_of(n); var more := got < Raid.STARS; var box := PanelContainer.new(); box.add_theme_stylebox_override("panel", Kit.flat(Color("1d1410"), 4, Color("6f5643"), 1, 1)); add_child(box); var v := Kit.col(0); box.add_child(v)
	var pic := RaidBits.Pic.new(w, n, Vector2(WIDE - 2, 138), not more, false, 208.0); v.add_child(pic); if more: panels.live.append(func() -> void: pic.put(raid.share(n)))
	var t := Kit.col(0); t.position = Vector2(18, 16); t.mouse_filter = MOUSE_FILTER_IGNORE; pic.add_child(t); t.add_child(RaidBits.shade(Kit.text(w.town, 15, Pal.MUTED))); t.add_child(RaidBits.shade(Kit.text(w.tower, 26, Pal.CREAM, "serif"))); t.add_child(Kit.gap(0, 10))
	var s := RaidBits.Stars.new(got, 10.0, more); s.size_flags_horizontal = SIZE_SHRINK_BEGIN; t.add_child(s); t.add_child(Kit.gap(0, 4)); t.add_child(RaidBits.shade(Kit.text(u.for_star[got] if more else u.all_stars, 14, Pal.MUTED)))
	if not more: return
	var h := Kit.row(8); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(Kit.rule()); v.add_child(Kit.pad(h, 16, 8, 16, 8)); h.add_child(Kit.Bundle.new(0.62)); var cash := Kit.text("", 18, Pal.EMBER, "bold"); h.add_child(cash); h.add_child(Kit.gap(22)); h.add_child(_one_star()); h.add_child(Kit.text(u.income % roundi(Rules.TOOL_BONUS * 100), 16, Pal.CREAM, "bold"))
	panels.live.append(func() -> void: cash.text = u.cash % Kit.cash(raid.pay(n)))


func _one_star() -> Control: var c := Control.new(); c.custom_minimum_size = Vector2(20, 20); c.size_flags_vertical = SIZE_SHRINK_CENTER; c.mouse_filter = MOUSE_FILTER_IGNORE; c.draw.connect(func() -> void: c.draw_colored_polygon(Kit.star(c.size / 2 + Vector2(0, 1), 9.0, 0.46), RaidBits.GOLD)); return c


# ---- the next raid

func _next() -> void:
	var n := raid.target(); _poster(n); var v := Kit.col(10); add_child(v); var bars: Array[RaidBits.Bar] = []
	for b in Raid.BARS: var bar := RaidBits.Bar.new(raid, b, n); bar.buy.pressed.connect(_train.bind(bar)); bar.refresh(true); v.add_child(bar); bars.append(bar); panels.live.append(bar.refresh)
	var go := RaidBits.Go.new(u.start); go.pressed.connect(func() -> void: panels.wants.emit("raid", null)); add_child(Kit.pad(go, 0, 4, 0, 0)); panels.live.append(func() -> void: go.put(raid.ready(), _missing(), game.settings.motion))
	if raid.aim >= 0: var l := Kit.button(u.instead % _lower(game.week_info(game.week_n).tower), "quiet", 14); l.size_flags_horizontal = SIZE_SHRINK_CENTER; l.pressed.connect(_choose.bind(-1)); add_child(l); return
	var p := game.page()
	if not p.is_empty(): game.page_seen = maxi(game.page_seen, int(p.id)); add_child(Kit.rule()); panels._page(p, self)


func _train(bar: RaidBits.Bar) -> void:
	game.touch(); var many := bar.many
	if not raid.train(bar.b, many): return
	bar.pop(many); panels.wants.emit("sound", "coin"); if raid.met(bar.b): panels.wants.emit("sound", "goal")
	panels.refresh()


func _missing() -> String:
	if not raid.open(): return u.small % Raid.FROM_CREW
	var out := range(Raid.BARS).filter(func(b: int) -> bool: return not raid.met(b)).map(func(b: int) -> String: return raid.words.bars[b].name)
	return u.ready if out.is_empty() else u.missing[out.size() - 1] % out


static func _lower(s: String) -> String: return "the " + s.trim_prefix("The ") if s.begins_with("The ") else s
func _choose(n: int) -> void: raid.choose(n); game.touch(); _look(Raid.NEXT)


# ---- all of them

func _all() -> void:
	var rounds := game.week_n / 12 + 1; if raid.round_ < 0 or raid.round_ >= rounds: raid.round_ = rounds - 1
	var from := raid.round_ * 12; var h := Kit.row(8); add_child(h); h.add_child(_one_star()); h.add_child(Kit.text(u.won % [range(from, from + 12).reduce(func(a: int, n: int) -> int: return a + raid.stars_of(n), 0), 12 * Raid.STARS], 15, Pal.MUTED)); h.add_child(Kit.push())
	if rounds > 1:
		for d: int in [-1, 1]:
			var a := Kit.Arrow.new(d); a.disabled = raid.round_ + d < 0 or raid.round_ + d >= rounds; a.modulate.a = 0.35 if a.disabled else 1.0; a.pressed.connect(func() -> void: raid.round_ += d; _look(Raid.ALL)); h.add_child(a)
			if d < 0: h.add_child(Kit.text(u.round % [raid.round_ + 1, rounds], 15))
	var g := GridContainer.new(); g.columns = COLUMNS; for s in ["h_separation", "v_separation"]: g.add_theme_constant_override(s, 9)
	add_child(g)
	for n in range(from, from + 12):
		var w := game.week_info(n); var known := n <= game.week_n; var c := RaidBits.Cell.new(w, n, raid.stars_of(n), w.tower if known or n >= 12 else u.unknown, known, n == game.week_n, (WIDE - 9.0 * (COLUMNS - 1)) / COLUMNS); g.add_child(c)
		c.tooltip_text = ("%s, %s" % [w.tower, w.town]) if known else u.unknown_tip
		if known: c.pressed.connect(func() -> void: if n == game.week_n: _choose(-1) else: _look(n))
		if n == game.week_n: c.put(u.here)
		elif known: panels.live.append(func() -> void: c.put("" if n not in raid.easy() else (u.full if raid.ready(n) else u.almost)))


# ---- one you have robbed before

func _old(n: int) -> void:
	_poster(n); var w := game.week_info(n); var row := Kit.row(10)
	if raid.star(n) <= Raid.STARS:
		var h := Kit.row(22); add_child(h)
		for b in Raid.BARS: var bar := RaidBits.Bar.new(raid, b, n, true); bar.refresh(true); h.add_child(bar); panels.live.append(bar.refresh)
		var go := Kit.button(u.choose, "go", 16); go.pressed.connect(_choose.bind(n)); go.size_flags_horizontal = SIZE_EXPAND_FILL; row.add_child(go)
	var at := -1; for i in game.road.size(): if int(game.road[i].n) == n: at = i
	if at >= 0: var again := Kit.button(u.watch, "soft", 15); again.pressed.connect(func() -> void: panels.wants.emit("watch", at)); row.add_child(again)
	for b: Button in row.get_children(): b.custom_minimum_size.y = 44
	add_child(row); add_child(Kit.rule()); var t := Kit.col(8); t.add_child(Kit.text(u.story, 14, Pal.MUTED)); t.add_child(Kit.wrap(w.homecoming, 15, Pal.CREAM, "serif"))
	if w.clue != "": t.add_child(Kit.wrap(w.clue, 15, Pal.CREAM, "serif"))
	if n == 11: panels._closing(t, false)
	var p := game.page_of(n, 1.0); if not p.is_empty(): t.add_child(Kit.gap(0, 2)); panels._page(p, t, game.story.ui.book)
	add_child(panels._scroll(t, 216.0) if n == 11 else t)
