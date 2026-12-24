extends "res://dev/winhands.gd"
## Plays one scene of the Steam trailer in the real game, with a pointer you can see:
## godot --path . --write-movie <folder>/x.png --fixed-fps 60 --resolution 1920x1080 res://dev/trailer.tscn -- --offscreen --save=user://trailer.json --window=1920x1080 scene=fight
## It prints CUT <first frame> <last frame> for the part to keep. Record one scene at a time: three at once crashed the graphics driver. rest=<ms> pauses after every frame.
var g: Game; var over: CanvasLayer; var hand: Node2D; var at := Vector2(700, 420); var words: Label; var plate: Control; var from := 0; var scene := "fight"; var rest := 0
const SAY := {fight = "Fight giant bosses", start = "Start with one treasure chest", grow = "Build a whole town", bosses = "Pick a new boss every week", win = "Bring it down", gear = "Craft your equipment", rank = "Prestige to grow faster"}


func _process(_d: float) -> void: if rest > 0: OS.delay_msec(rest)        # the graphics card gets a breather
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("scene="): scene = a.trim_prefix("scene=")
		if a.begins_with("rest="): rest = int(a.trim_prefix("rest="))
	seed(7)
	if scene == "end": await _end(); get_tree().quit(); return
	g = Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = "user://trailer.json"; g.reset(); g.made = true; g.me.name = "Wren"; g.me.role = 2 if scene in ["fight", "win"] else 1; g.me.hat = 1; g.me.cloak = 6; g.me.hair = 4; g.met.append("grown"); g.clicks = 900; g.shifts_worked = 30; for q: Dictionary in g.first.goals: g.met.append(q.id)
	var r := g.rules; var many := 1 if scene == "start" else 5 if scene == "grow" else 20
	for k in many: r.lv[k] = [125, 120, 110, 105, 100, 95, 90, 80, 75, 70, 65, 55, 50, 45, 40, 30, 25, 20, 10, 5][k] if many == 20 else 25
	r.best = many - 1; g.yard_high = many - 1; r.life = 4e19 if many == 20 else 5e3; r.charges = 0.0; g.settings.motion = true; g.settings.music_vol = 0; g.settings.sound_vol = 55; g.settings.hush = false
	if scene == "start": r.lv[0] = 3
	else:
		var gl: Guild = g.feature("guild"); gl.create("Iron Wolves", 3, 1); var s := gl.state(); var raid: Raid = g.feature("raid"); raid.lv.assign([152, 134, 138]); s.renown = GuildState.renown_for(15) if many == 20 else 0; s.raid_week = -1
		if many == 20:
			var arm: Armory = g.feature("armory"); for q: Dictionary in Armory.all: if q.tier <= 4: arm.own[q.id] = arm.own.get(q.id, 1)
			arm.wear_best(); for m: String in Armory.mats: arm.give(m, 60)
			for i in 5: s.won[str(i)] = 1; g.road.append({n = i, star = 1, cash = 1e7, bags = 4, at = g.now() - 9000.0 * (6 - i), first = true, part = 1.0, drops = [], roll = 5})
		g.week_n = 5
		if scene in ["fight", "win", "gear", "rank"]:
			print("START ", raid.start(5)); for b in 3: s._bring(gl.link.me, b, 9999, g.now())
			s.raid.hp = s.raid.most * (0.62 if scene == "fight" else 0.004 if scene == "win" else 0.4); s.raid.quarters = 1 if scene == "fight" else 3 if scene == "win" else 2
			s.members[gl.link.me].hits = 10
	g.boosts(); r.rate(); r.bank = r.rate() * 9000.0 if many == 20 else 40.0 if scene == "start" else 1e6
	g.save(); (load("res://main.gd") as GDScript).set("inside", true); await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; g = main.game
	AudioServer.set_bus_mute(0, false); _overlay(); await wait(1.6); await call("_" + scene); print("PHASE ", g.feature("raid").phase()); get_tree().quit()


# ---- what lies over the game, in pixels: the pointer and the line of text

func _overlay() -> void:
	over = CanvasLayer.new(); over.layer = 90; over.scale = Vector2.ONE / main.K; get_parent().add_child(over); hand = Node2D.new(); hand.draw.connect(func() -> void:
		var p := PackedVector2Array([Vector2(0, 0), Vector2(0, 34), Vector2(8, 27), Vector2(14, 41), Vector2(20, 38), Vector2(14, 25), Vector2(25, 24)]); var s := p.duplicate(); for i in s.size(): s[i] += Vector2(3, 4)
		hand.draw_colored_polygon(s, Color(0, 0, 0, 0.35)); hand.draw_colored_polygon(p, Color("fff6df")); p.append(p[0]); hand.draw_polyline(p, Color("141a36"), 3.0, true)); over.add_child(hand); hand.position = at
