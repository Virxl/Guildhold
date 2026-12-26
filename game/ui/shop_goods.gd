class_name ShopGoods extends RefCounted
## What there is to buy, and what each card says. This is the only place that knows how a business, an upgrade for clicks, gear or a perk works.

static var mode := "next"        # how many a press buys. Remembered while the game runs

var game: Game
var r: Rules
var clicks: Clicks
var raid: Raid
var perks: Perks
var fest: Festival
var words: Dictionary
var pack := 1                    # training may come several at a time


func _init(g: Game) -> void: game = g; r = g.rules; clicks = g.feature("clicks"); raid = g.feature("raid"); perks = g.feature("perks"); fest = g.feature("festival"); words = Shop.words; pack = int((raid.get_script() as Script).get_script_constant_map().get("PACK", 1))


# ---- what is in the grid

## How many businesses are shown: only a few in the first minutes.
func businesses(cols: int, slim := false) -> int:
	if slim and (r.begun_again() or r.best >= 2): return mini(Rules.STATIONS, ceili((r.best + 3) / float(cols)) * cols)        # beside the town only the next few that are still closed
	if r.begun_again() or r.best >= 3 or raid.open(): return Rules.STATIONS
	return maxi(cols - 2, r.best + 2) if r.best < 2 else maxi(cols, r.best + 2)


## Beside the town the businesses come first.
func list(cols: int, slim := false) -> Array:
	var out := [["clicks", clicks.list()]]; var b: Array[String] = []; for k in mini(Rules.STATIONS, businesses(cols, slim)): b.append("s%d" % k)
	if game.training_open(): out.insert(0 if slim else 1, ["gear", RaidBits.ICONS])
	out.insert(0 if slim else out.size(), ["business", b])
	if r.begun_again(): out.append(["perks", perks.data.perks.map(func(p: Dictionary) -> String: return p.id)])
	return out


func name_(kind: String, id: String) -> String:
	match kind:
		"clicks": return clicks.name_(id)
		"gear": return raid.words.bars[RaidBits.ICONS.find(id)].name
		"business": return game.content.stations[int(id.substr(1))].name
	return perks.perk(id).name


# ---- how many a press buys

static func afford(bank: float, one: float, growth: float, most: int) -> int:
	if bank < one or most < 2 or not growth > 1.0: return 1
	return clampi(int(log(1.0 + bank / one * (growth - 1.0)) / log(growth) + 1e-9), 1, most)


## The largest number up to limit that can be paid for, or 1.
static func most(limit: int, can: Callable, guess: int) -> int:        # guess: what it was a moment ago
	if guess > 1 and guess <= limit and can.call(guess) and (guess == limit or not can.call(guess + 1)): return guess
	var low := 1; var high := 2; while high <= limit and can.call(high): low = high; high *= 2
	high = mini(high, limit + 1)
	while high - low > 1:
		var m := (low + high) / 2
		if can.call(m): low = m
		else: high = m
	return low


func count(kind: String, id: String, guess := 1) -> int:
	match kind:
		"business":
			var k := int(id.substr(1)); if r.lv[k] == 0: return 1
			match mode:
				"one": return 1
				"ten": return mini(10, Rules.MAX_LEVEL - r.lv[k])
			var one := r.price(k); if r.bank < one: return 1
			var n := afford(r.bank, one, r.price_n(k, 2) / one - 1.0, r.to_next_doubling(k) if mode == "next" else Rules.MAX_LEVEL - r.lv[k])
			while n > 1 and not r.can_afford(k, n): n -= 1
			return maxi(1, n)
		"clicks":
			if mode == "one": return 1
			var left := int(clicks._up(id).get("most", 1000)) - clicks.level(id)
			if mode == "next": return maxi(1, clicks.count(id))
			if mode == "ten": return clampi(10, 1, maxi(1, left))
			return most(mini(left, 5000), func(x: int) -> bool: return clicks.can_buy(id, x), guess)
		"gear":
			var b := RaidBits.ICONS.find(id); if mode == "one": return pack
			if mode == "ten": return 10 * pack
			if mode == "next": return raid.buy_count(b)
			return pack * most(maxi(1, mini(Raid.MOST - raid.lv[b], 3000) / pack), func(x: int) -> bool: return raid.can_train(b, x * pack), guess / pack)
	return 1


# ---- the bonuses at certain levels

## What the bonuses within the next n levels of business k multiply it by together. 1 if there is none.
func times(k: int, n: int) -> float:
	var l := r.lv[k]; if n < r.to_next_doubling(k): return 1.0
	if not r.has_method("jump_at"): return pow(2.0, (l + n) / Rules.DOUBLE_EVERY - l / Rules.DOUBLE_EVERY)
	var x := 1.0; for i in range(l + r.to_next_doubling(k), l + n + 1): x = Rules._mul(x, float(r.call("jump_at", i)))
	return x
