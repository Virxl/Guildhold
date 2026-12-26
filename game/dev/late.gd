extends SceneTree
## The game over three months, played with the real rules: godot --headless --path . --script res://dev/late.gd -- [active|normal|light] [1|5] [days] [news] [purchases] [noimprove]
## active: 2 hours a day in two visits, normal: 3 visits of 10 minutes, light: 1 visit of 10 minutes. 5 plays in a clan in which four others do the same.
## dev/late.sh runs all six at once. The table has a row for each point in time; below it are the stretches without anything new and what every kind of upgrade was worth.
const VISITS := {active = [[9.0, 60.0], [19.0, 60.0]], normal = [[8.0, 10.0], [13.0, 10.0], [20.0, 10.0]], light = [[19.0, 10.0]]}
const ROWS: Array[float] = [1.0, 24.0, 72.0, 168.0, 336.0, 720.0, 1440.0, 2160.0]        # hours
const BIG: Array[String] = ["business", "rank", "boss", "item", "pet", "page", "mastery"]        # what counts as something new. Levels of the hall and the clan, entries in the log and goals are counted apart
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
var a_ := OS.get_cmdline_user_args(); var g: Game; var raid: Raid; var gl: Guild; var h: Hall; var arm: Armory; var log_: Collection; var ups: Clicks; var imp: Improve
var dice := 5
var t := 0.0; var t0 := 0.0; var clicked := 0.0; var news := []; var had := {}; var gains := {}; var rows := []; var next := 0; var craft_at := -100.0; var raid_at := 0.0; var raids := []; var busy := 0.0; var most_bank := 0.0; var saving := false

## Four others who play exactly as you do.
class Five extends LocalGuild:
	const OTHERS: Array[String] = ["b", "c", "d", "e"]
	func send(op: String, a: Dictionary, now: float) -> Dictionary:
		var out := super.send(op, a, now); if not out.ok or guild == null or op not in ["donate", "supply", "hit", "progress", "profile", "chest", "take"]: return out
		for x in OTHERS: if guild.members.has(x): guild.act(x, op, a.duplicate(), now)
		return out
	func gather(p: Dictionary, now: float) -> void: for x in OTHERS: guild.act(x, "join", p, now)

func _init() -> void:
	var who := a_[0] if a_.size() > 0 else "normal"; var five := a_.size() > 1 and a_[1] == "5"; var days := float(a_[2]) if a_.size() > 2 else 90.0
	for x in a_: if x.begins_with("seed="): dice = int(x.trim_prefix("seed="))        # another run of luck, to see how much of a difference is chance
	seed(dice); g = Game.new(data); g.path = "user://late_%s_%d%s.json" % [who, 5 if five else 1, "".join(a_).md5_text().left(6)]; g.reset(); g.made = true; g.me.role = 1 if "mage" in a_ else 2 if "knight" in a_ else 0; raid = g.feature("raid"); gl = g.feature("guild"); h = g.feature("hall"); arm = g.feature("armory"); log_ = g.feature("collection"); ups = g.feature("clicks"); imp = g.feature("improve"); arm.rng.seed = dice; log_.rng.seed = dice; (g.feature("pets") as Pets).rng.seed = dice; arm.gathered.connect(func(x: Dictionary) -> void: for m: String in x: mats_ += int(x[m])); log_.rng.seed = dice; (g.feature("pets") as Pets).rng.seed = dice
	if "noevents" in a_: g.features.erase(g.feature("festival"))        # to compare
	if five: var l := Five.new(); l.me = gl.link.me; gl.link = l
	t0 = g.now(); var day := 0; var began := Time.get_ticks_msec()
	var utc := fposmod(t0, 86400.0); var monday := GuildState.week_start(GuildState.week_of(t0)); var start := VISITS[who][0][0] * 3600.0 as float; g.skip += fposmod(start - utc, 86400.0); g.last_seen = g.now(); g.last_touch = g.last_seen; g.started = g.now(); t0 = g.now() - start; t = start; if monday < 0.0: return        # the first visit is at its own time of the day
	while day < days:
		for i in VISITS[who].size():
			var v: Array = VISITS[who][i]; to(day * 86400.0 + float(v[0]) * 3600.0); g.visit(); play(float(v[1]) * 60.0 if day > 0 or i > 0 else maxf(1800.0, float(v[1]) * 60.0), day)
		day += 1
	to(days * 86400.0 + start + 60.0); done(who, five, began); quit()
