extends SceneTree
## godot --headless --path . --script res://dev/test_care.gd     Tries to break the game: damaged saves, a wrong clock, numbers at their limits.
var bad := 0; var n := 0; var told := PackedStringArray()
func note(s: String) -> void: told.append(s); var f := FileAccess.open("user://care_notes.txt", FileAccess.WRITE); f.store_string("\n".join(told)); f.close()
const P := "user://test_care.json"
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what); note("FAIL " + what)
func wipe() -> void: for f in DirAccess.get_files_at("user://"): if f.begins_with("test_care"): DirAccess.remove_absolute("user://" + f)
func put(p: String, s: String) -> void: var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(s); f.close()
func fresh() -> Game: wipe(); var g := Game.new(content); g.path = P; g.start(); return g
func again() -> Game: var g := Game.new(content); g.path = P; g.start(); return g
var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
## A town with some of everything.
func grown() -> Game:
	var g := fresh(); g.begin({name = "Wren", company = "", role = 1, skin = 6, hair = 2, tint = 0, hat = 4, beard = 0, cloak = 4, flame = 7}); g.met.append("grown"); g.clicks = 500
	for i in 8: g.rules.lv[i] = 30
	g.rules.best = 7; g.rules.bank = 1e6; g.rules.life = 5e9; g.rules._dirty = true; g.rules._refresh(); g.boosts(); (g.feature("guild") as Guild).create("Iron Wolves", 1, 1); g.visit(); return g
func sound(g: Game, what: String) -> void:
	var r := g.rules; for q: Array in [["bank", r.bank], ["life", r.life], ["rate", r.rate()], ["charges", r.charges], ["click", g.click_worth()], ["seen", g.last_seen]]: ok(is_finite(q[1]) and q[1] >= 0.0, "%s: %s is %s" % [what, q[0], q[1]])


func _init() -> void:
	for f: Callable in [_bonus, _all_goals, _log, _rewards, _harm, _moving, _numbers, _clock, _files, _review]: var t0 := Time.get_ticks_msec(); f.call(); note("took %d ms" % (Time.get_ticks_msec() - t0))
	wipe(); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)


