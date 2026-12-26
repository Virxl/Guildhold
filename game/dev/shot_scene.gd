extends Node
## Pictures of a raid at given moments: check.sh shot_scene --save=user://scene.json n=0 star=1 crew=12 at=2.5,5,13.7 [again] [still] [--strip]. The show stands still while a picture is taken.
var main: Node
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func val(k: String, or_: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with(k + "="): return a.trim_prefix(k + "=")
	return or_
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var path := "user://scene.json"; for x in a: if x.begins_with("--save="): path = x.trim_prefix("--save=")
	for e in ["", ".bak"]: if FileAccess.file_exists(path + e): DirAccess.remove_absolute(path + e)
	DirAccess.make_dir_recursive_absolute("res://shots"); (load("res://main.gd") as GDScript).set("inside", true);
	main = load("res://main.tscn").instantiate(); add_child(main); await wait(0.8); var g: Game = main.game; var r := g.rules; var raid: Raid = g.feature("raid"); var n := int(val("n", "0")); g.made = true; g.me.name = "Rowan"; g.me.role = int(val("role", "0")); g.me.hat = 1;
	for k in 14: r.lv[k] = [120, 118, 110, 104, 98, 90, 82, 75, 66, 58, 50, 40, 25, 6][k] if k < 4 + n * 2 else 0
	r.rate(); g.settings.motion = "still" not in a; for i in n: raid.old_stars.append(1); g.road.append({n = i, star = 1, cash = 1000.0, bags = 0, at = g.now() - 90000.0})
	g.week_n = n; g.yard_high = r.best; main._apply(); main.world.set_yard(main._owned(), true); main._people(); main._week(); if main.big: main.vista.set_road(n)
	await wait(0.4); var e := {n = n, star = int(val("star", "1")), cash = 45000.0, bags = 0, at = g.now()}; g.road.append(e); g.unseen = -1; var crew := int(val("crew", "1")); if crew > 1: main.world.set_people(range(crew).map(func(i: int) -> Dictionary: var q: Dictionary = g.members()[0].duplicate(true); q.role = (i + g.me.role) % 3; q.cloak = Pal.CLOAKS[i % 12]; q.look = {role = q.role, skin = i % 6, hair = i % 6, tint = i % 5, hat = 1 + i % 3, beard = 0, cloak = i % 11, flame = 1}; return q))
	main._show_raid(e, "again" in a); var show_: RaidShow = main.world.show_; show_.rush = 0.0; await wait(0.7)
	for s in val("at", "2.5").split(","):
		var t := float(s); while show_.clock < t and show_.going: show_.held = 0.0; show_.advance(0.02)
		await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/s%d_%05.2f%s.png" % [n, t, val("tag", "")])
	print("DONE"); get_tree().quit()
