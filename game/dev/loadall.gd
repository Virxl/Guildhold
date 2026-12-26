extends SceneTree
## Loads every script and tells which do not: --headless --script res://dev/loadall.gd. Quick, and the first thing to run after joining work of several people.


func _init() -> void:
	var bad := 0
	for d: String in ["res://", "res://ui", "res://world", "res://play", "res://guild", "res://steam", "res://dev"]:
		for f in DirAccess.get_files_at(d):
			if not f.ends_with(".gd"): continue
			var s: GDScript = load(d.path_join(f))
			if s == null or not s.can_instantiate(): bad += 1; print("BAD ", d.path_join(f))
	print("RESULT %d bad" % bad); quit(mini(bad, 1))
