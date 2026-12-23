extends Node
## Pictures of the page Upgrades: check shot_shop --save=user://shotshop.json start few mid late perks prestige buy tips [strip] [--window=1280x720]
var main: Node; var g: Game; var r: Rules; var raid: Raid; var tag := ""
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String, t := 0.5) -> void: await wait(t); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/shop_%s%s.png" % [n, tag])
func stand(levels: Array, bank: float, crew: int, past: int, moves := 0, clicks := [0, 0]) -> void:
	main.over().shut(false); r.renewals = moves; r.insight = moves * 40; for k in 20: r.lv[k] = levels[k] if k < levels.size() else 0
	r.lv[0] = maxi(1, r.lv[0]); r.best = maxi(0, levels.size() - 1); g.crew = crew; g.crew_at = g.now() + 9e6; g.road.clear(); raid.reset(); raid.stars.clear(); g.patterns.fill("a")
	for i in past: raid.stars.append(1); g.road.append({n = i, star = 1, cash = 1000.0, bags = 0, at = g.now() - 90000.0})
	r.tools = past; g.week_n = past; g.yard_high = r.best; g.unseen = -1; if g.crew >= 3: raid.lv = [raid.need(past, 0) * 6 / 10, raid.need(past, 1), raid.need(past, 2) * 3 / 10] as Array[int]
	(g.feature("clicks") as Clicks).levels = {crowbar = clicks[0], luck = clicks[1]}; (g.feature("improve") as Improve).auto(); (g.feature("perks") as Perks)._count(); g.boosts(); r.bank = r.rate() * bank; r.life = r.bank; g.told.append_array(["midnight", "early", "yard_ten", "all_twenty", "first_rebuild", "company_complete"])
	main.world.set_yard(main._owned(), true); main._people(); main._week(); g.goal_step(); main.done_until = 0.0; Shop.left_at = 0.0; ShopGoods.mode = "next"; main.opener = "yard"; main.panels.open("yard"); main._icons(); if main.speech: main.speech.visible = false
	await wait(0.6); if main.speech: main.speech.visible = false
func shop() -> Shop: return main.panels.shop
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); for x in a: if x.begins_with("--window="): tag = "_" + x.trim_prefix("--window=")
	for x in a: if x.begins_with("--save="): for f in [x.trim_prefix("--save="), x.trim_prefix("--save=") + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	if "--strip" in a: tag = "_strip"
	DirAccess.make_dir_recursive_absolute("res://shots"); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(1.0)
	g = main.game; r = g.rules; raid = g.feature("raid"); g.made = true; g.me.name = "Rowan"; g.me.role = 1; g.clicks = 4; (g.feature("crew") as Crew).opened = true; if "--strip" in a: main._toggle("yard")
	if "start" in a: await snap("start"); g.clicks = 12; r.bank = 10.0; await snap("start2", 0.8)
	g.clicks = 40; g.shifts_worked = 3
	if "few" in a: await stand([7, 2], 60.0, 1, 0, 0, [2, 0]); await snap("few"); await stand([12, 7, 3], 60.0, 2, 0, 0, [4, 0]); await snap("few2")
	if "mid" in a: await stand([48, 41, 33, 24, 16, 6], 240.0, 7, 0, 0, [7, 2]); await snap("mid"); shop().roll.go(170.0, false); await snap("mid2"); shop().roll.go(9999.0, false); await snap("mid3")
	if "late" in a:
		var l := []; for k in 20: l.append(330 - k * 15)
		await stand(l, 90.0, 11, 9, 6, [44, 12]); await snap("late"); shop().roll.go(250.0, false); await snap("late2")
	if "perks" in a:
		var p: Perks = g.feature("perks"); await stand([120, 110, 100, 90, 77, 60, 44, 31, 12], 90.0, 11, 5, 7, [20, 5]); for id in ["long", "first", "keep", "night", "night"]: p.learn(id)
		shop().refresh(); shop().roll.go(9999.0, false); await snap("perks"); shop().roll.go(roundf(shop().bands[-1].y) + 8.0, false); await snap("perks2")
	if "prestige" in a:        # on the way there, ready, asked once more, the moment itself and the perks after it
		await stand([48, 41, 33, 24, 16, 6], 240.0, 7, 2, 0, [7, 2]); await snap("next"); main.panels.open("rebuild"); await snap("pr_need")
		await stand([120, 110, 100, 90, 77, 60, 44, 31, 12], 90.0, 11, 5, 0, [20, 5]); raid.stars.assign([3, 2, 1, 1, 1]); r.rank = 1; g.boosts(); shop().refresh(); await snap("ready", 1.6); main.panels.open("rebuild"); await snap("pr_ready"); main.over().find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Prestige")[0].pressed.emit(); await snap("pr_ask")
		main._do("rebuild", 0); await snap("pr_moment", 1.0); await snap("pr_moment2", 1.4); if main.crown: await main.crown.done
		await snap("pr_perks"); main.over().shut(false); await snap("pr_after")
	if "buy" in a:
		await stand([48, 41, 33, 24, 16, 6], 480.0, 7, 0, 0, [7, 2]); for k: String in ["s4", "s3", "crowbar"]: shop()._buy(shop().cards[k])
		for i in 5: await snap("buy%d" % i, 0.05 if i == 0 else 0.16)
		await wait(1.0); r.bank = maxf(r.bank, r.price(6) * 1.1); shop().refresh(); shop()._see(shop().cards.s6, false); await wait(0.1); shop()._buy(shop().cards.s6); for i in 4: await snap("open%d" % i, 0.05 if i == 0 else 0.16)
	if "tips" in a:
		await stand([48, 41, 33, 24, 16, 6], 240.0, 7, 0, 1, [7, 2]); var x := 20.0; var y := 20.0
		for k: String in ["s0", "s5", "s6", "s9", "crowbar", "luck", "guns", "tools", "fresh"]:
			var c := PanelContainer.new(); c.add_theme_stylebox_override("panel", Kit.flat(Color("0d1428"), 7, Pal.GOLD_D, 10, 5)); c.add_child(shop().goods.tip(shop().cards[k])); main.add_child(c); await get_tree().process_frame; if y + c.size.y > 700.0: y = 20.0; x += 310.0
			c.position = Vector2(x, y); y += c.size.y + 10.0
		await snap("tips")
	print("DONE"); get_tree().quit()
