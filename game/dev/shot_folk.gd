extends "res://dev/shot_pages.gd"
## Pictures of the gang, the settings and the floating panels: check shot_folk --save=user://shotpages.json [early|middle|late] [gang] [settings] [pops] [--strip] [--window=1280x720]
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var when := "middle"; for x: String in ["early", "middle", "late"]: if x in a: when = x
	for x in a: if x.begins_with("--window="): tag = "_" + x.trim_prefix("--window=")
	for f in ["user://shotpages.json", "user://shotpages.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	if "--strip" in a: tag = "_strip"
	tag = "_" + when + tag; DirAccess.make_dir_recursive_absolute("res://shots"); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); await wait(1.0)
	g = main.game; raid = g.feature("raid"); g.made = true; g.me.name = "Rowan"; g.me.role = 1; g.clicks = 40; g.shifts_worked = 3; var crew: Crew = g.feature("crew"); crew.opened = true; main.talk_at = 9e12; g.crew_at = g.now(); g.feature("events").next = 1e9
	match when:
		"early":
			g.rules.lv[0] = 8; g.rules.lv[1] = 6; g.rules.lv[2] = 6; g.rules.best = 2; g.crew = 3; g.rules.rate(); g.goal_step(); g.boosts(); main.world.set_yard(3, true); main._people(); main.speech.visible = false
		"middle": stand(4, [0.7, 0.9, 0.5]); for i in 11: crew.hours[i][crew.words.people[i].trade] = 2.0 + 3.7 * i
		"late": stand(15, [0.7, 0.9, 0.5]); g.rules.renewals = 9; g.me.role = 2; for i in 11: crew.hours[i][crew.words.people[i].trade] = 700.0 + 397.0 * i
	g.rules.insight = 40 if when != "late" else 9000; g.rules.life = 1e14 if when != "late" else 1e26; g.boosts()
	if "gang" in a:
		main._toggle("company"); await snap("gang", 1.0); var p: GangPage = main.panels.find_children("*", "GangPage", true, false)[0]; p.cards[1].pressed.emit(); await snap("gang_say", 0.5); p.cards[mini(11, g.crew)].pressed.emit(); await snap("gang_say2", 0.5); main.speech.visible = false
	if "settings" in a:
		main._toggle("settings"); await snap("settings"); main.panels.more = true; main.panels.open("settings"); await snap("settings_more")
	if "pops" in a:
		if g.settings.strip: main._toggle("company")
		else: main._do("page", "yard")
		main.panels.open("class"); await snap("class"); main.panels.open("rebuild"); await snap("rebuild"); main.panels.open("away", {hours = 9.0, supplies = g.rules.rate() * 3e4}); await snap("away", 1.8)
		if when != "early":
			g.rules.renewals = 4 if when == "middle" else 40; var pk: Perks = g.feature("perks"); if when == "late": for id_: String in ["fresh", "first", "night", "long", "keep", "wide"]: pk.levels[id_] = 2
			if when == "late": pk.levels.start = 1
			g.boosts(); main.panels.open("perks"); await snap("perks"); var b: PerksPanel = main.over().find_children("*", "PerksPanel", true, false)[0]; b.cards[1].buy.pressed.emit(); await snap("perks_got", 0.3)
			if when == "late": pk.levels.second = 1; pk.second = 2; main.panels.open("rebuild"); await snap("rebuild_two")
	print("DONE"); get_tree().quit()
