extends Node
## Pictures of the character screen with none, two and three characters: check.sh cast --save=user://cast.json
var main: Node; var path := "user://cast.json"
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/c%s.png" % n)
func show_(n: String) -> void: main = load("res://main.tscn").instantiate(); main.slot = -1; main.inside = false; add_child(main); await wait(1.6); await snap(n)
func make(i: int, who: Dictionary, week: int, ago: float, tier := 0) -> void:
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = Game.slot_path(path, i); g.start(); g.begin(who); g.week_n = week; for x in week: (g.feature("raid") as Raid).old_stars.append(1 + (x + 1) % 3)
	var a: Armory = g.feature("armory"); for x: Dictionary in Armory.all: if x.tier == tier: a.own[x.id] = true        # what they wear shows on their card
	a.wear_best(); g.last_seen -= ago; g.met.append("grown"); g.save()
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://shots"); for x in OS.get_cmdline_user_args(): if x.begins_with("--save="): path = x.trim_prefix("--save=")
	for i in 3: for e in ["", ".bak"]: if FileAccess.file_exists(Game.slot_path(path, i) + e): DirAccess.remove_absolute(Game.slot_path(path, i) + e)
	await show_("1_none"); main.queue_free(); await wait(0.2)
	make(0, {name = "Rowan", company = "", role = 2, skin = 3, hair = 4, tint = 5, hat = 0, beard = 0, cloak = 7, flame = 1}, 2, 0.0, 4); make(1, {name = "Idris", company = "", role = 1, skin = 5, hair = 2, tint = 0, hat = 0, beard = 2, cloak = 3, flame = 0}, 0, 90000.0)
	await show_("2_two"); main.queue_free(); await wait(0.2); make(2, {name = "Marguerite-Annes", company = "", role = 0, skin = 0, hair = 6, tint = 4, hat = 3, beard = 0, cloak = 9, flame = 4}, 6, 400000.0, 7)
	await show_("3_three"); main.front._sure(1); await wait(0.4); await snap("4_sure"); main.front.open("maker"); await wait(1.3); await snap("5_maker"); main.front._set_out(); await wait(1.6); await snap("6_opening"); print("DONE"); get_tree().quit()