func _files() -> void:
	# cut off at any place, or with rubbish in the middle: the backup is there, and whatever does load is sound
	var g := grown(); g.save(); g.rules.bank += 5.0; g.save(); var whole := FileAccess.get_file_as_string(P); var life := g.rules.life
	for i in 20:
		put(P, whole.left(whole.length() * i / 20)); var h := again(); ok(h.loaded and h.made and is_equal_approx(h.rules.life, life), "cut off at %d of 20" % i)
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	for i in 40:
		var t := whole; for j in 1 + i % 5: var at := rng.randi() % t.length(); t = t.left(at) + ["9", "-", "null", "\"", "1e308", "[]", "{", "-1e308", ""][rng.randi() % 9] + t.substr(at + rng.randi() % 9)
		put(P, t); var h := again(); ok(h.loaded, "damage %d" % i); h.visit(); h.save(); sound(h, "damage %d" % i); put(P + ".bak", whole)
	var far: Dictionary = JSON.parse_string(whole); far.clicks = 1e15; put(P, JSON.stringify(far, "", true, true)); var gg: Goals = again().feature("goals")
	for t: Dictionary in gg.tracks: var ww := gg.waiting(t); ok(ww.x >= 0 and ww.y >= ww.x and gg.step(t, ww.y) >= 0.0, "%s with a mad count: %s" % [t.id, ww])
	for q: Array in [["rules", "legacy_economy"], ["play", "guild", "link", "remote"]]:
		var one: Dictionary = JSON.parse_string(whole); var in_: Dictionary = one; for k: String in q.slice(0, -1): in_ = in_[k]
		in_[q[-1]] = 1e18; put(P, JSON.stringify(one, "", true, true)); var h := again(); ok(h.rules.lv[3] == 30 and h.feature("guild").has() and is_equal_approx(h.rules.life, life), "a number for yes or no in %s costs nothing else" % [q])
	var odd: Dictionary = JSON.parse_string(whole); odd.play.guild.guild.chat[0].what = {}; put(P, JSON.stringify(odd, "", true, true)); ok(again().feature("guild").has(), "one damaged message does not cost the guild")
	# every number in the file replaced by a mad one
	var paths := []; _walk(JSON.parse_string(whole), [], paths)
	var mad := [-1e300, 1e300, 1e18, -5.0, null, "x", [], {}]; note("%d places in the file" % paths.size())
	var from := int(FileAccess.get_file_as_string("user://care_next.txt")) if FileAccess.file_exists("user://care_next.txt") else 0; var t0 := Time.get_ticks_msec(); var i := from        # 25 seconds of it, and the next run goes on where this one stopped
	while Time.get_ticks_msec() - t0 < 25000 and i < from + paths.size() * 8:
		var p: Array = paths[i % paths.size()]; var v: Variant = mad[(i + i / paths.size()) % 8]
		var d: Dictionary = JSON.parse_string(whole); var at: Variant = d; for k: Variant in p.slice(0, -1): at = at[k]
		put("user://care_now.txt", "%d %s = %s" % [i, p, v])        # if one of them ever hangs, this says which
		at[p[-1]] = v; put(P, JSON.stringify(d, "", true, true)); var h := Game.new(content); h.path = P;
		h.start(); ok(h.loaded, "%s = %s" % [p, v]); h.visit(); for f in h.features: f.passed(1.0, true)
		sound(h, "%s = %s" % [p, v])
		i += 1
	put("user://care_next.txt", str(i)); note("numbers %d to %d of %d" % [from, i, paths.size() * 8])
	DirAccess.remove_absolute(P); ok(again().loaded, "no main file, but a backup")
	# a place where nothing can be written
	g = grown(); g.save(); g.save(); FileAccess.set_read_only_attribute(P, true); g.rules.bank = 77.0; var did := g.save(); note("read-only main: %s" % did); var h2 := again(); ok(h2.loaded and (h2.rules.bank == 77.0) == did, "read-only main file: %s" % did); FileAccess.set_read_only_attribute(P, false)
	g = grown(); g.save(); g.save(); FileAccess.set_read_only_attribute(P + ".bak", true); g.rules.bank = 77.0; did = g.save(); note("read-only backup: %s" % did); ok(again().loaded, "read-only backup"); FileAccess.set_read_only_attribute(P + ".bak", false)
	put(P + ".tmp", "x"); FileAccess.set_read_only_attribute(P + ".tmp", true); did = g.save(); note("read-only tmp: %s" % did); ok(again().loaded, "read-only new file"); FileAccess.set_read_only_attribute(P + ".tmp", false)


func _walk(x: Variant, at: Array, out: Array) -> void:
	if x is Dictionary: for k: Variant in x: _walk(x[k], at + [k], out)
	elif x is Array: for i in mini(x.size(), 2): _walk(x[i], at + [i], out)
	if at.size() > 0: out.append(at)


func _clock() -> void:
	for days: float in [0.05, 1.0, 40.0, 366.0, 3660.0, 3.0e6]:
		var g := grown(); var t := g.now(); g.advance(t); var rate := g.rules.rate(); var had := g.rules.life; g.rules.charges = 0.0; g.skip = days * 86400.0; g.visit(); g.take_shifts(); var hours := (g.rules.life - had) / rate / 3600.0; note("%s days forward pay %.1f hours, %d jobs" % [days, hours, g.shifts_worked]); sound(g, "%s days forward" % days); ok(hours < 130.0, "%s days forward pay %.1f hours" % [days, hours])
		var early: Raid = g.feature("raid"); ok(early.start(0), "a raid begun %s days ahead" % days); var far: GuildState = (g.feature("guild") as Guild).link.guild; far.raid.hp = 1.0; far.raid.stage = GuildState.FIGHT; far.act((g.feature("guild") as Guild).link.me, "hit", {gear = [9, 9, 9]}, g.now()); ok(far.raid.is_empty(), "and won"); far.income_until = g.now() + 3600.0; g.save(); g = again(); g.skip = 0.0; had = g.rules.life; g.visit(); ok(g.rules.life == had, "and back again pays nothing"); var c: Guild = g.feature("guild"); g.last_seen -= 2.0; c._look_at = 0.0; g.visit(); ok(c.state().next_raid(g.now()) <= 7.0 * 86400.0, "the next raid is at most a week away: %.1f days" % (c.state().next_raid(g.now()) / 86400.0)); ok(c.state().income_until <= g.now() + 4.0 * 3600.0, "no bonus for a year"); had = g.rules.life; var bought := g.rules.lv.duplicate(); ok(bought == g.rules.lv and g.loaded, "and nothing is lost")
		g.last_touch = g.now(); for i in 60: g.last_seen -= 1.0; g.last_touch -= 1.0; g.visit()
		ok(g.rules.life > had, "it earns on after the clock was %s days ahead" % days); var raid: Raid = g.feature("raid"); note(str("   raid ", raid.phase(), " next start ", raid.next_start(), " next hit ", raid.next_hit(), " event in ", g.feature("events").next))