func say_() -> void:
	from = Engine.get_frames_drawn(); var z := Vector2(1920, 1080); plate = Control.new(); plate.mouse_filter = Control.MOUSE_FILTER_IGNORE; over.add_child(plate); over.move_child(plate, 0)
	words = Label.new(); words.text = SAY[scene]; words.mouse_filter = Control.MOUSE_FILTER_IGNORE; words.add_theme_font_override("font", Kit.serif()); words.add_theme_font_size_override("font_size", 62); words.add_theme_color_override("font_color", Color("ffe9b0"))
	var w := Kit.serif().get_string_size(SAY[scene], HORIZONTAL_ALIGNMENT_LEFT, -1, 62).x; var r := Rect2(z.x / 2 - w / 2 - 56, z.y - 142, w + 112, 104); plate.draw.connect(func() -> void: var b := StyleBoxFlat.new(); b.bg_color = Color(0.043, 0.07, 0.19, 0.93); b.set_corner_radius_all(14); b.set_border_width_all(3); b.border_color = Color("c98a2b"); b.shadow_color = Color(0, 0, 0, 0.4); b.shadow_size = 14; plate.draw_style_box(b, r))
	words.position = r.position; words.size = r.size; words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; plate.add_child(words); plate.modulate.a = 0.0; plate.position.y = 40
	var t := create_tween().set_parallel(); t.tween_property(plate, "modulate:a", 1.0, 0.35); t.tween_property(plate, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
func cut() -> void: print("CUT %d %d" % [from, Engine.get_frames_drawn()])
func to(p: Vector2, s := 0.35) -> void:        # in the units of the game
	var a := at; var b: Vector2 = p * main.K; var t := 0.0
	while t < s:
		t += get_process_delta_time(); at = a.lerp(b, smoothstep(0.0, 1.0, minf(1.0, t / s))); hand.position = at; var v := InputEventMouseMotion.new(); v.position = at; v.global_position = at; Input.parse_input_event(v); await get_tree().process_frame
func tap(p: Vector2, s := 0.35) -> void:
	if s > 0.0: await to(p, s)
	create_tween().tween_property(hand, "scale", Vector2.ONE, 0.18).from(Vector2.ONE * 0.8); await click(p)
func all(of: Variant) -> Array: return box().find_children("*", "", true, false).filter(func(c: Node) -> bool: return is_instance_of(c, of) and (c as Control).is_visible_in_tree())


# ---- the scenes

func _fight() -> void:
	main._go("raid"); await wait(0.9); var b := _hit(); at = (mid(b) + Vector2(160, -120)) * main.K; hand.position = at; say_(); await tap(mid(b), 0.3)
	for i in 5: await wait(0.55); await tap(mid(b), 0.0)
	await wait(0.6); cut()
func _hit() -> Control: var f: RaidFight = all(RaidFight)[0]; return f.hit
func _start() -> void:
	main._go("yard"); await wait(0.6); var chest: Vector2 = main._to_ui(main.world.slot(0) + Vector2(-6, -18)); at = (chest + Vector2(150, -100)) * main.K; hand.position = at; say_(); await tap(chest, 0.3)
	for i in 6: await wait(0.13); await tap(chest, 0.0)
	g.rules.bank = 9e5
	for k in [1, 2, 3]: var c: Control = shop().cards["s%d" % k]; await tap(mid(c), 0.42); g.rules.bank = 9e6; await wait(0.22)
	await wait(0.5); cut()
func _grow() -> void:
	g.settings.shop = false; main._layout(); main._icons(); hand.visible = false; await wait(0.8); say_(); await wait(0.25)
	for k in range(5, 20): g.rules.bank = g.rules.price(k) * 2.4; main._do("buy", [k, 1]); await wait(0.19)
	await wait(1.0); cut()
func _bosses() -> void:
	main._go("raid"); await wait(0.9); var p := all(RaidBoard.Poster); at = mid(p[2]) * main.K; hand.position = at; say_()
	for k in [4, 8, 11, 5]: await tap(mid(p[k]), 0.26); await wait(0.36)
	await wait(0.2); cut()
func _win() -> void:        # the film after the last attack; which part to keep is decided by the cut
	main._go("raid"); await wait(0.9); var b := _hit(); await tap(mid(b), 0.3); hand.visible = false; await wait(0.8); var show_: RaidShow = main.world.show_; print("SHOW ", show_ != null)
	while show_ and is_instance_valid(show_) and show_.clock < 10.0: await get_tree().process_frame
	say_(); await wait(15.0); cut()
func _gear() -> void:
	main._go("gear"); await wait(0.8); at = Vector2(900, 500); hand.position = at; say_()
	for s in ["weapon", "armor", "ring"]:
		var t := all(GearPage.Tab).filter(func(x: GearPage.Tab) -> bool: return x.slot_ == s)
		if GearPage.slot != s: await tap(mid(t[0]), 0.28); await wait(0.15)
		var c := all(GearPage.Card).filter(func(x: GearPage.Card) -> bool: return x.state == "craft"); print("CRAFT ", s, " ", c.size()); if c.is_empty(): continue
		await tap(Vector2(mid(c[0]).x, c[0].get_global_rect().end.y - 24), 0.3); await wait(0.5)
	await wait(0.3); cut()
func _rank() -> void:
	main._go("yard"); await wait(0.7); hand.visible = false; main._do("rebuild", 0); await wait(0.75); say_(); await wait(3.6); cut()


func _end() -> void:
	over = CanvasLayer.new(); get_parent().add_child.call_deferred(over); await get_tree().process_frame; get_window().size = Vector2i(1920, 1080); get_window().content_scale_size = Vector2i(1920, 1080)
	var pic := func(f: String, r: Rect2) -> TextureRect: var i := Image.load_from_file("res://../steam/" + f); i.generate_mipmaps(); var t := TextureRect.new(); t.texture = ImageTexture.create_from_image(i); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; t.position = r.position; t.size = r.size; over.add_child(t); return t
	var back: TextureRect = pic.call("trailer_back.png", Rect2(0, 0, 1920, 1080)); back.pivot_offset = Vector2(960, 760); create_tween().tween_property(back, "scale", Vector2.ONE * 1.05, 6.0)
	var logo: TextureRect = pic.call("library_logo.png", Rect2(90, 60, 940, 529)); logo.pivot_offset = logo.size / 2; logo.modulate.a = 0.0; await wait(0.5); from = Engine.get_frames_drawn(); var t := create_tween().set_parallel(); t.tween_property(logo, "modulate:a", 1.0, 0.4); t.tween_property(logo, "scale", Vector2.ONE, 0.6).from(Vector2.ONE * 1.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await wait(5.2); cut()
