extends SceneTree
## godot --headless --path . --script res://dev/pace.gd -- [who] [days]     The whole game as somebody would play it: when each raid is ready, and how fast the cash grows.
## Add nogoals to leave the goals alone, or goals to list when each one was done. The last lines say how often one is done, and how much of the cash comes from them.
## Add click for somebody who clicks the strongbox 4 times a second in the first five minutes of every ten, or hold for somebody who holds the button all the time. Both spend cash on the crowbar and lucky clicks when that pays. Without either, hardly anything is clicked after the first three minutes, and only cheap crowbar levels are bought.
## The table says what the purchases were like: how much each added, how long there was nothing to buy, and what clicking earns against the income.
## who: first (the first four hours, played through), two (visits a day), five, ten (an evening at the PC as well).
const VISITS := {two = [10.0, 14.0], five = [3.0, 3.0, 3.0, 5.0, 10.0], ten = [1.0, 1.0, 1.0, 1.0, 2.0, 2.0, 3.0, 3.0, 2.0, 8.0]}
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
var a_ := OS.get_cmdline_user_args(); var t := 0.0; var raids := ""; var count := 0; var worst := 0.0; var last := 0.0; var hoard := 0.1
var craft_at := -100.0; var saving := false; var gear_ := ""; var raid_at := 0.0; var hits_ := 0; var given_ := 0; var fight_at := 0.0; var tasks_ := 0; var chests_ := 0
var cps := 0.0; var row := {}; var from := 0.0; var from_visit := 0.0; var clicked_cash := 0.0
var at := PackedFloat64Array(); var log_ := ""; var goal_cash := 0.0; var visits_ := []
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var who := a[0] if a.size() > 0 else "first"; var days := int(a[1]) if a.size() > 1 else 14; var r := int(a[2]) if a.size() > 2 else 0
	seed(5); var g := Game.new(data)
	if g.feature("hall") == null: var h := Stand.new(); h.game = g; h.pace = self; g.features.append(h)
	for x in a: if x.contains("="): g.feature("goals").num[x.get_slice("=", 0)] = float(x.get_slice("=", 1))        # try another number from goals.json: least=80
	g.path = "user://pace.json"; g.reset(); g.made = true; g.me.role = r
	if who == "first": play(g, 4 * 3600.0, 2.0, true); print("  new things in the first two hours, goals left out: ", news_); print("in one go:", raids, ranks); table(g); goals_say(g); print("  after four hours: ", say(g), ", longest wait for something to buy %d s" % worst); quit(); return
	play(g, 2400.0, 2.0, false); var h := t / 3600.0; var i := 0; var line := ""; var next := 1
	while h < days * 24.0:
		var gap: float = VISITS[who][i % VISITS[who].size()]; i += 1; pass_(g, gap * 3600.0); g.visit(); play(g, 720.0, 6.0 if days <= 21 else 12.0, false); h = t / 3600.0
		if h >= next * 24.0: note_row(g, "day %d" % next); line += "\n  day %d: %s" % [next, say(g)]; next = int(h / 24.0) + (1 if next < 7 else 7)
	print("guild tasks finished: %d, %.1f a day, chests opened %d times" % [tasks_, tasks_ / maxf(1.0, days), chests_])
	if g.feature("hall"): print("hall levels ", g.feature("guild").state().lv, gear_)
	print(who, " visits a day:", raids, ranks, line); table(g); goals_say(g); quit()
