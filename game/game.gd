class_name Game extends RefCounted
## The player's whole game: their yard (Rules), the company, the week, and the save file.

const SAVE := "user://save.json"
const SHOW := {regular = 0.92, casual = 0.65, lapsed = 0.12, active = 0.99}
const HOURS := {regular = [8, 20], casual = [20], lapsed = [20], active = [8, 13, 18, 22]}
const PARTS: Array[String] = ["walls", "gate", "beacon"]

var rules := Rules.new()
var content: Dictionary
var path := SAVE
var skip := 0.0                 # playtest tool: seconds the clock has been pushed forward
var started := 0.0              # first ever launch
var last_seen := 0.0
var last_touch := 0.0
var week_n := 0
var week_start := 0.0
var week_end := 0.0
var part := "auto"
var road: Array = []            # every tower lit: {n, stage, own, shared, tools}
var unseen := -1                # index in road of the first lighting not watched yet
var visited := 0.0              # how far the company's own visits have been worked out
var helper_shifts := 0.0
var sunday_bias := 0
var primary_ok := false         # the main save file is known to be good
var loaded := false             # there was a yard to come back to
var clicks := 0
var _efforts := {}
# the story: see story.json
var story: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://story.json"))
var patterns: Array[String] = []    # for each town, the design you chose: "a", "b" or "" for not yet
var page_seen := -1                 # the last page read in the company panel
var page_shown := -1                # the last page mentioned when you came back
var yard_high := -1                 # the furthest station whose small discovery you have seen
var _again := {}
# who you are, and how far the first hours have got: see first.json
var first: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://first.json"))
var me := {name = "", company = "", trade = 0, skin = 1, hair = 1, tint = 1, hat = 0, beard = 0, cloak = 0, flame = 0}
var made := false                   # you have made yourself
var crew := 0                       # how many of the eleven have come to work with you
var crew_at := 0.0                  # when the last one came
var shifts_worked := 0
# getting to know the eleven: see talk.json
var talk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://talk.json"))
var heard := {}                     # name: how many of their lines you have heard
var heard_on := {}                  # name: the day of the last one
var told: Array[String] = []        # moments and remarks already said
var met: Array[String] = []         # the steps of the first hours you have done
var settings := {size = 1, fps = 30, motion = true, top = true, solo = false, screen = -1, folded = false, strip = false, full = false, win_fps = 60, win_w = 0, win_h = 0, maxed = false, music = 2, sounds = 2, hush = true}


# what sits on top of the yard: see play/feature.gd
const FEATURES: Array[String] = ["improve", "crew", "orders", "perks", "events", "heist"]
var features: Array[Feature] = []


func _init(c: Dictionary) -> void:
	content = c; patterns.resize(12); patterns.fill("")
	for f in FEATURES: if ResourceLoader.exists("res://play/%s.gd" % f): var x: Feature = load("res://play/%s.gd" % f).new(); x.game = self; x.reset(); features.append(x)
	boosts()


func feature(name_: String) -> Feature:
	for f in features: if f.id() == name_: return f
	return null


## Hand what the features give to the rules. Cheap to call when nothing has changed.
func boosts() -> void:
	var a := PackedFloat64Array(); var b := PackedFloat64Array(); a.resize(Rules.STATIONS); b.resize(Rules.STATIONS); a.fill(1.0); b.fill(1.0); var s := 1.0
	for f in features:
		s *= f.shift_factor()
		for k in Rules.STATIONS: a[k] *= f.rate_factor(k); b[k] *= f.price_factor(k)
	rules.shift_factor = s; rules.set_boosts(a, b)


## Every purchase and rebuild of the player goes through these two, so that the features hear of it.
func buy(k: int, n: int) -> bool:
	if not rules.buy(k, n): return false
	for f in features: f.bought(k, n)
	return true
func renew(plan: int) -> bool:
	if not rules.renew(plan): return false
	for f in features: f.rebuilt()
	boosts(); return true
func now() -> float: return Time.get_unix_time_from_system() + skip


