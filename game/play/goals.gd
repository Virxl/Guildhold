class_name Goals extends Feature
## Goals: small things to reach on the way to the next raid. Each track is one count with ever higher steps, and every step pays when you collect it.
## All numbers and words are in goals.json. Progress is read from the game itself, so an old save gets its credit; only what can fall again (by moving the hideout, or with another class) is kept here.
## What you have collected is kept as the count it was for, not as a number of steps, so the steps can change without spoiling a save. The lasting income follows from it.

const MOST := 1.0e15                 # no count is ever believed above this. Cash is
const BARS := {guns = 0, tools = 1, horses = 2}

var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/goals.json"))
var num: Dictionary = data.numbers
var ui: Dictionary = data.ui
var tracks: Array = data.tracks
var had := {}                        # track: the highest step you have collected
var top := {}                        # track: the most it has ever been, "rate", the best income there has been, and "from", all the gold there was at the last prestige
var serial := 0                      # goes up when something is collected
var _income := 0                     # percent, from all the collected steps
var _next_look := 0.0


func id() -> String: return "goals"
func reset() -> void:
	had.clear(); top.clear(); top.rate = 0.0; top.from = 0.0; _income = 0; _next_look = 0.0; serial += 1
	for t: Dictionary in tracks: had[t.id] = 0.0; top[t.id] = 0.0
func to_dict() -> Dictionary: return {had = had, top = top}
func from_dict(d: Dictionary) -> void:
	reset(); var a: Dictionary = d.top if d.get("top") is Dictionary else {}; var b: Dictionary = d.had if d.get("had") is Dictionary else {}
	for t: Dictionary in tracks: top[t.id] = clampf(Game._n(a, t.id, 0.0), 0.0, Rules.MAX_VALUE if t.has("cash") else MOST)
	top.rate = clampf(Game._n(a, "rate", 0.0), 0.0, game.rules.life); top.from = clampf(Game._n(a, "from", 0.0), 0.0, game.rules.life); look()
	for t: Dictionary in tracks: had[t.id] = clampf(Game._n(b, t.id, 0.0), 0.0, top[t.id])        # nobody has collected what they have not reached
	_count()


# ---- what happens

func passed(s: float, _here: bool) -> void:
	_next_look -= s
	if _next_look <= 0.0: _next_look = 1.0; look()
func bought(_k: int, n: int) -> void: top.upgrades += n; look()
func trained(_b: int, _n: int) -> void: look()
func raided(_e: Dictionary) -> void: look()
func rebuilt() -> void: top.from = game.rules.life; look()
func shifts(_n: int) -> void: look()


## Remember the most there has been of everything.
func look() -> void:
	for t: Dictionary in tracks: top[t.id] = maxf(top[t.id], _now(t.id))
	top.rate = maxf(top.rate, game.rules.rate())


## What a track counts, as it is at this moment.
func _now(track: String) -> float:
	var r := game.rules; var raid: Raid = game.feature("raid")
	match track:
		"open": return maxf(game.yard_high + 1, Rules.STATIONS - Array(r.lv).count(0))
		"level": return Array(r.lv).max()
		"upgrades": return game.levels() - 1
		"jobs": return game.shifts_worked
		"clicks": return game.clicks
		"crowbar", "luck": return (game.feature("clicks") as Clicks).level(track)
		"cash": return r.life
		"guns", "tools", "horses": return raid.have(BARS[track])
		"wins": return game.road.size()
		"bosses": return range(GuildState.bosses()).filter(raid.beaten).size()
		"bags": return game.road.reduce(func(sum: int, e: Dictionary) -> int: return sum + int(e.bags), 0)
		"moves": return r.renewals + r.rank
	return 0.0

# ---- the steps

## Not in the first two minutes: see GOALS_FROM in game.gd.
func open() -> bool: return game.grown(Game.GOALS_FROM) or (game.feature("guild") as Guild).has()
## Some tracks wait until they mean something.
func shown(t: Dictionary) -> bool:
	if t.has("old"): return false
	match t.id:
		"guns", "tools", "horses", "wins", "bosses": return game.training_open()
		"bags": return game.road.size() > 0
		"luck": return (game.feature("clicks") as Clicks).open("luck")
		"moves": return game.rules.begun_again() or game.can_prestige()
	return true


