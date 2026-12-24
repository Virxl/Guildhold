class_name Hall extends Feature
## The clan hall, from your side: what a donation costs you. The buildings, and who gave what, belong to the clan: see guild/guild_state.gd.
## Each donation of yours costs more than your last one in the same building, and the price falls again with time.

signal raised(k: int)                # building k has a new level

const HOTTEST := 200.0
static var data: Dictionary = GuildState.data
static var num: Dictionary = GuildState.num
static var N: int = GuildState.buildings()
var heat: Array[float] = []          # how often your price has risen and not yet fallen again
var known: Array[int] = []           # the levels you have been shown
var old := {}                        # a hall from a save before 0.6, until the clan has taken it over


func id() -> String: return "hall"
func reset() -> void: heat.resize(N); heat.fill(0.0); known.resize(N); known.fill(0); old = {}
func to_dict() -> Dictionary: return {heat = heat, known = known}
func from_dict(d: Dictionary) -> void:
	reset(); if d.get("buildings") is Dictionary: old = d; for k in N: if d.buildings.get(data.buildings[k].id) is Dictionary: heat[k] = clampf(Game._n(d.buildings[data.buildings[k].id], "heat", 0.0), 0.0, HOTTEST)
	for k in N:
		if d.get("heat") is Array and k < d.heat.size(): heat[k] = clampf(Raid._num(d.heat[k]), 0.0, HOTTEST)
		if d.get("known") is Array and k < d.known.size(): known[k] = clampi(int(Raid._num(d.known[k])), 0, 10)
func guild() -> Guild: return game.feature("guild")
func state() -> GuildState: return guild().state()


# ---- the buildings

func open() -> bool: return guild().has()
func level(k: int) -> int: return state().lv[k] if open() else 0
func full(k: int) -> bool: return open() and state().full(k)
func need(k: int) -> int: return state().need(k)
func mine(k: int) -> int: return int(state().given[k].get(guild().link.me, 0))
func others(k: int) -> int: return state().have(k) - mine(k)
func levels() -> int: return state().levels() if open() else 0


# ---- what you give

func income() -> float: return guild().income()
## What your next donation costs, in minutes of the best income there has been.
func minutes(k: int) -> float: return float(num.minutes) * pow(float(num.rise), heat[k])
func price(k: int) -> float: return maxf(1.0, Rules._mul(minutes(k) * 60.0, income()))
func can_pay(k: int) -> bool: return k >= 0 and k < N and open() and not full(k) and game.rules.bank >= price(k) and price(k) < Rules.MAX_VALUE
func pay(k: int) -> bool:
	if not can_pay(k): return false
	var p := price(k); if not guild().act("donate", {k = k}).ok: return false
	game.rules.bank -= p; guild().link.paid(p); heat[k] = minf(HOTTEST, heat[k] + 1.0); return true
## The wisest donation now: what helps most for the least.
func best() -> int:
	var out := -1; var score := 0.0
	if open(): for k in N: if not full(k): var x := float(data.buildings[k].worth) / minutes(k) / need(k); if x > score: score = x; out = k
	return out
func passed(seconds: float, _here: bool) -> void: for k in N: heat[k] = maxf(0.0, heat[k] - seconds / float(num.falls))


# ---- what it is good for

func _bonus(k: int, more := 0) -> float: return state().bonus(k, more) if open() else 1.0
func rate_factor(_k: int) -> float: return _bonus(0)
func price_factor(_k: int) -> float: return _bonus(2)
func shift_factor() -> float: return _bonus(3)
func material_factor() -> float: return _bonus(4)
func click_factor() -> float: return _bonus(5)


# ---- in words

static func name_(k: int) -> String: return data.buildings[k].name
func percent(k: int, more := 0) -> int: return roundi(absf(_bonus(k, more) - 1.0) * 100.0)
func now_(k: int) -> String: return data.buildings[k].now % percent(k) if level(k) > 0 else str(data.ui.nothing)
func then_(k: int) -> String: return data.ui.full if full(k) else data.ui.next % [level(k) + 1, (data.buildings[k].now if level(k) == 0 else data.buildings[k].then) % percent(k, 1)]


## New levels you have not been shown yet.
func fresh() -> Array: return range(N).filter(func(k: int) -> bool: return level(k) > known[k])
func shown() -> void: for k in N: known[k] = level(k)
func mark(where: String) -> bool: return where == "company" and not fresh().is_empty()
