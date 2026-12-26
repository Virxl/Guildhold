class_name Rules
extends RefCounted

# Businesses. Each new one makes at least four times as much as the one before. Costs and earnings rise evenly from one to the next, without a jump.
const STATIONS: int = 20
const COST0: float = 10.0
const COST_STEP: float = 4.6                 # a new business costs this many times the last one
const COST_ACCEL: float = 1.2                # and this grows a little with every business
const OUT0: float = 0.5
const OUT_STEP: float = 4.0
const OUT_ACCEL: float = 1.04
# Levels. Every level adds at least a quarter to what the business makes, the first ones much more, and every tenth half as much again on top.
# Nothing ever slows a level down: only the prices hold the pace.
const LEVEL_FACTOR: float = 1.25
const DOUBLE_EVERY: int = 10                 # the milestones
const JUMP_FACTOR: float = 1.5
const COST_GROWTH: float = 1.85              # what the next level costs against the last
const DOUBLE_LOOKAHEAD: int = 3
const TOO_SMALL: float = 0.05                # a purchase that adds less than this share of all income is not suggested first
const WAIT_WEIGHT: float = 30.0               # how much a wait counts against a purchase when one is suggested
const BULK_BANK_FRACTION: float = 0.05

# Prestige. It asks for gold earned in all, ever. That never falls, so every rank comes once.
const RANK_GOLD: Array[float] = [4.5e9, 5.0e14, 2.0e17, 6.0e19, 1.0e22, 1.0e24, 3.0e26, 1.0e29]
const PRESTIGE_TIMES: float = 5.0            # each rank multiplies all income by this, for good
const START_LEVEL: int = 1
const OPEN_LEVEL: int = 10                   # the level of the businesses that are open from the start, see start_open

# What old saves have from moving the hideout, before there was prestige. It goes on paying and never grows.
const INSIGHT_BONUS: float = 0.05
const MOST_INSIGHT: float = 1.0e250

const FIRST_BENCH_PRICE: float = 0.40        # hideouts from the first version, see _legacy
const HEAD_START: float = 0.0                # hours of income to begin with after a prestige

# Away time
const FULL_HOURS: float = 24.0
const SLOW_RATE: float = 0.25
const SLOW_UNTIL: float = 168.0
const FIRST_SESSION: int = 30

# Small jobs. They come round quickly while you play and slowly while you are gone.
const JOB_HERE: float = 240.0        # seconds to the next one while you play
const JOB_AWAY: float = 1440.0       # and while you do not
const JOB_HOLD: int = 6
const JOB_PAYS: float = 180.0        # seconds of income each

# Income for good, one step for every boss beaten for the first time (and every star, in older saves)
const TOOL_BONUS: float = 0.08

# The plans of old saves. Nobody can choose one any more; the one an old save has lasts until its first prestige.
const PLAN_NONE: int = 0
const PLAN_EARLY: int = 1
const PLAN_HIGHEST: int = 2
const PLAN_DISCOUNT: int = 3
const EARLY_STATIONS: int = 6
const EARLY_FACTOR: float = 5.0
const HIGHEST_FACTOR: float = 1.25
const PLAN_PRICE_FACTOR: float = 0.80

# Until version 0.3 a level added a fixed amount, with a doubling every 25 levels, and the first hideout had figures of its own.
# A save from then keeps its levels and its income to the cent: see _from_old_curve.
const CURVE: int = 2
const OLD_DOUBLE_EVERY: int = 25
const OLD_OUT_STEP: float = 9.0
const OLD_OPENING_UNIT: Array[float] = [0.5, 0.75, 1.25, 2.5, 5.0, 30.0, 1500.0]

# Units and numerical safety limits
const SECONDS_PER_HOUR: float = 3600.0
const MINUTES_PER_HOUR: float = 60.0
const SECONDS_PER_MINUTE: float = 60.0
const MAX_VALUE: float = 1.0e300
const MAX_LEVEL: int = 2147483647
const MAX_COUNT: int = 9007199254740991

var _dirty: bool = true

var bank: float = 0.0:
	set(value):
		bank = _safe_float(value)

var life: float = 0.0:
	set(value):
		life = _safe_float(value)

var lv: PackedInt32Array = PackedInt32Array()

var insight: float = 0.0:
	set(value):
		var clean: float = floorf(minf(_safe_float(value), MOST_INSIGHT))
		if insight != clean:
			insight = clean
			_dirty = true