func track(id_: String) -> Dictionary:
	for t: Dictionary in tracks: if t.id == id_: return t
	return {}
func value(t: Dictionary) -> float: return maxf(top[t.id], _now(t.id))


## The count that step i asks for, from 0. INF when the track has ended.
func step(t: Dictionary, i: int) -> float:
	var n: int = t.steps.size()
	if i < n: return t.steps[i]
	if t.has("add"): return float(t.steps[-1]) + float(t.add) * (i - n + 1)
	if t.has("times"): var many: int = t.times.size(); var x := float(t.steps[-1]) * float(t.times[(i - n) % many]) * pow(t.times[-1], (i - n) / many); return x if x < Rules.MAX_VALUE / 1000.0 else INF        # 2, 5, 10, 20, 50 and so on
	return INF
var _steps := {}                     # what step() has worked out for each track, up to the first beyond the count
## How many steps a count has passed.
func passed_steps(t: Dictionary, v: float) -> int:
	var n: int = t.steps.size()
	for i in n: if v < float(t.steps[i]): return i
	if t.has("add"): return n + int(minf(1.0e9, floorf((minf(v, MOST) - float(t.steps[-1])) / float(t.add))))        # two of these go into a Vector2i, which holds no more
	var l: Array = _steps.get_or_add(t.id, [])
	while l.is_empty() or l[-1] <= v: l.append(step(t, l.size()))
	return l.bsearch(v, false)


## The steps of a track that are done and not collected: from the first to just before the second.
func waiting(t: Dictionary) -> Vector2i: return Vector2i(passed_steps(t, had[t.id]), passed_steps(t, value(t)))
func done(t: Dictionary) -> bool: var w := waiting(t); return w.y > w.x
## Nothing left to reach.
func over(t: Dictionary) -> bool: return step(t, passed_steps(t, had[t.id])) == INF


## The goal of a track to show: the highest finished one, or the next. {t, id, goal, now, done, says, share}
func goal(t: Dictionary) -> Dictionary:
	var w := waiting(t); var d := w.y > w.x; var g := step(t, w.y - 1 if d else w.y); var v := value(t)
	return {t = t, id = t.id, goal = g, now = minf(v, g), done = d, says = says(t, g), share = clampf(v / g, 0.0, 1.0)}


## Everything to show: what is done first, then what is nearest.
func list() -> Array:
	var out := []
	if not open(): return out
	_rate = maxf(game.rules.rate(), 1e-9)
	for t: Dictionary in tracks: if shown(t) and not over(t): var g := goal(t); g.eta = -1.0 if g.done else eta(g); out.append(g)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.eta < b.eta or (a.eta == b.eta and tracks.find(a.t) < tracks.find(b.t))); return out
func ready() -> Array: return tracks.filter(func(t: Dictionary) -> bool: return shown(t) and done(t) and not over(t)).map(goal) if open() else []


var _rate := 1.0                     # the income, once for a whole list
## About how many seconds of play it still takes. Only for the order, so a rough guess will do.
func eta(g: Dictionary) -> float:
	var r := game.rules; var raid: Raid = game.feature("raid"); var left: float = g.goal - g.now
	match g.id:
		"open":
			var sum := 0.0; var more := int(g.goal) - (Rules.STATIONS - Array(r.lv).count(0))
			for k in Rules.STATIONS: if r.lv[k] == 0 and more > 0: sum += r.price(k); more -= 1
			return _wait(sum)
		"level":
			var least := INF
			for k in Rules.STATIONS: if r.lv[k] > 0: least = minf(least, r.price_n(k, maxi(1, int(g.goal) - r.lv[k])))
			return _wait(least)
		"upgrades": return maxf(r.levels_wait(int(left)), left * float(num.upgrade_seconds))
		"jobs": return maxf(0.0, left - floorf(r.charges)) * Rules.JOB_HERE
		"clicks": return left * float(num.click_seconds)
		"crowbar", "luck": return _wait((game.feature("clicks") as Clicks).price(g.id, maxi(1, int(left))))
		"cash": return left / _rate
		"guns", "tools", "horses": return _wait(raid.cost(BARS[g.id], maxi(1, int(left))))
		"wins", "bosses": return _raid_eta() * left + maxf(0.0, left - 1.0) * WEEK
		"bags": return _raid_eta() * ceilf(left / Raid.BAGS) + maxf(0.0, ceilf(left / Raid.BAGS) - 1.0) * WEEK
		"moves": return float(num.move_seconds) * left if not game.can_prestige() else 30.0
	return INF
