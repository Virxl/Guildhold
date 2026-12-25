class_name GuildHome extends HBoxContainer
## The first tab of the Clan page, everything about the clan at a glance: this week's raid, the three clan tasks, the notice, the weekly chest and what has happened lately.

const GAP := 12.0
var page: GuildPage; var u: Dictionary; var raid: RaidBlock; var cards: Array[Task] = []; var more: Button; var notice: Notice; var chest: Chest; var log_: GuildLog


func setup(p: GuildPage, z: Vector2) -> void:
	page = p; u = p.u; add_theme_constant_override("separation", int(GAP)); var side := clampf(z.x * 0.31, 290.0, 400.0); var w := z.x - side - GAP; var low := clampf((z.y - 26.0 - GAP) * 0.47, 176.0, 214.0); var v := Kit.col(0); v.custom_minimum_size = Vector2(w, z.y); add_child(v)
	raid = RaidBlock.new(p, Vector2(w, z.y - low - 26.0 - GAP)); v.add_child(raid); v.add_child(Kit.gap(0, int(GAP) - 4))
	var h := Kit.row(8); h.custom_minimum_size.y = 26; h.tooltip_text = u.goal_tip; v.add_child(h); h.add_child(GuildBits.middle(Kit.text(u.tasks, 17, Pal.CREAM, "bold"))); h.add_child(Kit.push()); more = Kit.button("", "go", 14); more.custom_minimum_size.y = 26; for s in ["normal", "hover", "pressed"]: more.add_theme_stylebox_override(s, Kit.body("go", s).pad(12, 1))
	more.pressed.connect(collect); h.add_child(more); v.add_child(Kit.gap(0, 4)); var row := Kit.row(10); v.add_child(row)
	for i in int(GuildState.num.goals_at_once): var c := Task.new(self, i, Vector2(floorf((w - 20.0) / 3.0), low)); cards.append(c); row.add_child(c)
	v = Kit.col(int(GAP)); v.custom_minimum_size = Vector2(side, z.y); add_child(v); notice = Notice.new(p); v.add_child(notice); chest = Chest.new(p); v.add_child(chest); log_ = GuildLog.new(p, u.lately, u.quiet); var box := GuildBits.pane(log_, 14, 9); box.size_flags_vertical = SIZE_EXPAND_FILL; box.clip_contents = true; v.add_child(box)


func collect() -> void: page.panels.wants.emit("guild_collect", null); page.refresh()
func refresh(first := false) -> void:
	raid.refresh(first); notice.refresh(); chest.refresh(first); log_.refresh(first); var shown := 0
	for c in cards: c.refresh(first); shown += int(c.pays.visible)
	var n := page.guild.waiting.size() - shown; more.visible = n > 0
	if n > 0: var sum: float = page.guild.waiting.reduce(func(x: float, m: Dictionary) -> float: return x + page.guild.goal_gold(m.minutes), 0.0); var s := "%s: +%s" % [u.waiting if n == 1 else u.waiting_many % n, Kit.cash(sum)]; if more.text != s: more.text = s
## Where a task is done.
static func lead(p: GuildPage, kind: String) -> void:
	match kind:
		"donate": p.turn("hall")
		"supply", "hit": p.panels.wants.emit("page", "raid")
		"upgrade": p.panels.wants.emit("page", "yard")
		"craft": p.panels.wants.emit("page", "gear")
		"goal": p.panels.wants.emit("page", "goals")


