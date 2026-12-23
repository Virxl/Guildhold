extends Node
## What somebody with a yard from before sees. Give it a COPY of a save: res://dev/oldsave.tscn -- --offscreen --save=user://oldcopy.json
var main: Node
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/o%s.png" % n)
func find(t: String) -> Button:
	for b: Node in main.front.find_children("*", "Button", true, false): if (b as Button).text.begins_with(t): return b
	return null
func _ready() -> void:
	main = load("res://main.tscn").instantiate(); add_child(main); await wait(1.5); var g: Game = main.game; print("DONE loaded ", g.loaded, " made ", g.made, " bank ", int(g.rules.bank), " levels ", g.levels(), " crew ", g.crew)
	await snap("1_title"); var lv := g.levels(); find(g.first.title.finish).pressed.emit(); await wait(1.0); await snap("2_maker"); main.front.go.pressed.emit(); await wait(2.5); await snap("3_yard")
	print("RESULT kept ", g.levels() == lv and g.made and main.front == null, " goal ", g.goal_now().get("id", ""), " crew ", g.crew)
	if "--stay" in OS.get_cmdline_user_args(): await wait(16.0)
	get_tree().quit()
