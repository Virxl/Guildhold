class_name GuildFind extends HBoxContainer
## The first thing you see without a clan: the clans of other players, a field to search them, and beside it who has invited you and whom you have asked.
## Everything here comes from the link. Without online play there is nothing, and the page says so and leads to a clan of your own.

var page: GuildPage; var link: GuildLink; var u: Dictionary; var field: LineEdit; var hold: VBoxContainer; var side: VBoxContainer; var was := ""; var found: Array = []; var asked_for := false; var z := Vector2.ZERO


func setup(p: GuildPage, room: Vector2) -> void:
	page = p; link = p.guild.link; u = p.u; z = room; add_theme_constant_override("separation", 12); custom_minimum_size.y = z.y; var w := clampf(z.x * 0.29, 270.0, 360.0); var v := Kit.col(10); v.custom_minimum_size.x = z.x - w - 12.0; add_child(v)
	var h := Kit.row(8); v.add_child(h); field = GuildBits.field(int(GuildState.num.name_length), u.find_field, 16, 42.0); field.text_submitted.connect(func(_s: String) -> void: look()); h.add_child(field); var b := Kit.button(u.find_go, "soft", 16); b.custom_minimum_size = Vector2(110, 42); b.pressed.connect(look); h.add_child(b); hold = Kit.col(8); hold.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(hold)
	side = Kit.col(12); side.custom_minimum_size.x = w; add_child(side); link.changed.connect(_more); look()


func look() -> void: found = link.search(GuildState.clean(field.text)); was = ""; if is_inside_tree(): refresh()
func _more() -> void: if is_inside_tree() and not is_queued_for_deletion(): look.call_deferred()
func refresh(_first := false) -> void:
	var calls := link.invitations(); var mine := link.requests(); var s := str([found, calls, mine, link.online()]); if s == was: return
	was = s; for v: Control in [hold, side]: for c in v.get_children(): v.remove_child(c); c.queue_free()
	if found.is_empty(): _none()
	else:
		var v := Kit.col(8); hold.add_child(GuildBits.scroll(page.panels, v)); var asked := mine.map(func(c: Dictionary) -> String: return c.id)
		for c: Dictionary in found: v.add_child(Clan.new(self, c, c.id in asked))
	_list(u.invites, u.invites_none, calls, true); _list(u.requests, u.requests_none, mine, false)


## Nothing to show: why, and what you can do now.
func _none() -> void:
	var wall := GuildForm.Wall.new(Vector2(10, 10)); wall.size_flags_vertical = SIZE_EXPAND_FILL; hold.add_child(wall); var v := Kit.col(8); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.set_anchors_and_offsets_preset(PRESET_FULL_RECT); v.offset_left = 30; v.offset_right = -30; wall.add_child(v); var on := link.online(); var g := page.game.me; var tall := z.y < 430.0
	v.add_child(GuildCrest.new(Vector2(70, 100) if tall else Vector2(104, 150), GuildCrest.COLOURS[0], [2, 3, 0][clampi(g.role, 0, 2)], page.motion())); v.add_child(Kit.gap(0, 2)); v.add_child(PageBits.centred(RaidBits.shade(Kit.text(u.find_none if on else u.find_lost_title if link is OnlineGuild else u.find_offline_title, 26, Pal.CREAM, "serif")))); if not on: v.add_child(PageBits.centred(RaidBits.shade(Kit.wrap(u.find_lost if link is OnlineGuild else u.find_offline, 16)))); v.add_child(PageBits.centred(RaidBits.shade(Kit.wrap(u.find_offline_sub, 15, Pal.MUTED))))
	v.add_child(Kit.gap(0, 6)); var b := Kit.button(u.find_create, "go", 18); b.custom_minimum_size = Vector2(260, 48); b.size_flags_horizontal = SIZE_SHRINK_CENTER; b.pressed.connect(page.turn.bind("create")); v.add_child(b)


func _list(title: String, none: String, all: Array, call_: bool) -> void:
	var v := Kit.col(8); var box := GuildBits.pane(v, 14, 11); box.size_flags_vertical = SIZE_EXPAND_FILL; side.add_child(box); v.add_child(Kit.text(title, 16, Pal.CREAM, "bold")); if all.is_empty(): v.add_child(Kit.wrap(none, 14, Pal.FAINT)); return
	var list := Kit.col(10); v.add_child(GuildBits.scroll(page.panels, list))
	for c: Dictionary in all:
		var h := Kit.row(10); list.add_child(h); h.add_child(GuildCrest.new(Vector2(28, 40), int(c.colour), int(c.crest), false, str(c.get("pattern", "")))); h.add_child(GuildBits.wide(GuildBits.pair(RaidBits.short(Kit.text(c.name, 15, Pal.CREAM, "bold")), RaidBits.short(Kit.text(u.invited_by % c.get("by", "") if call_ else u.asked, 14, Pal.MUTED)))))
		if not call_: _small(h, u.take_back, "soft", "cancel", c.id); continue
		h = Kit.row(8); list.add_child(h); for q: Array in [[u.refuse, "soft", "refuse"], [u.take, "go", "join"]]: GuildBits.wide(_small(h, q[0], q[1], q[2], c.id))
func _small(to: Control, s: String, kind: String, op: String, id: String) -> Button: var b := Kit.button(s, kind, 14); b.custom_minimum_size.y = 32; GuildBits.middle(b); b.pressed.connect(ask.bind(op, id)); to.add_child(b); return b
func ask(op: String, id: String) -> void:
	page.ask(op, {id = id}); if page.guild.has(): page.refresh()
	else: look()


## One clan: its banner, how large it is, what it says about itself, and the button to join.
class Clan extends PanelContainer:
	func _init(of: GuildFind, c: Dictionary, asked: bool) -> void:
		var u := of.u; add_theme_stylebox_override("panel", PageBits.lit(12, 8)); mouse_filter = MOUSE_FILTER_PASS; var h := Kit.row(14); add_child(h); h.add_child(GuildCrest.new(Vector2(42, 60), int(c.colour), int(c.crest), false, str(c.get("pattern", "")))); var v := Kit.col(0); h.add_child(GuildBits.middle(GuildBits.wide(v))); var entry := str(c.entry) if str(c.entry) in GuildState.ENTRY else "closed"
		v.add_child(RaidBits.short(Kit.text(c.name, 18, Pal.CREAM, "serif"))); var a := Kit.row(12); v.add_child(a); a.add_child(Kit.text(u.level % int(c.level), 14, GuildBits.YOU, "bold")); a.add_child(Kit.text(u.count % [int(c.members), int(c.get("room", GuildState.num.members))], 14, Pal.CREAM)); a.add_child(Kit.text(u.find_doors[entry], 14, Pal.GOOD if entry == "open" else Pal.MUTED)); if str(c.get("about", "")) != "": v.add_child(RaidBits.short(Kit.text(c.about, 14, Pal.MUTED)))
		var full: bool = int(c.members) >= int(c.get("room", GuildState.num.members)); if entry == "closed" and not asked: return
		if asked: h.add_child(GuildBits.middle(Kit.text(u.asked, 14, Pal.MUTED))); of._small(h, u.take_back, "soft", "cancel", c.id).custom_minimum_size = Vector2(112, 38); return
		var b := of._small(h, u.find_full if full else u.join if entry == "open" else u.ask, "wait" if full else "go" if entry == "open" else "soft", "join" if entry == "open" else "ask", c.id); b.custom_minimum_size = Vector2(112, 38); b.disabled = full