func next_times(k: int) -> float: return float(r.call("next_jump_factor", k)) if r.has_method("next_jump_factor") else 2.0
## How far it is from the last bonus to the next.
func way(k: int) -> float: return clampf(1.0 - r.to_next_doubling(k) / float(Rules.DOUBLE_EVERY), 0.0, 1.0)


## What n more levels add to the income.
func adds(k: int, n: int) -> float:
	return r._output_gain(k, n) if r.lv[k] == 0 or n <= r.to_next_doubling(k) or r.has_method("strength") else r.station_rate_after(k, n) - r.station_rate(k)


static func num(x: float) -> String: return Kit.num(x) if x >= 1000.0 else String.num(x, 0 if x >= 100.0 else 1 if x >= 10.0 else 2).trim_suffix(".0")


# ---- the cards

func fill(c: ShopCard) -> void:
	if fest: c.mark_event(fest.badge(c.kind, c.id))
	match c.kind:
		"business": _business(c)
		"clicks": _click(c)
		"gear": _gear(c)
		"perks": _perk(c)


func _business(c: ShopCard) -> void:
	c.money = true
	var k := int(c.id.substr(1)); var l := r.lv[k]
	if k > r.best + 1:
		if c.stamp < 0 or c.state != ShopCard.LATER: c.put(ShopCard.LATER, "", "", "", 0.0, "", "", 0.0); c.price("", "", false, 0.0)
		c.key = []; return
	var n := count(c.kind, c.id, c.n); var one := r.price(k); var had := r.station_rate(k)
	if c.key.is_empty() or c.key[0] != n or c.key[1] != one or c.key[2] != had or c.key[3] != l:
		c.key = [n, one, had, l, r.price_n(k, n)]; c.n = n; var more := adds(k, n)
		if c.thumb: c.thumb.show_kind("s%d@%d" % [k, Station.look_at_level(k, l)])
		if l == 0: c.put(ShopCard.NEXT, "", words.second % ("+" + Kit.num(more)), "", 0.0, "", "", 0.0)
		else: c.put(ShopCard.OPEN, words.level % l, words.second, words.second_short, had, "+" + Kit.num(more), words.bonus % [num(next_times(k)), l + r.to_next_doubling(k)], way(k))
	var p: float = c.key[4]; c.price(words.open if l == 0 else words.more % n, Kit.cost(p) if p != c.get_meta("p", -1.0) else c.cost, r.bank >= p and p < Rules.MAX_VALUE, r.bank / p); c.set_meta("p", p)


func _click(c: ShopCard) -> void:
	c.money = c.id == "crowbar"
	var id := c.id; var l := clicks.level(id)
	if clicks.has_method("open") and not clicks.call("open", id): c.n = 1; c.put(ShopCard.LATER, "", "", "", 0.0, "", clicks.call("bonus_", id), 0.0); c.price("", "", false, 0.0); return
	if clicks.full(id): c.put(ShopCard.DONE, words.level % l, clicks.now_(id), "", 0.0, "", "", 1.0); c.price("", words.max, false, 0.0); return
	var n := count(c.kind, id, c.n); var p := clicks.price(id, n); var worth := game.click_worth(); var k := [n, p, worth, l]
	if k != c.key:
		c.key = k; c.n = n; var more := ""; var at := int(clicks.call("next_jump", id)) if clicks.has_method("next_jump") else 0; var bonus := ""; var share := 0.0; var now_ := clicks.now_(id); var x := 0.0
		if id == "crowbar":
			more = "+" + Kit.num(worth * (clicks.factor(n) / clicks.factor() - 1.0)); now_ = clicks._up(id).now; x = worth
			if at > 0: var e := int(clicks._up(id).get("every", 10)); bonus = words.bonus % [num(float(clicks._up(id).get("jump", 2.0))), at]; share = 1.0 - (at - l) / float(e)
		else:
			var d := (clicks.chance(n) - clicks.chance()) * 100.0
			if d > 0.001: more = "+%s%%" % num(d)
			elif clicks.has_method("pays"): more = "+%sx" % num(float(clicks.call("pays", n)) - float(clicks.call("pays")))
			if at > 0:
				var from := 0; for q: Array in clicks._up(id).get("pays", []): if int(q[0]) <= l: from = int(q[0])
				bonus = "%sx at %d" % [num(float(clicks.call("pays", at - l))), at]; share = (l - from) / float(at - from)
		c.put(ShopCard.OPEN, words.level % l, now_, "%s" if id == "crowbar" else now_, x, more, bonus, share)
	c.price(words.more % n, Kit.cost(p), clicks.can_buy(id, n), r.bank / p)