func start() -> void:
	sunday_bias = int(Time.get_time_zone_from_system().bias)
	if not load_save():
		started = now(); last_seen = started; last_touch = started; visited = started; week_start = started; week_end = next_sunday(started)
		if week_end - week_start < 2 * 86400.0: week_end += 7 * 86400.0


## Sunday at eight in the evening, local time.
static func next_sunday(t: float) -> float:
	var bias := float(Time.get_time_zone_from_system().bias) * 60.0
	var local := t + bias; var d := Time.get_datetime_dict_from_unix_time(int(local))
	var midnight := local - fposmod(local, 86400.0); var out := midnight + ((7 - int(d.weekday)) % 7) * 86400.0 + 20 * 3600.0
	if out <= local + 1.0: out += 7 * 86400.0
	return out - bias


# ---- the company

func members() -> Array:
	var out: Array = [{name = me.name if me.name != "" else "You", trade = first.maker.trades[me.trade].name if made else "Your hideout", you = true, cloak = Pal.CLOAKS[me.cloak], flame = Pal.FLAMES[me.flame], look = {skin = me.skin, hair = me.hair, tint = me.tint, hat = me.hat, beard = me.beard}}]
	for i in 11:
		var c: Dictionary = content.company[i]; var cloak_: Color = Pal.CLOAKS[0 if me.cloak == i + 1 else i + 1]; var fire_: Color = Pal.FLAMES[0 if me.flame == i + 1 else i + 1]        # nobody else wears your colours
		if settings.solo: out.append({name = content.apprentices[i], trade = "Recruit", helper = true, kind = "", cloak = Color("77809a"), flame = fire_})
		else: out.append({name = c.name, trade = c.trade, kind = c.kind, away_line = c.away_line, cloak = cloak_, flame = fire_})
	return out


## Everything as it is on the first day. Settings stay.
func reset() -> void:
	rules = Rules.new(); skip = 0.0; week_n = 0; part = "auto"; road.clear(); unseen = -1; helper_shifts = 0.0; clicks = 0; _efforts.clear(); patterns.fill(""); page_seen = -1; page_shown = -1; yard_high = -1; _again.clear(); crew = 0; met.clear(); heard.clear(); heard_on.clear(); told.clear(); shifts_worked = 0; me = {name = "", company = "", trade = 0, skin = 1, hair = 1, tint = 1, hat = 0, beard = 0, cloak = 0, flame = 0}; made = false; loaded = false
	for f in features: f.reset()
	boosts(); sunday_bias = int(Time.get_time_zone_from_system().bias)
	started = now(); last_seen = started; last_touch = started; visited = started; crew_at = started; week_start = started; week_end = next_sunday(started)
	if week_end - week_start < 2 * 86400.0: week_end += 7 * 86400.0


# ---- up to three characters, each with a save file of their own

const SLOTS := 3

static func slot_path(base: String, i: int) -> String: return base if i == 0 else "%s_%d.json" % [base.trim_suffix(".json"), i + 1]


## The characters there are. An empty place, or a file that cannot be read, is null.
static func characters(base: String, c: Dictionary) -> Array:
	var out := []
	for i in SLOTS: var g := Game.new(c); g.path = slot_path(base, i); out.append(g if g.load_save() else null)
	return out


## Who was played last.
static func newest(base: String) -> int:
	var best := 0; var at := 0
	for i in SLOTS: for p: String in [slot_path(base, i), slot_path(base, i) + ".bak"]: if FileAccess.file_exists(p) and FileAccess.get_modified_time(p) > at: best = i; at = FileAccess.get_modified_time(p)
	return best


## Turn to another character. Sound and window settings are the same for all of them.
func use(p: String) -> void: var st := settings.duplicate(); path = p; primary_ok = false; reset(); start(); settings = st


## Take this character off the list. The file is set aside as .deleted, in case it was a mistake.
func remove() -> bool:
	var from := path if primary_ok else path + ".bak"
	if FileAccess.file_exists(path + ".deleted"): DirAccess.remove_absolute(path + ".deleted")
	if DirAccess.rename_absolute(from, path + ".deleted") != OK: return false
	for p: String in [path, path + ".bak"]: if FileAccess.file_exists(p): DirAccess.remove_absolute(p)
	return not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".bak")


