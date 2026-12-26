extends "res://dev/shot_menus.gd"
## Pictures of the page after being away and of the statistics: shot_back.tscn -- --save=user://shot_menus.json [at=late|early|first] [stage=fight|prepare|pick] [tab=name] [old=1] [--phone] --window=1280x720. Writes user://b_<what><tag>.png
func snap(n: String, after := 1.6) -> void: await wait(after); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://b_%s.png" % n)
func _ready() -> void:
	var a := {}; for x in OS.get_cmdline_user_args(): if x.contains("=") and not x.begins_with("--"): a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	var f := "user://shot_back.json"; for x in OS.get_cmdline_user_args(): if x.begins_with("--save="): f = x.trim_prefix("--save=")
	for e in ["", ".bak"]: if FileAccess.file_exists(f + e): DirAccess.remove_absolute(f + e)
	var at: String = a.get("at", "late"); var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = f; g.reset(); _stand(g, at, a); g.feature("events").next = 1e9; var s: Stats = g.feature("stats"); s.look(); (g.feature("guild") as Guild).chat_seen = 2
	for k: String in Stats.COUNTS: s.n[k] = {played = 93000.0, lucky = 61.0, from_clicks = 4.1e16, from_quests = 3.3e18, from_away = 9.8e18, bought = 1240.0, mats = 412.0, critical = 7.0}[k]
	for b in 3: s.bosses[str(b)] = {hits = 8.0 + b, best = 1340.0 * (b + 1), all = 9100.0 * (b + 1)}
	if a.has("old"): s.since = g.now() - 86400.0
	if a.has("ui"): g.settings.ui = int(a.ui)
	g.save(); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(2.0); g = main.game; s = g.feature("stats"); var now_: float = g.now()
	s.then = s.seen.duplicate(); s.then.at = now_ - 32000.0; if s.then.has("stage"): s.then.share = maxf(0.0, s.then.share - 0.25)
	var gl: Guild = g.feature("guild"); if gl.has(): var st := gl.state(); for id: String in st.members: st.members[id].joined = now_ - 9000.0 if id in ["p1", "p2"] else now_ - 90000.0
	main.panels.open("away", {hours = float(a.get("hours", "9")), supplies = g.rules.rate() * 32400.0}); var tag: String = a.get("tag", ""); await snap("away" + tag, 2.0); main.pop.shut(false); GoalsPanel.tab = 5; main._go("goals"); await snap("stats" + tag); print("DONE"); get_tree().quit()