func to(x: float) -> void:
	while next < ROWS.size() and t < start_() + ROWS[next] * 3600.0 and x >= start_() + ROWS[next] * 3600.0: pass_(start_() + ROWS[next] * 3600.0 - t); note(); next += 1
	if x > t: pass_(x - t)
func start_() -> float: return float(VISITS[a_[0] if a_.size() > 0 else "normal"][0][0]) * 3600.0
func pass_(dt: float) -> void: t += dt; g.skip += dt; g.advance(g.now())
func play(long: float, day: int) -> void:
	var from := t; var stop := t + long; var step := 5.0 if day == 0 else 20.0 if day < 8 else 60.0 if day < 31 else 100.0; if long > 1800.0 and day > 0: step = minf(290.0, step * 3.0)
	busy += long
	while t < stop - 0.1:
		var x := t + step; to(x); g.touch(); if g.rules.charges >= 1.0 and g.quests_open(): g.take_shifts()
		var cps := 3.0 if t - from < 180.0 else 0.5
		var c := roundi(step * cps); var few := mini(c, 15); for i in few: clicked += g.strike()
		if c > few: var more := g.click_worth() * ups.average() * (c - few); clicked += more; g.rules._credit(more); g.clicks += c - few
		_clock("time"); (g.feature("pets") as Pets).look(); goals(); _clock("goals"); buy(); _clock("buy"); clan(); _clock("clan"); craft(); extra(); trips(stop); for id_: String in log_.waiting(): log_.collect(id_); tell("page", id_)
		if g.can_prestige(): var was := g.rules.rate(); g.prestige(); perks(); tell("rank", "%d (%s a second before)" % [g.rules.rank, Game.fmt(was)])
		_clock("rest"); look(); _clock("look")
var cash_ := {}                      # day: how many times the goal for gold in all was collected
var spent := {}; var _at := 0
func _clock(k: String) -> void: var x := Time.get_ticks_usec(); spent[k] = int(spent.get(k, 0)) + x - _at; _at = x
var sent := {}; var bring := {n = 0, gold = 0.0, finds = 0}; var mats_ := 0
## Whatever has come back is collected, and goes to the place whose material is needed most. For as long as fits until the next visit.
func trips(stop: float) -> void:
	var f: Trips = g.feature("trips"); if f == null or "notrips" in a_ or not f.open(): return
	for i in 3: var x := f.collect(i); if not x.is_empty(): bring.n += x.n; bring.gold += x.gold + (x.rare.get("gold", 0.0) if x.has("rare") else 0.0); bring.finds += int(x.has("rare")); add("trips: hours of income", x.gold / maxf(1e-9, g.rules.rate()) / 3600.0)
	var need := {}; for x: Dictionary in Armory.all: if arm.crafted(x.id) and not arm.own.has(x.id): for m: String in x.needs: need[m] = maxf(need.get(m, 0.0), float(x.needs[m]) / maxf(1.0, arm.count(m)))
	var l: Array = Trips.places.filter(f.place_open); l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return need.get(x.mat, 0.0) > need.get(y.mat, 0.0)); var day := fposmod(t, 86400.0); var gap := INF
	for v: Array in VISITS[a_[0] if a_.size() > 0 else "normal"]: gap = minf(gap, fposmod(float(v[0]) * 3600.0 - day, 86400.0))
	var room := stop - t if stop - t >= 1800.0 else gap; var k := 0; while k < 3 and float(Trips.times[k + 1].seconds) <= room: k += 1
	for i in 3: var s := f.free_slot(); if s >= 0 and f.send(s, l[i % l.size()].id, k, f.team(l[i % l.size()])): sent[k] = int(sent.get(k, 0)) + 1