## This week's raid: the boss, how far it is, what you have given, and the way there.
class RaidBlock extends Control:
	var page: GuildPage; var raid: Raid; var was := ""; var bars: Array = []; var line: Label; var gave: Label; var left: Label; var boost: Label; var go: Button; var blood: Blood; var high := 0.0; var wide := 0.0
	func _init(p: GuildPage, z: Vector2) -> void: page = p; raid = p.game.feature("raid"); wide = z.x; high = floorf(z.y); custom_minimum_size = Vector2(z.x, high); clip_contents = true; mouse_filter = MOUSE_FILTER_PASS
	func _phase(g: GuildState) -> String: return str(g.raid.stage) if not g.raid.is_empty() else "wait" if g.next_raid(page.guild.now()) > 0.0 else "pick"
	func _build(g: GuildState, how: String) -> void:
		for c in get_children(): remove_child(c); c.queue_free()
		bars.clear(); blood = null; var u := page.u; var n := int(g.last_raid.get("n", 0)) if how == "wait" else raid.target(); var tight := high < 190.0; var w := page.game.week_info(n); var foot := {prepare = 38.0, fight = 38.0}.get(how, 0.0) as float
		var pic := RaidPic.new(w, n, Vector2(wide, high), how == "wait", false, wide * 0.42, foot, RaidBits.people(raid), false); pic.moves = page.motion(); add_child(pic); pic.set_anchors_preset(PRESET_FULL_RECT); pic.put(1.0)
		var v := Kit.col(1 if tight else 3); v.position = Vector2(16, 9 if tight else 13); v.custom_minimum_size.x = wide * 0.62; v.mouse_filter = MOUSE_FILTER_IGNORE; add_child(v); v.add_child(RaidBits.shade(Kit.text(u.raid, 15, GuildBits.YOU, "bold"))); v.add_child(RaidBits.shade(Kit.text(u.raid_won % w.tower if how == "wait" else w.tower, 24 if tight else 30, Pal.CREAM, "serif")))
		line = RaidBits.shade(Kit.text("", 15 if tight else 16, Pal.CREAM, "bold")); v.add_child(line); gave = RaidBits.shade(Kit.text("", 14, Pal.CREAM)); v.add_child(gave); boost = RaidBits.shade(Kit.text("", 14, Pal.GOOD, "bold")); v.add_child(boost)
		left = Kit.text("", 14, Pal.CREAM); left.add_theme_stylebox_override("normal", Kit.flat(Color(Pal.DEEP, 0.84), 6, Color.TRANSPARENT, 9, 2)); add_child(left); left.grow_horizontal = GROW_DIRECTION_BEGIN; left.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT); left.offset_right = -10; left.offset_top = 10
		var may := g.officer(page.me()); go = Kit.button({pick = u.raid_pick_go if may else u.raid_see, prepare = u.raid_supplies_go, fight = u.raid_fight_go, wait = u.raid_won_go}[how], "go" if how in ["prepare", "fight"] or (how == "pick" and may) else "soft", 17); add_child(go); go.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT); go.offset_left = -188; go.offset_right = -14; go.offset_bottom = -12 - foot; go.offset_top = go.offset_bottom - 42; go.pressed.connect(func() -> void: page.panels.wants.emit("page", "raid"))
		if foot > 0.0:
			var h := Kit.row(12); add_child(h); h.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); h.offset_left = 14; h.offset_right = -14; h.offset_top = -34; h.offset_bottom = -10
			if how == "fight": blood = Blood.new(); GuildBits.wide(blood); h.add_child(blood)
			else: for b in GuildState.BARS: var x := GuildBits.Shares.new(24.0); GuildBits.wide(x); h.add_child(x); bars.append(x)
		var rim := Control.new(); rim.set_anchors_preset(PRESET_FULL_RECT); rim.mouse_filter = MOUSE_FILTER_IGNORE; add_child(rim); rim.draw.connect(func() -> void: var s := Kit.flat(Color(0, 0, 0, 0), 8, Color("8c7641")); s.draw_center = false; rim.draw_style_box(s, Rect2(Vector2.ZERO, rim.size)))
	func refresh(first := false) -> void:
		var g := page.guild.state(); var how := _phase(g); var key := str([how, g.raid.get("n", raid.target()), g.officer(page.me()), RaidBits.people(raid).size()]); var fresh := key != was; if fresh: was = key; _build(g, how)
		var u := page.u; var now := page.guild.now(); var x := ""; var mine := g.gave(page.me()); var full: bool = high >= 170.0
		match how:
			"pick": x = u.raid_pick if g.officer(page.me()) else u.raid_pick_wait
			"wait": x = u.raid_won_sub % Perks.about(g.next_raid(now)); mine = g.last_raid.get("gave", {}).get(page.me(), mine)
			"prepare":
				x = u.raid_supplies; var need := float(g.raid.need); for b in GuildState.BARS: var own := int(g.raid.parts[b].get(page.me(), 0)); var all := g.part(b); (bars[b] as GuildBits.Shares).put(own / need, (all - own) / need, "%s  %d / %d" % [GuildState.data.supplies[b].name, all, int(need)], first or fresh or not page.motion())
			"fight": x = u.raid_fight; blood.put(float(g.raid.hp) / float(g.raid.most), u.raid_health % ceili(100.0 * float(g.raid.hp) / float(g.raid.most)))
		GuildBits.say(line, x); left.visible = how != "wait"; GuildBits.say(left, u.raid_left % Perks.about(GuildState.week_left(now))); var did: bool = int(mine.supplies) + int(mine.attacks) > 0; gave.visible = did or how == "fight"; var n := raid.hits() if how == "fight" else 0
		GuildBits.say(gave, (u.raid_hit if n == 1 else u.raid_hits % n if n > 0 else u.raid_hits_none % Game.span(ceilf(raid.next_hit()))) if how == "fight" and (n > 0 or not did or not full) else u.raid_you % [mine.supplies, mine.attacks]); boost.visible = g.raid_bonus() > 0.0; GuildBits.say(boost, u.raid_boost % roundi(g.raid_bonus() * 100.0))


