extends Node
## What a real save looks like in this version. Give it a COPY: shot_mine.tscn -- --offscreen --save=user://mine.json. PNGs go to res://shots/mine_*.png.
var main: Node
func snap(n: String, t := 1.2) -> void: await get_tree().create_timer(t).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/mine_%s.png" % n)
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://shots"); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await get_tree().create_timer(1.5).timeout
	var g: Game = main.game; print("DONE loaded ", g.loaded, " made ", g.made, " levels ", g.rules.lv, " gold/s ", g.rules.rate(), " pets ", g.feature("pets").to_dict(), " worn ", (g.feature("armory") as Armory).gear())
	await snap("town", 2.0); main.over().shut(false); (main.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Collect all" and b.is_visible_in_tree()) + [Button.new()])[0].pressed.emit(); await snap("open"); main.panels.open("goals"); await snap("goals"); main.panels.open("gear"); await snap("gear"); main.panels.open("company"); await snap("clan"); main.panels.open("raid"); await snap("raid"); print("DONE"); get_tree().quit()