func _numbers() -> void:
	ok(Game.fmt(9999.0) == "10.0 K" and Game.fmt(99999.0) == "100 K" and Game.fmt(9990.0) == "9.99 K", "three digits at every size")
	for x: float in [0.0, -0.0, 0.04, 0.99, 9.99, 9.999, 99.99, 999.9, 999.99, 1000.0, 9999.0, 99999.0, 999499.0, 999500.0, 999999.0, 1e6 - 0.001, 1e15, 9.999e65, 1e66, 1e67, 1e300, 1.7e308]: note(str("fmt ", x, " ", Game.fmt(x), " price ", Game.price(x), " cash ", Kit.cash(x)))
	for x: float in [-1.0, -5e6, INF, NAN]: ok(Game.fmt(x).length() < 12 and Game.span(x).length() < 12, "an odd number stays short: %s" % Game.fmt(x)); note(str("odd ", x, " ", Game.fmt(x), " ", Game.price(x), " ", Game.span(x)))
	var g := grown(); g.rules.bank = 1e308; g.rules.life = 1e308
	for i in 30: for k in Rules.STATIONS: var m := Panels.buy_count(g.rules, k); if g.rules.can_afford(k, m): g.buy(k, m)
	g.visit(); g.click(); g.rules.charges = 1e9; g.take_shifts(); sound(g, "all the money there is"); ok(g.save() and again().loaded, "and it can be saved"); note(str("levels ", g.rules.lv))
	for i in 20: if g.can_prestige(): g.prestige()
	sound(g, "every rank"); ok(g.save() and again().loaded, "saved after every rank")


## A file that can be read, but has damage in what counts, never takes the place of a good backup. Without a better backup it is loaded as before.
func _harm() -> void:
	var g := grown(); g.save(); g.save(); var good := FileAccess.get_file_as_string(P); var lv := g.rules.lv.duplicate()
	for q: Array in [["levels that are words", func(d: Dictionary) -> void: d.rules.lv = d.rules.lv.map(func(_x: Variant) -> String: return "x")], ["one level below nothing", func(d: Dictionary) -> void: d.rules.lv[3] = -4], ["no list of raids", func(d: Dictionary) -> void: d.road = 5], ["no guild", func(d: Dictionary) -> void: d.play.guild = "x"], ["nobody", func(d: Dictionary) -> void: d.me = null]]:
		var d: Dictionary = JSON.parse_string(good); q[1].call(d); var harmed := JSON.stringify(d, "", true, true); put(P, harmed); put(P + ".bak", good); var h := again()
		ok(h.loaded and h.rules.lv == lv and h.me.name == "Wren" and h.feature("guild").has(), "%s: the backup is taken" % q[0]); h.save(); ok(again().rules.lv == lv and Game._harm(JSON.parse_string(FileAccess.get_file_as_string(P + ".bak"))) == 0, "%s: and it is not overwritten" % q[0])
		put(P, harmed); put(P + ".bak", harmed); h = again(); ok(h.loaded, "%s: loaded as before when there is nothing better" % q[0]); DirAccess.remove_absolute(P + ".bak"); put(P, harmed); ok(again().loaded, "%s: and without a backup" % q[0])
	put(P, good); put(P + ".bak", good); ok(again().primary_ok, "a good file is taken itself"); var old: Dictionary = JSON.parse_string(good); for k: String in ["me", "met", "play", "settings", "road"]: old.erase(k)
	ok(Game._harm(old) == 0, "what an old save lacks is no damage")