## The health of the boss.
class Blood extends Control:
	var v := 1.0; var says := ""
	func _init() -> void: custom_minimum_size.y = 24; mouse_filter = MOUSE_FILTER_IGNORE
	func put(x: float, s: String) -> void: x = snappedf(x, 0.001); if x != v or s != says: v = x; says = s; queue_redraw()
	func _draw() -> void:
		draw_style_box(Kit.flat(Pal.DEEP, 7, Color("c79a45")), Rect2(Vector2.ZERO, size)); var w := size.x - 6.0; if v > 0.0: draw_style_box(Kit.flat(Color("c23a3f"), 4), Rect2(3, 3, maxf(4.0, w * v), size.y - 6)); draw_rect(Rect2(5, 4, maxf(0.0, w * v - 4), (size.y - 6) * 0.34), Color(1, 1, 1, 0.18))
		var f := Kit.sans(true); draw_string_outline(f, Vector2(0, size.y / 2 + 5), says, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, 5, Color("1a0a10", 0.85)); draw_string(f, Vector2(0, size.y / 2 + 5), says, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Pal.CREAM)


## One clan task: what to do, how far everybody is, what it gives each helper and the clan, and the way to it. When it is done, the reward.
class Task extends PanelContainer:
	var tab: GuildHome; var i := 0; var z := Vector2.ZERO; var kind := ""; var says: Label; var bar: GuildBits.Shares; var gold: Label; var token: Label; var bonus: Label; var pays: Button; var go: Button; var over: Label; var medal: PageBits.Medal; var version := -1
	func _init(of: GuildHome, n: int, size_: Vector2) -> void: tab = of; i = n; z = size_; custom_minimum_size = z; mouse_filter = MOUSE_FILTER_PASS; clip_contents = true
	func _build(g: Dictionary) -> void:
		for c in get_children(): remove_child(c); c.queue_free()
		kind = g.kind; var u := tab.u; var tight := z.y < 200.0; add_theme_stylebox_override("panel", PageBits.lit(12, 8 if tight else 11)); var v := Kit.col(0); add_child(v); var h := Kit.row(9); h.custom_minimum_size.y = 36 if tight else 40; v.add_child(h); medal = PageBits.Medal.new(GuildState.data.goals[kind].icon, 32.0 if tight else 36.0); h.add_child(medal); says = Kit.wrap("", 15, Pal.CREAM, "bold"); says.add_theme_constant_override("line_spacing", -3); h.add_child(GuildBits.middle(says))
		v.add_child(Kit.gap(0, 3 if tight else 8)); bar = GuildBits.Shares.new(20.0); v.add_child(bar); v.add_child(Kit.gap(0, 3 if tight else 9)); h = Kit.row(5); v.add_child(h); h.add_child(Kit.Coin.new(16)); gold = Kit.text("", 15, GuildBits.YOU, "bold"); h.add_child(gold); h.add_child(Kit.gap(6)); h.add_child(GuildBits.Token.new(16)); token = Kit.text("", 15, GuildBits.COIN, "bold"); h.add_child(token)
		bonus = Kit.wrap("", 14, Pal.GOOD); bonus.add_theme_constant_override("line_spacing", -3); v.add_child(bonus); v.add_child(PageBits.down()); var foot := Kit.col(0); foot.custom_minimum_size.y = 34; foot.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(foot)
		pays = Kit.button(u.collect, "go", 15); pays.custom_minimum_size.y = 34; pays.pressed.connect(tab.collect); foot.add_child(pays); over = PageBits.centred(Kit.text("", 14, Pal.MUTED)); foot.add_child(over); go = Kit.button(u.goal_go.get(kind, ""), "soft", 14); go.custom_minimum_size.y = 32; go.pressed.connect(func() -> void: GuildHome.lead(tab.page, kind)); foot.add_child(go); PageBits.through(v)
	func refresh(first := false) -> void:
		var p := tab.page; var s := p.guild.state(); if i >= s.goals.size(): return
		var g: Dictionary = s.goals[i]; var fresh: bool = g.kind != kind; if fresh: _build(g)
		var u := tab.u; var done: bool = g.done > 0.0; var due := done and p.guild.waiting.any(func(m: Dictionary) -> bool: return m.kind == kind and absf(float(m.at) - float(g.done)) < 2.0); GuildBits.say(gold, Kit.num(p.guild.goal_gold())); pays.visible = due; over.visible = not due and (done or go.text == ""); go.visible = not done and go.text != ""
		if done and not due: GuildBits.say(over, u.goal_next % Game.span(ceilf(maxf(0.0, float(GuildState.num.goal_rest) - (p.guild.now() - float(g.done))))))
		elif not done: GuildBits.say(over, "")
		if version == s.version and not fresh and not first: return
		version = s.version; var n := float(g.need); var mine := int(g.by.get(p.me(), 0)); var all := GuildState.total(g.by); GuildBits.say(says, GuildState.data.goals[kind].says % int(n) if not done else str(u.goal_done)); bar.put(mine / n, (all - mine) / n, u.of % [all, int(n)], fresh or first or not p.motion()); var num := GuildState.num; var k: String = g.bonus; GuildBits.say(token, "%d" % (int(num.coins.goal) + (int(num.bonus.coins) if k == "coins" else 0)))
		GuildBits.say(bonus, "" if k == "" else GuildState.data.bonus[k] % (int(num.bonus.supplies) * (int(s.raid.size) if not s.raid.is_empty() else s.recent(p.guild.now())) if k == "supplies" else int(num.bonus[k]))); medal.tint(Pal.GOOD if done else PageBits.GOLD); modulate = Color(0.84, 0.86, 0.93) if done and not due else Color.WHITE
		var who: Array = g.by.keys().filter(func(x: String) -> bool: return s.members.has(x)); who.sort_custom(func(a: String, b: String) -> bool: return int(g.by[a]) > int(g.by[b])); tooltip_text = "%s\n%s\n%s" % [GuildState.data.goals[kind].says % int(n), u.goal_tip, u.nobody if who.is_empty() else u.helped + "\n" + "\n".join(who.slice(0, 8).map(func(x: String) -> String: return "%s: %s" % [u.you if x == p.me() else s.members[x].name, Kit.num(int(g.by[x]))]))]


