extends Node
## Pictures of the panels the features fill, the card of a business and an offer: check.sh shot_ui --save=user://shot_ui.json --window=1280x720
var main: Node
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void: await wait(0.6); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/x%s.png" % n)
func _ready() -> void:
	for f in ["user://shot_ui.json", "user://shot_ui.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = "user://shot_ui.json"; g.start(); g.begin({name = "Rowan", company = "", trade = 0, skin = 3, hair = 4, tint = 5, hat = 3, beard = 0, cloak = 7, flame = 1}); g.crew = 11; g.started -= 9 * 86400.0; g.rules.best = 9; g.rules.renewals = 2; for i in 10: g.rules.lv[i] = 47 - i * 4
	for q: Dictionary in g.first.goals: g.met.append(q.id)
	g.rules.bank = 3e6; g.rules.life = 1e12; g.rules.charges = 1.2; g.clicks = 20; g.yard_high = 9; g.week_n = 4; g.week_start = g.now() - 4 * 86400.0; g.week_end = g.now() + 3 * 86400.0; g.rules.effort_week = 60; g.save()
	(load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); main.slot = 0; add_child(main); await wait(1.5); g = main.game; main.speech.visible = false; main.talk_at = 9e12
	g.feature("orders").goodwill.assign([13, 4, 31, 1, 7, 0, 0, 0, 0, 0, 0, 0]); g.feature("crew").all_best()
	await snap("01_scene"); main._show_card(3); await snap("02_card"); main._show_card(9); await snap("03_card_high"); main.card.shut()
	main._toggle("company"); await snap("04_people"); g.feature("crew")._who = 2; main.panels.open("company"); await snap("05_person"); g.feature("crew")._who = -1; main.panels.tab = 1; main.panels.open("company"); await snap("06_job"); main.panels.tab = 2; main.panels.open("company"); await snap("07_favors")
	g.feature("orders").towns_open = true; main.panels.open("company"); await snap("08_towns"); g.feature("orders").towns_open = false; main.panels.tab = 0; main._toggle("yard"); await snap("09_hideout"); main.panels.open("perks"); await snap("10_perks"); main.panels.shut(); await wait(1.0)
	var e: Events = g.feature("events"); e.open = 9000.0; e.now = {}; e._come("trader"); await wait(0.5); main.visits.visitor.position.x = Visitor.STOP.x; await wait(1.0); main.visits.press(); await snap("11_offer"); print("DONE"); get_tree().quit()