func pass_(g: Game, dt: float) -> void: t += dt; g.skip += dt; g.advance(g.now())
func say(g: Game) -> String: var raid: Raid = g.feature("raid"); return "all cash 10^%.1f, a second %s, businesses %d, rank %d, raid %d, wins %d, log %s, strengths %s" % [log(maxf(1.0, g.rules.life)) / log(10.0), Game.fmt(g.rules.rate()), g.rules.best + 1, g.rules.rank, g.week_n + 1, g.road.size(), "%d/%d" % [g.feature("collection").total_found(), g.feature("collection").total()] if g.feature("collection") else "-", range(3).map(func(b: int) -> int: return raid.have(b))]
## Somebody who collects every goal as soon as it is done.
func goals(g: Game) -> void:
	var f: Goals = g.feature("goals"); if "nogoals" in a_: return
	for x: Dictionary in f.ready():
		var got := f.collect(x.id); if got.steps == 0: continue
		for i in got.steps: at.append(t)
		goal_cash += got.cash / maxf(1e-9, g.rules.rate()); if "goals" in a_: log_ += "\n    %s  %s: %s" % [Game.span(t), x.says, f.reward_text(got)]
func goals_say(g: Game) -> void:
	var f: Goals = g.feature("goals"); if "nogoals" in a_: return
	var by := []; for x in int(t / 600.0): by.append(Array(at).filter(func(y: float) -> bool: return int(y / 600.0) == x).size())        # every ten minutes
	print("goals: %d done, +%d%% income for good, cash worth %.0f minutes of income, in %.0f minutes of time" % [at.size(), f.income(), goal_cash / 60.0, t / 60.0], log_); print("  a visit: " if a_[0] != "first" else "  every ten minutes: ", visits_ if a_[0] != "first" else by)
	if a_[0] == "first":
		for q: Array in [[0.0, 3600.0], [3600.0, 14400.0]]:
			var gap := 0.0; var w: float = q[0] + 60.0
			for x: float in Array(at) + [q[1]]: if x > q[0] and x <= q[1]: gap = maxf(gap, x - w); w = x
			print("  from %s to %s: %d goals, the longest wait for one %s" % [Game.span(q[0]), Game.span(q[1]), Array(at).filter(func(y: float) -> bool: return y > q[0] and y <= q[1]).size(), Game.span(gap)])
	print("  next: ", f.list().slice(0, 5).map(func(x: Dictionary) -> String: return "%s (%s, %s) %s" % [x.says, f.progress(x), Game.span(x.eta), f.reward_text(f.reward(x.t))]))
func play(g: Game, long: float, step: float, first: bool) -> void:
	var had_ := at.size(); _play(g, long, step, first); visits_.append(at.size() - had_)
func _play(g: Game, long: float, step: float, first: bool) -> void:
	var stop := t + long; var raid: Raid = g.feature("raid"); var r := g.rules; var ups: Clicks = g.feature("clicks"); from_visit = t; last = t
	while t < stop:
		if "trace" in a_ and t < 7200.0 and int(t) % 120 == 0: print("    %s  life %s, %s a second, bank %s, best %d levels %s, upgrades %d, crowbar %d, strengths %s, goals %d" % [Game.span(t), Game.fmt(r.life), Game.fmt(r.rate()), Game.fmt(r.bank), r.best, Array(r.lv).slice(0, r.best + 1), g.upgrades(), ups.level("crowbar"), range(3).map(func(b: int) -> int: return raid.have(b)), at.size()])
		if first: for m: float in [180.0, 300.0, 600.0, 900.0, 1200.0, 1800.0, 2700.0, 3600.0, 5400.0, 7200.0, 10800.0, 14398.0]: if t < m and t + step >= m: note_row(g, "to " + Game.span(m))
		pass_(g, step); g.touch(); goals(g); spent_ += step; back(g); fresh_(g)
		cps = float(ups.hold_rate()) if "hold" in a_ else (4.0 if fmod(t - from_visit, 600.0) < 300.0 else 0.0) if "click" in a_ else (3.0 if t < 180.0 else 0.0 if first else 0.33)
		for i in roundi(step * cps): clicked_cash += g.strike()
		if r.charges >= 1.0 and g.quests_open() and not "nojob" in a_: g.take_shifts()
		if g.feature("hall") and "nohall" not in a_: donate(g)
		if g.can_prestige(): moved(g)
		for i in 0 if saving else 60:
			var b := r.bank; var q := r.best_buy()
			if raid.open() and not "noraid" in a_:
				for bar in Raid.BARS:
					var many := raid.buy_count(bar)        # one press of the button buys as many as there is cash for
					while many > Raid.PACK and raid.cost(bar, many) > maxf(r.rate() * 120.0, r.bank * hoard): many -= Raid.PACK
					if raid.can_train(bar, many) and raid.cost(bar, many) <= maxf(r.rate() * 120.0, r.bank * hoard): raid.train(bar, many); add("train", many); add("trains", 1.0)
			if int(q.k) >= 0:
				if tool(g, int(q.k)): last = t; continue
				if r.can_afford(q.k, 1): var had := r.rate(); purchase(g, q.k, Panels.buy_count(r, q.k)); picks_.append(r.rate() / had - 1.0)
			if r.bank >= b:        # nothing better: some cheap levels, as anybody would
				for k in r.best + 1: if r.price(k) < r.bank * 0.25: purchase(g, k, mini(cheap(r, k), r.to_next_doubling(k))); break
			if r.bank >= b: break
			worst = maxf(worst, t - last); last = t
		most("wait", t - last)
		var soon := INF; var sees := r.rate() + cps * g.click_worth() * ups.average()        # how long until something can be bought, whatever it is
		for k in mini(Rules.STATIONS, r.best + 2): soon = minf(soon, r.price(k))
		for id_ in ups.list(): if ups.open(id_) and not ups.full(id_): soon = minf(soon, ups.price(id_))
		if raid.open(): for bar in Raid.BARS: soon = minf(soon, raid.cost(bar, Raid.PACK))
		soons.append(maxf(0.0, soon - r.bank) / sees)
		if "noraid" not in a_: raids_(g)
		if "nogear" not in a_ and g.feature("armory"): crafts(g)
		if "nolog" not in a_ and g.feature("collection"): for id_: String in g.feature("collection").waiting(): g.feature("collection").collect(id_)