## Anything there is later on beside the rest.
func extra() -> void:
	var f: Festival = g.feature("festival"); if f == null: return
	for i in 3: if f.ready(i): f.collect(i); add("event goals", 1)
	for x: String in f.kept: if not had.has("keep" + x): had["keep" + x] = true; print("keepsake %s on day %.1f" % [x, (t - start_()) / 86400.0])
func goals() -> void: var f: Goals = g.feature("goals"); for x: Dictionary in f.ready(): var got := f.collect(x.id); add("goals", got.steps); if x.id == "cash": var d_ := int((t - start_()) / 86400.0); cash_[d_] = int(cash_.get(d_, 0)) + 1
func add(k: String, x: float, n := 1) -> void: var q: Array = gains.get(k, [0, 0.0, INF, 0]); q[0] += n; q[1] += x; q[2] = minf(q[2], x); q[3] += int(x < 0.05 and n > 0); gains[k] = q
func buy() -> void:
	var r := g.rules
	for i in 80:
		var had_ := r.bank; var q := r.best_buy()
		if raid.open():
			for bar in 3: if raid.can_train(bar) and raid.cost(bar) <= maxf(r.rate() * 120.0, r.bank * 0.1): var d := raid.damage(); raid.train(bar); add("raid training: damage", raid.damage() / maxf(1.0, d) - 1.0)
		for id_ in ups.list(): if ups.open(id_) and not ups.full(id_) and ups.can_buy(id_, 1) and ups.price(id_) < maxf(20.0, r.bank * 0.03): var w := g.click_worth() * ups.average(); ups.buy(id_, 1); add("clicks: a click", g.click_worth() * ups.average() / w - 1.0)
		if int(q.k) >= 0 and r.can_afford(q.k, 1): var new_ := r.lv[q.k] == 0; var a := r.rate(); var n := Panels.buy_count(r, q.k); if g.buy(q.k, n): add("new business: income" if new_ else "business level (a press): income", r.rate() / a - 1.0)
		if r.bank >= had_: break
	most_bank = maxf(most_bank, r.bank / maxf(1e-9, r.rate()) / 3600.0)
func clan() -> void:
	if not raid.open(): return
	if not gl.has(): gl.create("Test", 0, 0); if gl.link is Five: (gl.link as Five).gather(gl.profile(), gl.now()); tell("clan", "founded")
	if not gl.waiting.is_empty(): add("guild tasks", gl.waiting.size()); gl.collect()
	if gl.chests() > 0: gl.act("chest")
	for i in 30: var k := h.best(); if k < 0 or not h.can_pay(k) or h.price(k) > maxf(g.rules.rate() * 120.0, g.rules.bank * 0.1) or not h.pay(k): break
	for i in 400:
		match raid.phase():
			"pick":
				if raid.next_start() > 0.0 or not raid.start(raid.target()): return
				raid_at = t
			"prepare":
				var best := -1; for b in 3: if raid.can_supply(b) and raid.supply_price(b) <= maxf(g.rules.rate() * 120.0, g.rules.bank * 0.1) and (best < 0 or raid.supply_price(b) < raid.supply_price(best)): best = b
				if best < 0 or not raid.supply(best): return
			"fight": if raid.hits() < 1 or not raid.attack("" if "plain" in a_ else "skill" if raid.skill_ready() else "spot" if raid.last.get("spot", false) and randf() < 0.7 else "").ok: return
