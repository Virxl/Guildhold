class_name GuildChat extends HBoxContainer
## The tab Chat of the Clan page: the last messages with what has happened between them, a field to write in, and beside them who is here and whom you have hidden.
## Every message is plain text in a Label, so nothing in it is ever read as formatting.

var page: GuildPage; var guild: Guild; var u: Dictionary; var list: VBoxContainer; var hold: ScrollContainer; var field: LineEdit; var send_: Button; var side: VBoxContainer; var empty: Label; var rows := {}; var version := -1; var minute := -1; var was := ""; var follow := true; var wide := 0.0; var quick := false


func setup(p: GuildPage, z: Vector2) -> void:
	page = p; guild = p.guild; u = p.u; add_theme_constant_override("separation", 12); custom_minimum_size.y = z.y; var w := clampf(z.x * 0.25, 230.0, 320.0); wide = z.x - w - 12.0; var v := Kit.col(8); v.custom_minimum_size.x = wide; add_child(v)
	list = Kit.col(0); var inner := Kit.col(8); inner.add_child(PageBits.down()); inner.size_flags_vertical = SIZE_EXPAND_FILL; empty = PageBits.centred(Kit.wrap("", 15, Pal.FAINT)); inner.add_child(empty); inner.add_child(list); hold = GuildBits.scroll(page.panels, inner); (hold.get_child(0) as Control).size_flags_vertical = SIZE_EXPAND_FILL
	var box := GuildBits.pane(hold, 12, 8); box.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(box); hold.get_v_scroll_bar().changed.connect(func() -> void: if follow: hold.scroll_vertical = int(hold.get_v_scroll_bar().max_value))
	hold.get_v_scroll_bar().value_changed.connect(func(x: float) -> void: var b := hold.get_v_scroll_bar(); follow = x >= b.max_value - b.page - 30.0)
	var h := Kit.row(8); v.add_child(h); field = GuildBits.field(int(GuildState.num.text), u.chat_hint, 16, 42.0); field.keep_editing_on_text_submit = true; field.text_submitted.connect(func(_s: String) -> void: _send()); h.add_child(field); send_ = Kit.button(u.chat_send, "wait", 16); send_.custom_minimum_size = Vector2(110, 42); send_.pressed.connect(_send); h.add_child(send_); field.text_changed.connect(func(_s: String) -> void: _paint())
	side = Kit.col(8); var q := GuildBits.pane(side, 14, 10); q.custom_minimum_size.x = w; q.clip_contents = true; add_child(q)


func _paint() -> void: var ok := GuildState.plain(field.text, 200) != ""; if ok != quick: quick = ok; Kit.paint(send_, "go" if ok else "wait")
func _send() -> void:
	if GuildState.plain(field.text, 200) == "": field.grab_focus(); return
	follow = true; if page.ask("say", {text = field.text}): field.text = ""; _paint(); page.refresh()
	field.grab_focus()


func refresh(first := false) -> void:
	guild.read(); var g := guild.state(); var at := int(page.guild.now() / 20.0); if g.version == version and at == minute and not first: return
	version = g.version; minute = at; var keep := {}; var i := 0; var before := {}; var all := guild.messages(); var talk := all.any(func(e: Dictionary) -> bool: return e.what == GuildState.SAY); empty.visible = not talk or page.alone(); GuildBits.say(empty, (u.chat_alone_on if guild.link.online() else u.chat_alone) if page.alone() else u.chat_empty)
	for e: Dictionary in all:
		var id := int(e.id); var joined: bool = not before.is_empty() and before.what == GuildState.SAY and e.what == GuildState.SAY and before.who == e.who and float(e.at) - float(before.at) < 300.0; var key := "%d %s" % [id, joined]        # several in a row by the same person stand under one name
		var r: Row = rows.get(key); if r == null: r = Row.new(self, e, joined); list.add_child(r)
		keep[key] = r; r.put(e); if r.get_index() != i: list.move_child(r, i)
		i += 1; before = e
	for key: String in rows: if not keep.has(key): list.remove_child(rows[key]); rows[key].queue_free()
	rows = keep; var here := _here(g); var s := str([here, guild.muted]); if s != was: was = s; _side(g, here)
