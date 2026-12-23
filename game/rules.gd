class_name Rules
extends RefCounted

# Workshop
const STATIONS: int = 20
const COST0: float = 10.0
const COST_STEP: float = 16.0
const COST_ACCEL: float = 1.25
const COST_GROWTH: float = 1.13
const OUT0: float = 0.5
const OUT_STEP: float = 9.0
const DOUBLE_EVERY: int = 25
const DOUBLE_FACTOR: float = 2.0
const DOUBLE_LOOKAHEAD: int = 8
const BULK_BANK_FRACTION: float = 0.05
const CHEAPEST_FIRST: bool = false

# Renewal
const INSIGHT_UNIT: float = 3.0e7
const INSIGHT_POW: float = 0.45
const INSIGHT_BONUS: float = 0.05
const FIRST_INSIGHT: int = 10
const RENEWAL_FACTOR: float = 1.25
const EARLY_RENEWAL_FACTOR: float = 3.0      # while insight still grows fast, wait for a rebuild worth having
const MATURE_INSIGHT: int = 10000000000

# The first yard: seven stations priced by hand, so that every purchase of the first hours is a decision.
# Rebuilding brings the ordinary prices. Yards begun before this keep the old ones (see _legacy).
const OPENING_COST: Array[float] = [24.0, 80.0, 275.0, 900.0, 3000.0, 30000.0, 500000.0]
const OPENING_UNIT: Array[float] = [0.5, 0.75, 1.25, 2.5, 5.0, 30.0, 1500.0]
const OPENING_GROWTH: float = 1.25
const OPENING_WAIT: float = 200.0
const FIRST_BENCH_PRICE: float = 0.40
const FIRST_YARD_WAIT: float = 25.0
const INSIGHT_OFFSET: int = 20
const HEAD_START: float = 2.0
const START_LEVEL: int = 1

# Away time
const FULL_HOURS: float = 24.0
const SLOW_RATE: float = 0.25
const SLOW_UNTIL: float = 168.0
const LONG_AFTER: float = 2.0
const FIRST_SESSION: int = 30

# Rally
const RALLY_EVERY: float = 4.0
const RALLY_HOLD: int = 6
const RALLY_MINUTES: int = 30
const HELPER_RALLY_SHARE: float = 0.5
const RALLY_WAIT_CAP: float = 3.0

# Weekly project
const SEATS: int = 12
const HELPER_EFFORT: float = 40.0
const STAGES: Array[int] = [
	180, 360, 540, 720, 900,
	1080, 1260, 1440, 1620, 1800
]
const SHARED_MARKS: Array[int] = [
	2, 2, 2, 2, 1, 1, 1, 1, 1, 1
]
const SHARED_FULL_AT: float = 96.0
const OWN_MARKS: int = 18
const OWN_STEP: float = 8.0

# Permanent tools
const TOOL_COST0: int = 6
const TOOL_COST_STEP: int = 2
const TOOL_BONUS: float = 0.12

# Weekly twists
const TWIST_NONE: String = ""
const TWIST_WALLS: String = "walls"
const TWIST_GATE: String = "gate"
const TWIST_BEACON: String = "beacon"
const WALLS_PRICE_FACTOR: float = 0.85
const GATE_RALLY_MINUTES: int = 40
const BEACON_HEAD_START: float = 4.0

# Renewal plans
const PLAN_NONE: int = 0
const PLAN_EARLY: int = 1
const PLAN_HIGHEST: int = 2
const PLAN_DISCOUNT: int = 3
const EARLY_STATIONS: int = 6
const EARLY_FACTOR: float = 5.0
const HIGHEST_FACTOR: float = 1.25
const PLAN_PRICE_FACTOR: float = 0.80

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

var insight: int = 0:
	set(value):
		var clean: int = clampi(value, 0, MAX_COUNT)
		if insight != clean:
			insight = clean
			_dirty = true

var renewals: int = 0:
	set(value):
		renewals = clampi(value, 0, MAX_COUNT)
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

