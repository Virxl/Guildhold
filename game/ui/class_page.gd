class_name ClassPage
## Pick another class at any time. Opened by clicking your face in the bar.

static func build(game: Game, panels: Panels) -> void:
	var w: Dictionary = Hud.words.class_page; panels._head(w.title, w.sub); panels.custom_minimum_size.x = 780.0; var grid := PageBits.Tiles.new(3, 262.0, 12.0); var all: Array[Control] = []; panels.body.add_child(grid)
	for i in 3:
		var c: Dictionary = game.first.maker.classes[i]; var on: bool = game.me.role == i; var b := Button.new(); b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; Kit.card(b, on)
		var v := Kit.col(0); v.add_child(PageBits.Medal.new("e:" + str(c.emblem), 78.0, Color("f3c98a") if on else PageBits.GOLD)); v.add_child(Kit.gap(0, 10)); v.add_child(PageBits.centred(Kit.text(c.name, 24, Pal.CREAM, "serif"))); v.add_child(Kit.gap(0, 10))
		for s: String in [c.raid, c.daily]: v.add_child(PageBits.centred(Kit.wrap(s, 15, Pal.CREAM.darkened(0.06)))); v.add_child(Kit.gap(0, 3))
		v.add_child(PageBits.down()); v.add_child(PageBits.mark(w.on, true) if on else PageBits.mark(w.pick)); PageBits.fill(b, v)
		b.pressed.connect(func() -> void: panels.wants.emit("role", i); panels.shut()); all.append(b)
	grid.put(all)
