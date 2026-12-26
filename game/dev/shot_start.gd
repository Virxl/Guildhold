extends Node
## The screens before the town: w8.sh NAME pics shot_start --save=user://shot_start.json [tag=x] --window=2400x1080 --phone. Writes user://start_<screen><tag>.png
var main: Node; var tag := ""
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://start_%s%s.png" % [n, tag])
func _ready() -> void:
	for x in OS.get_cmdline_user_args(): if x.begins_with("tag="): tag = x.trim_prefix("tag=")
	for i in 3: for e in ["", ".bak"]: var f: String = Game.slot_path("user://shot_start.json", i) + e; if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	for i in 2: var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = Game.slot_path("user://shot_start.json", i); g.reset(); g.made = true; g.me.name = ["Wren", "Bartholomew Finch"][i]; g.me.role = i + 1; g.me.cloak = 6 - i * 3; g.rules.lv[0] = 20; g.save()
	main = load("res://main.tscn").instantiate(); add_child(main); await wait(2.5); await snap("title"); main.front._sure(1); await wait(0.4); await snap("delete"); main.front.no_.pressed.emit(); await wait(0.2)
	main.front._new(); await wait(1.2); await snap("maker"); if Phone.on: Phone.keys = int(get_window().size.y * 0.52); main.front.name_edit.grab_focus(); await wait(0.8); await snap("keys"); Phone.keys = 0; main.front.name_edit.release_focus(); await wait(0.5)
	main.front.open("opening"); await wait(2.2); await snap("opening"); print("DONE"); get_tree().quit()