var gifts: float = 0.0:
	set(value):
		gifts = minf(_safe_float(value), RALLY_WAIT_CAP)

var effort_week: float = 0.0:
	set(value):
		effort_week = _safe_float(value)

var twist: String = "":
	set(value):
		var clean: String = _safe_twist(value)
		if twist != clean:
			twist = clean
			_dirty = true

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
var full_hours: float = FULL_HOURS      # time away that counts in full
var long_bonus: float = 0.0             # extra for each hour in full after the first LONG_AFTER
var shift_room: float = float(RALLY_HOLD)
var start_hours: float = HEAD_START     # supplies to start with after a rebuild
var start_built: int = 0                # how many of the furthest stations stay after a rebuild, at START_LEVEL
var keep_share: float = 0.0             # share of every station's levels that stays
var plan2: int = 0:                     # a second plan at the same time
	set(value):
		if plan2 != value:
			plan2 = value
			_dirty = true

# Station data for the prices now in force.
var _legacy: bool = false
var _growth: float = 0.0
var _base: PackedFloat64Array = PackedFloat64Array()
var _unit: PackedFloat64Array = PackedFloat64Array()
var _bulk_factors: PackedFloat64Array = PackedFloat64Array()

# Cached quotes and production.
var _quoted_lv: PackedInt32Array = PackedInt32Array()
var _quoted_best: int = -1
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
	_quoted_lv.resize(STATIONS)
	_quoted_lv.fill(-1)
	_level_prices.resize(STATIONS)
	_level_units.resize(STATIONS)
	_prices.resize(STATIONS)
	_rates.resize(STATIONS)
	_paybacks.resize(STATIONS)

	_refresh()


func _opening() -> bool:
	return not _legacy and renewals == 0


func _set_prices(growth: float) -> void:
	_growth = growth
	_quoted_lv.fill(-1)

	for k: int in range(STATIONS):
		var exponent: float = float(k * (k - 1)) / 2.0
		_base[k] = COST0 * pow(COST_STEP, k) * pow(COST_ACCEL, exponent)
		_unit[k] = OUT0 * pow(OUT_STEP, k)
		if _opening() and k < OPENING_COST.size():
			_base[k] = OPENING_COST[k]
			_unit[k] = OPENING_UNIT[k]

	_bulk_factors.resize(DOUBLE_EVERY + 1)
	_bulk_factors[0] = 0.0
	var term: float = 1.0
	for n: int in range(1, DOUBLE_EVERY + 1):
		_bulk_factors[n] = _bulk_factors[n - 1] + term
		term *= _growth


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


static func _safe_twist(value: String) -> String:
	match value:
		TWIST_WALLS, TWIST_GATE, TWIST_BEACON:
			return value
		_:
			return TWIST_NONE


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
	if twist == TWIST_WALLS:
		factor *= WALLS_PRICE_FACTOR
	if _has_plan(PLAN_DISCOUNT):
		factor *= PLAN_PRICE_FACTOR
	return factor


func _bulk_cost(single: float, n: int) -> float:
	if n <= 0:
		return 0.0
	if n <= DOUBLE_EVERY:
		return _mul(single, _bulk_factors[n])

	var growth: float = _power(_growth, n)
	if growth >= MAX_VALUE:
		return MAX_VALUE

	var factor: float = (growth - 1.0) / (_growth - 1.0)
	return _mul(single, factor)


# With PLAN_HIGHEST the bonus sits on whichever station earns most, so a purchase can never lower income.
func _output_gain(k: int, n: int) -> float:
	var level: int = lv[k]
	var extra_units: float = float(n)

	if n == _next_doubling(level):
		extra_units = (
			float(level) * (DOUBLE_FACTOR - 1.0)
			+ float(n) * DOUBLE_FACTOR
		)

	var early: float = _early_factor(k)
	var gain: float = _mul(_mul(_level_units[k], extra_units), early)

	if _has_plan(PLAN_HIGHEST):
		var top_raw: float = _mul(_mul(_level_units[_top], float(lv[_top])), _early_factor(_top))
		var after: float = _add(_mul(_mul(_level_units[k], float(level)), early), gain)
		gain = _add(gain, maxf(0.0, after - top_raw) * (HIGHEST_FACTOR - 1.0))

	return _mul(gain, _multiplier)


