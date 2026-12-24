extends Node
## Pictures of the scene when a boss falls, and of the card after it: shot_raid.tscn -- --offscreen --save=user://shotraid.json [n=3] [crew=8] [--strip]. PNGs go to res://shots.
var main: Node
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/r_%s.png" % n); print("SHOT ", n)
func _ready() -> void:
	var n := 3; var crew := 8; var path := "user://shotraid.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("n="): n = int(a.trim_prefix("n="))
		if a.begins_with("crew="): crew = int(a.trim_prefix("crew="))
		if a.begins_with("--save="): path = a.trim_prefix("--save=")
	for e in ["", ".bak"]: if FileAccess.file_exists(path + e): DirAccess.remove_absolute(path + e)
	DirAccess.make_dir_recursive_absolute("res://shots"); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(1.0)
	var g: Game = main.game; g.made = true; g.me.name = "Rowan"; g.me.role = 1; g.clicks = 40; g.met.append("grown"); for q: Dictionary in g.first.goals: g.met.append(q.id)
	for k in 7: g.rules.lv[k] = [40, 38, 36, 30, 28, 20, 4][k]
	g.rules.best = 6; g.rules.rate(); main.world.set_yard(main._owned(), true); main._people(); var e := {n = n, star = 1, cash = 1.23e9, bags = 0, at = g.now(), first = true, part = 1.0, drops = [], roll = 5}; g.road.append(e); main._show_raid(e, false); var show_: RaidShow = main.world.show_; show_.rush = 0.0; await wait(0.8)
	for t: float in [1.2, 2.8, 5.2, 7.0, 10.0, 13.75, 15.5, 19.2, 19.75, 21.2, 23.5]:
		while show_.going and show_.clock < t: show_.advance(0.02)
		await wait(0.1); await snap("%04.1f" % t)
	for i in 3: if not show_.bags.is_empty(): e.bags += 1
	show_.finish(); await wait(4.0); await snap("card"); print("DONE"); get_tree().quit()
