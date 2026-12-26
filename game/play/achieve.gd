class_name Achieve extends Feature
## Achievements: a fixed list in achieve.json. Each is one count of the game itself and how much of it is needed, so an old save has at once what it has already earned.
## Once earned it stays earned and is kept in the save. They pay nothing. Steam hears of them through steam/platform.gd; without Steam they are a page of the game: ui/achieve_page.gd.

signal earned(list: Array)           # new ones, never what an old save is credited with

const LOOK := 3.0                    # seconds between two looks
const KEPT := 200

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/achieve.json"))
static var ui: Dictionary = data.ui
static var all: Array = data.list
static var by_id: Dictionary = _by_id()
var have := {}                       # id: when. Ids of a newer version are kept too
var fresh := {}                      # the ones you have not looked at yet
var serial := 0
var _wait := 0.0
var opened := false                  # you opened a weekly chest. A clan also counts the steps that were done before you came, so it cannot say
var _credit := false                 # this save knew nothing of achievements


static func _by_id() -> Dictionary:
	var d := {}; for a: Dictionary in all: d[a.id] = a
	return d
func id() -> String: return "achieve"
func reset() -> void: have.clear(); fresh.clear(); serial += 1; _wait = 0.0; _credit = false; opened = false; var g: Guild = game.feature("guild"); if g and not g.news.is_connected(_heard): g.news.connect(_heard)
func _heard(what: String, _a: Variant) -> void: if what == "chest": opened = true
func to_dict() -> Dictionary: return {have = have, fresh = fresh.keys(), opened = opened}
func from_dict(d: Dictionary) -> void:
	reset(); opened = is_same(d.get("opened"), true); _credit = not d.get("have") is Dictionary; if _credit: return
	for k: Variant in d.have: if k is String and k.length() < 40 and have.size() < KEPT: have[k] = maxf(0.0, Game._n(d.have, k, 0.0))
	if d.get("fresh") is Array: for k: Variant in d.fresh: if k is String and have.has(k) and by_id.has(k): fresh[k] = true


func passed(s: float, _here: bool) -> void:
	_wait -= s; if _wait <= 0.0: _wait = LOOK; look()


## Whatever is reached and not yet kept is earned now.
func look() -> void:
	var out := []; for a: Dictionary in all: if not have.has(a.id) and now_(a) >= need(a): out.append(a)
	for a: Dictionary in out:
		have[a.id] = game.now(); if not _credit: fresh[a.id] = true
	if not out.is_empty():
		serial += 1; if not _credit: earned.emit(out)
	_credit = false; Platform.earned(have.keys().filter(func(k: String) -> bool: return by_id.has(k)))


func has(a: Dictionary) -> bool: return have.has(a.id)
func count() -> int: return all.filter(has).size()
func share(a: Dictionary) -> float: return 1.0 if has(a) else clampf(now_(a) / maxf(1.0, need(a)), 0.0, 1.0)
func need(a: Dictionary) -> float: return _tier(int(str(a.count).right(1))).size() if str(a.count).begins_with("tier") else float(a.need)
static func _tier(t: int) -> Array: return Armory.all.filter(func(x: Dictionary) -> bool: return int(x.tier) == t and not x.needs.is_empty())


## What an achievement counts, as it is at this moment. Where something can fall again, by a prestige or by leaving a clan, the highest it has been is taken from the goals and the collection log.
func now_(a: Dictionary) -> float:
	var goals: Goals = game.feature("goals"); var log_: Collection = game.feature("collection"); var gear: Armory = game.feature("armory"); var g: Guild = game.feature("guild")
	match a.count:
		"open", "level", "upgrades", "jobs", "clicks", "cash", "wins", "bosses": return goals.value(goals.track(a.count))
		"rank": return game.rules.rank
		"clan": return 1.0 if g.has() or not game.road.is_empty() or log_.have.keys().any(func(k: String) -> bool: return k.begins_with("level:") or k.begins_with("hall:")) else 0.0
		"clan_level": return maxf(g.state().level() if g.has() else 0, _kept(log_, "level:", int(a.need)))
		"hall":
			var least := 100; for k in GuildState.buildings(): least = mini(least, maxi(g.state().lv[k] if g.has() else 0, _kept(log_, "hall:%s@" % GuildState.data.buildings[k].id, int(a.need))))
			return least
		"chest": return 1.0 if opened or g.waiting.any(func(m: Dictionary) -> bool: return m.kind == "chest") else 0.0
		"crafted": return gear.own.keys().filter(func(x: String) -> bool: return gear.crafted(x)).size()
		"tier5", "tier8": return _tier(int(str(a.count).right(1))).filter(func(x: Dictionary) -> bool: return gear.owned(x.id)).size()
		"pets": return (game.feature("pets") as Pets).have.size()
		"log": return floorf(100.0 * log_.total_found() / maxf(1.0, log_.total()))
	return 0.0
static func _kept(log_: Collection, key: String, n: int) -> int: return n if log_.have.has(key + str(n)) else 0


## "12 of 100", or the day it was earned.
func progress(a: Dictionary) -> String:
	if has(a): return ui.earned_on % Time.get_date_string_from_unix_time(int(have[a.id]) + int(Time.get_time_zone_from_system().bias) * 60)
	if a.has("percent"): return ui.of % ["%d%%" % int(now_(a)), "%d%%" % int(a.need)]
	var say := func(x: float) -> String: return Goals.short(x) if a.count == "cash" else Goals.count(x)
	return ui.of % [say.call(minf(now_(a), need(a))), say.call(need(a))]
