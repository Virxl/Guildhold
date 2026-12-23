extends Node
## Pictures of a yard from before with everything in it. Give it a COPY of a save: res://dev/whole.tscn -- --offscreen --save=user://whole.json
var main: Node
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void: await wait(0.6); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/w%s.png" % n)
func _ready() -> void:
	main = load("res://main.tscn").instantiate(); add_child(main); await wait(1.5); var g: Game = main.game
	for b: Node in main.front.find_children("*", "Button", true, false): if (b as Button).text.begins_with(g.first.title.finish): b.pressed.emit(); break
	await wait(0.8); await snap("1_maker"); main.front.go.pressed.emit(); await wait(3.0); await snap("2_yard")
	main._toggle("yard"); await snap("3_yard_list"); main._toggle("company"); await snap("4_people"); g.feature("crew").all_best(); main.panels.tab = 2; main.panels.open("company"); await snap("5_orders"); main.panels.shut(); await wait(0.5)
	main.speech.visible = false; main.talker = -1; var e: Events = g.feature("events"); e.open = 9000.0; e._come("trader"); await wait(9.0); await snap("6_trader"); e.take(1); main._show_card(1); await snap("7_card"); main.card.shut()
	g.rules.renewals = 3; g.boosts(); main._toggle("yard"); await snap("8_yard_perks"); main.panels.open("perks"); await snap("9_perks"); print("RESULT done"); get_tree().quit()