## What the leader or an officer wants everybody to know. They can change it right here.
class Notice extends PanelContainer:
	var page: GuildPage; var was := "-"; var writing := false; var field: LineEdit; var by: Label
	func _init(p: GuildPage) -> void: page = p; add_theme_stylebox_override("panel", Kit.flat(Color("2b3a68"), 8, Pal.GOLD_D, 14, 9)); mouse_filter = MOUSE_FILTER_PASS
	func _build(g: GuildState, may: bool) -> void:
		for c in get_children(): remove_child(c); c.queue_free()
		var u := page.u; by = null; visible = may or not g.notice.is_empty(); var v := Kit.col(3); add_child(v)
		if writing:
			field = GuildBits.field(int(GuildState.num.notice), u.notice_hint, 15, 36.0); field.text = g.notice.get("text", ""); v.add_child(field); v.add_child(Kit.gap(0, 3)); var h := Kit.row(8); v.add_child(h); h.add_child(Kit.push())
			for q: Array in [[u.cancel, "soft", func() -> void: _write(false)], [u.save, "go", _save]]: var b := Kit.button(q[0], q[1], 14); b.custom_minimum_size = Vector2(80, 32); b.pressed.connect(q[2]); h.add_child(b)
			field.text_submitted.connect(func(_s: String) -> void: _save()); field.grab_focus.call_deferred(); field.set_deferred("caret_column", field.text.length()); return
		var h := Kit.row(8); v.add_child(h); h.add_child(GuildBits.middle(Kit.text(u.notice, 14, GuildBits.YOU, "bold"))); if not g.notice.is_empty(): by = RaidBits.short(Kit.text("", 14, Pal.MUTED)); h.add_child(GuildBits.middle(GuildBits.wide(by)))
		else: h.add_child(Kit.push())
		if may: var b := Kit.link(u.notice_change if not g.notice.is_empty() else u.notice_write); b.size_flags_horizontal = SIZE_SHRINK_END; b.pressed.connect(_write.bind(true)); h.add_child(b)
		if not g.notice.is_empty(): var t := Kit.wrap(g.notice.text, 15, Pal.CREAM); t.max_lines_visible = 4; t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; t.tooltip_text = g.notice.text; t.mouse_filter = MOUSE_FILTER_PASS; v.add_child(t)
	func _write(on: bool) -> void: writing = on; was = "-"; refresh()
	func _save() -> void: if page.ask("edit", {notice = field.text}): _write(false)
	func refresh() -> void:
		var g := page.guild.state(); var may := g.officer(page.me()); if not may: writing = false
		var key := str([g.notice, may, writing]); if key != was and not (writing and was != "-" and field and is_instance_valid(field)): was = key; _build(g, may)
		if by: GuildBits.say(by, page.u.notice_by % [g.notice.name, GuildBits.ago(g.notice.at, page.guild.now()).to_lower()])


