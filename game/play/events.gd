class_name Events extends Feature
## Small things that happen in the yard while the game is open: a cart to unload, a trader, somebody who needs a hand.
## One click or one choice each. They wait a while and leave without any loss; what came while you were out waits for you.
## Rewards are paid as supplies, never as a factor on the yard, so shifts, prices and time away can't be multiplied with them.
## All numbers are in events.json; seconds there are seconds of the yard's income.

const LONG := 60.0                   # time in one piece longer than this was spent with the game shut
const ASKS: Array[String] = ["trader", "hand", "loan"]
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/events.json"))
var num: Dictionary = data.numbers
var open := 0.0                      # how long the game has been open, ever
var next := 0.0                      # seconds until something comes by
var away := 0.0                      # time away that no cart has paid for yet
var kept := 0.0                      # set aside for the next time you come back
var now := {}                        # what is here: {kind, left, who, back}
var boost := {}                      # {kind, k (-1 is the whole yard), gain, left}
var owed := {}                       # {amount, seconds, left}
var bag: Array[String] = []          # each kind comes once before any comes again
var day := -1
var count := 0                       # how many came today
# told by the screen
var hold := false                    # nothing may come now: Sunday. The strip has no visitors at all
var quiet := false                   # somebody of the crew is waiting to speak, so what is here waits too
var serial := 0                      # goes up when something new comes
var paid := 0.0                      # supplies just paid back, for the screen to show


func id() -> String: return "events"
func reset() -> void: open = 0.0; next = num.first; away = 0.0; kept = 0.0; now = {}; boost = {}; owed = {}; bag.clear(); day = -1; count = 0; serial += 1; paid = 0.0


func to_dict() -> Dictionary: return {open = open, next = next, away = away, kept = kept, now = now, boost = boost, owed = owed, bag = bag, day = day, count = count}


func from_dict(d: Dictionary) -> void:
	reset(); open = maxf(0.0, Game._n(d, "open", 0.0)); next = clampf(Game._n(d, "next", num.first), 0.0, maxf(num.first, num.gap * 3.0)); away = clampf(Game._n(d, "away", 0.0), 0.0, num.away_most); kept = clampf(Game._n(d, "kept", 0.0), 0.0, num.hand_kept_most)
	day = int(Game._n(d, "day", -1)); count = clampi(int(Game._n(d, "count", 0)), 0, 1000)
	if d.get("bag") is Array: for k: Variant in d.bag: if k is String and data.kinds.has(k) and k not in bag: bag.append(k)
	var n: Variant = d.get("now")
	if n is Dictionary and n.get("kind") is String and data.kinds.has(n.kind):
		now = {kind = n.kind, left = clampf(Game._n(n, "left", num.patience), 1.0, num.patience), who = int(Game._n(n, "who", 0)), back = n.get("back") is bool and n.back and n.kind == "cart"}
		if now.kind == "hand" and (now.who < 1 or now.who > game.crew): now = {}
	var b: Variant = d.get("boost")
	if b is Dictionary and b.get("kind") in ["grinder", "soup", "trader"]:
		boost = {kind = b.kind, k = clampi(int(Game._n(b, "k", -1)), 0, Rules.STATIONS - 1) if b.kind == "grinder" else -1, gain = clampf(Game._n(b, "gain", 0.0), 0.0, 1.0), left = clampf(Game._n(b, "left", 0.0), 0.0, 600.0)}
		if boost.gain <= 0.0 or boost.left <= 0.0: boost = {}
	var o: Variant = d.get("owed")
	if o is Dictionary and Game._n(o, "amount", 0.0) > 0.0: owed = {amount = Game._n(o, "amount", 0.0), seconds = num.loan_back, left = clampf(Game._n(o, "left", 0.0), 0.0, num.loan_seconds)}


# ---- time

