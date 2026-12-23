class_name RaidCard extends VBoxContainer
## The card after a raid: the gold it guarded, the star, the gold as it is counted, and what comes next.

const WIDE := 408.0


func _init(e: Dictionary, panels: Panels) -> void:
	var game := panels.game; var raid: Raid = game.feature("raid"); var u: Dictionary = raid.words.card; var w := game.week_info(e.n); var star := clampi(int(e.star), 1, Raid.STARS); var moves: bool = game.settings.motion; var last := int(e.n) == 11 and star == 1
	var wide := WIDE if not last else WIDE + 104.0; panels.custom_minimum_size.x = wide + 48.0; add_theme_constant_override("separation", 0); size_flags_horizontal = SIZE_EXPAND_FILL
	_mid(u.title, 32, Pal.CREAM, "serif"); _mid("%s, %s" % [w.tower, w.town], 15, Pal.MUTED); add_child(Kit.gap(0, 10 if not last else 8)); var pic: RaidPic = null
	if not last and not game.settings.strip:        # what it left behind
		var rim := PanelContainer.new(); rim.add_theme_stylebox_override("panel", Kit.flat(Color("111829"), 2, Color("8c7641"), 1, 1)); pic = RaidPic.new(w, e.n, Vector2(wide - 2, 122), true); rim.add_child(pic); add_child(rim); add_child(Kit.gap(0, 12))
	var stars := RaidBits.Stars.new(star, 24.0 if not last else 17.0); stars.size_flags_horizontal = SIZE_SHRINK_CENTER; add_child(stars); add_child(Kit.gap(0, 10 if not last else 4)); var won := _mid(u.star[star - 1], 15, RaidBits.GOLD, "bold"); add_child(Kit.gap(0, 12))
	var bags: float = e.cash * e.bags * Raid.BAG; var box := PanelContainer.new(); box.add_theme_stylebox_override("panel", Kit.flat(Color("111829"), 4, Color("46557d"), 14, 10)); add_child(box); var v := Kit.col(2); box.add_child(v)
	var h := Kit.row(12); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(Kit.Bundle.new()); var cash := Kit.text("+" + Kit.cash(e.cash + bags), 38, Pal.EMBER, "serif"); h.add_child(cash); v.add_child(h)
	var extra: Label = null; if int(e.bags) > 0: extra = _mid(u.bag % Kit.cash(bags) if int(e.bags) == 1 else u.bags % [int(e.bags), Kit.cash(bags)], 14, Pal.MUTED, "sans", v)
	var gain := _mid(raid.words.ui.income % roundi((pow(1.0 + Rules.TOOL_BONUS, clampi(int(e.get("won", 1)), 1, Raid.STARS)) - 1.0) * 100.0), 17, Pal.CREAM, "bold", v); add_child(Kit.gap(0, 14))
	if last: var t := Kit.col(6); panels._closing(t); add_child(panels._scroll(t, 272.0))
	elif star == 1:
		for s: String in [w.homecoming, w.clue]: if s != "": var l := Kit.wrap(s, 15, Pal.CREAM, "serif"); l.custom_minimum_size.x = wide; add_child(l); add_child(Kit.gap(0, 6))
	add_child(Kit.gap(0, 8)); var n := game.week_info(); var r := Kit.row(14); add_child(r); add_child(Kit.gap(0, 4)); var frame := PanelContainer.new(); frame.add_theme_stylebox_override("panel", Kit.flat(Color("111829"), 2, Color("8c7641"), 1, 1)); frame.add_child(RaidPic.new(n, game.week_n, Vector2(118, 60))); r.add_child(frame)
	var q := BoxContainer.new(); q.vertical = true; q.add_theme_constant_override("separation", 0); q.size_flags_vertical = SIZE_SHRINK_CENTER; q.add_child(Kit.text(u.next, 14, Pal.MUTED)); q.add_child(Kit.text(n.tower, 18, Pal.CREAM, "serif")); r.add_child(q); if last: frame.visible = false; r.alignment = BoxContainer.ALIGNMENT_CENTER; q.vertical = false; q.add_theme_constant_override("separation", 10)        # the end of the story needs the room
	if not moves: return
	for c: Control in [won, h, gain, r] + ([extra] if extra else []): c.modulate.a = 0.0
	if pic: pic.modulate = Color(3.0, 2.4, 1.6)
	cash.custom_minimum_size.x = cash.get_minimum_size().x; stars.grow = 0.0        # its place is kept, so that nothing moves while it counts
	var count := func(x: float) -> void: cash.text = "+" + Kit.cash(x)
	ready.connect(func() -> void:
		if pic: pic.create_tween().tween_property(pic, "modulate", Color.WHITE, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		var t := create_tween(); t.tween_interval(0.35); t.tween_callback(func() -> void: stars.pop(); panels.wants.emit("sound", "goal")); t.tween_property(won, "modulate:a", 1.0, 0.3); t.tween_interval(0.25); t.tween_property(h, "modulate:a", 1.0, 0.1)
		t.tween_method(count, 0.0, float(e.cash), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); t.tween_callback(func() -> void: panels.wants.emit("sound", "coin"))
		if extra: t.tween_property(extra, "modulate:a", 1.0, 0.2); t.tween_method(count, float(e.cash), e.cash + bags, 0.5); t.tween_callback(func() -> void: panels.wants.emit("sound", "coin"))
		t.tween_property(gain, "modulate:a", 1.0, 0.3); t.tween_property(r, "modulate:a", 1.0, 0.4))


func _mid(s: String, size_: int, c: Color, kind := "sans", box: Control = self) -> Label: var l := Kit.text(s, size_, c, kind); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; box.add_child(l); return l
