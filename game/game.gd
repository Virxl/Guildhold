class_name Game extends RefCounted
## The player's whole game: the hideout (Rules), the gang, the story, and the save file. The raids are in play/raid.gd.

const SAVE := "user://save.json"
var rules := Rules.new()
var content: Dictionary
var path := SAVE
var skip := 0.0                 # playtest tool: seconds the clock has been pushed forward
var started := 0.0              # first ever launch
var last_seen := 0.0
var last_touch := 0.0
var week_n := 0                 # the next raid nobody has done yet, counted from 0. Everything before it has at least one star
var road: Array = []            # every raid done, in order: {n, star, cash, bags, at}
var unseen := -1                # index in road of a raid whose scene has not been watched to the end
var primary_ok := false         # the main save file is known to be good
var loaded := false             # there was a yard to come back to
var clicks := 0
# the story: see story.json
var story: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://story.json"))
var patterns: Array[String] = []    # for each town, the design you chose: "a", "b" or "" for not yet
var page_seen := -1                 # the last page read in the company panel
var page_shown := -1                # the last page mentioned when you came back
var yard_high := -1                 # the furthest station whose small discovery you have seen
var _again := {}
# who you are, and how far the first hours have got: see first.json
var first: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://first.json"))
var me := {name = "", company = "", role = 0, skin = 1, hair = 1, tint = 1, hat = 0, beard = 0, cloak = 0, flame = 0}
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
var settings := {size = 1, fps = 30, motion = true, top = true, screen = -1, folded = false, strip = false, full = false, win_fps = 60, win_w = 0, win_h = 0, maxed = false, music = 2, sounds = 2, hush = true}


# what sits on top of the yard: see play/feature.gd
const FEATURES: Array[String] = ["improve", "crew", "orders", "perks", "events", "raid", "goals", "clicks", "hall"]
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


## Every purchase of the player goes through this one, and every prestige through the one below, so that the features hear of it.
func buy(k: int, n: int) -> bool:
	if not rules.buy(k, n): return false
	for f in features: f.bought(k, n)
	return true


# ---- prestige. It asks for boss stars and for nothing else, so it cannot be repeated without new ones. See STARS_FOR in rules.gd

func stars_won() -> int: return (feature("raid") as Raid).all_stars()
## The stars the next rank asks for, -1 when you have them all.
func prestige_need() -> int: return Rules.STARS_FOR[rules.rank] if rules.rank < Rules.STARS_FOR.size() else -1
func can_prestige() -> bool: return Rules.rank_for(stars_won()) > rules.rank
## What the next prestige gives. Whoever has the stars for several ranks gets them all at once, so waiting costs nothing and gains nothing.
func prestige_gain() -> Dictionary:
	var to := clampi(maxi(Rules.rank_for(stars_won()), rules.rank + 1), 1, Rules.STARS_FOR.size()); var p: Perks = feature("perks"); var steps := maxi(0, to - rules.rank)
	return {times = pow(Rules.PRESTIGE_TIMES, steps), points = steps * int(p.data.points), rank = to, unlock = str(p.data.ranks[to - 1].unlock)}
func prestige() -> bool:
	if not can_prestige(): return false
	var to: int = prestige_gain().rank; (feature("perks") as Perks).apply(rules, to); rules.prestige(to)
	for f in features: f.rebuilt()
	boosts(); return true


# ---- the three classes. Each is a little better at one part of a raid and gives one small everyday bonus: see play/raid.gd

const GUN := 0
const SAFE := 1
const RIDER := 2
const OLD_TRADES: Array[int] = [GUN, RIDER, SAFE, GUN, RIDER, SAFE]        # gambler, rustler, prospector, bounty hunter, ranch hand, barkeeper
const CLICK := 0.006                # a click on the strongbox starts from $1 and this many seconds of income: see play/clicks.gd
const CLICKS := 12                  # this many clicks a second count, and no more

func role_name(i: int) -> String: return first.maker.classes[i].name
func set_role(i: int) -> void: me.role = clampi(i, 0, 2); boosts()
## How fast the next small job comes while you play. 1 is one every JOB_HERE seconds.
func job_speed() -> float: return (1.25 if made and me.role == RIDER else 1.0) * (1.0 + float(feature("perks").value("quick")) / 100.0)
## What an ordinary click earns. A lucky one earns more, see lucky.
func click_worth() -> float: var c: Clicks = feature("clicks"); return Rules._mul(c.base() * (2.0 if made and me.role == GUN else 1.0) * (1.0 + float(feature("perks").value("long")) / 100.0), c.factor())