func _wait(cost: float) -> float: return maxf(0.0, cost - game.rules.bank) / _rate
const WEEK := 604800.0
func _raid_eta() -> float:
	var raid: Raid = game.feature("raid"); if raid.phase() != "fight": return raid.next_start() + float(num.raid_seconds) * (20.0 if raid.wins_none() else 960.0) * (1.0 - (raid.share() if raid.phase() == "prepare" else 0.0) * 0.9)        # after the first one, gathering the supplies takes days
	return float(num.raid_seconds) + maxf(0.0, ceilf(raid.state().raid.hp / maxf(1.0, raid.damage())) - raid.hits()) * float(GuildState.num.hit_every)


# ---- what they pay

## Whether step i pays something for good. A track with ever so many small steps stops doing that after a while.
func _lasts(t: Dictionary, i: int) -> bool: return (i + 1) % int(t.every) == 0 and i < int(t.get("lasts", 1 << 40))
func _lasting(t: Dictionary, steps: int) -> int: return mini(steps, int(t.get("lasts", 1 << 40))) / int(t.every)
func _minutes(t: Dictionary, i: int) -> float: return minf(t.minutes[2], float(t.minutes[0]) + float(t.minutes[1]) * i)
## What a minute counts for: your income, but right after moving the hideout a share of the best it has been.
func _minute() -> float: return maxf(game.rules.rate(), top.rate * float(num.after_move)) * 60.0


## The gold you have earned since the last prestige. A goal pays no more than a small share of it: a rebuilt town is small, and would otherwise be bought back with goals in half a minute.
func _since() -> float: return maxf(0.0, game.rules.life - float(top.from))
## What the steps from a to just before b pay together: {cash, income in percent, train}.
func pays(t: Dictionary, a: int, b: int) -> Dictionary:
	var out := {cash = 0.0, income = 0, train = [0, 0, 0], steps = maxi(0, b - a)}; var lasting := _lasting(t, b) - _lasting(t, a); var m := 0.0; var most := 0.0; var least := 0.0
	if t.gift.has("income"): out.income = int(t.gift.income) * lasting
	else: for i in 3: out.train[i] = int(t.gift.train[i]) * lasting
	for i in range(a, b):
		if _lasts(t, i): continue
		var x := _minutes(t, i); m += x; least += x * float(num.least); most += clampf(x / 3.0, 0.5, 2.0) * float(num.most_of_all)
		if m >= float(num.most_at_once): m = num.most_at_once; break        # an old save has many done at once
	if m > 0.0: out.cash = minf(Rules.MAX_VALUE, maxf(minf(m * _minute(), _since() * most), least))        # while the hideout is young a minute of income is a lot
	return out
## What the goal shown for a track pays when you collect it, or will pay.
func reward(t: Dictionary) -> Dictionary: var w := waiting(t); return pays(t, w.x, maxi(w.y, w.x + 1))
static func _sum(a: Dictionary, b: Dictionary) -> Dictionary: return {cash = a.cash + b.cash, income = a.income + b.income, train = range(3).map(func(i: int) -> int: return a.train[i] + b.train[i]), steps = a.steps + b.steps}


