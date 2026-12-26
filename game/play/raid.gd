class_name Raid extends Feature
## Raids, from your side. The guild picks a boss, gathers three supplies together, and then everybody attacks the same boss until it falls: see guild/guild_state.gd.
## This file is what you bring: your strength (Attack, Magic, Defense), your supplies and attacks, and your part of the gold.
## Strength comes from training you buy with gold, from your team, from what you wear, and a little from your class. Numbers and words are in raid.json and guild/guild.json.

signal done(entry: Dictionary)       # the boss has fallen

const BARS := 3                                  # 0 attack, 1 magic, 2 defense: the same order as the three classes
const PACK := 5                                  # training is bought this many points at a time, and every one of them passes a bonus: see gear_every in guild.json
const THIRD := 3                                 # the price goes up with every three points. Until 0.17 training was also bought in threes
const COST0 := 1500.0                            # the first three points
const COST_EARLY := 2.2                          # what the next three cost against the last, for the first few times
const EARLY := 4
const COST_GROWTH := 4.6                         # and from then on
const LATE := 15                                 # after so many times it rises more slowly, so that training is still worth buying after months
const COST_LATE := 2.8
const CLASS_BONUS := 0.10
const RAID_PAY := 0.20                           # what a Mage adds to the gold
const BAGS := 10                                 # money bags to click on while the boss falls
const BAG := 0.05                                # what each adds
const MOST := 100000

var words: Dictionary = Phone.read("res://play/raid.json")
var num: Dictionary = words.numbers
var lv: Array[int] = [0, 0, 0]                   # training, bought or won
var paid: Array[int] = [0, 0, 0]                 # how many points were bought. Only this raises the price
var heat: Array[float] = [0.0, 0.0, 0.0]         # how often the price of a supply has risen and not yet fallen again
var old_stars: Array = []                        # from saves before 0.6: how many stars each boss had


func id() -> String: return "raid"
func reset() -> void: lv = [0, 0, 0]; paid = [0, 0, 0]; heat = [0.0, 0.0, 0.0]; old_stars = []
func to_dict() -> Dictionary: return {lv = lv, paid = paid.map(func(x: int) -> int: return ceili(x / float(THIRD))), points = paid, heat = heat, stars = old_stars}        # paid is for games before 0.17, which count purchases of three
func from_dict(d: Dictionary) -> void:
	reset(); old_stars.resize(clampi(game.week_n, 0, 1000)); old_stars.fill(1)
	if d.get("lv") is Array: for i in mini(BARS, d.lv.size()): lv[i] = clampi(int(_num(d.lv[i])), 0, MOST)
	if d.get("heat") is Array: for i in mini(BARS, d.heat.size()): heat[i] = clampf(_num(d.heat[i]), 0.0, 200.0)
	for i in BARS:        # before the price was counted by purchases it was 40 x 1.55 to the power of the training: nobody pays more now
		if d.get("points") is Array: paid[i] = clampi(int(_num(d.points[i])), 0, MOST) if i < d.points.size() else 0
		elif d.get("paid") is Array: paid[i] = mini(MOST, clampi(int(_num(d.paid[i])), 0, MOST) * THIRD) if i < d.paid.size() else 0
		else:
			var n := 0
			while n < lv[i] and _price(n + 1) <= 40.0 * pow(1.55, minf(lv[i], 1000.0)) * 4.95: n += 1
			paid[i] = n * THIRD
	if d.get("stars") is Array: for i in mini(old_stars.size(), d.stars.size()): old_stars[i] = clampi(int(_num(d.stars[i])), 1, 3)
static func _num(v: Variant) -> float: return float(v) if (v is float or v is int) and is_finite(float(v)) else 0.0


# ---- the raid of the guild

func guild() -> Guild: return game.feature("guild")
func state() -> GuildState: return guild().state()
## Raids are talked about once the town has grown enough for a clan.
func open() -> bool: return guild().open()
## "none" before there is a guild, "pick", "prepare" or "fight".
func phase() -> String:
	var g := state(); return "none" if g == null else "pick" if g.raid.is_empty() else str(g.raid.stage)