var lucky := false                  # whether the last click was a lucky one
var _second := 0
var _clicked := 0
## One click on the strongbox. Says what it earned: nothing, if a machine is doing the clicking.
func click() -> float:
	var s := int(Time.get_ticks_msec() / 1000)
	if s != _second: _second = s; _clicked = 0
	_clicked += 1; lucky = false
	if _clicked > CLICKS: return 0.0
	return strike()
## The click itself, without the limit.
func strike() -> float:
	var c: Clicks = feature("clicks"); var x := click_worth(); lucky = c.roll() or (clicks % 10 == 9 and (feature("perks") as Perks).has("tenth"))
	if lucky: x = Rules._mul(x, c.pays())
	rules._credit(x); clicks += 1; return x


func now() -> float: return Time.get_unix_time_from_system() + skip


func start() -> void:
	if not load_save(): started = now(); last_seen = started; last_touch = started


# ---- the company

func members() -> Array:
	var out: Array = [{name = me.name if me.name != "" else "You", trade = role_name(me.role) if made else "", role = me.role, you = true, cloak = Pal.CLOAKS[me.cloak], flame = Pal.FLAMES[me.flame], look = {skin = me.skin, hair = me.hair, tint = me.tint, hat = me.hat, beard = me.beard, role = me.role}}]
	for i in 11:
		var c: Dictionary = content.company[i]; var cloak_: Color = Pal.CLOAKS[0 if me.cloak == i + 1 else i + 1]; var fire_: Color = Pal.FLAMES[0 if me.flame == i + 1 else i + 1]        # nobody else wears your colours
		out.append({name = c.name, trade = c.trade, role = int(c.role), cloak = cloak_, flame = fire_})
	return out


## Everything as it is on the first day. Settings stay.
func reset() -> void:
	rules = Rules.new(); skip = 0.0; week_n = 0; road.clear(); unseen = -1; clicks = 0; patterns.fill(""); page_seen = -1; page_shown = -1; yard_high = -1; _again.clear(); crew = 0; met.clear(); heard.clear(); heard_on.clear(); told.clear(); shifts_worked = 0; me = {name = "", company = "", role = 0, skin = 1, hair = 1, tint = 1, hat = 0, beard = 0, cloak = 0, flame = 0}; made = false; loaded = false
	for f in features: f.reset()
	boosts(); started = now(); last_seen = started; last_touch = started; crew_at = started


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
	if road.size() > 0 or rules.begun_again(): return away or now() - crew_at >= RAIDED_GAP        # everybody has heard of you by now
	if now() - crew_at > 20 * 3600.0: return true        # word gets round, even if you only look in once a day
	return (away or now() - crew_at >= ARRIVE_GAP) and upgrades() >= ARRIVE[crew]


const ARRIVE_GAP := 38.0
const RAIDED_GAP := 480.0
const ARRIVE: Array[int] = [5, 8, 11, 14, 17, 21, 25, 29, 33, 37, 41]       # upgrades made before each of the eleven comes
func upgrades() -> int: return levels() - (Rules.STATIONS - Array(rules.lv).count(0))


func _crowbar() -> int: return (feature("clicks") as Clicks).level("crowbar")


## Has this step of the first hours been done?
func goal_done(id: String) -> bool:
	var r := rules; var raid: Raid = feature("raid")
	if road.size() > 0: return true        # whoever has done a raid knows the way
	match id:
		"stone": return clicks >= 10 or r.lv[0] > 1 or r.best > 0 or _crowbar() > 0
		"pick": return _crowbar() > 0 or r.best > 0        # an older save may have businesses and no crowbar
		"pick5": return r.lv[0] >= 5 or r.best > 0
		"cart": return r.best >= 1
		"crew": return crew >= 1
		"saw": return r.best >= 2
		"shift": return shifts_worked > 0
		"gang": return crew >= Raid.FROM_CREW
		"prep": return raid.lv[0] > 0 or raid.lv[1] > 0 or raid.lv[2] > 0
	return true


## Some steps wait for their moment, and are passed over until then.
func goal_open(id: String) -> bool:
	match id:
		"shift": return rules.charges >= 1.0 and crew > 0
		"prep": return feature("raid").open()
	return true


## What to do about it, in words that follow what you have done so far.
func goal_help(g: Dictionary) -> String:
	match g.id:
		"stone": return Hud.words.goals.stone % mini(clicks, 10)
		"pick": var c: Clicks = feature("clicks"); if not c.can_buy("crowbar"): return Hud.words.goals.pick % Kit.cost(c.price("crowbar"))
		"crew", "gang": var left := ARRIVE[mini(crew, 10)] - upgrades(); return Hud.words.goals.people % left if left > 0 else Hud.words.goals.near
	return g.help