func passed(seconds: float, here: bool) -> void:
	if seconds <= 0.0: return
	_pay(seconds); var gone := seconds > LONG or not here
	if gone and open >= num.first: away = minf(away + seconds, num.away_most)
	if seconds <= LONG: open += seconds; _wait(seconds, here)
	if gone and away >= num.away_least and not now.get("back", false): _come("cart"); now.back = true


func _wait(seconds: float, here: bool) -> void:
	next = maxf(0.0, next - seconds)
	if hold or game.settings.strip: return
	if now.is_empty():
		if next <= 0.0 and open >= num.first and game.rules.rate() > 0.0: _come(_draw())
	elif here and not quiet:        # nobody has to hurry back to it
		now.left -= seconds
		if now.left <= 0.0: _leave()


## A boost and a debt are paid out as time passes, also while you are out, and never for longer than they last.
func _pay(seconds: float) -> void:
	if not boost.is_empty():
		var t := minf(seconds, boost.left); _give(extra() * t); boost.left -= t
		if boost.left < 0.01: boost = {}
	if not owed.is_empty():
		owed.left -= seconds
		if owed.left <= 0.0 and game.rules.rate() > 0.0: _give(owed.amount); paid += owed.amount; owed = {}


func _give(amount: float) -> void:
	var r := game.rules.rate()
	if r > 0.0 and amount > 0.0: game.rules.earn(amount / r)


func _come(kind: String) -> void:
	if game.today() != day: day = game.today(); count = 0
	count += 1; next = maxf(next, (num.gap + randf_range(-1.0, 1.0) * num.gap_spread) * (num.later_gap if count > num.per_day else 1.0))        # counted from its arrival, so being quick gains nothing
	now = {kind = kind, left = num.patience, who = randi_range(1, game.crew) if kind == "hand" else 0, back = false}; serial += 1


func _leave() -> void: now = {}; next = maxf(next, num.rest)


## The first is always the cart: the simplest one. What doesn't suit right now stays in the bag.
func _draw() -> String:
	if not bag.any(_fits):
		var more: Array = data.kinds.keys().filter(func(k: String) -> bool: return k not in bag); more.shuffle(); bag.append_array(more)
		if open < num.first + num.gap: bag.erase("cart"); bag.push_front("cart")
	for k in bag:
		if _fits(k): bag.erase(k); return k
	return "cart"


func _fits(kind: String) -> bool:
	match kind:
		"trader": return boost.is_empty()
		"grinder": return boost.is_empty() and _share() == 1.0        # not for a few seconds only
		"soup": return boost.is_empty() and _share() == 1.0 and game.crew > 0
		"hand": return game.crew > 0 and kept < num.hand_kept_most
		"loan": return owed.is_empty() and game.rules.bank >= cost()
	return true


## After a rebuild everything is small again, and so is what is still to come.
func rebuilt() -> void:
	if not owed.is_empty(): owed.amount = minf(owed.amount, _worth(num.loan_back))
	if boost.get("k", -1) >= 0 and game.rules.lv[boost.k] == 0: boost.k = top()


# ---- what it is worth

func _share() -> float: return num.early_worth if open < num.early_until else 1.0
func _worth(seconds: float) -> float: return seconds * _share() * game.rules.rate()
func cost() -> float: return _worth(num.loan_cost)
func top() -> int:
	var k := 0
	for i in Rules.STATIONS: if game.rules.station_rate(i) > game.rules.station_rate(k): k = i
	return k
func _grind() -> float:
	var part := game.rules.station_rate(top()) / maxf(game.rules.rate(), 1e-9); return snappedf(clampf(num.supplies / maxf(part, 0.01), num.grinder_least, num.grinder_most) * _share(), 10.0)
## What the running boost adds, a second.
func extra() -> float: return 0.0 if boost.is_empty() else float(boost.gain) * (game.rules.rate() if boost.k < 0 else game.rules.station_rate(boost.k))


## Supplies for a simple one. A cart that waited for you also has something for every hour you were out.
func load_() -> float: return _worth(num.supplies) + ((away * float(num.away_share) + kept) * game.rules.rate() if now.get("back", false) else 0.0)


