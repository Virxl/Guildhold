class_name Game extends RefCounted
## The player's whole game: the town (Rules), who you are, and the save file. The raids are in play/raid.gd.

const SAVE := "user://save.json"
## Until 0.7 the saves were in a folder with the first name of the game. The first start under the new name copies them; the old ones stay where they are.
const OLD_DIR := "Godot/app_userdata/Twelve Fires"
static func bring_saves(from := OS.get_data_dir().path_join(OLD_DIR), to := "user://") -> int:
	var all: Array[String] = []; for f in ["save", "save_2", "save_3"]: for e in [".json", ".json.bak"]: all.append(f + e)
	if all.any(func(f: String) -> bool: return FileAccess.file_exists(to.path_join(f)) or FileAccess.file_exists(to.path_join(f + ".deleted"))): return 0
	var n := 0; for f in all: if FileAccess.file_exists(from.path_join(f)) and DirAccess.copy_absolute(from.path_join(f), ProjectSettings.globalize_path(to.path_join(f))) == OK: n += 1
	return n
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
var yard_high := -1                 # the furthest business there has been
# who you are, and how far the first hours have got: see first.json
var first: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://first.json"))
var me := {name = "", company = "", role = 0, skin = 1, hair = 1, tint = 1, hat = 0, beard = 0, cloak = 0, flame = 0}
var made := false                   # you have made yourself
var shifts_worked := 0
var met: Array[String] = []         # the steps of the first hours you have done
var settings := {size = 1, fps = 30, motion = true, top = true, screen = -1, folded = false, strip = false, full = false, win_fps = 60, win_w = 0, win_h = 0, maxed = false, volume = 100, music_vol = 100, sound_vol = 100, updates = true, mute = false, click_sound = true, hush = true, ui = 1, shake = true, floats = true, notes = true, short = true, daytime = true, weather = true}


# what sits on top of the yard: see play/feature.gd
const FEATURES: Array[String] = ["improve", "crew", "orders", "perks", "events", "raid", "goals", "clicks", "hall", "guild", "armory", "collection", "pets"]
var features: Array[Feature] = []


func _init(c: Dictionary) -> void:
	content = c
	for f in FEATURES: if ResourceLoader.exists("res://play/%s.gd" % f): var x: Feature = load("res://play/%s.gd" % f).new(); x.game = self; features.append(x)
	for f in features: f.reset()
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


# ---- prestige. It asks for gold earned in all and for nothing else, so each rank comes once. See RANK_GOLD in rules.gd

## All the gold the next rank asks for, -1 when there is none left.
func prestige_need() -> float: return Rules.RANK_GOLD[rules.rank] if rules.rank < Rules.RANK_GOLD.size() else -1.0
func can_prestige() -> bool: return Rules.rank_for(rules.life) > rules.rank
## How near the next rank is, from 0 to 1. It goes by how often the gold has grown tenfold, as the gold itself does.
func prestige_share() -> float:
	if prestige_need() < 0.0: return 1.0
	var from := 1.0e4 if rules.rank == 0 else Rules.RANK_GOLD[rules.rank - 1]; return clampf(log(maxf(rules.life, 1.0) / from) / log(prestige_need() / from), 0.0, 1.0)
## What the next prestige gives. Whoever has the gold for several ranks gets them all at once, so waiting costs nothing and gains nothing.
func prestige_gain() -> Dictionary:
	var to := clampi(maxi(Rules.rank_for(rules.life), rules.rank + 1), 1, Rules.RANK_GOLD.size()); var p: Perks = feature("perks"); var steps := maxi(0, to - rules.rank)
	return {times = pow(Rules.PRESTIGE_TIMES, steps), points = steps * int(p.data.points), rank = to, unlock = str(p.data.ranks[to - 1].unlock)}
func prestige() -> bool:
	if not can_prestige(): return false
	(feature("guild") as Guild).collect()        # what waits is paid at the income it was earned with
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

## You, and then the others of your clan, ready for Kit.Face and Person. Real players only.
func members() -> Array:
	var out: Array = [{name = me.name if me.name != "" else "You", id = "", trade = role_name(me.role) if made else "", role = me.role, you = true, cloak = Pal.CLOAKS[me.cloak], flame = Pal.FLAMES[me.flame], look = {skin = me.skin, hair = me.hair, tint = me.tint, hat = me.hat, beard = me.beard, role = me.role, gear = (feature("armory") as Armory).gear()}}]        # gear is for drawing you, and stays here
	var guild := feature("guild") as Guild; if guild == null or not guild.has(): return out
	var all: Dictionary = guild.state().members
	for id: String in all: if id != guild.link.me: out.append(person(id, all[id]))
	return out
