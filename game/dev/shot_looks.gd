extends "res://dev/shot_thumbs.gd"
## The card pictures of some businesses at all four looks: shot_looks.tscn -- --offscreen
func _ready() -> void:
	await clear(Vector2i(4 * 160 + 10, 6 * 108 + 6)); var n := 0
	for k in [0, 1, 6, 10, 13, 18]: for look in 4: one("s%d@%d" % [k, look], Vector2(10 + (n % 4) * 160, 8 + int(n / 4.0) * 108), Vector2(150, 84)); n += 1
	await settle(); await snap("t_looks"); print("DONE"); get_tree().quit()