func _gear(c: ShopCard) -> void:
	var b := RaidBits.ICONS.find(c.id); var have := raid.have(b); var level: String = words.level % raid.lv[b]
	if not raid.open(): c.put(ShopCard.LATER, "", "", "", 0.0, "", words.gear_later, 0.0); c.price("", "", false, 0.0); return
	var n := count(c.kind, c.id, c.n); var p := raid.cost(b, n); c.n = n
	c.put(ShopCard.OPEN, level, words.strength % have, "", 0.0, "+%d" % (raid.have(b, n) - have), _more_damage(words.gear_bonus, b, n), 0.0); c.price(words.more % n, Kit.cost(p), raid.can_train(b, n), r.bank / p)


## What the training does in the raid that is on, or the next one. Nothing while there is no strength at all to compare with.
func _more_damage(say: String, b: int, n: int) -> String: var x := raid.gain(b, n) * 100.0; return "" if x <= 0.0 or x > 999.0 else say % ("%.1f" % x if x < 9.95 else "%.0f" % x)
func _perk(c: ShopCard) -> void:
	var p := perks.perk(c.id); var l := int(perks.levels[p.id]); var most: int = p.price.size(); var say: String = words.perks.get(p.id, "%s"); var a := say % Perks._num(p.value[l]); c.n = 1; var level: String = words.perk_level % [l, most] if l > 0 else ""
	if perks.full(p): c.put(ShopCard.DONE, level, a, "", 0.0, "", "", 1.0); c.price("", words.done, false, 0.0); return
	var b := say % Perks._num(p.value[l + 1]); var bare := l == 0 and float(p.value[0]) == 0.0
	if not perks.open(p):
		c.put(ShopCard.LATER, "", b, "", 0.0, "", "", 0.0); c.price("", words.perk_spend % (int(p.opens) - perks.spent(p.line)), false, 0.0); return
	c.put(ShopCard.OPEN, level, b if bare else a, "", 0.0, "" if bare else "→ " + Perks._num(p.value[l + 1]) + ("%" if say.contains("%%") else ""), "", 0.0)
	c.price(perks.data.words.learn if l == 0 else perks.data.words.more, words.exp % perks.price(p), perks.can_buy(p), perks.left() / float(perks.price(p)))


# ---- buying

## Buys what the card says. Tells what came of it: how large the purchase was, in words, and whether it was something special. Empty if it could not be paid for.
func buy(c: ShopCard, wants: Signal) -> Dictionary:
	fill(c); if not c.can or c.state not in [ShopCard.OPEN, ShopCard.NEXT]: return {}
	var pop: Dictionary = words.pop; var n := c.n
	match c.kind:
		"business":
			var k := int(c.id.substr(1)); var was := r.rate(); var l := r.lv[k]; var x := times(k, n) if l > 0 else 1.0; wants.emit("buy", [k, n])
			return {} if r.lv[k] == l else {x = r.rate() - was, say = pop.rate, big = pop.open % c.title if l == 0 else pop.times % num(x) if x > 1.0 else "", fresh = l == 0}
		"clicks":
			var l := clicks.level(c.id); var was := game.click_worth(); var at := int(clicks.call("next_jump", c.id)) if clicks.has_method("next_jump") else 0; wants.emit("click_up", [c.id, n]); if clicks.level(c.id) == l: return {}
			var big: String = "" if at == 0 or l + n < at else pop.times % num(float(clicks._up(c.id).get("jump", 2.0)) if c.id == "crowbar" else float(clicks.call("pays")))
			return {x = game.click_worth() - was, say = pop.click, big = big, fresh = false} if c.id == "crowbar" else {x = 0.0, say = c.gain, big = big, fresh = false}
		"gear":
			var b := RaidBits.ICONS.find(c.id); var had := raid.have(b); var l := raid.lv[b]; wants.emit("train", [b, n]); if raid.lv[b] == l: return {}
			return {x = 0.0, say = pop.gear % [raid.have(b) - had, c.title], big = "", fresh = false, calm = true}
	if not perks.learn(c.id): return {}
	wants.emit("sound", "coin"); return {x = 0.0, say = pop.perk % int(perks.levels[c.id]), big = "", fresh = int(perks.levels[c.id]) == 1, calm = true}


# ---- everything about it, under the mouse

