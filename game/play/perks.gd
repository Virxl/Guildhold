class_name Perks extends Feature
## Lasting perks, bought with the prestige points that every rank gives, and the one thing each rank unlocks. All numbers and words are in perks.json.
## Points are never stored: they are what your ranks have earned, less what your perks cost. Moves from old saves count as before. So it cannot be lost, and a save cannot spoil it.

var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/perks.json"))
var levels := {}                # perk id: how many levels you have
var legend := -1                # how many raids you had won when you became a Legend: every one since is a point
var worked := 0.0               # seconds spent at the yard since the last prestige
var _wide := 0                  # stations at wide_level or higher
var _deep := 0                  # stations at deep_level or higher, one bit each


func id() -> String: return "perks"


func reset() -> void:
	levels.clear(); worked = 0.0; legend = 0
	for p: Dictionary in data.perks: levels[p.id] = 0
	apply(game.rules); _count()


func to_dict() -> Dictionary: return {levels = levels, worked = worked, legend = legend, plan2 = game.rules.plan2, charges = game.rules.charges}


func from_dict(d: Dictionary) -> void:
	reset(); var had: Dictionary = d.levels if d.get("levels") is Dictionary else {}; var r := game.rules
	for p: Dictionary in data.perks: levels[p.id] = clampi(int(Game._n(had, p.id, 0)), 0, p.price.size())
	legend = clampi(int(Game._n(d, "legend", mini(36, game.road.size()))), 0, game.road.size())        # before 0.6 every star after the 36th was a point, and every star was one raid
	if left() < 0: for k: String in levels: levels[k] = 0        # prices have changed, or the save is damaged: all of it is yours to spend again
	worked = maxf(0.0, Game._n(d, "worked", 0.0))
	var two := int(Game._n(d, "plan2", 0)); r.plan2 = two if r.rank == 0 and r.renewals > 0 and two in [1, 2, 3] and two != r.plan else 0
	apply(r)
	# The rules let in no more than the ordinary number of shifts when they load.
	var most := r.shift_room; var most_ever: Variant = perk("room").value[-1]; r.shift_room = float(most_ever); r.charges = maxf(r.charges, Game._n(d, "charges", 0.0)); r.shift_room = most
	_count()


# ---- experience

func perk(id_: String) -> Dictionary:
	for p: Dictionary in data.perks: if p.id == id_: return p
	return {}
func earned() -> int: return int(data.experience) * game.rules.renewals + int(data.points) * game.rules.rank + (maxi(0, game.road.size() - legend) if has("stars") else 0)
func spent(line := "") -> int:
	var n := 0
	for p: Dictionary in data.perks: if line == "" or p.line == line: for i in int(levels[p.id]): n += int(p.price[i])
	return n
func left() -> int: return earned() - spent()
func full(p: Dictionary) -> bool: return int(levels[p.id]) >= p.price.size()
func price(p: Dictionary) -> int: return 0 if full(p) else int(p.price[int(levels[p.id])])
func open(p: Dictionary) -> bool: return int(levels[p.id]) > 0 or (spent(p.line) >= int(p.opens))
func can_buy(p: Dictionary) -> bool: return not full(p) and open(p) and price(p) <= left()
func can_spend() -> bool: return data.perks.any(can_buy)


func learn(id_: String) -> bool:
	var p := perk(id_)
	if p.is_empty() or not can_buy(p): return false
	levels[id_] = int(levels[id_]) + 1; _changed(); return true


## Every perk back, for nothing, whenever a prestige is ready.
func can_refund() -> bool: return spent() > 0 and game.can_prestige()
func refund() -> bool:
	if not can_refund(): return false
	for k: String in levels: levels[k] = 0
	_changed(); return true


func _changed() -> void: apply(game.rules); _count(); game.boosts()


# ---- what they do

func value(id_: String) -> float: return float(perk(id_).value[int(levels[id_])])


## rank: which unlocks count, if not those you have now.
func apply(r: Rules, rank := -1) -> void:
	r.full_hours = float(data.away_hours) if has("away", rank) else Rules.FULL_HOURS; r.start_open = int(data.open_first) if has("open", rank) else 0
	r.start_hours = value("start") / 60.0; r.shift_room = value("room"); r.start_built = int(value("built")); r.keep_share = value("keep") / 100.0


func rate_factor(k: int) -> float: return _factor(k, _wide, _deep)
func _factor(k: int, wide: int, deep: int) -> float: return (1.0 + value("wide") / 100.0 * wide) * (1.0 + (value("deep") / 100.0 if deep & (1 << k) else 0.0))
func price_factor(k: int) -> float: return 1.0 - value("second") / 100.0 if game.rules.lv[k] == 0 else 1.0
func shift_factor() -> float: return 1.0 + value("first") / 100.0


## Which stations have passed the two marks. True if that has changed.
func _count() -> bool:
	var was := [_wide, _deep]; var m := _marks(game.rules); _wide = m.x; _deep = m.y; return was != [_wide, _deep]