## A new journey for the person you have just made. Whatever was here before is kept beside the save file, never thrown away:
## if it cannot be copied, nothing happens and this says false.
func begin(who: Dictionary) -> bool:
	var at := int(Time.get_unix_time_from_system()); var stem := path.trim_suffix(".json") + "_before_%d"
	while FileAccess.file_exists((stem % at) + ".json"): at += 1
	for q: Array in [[path, ".json"], [path + ".bak", ".bak.json"]]:        # the backup too, when it is the good one
		if (q[0] == path or not primary_ok) and FileAccess.file_exists(q[0]) and DirAccess.copy_absolute(q[0], (stem % at) + q[1]) != OK: return false
	reset(); me = who.duplicate(); made = true
	return true


func levels() -> int:
	var n := 0
	for l in rules.lv: n += l
	return n


## The next of the eleven comes when the yard has work for them, and never two at once.
func crew_due(away := false) -> bool:
	if crew >= 11: return false
	if road.size() > 0 or rules.renewals > 0: return true
	if now() - crew_at > 20 * 3600.0: return true        # word gets round, even if you only look in once a day
	return (away or now() - crew_at >= ARRIVE_GAP) and upgrades() >= ARRIVE[crew]


const ARRIVE_GAP := 45.0
const ARRIVE: Array[int] = [6, 10, 14, 18, 22, 26, 30, 34, 38, 42, 46]       # upgrades made before each of the eleven comes
func upgrades() -> int: return levels() - (Rules.STATIONS - Array(rules.lv).count(0))


## Has this step of the first hours been done?
func goal_done(id: String) -> bool:
	var r := rules
	if r.renewals > 0 and id not in ["page", "part", "sunday"]: return true
	match id:
		"stone": return clicks >= 10 or r.lv[0] > 1 or r.best > 0
		"pick": return r.lv[0] >= 2 or r.best > 0
		"pick5": return r.lv[0] >= 5 or r.best > 0
		"cart": return r.best >= 1
		"crew": return crew >= 1
		"cart5": return r.lv[1] >= 5 or r.best > 1
		"saw": return r.best >= 2
		"bench": return r.best >= 3
		"kiln": return r.best >= 4
		"crane": return r.best >= 5
		"double": return Array(r.lv).any(func(l: int) -> bool: return l >= Rules.DOUBLE_EVERY)
		"shift": return shifts_worked > 0
		"crew11": return crew >= 11
		"part": return part != "auto" or road.size() > 0
		"page": return patterns[0] != "" or road.size() > 0
		"sunday": return road.size() > 0
		"rebuild": return r.renewals > 0
	return true


## Some steps wait for their moment, and are passed over until then.
func goal_open(id: String) -> bool:
	match id:
		"rebuild": return rules.can_renew()
		"page": return not page().get("options", []).is_empty()
		"shift": return rules.charges >= 1.0 and crew > 0
		"part": return crew >= 9
	return true


## What to do about it, in words that follow what you have done so far.
func goal_help(g: Dictionary) -> String:
	match g.id:
		"stone": return first.ui.stone % mini(clicks, 10)
		"pick": if not rules.can_afford(0, 1): return first.ui.pick % price(rules.price(0))
		"crew": var left := ARRIVE[0] - upgrades(); return first.ui.crew % left if left > 0 else first.ui.crew_near
	return g.help % [Rules.DOUBLE_EVERY, Rules.DOUBLE_EVERY] if g.help.contains("%d") else g.help


## How far along it is, from 0 to 1.
func goal_share(id: String) -> float:
	var r := rules
	match id:
		"stone": return clicks / 10.0
		"pick": return r.bank / r.price(0)
		"pick5": return (r.lv[0] - 1) / 4.0
		"cart": return r.bank / r.price(1)
		"cart5": return r.lv[1] / 5.0
		"saw": return r.bank / r.price(2)
		"bench": return r.bank / r.price(3)
		"kiln": return r.bank / r.price(4)
		"crane": return r.bank / r.price(5)
		"double": return Array(r.lv).max() / float(Rules.DOUBLE_EVERY)
		"crew4": return crew / 4.0
		"crew11": return crew / 11.0
		"sunday": return week_done()
		"rebuild": return float(r.insight_total()) / Rules.FIRST_INSIGHT
	return 0.0


