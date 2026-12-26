extends SceneTree
## Runs the clan server: godot --headless --path <folder> --script res://server/main.gd -- [port=8420] [host=127.0.0.1] [data=user://clans]
## A file named "stop" in the data folder ends it after everything is saved. status.json says how many are there. server/admin.sh talks to it while it runs.
var s := ClanServer.new(); var data := ""; var told := 0.0
func _init() -> void:
	var a := {port = "8420", host = "127.0.0.1", data = "user://clans"}; for x in OS.get_cmdline_user_args(): if x.contains("="): a[x.get_slice("=", 0).trim_prefix("--")] = x.substr(x.find("=") + 1)
	Engine.max_fps = 50; data = a.data; if FileAccess.file_exists(data + "/stop"): DirAccess.remove_absolute(data + "/stop")
	if not s.start(int(a.port), data, a.host): quit(1); return
	print("Guild server on %s:%s, %s" % [a.host, a.port, s.stats()])
func _process(_d: float) -> bool:
	s.poll(); var t := s.now(); if absf(t - told) < 1.0: return false
	told = t; if FileAccess.file_exists(data + "/stop"): s.stop(); DirAccess.remove_absolute(data + "/stop"); print("Saved and stopped"); return true
	if int(t) % 15 == 0: var f := FileAccess.open(data + "/status.json", FileAccess.WRITE); if f: f.store_string(JSON.stringify(s.stats().merged({reports = s.admin.last})))
	return false