func _marks(r: Rules) -> Vector2i:
	var wide := 0; var deep := 0
	for k in Rules.STATIONS:
		if r.lv[k] >= int(data.wide_level): wide += 1
		if r.lv[k] >= int(data.deep_level): deep |= 1 << k
	return Vector2i(wide, deep)


func bought(k: int, n: int) -> void: if _count() or (k >= 0 and game.rules.lv[k] == n and value("second") > 0.0): game.boosts()
func rebuilt() -> void:
	if game.rules.rank >= data.ranks.size() and legend == 0: legend = game.road.size()
	worked = 0.0; apply(game.rules); _count()


func fresh_left() -> float: return maxf(0.0, value("fresh") * 60.0 - worked)


func passed(seconds: float, here_: bool) -> void:
	var here := clampf(float(data.here_seconds) - (game.last_seen - game.last_touch), 0.0, seconds)        # only the first minutes after you last did something
	if here > 0.0: at_work(here)
	if here_ and game.rules.rank > 0: _by_itself()


## Time you spend at the yard yourself.
func at_work(here: float) -> void:
	var r := game.rules; var extra := minf(here, fresh_left())
	if extra > 0.0: r.earn(extra * (float(data.fresh_factor) - 1.0))
	worked += here
	if has("chest"): r._credit(Rules._mul(game.click_worth() * (game.feature("clicks") as Clicks).average(), float(data.chest_clicks) * here))


# ---- what the ranks unlock. The words are in perks.json, in the order of the ranks

func has(unlock: String, rank := -1) -> bool:
	for i in mini(rank if rank >= 0 else game.rules.rank, data.ranks.size()): if data.ranks[i].unlock == unlock: return true
	return false
## What is done for you while you play.
func _by_itself() -> void:
	var r := game.rules
	if r.charges >= 1.0 and not game.greeting and game.quests_open() and has("quests"): game.take_shifts()
	if has("buyer"): for k in Rules.STATIONS: if r.lv[k] > 0 and r.price(k) <= r.bank * float(data.buyer_share): game.buy(k, 1)


# ---- how long until you are back where you were

## Seconds of staying and buying until the town makes as much as it does now, after a prestige. Played through with the real rules, without clicks.
func way_back() -> float:
	var r := Rules.new(); r.from_dict(game.rules.to_dict()); r.plan2 = game.rules.plan2; var goal := game.rules.rate(); var a := PackedFloat64Array(); var c := game.rules._cheaper
	for k in Rules.STATIONS: a.append(game.rules._boost[k] / rate_factor(k))        # what the other features give stays
	var m := Vector2i(-1, -1); var to: int = game.prestige_gain().rank; apply(r, to); r.set_boosts(game.rules._boost, c)
	if not r.prestige(to): return -1.0
	var t := 0.0; var good := value("fresh") * 60.0; var more := float(data.fresh_factor)
	for i in 6000:
		var now := _marks(r)
		if now != m:
			m = now; var b := PackedFloat64Array()
			for k in Rules.STATIONS: b.append(a[k] * _factor(k, m.x, m.y))
			r.set_boosts(b, c)
		if r.rate() >= goal: return t
		var q := r.best_buy(); var short := float(q.cost) - r.bank
		if short > 0.0:
			var wait := short / r.rate(); var fast := minf(wait / more, maxf(0.0, good - t)); r.earn(wait + 1e-6); t += fast + (wait - fast * more)
		if not r.buy(q.k, q.n): r.earn(1.0); t += 1.0
	return -1.0


## The way back in words. Worked out a frame later, so that the panel opens at once.
func say_way_back(l: Label) -> void:
	l.text = data.words.back_wait; var tree := l.get_tree()
	if tree: await tree.process_frame
	if is_instance_valid(l): l.text = back_words(way_back())


func back_words(t: float) -> String: return data.words.back_far if t < 0.0 else data.words.back_now if t < 60.0 else data.words.back_one % about(t)
static func about(s: float) -> String:
	if s < 5400.0: var m := int(maxf(1.0, snappedf(s / 60.0, 5.0 if s > 600.0 else 1.0))); return "%d minute%s" % [m, "" if m == 1 else "s"]
	if s >= 172800.0: return "%d days" % int(roundf(s / 86400.0))
	return "%d hours" % int(roundf(s / 3600.0))


# ---- the screen

func panel(where: String, box: Control, panels: Panels) -> void:
	match where:
		"perks": var p := PerksPanel.new(); box.add_child(p); p.setup(self, panels)        # see ui/perks_panel.gd


## What it does, in numbers: now, and with one more level.
func says(p: Dictionary) -> String:
	var n := int(levels[p.id]); var a := _num(p.value[n]); var b := _num(p.value[mini(n + 1, p.value.size() - 1)])
	if n == 0 and b == "1" and p.has("one"): return p.one
	return p.says % (b if a == b or float(p.value[n]) == 0.0 else "%s → %s" % [a, b])
static func _num(x: float) -> String: return "%d" % int(x) if x == floorf(x) else String.num(x, 2)
