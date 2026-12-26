extends SceneTree
## Achievements and the way to Steam: the list, what an old save gets, that nothing is lost or given twice, and Platform against a stand-in for the extension.
var bad := 0; var n := 0
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)

## Has the names of GodotSteam. The real one was not there to test with.
class Fake extends Object:
	var starts := true; var knows := true; var has := {}; var stored := 0; var called := 0; var id := -1; var set_ := 0
	func steamInitEx(app := 0, _embed := false) -> Dictionary: id = app; return {status = 0 if starts else 2, verbal = "Steam is not running"}
	func run_callbacks() -> void: called += 1
	func getAchievement(x: String) -> Dictionary: return {ret = knows, achieved = has.has(x)}
	func setAchievement(x: String) -> bool: has[x] = true; set_ += 1; return true
	func storeStats() -> bool: stored += 1; return works
	var works := true
class Older extends Fake:
	func steamInit() -> bool: return true

func fresh() -> Game: var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = "user://achieve.json"; g.start(); g.made = true; return g
func a(g: Game) -> Achieve: return g.feature("achieve")
func wipe() -> void: for e in ["", ".bak", ".tmp"]: if FileAccess.file_exists("user://achieve.json" + e): DirAccess.remove_absolute("user://achieve.json" + e)

## All sentences in a file, and only what somebody can read: no keys and no ids.
func says(x: Variant) -> Array: return (x.values() if x is Dictionary else x).reduce(func(a: Array, v: Variant) -> Array: return a + says(v), []) if x is Dictionary or x is Array else [x] if x is String and (x.contains(" ") or x != x.to_lower()) and x != x.to_upper() else []
func one_word() -> void:
	for f in ["content.json", "first.json", "guild/guild.json", "play/achieve.json", "play/collection.json", "play/perks.json", "play/raid.json", "ui/hud.json", "ui/shop.json"]: for x: String in says(JSON.parse_string(FileAccess.get_file_as_string("res://" + f))): ok(not x.to_lower().contains("clan"), "it is called guild: %s, %s" % [f, x])