## How far along it is, from 0 to 1.
func goal_share(id: String) -> float:
	var r := rules
	match id:
		"stone": return clicks / 10.0
		"pick": return r.bank / (feature("clicks") as Clicks).price("crowbar")
		"pick5": return (r.lv[0] - 1) / 4.0
		"cart": return r.bank / r.price(1)
		"crew": return upgrades() / float(ARRIVE[0])
		"gang": return upgrades() / float(ARRIVE[Raid.FROM_CREW - 1])
		"saw": return r.bank / r.price(2)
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


## Today, counted in local days.
func today() -> int: return int(floorf((now() + float(Time.get_time_zone_from_system().bias) * 60.0) / 86400.0))


## Something this person has not told you yet, or nothing. One a day each, and nobody speaks of somebody who is not here.
func news(name_: String) -> Dictionary:
	var t: Dictionary = talk.talk.get(name_, {}); if t.is_empty() or int(heard_on.get(name_, -1)) == today(): return {}
	var day := today()
	if feature("raid").share(week_n) >= 0.7 and _all_here(t.before) and "eve%d %s" % [week_n, name_] not in told: return {id = "eve%d %s" % [week_n, name_], says = t.before}
	if road.size() > 0 and now() - float(road[-1].at) < 20 * 3600.0 and _all_here(t.after) and "after%d %s" % [road.size(), name_] not in told: return {id = "after%d %s" % [road.size(), name_], says = t.after}
	var n := int(heard.get(name_, 0)); var remarks: Array = talk.player[me.role].remark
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
	if id in told: return {}
	var f: Dictionary = talk.firsts[id]
	for i in crew: if content.company[i].name == f.who: told.append(id); return {i = i + 1, says = f.says}
	return {}


# ---- time
# One function moves the game forward, whether it is open, shut, asleep or being skipped ahead.
# Everything is measured from the last time the player touched the game, so it never matters how the time was sliced.

func advance(t: float) -> Dictionary:
	var rep := {hours = 0.0, supplies = 0.0}
	if t < last_seen - 1.0:                                    # the PC's clock was put back: carry on from there
		last_seen = t; last_touch = minf(last_touch, t); crew_at = minf(crew_at, t); return rep
	rep.hours = maxf(0.0, t - last_seen) / 3600.0
	while last_seen < t:
		var stop := minf(t, last_seen + 7 * 86400.0); rep.supplies += _earn(last_seen, stop); last_seen = stop
	return rep


const HERE := 300.0        # you count as playing until this long after your last click

func _earn(a: float, b: float) -> float:
	var h0 := maxf(0.0, a - last_touch); var h1 := maxf(0.0, b - last_touch); var had := rules.life
	rules.earn((rules.counted_away_hours(h1 / 3600.0) - rules.counted_away_hours(h0 / 3600.0)) * 3600.0)
	for f in features: f.passed(b - a, h0 < HERE)
	var here := minf(h1, HERE) - minf(h0, HERE); rules.charges += here * job_speed() / Rules.JOB_HERE + (h1 - h0 - here) / Rules.JOB_AWAY
	return rules.life - had


## The player is here: bring everything up to date.
func visit() -> Dictionary: var rep := advance(now()); last_touch = last_seen; return rep


func touch() -> void: visit()


## What there is to know about raid n. There are twelve; after the last one they come round again, better guarded, and you see what became of everybody.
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


## What one of the gang has to say about raid n: they ask when you have begun to get ready, and later they tell you how it went.
func page_of(n: int, done: float) -> Dictionary:
	if n >= 24 or done < 2.0 / 7.0: return {}
	var t: Dictionary = story.towns[n % 12]; var late := done >= 5.0 / 7.0
	if n >= 12: return {id = 2 * n + int(late), n = n, who = t.maker, says = t.back[0], options = [], reply = t.back[1] if late else ""}
	var told := late and patterns[n] != ""        # nobody reports back on a choice you have not made
	return {id = 2 * n + int(told), n = n, who = t.maker, says = t.ask, options = [] if told else [t.a[0], t.b[0]], pick = patterns[n], reply = t[chosen(n)][1] if told else ""}
func page() -> Dictionary: return page_of(week_n, feature("raid").share(week_n))
func unread() -> bool: var p := page(); return not p.is_empty() and int(p.id) > page_seen


## The small thing that happens when a station is first built. Empty if you have seen it.
func discover(k: int) -> String:
	if k <= yard_high or k >= story.yard.size(): return ""
	yard_high = k; return story.yard[k]


## Do every small job that is waiting.
func take_shifts() -> Dictionary:
	var got := rules.use_charges(); shifts_worked += int(got.count)
	if got.count > 0: for f in features: f.shifts(int(got.count))
	return got


# ---- saving