func craft() -> void:
	if t - craft_at < 60.0: return
	craft_at = t; for x: Dictionary in Armory.all: if arm.crafted(x.id) and not arm.own.has(x.id) and arm.has_materials(x.id) and arm.price(x.id) <= maxf(g.rules.rate() * 600.0, g.rules.bank * 0.4): arm.craft(x.id)
	arm.wear_best(); if "noimprove" in a_: return
	for i in 60:        # the lowest first. What a boss brings is for new items as long as one of them asks for it
		var pick := ""; for s: String in Armory.places: var x := arm.worn_id(s); if x != "" and arm.can_improve(x) and arm.step_price(x) <= maxf(g.rules.rate() * 600.0, g.rules.bank * 0.4) and (arm.lacks(int(Armory.by_id[x].from)) == 0 or not arm.step_needs(x).has("boss%d" % Armory.by_id[x].from)) and (pick == "" or arm.level(x) < arm.level(pick)): pick = x
		if pick == "": break
		var was := raid.damage(); arm.improve(pick); add("improving equipment: damage", raid.damage() / maxf(1.0, was) - 1.0)
	arm.melt()
func perks() -> void:
	var p: Perks = g.feature("perks")
	while true:
		var can: Array = p.data.perks.filter(p.can_buy); if can.is_empty(): return
		can.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return p.price(a) < p.price(b)); p.learn(can[0].id)


# ---- what was reached, and when

func tell(kind: String, what: String) -> void: if not had.has(kind + what): had[kind + what] = true; news.append([t, kind, what])
func look() -> void:
	for k in g.rules.best + 1: tell("business", str(data.stations[k].name)) if k > 0 else null
	for x: String in arm.own: tell("item", x)
	for x: String in (g.feature("pets") as Pets).have: tell("pet", x)
	for i in range(raids.size(), g.road.size()): raids.append([t, int(g.road[i].n), (t - raid_at) / 86400.0]); if g.road[i].first: tell("boss", str(data.weeks[int(g.road[i].n) % 12].tower))
	if gl.has():
		for k in gl.state().lv.size(): if gl.state().lv[k] > 0: tell("hall", "%d@%d" % [k, gl.state().lv[k]])
		tell("clan", "level %d" % gl.state().level())
	for x: String in log_.have: tell("log", x)
	for k in Rules.STATIONS: if imp.star(k) > 0: tell("mastery", "%s %d" % [data.stations[k].name, imp.star(k)])
func count(kind: String) -> int: return news.filter(func(x: Array) -> bool: return x[1] == kind).size()
func note() -> void:
	look(); var p: Pets = g.feature("pets"); var s: GuildState = gl.state() if gl.has() else null; var tiers := range(1, Armory.data.tiers.size() + 1).filter(func(n: int) -> bool: return Armory.all.any(func(x: Dictionary) -> bool: return x.tier == n and arm.own.has(x.id)))
	var names := {1.0: "1 hour", 24.0: "1 day", 72.0: "3 days", 168.0: "1 week", 336.0: "2 weeks", 720.0: "1 month", 1440.0: "2 months", 2160.0: "3 months"}
	rows.append("| %s | %s | %d, top %d, sum %d | %d | %d, %d bosses | %s | %d, tier %d | %d/%d | %d, best level %d | %s | %s | %d |" % [names[ROWS[next]], Game.fmt(g.rules.rate()), g.rules.best + 1, Array(g.rules.lv).max(), g.levels(), g.rules.rank, g.road.size(), count("boss"), range(3).map(func(b: int) -> int: return raid.have(b)), arm.own.size(), tiers.max() if not tiers.is_empty() else 0, log_.total_found(), log_.total(), p.have.size(), p.have.keys().reduce(func(a: int, x: String) -> int: return maxi(a, p.level(x)), 0), s.lv if s else "-", s.level() if s else 0, imp.stars()]); var o := FileAccess.open(g.path.trim_suffix(".json") + ".txt", FileAccess.WRITE); o.store_string("\n".join(rows + ["quests brought %d materials, expeditions %s" % [mats_, bring]])); o.close()        # what there is so far, in case it is stopped
