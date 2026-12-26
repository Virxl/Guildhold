extends "res://dev/winhands.gd"
## The step about a clan with a real mouse: Later puts it off, so does closing the page, and there is always a step that leads somewhere. click firstclick
func _ready() -> void:
	for e in ["", ".bak"]: if FileAccess.file_exists("user://firstclick.json" + e): DirAccess.remove_absolute("user://firstclick.json" + e)
	(load("res://main.gd") as GDScript).set("inside", true); await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.4); var g: Game = main.game; g.reset(); g.made = true; g.me.name = "Wren"; var r := g.rules
	for q: Dictionary in g.first.goals: if q.id not in ["guild", "raid", "supply", "train", "fight", "next", "gear"]: g.met.append(q.id)
	g.met.append("quest"); g.clicks = 200; g.shifts_worked = 1; r.lv[0] = 20; r.lv[1] = 8; r.lv[2] = 5; r.lv[3] = 2; r.best = 3; r.bank = 0.0; r.rate(); f().had.clicks = 200.0; g.boosts(); await wait(3.0)
	while not f().ready().is_empty(): f().collect_all()
	await wait(0.6); var p: Control = main.plaque; ok(g.goal_now().id == "guild" and p.visible and p.title == g.goal_now().title, "asked for a guild: " + p.title); ok(p.later.is_visible_in_tree() and on_screen(p.later.get_global_rect()) and p.get_global_rect().encloses(p.later.get_global_rect()), "with a button to put it off")
	var most: float = p.size.x - 164.0; ok(Kit.sans().get_string_size(p.help, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x < most and Kit.serif().get_string_size(p.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x < most, "the words fit beside it")
	await click(mid(p.later)); await wait(0.5); ok(g.goal_now().id != "guild" and p.visible and p.title != "" and p.help != "" and not p.later.visible, "another step at once: %s, %s" % [p.title, p.help]); ok(not main.panels.visible, "and no page opens"); ok(main.icons.company.visible, "the guild page stays in the menu")
	var id: String = main._wanted(); ok(id != "" and (id in ["chest", "shift", "goals"] or main.side.shop.cards.has(id)), "it points at something that is there: " + id)
	# opening the page and closing it again is an answer too
	g.later.clear(); await wait(0.5); ok(g.goal_now().id == "guild", "it comes back"); await click(Vector2(p.global_position.x + 60, mid(p).y)); await wait(0.5); ok(main.panels.visible and main.panels.kind == "company", "a click on the step opens the guild page"); await key(KEY_ESCAPE); await wait(0.8); ok(not main.panels.visible and g.goal_now().id != "guild" and p.visible, "closed without a guild: on with %s" % p.title)
	# a clan of your own, and the next step follows
	g.later.clear(); (g.feature("guild") as Guild).create("Iron Wolves", 1, 1); main._people(); await wait(3.2); ok(g.goal_now().id == "raid" and main.icons.raid.visible and not main.clan.visible, "then the raid, and the tasks of the guild wait: %s" % g.goal_now().id)
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
func f() -> Goals: return main.game.feature("goals")