var renewals: int = 0:
	set(value):
		renewals = clampi(value, 0, MAX_COUNT)
		_dirty = true

var rank: int = 0:                           # how often you have prestiged, 0 to 8
	set(value):
		rank = clampi(value, 0, RANK_GOLD.size())
		_dirty = true

var tools: int = 0:
	set(value):
		var clean: int = clampi(value, 0, MAX_COUNT)
		if tools != clean:
			tools = clean
			_dirty = true

var best: int = 0

var marks: float = 0.0:
	set(value):
		marks = _safe_float(value)

var charges: float = 0.0:
	set(value):
		charges = minf(_safe_float(value), maxf(shift_room, charges))        # less room never throws away what already waits

var plan: int = 0:
	set(value):
		var clean: int = value
		if clean < PLAN_NONE or clean > PLAN_DISCOUNT:
			clean = PLAN_NONE
		if plan != clean:
			plan = clean
			_dirty = true

# What the features in play/ make of each station. Worked out again after loading, never saved here.
var _boost: PackedFloat64Array = PackedFloat64Array()
var _cheaper: PackedFloat64Array = PackedFloat64Array()
var shift_factor: float = 1.0

# Set by play/perks.gd. These are the ordinary values.
var shift_room: float = float(JOB_HOLD)
var full_hours: float = FULL_HOURS       # away this long counts in full
var start_hours: float = HEAD_START     # gold to start with after a prestige, in hours of income
var start_built: int = 0                # how many of the furthest stations stay after a prestige, at START_LEVEL
var start_open: int = 0                 # how many of the first stations are open from the start, at OPEN_LEVEL
var keep_share: float = 0.0             # share of every station's levels that stays
var plan2: int = 0:                     # a second plan at the same time
	set(value):
		if plan2 != value:
			plan2 = value
			_dirty = true

# Station data.
var _legacy: bool = false
var _base: PackedFloat64Array = PackedFloat64Array()
var _unit: PackedFloat64Array = PackedFloat64Array()
# What a business from before the present curve makes against a new one of the same level. 1 for all others, and for everything after a move.
var _scale: PackedFloat64Array = PackedFloat64Array()

# Cached quotes and production.
var _quoted_lv: PackedInt32Array = PackedInt32Array()
var _quoted_best: int = -1
var _quoted_scale: PackedFloat64Array = PackedFloat64Array()
var _level_prices: PackedFloat64Array = PackedFloat64Array()
var _level_units: PackedFloat64Array = PackedFloat64Array()
var _prices: PackedFloat64Array = PackedFloat64Array()
var _rates: PackedFloat64Array = PackedFloat64Array()
var _paybacks: PackedFloat64Array = PackedFloat64Array()
var _multiplier: float = 1.0
var _total_rate: float = 0.0
var _top: int = 0                 # the station that earns most before the plan bonus


func _init() -> void:
	lv.resize(STATIONS)
	lv.fill(0)
	lv[0] = 1

	_boost.resize(STATIONS)
	_boost.fill(1.0)
	_cheaper.resize(STATIONS)
	_cheaper.fill(1.0)
	_base.resize(STATIONS)
	_unit.resize(STATIONS)
	_scale.resize(STATIONS)
	_scale.fill(1.0)
	for k: int in range(STATIONS):
		_base[k] = COST0 * pow(COST_STEP, k) * pow(COST_ACCEL, float(k * (k - 1)) / 2.0)
		_unit[k] = OUT0 * pow(OUT_STEP, k) * pow(OUT_ACCEL, float(k * (k - 1)) / 2.0)
	_quoted_lv.resize(STATIONS)
	_quoted_lv.fill(-1)
	_level_prices.resize(STATIONS)
	_level_units.resize(STATIONS)
	_prices.resize(STATIONS)
	_rates.resize(STATIONS)
	_paybacks.resize(STATIONS)

	_refresh()


static func _safe_float(value: float) -> float:
	if not is_finite(value) or value <= 0.0:
		return 0.0
	return minf(value, MAX_VALUE)


static func _read_number(value: Variant) -> float:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return 0.0
	return _safe_float(float(value))


static func _read_count(value: Variant, limit: int = MAX_COUNT) -> int:
	var number: float = _read_number(value)
	if number != floor(number):
		return 0
	return int(minf(number, float(limit)))


static func _add(a: float, b: float) -> float:
	if a >= MAX_VALUE - b:
		return MAX_VALUE
	return a + b