## Seconds until the clan can start the raid of the next week. 0 if it can start one now.
func next_start() -> float: return maxf(0.0, state().next_raid(guild().now())) if phase() == "pick" else 0.0
## A raid can be picked and started.
func wins_none() -> bool: return game.road.is_empty()
func due() -> bool: return phase() == "pick" and next_start() <= 0.0
## You may be the one who starts it.
func may_start() -> bool: return guild().has() and state().may_start(guild().link.me, guild().now())
## The guild is on a server that cannot be reached now. Nothing in a raid works until it is back.
func lost() -> bool: var link := guild().link; return link is OnlineGuild and link.remote and not link.there
## Why the last thing you wanted to do here did not work, for some seconds.
var why := ""; var why_until := 0.0
func _did(out: Dictionary) -> Dictionary:
	why = "" if out.ok else str(GuildState.data.why.get(out.get("why", ""), "")); why_until = Time.get_ticks_msec() / 1000.0 + 6.0; return out
## What the Raid page has to say about that, or "".
func trouble() -> String: return GuildState.data.raid.lost if lost() else why if Time.get_ticks_msec() / 1000.0 < why_until else ""
func beaten(n: int) -> bool: return game.road.any(func(e: Dictionary) -> bool: return int(e.n) % GuildState.bosses() == n)
## The boss of the raid, or the one to do next: the first you have not beaten, and if there is none the strongest.
func target() -> int:
	var g := state(); if g and not g.raid.is_empty(): return g.raid.n
	var best := 0
	for n in GuildState.bosses():
		if n > 0 and (g == null or not g.unlocked(n)): break
		best = n; if not beaten(n): break
	return best
## How far along the stage is, from 0 to 1.
func share() -> float:
	match phase():
		"prepare": var g := state(); return range(BARS).reduce(func(a: float, b: int) -> float: return a + g.part(b) / float(g.raid.need), 0.0) / BARS
		"fight": return 1.0 - state().raid.hp / state().raid.most
	return 0.0
func start(n: int) -> bool: return _did(guild().act("start", {n = n})).ok
func stop() -> bool: return _did(guild().act("stop")).ok


# ---- supplies

## The first raid of all costs a quarter, so that it is over while everything is still new.
func supply_price(b: int) -> float: return maxf(1.0, Rules._mul(float(num.supply_minutes) * (float(num.supply_first) if wins_none() else 1.0) * pow(float(num.supply_rise), heat[b]) * 60.0, guild().income()))
func supply_count(b: int) -> int: return int(GuildState.num.supply_own) if role() == b else 1
## Your class for the raid that is on: the one you had when you first helped.
func role() -> int: return state().role_of(guild().link.me) if phase() in ["prepare", "fight"] and state().raid.roles.has(guild().link.me) else int(game.me.role)
func supply_full(b: int) -> bool: return phase() != "prepare" or state().part(b) >= int(state().raid.need)
func can_supply(b: int) -> bool: return not lost() and not supply_full(b) and game.rules.bank >= supply_price(b) and supply_price(b) < Rules.MAX_VALUE
func supply(b: int) -> bool:
	if b < 0 or b >= BARS or not can_supply(b): return false
	var p := supply_price(b); if not _did(guild().act("supply", {b = b})).ok: return false
	game.rules.bank -= p; guild().link.paid(p); heat[b] = minf(200.0, heat[b] + 1.0); return true


# ---- attacks