var tiers_ := {}
## Crafts what can be crafted for a few minutes of income, and wears the best for raids.
func crafts(g: Game) -> void:
	var a: Armory = g.feature("armory"); if t - craft_at < (4.0 if saving else 60.0): return
	craft_at = t
	saving = false
	for x: Dictionary in Armory.all:
		if not a.crafted(x.id) or a.own.has(x.id) or not a.has_materials(x.id) or a.price(x.id) > maxf(g.rules.rate() * 600.0, g.rules.bank * 0.3): continue
		if not a.craft(x.id): saving = true; break
	a.wear_best()
	for i in range(1, 9):
		var all_ := Armory.all.filter(func(y: Dictionary) -> bool: return y.tier == i); var n := all_.filter(func(y: Dictionary) -> bool: return a.own.has(y.id)).size()
		if n > 0 and not tiers_.has([i, 0]): tiers_[[i, 0]] = 1; gear_ += "\n  tier %d: first item at %s" % [i, Game.span(t)]
		if n == all_.size() and not tiers_.has([i, 1]): tiers_[[i, 1]] = 1; gear_ += "\n  tier %d: all %d items at %s" % [i, n, Game.span(t)]
## Somebody who picks the suggested boss, brings supplies when they are cheap, and uses every attack there is.
func raids_(g: Game) -> void:
	var raid: Raid = g.feature("raid"); var gl: Guild = g.feature("guild"); if not raid.open(): return
	if not gl.has(): gl.create("Test", 0, 0); ranks += "\n  guild at %s" % Game.span(t)
	tasks_ += gl.waiting.size(); gl.collect(); if gl.has_method("chests") and int(gl.call("chests")) > 0: gl.act("chest"); chests_ += 1
	for i in 200:
		match raid.phase():
			"pick":
				if raid.next_start() > 0.0 or not raid.start(raid.target()): return
				raid_at = t; hits_ = 0; given_ = 0; fight_at = 0.0
			"prepare":
				var best := -1
				for b in 3: if raid.can_supply(b) and raid.supply_price(b) <= maxf(g.rules.rate() * 120.0, g.rules.bank * 0.1) and (best < 0 or raid.supply_price(b) < raid.supply_price(best)): best = b
				if best < 0 or not raid.supply(best): return
				given_ += 1
			"fight":
				if fight_at == 0.0: fight_at = t
				if raid.hits() < 1: return
				var n := raid.target(); var d := raid.damage(); var most: float = raid.state().raid.most; hits_ += 1; var out := raid.attack()
				if out.get("won", false):
					count += 1; raids += "%s %d %s at %s (%s, the fight %s, %d supplies paid, %d hits, %.1f hits' worth, guild %d)" % ["\n " if count % 3 == 1 else " ·", n + 1, "new" if g.road[-1].first else "again", Game.span(t), Game.span(t - raid_at), Game.span(t - fight_at), given_, hits_, most / d, gl.state().level()]
					for i_ in 6: raid.grab(g.road[-1])
