extends Node
## Pictures of the improvements, and choosing them with a real mouse: check.sh shot_improve --save=user://shot.json   (add --strip for the strip)
var main: Node; var tag := ""; var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(name_: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/i%s%s.png" % [tag, name_])
func click(c: Control) -> void:
	var at: Vector2 = c.get_global_rect().get_center(); var v := InputEventMouseMotion.new(); v.position = at * main.K; v.global_position = v.position; Input.parse_input_event(v); await get_tree().process_frame
	for down in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at * main.K; e.global_position = e.position; Input.parse_input_event(e); await get_tree().process_frame
	await get_tree().process_frame
func options(of: Node) -> Array: return of.find_children("*", "Improve.Pick", true, false) + of.find_children("*", "VBoxContainer", true, false).filter(func(x: Node) -> bool: return x is Improve.Pick and x.is_visible_in_tree())
func asks() -> Array: return main.panels.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and b.text == Improve.data.ui.choose)
func inside(c: Control) -> bool: return Rect2(0, 0, main.W, main._tall()).encloses(c.get_global_rect())
func _ready() -> void:
	for f in ["user://shot.json", "user://shot.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	DirAccess.make_dir_recursive_absolute("res://shots"); var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = "user://shot.json"; g.start(); g.begin({name = "Rowan", company = "The Long Watch", trade = 2, skin = 3, hair = 4, tint = 5, hat = 0, beard = 0, cloak = 7, flame = 1})
	g.settings.strip = "--strip" in OS.get_cmdline_user_args(); g.crew = 11; g.rules.renewals = 1; for k in 8: g.rules.lv[k] = [107, 80, 61, 50, 41, 31, 25, 7][k]
	g.rules.best = 7; g.yard_high = 7; g.rules.bank = 3e7; g.rules.life = 1e8; for q: Dictionary in g.first.goals: g.met.append(q.id)
	g.told.append("rebuild"); var f: Improve = g.feature("improve"); f.choose(0, 0, 1); f.choose(0, 1, 0); f.choose(0, 2, 1); f.choose(1, 0, 0); f.choose(1, 1, 1); f.choose(2, 0, 1); g.boosts(); f.last[3] = [1, 0, 0]; f.last[4] = [0, 0, 0]; g.save()
	main = load("res://main.tscn").instantiate(); main.slot = 0; main.inside = true; add_child(main); await wait(2.0); g = main.game; f = g.feature("improve"); if not main.big: tag = "strip_"
	main._toggle("yard"); await wait(0.8); await snap("4_yard"); ok(asks().size() == 5, "a line for each station that waits: %d" % asks().size()); await click(asks()[0]); await wait(0.6)
	if main.big:
		ok(main.card.visible and main.card.k == 6 and not main.panels.visible and main.card.pick.visible and inside(main.card), "the line opens the card of that station"); await snap("1_card")
		var was := g.rules.price(6); await click(main.card.pick.get_child(1)); ok(f.picks[6][0] == 0 and g.rules.price(6) < was and not main.card.pick.visible and main.card.have.visible, "a click chooses"); await wait(0.2); await snap("1b_chosen")
		main._show_card(3); await wait(0.6); ok(inside(main.card) and main.card.pick.t == 0, "one choice at a time"); await snap("2_card_again"); await click(main.card.pick.get_child(2)); ok(f.picks[3][0] == 1 and main.card.pick.visible and main.card.pick.t == 1, "then the next one"); await click(main.card.pick.get_child(2)); ok(f.picks[3][1] == -1, "too quick a second click chooses nothing"); await wait(0.6); await click(main.card.pick.get_child(2)); ok(f.picks[3][1] == 1 and not main.card.pick.visible, "a calm one does")
		g.rules.lv[2] = 24; f.picks[2] = [-1, -1, -1]; g.rules.bank = 1e9; main._show_card(2); await wait(0.5); var at: Vector2 = main.card.one.get_global_rect().get_center(); await click(main.card.one); ok(g.rules.lv[2] == 25 and main.card.pick.visible, "level 25 brings a choice"); ok(not main.card.pick.get_global_rect().has_point(at), "and it does not appear under the mouse"); await wait(0.3); await snap("2b_level_25")
		main._show_card(0); await wait(0.5); await snap("3_done"); for k in 8: g.rules.lv[k] = maxi(g.rules.lv[k], 100); main._show_card(k); await wait(0.15); ok(inside(main.card), "the card of station %d fits" % k)
		main.card.shut(); main._toggle("yard"); await wait(0.5)
	else:
		var p: Array = options(main.panels); ok(p.size() == 1 and not main.panels.get_global_rect().size.y > main._tall(), "the strip chooses in the list"); await wait(0.3); await snap("5_yard_open"); await click(p[0].get_child(2)); ok(f.picks[6][0] == 1, "with a click")
	var link: Button = main.panels.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and b.text.begins_with("Same"))[0]; await click(link); ok(f.picks[4][0] == 0 and f.count(true) == 0, "all as last time"); await wait(0.3); await snap("5_again"); ok(inside(main.panels), "the panel fits")
	main.panels.shut(); main._do("skip", 9 * 3600.0); await wait(0.7); await snap("6_away"); print("RESULT %d checks, %d failed" % [n, bad]); print("DONE"); get_tree().quit()