func _refresh() -> void:
	# Packed arrays can be edited directly by callers. Comparing the snapshot
	# also detects element changes that would bypass a property setter.
	if not _dirty and best == _quoted_best and lv == _quoted_lv:
		return

	_normalise_levels()

	var growth: float = OPENING_GROWTH if _opening() else COST_GROWTH
	if growth != _growth:
		_set_prices(growth)

	_multiplier = _mul(
		1.0 + INSIGHT_BONUS * float(insight),
		_power(1.0 + TOOL_BONUS, tools)
	)

	var discount: float = _price_factor()
	_total_rate = 0.0

	for k: int in range(STATIONS):
		var level: int = lv[k]

		# Only changed levels need their exponential terms recalculated.
		if level != _quoted_lv[k]:
			_level_prices[k] = _mul(_base[k], _power(_growth, level))
			var doubles: int = floori(float(level) / float(DOUBLE_EVERY))
			_level_units[k] = _mul(_mul(_unit[k], _power(DOUBLE_FACTOR, doubles)), _boost[k])

		if _level_prices[k] >= MAX_VALUE:
			_prices[k] = MAX_VALUE
		else:
			_prices[k] = _mul(_level_prices[k], discount * _cheaper[k] * (FIRST_BENCH_PRICE if _legacy and renewals == 0 and k == 3 else 1.0))

	_top = 0
	var most: float = 0.0
	for k: int in range(STATIONS):
		var raw: float = _mul(_mul(_level_units[k], float(lv[k])), _early_factor(k))
		if raw > most:
			most = raw
			_top = k

	for k: int in range(STATIONS):
		var raw: float = _mul(_level_units[k], float(lv[k]))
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
			var bulk: float = _bulk_cost(_prices[k], nearby)
			var bulk_payback: float = _ratio(bulk, _output_gain(k, nearby))
			payback = minf(payback, bulk_payback)

		_paybacks[k] = payback

	_quoted_lv = lv.duplicate()
	_quoted_best = best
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


## What it would make with one more level. Not the same as what the yard gains: a bonus can move from one station to another.
func station_rate_after(k: int) -> float:
	var d := to_dict(); d.lv = Array(lv); d.lv[k] += 1; var r := Rules.new(); r.set_boosts(_boost, _cheaper); r.plan2 = plan2; r.from_dict(d); return r.station_rate(k)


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
	return _bulk_cost(_prices[k], n)


func to_next_doubling(k: int) -> int:
	if not _valid_station(k):
		return 0
	_refresh()
	return _next_doubling(lv[k])


func best_buy() -> Dictionary:
	_refresh()

	var chosen: int = -1
	var lowest_score: float = MAX_VALUE
	var available: int = mini(STATIONS, best + 2)

	for k: int in range(available):
		if lv[k] >= MAX_LEVEL or _prices[k] >= MAX_VALUE:
			continue

		var score: float = _prices[k]
		if not CHEAPEST_FIRST:
			score = _paybacks[k]
			if _prices[k] > bank:
				var wait: float = _ratio(_prices[k] - bank, _total_rate)
				if _opening():
					wait = _mul(wait, OPENING_WAIT)
				elif renewals == 0 and best >= 2 and best <= 3:
					wait = _mul(wait, FIRST_YARD_WAIT)
				score = _add(score, wait)

		if chosen < 0 or score < lowest_score:
			chosen = k
			lowest_score = score

	if chosen < 0:
		return {"k": -1, "n": 0, "cost": 0.0}

	var n: int = _next_doubling(lv[chosen])
	var cost: float = _bulk_cost(_prices[chosen], n)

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

	var cost: float = _bulk_cost(_prices[k], n)
	return cost < MAX_VALUE and bank >= cost


