extends Node
## Pictures of everything that comes by on the road: check.sh shot_events --save=user://shot.json
var main: Node
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/ev_%s.png" % n)
func _ready() -> void:
	for f in ["user://shot.json", "user://shot.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = "user://shot.json"; g.start(); g.begin({name = "Rowan", company = "The Long Watch", trade = 2, skin = 3, hair = 4, tint = 5, hat = 0, beard = 0, cloak = 7, flame = 1}); g.crew = 7; g.rules.best = 8; for i in 9: g.rules.lv[i] = 22 - i
	for q: Dictionary in g.first.goals: g.met.append(q.id)
	g.rules.bank = 3e5; g.rules.life = 1e6; g.clicks = 20; g.yard_high = 8; g.save()
	main = load("res://main.tscn").instantiate(); main.slot = -1; main.inside = true; add_child(main); await wait(1.0); main.talk_at = 9e12; main.talker = -1; g = main.game; var e: Events = g.feature("events"); e.open = 5000.0; main.speech.visible = false
	for k: String in e.data.kinds:
		g.told.append_array(["first_night"]); main.speech.visible = false; main.vista.set_talker(null); e.boost = {}; e._come(k); if k == "hand": e.now.who = 5
		await get_tree().process_frame; await get_tree().process_frame
		if k == "cart": await wait(4.0); await snap("cart_in")
		main.visits.visitor.position.x = Visitor.STOP.x; await wait(1.2); main.speech.visible = false; var at: Vector2 = main._to_ui(main.visits.visitor.position - Vector2(0, 20)); var mv := InputEventMouseMotion.new(); mv.position = at * main.K; mv.global_position = mv.position; Input.parse_input_event(mv); await wait(0.3); await snap(k)
		if e.asks(): main.visits.press(); await wait(0.5); await snap(k + "_ask")
		main.visits._take(1 if k == "trader" else 0); await wait(0.5); await snap(k + "_done"); await wait(0.5)
	e.boost = {}; e.away = 30000.0; e._come("cart"); e.now.back = true; await wait(0.3); main.panels.open("away", {hours = 9.0, supplies = 4e6, shifts = {0: 1, 2: 1}, count = 2}); main.opener = "away"; await wait(0.5); await snap("away"); main.panels.shut(); await wait(0.5); print("DONE ", main.visits.visitor.state, main.visits.visitor.position, e.now); await snap("back")
	print("DONE"); get_tree().quit()