## The step to show now: the first one not yet met whose moment has come.
func goal_now() -> Dictionary:
	for g: Dictionary in first.goals: if g.id not in met and goal_open(g.id): return g
	return {}


## Ticks off what has been done, in whatever order you did it. Says which one you were on, if that was it.
func goal_step() -> Dictionary:
	var on := goal_now(); var out := {}
	for g: Dictionary in first.goals:
		if g.id not in met and goal_done(g.id): met.append(g.id); if g.id == on.get("id", ""): out = g
	return out


## Today, counted in local days, and the day of the week (0 is Sunday).
func today() -> int: return int(floorf((now() + float(Time.get_time_zone_from_system().bias) * 60.0) / 86400.0))
func weekday() -> int: return posmod(today() + 4, 7)


## Something this person has not told you yet, or nothing. One a day each, and nobody speaks of somebody who is not here.
func news(name_: String) -> Dictionary:
	var t: Dictionary = talk.talk.get(name_, {}); if t.is_empty() or int(heard_on.get(name_, -1)) == today(): return {}
	var day := today()
	var sunday := int(floorf((week_end + float(Time.get_time_zone_from_system().bias) * 60.0) / 86400.0))        # the first week can be a long one
	if weekday() == 6 and sunday == day + 1 and _all_here(t.sunday) and "eve%d %s" % [week_n, name_] not in told: return {id = "eve%d %s" % [week_n, name_], says = t.sunday}
	if weekday() == 1 and road.size() > 0 and _all_here(t.after) and "after%d %s" % [week_n, name_] not in told: return {id = "after%d %s" % [week_n, name_], says = t.after}
	var n := int(heard.get(name_, 0)); var remarks: Array = talk.player[me.trade].remark
	for i in 3: if made and remarks[i].who == name_ and n > i and "remark%d" % i not in told: return {id = "remark%d" % i, says = remarks[i].says}
	if n >= t.lines.size() or not _all_here(t.lines[n]) or (n >= 10 and road.size() < 3): return {}        # three stories of five; the last is about what they hope for
	if heard_on.has(name_) and day - int(heard_on[name_]) in range(0, [1, 2, 3][mini(n / 5, 2)] if n % 5 > 0 else 1): return {}        # a line a day at first, later every second or third day
	return {id = "", says = t.lines[n]}


func _all_here(s: String) -> bool:
	for i in range(crew, 11): if s.contains(str(content.company[i].name).split(" ")[0]): return false
	return true


## They speak: something new if there is anything, and otherwise one of the things they always say.
func listen(name_: String) -> String:
	var w := news(name_)
	if w.is_empty(): var t: Dictionary = talk.talk.get(name_, {}); return "" if t.is_empty() else _small_talk(t)
	heard_on[name_] = today()
	if w.id == "": heard[name_] = int(heard.get(name_, 0)) + 1
	else: told.append(w.id)
	return w.says


## What they always say, or a word about the evening that fits the time of year.
func _small_talk(t: Dictionary) -> String:
	var month: int = Time.get_datetime_dict_from_unix_time(int(now())).month; var sky: Array = talk.get("weather", []).filter(func(w: Dictionary) -> bool: return w.month.any(func(m: Variant) -> bool: return int(m) == month))
	if not sky.is_empty() and randf() < 0.25: return sky[randi() % sky.size()].says
	return t.idle[randi() % t.idle.size()]


## A moment somebody remarks on, once ever. Empty if it has been said or they are not here yet.
func moment(id: String) -> Dictionary:
	if settings.solo or id in told: return {}
	var f: Dictionary = talk.firsts[id]
	for i in crew: if content.company[i].name == f.who: told.append(id); return {i = i + 1, says = f.says}
	return {}