func buy(k: int, n: int = 1) -> bool:
	if not can_afford(k, n):
		return false

	var cost: float = _bulk_cost(_prices[k], n)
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
	return full + long_bonus * maxf(0.0, full - LONG_AFTER) + SLOW_RATE * slow


func _accrue_charges(hours: float) -> void:
	charges += hours / RALLY_EVERY


func return_from_away(hours: float) -> Dictionary:
	var elapsed: float = _safe_float(hours)
	var counted: float = counted_away_hours(elapsed)
	var hourly: float = _mul(rate(), SECONDS_PER_HOUR)
	var away_supplies: float = _mul(hourly, counted)
	var shift_supplies: float = _mul(hourly, gifts)
	var supplies: float = _add(away_supplies, shift_supplies)

	_credit(supplies)
	gifts = 0.0
	_accrue_charges(elapsed)
	effort_week = _add(effort_week, minf(elapsed, FULL_HOURS))

	# Supplies includes the portion earned from waiting shifts.
	return {
		"supplies": supplies,
		"from_shifts": shift_supplies,
		"hours_counted": counted,
		"charges": charges
	}


func tick(seconds: float) -> void:
	var elapsed: float = _safe_float(seconds)
	if elapsed <= 0.0:
		return

	earn(elapsed)
	var hours: float = elapsed / SECONDS_PER_HOUR
	_accrue_charges(hours)
	effort_week = _add(effort_week, hours)


func use_charges() -> Dictionary:
	var count: int = floori(charges)
	if count == 0:
		return {"count": 0, "supplies": 0.0}

	charges -= float(count)
	var minutes: int = GATE_RALLY_MINUTES if twist == TWIST_GATE else RALLY_MINUTES
	var seconds: float = float(count * minutes) * SECONDS_PER_MINUTE
	var supplies: float = earn(seconds * shift_factor)

	return {"count": count, "supplies": supplies}


func receive_shift(minutes: float) -> void:
	var incoming: float = _safe_float(minutes) / MINUTES_PER_HOUR
	gifts = minf(RALLY_WAIT_CAP, gifts + incoming)


func insight_total() -> int:
	if life <= 0.0:
		return 0

	var total: float = pow(life / INSIGHT_UNIT, INSIGHT_POW)
	return int(minf(total, float(MAX_COUNT)))


func can_renew() -> bool:
	var total: int = insight_total()

	if renewals == 0:
		return total >= FIRST_INSIGHT and total > insight

	var required: int = (
		ceili((EARLY_RENEWAL_FACTOR if insight < MATURE_INSIGHT else RENEWAL_FACTOR) * float(INSIGHT_OFFSET + insight))
		- INSIGHT_OFFSET
	)
	return total >= required and total > insight


## What the yard would start with if it were rebuilt now.
func start_supplies() -> float:
	var hours: float = start_hours + ((BEACON_HEAD_START - HEAD_START) if twist == TWIST_BEACON else 0.0)
	return _mul(rate(), hours * SECONDS_PER_HOUR)


func renew(new_plan: int = PLAN_NONE) -> bool:
	if new_plan < PLAN_NONE or new_plan > PLAN_DISCOUNT:
		return false
	if not can_renew():
		return false

	var starting_bank: float = start_supplies()
	var new_insight: int = insight_total()

	insight = new_insight
	renewals = mini(renewals + 1, MAX_COUNT)
	plan = new_plan

	for k: int in range(STATIONS):
		var kept: int = floori(float(lv[k]) * keep_share)
		if k > best - start_built:
			kept = maxi(kept, mini(START_LEVEL, lv[k]))
		lv[k] = kept
	lv[0] = maxi(lv[0], 1)
	best = 0
	bank = starting_bank

	_dirty = true
	_refresh()
	return true