static func _mul(a: float, b: float) -> float:
	if a <= 0.0 or b <= 0.0:
		return 0.0
	if b > 1.0 and a >= MAX_VALUE / b:
		return MAX_VALUE
	return minf(a * b, MAX_VALUE)


static func _power(base: float, exponent: int) -> float:
	if exponent <= 0:
		return 1.0
	if float(exponent) * log(base) >= log(MAX_VALUE):
		return MAX_VALUE
	return minf(pow(base, exponent), MAX_VALUE)


static func _ratio(numerator: float, denominator: float) -> float:
	if denominator <= 0.0:
		return MAX_VALUE
	if numerator <= 0.0:
		return 0.0
	if denominator < 1.0 and numerator >= MAX_VALUE * denominator:
		return MAX_VALUE
	return minf(numerator / denominator, MAX_VALUE)


static func _valid_station(k: int) -> bool:
	return k >= 0 and k < STATIONS


static func _next_doubling(level: int) -> int:
	return DOUBLE_EVERY - level % DOUBLE_EVERY


## What a level multiplies the business by on top, if it is a milestone. 1 if not.
static func jump_at(level: int) -> float:
	if level <= 0 or level % DOUBLE_EVERY != 0:
		return 1.0
	return JUMP_FACTOR


## What a business of this level makes, against one of level 1.
static func strength(level: int) -> float:
	if level <= 0:
		return 0.0
	return _mul((_power(LEVEL_FACTOR, level) - 1.0) / (LEVEL_FACTOR - 1.0), _power(JUMP_FACTOR, level / DOUBLE_EVERY))


## A business from an older save can be weaker or stronger than its level says. This many levels, and its prices follow the strength.
func _ahead(k: int) -> int:
	if _scale[k] == 1.0:
		return 0
	return mini(lv[k] - 1, _levels_ahead(k))


func _levels_ahead(k: int) -> int:
	return roundi(-log(_scale[k]) / (log(LEVEL_FACTOR) + log(JUMP_FACTOR) / float(DOUBLE_EVERY)))


## The next levels of a weak business from an older save all cost as much as its second, until its level has caught up. This many of the next n do.
func _alike(k: int, n: int) -> int:
	return 1 if _scale[k] == 1.0 else clampi(_levels_ahead(k) + 2 - lv[k], 1, n)


func _cost(k: int, n: int) -> float:
	var same: int = _alike(k, n)
	return _add(_mul(_prices[k], float(same - 1)), _bulk_cost(_prices[k], n - same + 1))


## The levels and the income of a save stay as they were before the present curve.
func _from_old_curve() -> void:
	var opening: bool = not _legacy and renewals == 0
	for k: int in range(STATIONS):
		if lv[k] <= 0:
			continue
		var unit: float = OLD_OPENING_UNIT[k] if opening and k < OLD_OPENING_UNIT.size() else OUT0 * pow(OLD_OUT_STEP, k)
		var made: float = _mul(_mul(unit, float(lv[k])), _power(2.0, lv[k] / OLD_DOUBLE_EVERY))
		var now: float = _mul(_unit[k], strength(lv[k]))
		_scale[k] = clampf(made / now, 1.0e-290, 1.0e290)


func _normalise_levels() -> void:
	if lv.size() != STATIONS:
		lv.resize(STATIONS)

	best = 0
	for k: int in range(STATIONS):
		lv[k] = maxi(lv[k], 0)
		if lv[k] > 0:
			best = k

	lv[0] = maxi(lv[0], 1)


func _has_plan(p: int) -> bool:
	return plan == p or plan2 == p


func _early_factor(k: int) -> float:
	return EARLY_FACTOR if k < EARLY_STATIONS and _has_plan(PLAN_EARLY) else 1.0


func _production_factor(k: int) -> float:
	return _early_factor(k) * (HIGHEST_FACTOR if k == _top and _has_plan(PLAN_HIGHEST) else 1.0)


func _price_factor() -> float:
	var factor: float = 1.0
	if _has_plan(PLAN_DISCOUNT):
		factor *= PLAN_PRICE_FACTOR
	return factor


func _bulk_cost(single: float, n: int) -> float:
	if n <= 0:
		return 0.0
	if n == 1:
		return single
	var growth: float = _power(COST_GROWTH, n)
	if growth >= MAX_VALUE:
		return MAX_VALUE
	return _mul(single, (growth - 1.0) / (COST_GROWTH - 1.0))