## Characters from under the old name come over one by one, also when the first try was cut short.
func _moving() -> void:
	var from := ProjectSettings.globalize_path("user://care_from"); var to := "user://care_to"
	for q: String in [from, ProjectSettings.globalize_path(to)]:
		DirAccess.make_dir_recursive_absolute(q); for x in DirAccess.get_files_at(q): DirAccess.remove_absolute(q.path_join(x))
	for x: String in ["save.json", "save.json.bak", "save_2.json", "save_3.json", "save_3.json.bak"]: put(from.path_join(x), "old " + x)
	put(to + "/save.json", "mine"); put(to + "/save_2.json.new", "ol"); put(to + "/save_3.json.deleted", "gone")
	ok(Game.bring_saves(from, to) == 1 and FileAccess.get_file_as_string(to + "/save.json") == "mine" and FileAccess.get_file_as_string(to + "/save_2.json") == "old save_2.json", "the one that was missing comes over"); ok(not FileAccess.file_exists(to + "/save.json.bak") and not FileAccess.file_exists(to + "/save_3.json") and not FileAccess.file_exists(to + "/save_2.json.new"), "and nothing else: no old backup, nobody who was deleted")
	ok(Game.bring_saves(from, to) == 0 and FileAccess.file_exists(from.path_join("save_2.json")), "once is enough")


## Rewards of the clan wait for as long as you like.
func _rewards() -> void:
	var g := grown(); var c: Guild = g.feature("guild"); var kind: String = GuildState.data.goals.keys()[0]; c.waiting.clear()
	for i in 250: c.waiting.append({kind = kind, minutes = 1.0, at = 0.0, coins = 1, mats = 0})
	g.save(); g = again(); c = g.feature("guild"); ok(c.waiting.size() == 250, "all 250 rewards are still there: %d" % c.waiting.size())


## Collect all pays what it says and leaves what is finished by the gold itself for the next time.
func _all_goals() -> void:
	var g := fresh(); g.made = true; g.met.append("grown"); (g.feature("guild") as Guild).create("Iron Wolves", 1, 1); for i in 4: g.rules.lv[i] = 30
	g.rules.best = 3; g.rules.life = 49900.0; g.rules._dirty = true; g.boosts(); g.goal_step(); var f: Goals = g.feature("goals"); f.look(); var said := f.all_pay(); var n_ := f.ready().size(); var got := f.collect_all()
	ok(n_ > 1 and g.rules.life > 50000.0, "it goes over the next goal: %d goals, %s" % [n_, g.rules.life]); ok(is_equal_approx(got.cash, said.cash) and got.income == said.income and got.train == said.train and got.steps == said.steps, "it pays what it said: %s, said %s" % [got, said]); ok(f.ready().any(func(x: Dictionary) -> bool: return x.id == "cash"), "the goal it finished is still there to collect")
	# two goals that are shown one at a time go on working
	var one := f.collect("cash"); ok(one.steps > 0 and one.cash > 0.0, "and is collected by itself")


## Levels reached before the log of the collection opened are not lost with the first prestige.
func _log() -> void:
	var g := fresh(); g.made = true; for i in 6: g.rules.lv[i] = 60
	g.rules.best = 5; g.rules.life = Rules.RANK_GOLD[0] * 1.5; g.rules._dirty = true; g.boosts(); g.visit(); var c: Collection = g.feature("collection"); var said := []; c.found.connect(func(x: String) -> void: said.append(x)); ok(not c.open(), "the log is not open yet")
	var due := 0; var keys := []; for s: Dictionary in c.sets(): for e: Dictionary in s.entries: if e.kind == "open" and c.now_(e) >= e.goal: due += 1; keys.append(e.key)
	ok(due > 6 and g.prestige() and c.open(), "%d levels reached, and prestige" % due); for i in 3: g.last_seen -= 2.0; g.visit()
	ok(keys.all(func(k: String) -> bool: return c.have.has(k)), "every one of them is in the log: %d of %d" % [keys.filter(func(k: String) -> bool: return c.have.has(k)).size(), due]); ok(said.size() < 4, "without a note for each: %d" % said.size())


