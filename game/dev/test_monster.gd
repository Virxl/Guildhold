extends SceneTree
## godot --headless --path . --script res://dev/test_monster.gd     Every boss can be drawn, moved and beaten in both of its forms, and stands where the others think it does.
var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func _init() -> void:
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json")); ok(c.weeks.size() == 12, "twelve bosses"); var seen := {}
	for i in 12:
		var k: String = c.weeks[i].silhouette; var t := Tower.new(); root.add_child(t); t.show_state(k, 0.5, 4, false, i); var b := t.beast; ok(b != null and b.kind == k and b.grim == (i >= 6), "%d is a %s" % [i, k]); seen["%s%s" % [k, b.grim]] = true
		ok(t.top() > 80.0 and t.top() < 170.0 and t.span().x < -40.0 and t.span().y > 40.0, "%s: %s, %.0f tall" % [k, t.span(), t.top()]); ok(t.mouth().y < -20.0 and -t.mouth().y < t.top(), k + ": blows land on it"); ok(i < 6 or t.top() > Monster.tall(k, false), k + " is larger the second time")
		for act: String in ["roar", "strike", "breath", "hurt"]:
			b.do(act); ok(b.act == act, "%s: %s" % [k, act])
			for j in 80: b.step(0.03); for v: Vector2 in [b.mouth(), b.fist()]: if not v.is_finite() or v.length() > 260.0: ok(false, "%s: %s goes to %s" % [k, act, v])
			ok(b.act == "", "%s: %s is over" % [k, act])
		t.show_state(k, 0.5, 4, false, i); ok(t.beast == b, "nothing is built again without need"); b.do("fall"); for j in 100: b.step(0.03)
		ok(b.fallen and not b.rig.visible, k + " is gone"); b.do("roar"); ok(b.act == "fall", "and stays gone"); t.show_state(k, 1.0, 4, true, i); ok(t.finished and not t.beast.visible, "gold is left"); ok(t.beast == b and is_instance_valid(b), "the fight still holds the same one"); t.show_state(k, 0.0, 4, false, i); ok(t.beast.visible and not t.beast.fallen, "and it can be fought again"); t.free()
	for r in 4:        # people: the cape, the shield on the back, a walk that stays on the ground, and a blow of each class that comes home
		var p := Person.new().setup("", Color.RED, Color.WHITE, 0, {skin = 1, hair = 1, tint = 1, hat = 1, beard = 0, role = r}); root.add_child(p); ok(p.cape.pull == 1.0, "both hands free"); if r < 3: p.armed(); ok(p.cape.pull == 0.0, "the shield is in the hand, not on the back"); p.hold("arm")
		p.set_job(Person.Job.WALK); p.goal = 400.0; var most := 0.0; for i in 60: p.step(0.033); for l in p.legs: most = maxf(most, l.position.y - Person.HIP[r])
		ok(p.position.x > 20.0 and most <= 0.001 and p.arm2.visible and p.head.gaze == 0.0, "class %d walks, and looks where it goes: %s" % [r, [p.position.x, most, p.arm2.visible, p.head.gaze]]); p.set_job(Person.Job.REST); p.goal = p.position.x; var looks := {}; for i in 600: p.step(0.033); looks[p.head.gaze] = true
		ok(looks.size() == 3 and not p.arm2.visible and p.legs[0].rotation == 0.0 and absf(p.body.rotation) < 0.05, "at rest it stands still and looks around: %s" % [looks.keys()])
		if r < 3:
			p.armed(); p.once = true; var k: String = ["shoot", "cast", "strike"][r]; p.pose(k, 0.0); var far := 0.0; var from := p.arm.rotation; for i in 40: p.pose(k, 0.033); far = maxf(far, absf(p.arm.rotation - from)); ok(p.arm.rotation == p.arm.rotation and is_finite(p.cape.rotation), "it can be drawn")
			ok(far > (0.1 if r == 0 else 0.7), "%s is a real move: %.2f" % [k, far]); p.pose("stand", 0.033); ok(absf(p.rotation) < 0.01 and absf(p.cape.rotation) < 0.05, "and then it stands again")
		p.free()
	ok(seen.size() == 12, "no two are the same: %d" % seen.size()); ok(Tower.second(6) and not Tower.second(12) and Tower.second(23), "and so on after the twelfth"); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