# With PLAN_HIGHEST the bonus sits on whichever station earns most, so a purchase can never lower income.
func _output_gain(k: int, n: int) -> float:
	var early: float = _early_factor(k)
	var before: float = _mul(_mul(_level_units[k], strength(lv[k])), early)
	var after: float = _mul(_mul(_level_units[k], strength(lv[k] + n)), early)
	var gain: float = after - before

	if _has_plan(PLAN_HIGHEST):
		var top_raw: float = _mul(_mul(_level_units[_top], strength(lv[_top])), _early_factor(_top))
		gain = _add(gain, maxf(0.0, after - top_raw) * (HIGHEST_FACTOR - 1.0))

	return _mul(gain, _multiplier)


func _refresh() -> void:
	# Packed arrays can be edited directly by callers. Comparing the snapshot
	# also detects element changes that would bypass a property setter.
	if not _dirty and best == _quoted_best and lv == _quoted_lv and _scale == _quoted_scale:
		return

	_normalise_levels()

	_multiplier = _mul(
		_mul(1.0 + INSIGHT_BONUS * insight, _power(PRESTIGE_TIMES, rank)),
		_power(1.0 + TOOL_BONUS, tools)
	)

	var discount: float = _price_factor()
	_total_rate = 0.0

	for k: int in range(STATIONS):
		var level: int = lv[k]

		# Only changed levels need their exponential terms recalculated.
		if level != _quoted_lv[k]:
			_level_prices[k] = _mul(_base[k], _power(COST_GROWTH, level - _ahead(k)))
		_level_units[k] = _mul(_mul(_unit[k], _scale[k]), _boost[k])

		if _level_prices[k] >= MAX_VALUE:
			_prices[k] = MAX_VALUE
		else:
			_prices[k] = _mul(_level_prices[k], discount * _cheaper[k] * (FIRST_BENCH_PRICE if _legacy and not begun_again() and k == 3 else 1.0))

	_top = 0
	var most: float = 0.0
	for k: int in range(STATIONS):
		var raw: float = _mul(_mul(_level_units[k], strength(lv[k])), _early_factor(k))
		if raw > most:
			most = raw
			_top = k

	for k: int in range(STATIONS):
		var raw: float = _mul(_level_units[k], strength(lv[k]))
		_rates[k] = _mul(_mul(raw, _production_factor(k)), _multiplier)
		_total_rate = _add(_total_rate, _rates[k])

	for k: int in range(STATIONS):
		var level: int = lv[k]
		if level >= MAX_LEVEL or _prices[k] >= MAX_VALUE:
			_paybacks[k] = MAX_VALUE
			continue

		var payback: float = _ratio(_prices[k], _output_gain(k, 1))
		var nearby: int = _next_doubling(level)

		if level > 0 and nearby <= DOUBLE_LOOKAHEAD and nearby <= MAX_LEVEL - level:
			var bulk: float = _cost(k, nearby)
			var bulk_payback: float = _ratio(bulk, _output_gain(k, nearby))
			payback = minf(payback, bulk_payback)

		_paybacks[k] = payback

	_quoted_lv = lv.duplicate()
	_quoted_best = best
	_quoted_scale = _scale.duplicate()
	_dirty = false


func set_boosts(boost: PackedFloat64Array, cheaper: PackedFloat64Array) -> void:
	if boost == _boost and cheaper == _cheaper:
		return
	_boost = boost.duplicate()
	_cheaper = cheaper.duplicate()
	_quoted_lv.fill(-1)
	_dirty = true


func mult() -> float:
	_refresh()
	return _multiplier


## What it would make with one more level, or n. Not the same as what the yard gains: a bonus can move from one station to another.
func station_rate_after(k: int, n := 1) -> float:
	var d := to_dict(); d.lv = Array(lv); d.lv[k] += n; var r := Rules.new(); r.set_boosts(_boost, _cheaper); r.plan2 = plan2; r.from_dict(d); return r.station_rate(k)


func station_rate(k: int) -> float:
	if not _valid_station(k):
		return 0.0
	_refresh()
	return _rates[k]


func rate() -> float:
	_refresh()
	return _total_rate


func price(k: int) -> float:
	if not _valid_station(k):
		return 0.0
	_refresh()
	return _prices[k]


func price_n(k: int, n: int) -> float:
	if not _valid_station(k) or n <= 0:
		return 0.0
	_refresh()
	if n > MAX_LEVEL - lv[k]:
		return MAX_VALUE
	return _cost(k, n)


