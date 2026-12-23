class_name Raid extends Feature
## The raids: what the whole game works towards. A raid needs three strengths. When all three are high enough you can start it, and it always works.
##   Guns to get in, Tools to open the safe, Horses to get away.
## Strengths come from training you buy with cash (kept for good, also when the hideout moves), from the gang, and a little from your class.
## Every target can be robbed three times, each time better guarded and each time for another star. Every star raises all income for good.
## All words are in raid.json. The scene is World.play_raid, the panel is further down.

signal done(entry: Dictionary)

const BARS := 3                                  # 0 guns, 1 tools, 2 horses: the same order as the three classes
const STARS := 3
const STAR_NEED: Array[float] = [1.0, 1.25, 1.5]  # what each star asks for, against the first
const NEED: Array[int] = [12, 18, 22, 27, 33, 41, 51, 62, 74, 87, 100, 114]        # what each of the twelve asks for, before the leanings below
const NEED_STEP := 14                            # and every one after the twelfth
const LEAN := {train = [1.15, 1.0, 0.85], bank = [1.0, 1.15, 0.85], coach = [1.0, 0.85, 1.15], bridge = [0.85, 1.15, 1.0], boat = [1.15, 0.85, 1.0], mine = [0.85, 1.0, 1.15]}
const COST0 := 40.0                              # the first training
const COST_GROWTH := 1.55
const CLASS_BONUS := 0.10
const RAID_PAY := 0.20                           # what a safecracker adds to the cash
const PAY_FIRST := 15.0                          # minutes of income the first raid pays
const PAY_STEP := 2.5
const PAY_MOST := 45.0
const BAGS := 10                                 # money bags to click on while a raid goes on
const BAG := 0.05                                # what each adds
const FROM_CREW := 3                             # a raid takes at least this many
const LEVELS_EACH := 4                           # everybody in the gang adds 1, and 1 more for this many levels
const MOST := 100000

var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/raid.json"))
var lv: Array[int] = [0, 0, 0]                   # training bought
var stars: Array[int] = []                       # for each target, how many of its stars you have
var aim := -1                                    # the target you chose to go back to, or -1 for the next new one


func id() -> String: return "raid"
func reset() -> void: lv = [0, 0, 0]; stars.clear(); aim = -1
func to_dict() -> Dictionary: return {lv = lv, stars = stars, aim = aim}
func from_dict(d: Dictionary) -> void:
	reset(); stars.resize(mini(game.week_n, MOST)); stars.fill(1)        # every target behind you has been robbed once
	if d.get("lv") is Array: for i in mini(BARS, d.lv.size()): lv[i] = clampi(int(_num(d.lv[i])), 0, MOST)
	if d.get("stars") is Array: for i in mini(stars.size(), d.stars.size()): stars[i] = clampi(int(_num(d.stars[i])), 1, STARS)
	choose(int(Game._n(d, "aim", -1)))
static func _num(v: Variant) -> float: return float(v) if (v is float or v is int) and is_finite(float(v)) else 0.0


# ---- which raid

## Raids are talked about once there are enough of you.
func open() -> bool: return game.crew >= FROM_CREW or game.road.size() > 0 or game.week_n > 0
## The target you are getting ready for.
func target() -> int: return aim if aim >= 0 else game.week_n
func stars_of(n: int) -> int: return stars[n] if n < stars.size() else 0
## The star the next raid on n is for, from 1 to 3. More than 3 when there is nothing left to win there.
func star(n: int) -> int: return stars_of(n) + 1
func all_stars() -> int: return stars.reduce(func(a: int, b: int) -> int: return a + b, 0)
## Go back to a target you have robbed before, or on to the next new one with -1.
func choose(n: int) -> void: aim = n if n >= 0 and n < game.week_n and star(n) <= STARS else -1


# ---- how strong you must be, and are

func need(n: int, bar: int, for_star := 0) -> int:
	var base := float(NEED[n]) if n < NEED.size() else float(NEED[-1] + (n - NEED.size() + 1) * NEED_STEP); var s := clampi(for_star if for_star > 0 else star(n), 1, STARS)
	return roundi(base * STAR_NEED[s - 1] * float(LEAN[game.content.weeks[n % 12].silhouette][bar]))


## What the gang adds to one strength.
func gang(bar: int) -> int:
	var c: Crew = game.feature("crew"); var sum := 0
	for i in game.crew: if int(game.content.company[i].role) == bar: sum += member(i, c)
	return sum