func done(who: String, five: bool, began: int) -> void:
	print("\n## %s, %s" % [who, "a guild of 5" if five else "alone in a guild"]); print("| after | income a second | businesses | rank | raids won | strengths | equipment | log | pets | hall | guild level | mastery |\n|" + "---|".repeat(12)); for x: String in rows: print(x)
	var big := news.filter(func(x: Array) -> bool: return x[1] in BIG); var gaps := []; var last := start_(); var name_ := "the start"
	for x: Array in big + [[t, "", "the end"]]:
		var gap: float = (float(x[0]) - last) / 86400.0; if gap > (1.0 if last < 7 * 86400.0 else 3.0): gaps.append("%.1f days from day %.1f (%s) to %s" % [gap, (last - start_()) / 86400.0, name_, (x[1] + " " + x[2]).strip_edges()])
		last = x[0]; name_ = x[1] + " " + x[2]
	print("Nothing new for: ", "; ".join(gaps) if not gaps.is_empty() else "never too long")
	for kind in BIG:
		var l := news.filter(func(x: Array) -> bool: return x[1] == kind); if not l.is_empty(): print("%s: %d, on day %s" % [kind, l.size(), " ".join(l.map(func(x: Array) -> String: return ("%s@" % x[2].get_slice(" (", 0) if kind in ["pet", "page", "rank"] else "") + "%.1f" % ((x[0] - start_()) / 86400.0)))])
	print("raids (boss, days it took): ", " ".join(raids.map(func(x: Array) -> String: return "%d:%.1f" % [x[1] + 1, x[2]])))
	print("bought: ", "; ".join(gains.keys().map(func(k: String) -> String: return "%s %d times, +%.0f%% on average, least %.1f%%, %d under 5%%" % [k, gains[k][0], 100.0 * gains[k][1] / gains[k][0], 100.0 * gains[k][2], gains[k][3]] if not k in ["goals", "guild tasks", "event goals"] else "%s %d" % [k, gains[k][1]])))
	print("clicks %.1f%% of all gold; gold in all %s; most hours of income saved up %.0f; shifts %d; next rank %.0f%%; run in %.0f s, of which in ms %s" % [100.0 * clicked / g.rules.life, Game.fmt(g.rules.life), most_bank, g.shifts_worked, 100.0 * g.prestige_share(), (Time.get_ticks_msec() - began) / 1000.0, spent.keys().map(func(k: String) -> String: return "%s %d" % [k, spent[k] / 1000])])
	print("quests brought %d materials; expeditions: %s, by time %s, notrips %s; materials now %s; worn %s, its gold %.2f" % [mats_, bring, sent, "notrips" in a_, arm.have, arm.worn, arm.rate_factor(0)])
	print("worn: ", arm.worn.values().map(func(x: String) -> String: return "%s +%d" % [x, arm.level(x)] if x != "" else "-"), "; adds ", range(3).map(arm.raid_points)); print("materials left: ", arm.have, "; raid damage in the end: ", range(12).map(func(b: int) -> int: return roundi(raid.damage(b))))
	print("goal for gold in all, collected by day: ", cash_, "; steps ", (g.feature("goals") as Goals).passed_steps((g.feature("goals") as Goals).track("cash"), g.rules.life), "; lasting ", (g.feature("goals") as Goals).income())
	print("not in the log: ", " ".join(log_._total.keys().filter(func(k: String) -> bool: return not log_.have.has(k)).slice(0, 60)))
	print("goals now: ", "; ".join((g.feature("goals") as Goals).list().map(func(x: Dictionary) -> String: return "%s (%s, %s)" % [x.says, (g.feature("goals") as Goals).progress(x), Game.span(minf(x.eta, 1e8))])))
	if "news" in a_: for x: Array in big: print("  day %.2f %s %s" % [(x[0] - start_()) / 86400.0, x[1], x[2]])