## The weekly chest: a bar with a chest at each step.
class Chest extends PanelContainer:
	var page: GuildPage; var count: Label; var line: Label; var open_: Button; var road: Road
	func _init(p: GuildPage) -> void:
		page = p; var u := p.u; add_theme_stylebox_override("panel", Kit.flat(Pal.PANEL, 8, Pal.LINE, 14, 9)); mouse_filter = MOUSE_FILTER_PASS; var v := Kit.col(4); add_child(v); var h := Kit.row(8); v.add_child(h); h.add_child(Kit.text(u.chest, 16, Pal.CREAM, "bold")); h.add_child(Kit.push()); count = GuildBits.middle(Kit.text("", 14, Pal.MUTED, "bold")); h.add_child(count)
		road = Road.new(p); v.add_child(road); var foot := Kit.row(8); foot.custom_minimum_size.y = 32; v.add_child(foot); line = RaidBits.short(Kit.text("", 14, Pal.MUTED)); foot.add_child(GuildBits.middle(GuildBits.wide(line))); open_ = Kit.button(u.chest_open, "go", 15); open_.custom_minimum_size = Vector2(110, 32); open_.pressed.connect(func() -> void: if page.ask("chest"): page.panels.wants.emit("sound", "bag"); page.refresh()); foot.add_child(open_)
	func refresh(first := false) -> void:
		var g := page.guild.state(); var u := page.u; var steps: Array = GuildState.num.chest; var n := int(g.chest.n); var due := g.chests(page.me()); var last := int(steps[-1].need); GuildBits.say(count, u.chest_count % [mini(n, last), last]); open_.visible = due > 0; road.put(n, g.chest_steps(), due, first or not page.motion())
		GuildBits.say(line, u.chest_none if int(g.members[page.me()].week_points) < 1 else u.chest_sub if g.chest_steps() < steps.size() or due > 0 else "%s. %s" % [u.chest_all, u.chest_new])


