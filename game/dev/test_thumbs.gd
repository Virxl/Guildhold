extends SceneTree
## godot --headless --path . --script res://dev/test_thumbs.gd     Every kind of card picture exists, stays within its frame's limits and does no harm without a window.
var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func _init() -> void:
	var all := Thumb.kinds(); var perks: Array = JSON.parse_string(FileAccess.get_file_as_string("res://play/perks.json")).perks; var firms: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content.json")).stations
	ok(firms.size() == 20, "twenty businesses"); for i in firms.size(): ok(ThumbArt.FRAMES.has("s%d" % i) and ThumbScene.group("s%d" % i) == "early", "a picture of business %d" % i)
	for p: Dictionary in perks: ok(p.id in ThumbArt.PERKS and ThumbArt.FRAMES.has(p.id) and p.id in all, "a picture of perk %s" % p.id)
	ok(ThumbArt.PERKS.size() == perks.size(), "no perk picture too many")
	for k: String in ["crowbar", "luck", "guns", "tools", "horses"]: ok(ThumbArt.FRAMES.has(k) and k in all, "a picture of %s" % k)
	for k in all + (["something new"] as Array[String]):
		var a := ThumbArt.new().build(k); ok(a.frame.size.x > 30 and a.frame.size.y > 30 and a.frame.size.x < 135 and a.frame.size.y < 100, "%s has a sensible frame" % k); for q: Array in a.behind: (q[0] as Node).free()
		a.free()
		for dim: bool in [false, true]: ok(ThumbScene.colours(k, dim).size() == 6, "%s has its colours" % k)
		ok(ThumbScene.plain(k, true).get_luminance() < ThumbScene.plain(k, false).get_luminance(), "%s is darker when locked" % k)
	# as cards use them
	var made: Array[Thumb] = []
	for i in all.size(): var t := Thumb.new(all[i], Vector2(150, 84)); t.radius = 6; t.round_bottom = false; t.put(i % 2 == 0); root.add_child(t); t.size = Vector2(150, 84); made.append(t)
	await process_frame; await process_frame
	for t in made: t.put(not t.locked); t.hot = 1.0; t.size = Vector2(64, 64)
	await process_frame; await process_frame
	ok(made.all(func(t: Thumb) -> bool: return t.pic == null and t.hot == 1.0), "nothing is drawn without a window"); ok(root.find_children("ThumbOven", "", true, false).is_empty(), "and nothing works at it")
	for t in made: t.free()
	print("RESULT %d checks, %d bad" % [n, bad]); quit(1 if bad else 0)
