extends Node
## Pictures of the Raid panel in every state: wt.sh raidpage check shot_raidpanel --save=user://shotraidpanel.json [first] [next] [all] [card] [late] [done] [--strip] [--window=1280x720]
var main: Node; var g: Game; var raid: Raid; var tag := ""
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String, t := 0.7) -> void: await wait(t); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/p_%s%s.png" % [n, tag])
## A hideout with past targets behind it, and the three strengths at these shares of what the next one asks for.
func stand(past: int, shares: Array, crew := 11) -> void:
	main.over().shut(false); var r := g.rules; r.tools = 0; g.crew = crew; g.road.clear(); raid.reset(); g.patterns.fill("")
	for k in 20: r.lv[k] = maxi(0, 40 - k * 6 + past * 5) if k < 4 + past else 0
	r.lv[0] = maxi(1, r.lv[0]); r.best = 3 + past; r.rate()
	for i in past: raid.stars.append([3, 1, 2, 1, 1, 2, 1, 1, 1, 2, 1, 1][i % 12]); g.road.append({n = i, star = 1, cash = 1000.0, bags = 0, at = g.now() - 90000.0}); r.tools += raid.stars[i]
	g.week_n = past; g.yard_high = r.best; for b in 3: raid.lv[b] = maxi(0, ceili(raid.need(past, b) * shares[b]) - raid.gang(b))
	g.goal_step(); g.boosts(); r.bank = r.rate() * 60.0; r.charges = 2.4; main.world.set_yard(main._owned(), true); main._people(); main._week(); if main.vista: main.vista.set_road(g.road.size()); main.speech.visible = false
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); for x in a: if x.begins_with("--window="): tag = "_" + x.trim_prefix("--window=")
	for f in ["user://shotraidpanel.json", "user://shotraidpanel.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	if "--strip" in a: tag = "_strip"
	DirAccess.make_dir_recursive_absolute("res://shots"); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(1.0)
	g = main.game; raid = g.feature("raid"); g.made = true; g.me.name = "Rowan"; g.me.role = 1; g.clicks = 40; g.shifts_worked = 3; (g.feature("crew") as Crew).opened = true
	if "first" in a: stand(0, [0.3, 0.1, 0.2], 4); main._toggle("raid"); await snap("first", 1.6); raid.lv[0] += 20; await snap("first_a", 0.45); main._do("ready", null); await snap("first_ready")
	if "next" in a:
		stand(2, [0.6, 0.8, 1.0]); g.rules.bank = raid.cost(0) * 4.0; main._toggle("raid"); await snap("next", 1.6); var card: RaidBits.Card = main.panels.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is RaidBits.Card)[0]; card.buy.bought.emit(); await snap("next_buy", 0.12); await snap("next_after")
		g.patterns[2] = "a"; main._do("ready", null); await snap("next_going", 0.25); await snap("next_ready", 1.2)
	if "all" in a:
		stand(5, [0.8, 0.9, 0.7]); main._toggle("raid"); await snap("tabs"); raid.look(Raid.ALL, main.panels); await snap("all"); raid.look(1, main.panels); await snap("old"); g.patterns[2] = "b"; raid.look(2, main.panels); await snap("old_told"); raid.look(0, main.panels); await snap("old_full"); raid.choose(1); raid.look(Raid.NEXT, main.panels); await snap("back")
	if "late" in a: stand(15, [0.8, 1.0, 0.7]); main._toggle("raid"); await snap("late"); raid.look(Raid.ALL, main.panels); await snap("late_all"); raid.look(11, main.panels); await snap("late_old"); raid.round_ = 0; raid.look(Raid.ALL, main.panels); await snap("late_round1")
	if "done" in a:
		stand(12, [0.9, 0.9, 0.9]); raid.stars.fill(3); raid.look(Raid.NEXT, main.panels); main._toggle("raid"); raid.round_ = 0; raid.look(Raid.ALL, main.panels); await snap("done_all", 1.0); raid.look(4, main.panels); await snap("done_old")
	if "card" in a:
		stand(1, [1.0, 1.0, 1.0]); var e := raid.start(); e.bags = 10; g.unseen = -1; main.opener = "lit"; main.panels.open("lit", e); await snap("card_a", 0.75); await snap("card_b", 0.5); await snap("card", 2.8)
		raid.stars[0] = 1; raid.choose(0); for b in 3: raid.lv[b] += 40
		e = raid.start(); g.unseen = -1; main.panels.open("lit", e); await snap("card_star2", 3.6); stand(11, [1.0, 1.0, 1.0]); e = raid.start(); e.bags = 1; g.unseen = -1; main.panels.open("lit", e); await snap("card_last", 3.8)
	print("DONE"); get_tree().quit()
