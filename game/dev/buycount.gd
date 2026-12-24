extends SceneTree
## buy_count() against the plain sum of cost(): the same number in every case.
func _init() -> void:
	var g: Object = load("res://game.gd").new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); var raid: Object = g.feature("raid"); var bad := 0; var n := 0
	g.met.append("grown"); g.made = true
	for done in 11:
		raid.old_stars.assign(range(done).map(func(_i: int) -> int: return 1))
		for p in range(0, 60, 7): for z in range(0, 40, 2):
			for b in 3:
				raid.paid[b] = p; raid.lv[b] = p; g.rules.bank = pow(10.0, z); var most := maxi(1, ceili(raid.short(b) / float(raid.PACK))); var k := 1
				while k < most and g.rules.bank >= raid.cost(b, (k + 1) * raid.PACK): k += 1
				n += 1; if raid.buy_count(b) != k * raid.PACK: bad += 1
	print("RESULT %d checks, %d failed" % [n, bad]); quit()