## When a practice member opens their game between two moments. The same every time it is asked.
func visits(i: int, a: float, b: float) -> Array[float]:
	var out: Array[float] = []; var kind: String = content.company[i].kind
	var bias := float(Time.get_time_zone_from_system().bias) * 60.0; var day := floorf((a + bias) / 86400.0)
	while day * 86400.0 - bias < b:
		if _roll(i, day, 0.0) < float(SHOW[kind]):
			for h: int in HOURS[kind]:
				var t := day * 86400.0 - bias + (h + _roll(i, day, h + 1.0)) * 3600.0
				if t > a and t <= b: out.append(t)
		day += 1.0
	return out


func _roll(i: int, day: float, salt: float) -> float: return absf(float(hash("%d/%d/%d" % [i, int(day), int(salt)]) % 100003)) / 100003.0


## Hours a member has given this week. Time, never power, and at most 24 between visits.
func effort_of(i: int, upto: float) -> float:
	if i == 0: return rules.effort_week
	if settings.solo: return 0.0
	var key := Vector3i(i, week_n, int(upto / 60.0))
	if _efforts.has(key): return _efforts[key]
	if _efforts.size() > 200: _efforts.clear()
	var prev := maxf(started, week_start - 86400.0); var sum := 0.0; var times := visits(i - 1, prev, upto); times.append(upto)
	for t in times: sum += maxf(0.0, minf(t, prev + 86400.0) - maxf(prev, week_start)); prev = t
	_efforts[key] = sum / 3600.0; return sum / 3600.0


func week_done(t := -1.0) -> float: return clampf(((last_seen if t < 0 else t) - week_start) / maxf(1.0, week_end - week_start), 0, 1)


## Effort so far, with each helper keeping pace through the week.
func effort_now() -> float:
	var f := week_done(); var sum := 0.0
	for i in 12: sum += maxf(40.0 * f, effort_of(i, last_seen))
	return sum


func part_of(i: int) -> String:
	if i == 0: return part if part != "auto" else favourite(false)
	return PARTS[int(_roll(i, week_n, 99.0) * 2.999)]


func part_hours(with_me := true) -> Dictionary:
	var out := {walls = 0.0, gate = 0.0, beacon = 0.0}
	for i in range(1, 12): out[part_of(i)] += maxf(40.0 * week_done(), effort_of(i, last_seen))
	if with_me: out[part_of(0)] += rules.effort_week
	return out


func favourite(with_me := true) -> String:
	var h := part_hours(with_me); var best := "walls"
	for p in PARTS: if h[p] > h[best]: best = p
	return best


# ---- time
# One function moves the game forward, whether it is open, shut, asleep or being skipped ahead.
# Everything is measured from the last time the player touched the game, so it never matters how the time was sliced.

func advance(t: float) -> Dictionary:
	var rep := {hours = 0.0, supplies = 0.0, shifts = {}, count = 0, weeks = []}
	_check_timezone()
	if t < last_seen - 1.0:                                    # the PC's clock was put back: carry on from there
		last_seen = t; last_touch = minf(last_touch, t); visited = minf(visited, t); crew_at = minf(crew_at, t); return rep
	rep.hours = maxf(0.0, t - last_seen) / 3600.0
	while last_seen < t or week_end <= t:
		var stop := minf(t, week_end)
		if stop > last_seen: rep.supplies += _credit(last_seen, stop); last_seen = stop
		var ending := week_end <= t
		if ending or last_seen - visited > 60.0: _company_visits(maxf(last_seen, visited), rep)
		if not ending: break
		rep.weeks.append(settle())
	return rep


func _credit(a: float, b: float) -> float:
	var h0 := maxf(0.0, (a - last_touch) / 3600.0); var h1 := maxf(0.0, (b - last_touch) / 3600.0); var had := rules.life
	rules.earn((rules.counted_away_hours(h1) - rules.counted_away_hours(h0)) * 3600.0)
	for f in features: f.passed(b - a, a - last_touch < 300.0)
	rules.effort_week += minf(h1, 24.0) - minf(h0, 24.0); rules.charges += (b - a) / 14400.0
	return rules.life - had


