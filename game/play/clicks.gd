class_name Clicks extends Feature
## Upgrades for clicking the strongbox: the crowbar, and lucky clicks. They stay when the hideout moves. All numbers and words are in clicks.json.
## The crowbar has no last level. Every level multiplies what a click pays, so each one is felt, and every fifth multiplies it by another half.

const MOST_AHEAD := 1.0e60           # no head start is ever believed above this. With more the prices would run over, and a price that runs over reads as 0
const OLD_CLICK := 0.1               # until version 0.3 a click paid this many seconds of income

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/clicks.json"))
var levels := {}
var ahead := 1.0                     # somebody from before there were these upgrades keeps what a click paid them, and their level 1 costs more to match. 1 for everybody new
var rng := RandomNumberGenerator.new()


func id() -> String: return "clicks"
func _init() -> void: rng.randomize()
## A new town starts with a new lockpick. Lucky clicks stay.
func rebuilt() -> void: ahead = 1.0; levels.crowbar = 0
func reset() -> void:
	ahead = 1.0; levels.clear()
	for u: Dictionary in data.ups: levels[u.id] = 0
func to_dict() -> Dictionary: return {levels = levels, ahead = ahead}
func from_dict(d: Dictionary) -> void:
	reset(); var new_ := not d.get("levels") is Dictionary; var had: Dictionary = {} if new_ else d.levels
	for u: Dictionary in data.ups: levels[u.id] = int(clampf(Game._n(had, u.id, 0.0), 0.0, float(u.most)))
	ahead = clampf(Game._n(d, "ahead", 1.0), 1.0, MOST_AHEAD)
	if new_:        # a save from before: clicks go on paying a tenth of a second of the best income there has been
		game.boosts(); var goals: Goals = game.feature("goals")
		var best: float = maxf(game.rules.rate(), goals.top.rate); ahead = clampf(maxf(1.0, best * OLD_CLICK) / pow(_share_of(best), float(data.follows)), 1.0, MOST_AHEAD)


# ---- the list

func list() -> Array[String]:
	var out: Array[String] = []
	for u: Dictionary in data.ups: out.append(str(u.id))
	return out
static func _up(id_: String) -> Dictionary:
	for u: Dictionary in data.ups: if u.id == id_: return u
	return data.ups[0]
func name_(id_: String) -> String: return _up(id_).name
func line(id_: String) -> String: return _up(id_).line
func level(id_: String) -> int: return int(levels.get(id_, 0))
func full(id_: String) -> bool: return level(id_) >= int(_up(id_).most)
## Lucky clicks wait until the crowbar has a few levels.
func open(id_: String) -> bool: return level(id_) > 0 or level("crowbar") >= int(_up(id_).get("opens", 0))


# ---- prices

## The level of the next big jump, or 0 if there is none left.
func next_jump(id_: String) -> int:
	var u := _up(id_); var l := level(id_)
	if u.has("every"): return (l / int(u.every) + 1) * int(u.every)
	for q: Array in u.pays: if int(q[0]) > l: return int(q[0])
	return 0


## What the next n levels cost together.
func price(id_: String, n := 1) -> float:
	var u := _up(id_); var g := float(u.growth)
	if n < 1: return 0.0
	return Rules._mul(_first_price(u), Rules._power(g, level(id_))) if n == 1 else Rules._mul(price(id_), (Rules._power(g, n) - 1.0) / (g - 1.0))
## An older save starts at level 0 with clicks that pay more, so its levels cost what they would have cost to get there.
func _first_price(u: Dictionary) -> float: return Rules._mul(float(u.price), Rules._safe_float(pow(ahead, 1.0 / (1.0 - float(data.follows)))))


## How many levels the button buys: as many as you can pay for, but not past the next jump. At least one, so that there is always a price to show.
func count(id_: String) -> int:
	var u := _up(id_); var g := float(u.growth); var to := next_jump(id_); var most := maxi(1, (to if to > 0 else int(u.most)) - level(id_)); var one := price(id_)
	if game.rules.bank < one: return 1
	var n := clampi(int(log(1.0 + game.rules.bank / one * (g - 1.0)) / log(g)), 1, most)
	if n < most and game.rules.bank >= price(id_, n + 1): n += 1        # the logarithm can be off by a hair
	while n > 1 and game.rules.bank < price(id_, n): n -= 1
	return n


func can_buy(id_: String, n := 1) -> bool:
	if n < 1 or not levels.has(id_) or not open(id_) or level(id_) + n > int(_up(id_).most): return false
	var c := price(id_, n); return c < Rules.MAX_VALUE and game.rules.bank >= c
func buy(id_: String, n := 1) -> bool:
	if not can_buy(id_, n): return false
	game.rules.bank -= price(id_, n); levels[id_] = level(id_) + n
	for f in game.features: f.bought(-1, n)
	return true


# ---- what they do

static func _share_of(rate: float) -> float: return 1.0 + rate * Game.CLICK
## What a click pays before the upgrades, the class and the perks: $1, and more as the hideout grows.
func base() -> float: return Rules._mul(pow(_share_of(game.rules.rate()), float(data.follows)), _hall())
func _hall() -> float: return game.features.reduce(func(a: float, f: Feature) -> float: return a * f.click_factor(), 1.0)        # none yet while the features load
## What the crowbar multiplies a click by, now or with more levels.
func factor(more := 0) -> float: return Rules._mul(ahead, strength(level("crowbar") + more))
static func strength(l: int) -> float:
	var u := _up("crowbar"); var first: Array = u.first; var x := 1.0
	for i in mini(l, first.size()): x *= float(first[i])
	return Rules._mul(Rules._mul(x, Rules._power(float(u.step), l - first.size())), Rules._power(float(u.jump), l / int(u.every)))
## How likely a click is to be a lucky one, and how many times as much it pays then.
func chance(more := 0) -> float: var u := _up("luck"); return float(u.step) * mini(level("luck") + more, int(u.most))
func pays(more := 0) -> float:
	var u := _up("luck"); var l := level("luck") + more; var x := 1.0
	for q: Array in u.pays: if l >= int(q[0]): x = float(q[1])
	return x
## A click is worth this many times as much on average.
func average(more := 0) -> float: return 1.0 + (1.0 - (1.0 - chance(more)) * (0.9 if (game.feature("perks") as Perks).has("tenth") else 1.0)) * (pays(more) - 1.0)
func roll() -> bool: return rng.randf() < chance()
## Clicks a second while the mouse button is held on the strongbox.
func hold_rate() -> float: return float(data.hold)


# ---- in words

func now_(id_: String) -> String: return then_(id_, 0)
func then_(id_: String, n := 1) -> String:
	if id_ == "crowbar": return _up(id_).now % Kit.cash(Rules._mul(game.click_worth() / factor(), factor(n)))
	return _up(id_).now % [String.num(chance(n) * 100.0, 1).trim_suffix(".0"), String.num(pays(n), 0)]
## What to look forward to: "×1.5 at level 10".
func bonus_(id_: String) -> String:
	var u := _up(id_); var at := next_jump(id_)
	if not open(id_): return u.none % int(u.opens)
	if at == 0: return ""
	return u.bonus % at if id_ == "crowbar" else u.bonus % [String.num(pays(at - level(id_)), 0), at]