func _init() -> void:
	wipe(); one_word(); var ids := {}; var words := " ".join(Achieve.all.map(func(x: Dictionary) -> String: return "%s %s" % [x.name, x.says])).to_lower()
	ok(Achieve.all.size() >= 25 and Achieve.all.size() <= 35, "25 to 35: %d" % Achieve.all.size())
	for x: Dictionary in Achieve.all: ids[x.id] = true; ok(str(x.name) != "" and str(x.says).ends_with(".") and str(x.id) == str(x.id).to_upper() and str(x.id).length() < 40, "words of " + x.id)
	ok(ids.size() == Achieve.all.size(), "every id once"); ok(not words.contains("clan") and not words.contains("star"), "the words of the game")

	# nothing at first, and each can be reached
	var g := fresh(); var f := a(g); var told := []; f.earned.connect(func(l: Array) -> void: told.append_array(l)); f.look(); ok(f.have.is_empty() and told.is_empty(), "a new game has none: %s" % [f.have.keys()])
	for x: Dictionary in Achieve.all: ok(f.need(x) >= 1.0 and f.now_(x) < f.need(x) and f.progress(x) != "", "%s is still ahead: %s" % [x.id, f.progress(x)])
	g.clicks = 1000; f.look(); ok(f.have.keys() == ["CLICKS_1000"] and told.size() == 1 and f.fresh.has("CLICKS_1000"), "1,000 clicks"); f.look(); ok(told.size() == 1, "told once")
	for k in Rules.STATIONS: g.rules.lv[k] = 60
	g.yard_high = 19; g.rules.life = 1e30; g.rules.rank = 8; g.shifts_worked = 1000; g.clicks = 10000; (g.feature("goals") as Goals).look(); f.look(); var goals: Goals = g.feature("goals"); goals.top.upgrades = 1000.0
	for i in 50: g.road.append({n = i, star = 1, cash = 0.0, bags = 0, at = 0.0, first = i < 12, part = 1.0, drops = []})
	var gear: Armory = g.feature("armory"); for x: Dictionary in Armory.all: gear.own[x.id] = true
	for p: Dictionary in Pets.all: (g.feature("pets") as Pets).have[p.id] = 0.0
	var log_: Collection = g.feature("collection"); log_.sets(); for k: String in log_._total: log_.have[k] = 1
	var clan: Guild = g.feature("guild"); clan.create("Iron Wolves", 1, 1); var s := clan.state(); ok(s.members.size() == 1, "alone in the guild"); f.look()
	ok(f.has(Achieve.by_id.CLAN) and not f.has(Achieve.by_id.WEEKLY_CHEST), "a guild of one"); s.chest.took[clan.link.me] = 3; f.look(); ok(not f.has(Achieve.by_id.WEEKLY_CHEST), "steps from before you came are no chest"); s.chest.took.erase(clan.link.me); s.members[clan.link.me].week_points = 9; s.chest.n = 5; ok(clan.act("chest").ok, "the chest opens"); f.look()
	var left: Array = Achieve.all.filter(func(x: Dictionary) -> bool: return not f.has(x)).map(func(x: Dictionary) -> String: return x.id); ok(left.is_empty(), "one player alone gets them all: %s" % [left])

	# kept, also after a prestige, without the clan, and by an id of a later version
	g.rules.lv.fill(0); g.rules.lv[0] = 1; clan.act("leave"); f.look(); ok(f.count() == Achieve.all.size(), "nothing is taken away"); f.have["LATER"] = 5.0; ok(g.save(), "saved"); var h := fresh(); ok(a(h).count() == f.count() and a(h).have.has("LATER") and h.loaded, "all there after loading")
	var many := [0]; a(h).earned.connect(func(_l: Array) -> void: many[0] += 1); a(h).look(); ok(many[0] == 0, "nothing is announced again")

	# a save from before there were achievements, and one that is damaged
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.path)); d.play.erase("achieve"); var put := func(x: Dictionary) -> Game: wipe(); var o := FileAccess.open("user://achieve.json", FileAccess.WRITE); o.store_string(JSON.stringify(x, "", true, true)); o.close(); return fresh()
	h = put.call(d); a(h).earned.connect(func(_l: Array) -> void: many[0] += 1); a(h).look(); ok(h.loaded and a(h).has(Achieve.by_id.RAIDS_50) and a(h).has(Achieve.by_id.CLAN) and a(h).has(Achieve.by_id.CLAN_LEVEL_15) and a(h).has(Achieve.by_id.CLAN_HALL_5) and many[0] == 0 and a(h).fresh.is_empty(), "an old save gets its credit quietly")
	for x: Variant in [[], 7, "x", {have = 3}, {"have": {"CLAN": "x", "1": null}, "fresh": 4}]: d.play.achieve = x; h = put.call(d); a(h).look(); ok(h.loaded and a(h).count() > 20, "damaged: %s" % [x])
	wipe()

	# without Steam nothing is there; with it each is told once
	ok(not Platform.begin(self) and Platform.one == null and not Platform.here() and Platform.said == "no extension", "no Steam: nothing is added"); Platform.earned(["CLAN"]); ok(Platform.sent.is_empty(), "and nothing is sent"); ok(Platform.app_id() == 0, "no number is made up")
	var fake := Fake.new(); ok(Platform._open(fake) == "" and fake.id == 0, "a start that works"); fake.starts = false; ok(Platform._open(fake).contains("not running"), "one that does not"); var none := Node.new(); ok(Platform._open(none) != "", "something else by that name"); none.free()
	fake.starts = true; Engine.register_singleton("Steam", fake); Platform.tried = false; ok(Platform.begin(self) and Platform.here(), "found at run time"); Platform.one._process(0.1); ok(fake.called == 1, "its callbacks run")
	fake.knows = false; Platform.earned(["CLAN"]); ok(Platform.sent.is_empty() and fake.stored == 0, "not before Steam knows the list"); fake.knows = true; fake.has["PETS_1"] = true; Platform.earned(["CLAN", "PETS_1", "RAIDS_1"]); ok(fake.has.size() == 3 and fake.set_ == 2 and fake.stored == 1, "told, and stored once"); Platform.earned(["CLAN", "PETS_1", "RAIDS_1"]); ok(fake.set_ == 2 and fake.stored == 1, "never twice")
	fake.works = false; Platform.earned(["CLAN", "CLICKS_1000"]); ok(Platform.unsent and fake.stored == 2, "Steam did not take it"); Platform.earned(["CLAN"]); ok(fake.stored == 2, "not asked again at once"); fake.works = true; Platform.again = 0; Platform.earned(["CLAN"]); ok(fake.stored == 3 and not Platform.unsent, "but a minute later"); Platform.earned(["CLAN"]); ok(fake.stored == 3, "and then no more")
	Engine.unregister_singleton("Steam"); if Platform.one: Platform.one.free()
	Platform.one = null; fake.free()

	# the build for Steam
	var p := ConfigFile.new(); ok(p.load("res://export_presets.cfg") == OK, "the presets"); var steam := 0
	for i in 4: var sec := "preset.%d" % i; var for_steam := str(p.get_value(sec, "name")).ends_with("Steam"); steam += int(for_steam); ok((str(p.get_value(sec, "custom_features")) == "steam") == for_steam, "the feature is on %s only for Steam" % p.get_value(sec, "name")); ok(p.get_value(sec, "exclude_filter") == p.get_value("preset.0", "exclude_filter") and p.get_value(sec, "include_filter") == p.get_value("preset.0", "include_filter"), "with the same files")
	ok(steam == 2, "two of them")
	print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