## How a member of the clan looks here, whatever the server says.
func person(id: String, m: Dictionary) -> Dictionary:
	var role_ := clampi(int(GuildState._n(m.get("role"))), 0, 2); var l: Dictionary = m.look if m.get("look") is Dictionary else {}; var of := func(k: String, most: int) -> int: return clampi(int(GuildState._n(l.get(k))), 0, most)
	return {name = str(m.name), id = id, trade = role_name(role_), role = role_, cloak = Pal.CLOAKS[of.call("cloak", 11)], flame = Pal.FLAMES[of.call("flame", 11)], look = {skin = of.call("skin", Pal.SKINS.size() - 1), hair = of.call("hair", 6), tint = of.call("tint", Pal.HAIRS.size() - 1), hat = of.call("hat", 4), beard = of.call("beard", 2), role = role_}}


## Everything as it is on the first day. Settings stay.
func reset() -> void:
	rules = Rules.new(); skip = 0.0; week_n = 0; road.clear(); unseen = -1; clicks = 0; yard_high = -1; met.clear(); shifts_worked = 0; me = {name = "", company = "", role = 0, skin = 1, hair = 1, tint = 1, hat = 0, beard = 0, cloak = 0, flame = 0}; made = false; loaded = false
	for f in features: f.reset()
	boosts(); started = now(); last_seen = started; last_touch = started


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


## Quests come once the town has begun to grow, and a clan a little later.
const QUESTS_FROM := 8
const CLAN_FROM := 15
var greeting := false                # the window that says what happened while you were away is open: nothing is collected behind it
func grown(n: int) -> bool: return upgrades() >= n or "grown" in met or road.size() > 0 or rules.begun_again() or rules.best >= 4
func quests_open() -> bool: return grown(QUESTS_FROM)
## Everything you have bought on the page Upgrades: new businesses, their levels, the Lockpick and Lucky clicks.
func upgrades() -> int: return levels() - 1 + _crowbar() + (feature("clicks") as Clicks).level("luck")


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
		"saw": return r.best >= 2
		"bakery": return r.best >= 3        # last in the list: it fills the time until the quests and the clan open
		"shift": return shifts_worked > 0
		"guild": return raid.phase() != "none"
		"raid": return raid.phase() in ["prepare", "fight"]
		"supply": return raid.phase() == "fight"
		"fight": return false
	return true


## Some steps wait for their moment, and are passed over until then.
func goal_open(id: String) -> bool:
	match id:
		"shift": return rules.charges >= 1.0 and quests_open()
		"guild": return feature("raid").open()
		"raid": var raid: Raid = feature("raid"); return raid.due() and raid.state().officer(raid.guild().link.me)        # nobody is told to start what they may not start
		"supply": return (feature("raid") as Raid).phase() == "prepare"
		"fight": return (feature("raid") as Raid).phase() == "fight"
	return true


## What to do about it, in words that follow what you have done so far.
func goal_title(g: Dictionary) -> String: return str(g.title).replace("{boss}", week_info((feature("raid") as Raid).target()).tower)
func goal_help(g: Dictionary) -> String:
	match g.id:
		"stone": return Hud.words.goals.stone % mini(clicks, 10)
		"pick": var c: Clicks = feature("clicks"); if not c.can_buy("crowbar"): return Hud.words.goals.pick % Kit.cost(c.price("crowbar"))
	return str(g.help).replace("{boss}", week_info((feature("raid") as Raid).target()).tower)


## Today, counted in local days.
func today() -> int: return int(floorf((now() + Time.get_time_zone_from_system().bias * 60.0) / 86400.0))


## How far along it is, from 0 to 1.
func goal_share(id: String) -> float:
	var r := rules
	match id:
		"stone": return clicks / 10.0
		"pick": return r.bank / (feature("clicks") as Clicks).price("crowbar")
		"pick5": return (r.lv[0] - 1) / 4.0
		"cart": return r.bank / r.price(1)
		"saw": return r.bank / r.price(2)
		"bakery": return r.bank / r.price(3) if r.best >= 2 else 0.0
		"supply", "fight": return (feature("raid") as Raid).share()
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



# ---- time
# One function moves the game forward, whether it is open, shut, asleep or being skipped ahead.
# Everything is measured from the last time the player touched the game, so it never matters how the time was sliced.

func advance(t: float) -> Dictionary:
	var rep := {hours = 0.0, supplies = 0.0}
	if t < last_seen - 1.0:                                    # the PC's clock was put back: carry on from there
		last_seen = t; last_touch = minf(last_touch, t); return rep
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


## What there is to know about boss n. There are twelve, and they come round again.
func week_info(n := -1) -> Dictionary: return content.weeks[(week_n if n < 0 else n) % content.weeks.size()]


## Do every small job that is waiting.
func take_shifts() -> Dictionary:
	var got := rules.use_charges(); shifts_worked += int(got.count)
	if got.count > 0: for f in features: f.shifts(int(got.count))
	return got


# ---- saving

