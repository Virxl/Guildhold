extends Node
## Pictures of the time of day and the weather over a town of 12 businesses: shot_sky.tscn -- --offscreen --save=user://shotsky.json --window=1600x900 [morning day evening night rain snow] [land=0,1,2] [open] [whole] [tag=_x]
## raid: the last fight of a raid that begins at night, and the town after it. title: the first page.
## Without times: all four in the three lands. open: with the page Upgrades. PNGs go to res://shots/sky_*.png.
const AT := {morning = 0.03, day = 0.36, evening = 0.735, night = 0.90, dawn = 0.98, dusk = 0.78, rain = 0.40, snow = 0.40, nightrain = 0.90}
var main: Node
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void:
	for i in 2: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/sky_%s.png" % n)
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var path := "user://shotsky.json"; var tag := ""; var lands := [0, 1, 2]; var times := []
	for x in a:
		if x.begins_with("--save="): path = x.trim_prefix("--save=")
		if x.begins_with("tag="): tag = x.trim_prefix("tag=")
		if x.begins_with("land="): lands = Array(x.trim_prefix("land=").split(",")).map(func(s: String) -> int: return int(s))
		if x in AT: times.append(x)
	if times.is_empty() and "raid" not in a and "title" not in a: times = ["morning", "day", "evening", "night"]
	for e in ["", ".bak"]: if FileAccess.file_exists(path + e): DirAccess.remove_absolute(path + e)
	if "title" in a: main = load("res://main.tscn").instantiate(); add_child(main); await wait(1.5); await snap("title"); print("DONE"); get_tree().quit(); return
	DirAccess.make_dir_recursive_absolute("res://shots"); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(0.8)
	var g: Game = main.game; var r := g.rules; g.made = true; g.me.name = "Rowan"; g.me.role = 1; g.clicks = 40; g.shifts_worked = 3; g.met.append("grown"); g.feature("events").next = 1e9; g.settings.shop = "open" in a; g.settings.notes = false
	for k in 12: r.lv[k] = [120, 110, 100, 90, 77, 60, 44, 31, 24, 16, 9, 3][k]
	r.best = 11; g.yard_high = 11; r.rate(); r.bank = r.rate() * 90.0; g.unseen = -1; g.goal_step(); main.world.set_yard(12, true); main._people(); main._week(); main.vista.set_road(4); main._layout(); main._icons()
	for land: int in lands:
		for w: Dictionary in g.content.weeks: w.land = ["plains", "desert", "mountains"][land]
		main.vista.land_n = -1; main._week(); main.vista.set_road(4)
		for s: String in times:
			if "day" in main.vista: main.vista.day.stand(AT[s]); main.vista.weather.stand(s.trim_prefix("night") if "rain" in s or s == "snow" else "")
			await wait(1.2); await snap("%s_%s%s%s" % [["plains", "desert", "mount"][land], s, "_open" if "open" in a else "", tag])
	if "raid" in a:
		var d: Daylight = main.vista.day; d.stand(0.9); d.held = false; var e := {n = 0, star = 1, cash = 45000.0, bags = 0, at = g.now()}; g.road.append(e); main._show_raid(e, false); var show_: RaidShow = main.world.show_; await wait(0.7); await snap("raid_00" + tag); await wait(1.2); await snap("raid_01" + tag); show_.rush = 0.0
		for t: float in [13.7, 21.0]:
			while show_.clock < t and show_.going: show_.held = 0.0; show_.advance(0.02)
			await wait(0.2); await snap("raid_%d%s" % [int(t), tag])
		main.world.end_raid(); d.at = 0.9; await wait(0.3); await snap("raid_after" + tag); await wait(6.0); await snap("raid_after2" + tag)
	print("DONE"); get_tree().quit()
