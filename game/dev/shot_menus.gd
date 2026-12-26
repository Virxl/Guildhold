extends Node
## Every menu in one run: w8.sh menus pics shot_menus --save=user://shot_menus.json at=late show=yard,gear.ring,goals,goals.1,goals.2,company.hall,settings.display,pop.rebuild [tag=960] --window=1280x720
## at: first (a few minutes in), early (the first raids) or late (some weeks in). After the dot: the tab, or for pop the window. "scroll" after another dot moves the page down. Writes user://m_<at>_<page><tag>.png
var main: Node
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _ready() -> void:
	var a := {}; for x in OS.get_cmdline_user_args(): if x.contains("=") and not x.begins_with("--"): a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	var at: String = a.get("at", "late"); var f := "user://shot_menus.json"; for e in ["", ".bak"]: if FileAccess.file_exists(f + e): DirAccess.remove_absolute(f + e)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = f; g.reset(); _stand(g, at, a); g.save(); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(float(a.get("start", "6.5")))        # the notes at the start are gone by then
	for p: String in str(a.get("show", "yard")).split(","):
		var q := p.split("."); var part := q[1] if q.size() > 1 else ""
		if q[0] == "gear": GearPage.slot = part if part != "" else "weapon"
		if q[0] == "pop": main.panels.open(part, {hours = 9.0, supplies = 4.2e18} if part == "away" else {n = 2, cash = 3.1e17, bags = 3, first = true, part = 0.42, drops = [{id = "boss2", n = 2}, {id = "mithril", n = 5}, {id = "iron", n = 8}, {id = "steel", n = 3}, {id = "weapon4", n = 1}, {id = "boss1", n = 1}, {id = "silver", n = 2}]} if part == "lit" else null)
		else:
			if q[0] != main.opener or q[0] == "yard": main._go(q[0]); await wait(0.3)
			match q[0]:
				"gear": main.panels.find_children("*", "GearPage", true, false)[0].look_at_place(GearPage.slot)
				"goals": main.panels.find_children("*", "GoalsPanel", true, false)[0].show_tab(int(part))
				"company" when part == "edit": var pg: GuildPage = main.panels.find_children("*", "GuildPage", true, false)[0]; pg.editing = true; pg._build()
				"company": if part != "": main.panels.find_children("*", "GuildPage", true, false)[0].turn(part)
				"settings": if part != "": main.panels.part = part; main.panels.due = "settings"; main.panels.open("settings")
		await wait(0.9); if q.size() > 2: for s: ScrollContainer in main.find_children("*", "ScrollContainer", true, false): if s.is_visible_in_tree(): s.scroll_vertical = int(q[2]); 
		if a.has("over"): var e := InputEventMouseMotion.new(); var xy: PackedStringArray = str(a.over).split("x"); e.position = Vector2(float(xy[0]), float(xy[1])); e.global_position = e.position; Input.parse_input_event(e)
		if a.has("ask"): for o: RaidPanel.Off in main.panels.find_children("*", "RaidPanel", true, false)[0].find_children("*", "", true, false).filter(func(c: Node) -> bool: return c is RaidPanel.Off): o._ask(true)        # "Call off the raid?"
		if a.has("new"): for k: String in str(a.new).split("+"): main.icons[k].shine()        # as it is before the first visit
		await wait(float(a.get("rest", "0.5"))); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://m_%s_%s%s.png" % [at, p.replace(".", "_"), a.get("tag", "")])
		if q[0] == "pop": main.pop.shut(false); await wait(0.2)
	print("DONE"); get_tree().quit()