## Shifts the others work in your yard. They wait, up to three hours' worth, until you next touch the game.
func _company_visits(upto: float, rep: Dictionary) -> void:
	var long := 40.0 if rules.twist == "gate" else 30.0
	if settings.solo:
		helper_shifts += (upto - visited) / 14400.0; var sent := floorf(helper_shifts + 1e-6); helper_shifts = maxf(0.0, helper_shifts - sent); rules.receive_shift(sent * long * Rules.HELPER_RALLY_SHARE)
	else:
		for i in 11:
			for v in visits(i, visited, upto):
				if rules.gifts >= Rules.RALLY_WAIT_CAP: break        # no room left, so do not claim they helped
				if _roll(i, floorf(v / 3600.0), 7.0) < minf(6.0, (v - _visit_before(i, v)) / 14400.0) / 11.0: rules.receive_shift(long); rep.shifts[i] = int(rep.shifts.get(i, 0)) + 1; rep.count += 1
	visited = upto


func _visit_before(i: int, v: float) -> float:
	var all := visits(i, v - 3 * 86400.0, v - 1.0); return maxf(all[-1] if all.size() > 0 else v - 3 * 86400.0, started)


## The player is here: bring everything up to date and collect the waiting shifts.
func visit() -> Dictionary:
	var rep := advance(now()); _company_visits(maxf(last_seen, visited), rep)
	var had := rules.life; rules.earn(rules.gifts * 3600.0); rules.gifts = 0.0; rep.supplies += rules.life - had
	last_touch = last_seen; return rep


func touch() -> void: visit()


## Keep Sunday at eight in the evening when the clocks change.
func _check_timezone() -> void:
	var bias := int(Time.get_time_zone_from_system().bias)
	if bias != sunday_bias: week_end += (sunday_bias - bias) * 60.0; sunday_bias = bias


func settle() -> Dictionary:
	rules.effort_week = snappedf(rules.effort_week, 0.000001); var efforts: Array = []
	for i in 12: efforts.append(effort_of(i, week_end))
	var stage := Rules.stage_for(Rules.crew_effort(efforts)); var pay := Rules.payout(rules.effort_week, stage)
	rules.twist = _favourite_at_end()
	var tools := rules.add_marks(int(pay.total))
	var w := {n = week_n, stage = stage, own = int(pay.own), shared = int(pay.shared), tools = tools, twist = rules.twist, solo = settings.solo}
	road.append(w)
	for f in features: f.week(w)
	if unseen < 0: unseen = road.size() - 1
	week_n += 1; week_start = week_end; week_end = next_sunday(week_start + 86400.0); rules.effort_week = 0.0
	return w


func _favourite_at_end() -> String:
	var h := {walls = 0.0, gate = 0.0, beacon = 0.0}
	for i in range(1, 12): h[part_of(i)] += maxf(40.0, effort_of(i, week_end))
	if part != "auto": h[part] += rules.effort_week
	var best := "walls"
	for p in PARTS: if h[p] > h[best]: best = p
	return best


## The town of a week. The road has twelve; after the last one the company walks it again and sees what became of everybody.
func week_info(n := -1) -> Dictionary:
	var w := week_n if n < 0 else n; var i := w % 12; var base: Dictionary = content.weeks[i]
	if w < 12 and patterns[i] == "": return base
	var key := "%d%s" % [mini(w, 24 + i), chosen(i)]
	if not _again.has(key):
		var t: Dictionary = story.towns[i]; var d := base.duplicate(); var name_ := str(base.tower).replace("The ", "the "); d.homecoming = t.home[chosen(i)] if w < 12 else (t[chosen(i)][2] if w < 24 else t.watch)
		if w >= 12: d.clue = t.watch if w < 24 else ""; d.title = (story.ui.return_trip if w < 24 else story.ui.watch) % name_
		_again[key] = d
	return _again[key]


# ---- the story

func chosen(i: int) -> String: return patterns[i] if patterns[i] != "" else "a"