## How many levels until the next milestone.
func to_next_doubling(k: int) -> int:
	if not _valid_station(k):
		return 0
	_refresh()
	return _next_doubling(lv[k])


## What the business makes is multiplied by this at its next milestone.
func next_jump_factor(k: int) -> float:
	if not _valid_station(k):
		return 1.0
	_refresh()
	return jump_at(lv[k] + _next_doubling(lv[k]))


## What the next levels cost, the cheapest first: n of them, over all businesses you can buy.
func cheapest(n: int) -> PackedFloat64Array:
	_refresh(); var out := PackedFloat64Array(); var next := PackedFloat64Array(); var more := PackedInt32Array(); var last: int = mini(STATIONS, best + 2)
	next.resize(last); more.resize(last)
	for k: int in last: next[k] = price_n(k, 1)
	while out.size() < n:
		var c := 0
		for k: int in last: if next[k] < next[c]: c = k
		if next[c] >= MAX_VALUE: break
		out.append(next[c]); more[c] += 1; next[c] = maxf(next[c], price_n(c, more[c] + 1) - price_n(c, more[c]))
	return out


## How many levels you can buy with what you have and this many seconds of income, up to most.
func levels_in(seconds: float, most: int) -> int:
	var gold: float = _add(bank, _mul(rate(), seconds)); var n := 0
	for c: float in cheapest(most):
		if c > gold: break
		gold -= c; n += 1
	return n


## About how many seconds until you have bought n more levels.
func levels_wait(n: int) -> float:
	var sum := 0.0; var all := cheapest(mini(n, 100)); if all.size() < mini(n, 100): return MAX_VALUE
	for c: float in all: sum = _add(sum, c)
	return maxf(0.0, _add(sum, all[-1] * float(n - all.size())) - bank) / maxf(rate(), 1.0e-9) if n > 0 else 0.0


func best_buy() -> Dictionary:
	_refresh()

	var chosen: int = -1
	var lowest_score: float = MAX_VALUE
	var available: int = mini(STATIONS, best + 2)

	for k: int in range(available):
		if lv[k] >= MAX_LEVEL or _prices[k] >= MAX_VALUE:
			continue

		var score: float = _mul(_paybacks[k], 1.0 + _ratio(TOO_SMALL * _total_rate, _output_gain(k, 1)))
		if _prices[k] > bank:
			score = _add(score, _mul(_ratio(_prices[k] - bank, _total_rate), WAIT_WEIGHT))

		if chosen < 0 or score < lowest_score:
			chosen = k
			lowest_score = score

	if chosen < 0:
		return {"k": -1, "n": 0, "cost": 0.0}

	var n: int = _next_doubling(lv[chosen])
	var cost: float = _cost(chosen, n)

	if n > MAX_LEVEL - lv[chosen] or cost > BULK_BANK_FRACTION * bank:
		n = 1
		cost = _prices[chosen]

	return {"k": chosen, "n": n, "cost": cost}


func can_afford(k: int, n: int = 1) -> bool:
	if not _valid_station(k) or n <= 0:
		return false

	_refresh()

	if k > best + 1 or n > MAX_LEVEL - lv[k]:
		return false

	var cost: float = _cost(k, n)
	return cost < MAX_VALUE and bank >= cost


func buy(k: int, n: int = 1) -> bool:
	if not can_afford(k, n):
		return false

	var cost: float = _cost(k, n)
	bank -= cost
	lv[k] += n
	best = maxi(best, k)
	_refresh()
	return true


func _credit(amount: float) -> float:
	bank = _add(bank, amount)
	life = _add(life, amount)
	return amount


func earn(seconds: float) -> float:
	var elapsed: float = _safe_float(seconds)
	if elapsed <= 0.0:
		return 0.0
	return _credit(_mul(rate(), elapsed))


func counted_away_hours(h: float) -> float:
	var hours: float = _safe_float(h)
	var full: float = minf(hours, full_hours)
	var slow: float = maxf(0.0, minf(hours, SLOW_UNTIL) - full_hours)
	return full + SLOW_RATE * slow


func return_from_away(hours: float) -> Dictionary:
	var elapsed: float = _safe_float(hours)
	var counted: float = counted_away_hours(elapsed)
	var supplies: float = _credit(_mul(_mul(rate(), SECONDS_PER_HOUR), counted))
	charges += elapsed * SECONDS_PER_HOUR / JOB_AWAY
	return {"supplies": supplies, "hours_counted": counted, "charges": charges}