func hits() -> int: return int(state().hits(guild().link.me, guild().now()) + 1e-6) if guild().has() else 0
func hits_most() -> int: return state().hits_most(guild().link.me) if guild().has() else int(GuildState.num.hits)
## Seconds until the next attack is back.
func next_hit() -> float: return state().next_hit(guild().link.me, guild().now()) if guild().has() else 0.0
func ready() -> bool: return phase() == "fight" and hits() > 0 and not lost()
func strengths() -> Array: return [have(0), have(1), have(2)]
## What one attack does to boss n, critical hits aside.
func damage(n := -1) -> float: return GuildState.damage_of(strengths(), target() if n < 0 else n) * (state().bonus(int(GuildState.num.yard)) * (1.0 + (state().raid_bonus() if n < 0 or not state().raid.is_empty() and n == int(state().raid.n) else 0.0)) if state() else 1.0)
## What the next attack does now, with what tasks and a Knight add.
func damage_now() -> float: return maxf(1.0, damage() * state().open_bonus())
## What more points in one strength add to an attack on the boss of this raid, or the next one: 0.05 is 5%.
func gain(bar: int, many: int) -> float:
	var x := strengths(); var was := GuildState.damage_of(x, target()); x[bar] = have(bar, many); return GuildState.damage_of(x, target()) / was - 1.0 if was > 0.0 else 0.0
## One attack. {ok, damage, critical, won, entry}: entry is the line in game.road when it was the last one.
## how is "" for a plain one, "skill" for the special attack of your class, "spot" for one on the weak spot.
func attack(how := "") -> Dictionary:
	var had := game.road.size(); var on := target(); var a := {gear = strengths()}; if how != "" and skills(): a.how = how
	var out := _did(guild().act("hit", a)); last = out
	if out.ok: (game.feature("stats") as Stats).hit(on, out)
	if out.ok and out.won and game.road.size() > had: out.entry = game.road[-1]
	return out


var last := {}                                   # what the last attack did, for the picture of it
## The clan server knows special attacks and weak spots. One from before 0.18 does not, and everything is as it was.
func skills() -> bool: return guild().has() and guild().link.can("skill")
func charge() -> int: return state().charge(guild().link.me) if skills() else 0
func skill_ready() -> bool: return skills() and ready() and state().charged(guild().link.me)
func skill_damage() -> float: return state().skill_damage(strengths(), role()) * state().open_bonus()


# ---- what it pays

## Minutes of the guild's reward in gold, with what your class and perks add.
func gold(minutes: float, as_ := -1) -> float: return Rules._mul(minutes * 60.0 * (1.0 + (RAID_PAY if game.made and (role() if as_ < 0 else as_) == Game.SAFE else 0.0)) * (1.0 + float(game.feature("perks").value("night")) / 100.0), _earning())
## What the reward goes by. The first boss is there to learn on: beaten late it would pay the whole first rank at once.
func _earning() -> float: return minf(guild().best_income(), float(num.first_pays) if wins_none() and game.rules.rank == 0 and "grown" not in game.met else INF)
func pay(n: int) -> float: return gold(float(GuildState.boss(n).minutes))


## The boss has fallen and you had a part in it.
func won_(m: Dictionary) -> void:
	var n := int(m.n); var first := not beaten(n); var all := 0.0; for k: String in m.damage: all += m.damage[k]
	var was: Dictionary = m.roles if m.get("roles") is Dictionary else {}; var cash := gold(float(m.minutes), int(was[guild().link.me]) - 1 if was.has(guild().link.me) else int(game.me.role)); game.rules._credit(cash); if first: game.rules.tools += 1
	var me: String = guild().link.me; var e := {n = n, star = 1, cash = cash, bags = 0, at = float(m.at), first = first, part = float(m.damage.get(me, 0.0)) / maxf(1e-9, all), drops = [], roll = int(m.get("roll", 0))}
	game.road.append(e); game.week_n = maxi(game.week_n, n + 1); game.unseen = game.road.size() - 1
	for f in game.features: f.raided(e)
	game.boosts(); done.emit(e)


## A money bag, picked up while the boss falls. Says what was in it.
func grab(e: Dictionary) -> float:
	if int(e.bags) >= BAGS: return 0.0
	e.bags += 1; var x: float = float(e.cash) * BAG; game.rules._credit(x); return x


# ---- how strong you are