## False if anything went wrong. The old file is then still there.
func save() -> bool:
	var d := {version = 1, rules = rules.to_dict(), started = started, last_seen = last_seen, last_touch = last_touch, week_n = week_n, week_end = last_seen, road = road, unseen = unseen, settings = settings, skip = skip, clicks = clicks, patterns = patterns, page_seen = page_seen, page_shown = page_shown, yard_high = yard_high, me = me, made = made, crew = crew, crew_at = crew_at, met = met, heard = heard, heard_on = heard_on, told = told, shifts_worked = shifts_worked, play = {}}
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
		if not d.get("rules") is Dictionary or not d.rules.get("lv") is Array or d.rules.lv.size() != Rules.STATIONS: continue
		if ["bank", "life", "tools"].any(func(k: String) -> bool: return _n(d.rules, k, -1.0) < 0.0): continue
		rules.from_dict(d.rules)
		started = _n(d, "started", now()); last_seen = _n(d, "last_seen", now()); last_touch = _n(d, "last_touch", last_seen); skip = maxf(0.0, _n(d, "skip", 0.0)); clicks = int(_n(d, "clicks", 0))
		week_n = maxi(0, int(_n(d, "week_n", 0))); road.clear()
		if d.get("road") is Array:        # a job from before the raids had stars counts as the first one
			for w: Variant in d.road: if w is Dictionary: road.append({n = maxi(0, int(_n(w, "n", 0))), star = clampi(int(_n(w, "star", 1)), 1, Raid.STARS), cash = maxf(0.0, _n(w, "cash", 0.0)), bags = clampi(int(_n(w, "bags", 0)), 0, Raid.BAGS), at = _n(w, "at", started)})
		unseen = int(_n(d, "unseen", -1)); if unseen >= road.size(): unseen = -1
		if d.get("settings") is Dictionary:
			for k: String in settings:
				if d.settings.has(k):
					var v: Variant = d.settings[k]
					if settings[k] is bool and v is bool: settings[k] = v
					elif settings[k] is int and (v is float or v is int): settings[k] = int(v)
		patterns.fill("")
		if d.get("patterns") is Array: for i in mini(12, d.patterns.size()): patterns[i] = str(d.patterns[i]) if str(d.patterns[i]) in ["a", "b"] else ""
		page_seen = int(_n(d, "page_seen", -1)); page_shown = int(_n(d, "page_shown", -1)); yard_high = clampi(int(_n(d, "yard_high", rules.best if rules.best > 0 or rules.lv[0] > 1 or rules.begun_again() else -1)), -1, Rules.STATIONS - 1)
		primary_ok = p == path
		made = d.get("made") is bool and d.made; crew = clampi(int(_n(d, "crew", 11 if now() - started > 45.0 else 0)), 0, 11); crew_at = _n(d, "crew_at", started); met.clear(); shifts_worked = int(_n(d, "shifts_worked", 0))
		if d.get("met") is Array: for id: Variant in d.met: if id is String: met.append(id)
		if d.get("told") is Array: for id: Variant in d.told: if id is String: told.append(id)
		for q: Array in [["heard", heard], ["heard_on", heard_on]]:
			if d.get(q[0]) is Dictionary: for k: String in talk.talk: if d[q[0]].has(k): q[1][k] = clampi(int(_n(d[q[0]], k, 0)), 0, 1000000)
		if d.get("me") is Dictionary:
			for k: String in me: if d.me.has(k): me[k] = str(d.me[k]).left(24) if me[k] is String else int(_n(d.me, k, 0))
			if not d.me.has("role"): me.role = OLD_TRADES[clampi(int(_n(d.me, "trade", 0)), 0, 5)]
			for q: Array in [["role", 2], ["skin", Pal.SKINS.size() - 1], ["hair", 6], ["tint", Pal.HAIRS.size() - 1], ["hat", 4], ["beard", 2], ["cloak", 11], ["flame", 11]]: me[q[0]] = clampi(me[q[0]], 0, q[1])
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
	var e := int(floorf(log(x) / log(1000.0) + 1e-9)); var names := ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc", "UDc", "DDc", "TDc", "QaDc", "QiDc", "SxDc", "SpDc", "OcDc", "NoDc", "Vg"]
	if e < names.size():
		var v := x / pow(1000.0, e)
		return ("%.2f" if v < 10 else ("%.1f" if v < 100 else "%.0f")) % v + " " + names[e]
	var p := int(floorf(log(x) / log(10.0) + 1e-9)); return "%.2fe%d" % [x / pow(10.0, p), p]


static func span(s: float) -> String:
	s = maxf(0, s); var d := int(s / 86400); var h := int(s / 3600) % 24; var m := int(s / 60) % 60
	if d > 0: return "%dd %dh" % [d, h]
	if h > 0: return "%dh %02dm" % [h, m]
	return "%dm %02ds" % [m, int(s) % 60] if m > 0 else "%ds" % int(s)
