extends "res://dev/winhands.gd"
## The full window with a full yard at eight sizes: everything on screen, nothing stretched, no sign over another, every page with room.
func _ready() -> void:
	for f in ["user://winsizes.json", "user://winsizes.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = "user://winsizes.json"; g.start(); g.begin({name = "Wren", company = "", role = 0, skin = 6, hair = 2, tint = 0, hat = 4, beard = 0, cloak = 4, flame = 7}); g.met.append("grown")
	for q: Dictionary in g.first.goals: g.met.append(q.id)
	for i in 20: g.rules.lv[i] = 30
	g.rules.best = 19; g.rules.life = 1e24; g.rules.renewals = 1
	for i in 7: g.road.append({n = i, star = 1, cash = 100.0, bags = 0, at = g.now()})
	g.week_n = 7; (g.feature("guild") as Guild).create("Iron Wolves", 1, 1); (g.feature("raid") as Raid).start(0); ok(g.save(), "ready")
	await get_tree().process_frame; main = load("res://main.tscn").instantiate(); main.inside = true; get_parent().add_child(main); get_tree().current_scene = main; await wait(1.5); g = main.game; g.feature("events").next = 1e9; var w: Window = main.get_window(); ok(main.world.stations.size() == 20 and main.vista.marks.size() == 7, "a full yard: %d businesses, %d marks" % [main.world.stations.size(), main.vista.marks.size()])
	for z: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(1600, 900), Vector2i(960, 560), Vector2i(1024, 1040), Vector2i(2560, 1080), Vector2i(2560, 1440), Vector2i(1080, 1920), Vector2i(960, 2160), Vector2i(3440, 600)]: w.size = z; await wait(0.4); await shape("%dx%d" % [z.x, z.y])
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