func _here(g: GuildState) -> Array: var now := page.guild.now(); var all: Array = g.members.keys().filter(func(x: String) -> bool: return x == page.me() or now - float(g.members[x].seen) < 180.0); all.sort_custom(func(a: String, b: String) -> bool: return a == page.me() or (b != page.me() and str(g.members[a].name).naturalnocasecmp_to(g.members[b].name) < 0)); return all
func _side(g: GuildState, here: Array) -> void:
	for c in side.get_children(): side.remove_child(c); c.queue_free()
	var h := Kit.row(8); side.add_child(h); h.add_child(Kit.text(u.chat_here, 16, Pal.CREAM, "bold")); h.add_child(Kit.push()); h.add_child(Kit.text("%d" % here.size(), 16, Pal.GOOD, "bold")); var v := Kit.col(8); side.add_child(GuildBits.scroll(page.panels, v))
	for x: String in here: var m: Dictionary = g.members[x]; var r := Kit.row(9); r.add_child(GuildBits.face_of(guild, x, 32.0)); var n := RaidBits.short(Kit.text(m.name, 15, GuildBits.YOU if x == page.me() else Pal.CREAM)); r.add_child(GuildBits.middle(GuildBits.wide(n))); v.add_child(r)
	if guild.muted.is_empty(): return
	v.add_child(Kit.gap(0, 4)); v.add_child(Kit.text(u.chat_muted, 15, Pal.MUTED, "bold")); for x: String in guild.muted: var r := Kit.row(8); r.add_child(GuildBits.middle(GuildBits.wide(RaidBits.short(Kit.text(guild.muted[x], 14, Pal.MUTED))))); var b := Kit.button(u.chat_unmute, "soft", 14); b.custom_minimum_size.y = 28; b.pressed.connect(_mute.bind(x, false)); r.add_child(b); v.add_child(r)
func _mute(x: String, on: bool) -> void: guild.mute(x, on); version = -1; refresh()


## One message, or one line about something that has happened. What you can do about a message shows while the mouse is on it.
class Row extends PanelContainer:
	var tab: GuildChat; var when: Label; var does: HBoxContainer; var id := 0; var over := false
	func _init(of: GuildChat, e: Dictionary, joined: bool) -> void:
		tab = of; id = int(e.id); mouse_filter = MOUSE_FILTER_PASS; add_theme_stylebox_override("panel", Kit.flat(Color(0, 0, 0, 0), 6, Color.TRANSPARENT, 8, 1 if joined else 4)); var u := of.u; var g := of.guild.state(); when = Kit.text("", 14, Pal.FAINT)
		if e.what != GuildState.SAY:
			var h := Kit.row(10); h.alignment = BoxContainer.ALIGNMENT_CENTER; add_child(h); var l := Kit.text(GuildLog.line(of.page, e), 14, Pal.GOOD if e.what in ["won", "level", "chest"] else Pal.MUTED); h.add_child(l); h.add_child(when); return
		var h := Kit.row(10); add_child(h); var m: Dictionary = g.members.get(e.who, {}); if joined: h.add_child(Kit.gap(36)); when.visible = false
		else: var f := GuildBits.face_of(of.guild, e.who, 36.0); f.size_flags_vertical = SIZE_SHRINK_BEGIN; h.add_child(f)
		var v := Kit.col(0); h.add_child(GuildBits.middle(GuildBits.wide(v)))
		if not joined:
			var a := Kit.row(8); v.add_child(a); a.add_child(Kit.text(e.name, 15, GuildBits.YOU if e.who == of.page.me() else GuildBits.COIN, "bold")); var t := GuildBits.tag(e.rank); if t: a.add_child(t)
			var s := GuildBits.title(m); if s != "": a.add_child(GuildBits.middle(Kit.text(s, 14, Pal.MUTED)))
			a.add_child(GuildBits.middle(when))
		var says := Kit.wrap(e.text, 15, Pal.CREAM); says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(says); does = Kit.row(4); does.size_flags_vertical = SIZE_SHRINK_BEGIN; does.modulate.a = 0.0; h.add_child(does); var mine: bool = e.who == of.page.me()
		if not mine: var b := _small(u.chat_mute); b.tooltip_text = u.chat_mute_tip % e.name; b.pressed.connect(func() -> void: tab._mute(e.who, true))
		if mine or g.officer(of.page.me()): var b := GuildBits.Sure.new(u.chat_delete, u.chat_delete + "?", "quiet"); b.custom_minimum_size.y = 24; does.add_child(b); b.yes.connect(func() -> void: tab.page.ask("unsay", {id = id}); tab.version = -1; tab.refresh())
	func _small(s: String) -> Button: var b := Kit.button(s, "quiet", 14); b.custom_minimum_size.y = 24; does.add_child(b); return b
	func put(e: Dictionary) -> void: GuildBits.say(when, GuildBits.ago(e.at, tab.page.guild.now()))
	func _process(_d: float) -> void:
		if does == null: return
		var on := is_visible_in_tree() and get_global_rect().has_point(get_global_mouse_position()) and tab.hold.get_global_rect().has_point(get_global_mouse_position()); if on == over: return
		over = on; does.modulate.a = 1.0 if on else 0.0; add_theme_stylebox_override("panel", Kit.flat(Color(0.75, 0.84, 1.0, 0.06 if on else 0.0), 6, Color.TRANSPARENT, 8, get_theme_stylebox("panel").content_margin_top))
