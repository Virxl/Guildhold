extends Node
## The longest frames after the window opens and when pages change: check.sh hitch --save=user://hitch.json
func _ready() -> void:
	for f in ["user://hitch.json", "user://hitch.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = "user://hitch.json"; g.start(); g.begin({name = "Wren", role = 0}); g.met.append("grown"); for i in 20: g.rules.lv[i] = 30
	for q: Dictionary in g.first.goals: g.met.append(q.id)
	g.rules.best = 19; g.week_n = 3; g.save(); g = null; await get_tree().process_frame
	(load("res://main.gd") as GDScript).set("inside", true); var t := Time.get_ticks_msec(); var main: Node = load("res://main.tscn").instantiate(); add_child(main); print("RESULT built in %d ms" % (Time.get_ticks_msec() - t)); await frames("start", 2.5)
	for k: String in ["raid", "yard", "company", "yard", "goals", "raid", "yard"]: main._go(k); await frames(k, 0.9)
	print("DONE"); get_tree().quit()
func frames(what: String, s: float) -> void:
	var a := []; var end := Time.get_ticks_msec() + int(s * 1000); var was := Time.get_ticks_msec()
	while Time.get_ticks_msec() < end: await get_tree().process_frame; var now := Time.get_ticks_msec(); a.append(now - was); was = now
	a.sort(); a.reverse(); print("RESULT %s: longest frames %s ms of %d" % [what, a.slice(0, 5), a.size()])
