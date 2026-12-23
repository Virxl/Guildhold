extends SceneTree

const GameRules = preload("res://rules.gd")
const REL_TOLERANCE: float = 1.0e-10
const ABS_TOLERANCE: float = 1.0e-9

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	_test_initial_state()
	_test_prices_and_output()
	_test_bulk_prices()
	_test_purchases()
	_test_suggestions()
	_test_away_time()
	_test_live_play()
	_test_charges_and_gifts()
	_test_renewal()
	_test_tools()
	_test_weekly_project()
	_test_plans()
	_test_twists()
	_test_save_round_trip()
	_test_corrupt_saves()
	_test_numeric_limits()
	_test_cache_invalidation()

	print("RESULT: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _check(label: String, condition: bool) -> void:
	if condition:
		_passed += 1
		print("PASS: " + label)
	else:
		_failed += 1
		print("FAIL: " + label)


func _near(actual: float, expected: float) -> bool:
	if not is_finite(actual) or not is_finite(expected):
		return false
	var tolerance: float = maxf(
		ABS_TOLERANCE,
		REL_TOLERANCE * maxf(absf(actual), absf(expected))
	)
	return absf(actual - expected) <= tolerance


func _check_float(label: String, actual: float, expected: float) -> void:
	if _near(actual, expected):
		_check(label, true)
	else:
		_check(
			"%s (expected %s, got %s)" % [label, str(expected), str(actual)],
			false
		)


func _finite_nonnegative(value: float) -> bool:
	return is_finite(value) and value >= 0.0


func _test_initial_state() -> void:
	var r: GameRules = GameRules.new()

	_check("Exactly 20 stations", r.lv.size() == 20)
	_check("First station starts at level one", r.lv[0] == 1)

	var remaining_empty: bool = true
	for k: int in range(1, 20):
		if r.lv[k] != 0:
			remaining_empty = false

	_check("Remaining stations start empty", remaining_empty)
	_check("Initial highest station is zero", r.best == 0)
	_check_float("Initial bank", r.bank, 0.0)
	_check_float("Initial lifetime output", r.life, 0.0)
	_check_float("Initial multiplier", r.mult(), 1.0)
	_check_float("Initial production per second", r.rate(), 0.5)
	_check("No initial insight or renewals", r.insight == 0 and r.renewals == 0)
	_check("No initial tools", r.tools == 0)
	_check_float("Initial marks", r.marks, 0.0)
	_check_float("Initial gifts", r.gifts, 0.0)
	_check_float("Initial charges", r.charges, 0.0)
	_check_float("Initial weekly effort", r.effort_week, 0.0)
	_check("No initial plan or twist", r.plan == 0 and r.twist == "")


func _test_prices_and_output() -> void:
	var r: GameRules = GameRules.new()

	_check_float("Station zero next price is 10 times 1.13", r.price(0), 30.0)
	_check_float("Station one base price", r.price(1), 80.0)
	_check_float("Station two base price", r.price(2), 275.0)
	_check_float("The first yard's bench is cheap", r.price(3), 900.0)
	r.renewals = 1
	_check_float("Station three base price", r.price(3), 80000.0)
	r.renewals = 0
	_check_float("Unowned station has no production", r.station_rate(1), 0.0)
	_check_float("Initial two-level price", r.price_n(0, 2), 67.5)

	r.lv[0] = 2
	_check_float("Level two next price", r.price(0), 37.5)
	_check_float("Level two production", r.station_rate(0), 1.0)

	r.lv[1] = 1
	r.lv[2] = 1
	r.lv[3] = 1
	_check_float("Station one unit production", r.station_rate(1), 0.75)
	_check_float("Station two unit production", r.station_rate(2), 1.25)
	_check_float("Station three unit production", r.station_rate(3), 2.5)
	_check_float("Production sums all stations", r.rate(), 5.5)
	_check_float("Station one second level price", r.price(1), 100.0)

	r.lv[0] = 24
	_check_float("Production immediately before doubling", r.station_rate(0), 12.0)
	_check("One level until doubling", r.to_next_doubling(0) == 1)

	r.lv[0] = 25
	_check_float("Production at first doubling", r.station_rate(0), 25.0)
	_check("Next doubling resets to 25 levels", r.to_next_doubling(0) == 25)

	r.lv[0] = 49
	_check_float("Production before second doubling", r.station_rate(0), 49.0)

	r.lv[0] = 50
	_check_float("Production at second doubling", r.station_rate(0), 100.0)

	r.insight = 10
	r.tools = 2
	_check_float("Insight and tools multiply", r.mult(), 1.8816)
	_check_float("Station output includes permanent bonuses", r.station_rate(0), 188.16)
	_check_float("Permanent bonuses leave prices unchanged", r.price(1), 100.0)

	_check_float("Negative station price is safe", r.price(-1), 0.0)
	_check_float("Out-of-range station production is safe", r.station_rate(20), 0.0)
	_check("Invalid station has no doubling", r.to_next_doubling(20) == 0)


func _test_bulk_prices() -> void:
	var cases: Array[Array] = [
		[0, 1, 1],
		[0, 1, 24],
		[0, 24, 2],
		[1, 0, 25],
		[2, 17, 8],
		[3, 42, 37],
		[10, 75, 80],
		[19, 100, 100]
	]

	for entry: Array in cases:
		var k: int = int(entry[0])
		var level: int = int(entry[1])
		var count: int = int(entry[2])
		var r: GameRules = GameRules.new()
		r.lv[k] = level

		var bulk: float = r.price_n(k, count)
		var singles: float = 0.0
		for i: int in range(count):
			singles += r.price(k)
			r.lv[k] += 1

		_check_float(
			"Bulk equals singles at station %d, level %d, count %d" % [k, level, count],
			bulk,
			singles
		)

	var discounted: GameRules = GameRules.new()
	discounted.twist = "walls"
	discounted.plan = 3
	var discounted_bulk: float = discounted.price_n(0, 30)
	var discounted_singles: float = 0.0
	for i: int in range(30):
		discounted_singles += discounted.price(0)
		discounted.lv[0] += 1

	_check_float("Discounted bulk equals discounted singles", discounted_bulk, discounted_singles)
	_check_float("Zero-level quote", discounted.price_n(0, 0), 0.0)
	_check_float("Negative-level quote", discounted.price_n(0, -1), 0.0)


func _test_purchases() -> void:
	var r: GameRules = GameRules.new()
	var before: Dictionary = r.to_dict()

	_check("Unaffordable purchase rejected", not r.buy(0, 1))
	_check("Unaffordable purchase changes nothing", r.to_dict() == before)

	r.bank = 1000000.0
	before = r.to_dict()

	_check("Locked station cannot be afforded", not r.can_afford(2, 1))
	_check("Cannot skip an unowned station", not r.buy(2, 1))
	_check("Negative station rejected", not r.buy(-1, 1))
	_check("Station 20 rejected", not r.buy(20, 1))
	_check("Zero quantity rejected", not r.buy(0, 0))
	_check("Negative quantity rejected", not r.buy(0, -3))
	_check("Overflowing level quantity rejected", not r.buy(0, 2147483647))
	_check("Invalid purchases change nothing", r.to_dict() == before)

	r.bank = r.price(0)
	_check("Exact funds are sufficient", r.can_afford(0, 1))
	_check("Exact funds purchase succeeds", r.buy(0, 1))
	_check_float("Exact purchase exhausts bank", r.bank, 0.0)
	_check("Purchase increases level", r.lv[0] == 2)
	_check_float("Purchase does not increase lifetime output", r.life, 0.0)
	_check_float("Purchase refreshes production", r.rate(), 1.0)

	r.bank = 10000.0
	var cost: float = r.price_n(1, 3)
	_check("Bulk purchase succeeds", r.buy(1, 3))
	_check_float("Bulk purchase deducts exact cost", r.bank, 10000.0 - cost)
	_check("New station updates best", r.best == 1)
	_check("Bulk purchase adds all levels", r.lv[1] == 3)
	_check_float("New station contributes production", r.rate(), 3.25)
	_check("Next station unlocks", r.can_afford(2, 1))
	_check("Buying next station succeeds", r.buy(2, 1))
	_check("Highest owned station advances", r.best == 2)
	_check("Buying earlier station succeeds", r.buy(0, 1))
	_check("Earlier purchase preserves highest station", r.best == 2)


func _test_suggestions() -> void:
	var r: GameRules = GameRules.new()
	var suggestion: Dictionary = r.best_buy()

	_check("Initial suggestion is station zero", int(suggestion["k"]) == 0)
	_check("Initial suggestion buys one level", int(suggestion["n"]) == 1)
	_check_float("Initial suggestion quotes next price", suggestion["cost"], 30.0)

	r.lv[0] = 4
	r.bank = 0.0
	suggestion = r.best_buy()
	_check("Waiting time favors affordable progress", int(suggestion["k"]) == 0)

	r.bank = 160.0
	suggestion = r.best_buy()
	_check("Payback favors station one when funded", int(suggestion["k"]) == 1)
	_check("Expensive suggestion stays at one level", int(suggestion["n"]) == 1)
	_check_float("Station one suggestion cost", suggestion["cost"], 80.0)

	r.renewals = 1
	r.lv[0] = 23
	r.bank = 1000.0
	suggestion = r.best_buy()
	_check("Nearby doubling improves the suggestion", int(suggestion["k"]) == 0)
	_check("Nearby doubling still respects bulk budget", int(suggestion["n"]) == 1)

	r = GameRules.new()
	var bulk: float = r.price_n(0, 24)
	r.bank = bulk / 0.05 * 0.99
	suggestion = r.best_buy()
	_check("Above five percent of bank buys one", int(suggestion["n"]) == 1)

	r.bank = bulk / 0.05 * 1.01
	suggestion = r.best_buy()
	_check("Below five percent buys to next doubling", int(suggestion["n"]) == 24)
	_check_float("Suggested bulk cost is accurate", suggestion["cost"], bulk)
	_check("Suggested bulk can be purchased", r.buy(suggestion["k"], suggestion["n"]))
	_check("Suggested bulk reaches first doubling", r.lv[0] == 25)

	r = GameRules.new()
	r.lv[0] = 24
	r.bank = 1000000.0
	suggestion = r.best_buy()
	_check("One level from doubling suggests one", int(suggestion["n"]) == 1)

	r = GameRules.new()
	r.bank = 1.0e100
	for k: int in range(1, 20):
		r.lv[k] = 1
	suggestion = r.best_buy()
	_check(
		"Suggestion remains in bounds with all stations owned",
		int(suggestion["k"]) >= 0 and int(suggestion["k"]) < 20
	)


func _test_away_time() -> void:
	var table: Array[Array] = [
		[0.0, 0.0],
		[12.0, 12.0],
		[24.0, 24.0],
		[48.0, 30.0],
		[168.0, 60.0],
		[400.0, 60.0]
	]

	for row: Array in table:
		var elapsed: float = float(row[0])
		var expected: float = float(row[1])
		var r: GameRules = GameRules.new()

		_check_float(
			"Away counted hours for %s hours" % elapsed,
			r.counted_away_hours(elapsed),
			expected
		)

		var result: Dictionary = r.return_from_away(elapsed)
		_check_float(
			"Away report counted hours for %s hours" % elapsed,
			result["hours_counted"],
			expected
		)
		_check_float(
			"Away supplies for %s hours" % elapsed,
			result["supplies"],
			expected * 1800.0
		)
		_check_float("Away bank for %s hours" % elapsed, r.bank, expected * 1800.0)
		_check_float("Away life for %s hours" % elapsed, r.life, expected * 1800.0)
		_check_float(
			"Away effort for %s hours" % elapsed,
			r.effort_week,
			minf(elapsed, 24.0)
		)
		_check_float(
			"Away charges for %s hours" % elapsed,
			result["charges"],
			minf(6.0, elapsed / 4.0)
		)
		_check_float("No implicit shift supplies for %s hours" % elapsed, result["from_shifts"], 0.0)

	var negative: GameRules = GameRules.new()
	_check_float("Negative away time counts zero", negative.counted_away_hours(-10.0), 0.0)
	negative.return_from_away(-10.0)
	_check_float("Negative away time earns nothing", negative.bank, 0.0)
	_check_float("Negative away time adds no effort", negative.effort_week, 0.0)


func _test_live_play() -> void:
	var r: GameRules = GameRules.new()

	r.earn(60.0)
	_check_float("One minute earns 30 supplies", r.bank, 30.0)
	_check_float("Earn updates lifetime supplies", r.life, 30.0)
	_check_float("Earn alone does not add effort", r.effort_week, 0.0)
	_check_float("Earn alone does not add charges", r.charges, 0.0)

	r.tick(7200.0)
	_check_float("Two live hours add 3600 supplies", r.bank, 3630.0)
	_check_float("Live production updates life", r.life, 3630.0)
	_check_float("Two live hours add two effort", r.effort_week, 2.0)
	_check_float("Two live hours add half a charge", r.charges, 0.5)

	r.tick(7200.0)
	_check_float("Four live hours complete one charge", r.charges, 1.0)
	_check_float("Four live hours add four effort", r.effort_week, 4.0)

	r.tick(30.0 * 3600.0)
	_check_float("Live effort is not capped at 24 hours", r.effort_week, 34.0)
	_check_float("Live charges cap at six", r.charges, 6.0)
	_check_float("Live production has no away slowdown", r.bank, 61230.0)

	var before: Dictionary = r.to_dict()
	r.tick(-60.0)
	r.earn(-60.0)
	r.tick(NAN)
	r.earn(INF)
	_check("Invalid live durations change nothing", r.to_dict() == before)


func _test_charges_and_gifts() -> void:
	var r: GameRules = GameRules.new()
	r.return_from_away(400.0)
	_check_float("Away charges cap at six", r.charges, 6.0)

	var bank_before: float = r.bank
	var life_before: float = r.life
	var effort_before: float = r.effort_week
	var rally: Dictionary = r.use_charges()

	_check("All six charges are used", int(rally["count"]) == 6)
	_check_float("Six standard charges pay three hours", rally["supplies"], 5400.0)
	_check_float("Rally supplies enter bank", r.bank, bank_before + 5400.0)
	_check_float("Rally supplies enter life", r.life, life_before + 5400.0)
	_check_float("Rallies do not add effort", r.effort_week, effort_before)
	_check_float("Whole charges are removed", r.charges, 0.0)

	r.charges = 2.75
	rally = r.use_charges()
	_check("Only whole charges are used", int(rally["count"]) == 2)
	_check_float("Two charges pay one hour", rally["supplies"], 1800.0)
	_check_float("Fractional charge remains", r.charges, 0.75)

	rally = r.use_charges()
	_check("Fractional charge cannot be spent", int(rally["count"]) == 0)
	_check_float("Empty rally pays nothing", rally["supplies"], 0.0)
	_check_float("Empty rally preserves fraction", r.charges, 0.75)

	r = GameRules.new()
	r.receive_shift(30.0)
	_check_float("A 30-minute gift adds half an hour", r.gifts, 0.5)
	r.receive_shift(60.0)
	_check_float("Waiting gifts accumulate", r.gifts, 1.5)
	r.receive_shift(300.0)
	_check_float("Waiting gifts cap at three hours", r.gifts, 3.0)
	r.receive_shift(-120.0)
	_check_float("Negative shift cannot remove gifts", r.gifts, 3.0)
	_check_float("Waiting gifts do not pay immediately", r.bank, 0.0)

	r.lv[0] = 2
	var result: Dictionary = r.return_from_away(2.0)
	_check_float("Gifts pay current production", result["from_shifts"], 10800.0)
	_check_float("Away supplies include waiting gifts", result["supplies"], 18000.0)
	_check_float("Combined supplies enter bank", r.bank, 18000.0)
	_check_float("Combined supplies enter life", r.life, 18000.0)
	_check_float("Claim clears gifts", r.gifts, 0.0)
	_check_float("Gifts do not increase counted hours", result["hours_counted"], 2.0)
	_check_float("Gifts do not add effort", r.effort_week, 2.0)
	_check_float("Gifts do not add charges", r.charges, 0.5)

	result = r.return_from_away(0.0)
	_check_float("Gifts cannot be claimed twice", result["supplies"], 0.0)

	r.receive_shift(30.0)
	result = r.return_from_away(0.0)
	_check_float("Zero elapsed time still pays waiting gifts", result["supplies"], 1800.0)


func _test_renewal() -> void:
	var r: GameRules = GameRules.new()

	r.life = 30000000.0
	_check("One insight unit gives one insight", r.insight_total() == 1)
	_check("One insight cannot renew", not r.can_renew())

	r.life = 4800000000.0
	_check("Below first threshold gives nine insight", r.insight_total() == 9)
	_check("Nine insight cannot renew", not r.can_renew())

	var before: Dictionary = r.to_dict()
	_check("Early renewal is rejected", not r.renew(1))
	_check("Failed renewal changes nothing", r.to_dict() == before)

	r.life = 5100000000.0
	_check("First eligible lifetime gives ten insight", r.insight_total() == 10)
	_check("Ten insight permits first renewal", r.can_renew())

	r.lv[1] = 1
	r.tools = 1
	r.marks = 4.5
	r.charges = 2.75
	r.gifts = 1.25
	r.effort_week = 63.0
	r.bank = 999999.0

	_check_float("Old production before renewal", r.rate(), 1.4)

	before = r.to_dict()
	_check("Invalid renewal plan rejected", not r.renew(4))
	_check("Invalid renewal plan preserves state", r.to_dict() == before)

	var old_life: float = r.life
	_check("First renewal succeeds", r.renew(1))
	_check("First renewal grants ten insight", r.insight == 10)
	_check("Renewal counter advances", r.renewals == 1)
	_check("Renewal selects requested plan", r.plan == 1)
	_check_float("Head start uses two hours of old output", r.bank, 10080.0)
	_check_float("Head start leaves lifetime output unchanged", r.life, old_life)
	_check("Renewal resets highest station", r.best == 0)
	_check("Renewal restores first station", r.lv[0] == 1)

	var cleared: bool = true
	for k: int in range(1, 20):
		if r.lv[k] != 0:
			cleared = false
	_check("Renewal clears other stations", cleared)

	_check("Renewal keeps tools", r.tools == 1)
	_check_float("Renewal keeps marks", r.marks, 4.5)
	_check_float("Renewal keeps charges", r.charges, 2.75)
	_check_float("Renewal keeps pending gifts", r.gifts, 1.25)
	_check_float("Renewal keeps weekly effort", r.effort_week, 63.0)
	_check_float("New insight and plan apply after head start", r.rate(), 4.2)
	_check("Cannot renew again immediately", not r.can_renew())

	r.life = 30000000.0 * pow(69.5, 1.0 / 0.45)
	_check("Later threshold test gives 69 insight", r.insight_total() == 69)
	_check("Sixty-nine is not worth a second rebuild", not r.can_renew())

	r.life = 30000000.0 * pow(70.5, 1.0 / 0.45)
	_check("Later threshold test gives 70 insight", r.insight_total() == 70)
	_check("Seventy is", r.can_renew())

	var old_hand: GameRules = GameRules.new()
	old_hand.renewals = 40
	old_hand.insight = 10000000000
	old_hand.life = 30000000.0 * pow(12.4e9, 1.0 / 0.45)
	_check("A mature yard waits for a quarter more", not old_hand.can_renew())
	old_hand.life = 30000000.0 * pow(12.6e9, 1.0 / 0.45)
	_check("and no longer for three times as much", old_hand.can_renew())

	var prior_rate: float = r.rate()
	old_life = r.life
	_check("Second renewal succeeds", r.renew(3))
	_check("Second renewal replaces previous plan", r.plan == 3)
	_check("Second renewal updates insight", r.insight == 70)
	_check("Second renewal counter", r.renewals == 2)
	_check_float("Second head start includes old plan", r.bank, prior_rate * 7200.0)
	_check_float("Second head start preserves life", r.life, old_life)
	_check_float("Previous production plan expires", r.rate(), 2.52)
	_check_float("New discount plan applies", r.price(0), 9.04)


func _test_tools() -> void:
	var r: GameRules = GameRules.new()

	_check("Five marks buy no tools", r.add_marks(5.0) == 0)
	_check_float("Unspent marks remain", r.marks, 5.0)
	_check("Sixth mark buys first tool", r.add_marks(1.0) == 1)
	_check("First tool is recorded", r.tools == 1)
	_check_float("First tool consumes six marks", r.marks, 0.0)
	_check_float("First tool multiplies output by 1.12", r.rate(), 0.56)
	_check_float("First tool leaves price unchanged", r.price(0), 30.0)

	_check("Eight plus ten marks buy two more tools", r.add_marks(18.0) == 2)
	_check("Three tools owned", r.tools == 3)
	_check_float("Tools compound permanently", r.mult(), 1.404928)
	_check_float("Exact batch leaves no marks", r.marks, 0.0)

	r = GameRules.new()
	_check("Twenty-five marks buy three tools", r.add_marks(25.0) == 3)
	_check_float("Batch preserves remaining mark", r.marks, 1.0)
	_check("Fractional marks accumulate", r.add_marks(0.5) == 0)
	_check_float("Fractional remainder is preserved", r.marks, 1.5)
	_check("Negative marks buy nothing", r.add_marks(-100.0) == 0)
	_check_float("Negative marks do not reduce balance", r.marks, 1.5)

	r = GameRules.new()
	_check("Large batch uses arithmetic series", r.add_marks(1005000.0) == 1000)
	_check_float("Large exact batch remainder", r.marks, 0.0)


func _test_weekly_project() -> void:
	_check("Zero effort reaches stage zero", GameRules.stage_for(0.0) == 0)
	_check("Below first threshold", GameRules.stage_for(179.99) == 0)
	_check("Exact first threshold", GameRules.stage_for(180.0) == 1)
	_check("Exact third threshold", GameRules.stage_for(540.0) == 3)
	_check("Exact seventh threshold", GameRules.stage_for(1260.0) == 7)
	_check("Exact final threshold", GameRules.stage_for(1800.0) == 10)
	_check("Stage caps at ten", GameRules.stage_for(100000.0) == 10)

	_check_float("Empty crew has twelve helpers", GameRules.crew_effort([]), 480.0)
	_check_float("Weak members keep helper floor", GameRules.crew_effort([0, 10, 39, 40]), 480.0)
	_check_float("One active member replaces helper", GameRules.crew_effort([150]), 590.0)
	_check_float("Mixed crew applies individual floor", GameRules.crew_effort([150, 100, 20]), 650.0)
	_check_float(
		"Only twelve crew seats count",
		GameRules.crew_effort([50, 50, 50, 50, 50, 50, 50, 50, 50, 50, 50, 50, 999]),
		600.0
	)
	_check_float(
		"Invalid crew values receive helper floor",
		GameRules.crew_effort([NAN, INF, -50, null, "bad"]),
		480.0
	)
	_check("Empty crew reaches stage two", GameRules.stage_for(GameRules.crew_effort([])) == 2)

	var reward: Dictionary = GameRules.payout(150.0, 7)
	_check("150 effort at stage seven pays 18 personal marks", int(reward["own"]) == 18)
	_check("150 effort at stage seven pays 11 shared marks", int(reward["shared"]) == 11)
	_check("150 effort at stage seven pays 29 total", int(reward["total"]) == 29)

	reward = GameRules.payout(150.0, 3)
	_check("150 effort at stage three pays 24 total", int(reward["total"]) == 24)
	_check("Stage three shared award is six", int(reward["shared"]) == 6)

	reward = GameRules.payout(0.0, 10)
	_check("No personal effort earns no marks", int(reward["total"]) == 0)

	reward = GameRules.payout(7.99, 0)
	_check("Below eight effort earns no personal mark", int(reward["own"]) == 0)

	reward = GameRules.payout(8.0, 0)
	_check("Eight effort earns one personal mark", int(reward["own"]) == 1)

	reward = GameRules.payout(48.0, 3)
	_check("Half participation earns half shared marks", int(reward["shared"]) == 3)
	_check("Forty-eight effort earns six personal marks", int(reward["own"]) == 6)

	reward = GameRules.payout(24.0, 1)
	_check("Python rounding sends 0.5 to zero", int(reward["shared"]) == 0)

	reward = GameRules.payout(72.0, 1)
	_check("Python rounding sends 1.5 to two", int(reward["shared"]) == 2)

	reward = GameRules.payout(96.0, 10)
	_check("Full shared participation awards fourteen", int(reward["shared"]) == 14)

	reward = GameRules.payout(10000.0, 99)
	_check("Personal and shared awards both cap", int(reward["total"]) == 32)

	reward = GameRules.payout(-10.0, -1)
	_check("Invalid negative payout is zero", int(reward["total"]) == 0)


func _test_plans() -> void:
	var r: GameRules = GameRules.new()
	for k: int in range(6):
		r.lv[k] = 1

	var baseline_rates: PackedFloat64Array = PackedFloat64Array()
	var baseline_prices: PackedFloat64Array = PackedFloat64Array()

	for k: int in range(20):
		baseline_rates.append(r.station_rate(k))
		baseline_prices.append(r.price(k))

	var baseline_total: float = r.rate()
	var baseline_mult: float = r.mult()

	r.plan = 1
	for k: int in range(20):
		var factor: float = 5.0 if k < 6 else 1.0
		_check_float(
			"Plan one station %d production" % k,
			r.station_rate(k),
			baseline_rates[k] * factor
		)
		_check_float("Plan one station %d price" % k, r.price(k), baseline_prices[k])

	_check_float("Plan one leaves global multiplier unchanged", r.mult(), baseline_mult)
	_check_float("Plan one multiplies station four", r.station_rate(4), 25.0)
	_check_float("Plan one includes station five", r.station_rate(5), 150.0)

	r.plan = 2
	for k: int in range(20):
		var factor: float = 1.25 if k == 5 else 1.0
		_check_float(
			"Plan two station %d production" % k,
			r.station_rate(k),
			baseline_rates[k] * factor
		)
		_check_float("Plan two station %d price" % k, r.price(k), baseline_prices[k])

	_check_float("Plan two leaves global multiplier unchanged", r.mult(), baseline_mult)
	_check_float("Plan two boosts only highest owned station", r.rate(), baseline_total + 7.5)

	r.bank = r.price(6)
	_check("Plan two can open a higher station", r.buy(6, 1))
	_check_float("Old highest loses plan two bonus", r.station_rate(5), 30.0)
	_check_float("New highest receives plan two bonus", r.station_rate(6), 1875.0)

	r = GameRules.new()
	r.plan = 2
	_check_float("Plan two boosts initial highest", r.station_rate(0), 0.625)
	r.bank = 160.0
	r.buy(1, 1)
	_check_float("Plan two transfers off station zero", r.station_rate(0), 0.5)
	_check_float("Plan two transfers onto station one", r.station_rate(1), 0.9375)

	r = GameRules.new()
	for k: int in range(6):
		r.lv[k] = 1
	r.plan = 3

	for k: int in range(20):
		_check_float(
			"Plan three station %d discounted price" % k,
			r.price(k),
			baseline_prices[k] * 0.80
		)
		_check_float(
			"Plan three station %d unchanged production" % k,
			r.station_rate(k),
			baseline_rates[k]
		)

	_check_float("Plan three leaves total rate unchanged", r.rate(), baseline_total)
	_check_float("Plan three leaves multiplier unchanged", r.mult(), baseline_mult)

	r = GameRules.new()
	r.plan = 3
	r.bank = 25.0
	_check("Plan three discount affects affordability", r.can_afford(0, 1))
	_check_float("Plan three bulk discount", r.price_n(0, 2), 67.5 * 0.80)

	r.charges = 1.0
	var rally: Dictionary = r.use_charges()
	_check_float("Discount plan leaves rally length unchanged", rally["supplies"], 900.0)
	_check_float("Discount plan leaves away time unchanged", r.counted_away_hours(48.0), 30.0)


func _test_twists() -> void:
	var r: GameRules = GameRules.new()
	var standard: GameRules = GameRules.new()

	r.twist = "walls"
	for k: int in range(20):
		_check_float(
			"Walls station %d discounted price" % k,
			r.price(k),
			standard.price(k) * 0.85
		)

	_check_float("Walls discounts bulk prices", r.price_n(0, 2), 67.5 * 0.85)
	_check_float("Walls leaves production unchanged", r.rate(), 0.5)
	_check_float("Walls leaves multiplier unchanged", r.mult(), 1.0)
	_check_float("Walls leaves away time unchanged", r.counted_away_hours(48.0), 30.0)

	r.charges = 1.0
	var rally: Dictionary = r.use_charges()
	_check_float("Walls leaves rally length unchanged", rally["supplies"], 900.0)

	r.life = 5100000000.0
	r.renew(0)
	_check_float("Walls leaves head start at two hours", r.bank, 3600.0)
	_check("Walls persists through renewal", r.twist == "walls")

	r = GameRules.new()
	r.twist = "walls"
	r.plan = 3
	_check_float("Walls and discount plan stack multiplicatively", r.price(0), 20.4)
	_check_float("Stacked discounts leave output unchanged", r.rate(), 0.5)

	r = GameRules.new()
	r.twist = "gate"
	_check_float("Gate leaves prices unchanged", r.price(0), 30.0)
	_check_float("Gate leaves production unchanged", r.rate(), 0.5)
	_check_float("Gate leaves away hours unchanged", r.counted_away_hours(48.0), 30.0)

	r.charges = 2.25
	rally = r.use_charges()
	_check("Gate spends whole charges only", int(rally["count"]) == 2)
	_check_float("Gate rallies pay forty minutes each", rally["supplies"], 2400.0)
	_check_float("Gate preserves fractional charge", r.charges, 0.25)
	_check_float("Gate rallies do not add effort", r.effort_week, 0.0)

	r.receive_shift(30.0)
	_check_float("Gate respects explicit received minutes", r.gifts, 0.5)
	r.life = 5100000000.0
	r.renew(0)
	_check_float("Gate leaves head start at two hours", r.bank, 3600.0)

	r = GameRules.new()
	r.twist = "beacon"
	_check_float("Beacon leaves prices unchanged", r.price(0), 30.0)
	_check_float("Beacon leaves production unchanged", r.rate(), 0.5)
	_check_float("Beacon leaves away hours unchanged", r.counted_away_hours(48.0), 30.0)

	r.charges = 1.0
	rally = r.use_charges()
	_check_float("Beacon leaves rally length unchanged", rally["supplies"], 900.0)

	r.lv[1] = 1
	r.life = 5100000000.0
	var old_life: float = r.life
	_check("Beacon renewal succeeds", r.renew(1))
	_check_float("Beacon grants four hours of old production", r.bank, 18000.0)
	_check_float("Beacon head start leaves life unchanged", r.life, old_life)
	_check_float("Beacon leaves new plan production unchanged", r.rate(), 3.75)
	_check("Beacon persists after renewal", r.twist == "beacon")


func _test_save_round_trip() -> void:
	var original: GameRules = GameRules.new()
	original.bank = 123456.75
	original.life = 9876543210.5
	original.lv[0] = 52
	original.lv[1] = 27
	original.lv[2] = 4
	original.insight = 10
	original.renewals = 1
	original.tools = 3
	original.marks = 4.25
	original.charges = 5.75
	original.gifts = 2.5
	original.effort_week = 123.75
	original.twist = "walls"
	original.plan = 2

	var saved: Dictionary = original.to_dict()
	var restored: GameRules = GameRules.new()
	restored.from_dict(saved)

	_check("Save round trip preserves all public fields", restored.to_dict() == saved)
	_check_float("Save round trip restores multiplier", restored.mult(), original.mult())
	_check_float("Save round trip restores rate", restored.rate(), original.rate())
	_check_float("Save round trip restores prices", restored.price(2), original.price(2))
	_check("Save round trip restores highest station", restored.best == 2)
	_check("Save round trip restores suggestion", restored.best_buy() == original.best_buy())

	restored.lv[0] += 1
	_check("Loaded levels are independent of original", original.lv[0] == 52)
	_check("Loaded levels are independent of saved array", int(saved["lv"][0]) == 52)

	saved["lv"][1] = 999
	_check("Exported levels do not alias live levels", original.lv[1] == 27)
	_check("Input array does not alias loaded levels", restored.lv[1] == 27)

	var encoded: String = JSON.stringify(original.to_dict(), "", true, true)
	var decoded: Variant = JSON.parse_string(encoded)
	var json_copy: GameRules = GameRules.new()
	json_copy.from_dict(decoded)

	_check("JSON round trip preserves station levels", json_copy.lv == original.lv)
	_check_float("JSON round trip preserves bank", json_copy.bank, original.bank)
	_check_float("JSON round trip preserves lifetime", json_copy.life, original.life)
	_check_float("JSON round trip preserves production", json_copy.rate(), original.rate())
	_check("JSON round trip preserves plan and twist", json_copy.plan == 2 and json_copy.twist == "walls")

	var original_tick: Dictionary = original.return_from_away(13.5)
	var copied_tick: Dictionary = json_copy.return_from_away(13.5)
	_check("Restored state produces deterministic away result", original_tick == copied_tick)
	_check("Restored state remains deterministic", original.to_dict() == json_copy.to_dict())


func _test_corrupt_saves() -> void:
	var r: GameRules = GameRules.new()
	r.bank = 999.0
	r.tools = 3
	r.plan = 2
	r.from_dict({})

	var fresh: GameRules = GameRules.new()
	_check("Missing fields restore defaults", r.to_dict() == fresh.to_dict())

	r.from_dict(null)
	_check("Null save restores defaults", r.to_dict() == fresh.to_dict())

	r.from_dict("invalid")
	_check("Non-dictionary save restores defaults", r.to_dict() == fresh.to_dict())

	r.from_dict({
		"bank": NAN,
		"life": INF,
		"lv": [-9, 3, "bad", NAN, INF, null, -2, 1.5],
		"insight": -1,
		"renewals": "bad",
		"tools": INF,
		"best": 999,
		"marks": -20.0,
		"charges": -4.0,
		"gifts": -1.0,
		"effort_week": -INF,
		"twist": "unknown",
		"plan": 999
	})

	_check_float("NaN bank restored safely", r.bank, 0.0)
	_check_float("Infinite life restored safely", r.life, 0.0)
	_check("Corrupt save retains twenty stations", r.lv.size() == 20)
	_check("Corrupt first level restored to one", r.lv[0] == 1)
	_check("Valid saved level survives corruption elsewhere", r.lv[1] == 3)
	_check("String level restored to zero", r.lv[2] == 0)
	_check("NaN and infinite levels restored to zero", r.lv[3] == 0 and r.lv[4] == 0)
	_check("Null and negative levels restored to zero", r.lv[5] == 0 and r.lv[6] == 0)
	_check("Fractional level rejected", r.lv[7] == 0)
	_check("Highest station derived from levels", r.best == 1)
	_check("Invalid insight restored to zero", r.insight == 0)
	_check("Invalid renewals restored to zero", r.renewals == 0)
	_check("Invalid tools restored to zero", r.tools == 0)
	_check_float("Negative marks restored to zero", r.marks, 0.0)
	_check_float("Negative charges restored to zero", r.charges, 0.0)
	_check_float("Negative gifts restored to zero", r.gifts, 0.0)
	_check_float("Invalid effort restored to zero", r.effort_week, 0.0)
	_check("Unknown twist removed", r.twist == "")
	_check("Unknown plan removed", r.plan == 0)
	_check_float("Corruption recovery produces correct rate", r.rate(), 14.0)

	r.from_dict({
		"lv": "invalid",
		"bank": "123",
		"life": [],
		"insight": {},
		"tools": true,
		"marks": false,
		"charges": 1000.0,
		"gifts": 1000.0,
		"effort_week": null,
		"twist": 123,
		"plan": 1.5
	})

	_check("Malformed level container uses initial levels", r.lv == fresh.lv)
	_check_float("String bank rejected", r.bank, 0.0)
	_check_float("Array lifetime rejected", r.life, 0.0)
	_check("Invalid numeric containers rejected", r.insight == 0 and r.tools == 0)
	_check_float("Boolean marks rejected", r.marks, 0.0)
	_check_float("Saved charges clamped to six", r.charges, 6.0)
	_check_float("Saved gifts clamped to three", r.gifts, 3.0)
	_check("Wrong twist type rejected", r.twist == "")
	_check("Fractional plan rejected", r.plan == 0)

	var oversized: Array = []
	for k: int in range(30):
		oversized.append(k + 1)

	r.from_dict({"lv": oversized, "best": -100})
	_check("Long level array is truncated", r.lv.size() == 20)
	_check("Last valid level retained", r.lv[19] == 20)
	_check("Highest station recovered from long array", r.best == 19)

	r.from_dict({"lv": PackedInt32Array([2, 4, 6]), "best": 0})
	_check("Packed level arrays load correctly", r.lv[0] == 2 and r.lv[1] == 4 and r.lv[2] == 6)
	_check("Short packed arrays are padded", r.lv[19] == 0)
	_check("Stale low best corrected", r.best == 2)

	r.from_dict({"lv": [], "best": 19})
	_check("Empty levels cannot unlock stations", r.best == 0 and r.lv[0] == 1)

	var recovered: Dictionary = r.to_dict()
	var reloaded: GameRules = GameRules.new()
	reloaded.from_dict(recovered)
	_check("Recovered save round trips cleanly", reloaded.to_dict() == recovered)


func _test_numeric_limits() -> void:
	var r: GameRules = GameRules.new()
	r.from_dict({
		"bank": 1.0e308,
		"life": 1.0e308,
		"lv": [1.0e308, 1.0e308, 999999999],
		"insight": 1.0e308,
		"renewals": 1.0e308,
		"tools": 1.0e308,
		"marks": 1.0e308,
		"charges": 1.0e308,
		"gifts": 1.0e308,
		"effort_week": 1.0e308,
		"plan": 2
	})

	_check("Huge levels fit packed integer storage", r.lv[0] == 2147483647)
	_check("Huge tool count is bounded", r.tools == GameRules.MAX_COUNT)
	_check("Huge insight count is bounded", r.insight == GameRules.MAX_COUNT)
	_check("Huge multiplier remains finite", _finite_nonnegative(r.mult()))
	_check("Huge production remains finite", _finite_nonnegative(r.rate()))
	_check("Huge price remains finite", _finite_nonnegative(r.price(0)))
	_check("Huge bulk quote remains finite", _finite_nonnegative(r.price_n(3, 1000000000)))
	_check("Huge insight calculation remains bounded", r.insight_total() <= GameRules.MAX_COUNT)
	_check("Maximum-level purchase rejected", not r.buy(0, 1))

	for k: int in range(20):
		_check(
			"Station %d remains finite under extreme state" % k,
			_finite_nonnegative(r.price(k)) and _finite_nonnegative(r.station_rate(k))
		)

	var suggestion: Dictionary = r.best_buy()
	_check("Extreme suggestion cost stays finite", _finite_nonnegative(suggestion["cost"]))

	r.tick(1.0e308)
	r.return_from_away(1.0e308)
	r.use_charges()
	r.add_marks(1.0e308)

	var saved: Dictionary = r.to_dict()
	var numeric_fields: Array[String] = [
		"bank", "life", "insight", "renewals", "tools", "best",
		"marks", "charges", "gifts", "effort_week", "plan"
	]

	for field: String in numeric_fields:
		_check(
			"Extreme save field %s remains finite and nonnegative" % field,
			_finite_nonnegative(float(saved[field]))
		)

	var levels_safe: bool = true
	for level: int in r.lv:
		if level < 0:
			levels_safe = false
	_check("Extreme save never produces negative levels", levels_safe)

	r = GameRules.new()
	r.bank = NAN
	r.life = INF
	r.marks = -INF
	r.charges = NAN
	r.gifts = INF
	r.effort_week = -25.0
	_check_float("Direct NaN bank assignment sanitized", r.bank, 0.0)
	_check_float("Direct infinite life assignment sanitized", r.life, 0.0)
	_check_float("Direct infinite marks assignment sanitized", r.marks, 0.0)
	_check_float("Direct NaN charge assignment sanitized", r.charges, 0.0)
	_check_float("Direct infinite gifts assignment sanitized", r.gifts, 0.0)
	_check_float("Direct negative effort assignment sanitized", r.effort_week, 0.0)

	_check_float("Infinite away duration rejected", r.counted_away_hours(INF), 0.0)
	_check_float("NaN away duration rejected", r.counted_away_hours(NAN), 0.0)
	_check("NaN stage input is safe", GameRules.stage_for(NAN) == 0)

	var reward: Dictionary = GameRules.payout(INF, 10)
	_check("Infinite effort payout is safe", int(reward["total"]) == 0)

	r.add_marks(1.0e300)
	_check("Huge mark award completes with bounded tools", r.tools == GameRules.MAX_COUNT)
	_check("Huge mark award leaves finite marks", _finite_nonnegative(r.marks))
	_check("Huge mark award leaves finite rate", _finite_nonnegative(r.rate()))


func _test_cache_invalidation() -> void:
	var r: GameRules = GameRules.new()
	var initial_rate: float = r.rate()
	var initial_price: float = r.price(0)
	var initial_suggestion: Dictionary = r.best_buy()

	var stable: bool = true
	for i: int in range(1000):
		if r.rate() != initial_rate:
			stable = false
		if r.price(0) != initial_price:
			stable = false
		if r.best_buy() != initial_suggestion:
			stable = false
	_check("Repeated cached queries are deterministic", stable)

	r.lv[0] = 25
	_check_float("Direct level mutation refreshes cached production", r.rate(), 25.0)
	_check("Direct level mutation refreshes cached price", r.price(0) > initial_price)

	r.lv[1] = 1
	_check_float("Direct ownership mutation refreshes total production", r.rate(), 25.75)
	_check("Direct ownership mutation refreshes best", r.best == 1)

	r.insight = 10
	_check_float("Direct insight mutation refreshes production", r.rate(), 38.625)

	r.tools = 1
	_check_float("Direct tools mutation refreshes production", r.rate(), 43.26)

	var old_price: float = r.price(1)
	r.twist = "walls"
	_check_float("Twist mutation refreshes cached prices", r.price(1), old_price * 0.85)
	_check_float("Price cache update leaves production unchanged", r.rate(), 43.26)

	r.plan = 1
	_check_float("Plan mutation refreshes production", r.rate(), 216.3)
	r.plan = 0
	_check_float("Removing plan restores production", r.rate(), 43.26)

	r.twist = ""
	_check_float("Removing twist restores prices", r.price(1), old_price)

	r.lv = PackedInt32Array([1, 2, 3])
	_check_float("Replacement level array refreshes production", r.rate(), 9.66)
	_check("Replacement array normalized to twenty levels", r.lv.size() == 20)
	_check("Replacement array refreshes best", r.best == 2)

	r.from_dict({})
	_check_float("Loading defaults clears old production cache", r.rate(), 0.5)
	_check_float("Loading defaults clears old price cache", r.price(0), 30.0)
	_check("Loading defaults clears old ownership cache", r.best == 0)