## The crowbar or lucky clicks, when they pay for themselves sooner than the best business does, or cost next to nothing.
func tool(g: Game, k: int) -> bool:
	var ups: Clicks = g.feature("clicks"); var r := g.rules; var gain := maxf(1e-9, r._output_gain(k, 1)); var pays_ := r.price(k) / gain
	for id_ in ups.list():
		if ups.full(id_) or not ups.open(id_): continue
		var n := ups.count(id_); if not ups.can_buy(id_, n): continue
		while n > 1 and ups.price(id_, n) > r.bank * 0.5: n -= 1
		var was := g.click_worth(); var had := was * ups.average() * cps; var now_ := had
		if id_ == "crowbar": now_ = had / ups.factor() * ups.factor(n)
		else: now_ = had / ups.average() * ups.average(n)
		if ups.price(id_, n) / maxf(1e-9, now_ - had) < pays_ * 1.5 or ups.price(id_, n) < r.bank * 0.03 or (ups.level(id_) == 0 and id_ == "crowbar"):
			ups.buy(id_, n); add("tools", 1.0); if id_ == "crowbar": add("tool_gain", (now_ / had if had > 0.0 else g.click_worth() / was) - 1.0); add("tool_n", 1.0)
			return true
	return false
func purchase(g: Game, k: int, n: int) -> void:
	var r := g.rules; var a := r.rate(); var own := r.station_rate(k); var was := r.lv[k]; if not g.buy(k, n): return
	add("buys", 1.0); add("levels", n); var gain := r.rate() / a - 1.0
	if was == 0: add("opens", 1.0); add("open_gain", gain)
	elif r.lv[k] / Rules.DOUBLE_EVERY > was / Rules.DOUBLE_EVERY: add("jumps", 1.0); add("jump_gain", gain)
	else: add("plains", 1.0); add("plain_gain", gain); add("own_gain", r.station_rate(k) / own - 1.0)
## As many levels as a quarter of the cash pays for, as the button does.
func cheap(r: Rules, k: int) -> int:
	var n := 1
	while n < Rules.DOUBLE_EVERY and r.price_n(k, n + 1) < r.bank * 0.25: n += 1
	return n
func add(k: String, x: float) -> void: row[k] = float(row.get(k, 0.0)) + x
func most(k: String, x: float) -> void: row[k] = maxf(row.get(k, 0.0), x)
var rows := []; var soons: Array[float] = []; var picks_: Array[float] = []
func note_row(g: Game, name_: String) -> void:
	var c: Clicks = g.feature("clicks"); var x := row; picks_.sort(); var pick := picks_[picks_.size() / 2] * 100.0 if picks_.size() > 0 else 0.0; picks_.clear(); soons.sort(); var half := soons[soons.size() / 2] if soons.size() > 0 else 0.0; var top_ := soons[int(soons.size() * 0.95)] if soons.size() > 0 else 0.0; soons.clear(); var av := func(sum: String, n: String) -> String: return "-" if float(x.get(n, 0.0)) == 0.0 else "+%.0f%%" % (float(x[sum]) / float(x[n]) * 100.0)
	rows.append("| %s | %s | %d | %s | %.1fx | %.0f%% | %d, %d | %d | %s | %s | %s | %s | %.1f%% | %s | %d, %d s | %d s |" % [name_, Game.fmt(g.rules.rate()), g.rules.best + 1, Game.fmt(g.click_worth()), g.click_worth() * c.average() * c.hold_rate() / g.rules.rate(), 100.0 * clicked_cash / maxf(1.0, g.rules.life - from), c.level("crowbar"), c.level("luck"), int(x.get("buys", 0.0)), av.call("open_gain", "opens"), av.call("jump_gain", "jumps"), av.call("plain_gain", "plains"), av.call("own_gain", "plains"), pick, av.call("tool_gain", "tool_n"), int(half), int(top_), int(x.get("wait", 0.0))])
	row = {}; from = g.rules.life; clicked_cash = 0.0
