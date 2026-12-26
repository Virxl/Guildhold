extends SceneTree
## The first hour as somebody new plays it, in words and numbers: godot --headless --path . --script res://dev/first.gd -- [active|relaxed] [noclan] [steps]
func _init() -> void:
	var a := OS.get_cmdline_user_args(); for kind: String in ["active", "relaxed"]:
		if ("active" in a or "relaxed" in a) and kind not in a: continue
		var p: RefCounted = load("res://dev/newcomer.gd").new(); p.setup(kind, "no" if "noclan" in a else ""); p.play(3600); print("==== ", kind, " noclan" if "noclan" in a else ""); print("\n".join(p.rows))
		print("opens: ", ", ".join(p.opens.map(func(q: Array) -> String: return "%s %s" % [q[1], Game.span(q[0])])))
		print("at once, within 30 s: ", p.crowd(30)); var gap := func(l: Array) -> String: return ", ".join(l.map(func(q: Array) -> String: return "%s +%ds" % [Game.span(q[0]), q[1] - q[0]]))
		print("nothing bought for over 45 s: ", gap.call(p.dry)); print("no upgrade to be had for over 20 s: ", gap.call(p.short)); print("nothing worth doing: ", gap.call(p.idle)); print("without a step: ", Game.span(p.unsaid), "   steps that could not be done yet, seconds: ", p.stuck, " longest ", p.stuck_most); print("purchases ", p.buys.size(), ", raid won ", Game.span(p.raid_at), ", prestige at ", Game.span(p.rank_at))
		if "steps" in a: for s: Array in p.steps: print("   %7s  %s | %s" % [Game.span(s[0]), s[2], s[3]])
	for q: Array in [["relaxed", 1200, 0.5], ["relaxed", 3600, 8.0], ["active", 1800, 8.0]]: var p: RefCounted = load("res://dev/newcomer.gd").new(); p.setup(q[0]); p.play(q[1]); print("%s, played %s, %s" % [q[0], Game.span(q[1]), p.back_after(q[2])])
	quit()
