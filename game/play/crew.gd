class_name Crew extends Feature
## Until 0.6 eleven people worked in the town and went along on raids. They are gone. What they had learned stays with whoever had them:
## each business keeps its bonus, and raids keep the points. Nothing is added to it any more.

const N := 11
const ROLES: Array[int] = [1, 2, 0, 1, 0, 2, 1, 0, 0, 2, 1]        # the raid strength each of them helped with
const KIND: Array[int] = [0, 1, 2, 3, 0, 1, 4, 4, 2, 3, 4, 1, 1, 2, 0, 2, 0, 3, 3, 1]        # the kind of work at each business

var factor := PackedFloat64Array()
var points: Array[int] = [0, 0, 0]


func id() -> String: return "crew"
func reset() -> void: factor.resize(Rules.STATIONS); factor.fill(1.0); points = [0, 0, 0]
func any() -> bool: return points.max() > 0
func to_dict() -> Dictionary: return {factor = Array(factor), points = points} if any() else {}
func rate_factor(k: int) -> float: return factor[k]


func from_dict(d: Dictionary) -> void:
	reset()
	if d.get("factor") is Array: for k in mini(factor.size(), d.factor.size()): factor[k] = clampf(_num(d.factor[k], 1.0), 1.0, 1000.0)
	if d.get("points") is Array: for b in mini(3, d.points.size()): points[b] = clampi(int(_num(d.points[b], 0.0)), 0, 100000)
## A save from 0.6 or before: had is how many of them had come.
func adopt(d: Dictionary, had: int) -> void:
	if d.has("factor"): return
	for i in mini(had, N):
		if not d.get("hours") is Array or i >= d.hours.size() or not d.hours[i] is Array: points[ROLES[i]] += 1; continue
		var sum := 0.0; for x: Variant in d.hours[i]: sum += clampf(_num(x, 0.0), 0.0, 1.0e7)
		points[ROLES[i]] += 1 + int(_level(sum) / 4)
		var k := int(_num(d.at[i], -1.0)) if d.get("at") is Array and i < d.at.size() else -1; if k < 0 or k >= Rules.STATIONS or not d.get("opened", false): continue
		var c := KIND[k]; factor[k] = 1.0 + 0.02 * _level(clampf(_num(d.hours[i][c], 0.0), 0.0, 1.0e7) if c < d.hours[i].size() else 0.0)
static func _level(hours: float) -> int: return 1 + int(floorf(1.2 * sqrt(hours) + 1e-9))
static func _num(v: Variant, other: float) -> float: return float(v) if (v is float or v is int) and is_finite(float(v)) else other