func table(_g: Game) -> void:
	print("| time | income a second | businesses | a click | holding against income | of all cash clicked | crowbar, luck | purchases | opening adds | milestone adds | ordinary adds | to the business itself | a typical suggested purchase adds | a crowbar press adds to a click | something to buy within (half, 95% of the time) | longest pause between purchases |"); print("|" + "---|".repeat(16)); for x: String in rows: print(x)
func perks(g: Game) -> void:
	var p: Perks = g.feature("perks")
	while true:
		var can: Array = p.data.perks.filter(p.can_buy); if can.is_empty(): return
		can.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return p.price(a) < p.price(b)); p.learn(can[0].id)
## Prestige as soon as it can be done, and how long it took to be back.
var ranks := ""; var began := 0.0; var goal_ := 0.0; var left_ := 0.0; var took_ := 0.0; var spent_ := 0.0        # spent_: seconds played
func moved(g: Game) -> void:
	var was := g.rules.rate(); var gain := g.prestige_gain(); g.prestige(); if not "noperk" in a_: perks(g)
	ranks += "\n  %s: rank %d with %s gold in all, %s a second before, %s played" % [Game.span(t), gain.rank, Game.fmt(g.rules.life), Game.fmt(was), Game.span(spent_)]; goal_ = was; took_ = t - began; began = t; left_ = t
func back(g: Game) -> void:
	if goal_ > 0.0 and g.rules.rate() >= goal_: ranks += ", back after %s (%.0f%% of the %s before)" % [Game.span(t - left_), 100.0 * (t - left_) / maxf(1.0, took_), Game.span(took_)]; goal_ = 0.0

## Stands in for the guild hall as long as the game has none: a Treasury (10% more income a level) and a Workshop (5% cheaper), a level each soon after the first raid, on day 5 and on day 20.
class Stand extends Feature:
	var pace: Object
	func id() -> String: return "hall_stand"
	func levels() -> int: return 0 if game.week_n == 0 else 3 if pace.t > 20 * 86400.0 else 2 if pace.t > 5 * 86400.0 else 1
	func rate_factor(_k: int) -> float: return pow(1.1, levels())
	func price_factor(_k: int) -> float: return pow(0.95, levels())

## Every new thing in the first two hours: a business, a member, a raid, a bonus level. To see where nothing happens.
var news_ := []; var knew := {}
func fresh_(g: Game) -> void:
	if t > 7500.0: return
	for q: Array in [["business", g.rules.best + 1], ["raid", g.road.size()], ["rank", g.rules.rank], ["bonus level", Array(g.rules.lv).reduce(func(a: int, l: int) -> int: return a + l / Rules.DOUBLE_EVERY, 0)]]:
		if q[1] > knew.get(q[0], 0): knew[q[0]] = q[1]; news_.append("%s %d at %s" % [q[0], q[1], Game.span(t)])

## A donation to the guild hall whenever it costs under a tenth of the gold or two minutes of income. The hall chooses the building.
func donate(g: Game) -> void:
	var h: Variant = g.feature("hall")
	for i in 20:
		var k: int = h.best(); if k < 0 or not h.can_pay(k) or h.price(k) > maxf(g.rules.rate() * 120.0, g.rules.bank * 0.1) or not h.pay(k): return
