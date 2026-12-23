class_name Orders extends Feature
## The favors for towns are set aside for now. What a character has already earned with them stays, and is saved again.

var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/orders.json"))
var n: Dictionary = data.rules
var kept := {}                       # all that was saved, as it was
var goodwill: Array[int] = []


func id() -> String: return "orders"
func reset() -> void: kept = {}; goodwill.resize(12); goodwill.fill(0)
func to_dict() -> Dictionary: return kept
func from_dict(d: Dictionary) -> void:
	reset(); kept = d.duplicate(true)
	if d.get("goodwill") is Array: for i in mini(12, d.goodwill.size()): goodwill[i] = clampi(int(Raid._num(d.goodwill[i])), 0, 1000000)


func step(t: int) -> int:
	var s := 0
	for g: float in n.steps: if goodwill[t] >= int(g): s += 1
	return s + int((goodwill[t] - int(n.steps[-1])) / float(n.further)) if s == n.steps.size() else s
func percent(t: int, s: int) -> int:
	if s <= 0: return 0
	var row: Array = n[data.towns[t].gives]; var p := int(row[mini(s, row.size()) - 1]) + maxi(0, s - row.size()) * int(n.further_pct)
	return mini(p, 40) if data.towns[t].gives == "price" else p
func _all(gives: String, k := -1) -> float:
	var f := 1.0
	for t in 12:
		var w: Dictionary = data.towns[t]
		if w.gives == gives and goodwill[t] > 0 and (k < 0 or not w.has("stations") or float(k) in w.stations): f *= 1.0 + percent(t, step(t)) / 100.0 * (-1.0 if gives == "price" else 1.0)
	return f
func rate_factor(k: int) -> float: return _all("rate", k) * _all("all")
func price_factor(_k: int) -> float: return _all("price")
func shift_factor() -> float: return _all("shift")