func tip(c: ShopCard) -> Control:
	var w: Dictionary = words.tip; var v := Kit.col(3); v.custom_minimum_size.x = 268; var line := func(s: String, col := Pal.MUTED, kind := "sans") -> void: if s != "": var l := Kit.wrap(s, 14, col, kind); l.custom_minimum_size.x = 268; v.add_child(l)
	var head := Kit.row(12); var t := Kit.text(c.title, 16, Pal.CREAM, "bold"); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; head.add_child(t); v.add_child(head); var cost := -1.0; var n: String = w.one if c.n == 1 else w.many % c.n
	if c.event != "" and c.state in [ShopCard.OPEN, ShopCard.NEXT]: line.call(fest.tip(), Pal.EMBER)
	match c.kind:
		"business":
			var k := int(c.id.substr(1)); var l := r.lv[k]; line.call(game.content.stations[k].line)
			if k > r.best + 1: line.call(w.later % str(game.content.stations[k - 1].name).to_lower(), Pal.CREAM); return _edge(v)
			cost = r.price_n(k, c.n); v.add_child(Kit.gap(0, 3))
			if l == 0: line.call(w.open % [Kit.cost(cost) + " gold", Kit.cash(adds(k, 1))], Pal.CREAM)
			else:
				head.add_child(Kit.text(w.level % l, 14, Pal.MUTED)); var all := r.rate(); line.call(w.makes % Kit.cash(r.station_rate(k)), Pal.CREAM); if r.station_rate(k) >= all * 0.01: line.call(w.share % num(r.station_rate(k) / all * 100.0))
				line.call(w.buy % [n, Kit.cost(cost) + " gold", Kit.cash(adds(k, c.n))], Pal.GOOD); line.call(w.bonus % [l + r.to_next_doubling(k), num(next_times(k))], Pal.GOLD_L)
				var more: String = (game.feature("improve") as Improve).details(k); if more != "": v.add_child(Kit.gap(0, 2)); v.add_child(Kit.rule()); v.add_child(Kit.gap(0, 2)); line.call(more)
			if c.best: line.call(words.best_tip, Pal.GOLD_L)
		"clicks":
			line.call(clicks.line(c.id)); if c.state == ShopCard.LATER: line.call(clicks.call("bonus_", c.id), Pal.CREAM); return _edge(v)
			head.add_child(Kit.text(w.level % clicks.level(c.id), 14, Pal.MUTED)); v.add_child(Kit.gap(0, 3)); line.call(clicks.now_(c.id), Pal.CREAM); if c.state == ShopCard.DONE: return _edge(v)
			cost = clicks.price(c.id, c.n); line.call("%s: %s" % [w.buy_plain % [n, Kit.cost(cost) + " gold"], clicks.then_(c.id, c.n)], Pal.GOOD); if clicks.has_method("bonus_"): line.call(clicks.call("bonus_", c.id), Pal.GOLD_L)
		"gear":
			var b := RaidBits.ICONS.find(c.id); var u: Dictionary = raid.words.ui; line.call(raid.words.bars[b].use); if not raid.open(): line.call(words.gear_later, Pal.CREAM); return _edge(v)
			v.add_child(Kit.gap(0, 3)); line.call(_more_damage(w.gear_bonus.replace("{boss}", str(game.content.weeks[raid.target()].tower)), b, c.n), Pal.GOOD)
			line.call(u.from_training % raid.lv[b]); if raid.past(b) > 0: line.call(u.from_past % raid.past(b))
			if raid.worn(b) > 0: line.call(u.from_worn % raid.worn(b))
			if raid.yours(b) > 0: line.call(u.from_you % raid.yours(b))
			cost = raid.cost(b, c.n)
		"perks":
			var p := perks.perk(c.id); line.call(perks.says(p), Pal.CREAM); if not perks.full(p): line.call(w.perk % [perks.price(p), perks.left()])
	if cost > r.bank: line.call(when(r, cost), Pal.GOLD_L)
	return _edge(v)


## When you can pay for something, or how much is missing if that takes long.
static func when(r: Rules, cost: float) -> String:
	var w: Dictionary = Shop.words.tip; var short := cost - r.bank; return w.wait % Game.span(ceilf(short / r.rate())) if r.rate() > 0.0 and short < r.rate() * 86400.0 else w.short % (Kit.cost(short) + " gold")


## What to buy next: what the step you are on asks for, or else the business that earns its price back soonest. "" if there is nothing.
func next(wanted: String) -> String:
	if wanted == "crowbar" or wanted in RaidBits.ICONS or (wanted.length() > 1 and wanted.substr(1).is_valid_int()): return wanted
	var k := int(r.best_buy().k); return "s%d" % k if k >= 0 else ""


func _edge(v: Control) -> Control: return Kit.pad(v, 4, 4, 4, 6)