func member(i: int, c: Crew = null) -> int: return 1 + int((c if c else game.feature("crew") as Crew).overall(i) / LEVELS_EACH)
## What your class and your perks add.
func extra(bar: int) -> float: return (CLASS_BONUS if game.made and game.me.role == bar else 0.0) + float(game.feature("perks").value("full")) / 100.0
func yours(bar: int) -> int: return floori((lv[bar] + gang(bar)) * extra(bar) + 1e-6)
func have(bar: int) -> int: return lv[bar] + gang(bar) + yours(bar)
## How much training is missing, counting what your class adds to it.
func short(bar: int, n := -1) -> int: return maxi(0, ceili(need(target() if n < 0 else n, bar) / (1.0 + extra(bar)) - 1e-6) - lv[bar] - gang(bar))
func met(bar: int, n := -1) -> bool: return have(bar) >= need(target() if n < 0 else n, bar)
func ready(n := -1) -> bool: return open() and range(BARS).all(func(b: int) -> bool: return met(b, n))
## How far along all three are together, from 0 to 1.
func share(n := -1) -> float:
	var t := target() if n < 0 else n; var sum := 0.0
	for b in BARS: sum += minf(1.0, have(b) / float(need(t, b)))
	return sum / BARS


# ---- training

func cost(bar: int, many := 1) -> float: return minf(Rules.MAX_VALUE, COST0 * pow(COST_GROWTH, lv[bar]) * (pow(COST_GROWTH, many) - 1.0) / (COST_GROWTH - 1.0))


## How many the button buys: as many as you can pay for, but no more than this raid needs. At least one, so that there is always a price to show.
func buy_count(bar: int) -> int:
	var most := maxi(1, short(bar)); var n := 1
	while n < most and game.rules.bank >= cost(bar, n + 1): n += 1
	return n


func can_train(bar: int, many := 1) -> bool: return open() and game.rules.bank >= cost(bar, many) and lv[bar] + many <= MOST
func train(bar: int, many := 1) -> bool:
	if bar < 0 or bar >= BARS or many < 1 or not can_train(bar, many): return false
	game.rules.bank -= cost(bar, many); lv[bar] += many
	for f in game.features: f.trained(bar, many)
	return true


# ---- the raid itself

## Minutes of income a raid on n pays, before the bags.
func minutes(n: int) -> float: return minf(PAY_MOST, PAY_FIRST + PAY_STEP * n) * (1.0 + (RAID_PAY if game.made and game.me.role == Game.SAFE else 0.0)) * (1.0 + float(game.feature("perks").value("night")) / 100.0)
func pay(n: int) -> float: return minutes(n) * 60.0 * game.rules.rate()


## Rob the target. The cash and the star are yours at once, whatever happens to the scene that follows. Empty if you are not ready.
func start() -> Dictionary:
	var n := target(); var s := star(n)
	if not ready() or s > STARS: return {}
	var cash := pay(n); game.rules._credit(cash); game.rules.tools += 1
	if n == game.week_n: stars.append(1); game.week_n += 1
	else: stars[n] = s
	aim = -1; var e := {n = n, star = s, cash = cash, bags = 0, at = game.now()}
	game.road.append(e); game.unseen = game.road.size() - 1
	for f in game.features: f.raided(e)
	game.boosts(); done.emit(e); return e


## A money bag, picked up while the raid goes on. Says what was in it.
func grab(e: Dictionary) -> float:
	if int(e.bags) >= BAGS: return 0.0
	e.bags += 1; var x: float = float(e.cash) * BAG; game.rules._credit(x); return x


# ---- the screen

const NEXT := -1
const ALL := -2
var view := NEXT            # what the panel shows: the next raid, all targets, or one you have robbed before
var round_ := -1            # which twelve of them


func mark(where: String) -> bool: return where == "raid" and ready()


func panel(where: String, box: Control, panels: Panels) -> void:
	if where != "raid" or not panels.visible: view = NEXT; round_ = -1        # it always opens on the next raid
	if where != "raid": return
	box.add_child(RaidPanel.new(self, panels))
	for f: Callable in panels.live: f.call()


## Turn the open panel to something else: NEXT, ALL, or a target.
func look(at: int, panels: Panels) -> void: view = at; panels.open("raid")


## Old targets whose next star is nearer than the next new target, and close.
func easy() -> Array: var next := share(game.week_n); return range(game.week_n).filter(func(n: int) -> bool: return star(n) <= STARS and n != aim and share(n) >= maxf(0.8, next))
