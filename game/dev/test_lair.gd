extends SceneTree
## godot --headless --path . --script res://dev/test_lair.gd     Every boss has a place of its own, and it can be painted in every size.
var log_ := ""; var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func _init() -> void:
	ok(Lair.PLACES.size() == 12 and Lair.NEAR.size() == 12, "twelve places"); var seen := {}; var most := 0.0; var all := 0.0; var tris := 0
	for z: Array in [[180.0, 0.0, 90.0, true], [350.0, 120.0, 95.0, false], [700.0, 200.0, 150.0, false], [60.0, 0.0, 40.0, true]]:
		for i in 12:
			var t := Time.get_ticks_usec(); var a := Lair.of(Lair.key(i, z[0], z[1], z[2], z[3])); var ms := (Time.get_ticks_usec() - t) / 1000.0; most = maxf(most, ms); all += ms; if z[0] < 400.0 and z[0] > 100.0: log_ += " %d:%d/%dk" % [i, ms, a[0].surface_get_arrays(0)[0].size() / 3000]
			for q in 2:
				var m: Mesh = a[q]; ok(m != null and m.get_surface_count() == 1, "%d has land: %s" % [i, z]); var v: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]; var fine := true; for p in v: if not p.is_finite(): fine = false
				ok(fine, "%d stays finite" % i); tris = maxi(tris, v.size() / 3); if q == 0: seen["%d %d" % [v.size(), z[0]]] = true; var box := m.get_aabb(); ok(box.position.x <= -z[0] and box.end.x >= z[0] and box.end.y > 25.0, "%d fills the picture" % i)
			var air := Lair.Air.new(); root.add_child(air); air.put(a[2] + a[3]); for k in 50: air.step(0.3)
			for q: Node2D in air.get_children(): if not q.position.is_finite() or q.modulate.a < 0.0: ok(false, "%d: something flies away" % i)
			air.free(); ok(Lair.of(Lair.key(i, z[0], z[1], z[2], z[3]))[0] == a[0], "%d is painted once" % i)
	ok(Lair.key(12, 90.0, 0.0, 9.0, true) == Lair.key(0, 90.0, 0.0, 9.0, true), "the thirteenth is the first again"); ok(seen.size() == 48, "no two are the same"); print("RESULT %d checks, %d failed, longest %.0f ms, all 48 %.0f ms, %d triangles %s" % [n, bad, most, all, tris, log_]); quit(1 if bad else 0)
