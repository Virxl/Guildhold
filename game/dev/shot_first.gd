extends Node
## What somebody new has on the screen after so many seconds of play: w8.sh NAME pics shot_first at=60,180 [kind=relaxed] [noclan=1] [away=8]. Writes user://first_<seconds>.png. away is in hours.
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _ready() -> void:
	var a := {}; for x in OS.get_cmdline_user_args(): if x.contains("=") and not x.begins_with("--"): a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	var p: RefCounted = load("res://dev/newcomer.gd").new(); p.setup(a.get("kind", "active"), "no" if a.has("noclan") else ""); (load("res://main.gd") as GDScript).set("inside", true)
	for at: String in str(a.get("at", "60")).split(","):
		p.play(int(at)); var g: Game = p.g; var path := g.path; g.path = "user://w_shot_first.json"; g.save()
		if a.has("away"): var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path)); d.skip = g.skip + float(a.away) * 3600.0; var f := FileAccess.open(g.path, FileAccess.WRITE); f.store_string(JSON.stringify(d, "", true, true)); f.close()
		g.path = path; var main: Node = load("res://main.tscn").instantiate(); main.slot = -1; add_child(main); await wait(3.0)
		var name_ := "user://first_%s%s%s.png" % [a.get("tag", ""), at, "_away" if a.has("away") else ""]; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(name_)
		print("DONE ", at, ": ", main.plaque.title, " | ", main.plaque.help, " | tracker ", main.tracker.visible, " ", main.tracker.a); main.queue_free(); await wait(0.3)
	get_tree().quit()