func _tool_batch_cost(count: int) -> float:
	if count <= 0:
		return 0.0

	var first_cost: float = float(TOOL_COST0) + float(TOOL_COST_STEP) * float(tools)
	var increase: float = float(TOOL_COST_STEP) * float(count - 1)
	return float(count) * (first_cost + increase * 0.5)


func add_marks(m: float) -> int:
	marks = _add(marks, _safe_float(m))

	var first_cost: float = float(TOOL_COST0) + float(TOOL_COST_STEP) * float(tools)
	if marks < first_cost or tools >= MAX_COUNT:
		return 0

	# The arithmetic series avoids an unbounded loop on very large saves.
	var low: int = 0
	var high: int = mini(
		MAX_COUNT - tools,
		int(minf(float(MAX_COUNT), marks / first_cost))
	)

	while low < high:
		var middle: int = low + ((high - low + 1) >> 1)
		if _tool_batch_cost(middle) <= marks:
			low = middle
		else:
			high = middle - 1

	var bought: int = low
	if bought > 0:
		marks = maxf(0.0, marks - _tool_batch_cost(bought))
		tools += bought
		_refresh()

	return bought


static func stage_for(total_effort: float) -> int:
	var effort: float = _safe_float(total_effort)
	var stage: int = 0

	for threshold: int in STAGES:
		if effort < float(threshold):
			break
		stage += 1

	return stage


static func crew_effort(member_efforts: Array) -> float:
	var total: float = 0.0

	for seat: int in range(SEATS):
		var effort: float = HELPER_EFFORT
		if seat < member_efforts.size():
			effort = maxf(HELPER_EFFORT, _read_number(member_efforts[seat]))
		total = _add(total, effort)

	return total


# Python round() uses nearest-even rounding at exact half marks.
static func _round_even(value: float) -> int:
	var lower: int = floori(value)
	var fraction: float = value - float(lower)

	if fraction < 0.5:
		return lower
	if fraction > 0.5:
		return lower + 1
	return lower + lower % 2


static func payout(own_effort: float, stage: int) -> Dictionary:
	var effort: float = _safe_float(own_effort)
	var reached: int = clampi(stage, 0, SHARED_MARKS.size())
	var available: int = 0

	for i: int in range(reached):
		available += SHARED_MARKS[i]

	var own: int = floori(minf(float(OWN_MARKS), effort / OWN_STEP))
	var fraction: float = minf(1.0, effort / SHARED_FULL_AT)
	var shared: int = _round_even(float(available) * fraction)

	return {"own": own, "shared": shared, "total": own + shared}


func to_dict() -> Dictionary:
	_refresh()
	return {
		"legacy_economy": _legacy,
		"bank": bank,
		"life": life,
		"lv": Array(lv),
		"insight": insight,
		"renewals": renewals,
		"tools": tools,
		"best": best,
		"marks": marks,
		"charges": charges,
		"gifts": gifts,
		"effort_week": effort_week,
		"twist": twist,
		"plan": plan
	}


func from_dict(d: Variant) -> Rules:
	var data: Dictionary = {}
	if typeof(d) == TYPE_DICTIONARY:
		data = d

	_legacy = data.get("legacy_economy", data.has("lv")) == true
	bank = _read_number(data.get("bank", 0.0))
	life = _read_number(data.get("life", 0.0))
	insight = _read_count(data.get("insight", 0))
	renewals = _read_count(data.get("renewals", 0))
	tools = _read_count(data.get("tools", 0))
	marks = _read_number(data.get("marks", 0.0))
	charges = _read_number(data.get("charges", 0.0))
	gifts = _read_number(data.get("gifts", 0.0))
	effort_week = _read_number(data.get("effort_week", 0.0))

	var saved_twist: Variant = data.get("twist", TWIST_NONE)
	if typeof(saved_twist) == TYPE_STRING:
		twist = _safe_twist(String(saved_twist))
	else:
		twist = TWIST_NONE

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

	# Ownership determines best. Never trust a stale or corrupt saved index.
	_dirty = true
	_refresh()
	return self