## Points that a save from before 0.7 brought along.
func past(bar: int) -> int: return (game.feature("crew") as Crew).points[bar]
## What you wear adds, and anything else that adds points.
func worn(bar: int) -> int: return game.features.reduce(func(a: int, f: Feature) -> int: return a + f.raid_points(bar), 0)
## What your class and your perks add, as a share.
func extra(bar: int) -> float: return (CLASS_BONUS if game.made and game.me.role == bar else 0.0) + float(game.feature("perks").value("full")) / 100.0
func _all(bar: int, more := 0) -> int: return lv[bar] + more + past(bar) + worn(bar)
func yours(bar: int) -> int: return floori(_all(bar) * extra(bar) + 1e-6)
func have(bar: int, more := 0) -> int: return _all(bar, more) + floori(_all(bar, more) * extra(bar) + 1e-6)
## Points until this strength does more for every point it has: see gear_every in guild.json.
func to_bonus(bar: int) -> int: var e := int(GuildState.num.gear_every); return e - have(bar) % e


# ---- training

## The price of three points after so many times three.
static func _price(times: int) -> float: return Rules._mul(Rules._mul(COST0, pow(COST_EARLY, mini(times, EARLY))), Rules._mul(Rules._power(COST_GROWTH, mini(times, LATE) - EARLY), Rules._power(COST_LATE, times - LATE)))
## What the next PACK points cost after so many: each a third of what its three would.
static func _pack(from: int) -> float: return range(from, from + PACK).reduce(func(a: float, j: int) -> float: return Rules._add(a, _price(j / THIRD) / THIRD), 0.0)
## What so many points cost together. They come in packs, so 1 costs as much as PACK.
func cost(bar: int, many := PACK) -> float:
	var n := ceili(many / float(PACK)); if n < 1: return 0.0
	if _from[bar] != paid[bar]: _from[bar] = paid[bar]; _sums[bar] = [_pack(paid[bar])]
	var sums: Array = _sums[bar]; while sums.size() < n and sums[-1] < Rules.MAX_VALUE: sums.append(Rules._add(sums[-1], _pack(paid[bar] + sums.size() * PACK)))
	return Rules._mul(sums[mini(n, sums.size()) - 1], game.training)
var _from := [-1, -1, -1]; var _sums := [[], [], []]        # what 1, 2, 3... purchases cost from here: the buttons ask many times a second


## How many the button buys: as many as you can pay for, up to the next bonus.
func buy_count(bar: int) -> int:
	var all := _all(bar); var more := extra(bar); var goal := have(bar) + to_bonus(bar); var n := 1        # have(bar, n * PACK), without asking every part of the game again each time
	while all + n * PACK + floori((all + n * PACK) * more + 1e-6) < goal and game.rules.bank >= cost(bar, (n + 1) * PACK): n += 1
	return n * PACK


func can_train(bar: int, many := PACK) -> bool: return open() and game.rules.bank >= cost(bar, many) and cost(bar, many) < Rules.MAX_VALUE and lv[bar] + many <= MOST
func train(bar: int, many := PACK) -> bool:
	if bar < 0 or bar >= BARS or many < 1 or not can_train(bar, many): return false
	var packs := ceili(many / float(PACK)); game.rules.bank -= cost(bar, many); lv[bar] += packs * PACK; paid[bar] += packs * PACK
	for f in game.features: f.trained(bar, packs * PACK)
	return true


func passed(seconds: float, _here: bool) -> void: for b in BARS: heat[b] = maxf(0.0, heat[b] - seconds / float(num.supply_falls))


# ---- the screen: ui/raid_panel.gd

func mark(where: String) -> bool: return where == "raid" and (ready() or (due() and may_start()) or (phase() == "prepare" and range(BARS).any(can_supply)))
func panel(where: String, box: Control, panels: Panels) -> void:
	if where != "raid": return
	box.add_child(RaidPanel.new(self, panels)); for f: Callable in panels.live: f.call()