class Road extends Control:
	var page: GuildPage; var n := 0.0; var to := 0.0; var got := 0; var due := 0; var t := 0.0
	func _init(p: GuildPage) -> void: page = p; custom_minimum_size.y = 54; mouse_filter = MOUSE_FILTER_PASS; set_process(false)
	func put(x: int, steps: int, wait: int, now: bool) -> void:
		if x == to and steps == got and wait == due and not now: return
		to = x; got = steps; due = wait; if now: n = x
		set_process(page.motion() and (n != to or due > 0)); queue_redraw()
	func _process(d: float) -> void: t += d; n = lerpf(n, to, 1.0 - exp(-d * 6.0)); if absf(n - to) < 0.02: n = to; set_process(due > 0)
	func _notification(what: int) -> void: if what == NOTIFICATION_PROCESS: queue_redraw()
	func _at(k: int) -> float: return (size.x - 36.0) * float(GuildState.num.chest[k].need) / float(GuildState.num.chest[-1].need) + 16.0
	func _get_tooltip(at: Vector2) -> String:
		var k := 0; for i in GuildState.num.chest.size(): if absf(at.x - _at(i)) < absf(at.x - _at(k)): k = i
		var c: Dictionary = GuildState.num.chest[k]; return page.u.chest_tip % [k + 1, int(c.need), int(GuildState.num.chest_raid), Kit.cash(page.guild.goal_gold(c.minutes)), int(c.mats), int(c.coins)]
	func _draw() -> void:
		var last := float(GuildState.num.chest[-1].need); var y := 20.0; PageBits.bar(self, Rect2(0, y - 5, size.x, 11), (minf(n, last) / last) * (size.x - 36.0 + 16.0) / size.x if n < last else 1.0, GuildBits.YOU)
		for k in GuildState.num.chest.size():
			var m := Vector2(_at(k), y); var full: bool = k < got; var wait: bool = full and k >= got - due; if wait: var g := 0.7 + 0.3 * sin(t * 4.0); draw_texture_rect(Pal.glow_tex(), Rect2(m - Vector2(34, 34), Vector2(68, 68)), false, Color(1.0, 0.8, 0.4, g))
			_chest(m, Color.WHITE if wait or not full else Color(0.55, 0.58, 0.66), full and not wait); var s := "%d" % int(GuildState.num.chest[k].need); draw_string(Kit.sans(true), Vector2(m.x - 20, 52), s, HORIZONTAL_ALIGNMENT_CENTER, 40, 14, Pal.EMBER if wait else Pal.GOOD if full else Pal.MUTED)
	func _chest(m: Vector2, tint: Color, open: bool) -> void:
		var wood := Color("a86a34") * tint; var dark := Color("6b3f1c") * tint; var gold := Color("f2c65c") * tint; draw_style_box(Kit.flat(Color(0.03, 0.05, 0.1, 0.9), 6), Rect2(m - Vector2(17, 15), Vector2(34, 30)))
		var lid := Kit.flat(wood.lightened(0.08), 5, gold); lid.corner_radius_bottom_left = 0; lid.corner_radius_bottom_right = 0; draw_style_box(lid, Rect2(m + Vector2(-14, -12 if not open else -14), Vector2(28, 10 if not open else 6))); draw_style_box(Kit.flat(wood, 2, gold), Rect2(m + Vector2(-14, -2), Vector2(28, 14))); draw_rect(Rect2(m + Vector2(-13, 6), Vector2(26, 1.5)), dark)
		if open: draw_rect(Rect2(m + Vector2(-12, -8), Vector2(24, 6)), dark); draw_polyline(PackedVector2Array([m + Vector2(-5, 4), m + Vector2(-1, 8), m + Vector2(7, -1)]), Pal.GOOD, 2.6, true)
		else: draw_style_box(Kit.flat(gold, 2), Rect2(m + Vector2(-3.5, -4), Vector2(7, 8)))
