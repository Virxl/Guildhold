extends Node
## Pictures of the time of day and the weather over a town of 12 businesses: shot_sky.tscn -- --offscreen --save=user://shotsky.json --window=1600x900 [morning day evening night rain snow] [land=0,1,2] [open] [whole] [tag=_x] [own=1,4,12,20: how many businesses] [feel: a new house, a new look and clicks on the chest, a few moments of each]
## raid: the last fight of a raid that begins at night, and the town after it. title: the first page.
## Without times: all four in the three lands. open: with the page Upgrades. PNGs go to res://shots/sky_*.png.
const AT := {morning = 0.03, day = 0.36, evening = 0.735, night = 0.90, dawn = 0.98, dusk = 0.78, rain = 0.40, snow = 0.40, nightrain = 0.90}
var main: Node
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void:
	for i in 2: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/sky_%s.png" % n)
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var path := "user://shotsky.json"; var tag := ""; var lands := [0, 1, 2]; var times := []; var owns := [12]
	for x in a:
		if x.begins_with("--save="): path = x.trim_prefix("--save=")
		if x.begins_with("tag="): tag = x.trim_prefix("tag=")
		if x.begins_with("land="): lands = Array(x.trim_prefix("land=").split(",")).map(func(s: String) -> int: return int(s))
		if x.begins_with("own="): owns = Array(x.trim_prefix("own=").split(",")).map(func(s: String) -> int: return int(s))
		if x in AT: times.append(x)
	if times.is_empty() and "raid" not in a and "title" not in a: times = ["morning", "day", "evening", "night"]
	for e in ["", ".bak"]: if FileAccess.file_exists(path + e): DirAccess.remove_absolute(path + e)
	if "title" in a: main = load("res://main.tscn").instantiate(); add_child(main); await wait(1.5); await snap("title"); print("DONE"); get_tree().quit(); return
	DirAccess.make_dir_recursive_absolute("res://shots"); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(0.8)
	var g: Game = main.game; var r := g.rules; g.made = true; g.me.name = "Rowan"; g.me.role = 1; g.clicks = 40; g.shifts_worked = 3; g.met.append("grown"); g.feature("events").next = 1e9; g.settings.shop = "open" in a; g.settings.notes = false
	for land: int in lands: for own: int in owns:
		for k in 20: r.lv[k] = 0 if k >= own else maxi(1, roundi([1, 1, 3, 25, 45, 60][mini(5, own / 4 + 1)] * pow(1.0 - float(k) / own, 0.8) * 2.2))
		r.best = own - 1; g.yard_high = own - 1; r.rate(); r.bank = r.rate() * 90.0; g.unseen = -1; g.goal_step(); main.world.set_yard(own, true, r.lv); main._people(); main._layout(); main._icons()
		for w: Dictionary in g.content.weeks: w.land = ["plains", "desert", "mountains"][land]
		main.vista.land_n = -1; main._week(); main.vista.set_road(4 if own > 4 else 0)
		for s: String in times:
			if "day" in main.vista: main.vista.day.stand(AT[s]); main.vista.weather.stand(s.trim_prefix("night") if "rain" in s or s == "snow" else "")
			await wait(1.2); await snap("%s%d_%s%s%s" % [["plains", "desert", "mount"][land], own, s, "_open" if "open" in a else "", tag])
	if "feel" in a:
		main.vista.day.stand(0.36); var n: int = owns[-1]; r.lv[n] = 1; r.best = n; g.yard_high = n; main.world.set_yard(n + 1, false, r.lv)
		for i in 5: await wait(0.09 + 0.05 * i); await snap("feel_new%d" % i)
		r.lv[1] = 60; r.lv[3] = 60; main.world.set_levels(r.lv); for i in 5: await wait(0.09 + 0.05 * i); await snap("feel_look%d" % i)
		await wait(1.0); for i in 4: main.world.strike(main.world.slot(0) + Vector2(-8, -18)); await wait(0.14); await snap("feel_click%d" % i)
	if "raid" in a:
		var d: Daylight = main.vista.day; d.stand(0.9); d.held = false; var e := {n = 0, star = 1, cash = 45000.0, bags = 0, at = g.now()}; g.road.append(e); main._show_raid(e, false); var show_: RaidShow = main.world.show_; await wait(0.7); await snap("raid_00" + tag); await wait(1.2); await snap("raid_01" + tag); show_.rush = 0.0
		for t: float in [13.7, 21.0]:
			while show_.clock < t and show_.going: show_.held = 0.0; show_.advance(0.02)
			await wait(0.2); await snap("raid_%d%s" % [int(t), tag])
		main.world.end_raid(); d.at = 0.9; await wait(0.3); await snap("raid_after" + tag); await wait(6.0); await snap("raid_after2" + tag)
	print("DONE"); get_tree().quit()
