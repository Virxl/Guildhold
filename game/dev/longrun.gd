extends "res://dev/careclick.gd"
## Lets a late town run by itself for many hours and looks for anything that grows; then measures what each part of a quiet frame costs.
## godot --headless res://dev/longrun.tscn -- --offscreen --save=user://careclick.json [--seconds=60]
func look() -> Array: return [int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), int(OS.get_static_memory_usage() / 1024.0)]
## Into user://longrun.txt at once, so that a run that is stopped on a busy PC has said something.
var lines := PackedStringArray()
func tell(x: String) -> void: lines.append(x); var f := FileAccess.open("user://longrun.txt", FileAccess.WRITE); f.store_string("\n".join(lines)); f.close(); print(x)
## How many nodes there are of each kind and in what.
func count() -> Dictionary:
	var out := {}
	for c: Node in get_tree().root.find_children("*", "", true, false):
		var up: Node = c; while up and not up.get_script(): up = up.get_parent()
		var k := "%s in %s" % [c.get_class(), up.get_script().get_global_name() if up and up.get_script().get_global_name() != "" else up.name if up else ""]; out[k] = int(out.get(k, 0)) + 1
	return out
func _ready() -> void:
	town("Wren"); var secs := 60.0; for a in OS.get_cmdline_user_args(): if a.begins_with("--seconds="): secs = float(a.trim_prefix("--seconds="))
	await get_tree().process_frame; main = load("res://main.tscn").instantiate(); main.slot = -1; main.inside = true; get_parent().add_child(main); get_tree().current_scene = main; await wait(2.0); var g: Game = main.game; main.visits.set_process(true)
	var hours := 0.0; var next := 0.0; var all := []; var t0 := Time.get_ticks_msec(); var first_ := {}; var pages := ["yard", "company", "raid", "gear", "goals", "settings"]; var at := 0
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		for i in 16: g.skip += 55.0; hours += 55.0 / 3600.0; g.advance(g.now())
		await get_tree().process_frame
		if hours >= next:
			main._do("buy", -1); main._go(pages[at % 6]); await get_tree().process_frame; await get_tree().process_frame; at += 1; main._close_page(); if main.pop.visible: main.pop.shut()
			next += 0.5; if at == 12: first_ = count()
			if at % 12 == 0: await wait(0.4); all.append([snappedf(hours, 0.1)] + look()); tell("%s h: nodes %d, orphans %d, objects %d, resources %d, memory %d KB" % all[-1])
	if all.size() > 4: var a: Array = all[all.size() / 3]; var b: Array = all[-1]; ok(b[1] <= a[1] + 30, "nodes grow: %d to %d" % [a[1], b[1]]); ok(b[2] <= a[2] + 5, "orphans grow: %d to %d" % [a[2], b[2]]); ok(b[3] <= a[3] * 1.06 + 50, "objects grow: %d to %d" % [a[3], b[3]]); ok(b[5] <= a[5] * 1.10, "memory grows: %d to %d KB" % [a[5], b[5]])
	await wait(0.5); var lost := {}
	for i: int in Node.get_orphan_node_ids(): var o := instance_from_id(i) as Node; if o and o.get_parent() == null: var k := "%s %s%s" % [o.get_class(), o.get_script().get_global_name() if o.get_script() else "", " \"%s\"" % o.text if o is Label else ""]; lost[k] = int(lost.get(k, 0)) + 1
	for k: String in lost: tell("never freed: %d x %s" % [lost[k], k])
	var now_ := count(); for k: String in now_: if now_[k] > first_.get(k, 0) + 1: tell("more of %s: %d, was %d" % [k, now_[k], first_.get(k, 0)])
	await wait(1.0); var parts := {"frame": func() -> void: main._process(0.001), "advance": func() -> void: g.advance(g.now()), "best_buy": func() -> void: g.rules.best_buy(), "poll": func() -> void: g.feature("guild").link.poll(g.feature("guild").profile), "week": func() -> void: main._week(), "place": func() -> void: main._place(), "place_act": func() -> void: main._place_act(), "hover": func() -> void: main._hover(), "fit_page": func() -> void: main._fit_page(), "visits": func() -> void: main.visits.tick(), "side.refresh": func() -> void: main.side.refresh(), "tracker": func() -> void: main.tracker.tick(), "marks": func() -> void: main._marks(g.feature("raid")), "top": func() -> void: main.top.put(g), "clan": func() -> void: main.clan.put(g.feature("guild")), "head": func() -> void: main.head.put(g.feature("raid")), "unlock": func() -> void: main._unlock(), "goals": func() -> void: main._goals(), "point": func() -> void: main._point(), "save": func() -> void: g.save()}
	for f: Feature in g.features: parts["passed " + f.id()] = func() -> void: f.passed(0.02, true)
	for f: Node in [main.world] + main.world.get_children() + main.find_children("*", "", true, false): if f.has_method("_process") and f.is_processing() and f != main and f.is_inside_tree(): var s: String = f.get_script().get_global_name() if f.get_script() else f.get_class(); s = "process " + (s if s != "" else str(f.get_script().resource_path.get_file(), "/", f.name)); parts.get_or_add(s, func() -> void: f._process(0.02))
	for k: String in parts:
		var a := Time.get_ticks_usec(); for i in 20: (parts[k] as Callable).call()
		var us := (Time.get_ticks_usec() - a) / 20.0; if us > 15.0: tell("%6.0f us  %s" % [us, k])
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
