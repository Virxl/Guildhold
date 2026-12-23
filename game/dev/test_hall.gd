extends SceneTree
## godot --headless --path . --script res://dev/test_hall.gd     The guild hall: donating, levels, the members, time away, prices, saving and damaged saves.
const P := "user://test_hall.json"
var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func wipe() -> void: for f in [P, P + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
func fresh() -> Game: wipe(); return open()
func open() -> Game: var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = P; g.start(); return g
func hall(g: Game) -> Hall: return g.feature("hall")
## A town that has won a raid, with so many members.
func town(crew: int) -> Game:
	var g := fresh(); g.crew = crew; for k in 5: g.rules.lv[k] = 12 - k
	g.rules.best = 4; g.rules.bank = 0.0; g.road.append({n = 0, star = 1, cash = 1.0, bags = 0, at = g.now()}); g.week_n = 1; g.boosts(); hall(g).rng.seed = 4; return g
func go(g: Game, s: float) -> void: g.skip += s; g.advance(g.now())
func rich(g: Game) -> void: g.rules.bank = 1e30
func sane(h: Hall, what: String) -> void:
	for k in Hall.N: ok(h.lv[k] >= 0 and h.lv[k] <= Hall.most() and h.mine[k] >= 0 and h.others[k] >= 0 and (h.full(k) or (h.mine[k] + h.others[k] < h.need(k) and h.others[k] <= h.room(k))) and h.mine_all[k] >= h.mine[k] and h.others_all[k] >= h.others[k] and is_finite(h.heat[k]) and is_finite(h.price(k)) and h.price(k) >= 1.0, what + ": building %d makes sense" % k)
func edit(change: Callable) -> void: var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(P)); change.call(d); var f := FileAccess.open(P, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close()


func _init() -> void:
	var g := fresh(); var h := hall(g); g.crew = 5
	# not before the first raid
	go(g, 86400.0); rich(g); ok(not h.open() and not h.opened and not h.pay(0) and h.best() == -1 and not h.mark("company") and Hall.sum(h.others_all) == 0, "closed until a raid is won"); ok(h.rate_factor(0) == 1.0 and h.price_factor(0) == 1.0 and h.shift_factor() == 1.0 and h.raid_factor() == 1.0 and h.click_factor() == 1.0 and h.learn_factor() == 1.0, "and gives nothing")
	# the numbers themselves
	for k in Hall.N: var b: Dictionary = Hall.data.buildings[k]; ok(absf(float(b.get("times", 1.0 + float(b.get("add", 0)) / 100.0)) - 1.0) >= 0.0499, "%s gives 5%% or more a level" % b.name)
	for i in range(1, Hall.most()): ok(Hall.num.need[i] > Hall.num.need[i - 1], "levels need more and more")
	# the first day
	for crew: int in [0, 3, 4, 11]:
		g = town(crew); h = hall(g); go(g, 1.0); ok(h.open() and h.opened and h.mark("company") and Hall.sum(h.others_all) == crew and h.given.slice(0, crew).all(func(x: int) -> bool: return x == 1), "it opens and all %d give one" % crew); sane(h, "opened"); ok(h.levels() == 0, "no level without you")
		var was := g.rules.rate(); ok(not h.pay(0), "nothing for nothing"); g.rules.bank = h.price(0) * 1.001; ok(h.can_pay(0) and h.price(0) <= was * 60.0, "the first costs no more than a minute of income"); ok(h.pay(0) and g.rules.bank < 0.04 * was + 1.0, "you pay the price")
		if crew >= 3: ok(h.level(0) == 1 and absf(g.rules.rate() / was - 1.1) < 1e-6 and h.fresh == [0] and h.mine[0] == 0 and h.mine_all[0] == 1 and h.others_all[0] == 2, "and the first building has its level at once: %.3f" % (g.rules.rate() / was))
	# your price rises, and falls again with time
	g = town(4); h = hall(g); go(g, 1.0); h.lv[2] = 6; rich(g); var p := h.price(2); for i in 5: ok(h.pay(2) and h.price(2) > p * 1.25, "each costs more"); p = h.price(2)
	ok(absf(h.price(3) / (h.minutes(3) * 60.0 * h.income()) - 1.0) < 1e-9 and h.price(3) < h.price(2) / 3.0, "the others stay cheap"); go(g, 3 * 5400.0); ok(absf(h.heat[2] - 2.0) < 0.01, "after hours it is lower: %.2f" % h.heat[2]); go(g, 86400.0); ok(h.heat[2] == 0.0, "and then as at first")
	# never a level without a third from you, however long you are away
	for days: float in [1.0, 7.0, 60.0]:
		g = town(11); h = hall(g); go(g, 1.0); go(g, days * 86400.0); ok(h.levels() == 0 and Hall.sum(h.mine_all) == 0, "%d days away and no level" % int(days)); for k in Hall.N: ok(h.others[k] <= h.need(k) * 2 / 3, "two thirds at most")
		sane(h, "away"); if days >= 7.0: ok(range(Hall.N).all(func(k: int) -> bool: return h.others[k] == h.room(k)), "everything they can give is there")
		ok(h.due.all(func(x: float) -> bool: return x <= 1.0), "nobody saves up more than one")
	for l in Hall.most(): h.lv[0] = l; ok(h.yours(0) * 3 >= h.need(0) and h.room(0) + h.yours(0) == h.need(0), "a third at level %d" % l)
	# you alone can do it too, but it costs far more
	g = town(0); h = hall(g); go(g, 1.0); rich(g); h.lv[1] = 1; var spent := 0.0; for i in 9: spent += h.price(1); h.pay(1)
	ok(h.lv[1] == 2 and h.others_all[1] == 0 and spent > 3.0 * 3.0 * 0.5 * 60.0 * h.top, "alone: %.1f minutes" % (spent / h.top / 60.0))
	# the third given first, and the members finish it: a level while you are away
	g = town(11); h = hall(g); go(g, 1.0); h.lv[3] = 1; h.others[3] = 0; rich(g); for i in 3: h.pay(3)
	ok(h.lv[3] == 1, "not yet"); go(g, 3 * 86400.0); ok(h.lv[3] == 2 and 3 in h.gone.up and h.gone.n > 0 and 3 in h.fresh and h.mark("company"), "the members finished it, and you are told"); sane(h, "finished")
	# many a day, better members more often, the Tavern helps
	g = town(11); h = hall(g); var c: Crew = g.feature("crew"); var a := h.a_day(0); ok(a >= 3.0 and a <= 8.0, "a few times a day: %.1f" % a); for q in 5: c.hours[0][q] = 300.0
	ok(h.a_day(0) > a + 1.0 and h.a_day(1) < h.a_day(0), "better members more often: %.1f" % h.a_day(0)); var b_ := h.a_day(1); h.lv[Hall.TAVERN] = 5; ok(absf(h.a_day(1) / b_ - 1.5) < 1e-9 and absf(h.shift_factor() - 1.5) < 1e-9, "the Tavern")
	# in one go or in pieces
	var sums := []; for parts: int in [1, 24, 2000]:
		g = town(11); h = hall(g); go(g, 1.0); for k in Hall.N: h.lv[k] = 8; h.others[k] = 0
		var was := Hall.sum(h.others_all); for i in parts: go(g, 86400.0 / parts)
		sums.append(Hall.sum(h.others_all) - was)
	ok(sums.all(func(x: int) -> bool: return absi(x - sums[0]) <= 2) and sums[0] > 40, "a day is a day, however it is sliced: %s" % [sums])
	# the clock put back and forth
	g = town(11); h = hall(g); go(g, 1.0); for k in Hall.N: h.lv[k] = 9
	go(g, 86400.0); var had := Hall.sum(h.others_all); for i in 5: go(g, -86400.0); go(g, 86400.0)
	ok(Hall.sum(h.others_all) <= had + 1, "the same day never counts twice"); go(g, 86400.0); ok(Hall.sum(h.others_all) > had + 40, "a new one does")
	# prices after a prestige, and after income fell
	g = town(4); h = hall(g); go(g, 1.0); p = h.price(4); g.rules.lv.fill(0); g.rules.lv[0] = 1; g.rules.best = 0; g.rules._dirty = true; g.boosts(); go(g, 1.0); ok(g.rules.rate() < h.top * 0.2 and h.price(4) >= p * 0.999, "not cheaper when income is gone"); g.rules.life = maxf(g.rules.life, 1e9); g.save(); g = open(); ok(hall(g).price(4) >= p * 0.999, "nor after a restart")
	# what it all does
	g = town(5); h = hall(g); go(g, 1.0); var raid: Raid = g.feature("raid"); raid.lv = [40, 40, 40]; var s := raid.have(0); var cw := g.click_worth(); var cost := g.rules.price(2); c = g.feature("crew"); c.opened = true; var sp := c.speed(0); for k in Hall.N: h.lv[k] = 2
	h.lv[Hall.TREASURY] = 0; g.boosts(); ok(absf(h.raid_factor() - 1.1) < 1e-9 and raid.have(0) >= s, "raids"); ok(absf(g.click_worth() / cw - 1.21) < 1e-6, "clicks"); ok(absf(g.rules.price(2) / cost - 0.9025) < 1e-6, "businesses"); ok(absf(c.speed(0) / sp - 1.2) < 1e-9, "learning")
	for bar in 3: for t in 60: raid.lv[bar] = t; var miss := raid.short(bar, 6); raid.lv[bar] += miss; ok(raid.met(bar, 6), "what is missing for a raid is right"); if miss > 0: raid.lv[bar] -= 1; ok(not raid.met(bar, 6), "and not more than that")
	# the end
	for k in Hall.N: h.lv[k] = Hall.most(); h.mine[k] = 0; h.others[k] = 0
	rich(g); g.boosts(); ok(not h.can_pay(0) and h.best() == -1 and not h.ripe(0), "the highest level is the end"); go(g, 9e5); ok(range(6).all(func(k: int) -> bool: return h.full(k) and h.others[k] == 0 and h.then_(k) != "" and h.now_(k).contains("%")), "for the members too"); sane(h, "full"); print("  all at the highest level: ", range(6).map(func(k: int) -> String: return h.now_(k)))
	# the wisest donation
	g = town(11); h = hall(g); go(g, 1.0); rich(g); for i in 40:
		var k := h.best(); if k < 0: break
		ok(h.mine[k] < h.yours(k) and h.pay(k), "never more than your share, and it can be paid")
	ok(h.levels() >= 5 and h.best() == -1, "it leads to levels: %s" % [h.lv])
	# saving
	go(g, 5000.0); g.save(); var e := open(); var j := hall(e); ok(j.lv == h.lv and j.mine == h.mine and j.others == h.others and j.mine_all == h.mine_all and j.others_all == h.others_all and j.given == h.given and str(j.log_) == str(h.log_) and j.fresh.size() == h.fresh.size() and absf(e.rules.rate() / g.rules.rate() - 1.0) < 1e-9, "comes back the same")
	edit(func(x: Dictionary) -> void: x.play.erase("hall")); e = open(); j = hall(e); ok(e.loaded and j.levels() == 0 and j.open(), "a save from before the hall has one now"); go(e, 1.0); ok(Hall.sum(j.others_all) == 11, "and everybody gives")
	var junk := {level = 1e12, mine = -5, others = 1e18, mine_all = "x", others_all = NAN, heat = 1e300}
	for trash: Variant in [null, 7, "x", [], {}, {opened = 1}, {opened = true, buildings = 4, given = {}, due = "a", log = 3, fresh = 2, gone = []}, {opened = true, top = 1e300, clock = -4, buildings = {yard = junk, tavern = {level = 2, mine = 99, others = 99}, vault = [], library = {level = -3}, treasury = {level = null}}, given = [1e30, null, "x", -4], due = [1e9, -1, "q"], log = [4, null, {}, {who = 99, k = 99, n = -4, at = "x"}, {who = 3, k = 2, n = 5, at = 1e300}], fresh = [9, "yard", null, "yard"], gone = {n = -3, up = ["x", 3]}}]:
		g.save(); edit(func(x: Dictionary) -> void: x.play.hall = trash); e = open(); ok(e.loaded, "a damaged part does not lose the town"); j = hall(e); sane(j, "damaged"); go(e, 90000.0); rich(e); for k in Hall.N: j.pay(k)
		sane(j, "damaged, used"); for x: Dictionary in j.log_: ok(j.line(x) != "" and j.ago(x) != "", "a line can be read")
		ok(is_finite(e.rules.rate()) and e.rules.rate() > 0.0, "and it still earns"); ok(e.save() and open().loaded, "and can be saved")
	e.begin({name = "Wren", company = "", role = 1, skin = 0, hair = 0, tint = 0, hat = 0, beard = 0, cloak = 0, flame = 0}); j = hall(e); ok(not j.open() and j.levels() == 0 and j.top == 0.0 and Hall.sum(j.mine_all) == 0, "a new character starts without")
	# two months on, one step at a time and quickly
	g = town(11); h = hall(g); for k in Hall.N: h.lv[k] = 9
	var t0 := Time.get_ticks_usec(); go(g, 7 * 86400.0); print("  a week away takes %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0)); wipe()
	print("RESULT %d checks, %d failed" % [n, bad]); quit()
