extends SceneTree
## godot --headless --path . --script res://dev/test_town.gd     The buildings of the town grow with their levels: when, with what effect, and back again after a prestige.
var bad := 0; var n := 0
func ok(b: bool, what: String) -> void:
	n += 1
	if not b: bad += 1; print("FAIL ", what)
func looks(w: World) -> Array: return w.stations.map(func(s: Station) -> int: return s.step)
func rises(w: World) -> int: return w.stations.reduce(func(sum: int, s: Station) -> int: return sum + s.rises, 0)
func _init() -> void: _run()
func _run() -> void:
	await process_frame; var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
	# the steps
	ok(Station.STEPS.size() * Vista.EACH == Rules.STATIONS, "steps for every business")
	for k in Rules.STATIONS:
		var at: Array = Station.STEPS[k / 5]; ok(at.size() == 4 and at[0] == 1, "%d has four looks" % k); ok(Station.look_at_level(k, 0) == 0 and Station.look_at_level(k, 2147483647) == 3, "%d has no look outside" % k)
		for i in 4: ok(Station.look_at_level(k, at[i]) == i and (i == 0 or Station.look_at_level(k, at[i] - 1) == i - 1), "%d changes at level %d" % [k, at[i]])
	# every look can be built, moved and changed into every other
	for k in Rules.STATIONS:
		var s := Station.new().setup(k, 0); root.add_child(s); var count := []
		for look in [1, 2, 3, 2, 1, 0, 3, 0]: s.grow(look, true); ok(s.step == look, "%d is look %d" % [k, look]); for i in 3: s._process(0.1)
		for look in 4: s.grow(look, true); count.append(s.get_child_count())
		s.grow(0, true); s.grow(3, true); ok(s.get_child_count() == count[3], "%d leaves nothing behind" % k); ok(s.rises == 0, "%d changes quietly" % k); s.free()
	for vista: bool in [false, true]:
		var w: World = Vista.new() if vista else World.new(); root.add_child(w); w.setup(1920); var name_ := "vista" if vista else "strip"; var r := Rules.new()
		# loading: the right look at once
		for k in 12: r.lv[k] = 26 - k * 2
		w.set_yard(12, true, r.lv); ok(looks(w) == range(12).map(func(k: int) -> int: return Station.look_at_level(k, r.lv[k])), "%s: loaded %s" % [name_, looks(w)]); ok(rises(w) == 0 and w.stations.all(func(s: Station) -> bool: return s.scale == s.full), name_ + ": loading shows no effect")
		w.set_levels(r.lv); ok(rises(w) == 0, name_ + ": the same levels change nothing")
		r.lv[3] = 49; w.set_levels(r.lv, true); ok(rises(w) == 0, name_ + ": quiet when told"); r.lv[3] = 50; w.set_levels(r.lv); ok(w.stations[3].step == 3 and w.stations[3].rises == 1 and rises(w) == 1, name_ + ": one step, one effect")
		var s := w.stations[3]; for i in 90: await create_timer(0.01).timeout
		ok(s.scale.is_equal_approx(s.full), "%s: it stands still again %s" % [name_, s.scale]); r.lv[3] = 51; w.set_levels(r.lv); ok(s.rises == 1, name_ + ": no effect between steps")
		# a new one is small, also when several levels come at once
		r.lv[12] = 1; w.set_yard(13, false, r.lv); ok(w.stations[12].step == 0 and w.stations[12].rises == 0, name_ + ": a new one starts small")
		# still pictures
		w.set_motion(false); r.lv[12] = 10; w.set_levels(r.lv); ok(w.stations[12].step == 1 and w.stations[12].rises == 0, name_ + ": no effect without motion"); w.set_motion(true)
		# prestige
		r = Rules.new(); w.set_yard(0); w.set_yard(1, false, r.lv); ok(looks(w) == [0], "%s: small again after a prestige: %s" % [name_, looks(w)]); r.lv[0] = 30; w.set_levels(r.lv); r.lv[0] = 1; var had := rises(w); w.set_levels(r.lv); ok(looks(w) == [0] and rises(w) == had, name_ + ": going back shows no effect")
		w.set_yard(5, true); ok(w.stations[4].step == Station.FULL, name_ + ": without levels the full look"); w.set_yard(3, true, PackedInt32Array([1])); ok(w.stations.size() == 3, name_ + ": short lists are fine"); w.free()
	# the light in its windows at night follows a building that grows
	var night := Vista.new(); root.add_child(night); night.setup(1920); night.set_yard(5, true, PackedInt32Array([1, 1, 1, 1, 1])); var house := night.stations[3]
	var lamps := func() -> Array: return house.get_children().filter(func(q: Node) -> bool: return q is Daylight.Light)
	for i in 3: await process_frame
	ok(lamps.call().size() == 1, "a light for the bakery"); var few: int = house.panes.size(); night.set_levels(PackedInt32Array([1, 1, 1, 50, 1]))
	for i in 3: await process_frame
	ok(lamps.call().size() == 1, "one light still, after it has grown"); ok(house.step == 3 and house.panes.size() != 0 and house.panes.size() != few, "its new windows, not the old ones: %d and %d" % [few, house.panes.size()]); night.free()
	# through the game: what a save says is what stands there
	var g := Game.new(c); g.path = "user://test_town.json"; for f in [g.path, g.path + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	g.start(); for k in 4: g.rules.lv[k] = [27, 12, 9, 1][k]
	g.rules.best = 3; g.save(); var o := Game.new(c); o.path = g.path; ok(o.load_save(), "it loads"); var v := World.new(); root.add_child(v); v.setup(1920); v.set_yard(o.rules.best + 1, true, o.rules.lv); ok(looks(v) == [2, 1, 0, 0] and rises(v) == 0, "after loading: %s" % [looks(v)]); v.free()
	# the steps of the hill: every house in its own row, the next site marked, and everybody among the houses of their own step
	var h := Vista.new(); root.add_child(h); h.setup(1280); h.fit(Rect2(0, 0, 1280, 720), Vector2i(1280, 720)); h.set_yard(20, true); var last := 0.0
	for k in 20: ok(h.stations[k].get_parent() == h.rows[h.step_of(k)], "%d stands in its row" % k)
	for s in 4: for e in range(1, Vista.EACH): var a := h.slot(s * Vista.EACH + e - 1); var b := h.slot(s * Vista.EACH + e); ok(b.x - a.x > 90.0 and is_equal_approx(a.y, b.y), "step %d: room between %d and %d" % [s, e - 1, e])
	var sizes: Array = range(4).map(func(s: int) -> float: return h._size(s * Vista.EACH + 1)); ok(sizes[0] > sizes[1] and sizes[1] > sizes[2] and sizes[2] > sizes[3], "smaller the farther off: %s" % [sizes]); ok(h._size(0) > sizes[0], "the chest is the largest")
	ok(not h.lot.visible, "no site once all are built"); h.set_yard(4, true); ok(h.lot.visible and h.lot.position.distance_to(h.slot(4)) < 30.0, "the next site is marked: %s, %s" % [h.lot.position, h.slot(4)])
	h.set_yard(20, true); h.set_people(range(6).map(func(i: int) -> Dictionary: return {name = "P%d" % i, cloak = Color.RED, flame = Color.ORANGE, look = {role = i % 3}}))
	for p in h.people: ok(p.get_parent() == h.folk or p.get_parent() in h.crews, "everybody has a place")
	ok(h.people[0].get_children().any(func(q: Node) -> bool: return q is Vista.Mark) and not h.people[1].get_children().any(func(q: Node) -> bool: return q is Vista.Mark), "only you are marked")
	# a new house: one short effect, and none without motion
	var bursts := func() -> int: return h.stations.reduce(func(sum: int, s: Station) -> int: return sum + s.get_children().filter(func(q: Node) -> bool: return q is Station.Burst and not q.is_queued_for_deletion()).size(), 0)
	h.set_motion(true); h.stations[2].burst(1.0); ok(bursts.call() == 1, "an effect"); for i in 12: for q in h.stations[2].get_children(): if q is Station.Burst: q._process(0.1)
	ok(bursts.call() == 0, "it ends by itself"); h.set_motion(false); h.stations[2].burst(1.0); ok(bursts.call() == 0, "none without motion")
	# the place of a fight, and back again
	var was := [h.tower_x, h.ts, h.front0, h.town.position.x]; h._arena(true); ok(h.tower_x > was[0] and h.ts > was[1] and h.veil.visible and not h.crews[1].visible, "the fight is out on the road"); h.end_raid(); ok([h.tower_x, h.ts, h.front0, h.town.position.x] == was and not h.veil.visible and h.crews[1].visible, "all is back after it"); h.free()
	print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