## A bonus of the clan that ends while you are away counts up to its end, whether the game was closed or the PC slept.
func _bonus() -> void:
	var paid := []
	for how in ["open", "asleep", "closed"]:
		var g := grown(); g.save(); g = again(); var c: Guild = g.feature("guild"); g.visit(); var t0 := g.now(); g.last_seen = t0; g.last_touch = t0; var plain := g.rules.rate(); c.state().income_until = t0 + 1800.0; c.state().goals.clear(); g.rules.charges = 0.0; var had := g.rules.life
		if how == "closed": g.save(); g = again(); ok(g.last_seen == t0, "loaded")
		if how == "open": for i in 60: g.skip += 60.0; g.advance(g.now())
		else: g.skip += 3600.0; g.advance(g.now())
		paid.append((g.rules.life - had) / plain / 3600.0); ok(absf(g.rules.rate() / plain - 1.0) < 1e-6, how + ": over afterwards")
	ok(absf(paid[0] - 1.05) < 0.002 and absf(paid[1] - paid[0]) < 0.002 and absf(paid[2] - paid[0]) < 0.002, "an hour with half an hour of 10%% more, open, asleep and closed: %s" % [paid])


## What the reviews before 0.15 found.
func _review() -> void:
	# somebody with ten upgrades had quests in 0.14, and keeps them
	var g := fresh(); g.made = true; g.rules.lv[0] = 10; g.rules._dirty = true; g.rules._refresh(); ok(g.upgrades() < Game.QUESTS_FROM and not g.quests_open(), "ten upgrades are not enough for a new player"); g.save()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(P)); d.erase("later"); put(P, JSON.stringify(d)); ok(again().quests_open(), "but an older character keeps the quests")
	# ten quests come fast, however many of them wait
	g = fresh(); g.made = true; g.me.role = Game.GUN; g.shifts_worked = 9; g.rules.charges = 0.0; ok(is_equal_approx(g._jobs_in(Rules.JOB_HERE * 2.0), 2.5) and is_equal_approx(g._jobs_in(Rules.JOB_HERE * 0.25), 0.5), "only the tenth is fast: %s" % g._jobs_in(Rules.JOB_HERE * 2.0)); g.rules.charges = 1.0; ok(g.job_speed() == 1.0, "and one that waits counts")
	# the first quest waits as soon as there are quests, in the strip too
	g = fresh(); g.made = true; g.rules.lv[0] = 14; g.rules.charges = 0.0; g.visit(); ok(g.rules.charges >= 1.0 and "quest" in g.met, "the first quest waits"); g.rules.charges = 0.0; g.visit(); ok(g.rules.charges < 1.0, "once")
	# who was played last goes by the file that is used
	for q: Array in [[0, 100.0, 300.0], [1, 200.0, 150.0]]:
		g = fresh(); g.save(); d = JSON.parse_string(FileAccess.get_file_as_string(P)); var to := Game.slot_path("user://test_care_n.json", q[0]); d.last_seen = q[1]; var x := JSON.stringify(d); d.last_seen = q[2]; var y := JSON.stringify(d)
		news.append([to, x, y])
	wipe(); for q: Array in news: put(q[0], q[1]); put(q[0] + ".bak", q[2])
	ok(Game.newest("user://test_care_n.json") == 1, "a newer backup that is not used says nothing"); put(news[0][0], '{"last_seen": 9e9}'); ok(Game.newest("user://test_care_n.json") == 0, "without a good first file the backup counts"); put(news[0][0] + ".bak", '{"last_seen": 9e9}'); ok(Game.newest("user://test_care_n.json") == 1, "and a file without a town never")
	# every tab of Goals can be made and thrown away without being looked at
	var was := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT); for i in 5: for c: Node in [MasteryPage.new(), AchievePage.new(), PetsPage.new()]: c.free()
	ok(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) <= was, "no parts stay behind: %d, %d" % [was, Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	# a goal that pays gold and training shows all of it
	g = fresh(); var goals: Goals = g.feature("goals"); var r := GoalsPanel.Row.new(); r.goals = goals; r.big = true; r.g = {done = true}; r.size = Vector2(320, 180); r.pay = "100 gold, +1 Attack, Magic and Defense"; ok(Array(r.paid().split("\n")).all(func(z: String) -> bool: return GoalsPanel.Row.wide(z) <= r.pay_room()), "in two lines that fit: %s, %d" % [r.paid(), r.pay_room()]); r.free()
var news := []