# ---- what you can do about it

func asks() -> bool: return now.get("kind", "") in ASKS


## Take what is here, or choose one of two. Says what came of it; empty if it could not be done.
func take(choice := 0) -> Dictionary:
	if now.is_empty(): return {}
	var kind: String = now.kind; var got := {kind = kind, supplies = 0.0}
	match kind:
		"grinder": boost = {kind = kind, k = top(), gain = 1.0, left = _grind()}
		"soup": boost = {kind = kind, k = -1, gain = num.soup_gain, left = num.soup_seconds * _share()}
		"trader":
			if choice == 0: got.supplies = _worth(num.trader_now)
			else: boost = {kind = kind, k = -1, gain = num.trader_gain, left = num.trader_seconds * _share()}
		"hand":
			if choice == 0: got.supplies = _worth(num.hand_now)
			else: kept = minf(kept + num.hand_later * _share(), num.hand_kept_most)
		"loan":
			if choice == 1: got.supplies = _worth(num.loan_sell)
			else:
				if game.rules.bank < cost(): return {}
				owed = {amount = _worth(num.loan_back), seconds = num.loan_back, left = num.loan_seconds}; game.rules.bank -= cost()
		_:
			got.supplies = load_()
			if now.back: away = 0.0; kept = 0.0
	_give(got.supplies); _leave(); return got


# ---- words

static func _n1(x: float) -> String: return Game.fmt(maxf(1.0, floorf(x)) if x < 1000.0 else x)
static func _time(s: float) -> String: return "%d min" % roundi(s / 60.0) if s >= 60.0 and fmod(roundf(s), 60.0) == 0.0 else Game.span(ceilf(s))


func title() -> String:
	var q: Dictionary = data.kinds[now.kind]
	if now.back: return q.back
	return q.name % str(game.content.company[now.who - 1].name).split(" ")[0] if now.kind == "hand" else q.name


## The line at the pointer.
func hint() -> String:
	var act: String = data.kinds[now.kind].act
	match now.kind:
		"grinder": act = act % [game.content.stations[top()].name, _time(_grind())]
		"soup": act = act % _time(num.soup_seconds * _share())
		"trader", "hand", "loan": pass
		_: act = act % _n1(load_())
	return "%s  ·  %s  %s" % [title(), act, data.key]


## [what, what it does, can you] for each of the two.
func options() -> Array:
	var o: Array = data.kinds[now.kind].options; var w: Array
	match now.kind:
		"trader": var s: float = num.trader_seconds * _share(); w = [[_n1(_worth(num.trader_now))], [_time(s), _n1(s * num.trader_gain * game.rules.rate())]]
		"hand": w = [[_n1(_worth(num.hand_now))], [_n1(_worth(num.hand_later))]]
		_: w = [[Game.price(cost()), _n1(_worth(num.loan_back)), _time(num.loan_seconds)], [_n1(_worth(num.loan_sell))]]
	return [[o[0][0], o[0][1] % w[0], now.kind != "loan" or game.rules.bank >= cost()], [o[1][0], o[1][1] % w[1], true]]


## The quiet line under the supplies, or nothing.
func running() -> String:
	if not boost.is_empty(): var s: String = data.kinds[boost.kind].running; return s % ([game.content.stations[boost.k].name, Game.span(ceilf(boost.left))] if boost.k >= 0 else [Game.span(ceilf(boost.left))])
	if not owed.is_empty(): return data.kinds.loan.running % [_n1(owed.amount), Game.span(ceilf(owed.left))]
	return ""


func panel(where: String, box: Control, _panels: Panels) -> void:
	if where != "away" or not now.get("back", false) or game.settings.strip: return
	var l := Kit.wrap(data.away, 14, Pal.CREAM.darkened(0.06)); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; box.add_child(l); box.move_child(l, maxi(0, box.get_child_count() - 2)); var air := Kit.gap(0, 12); box.add_child(air); box.move_child(air, l.get_index() + 1)        # above the button