## False if anything went wrong. The old file is then still there.
func save() -> bool:
	var d := {version = 1, rules = rules.to_dict(), started = started, last_seen = last_seen, last_touch = last_touch, week_n = week_n, week_end = last_seen, road = road, unseen = unseen, settings = settings, skip = skip, clicks = clicks, yard_high = yard_high, me = me, made = made, met = met, shifts_worked = shifts_worked, play = {}}
	for f in features: d.play[f.id()] = f.to_dict()
	# Write a new file, read it back, keep the last good one as a backup, and only then swap.
	var tmp := path + ".tmp"; var text := JSON.stringify(d, "", true, true); var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null: push_warning("Could not save: %s" % error_string(FileAccess.get_open_error())); return false
	f.store_string(text); f.close()
	if FileAccess.get_file_as_string(tmp) != text: push_warning("Could not save: the file came out incomplete"); return false
	if primary_ok and DirAccess.copy_absolute(path, path + ".bak") != OK: push_warning("Could not keep a backup"); return false
	primary_ok = false
	if DirAccess.rename_absolute(tmp, path) != OK: push_warning("Could not replace the save"); return false
	primary_ok = true; (feature("guild") as Guild).link.saved(); return true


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
			for w: Variant in d.road: if w is Dictionary: road.append({n = maxi(0, int(_n(w, "n", 0))), star = clampi(int(_n(w, "star", 1)), 1, 3), cash = maxf(0.0, _n(w, "cash", 0.0)), bags = clampi(int(_n(w, "bags", 0)), 0, Raid.BAGS), at = _n(w, "at", started), first = w.get("first") is bool and w.first, part = clampf(_n(w, "part", 1.0), 0.0, 1.0), drops = w.drops.filter(func(x: Variant) -> bool: return x is Dictionary and x.get("id") is String) if w.get("drops") is Array else []})
		unseen = int(_n(d, "unseen", -1)); if unseen >= road.size(): unseen = -1
		if d.get("settings") is Dictionary:
			for k: String in settings:
				if d.settings.has(k):
					var v: Variant = d.settings[k]
					if settings[k] is bool and v is bool: settings[k] = v
					elif settings[k] is int and (v is float or v is int): settings[k] = int(v)
			for q: Array in [["music", "music_vol"], ["sounds", "sound_vol"]]: if d.settings.has(q[0]) and not d.settings.has(q[1]): settings[q[1]] = [0, 55, 100][clampi(int(_n(d.settings, q[0], 2)), 0, 2)]        # before 0.10: off, quiet, full
		yard_high = clampi(int(_n(d, "yard_high", rules.best if rules.best > 0 or rules.lv[0] > 1 or rules.begun_again() else -1)), -1, Rules.STATIONS - 1)
		primary_ok = p == path
		made = d.get("made") is bool and d.made; met.clear(); shifts_worked = int(_n(d, "shifts_worked", 0))
		if d.get("met") is Array: for id: Variant in d.met: if id is String: met.append(id)
		if _n(d, "crew", 0) >= 3.0 and "grown" not in met: met.append("grown")        # before 0.7 this was how a guild opened
		if d.get("me") is Dictionary:
			for k: String in me: if d.me.has(k): me[k] = str(d.me[k]).left(24) if me[k] is String else int(_n(d.me, k, 0))
			if not d.me.has("role"): me.role = OLD_TRADES[clampi(int(_n(d.me, "trade", 0)), 0, 5)]
			for q: Array in [["role", 2], ["skin", Pal.SKINS.size() - 1], ["hair", 6], ["tint", Pal.HAIRS.size() - 1], ["hat", 4], ["beard", 2], ["cloak", 11], ["flame", 11]]: me[q[0]] = clampi(me[q[0]], 0, q[1])
		var play: Dictionary = d.play if d.get("play") is Dictionary else {}
		for f in features: f.from_dict(play[f.id()] if play.get(f.id()) is Dictionary else {})
		(feature("crew") as Crew).adopt(play.crew if play.get("crew") is Dictionary else {}, clampi(int(_n(d, "crew", 0.0 if play.has("crew") else 11.0)), 0, 11))
		if not play.get("guild") is Dictionary: (feature("guild") as Guild).adopt((feature("hall") as Hall).old, (feature("raid") as Raid).old_stars)
		boosts(); loaded = true; return true
	return false


static func _n(d: Dictionary, k: String, other: float) -> float:
	var v: Variant = d.get(k, other); return float(v) if (v is float or v is int) and is_finite(float(v)) else other


# ---- words and numbers

## Prices round up, so a button never claims less than it takes.
static func price(x: float) -> String: return "%d" % ceili(x) if x < 1000.0 else fmt(x)

static var short := true        # 1.50 M, or 1.50e6
static func fmt(x: float) -> String:
	if x < 10.0: return "%.1f" % x if fmod(x, 1.0) > 0.05 else "%d" % int(x)
	if x < 1000.0: return "%d" % int(x)
	if not short and x >= 1e6: var z := int(floorf(log(x) / log(10.0) + 1e-9)); return "%.2fe%d" % [x / pow(10.0, z), z]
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