func _stand(g: Game, at: String, a: Dictionary) -> void:
	var r := g.rules; g.made = true; g.me.name = "Wren"; g.me.role = int(a.get("role", "1")); g.me.hat = 1; g.me.cloak = 6; g.me.hair = 4; g.met.append("grown"); g.settings.motion = true; for q: Dictionary in g.first.goals: g.met.append(q.id)
	var raid: Raid = g.feature("raid"); var arm: Armory = g.feature("armory"); var gl: Guild = g.feature("guild")
	var lv: Array = {first = [12, 6, 2], early = [44, 38, 33, 28, 22, 14, 6], late = [125, 120, 110, 105, 100, 95, 90, 80, 75, 70, 65, 55, 50, 45, 40, 30, 25, 20, 10, 5]}[at]
	for k in 20: r.lv[k] = lv[k] if k < lv.size() else 0
	r.best = lv.size() - 1; g.yard_high = r.best; g.clicks = {first = 140, early = 640, late = 900}[at]; g.shifts_worked = {first = 2, early = 12, late = 30}[at]; r.life = {first = 4e3, early = 5e7, late = 4e19}[at]
	if a.has("solo"): raid.lv.assign([14, 22, 9]); r.rate(); r.bank = r.rate() * 60.0; return        # before there is a clan
	gl.create("Iron Wolves", 3, 1); var s := gl.state(); raid.lv.assign({first = [0, 0, 0], early = [14, 22, 9], late = [92, 104, 88]}[at]); if at == "first": g.boosts(); r.rate(); r.bank = r.rate() * 60.0; return
	var won: int = 3 if at == "late" else 1
	for i in won: g.road.append({n = i, star = 1, cash = 1e7, bags = 4, at = g.now() - 90000.0 * (won - i), first = true, part = 1.0, drops = [], roll = 5}); s.won[str(i)] = 1; g.week_n = i + 1; r.tools += 1
	s.renown = 150 if at == "late" else 20; for i in range(1, 5): s._add("p%d" % i, {name = ["Rowan", "Clara", "Mateo", "Hanna"][i - 1], role = i % 3, look = {skin = i % 6, hair = i % 6, tint = i % 5, hat = i % 4, beard = 0, cloak = i % 11, flame = 1}}, g.now() - 5000.0 * i); s.members["p%d" % i].points = 900 / i; s.members["p%d" % i].rank = "officer" if i < 3 else "member"
	for k in 6: s.lv[k] = (2 if at == "late" else 0) + k % 3; s.act(gl.link.me, "donate", {k = k}, g.now()); s.act("p1", "donate", {k = k}, g.now()); s.act("p2", "donate", {k = k}, g.now())
	var stage: String = a.get("stage", "fight"); for i in 6: s.act([gl.link.me, "p1", "p1", "p2", gl.link.me, "p1"][i], "say", {text = ["Hello everybody", "Hi! Supplies are done for this week.", "Next we should build the Training yard, it is almost full.", "I can give some gold tonight", "Good, then we start the raid tomorrow", "Ok"][i]}, g.now() - 900.0 + i * 100.0)
	if stage == "pick": return
	raid.start(won); for b in 3: s._bring(gl.link.me, b, 4 + b * 2 if stage != "fight" else 999, g.now()); s._bring("p1", b, 5, g.now())
	if stage == "fight": for i in 3: s.act(gl.link.me, "hit", {gear = raid.strengths()}, g.now()); s.act("p1", "hit", {gear = [30, 40, 30]}, g.now())
	if stage == "fight": s.raid.hp = s.raid.most * 0.56; s.raid.quarters = 1
	var tier := 4 if at == "late" else 1; for q: Dictionary in Armory.all: if q.tier <= tier and (at == "late" or q.slot in ["weapon", "helmet"]): arm.own[q.id] = true
	arm.wear_best(); var n := 0; for m: String in Armory.mats: n += 1; if at == "late" or n < 3 or m == "boss0": arm.give(m, 7 + n * 5 % 23 + (14 if m == "mithril" and a.has("rich") else 0))
	g.boosts(); r.rate(); r.bank = r.rate() * 500.0; if a.has("calm"): for i in 4: g.feature("goals").collect_all()
	s.chest.n = 9; s._count(s.goals[0].kind, gl.link.me, 5, g.now()); s._count(s.goals[1].kind, gl.link.me, 3, g.now()); s.act(gl.link.me, "edit", {notice = "Supplies first, then we attack together."}, g.now()); r.bank = r.rate() * 500.0