func tick(seconds: float) -> void:
	var elapsed: float = _safe_float(seconds)
	if elapsed <= 0.0:
		return

	earn(elapsed)
	charges += elapsed / JOB_HERE


func use_charges() -> Dictionary:
	var count: int = floori(charges)
	if count == 0:
		return {"count": 0, "supplies": 0.0}

	charges -= float(count)
	return {"count": count, "supplies": earn(float(count) * JOB_PAYS * shift_factor)}


## Whether this is not the first town any more: it has been prestiged, or moved in an old save.
func begun_again() -> bool:
	return rank > 0 or renewals > 0


## How many ranks this much gold is worth.
static func rank_for(gold: float) -> int:
	var out: int = 0
	while out < RANK_GOLD.size() and gold >= RANK_GOLD[out]:
		out += 1
	return out


## The gold a prestige would start with now.
func start_supplies() -> float:
	return _mul(rate(), start_hours * SECONDS_PER_HOUR)


## Gold and businesses begin again. Ask Game.prestige for all of it.
func prestige(to: int) -> bool:
	if to <= rank or to > RANK_GOLD.size():
		return false
	var starting_bank: float = start_supplies()
	rank = to
	plan = PLAN_NONE
	plan2 = PLAN_NONE

	for k: int in range(STATIONS):
		var kept: int = floori(float(mini(lv[k], lv[k] - _ahead(k))) * keep_share)
		if k > best - start_built:
			kept = maxi(kept, mini(START_LEVEL, lv[k]))
		if k < start_open:
			kept = maxi(kept, OPEN_LEVEL)
		lv[k] = kept
	lv[0] = maxi(lv[0], 1)
	_scale.fill(1.0)
	_quoted_lv.fill(-1)        # a kept level can cost something else now
	best = 0
	bank = starting_bank

	_dirty = true
	_refresh()
	return true


func to_dict() -> Dictionary:
	_refresh()
	return {
		"legacy_economy": _legacy,
		"bank": bank,
		"life": life,
		"lv": Array(lv),
		"insight": insight,
		"renewals": renewals,
		"rank": rank,
		"tools": tools,
		"best": best,
		"marks": marks,        # gold bars, from before raids gave stars. Kept, but nothing uses them
		"charges": charges,
		"effort_week": 0.0,        # versions up to 0.2 do not open a save without it
		"plan": plan,
		"curve": CURVE,
		"scale": Array(_scale)
	}


func from_dict(d: Variant) -> Rules:
	var data: Dictionary = {}
	if typeof(d) == TYPE_DICTIONARY:
		data = d

	_legacy = is_same(data.get("legacy_economy", data.has("lv")), true)
	bank = _read_number(data.get("bank", 0.0))
	life = _read_number(data.get("life", 0.0))
	insight = _read_number(data.get("insight", 0))
	renewals = _read_count(data.get("renewals", 0))
	rank = _read_count(data.get("rank", 0), RANK_GOLD.size())
	tools = _read_count(data.get("tools", 0))
	marks = _read_number(data.get("marks", 0.0))
	charges = _read_number(data.get("charges", 0.0))
	var saved_plan: int = _read_count(data.get("plan", PLAN_NONE))
	plan = saved_plan if saved_plan <= PLAN_DISCOUNT else PLAN_NONE

	lv = PackedInt32Array()
	lv.resize(STATIONS)
	lv.fill(0)

	var saved_levels: Variant = data.get("lv", [])
	match typeof(saved_levels):
		TYPE_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, \
		TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY:
			var length: int = mini(STATIONS, saved_levels.size())
			for k: int in range(length):
				lv[k] = _read_count(saved_levels[k], MAX_LEVEL)

	lv[0] = maxi(lv[0], 1)

	_scale.fill(1.0)
	if data.has("lv") and _read_count(data.get("curve", 0)) < CURVE:
		_from_old_curve()
	elif data.get("scale") is Array:
		for k: int in range(mini(STATIONS, data.scale.size())):
			var had: float = _read_number(data.scale[k])
			_scale[k] = clampf(had, 1.0e-290, 1.0e290) if had > 0.0 else 1.0

	# Ownership determines best. Never trust a stale or corrupt saved index.
	_quoted_lv.fill(-1)
	_dirty = true
	_refresh()
	return self