## Take what a finished goal pays. steps is 0 if there was nothing to take. shown_: what was on screen, as [the step to stop at, what it pays].
func collect(id_: String, shown_ := []) -> Dictionary:
	var t := track(id_); var none := {cash = 0.0, income = 0, train = [0, 0, 0], steps = 0}
	if t.is_empty() or not open() or not shown(t) or not done(t): return none
	look(); var w := waiting(t); var got := pays(t, w.x, w.y)
	if not shown_.is_empty(): w.y = mini(w.y, shown_[0]); got = shown_[1]
	had[id_] = step(t, w.y - 1); serial += 1; game.rules._credit(got.cash)
	var raid: Raid = game.feature("raid"); for b in Raid.BARS: raid.lv[b] = mini(Raid.MOST, raid.lv[b] + int(got.train[b]))
	_count(); game.boosts(); look(); return got
## Everything that is done now, at today's income. What one goal pays must not finish the next or raise what it pays: you get what was shown.
func collect_all() -> Dictionary:
	var sum := {cash = 0.0, income = 0, train = [0, 0, 0], steps = 0}
	var all := ready().map(func(g: Dictionary) -> Array: var w := waiting(g.t); return [g.id, [w.y, pays(g.t, w.x, w.y)]])
	for q: Array in all: sum = _sum(sum, collect(q[0], q[1]))
	return sum
func all_pay(of := ready()) -> Dictionary: return of.reduce(func(a: Dictionary, g: Dictionary) -> Dictionary: return _sum(a, reward(g.t)), {cash = 0.0, income = 0, train = [0, 0, 0], steps = 0})


func _count() -> void:
	_income = 0
	for t: Dictionary in tracks: if t.gift.has("income"): _income += int(t.gift.income) * _lasting(t, passed_steps(t, had[t.id]))
func income() -> int: return _income
func rate_factor(_k: int) -> float: return 1.0 + _income / 100.0


# ---- in words

## 1500 is "1,500". Gold is "1.5k gold", without zeros that say nothing.
static func count(x: float) -> String:
	if x >= 1.0e6: return short(x)
	var s := "%d" % int(x); return s if s.length() < 4 else s.left(-3) + "," + s.right(3)
static func short(x: float) -> String:
	var s := Game.fmt(x).split(" "); if s[0].contains(".") and not s[0].contains("e"): s[0] = s[0].rstrip("0").trim_suffix(".")
	return " ".join(s).replace(" K", "k").replace(" ", "")
static func cash(x: float) -> String: return short(x) + " gold"
func number(t: Dictionary, x: float) -> String: return cash(x) if t.has("cash") else count(x)
func says(t: Dictionary, g: float) -> String: return t.one if g == 1.0 and t.has("one") else t.says % number(t, g)
func progress(g: Dictionary) -> String: return "%d%%" % int(g.share * 100.0) if g.t.has("cash") else ui.count % [number(g.t, g.now), number(g.t, g.goal)]


## "12 K gold", "+1% income for good" or "12 K gold, +1% income"
func reward_text(p: Dictionary) -> String:
	var out: Array[String] = []; var bars: Array = (game.feature("raid") as Raid).words.bars; var tr: Array = p.train
	var same: bool = tr[0] == tr[1] and tr[1] == tr[2]; var one := int(p.cash > 0.0) + int(p.income > 0) + (int(tr[0] > 0) if same else tr.filter(func(x: int) -> bool: return x > 0).size()) == 1
	if p.cash > 0.0: out.append(cash(p.cash))
	if p.income > 0: out.append((ui.income if one else ui.income_short) % p.income)
	if same and tr[0] > 0: out.append("+%d %s, %s%s%s" % [tr[0], bars[0].name, bars[1].name, ui.and, bars[2].name])
	else: for b in 3: if tr[b] > 0: out.append("+%d %s" % [tr[b], bars[b].one if int(tr[b]) == 1 else bars[b].name])
	return ", ".join(out)


# ---- the screen: see ui/goals_panel.gd and ui/goals_tracker.gd

func mark(where: String) -> bool: return where == "goals" and not ready().is_empty()
func panel(where: String, box: Control, panels: Panels) -> void:
	if where != "goals": return
	var p := GoalsPanel.new(); box.add_child(p); p.setup(self, panels); panels.live.append(p.refresh)