## What one of the company has to say about week n: two days in they ask, three days later they tell you how it went.
func page_of(n: int, done: float) -> Dictionary:
	if n >= 24 or done < 2.0 / 7.0: return {}
	var t: Dictionary = story.towns[n % 12]; var late := done >= 5.0 / 7.0
	if n >= 12: return {id = 2 * n + int(late), n = n, who = t.maker, says = t.back[0], options = [], reply = t.back[1] if late else ""}
	var told := late and patterns[n] != ""        # nobody reports back on a choice you have not made
	return {id = 2 * n + int(told), n = n, who = t.maker, says = t.ask, options = [] if told else [t.a[0], t.b[0]], pick = patterns[n], reply = t[chosen(n)][1] if told else ""}
func page() -> Dictionary: return page_of(week_n, week_done())
func unread() -> bool: var p := page(); return not p.is_empty() and int(p.id) > page_seen


## The small thing that happens when a station is first built. Empty if you have seen it.
func discover(k: int) -> String:
	if k <= yard_high or k >= story.yard.size(): return ""
	yard_high = k; return story.yard[k]


## Send every waiting shift. Practice members do the same for you.
func take_shifts() -> Dictionary:
	var got := rules.use_charges(); shifts_worked += int(got.count)
	if got.count > 0: for f in features: f.shifts(int(got.count))
	return got


# ---- saving

## False if anything went wrong. The old file is then still there.
func save() -> bool:
	var d := {version = 1, rules = rules.to_dict(), started = started, last_seen = last_seen, last_touch = last_touch, week_n = week_n, week_start = week_start, week_end = week_end, part = part, road = road, unseen = unseen, settings = settings, skip = skip, clicks = clicks, visited = visited, helper_shifts = helper_shifts, sunday_bias = sunday_bias, patterns = patterns, page_seen = page_seen, page_shown = page_shown, yard_high = yard_high, me = me, made = made, crew = crew, crew_at = crew_at, met = met, heard = heard, heard_on = heard_on, told = told, shifts_worked = shifts_worked, play = {}}
	for f in features: d.play[f.id()] = f.to_dict()
	# Write a new file, read it back, keep the last good one as a backup, and only then swap.
	var tmp := path + ".tmp"; var text := JSON.stringify(d, "", true, true); var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null: push_warning("Could not save: %s" % error_string(FileAccess.get_open_error())); return false
	f.store_string(text); f.close()
	if FileAccess.get_file_as_string(tmp) != text: push_warning("Could not save: the file came out incomplete"); return false
	if primary_ok and DirAccess.copy_absolute(path, path + ".bak") != OK: push_warning("Could not keep a backup"); return false
	primary_ok = false
	if DirAccess.rename_absolute(tmp, path) != OK: push_warning("Could not replace the save"); return false
	primary_ok = true; return true


func load_save() -> bool:
	for p: String in [path, path + ".bak"]:
		if not FileAccess.file_exists(p): continue
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(p)) != OK or not (j.data is Dictionary): continue
		var d: Dictionary = j.data
		if not d.get("rules") is Dictionary or not d.has("week_end") or not d.rules.get("lv") is Array or d.rules.lv.size() != Rules.STATIONS: continue
		if ["bank", "life", "effort_week", "marks", "tools"].any(func(k: String) -> bool: return _n(d.rules, k, -1.0) < 0.0): continue
		rules.from_dict(d.rules)
		started = _n(d, "started", now()); last_seen = _n(d, "last_seen", now()); last_touch = _n(d, "last_touch", last_seen); skip = maxf(0.0, _n(d, "skip", 0.0)); clicks = int(_n(d, "clicks", 0))
		week_n = maxi(0, int(_n(d, "week_n", 0))); week_start = _n(d, "week_start", now()); week_end = _n(d, "week_end", next_sunday(now()))
		if week_end <= week_start or week_end - week_start > 10 * 86400.0 or week_end - now() > 10 * 86400.0: week_start = now(); week_end = next_sunday(now())
		part = str(d.get("part", "auto")); if part != "auto" and part not in PARTS: part = "auto"
		road.clear()
		if d.get("road") is Array:
			for w: Variant in d.road:
				if w is Dictionary: road.append({n = int(_n(w, "n", 0)), stage = clampi(int(_n(w, "stage", 1)), 0, 10), own = int(_n(w, "own", 0)), shared = int(_n(w, "shared", 0)), tools = int(_n(w, "tools", 0)), twist = str(w.get("twist", "")), solo = bool(w.get("solo", false))})
		unseen = int(_n(d, "unseen", -1)); if unseen >= road.size(): unseen = -1
		if d.get("settings") is Dictionary:
			for k: String in settings:
				if d.settings.has(k):
					var v: Variant = d.settings[k]
					if settings[k] is bool and v is bool: settings[k] = v
					elif settings[k] is int and (v is float or v is int): settings[k] = int(v)
		patterns.fill("")
		if d.get("patterns") is Array: for i in mini(12, d.patterns.size()): patterns[i] = str(d.patterns[i]) if str(d.patterns[i]) in ["a", "b"] else ""
		page_seen = int(_n(d, "page_seen", -1)); page_shown = int(_n(d, "page_shown", -1)); yard_high = clampi(int(_n(d, "yard_high", rules.best if rules.best > 0 or rules.lv[0] > 1 or rules.renewals > 0 else -1)), -1, Rules.STATIONS - 1)
		visited = _n(d, "visited", last_seen); helper_shifts = clampf(_n(d, "helper_shifts", 0.0), 0, 1); sunday_bias = int(_n(d, "sunday_bias", sunday_bias)); primary_ok = p == path
		made = d.get("made") is bool and d.made; crew = clampi(int(_n(d, "crew", 11 if now() - started > 45.0 else 0)), 0, 11); crew_at = _n(d, "crew_at", started); met.clear(); shifts_worked = int(_n(d, "shifts_worked", 0))
		if d.get("met") is Array: for id: Variant in d.met: if id is String: met.append(id)
		if d.get("told") is Array: for id: Variant in d.told: if id is String: told.append(id)
		for q: Array in [["heard", heard], ["heard_on", heard_on]]:
			if d.get(q[0]) is Dictionary: for k: String in talk.talk: if d[q[0]].has(k): q[1][k] = clampi(int(_n(d[q[0]], k, 0)), 0, 1000000)
		if d.get("me") is Dictionary:
			for k: String in me: if d.me.has(k): me[k] = str(d.me[k]).left(24) if me[k] is String else int(_n(d.me, k, 0))
			for q: Array in [["trade", 5], ["skin", Pal.SKINS.size() - 1], ["hair", 6], ["tint", Pal.HAIRS.size() - 1], ["hat", 4], ["beard", 2], ["cloak", 11], ["flame", 11]]: me[q[0]] = clampi(me[q[0]], 0, q[1])
		var play: Dictionary = d.play if d.get("play") is Dictionary else {}
		for f in features: f.from_dict(play[f.id()] if play.get(f.id()) is Dictionary else {})
		boosts(); loaded = true; return true
	return false


static func _n(d: Dictionary, k: String, other: float) -> float:
	var v: Variant = d.get(k, other); return float(v) if (v is float or v is int) and is_finite(float(v)) else other


# ---- words and numbers

## Prices round up, so a button never claims less than it takes.
static func price(x: float) -> String: return "%d" % ceili(x) if x < 1000.0 else fmt(x)

static func fmt(x: float) -> String:
	if x < 10.0: return "%.1f" % x if fmod(x, 1.0) > 0.05 else "%d" % int(x)
	if x < 1000.0: return "%d" % int(x)
	var e := int(floorf(log(x) / log(1000.0) + 1e-9)); var names := ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]
	if e < names.size():
		var v := x / pow(1000.0, e)
		return ("%.2f" if v < 10 else ("%.1f" if v < 100 else "%.0f")) % v + " " + names[e]
	var p := int(floorf(log(x) / log(10.0) + 1e-9)); return "%.2fe%d" % [x / pow(10.0, p), p]


static func span(s: float) -> String:
	s = maxf(0, s); var d := int(s / 86400); var h := int(s / 3600) % 24; var m := int(s / 60) % 60
	if d > 0: return "%dd %dh" % [d, h]
	if h > 0: return "%dh %02dm" % [h, m]
	return "%dm %02ds" % [m, int(s) % 60] if m > 0 else "%ds" % int(s)
