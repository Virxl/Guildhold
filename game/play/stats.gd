class_name Stats extends Feature
## Counts what the rest of the game does not keep: for the page Statistics (ui/stats_page.gd). What the save already knows is read from there and never counted twice.
## It also remembers how the clan stood when you were last here, so that the page after being away can say what has changed: ui/away_page.gd.

const LOOK := 2.0                    # seconds between two looks at the materials and the clan
const GONE := 900.0                  # a step of time longer than this is a time away. The page opens from the same length on, see main.gd
const COUNTS: Array[String] = ["played", "lucky", "from_clicks", "from_quests", "from_away", "bought", "mats", "critical"]

static var data: Dictionary = Phone.read("res://play/stats.json")
var n := {}                          # COUNTS: how many
var bosses := {}                     # boss: {hits, best, all}
var since := 0.0                     # from when on is counted, for a save that is older than this. 0: from the beginning
var seen := {}                       # the clan as it was at the last look, see _picture
var then := {}                       # and when you left
var buy := "next"                    # how many a press on the page Upgrades buys, as it was last chosen
var _wait := 0.0
var _life := 0.0
var _mats := {}


func id() -> String: return "stats"
func reset() -> void:
	n.clear(); for k in COUNTS: n[k] = 0.0
	bosses.clear(); since = 0.0; seen = {}; then = {}; _wait = 0.0; _life = 0.0; _mats = {}; buy = "next"
func to_dict() -> Dictionary: return {n = n, bosses = bosses, since = since, seen = seen, buy = buy}
func from_dict(d: Dictionary) -> void:
	reset(); _life = game.rules.life; _mats = _have().duplicate(); var c: Dictionary = d.n if d.get("n") is Dictionary else {}
	for k in COUNTS: n[k] = clampf(Game._n(c, k, 0.0), 0.0, Rules.MAX_VALUE)
	if d.get("buy") is String and d.buy in ["next", "one", "ten", "max"]: buy = d.buy
	since = maxf(0.0, Game._n(d, "since", game.last_seen))        # a save without it is from before 0.18
	if d.get("bosses") is Dictionary: for k: Variant in d.bosses: if str(k).is_valid_int() and int(k) in range(GuildState.bosses()) and d.bosses[k] is Dictionary: var b: Dictionary = d.bosses[k]; bosses[str(int(k))] = {hits = maxf(0.0, Game._n(b, "hits", 0.0)), best = clampf(Game._n(b, "best", 0.0), 0.0, 1e300), all = clampf(Game._n(b, "all", 0.0), 0.0, 1e300)}
	if d.get("seen") is Dictionary and d.seen.get("id") is String and d.seen.get("stage") is String: seen = {id = d.seen.id, stage = d.seen.stage}; for k: String in ["at", "n", "raid", "share", "level"]: seen[k] = Game._n(d.seen, k, 0.0)
	if not d.has("n"): n.bought = (game.feature("goals") as Goals).value((game.feature("goals") as Goals).track("upgrades")); n.mats = float(_sum(_mats))        # at least so many


func _armory() -> Armory: return game.feature("armory") as Armory
func _have() -> Dictionary: var a := _armory(); return a.have if a else {}
static func _sum(d: Dictionary) -> int: return d.values().reduce(func(a: int, x: Variant) -> int: return a + int(x), 0)


# ---- counting

func passed(s: float, here: bool) -> void:
	if s > GONE: n.from_away += maxf(0.0, game.rules.life - _life); then = seen.duplicate(); _life = game.rules.life; _wait = LOOK; return        # a long time comes in several steps: the clan is looked at after the last
	if here: n.played += minf(s, 60.0)
	_life = game.rules.life; _wait -= s; if _wait > 0.0: return
	_wait = LOOK; look()
func look() -> void: _count_mats(); seen = _picture()
## Whatever there is more of has been found. What was spent does not count against it.
func _count_mats() -> void:
	var now_: Dictionary = _have()
	for m: String in now_: var x := int(now_[m]) - int(_mats.get(m, 0)); if x != 0: _mats[m] = int(now_[m]); n.mats += maxi(0, x)
func clicked(x: float, lucky: bool) -> void: n.from_clicks = Rules._add(n.from_clicks, x); n.lucky += int(lucky)
func quests(x: float) -> void: n.from_quests = Rules._add(n.from_quests, x)
func bought(_k: int, many: int) -> void: n.bought += many
func rebuilt() -> void: _life = game.rules.life
## One attack of yours on boss b.
func hit(b: int, out: Dictionary) -> void:
	var x: Dictionary = bosses.get_or_add(str(posmod(b, GuildState.bosses())), {hits = 0.0, best = 0.0, all = 0.0}); var d := float(out.get("damage", 0.0)); x.hits += 1.0; x.best = maxf(x.best, d); x.all += d; n.critical += int(is_same(out.get("critical"), true))


## How the clan stands: {id, at, stage, n, raid, share, level}. raid is when the raid was started.
func _picture() -> Dictionary:
	var g: Guild = game.feature("guild"); if not g.has(): return {}
	var s := g.state(); var raid: Raid = game.feature("raid"); var on := not s.raid.is_empty(); return {id = s.id, at = g.now(), stage = raid.phase(), n = float(s.raid.n) if on else -1.0, raid = float(s.raid.at) if on else 0.0, share = raid.share(), level = float(s.level())}


# ---- the page Statistics

## Everything there is to say, as [group, [[id, value], ...]]. A row with nothing in it is left out, and so is a group without rows.
func groups() -> Array:
	var r := game.rules; var g: Guild = game.feature("guild"); var raid: Raid = game.feature("raid"); var goals: Goals = game.feature("goals"); var log_: Collection = game.feature("collection"); var arm := _armory(); var road := game.road; var out := []
	var num := func(x: float) -> String: return _n1(x) if x >= 1.0 else ""
	var many := func(x: float, of: float) -> String: return data.of % [Goals.count(x), Goals.count(of)] if x >= 1.0 else ""
	var top := 0.0; var all := 0.0; var hits := 0.0
	for b: Dictionary in bosses.values(): top = maxf(top, b.best); all += b.all; hits += b.hits
	var met := 0; for t: Dictionary in goals.tracks: met += goals.passed_steps(t, float(goals.had.get(t.id, 0.0)))
	var part: float = road.reduce(func(a: float, e: Dictionary) -> float: return maxf(a, float(e.get("part", 0.0))), 0.0); var crafted := arm.own.keys().filter(arm.crafted).size(); var a: Achieve = game.feature("achieve"); var me := g.me()
	for q: Array in [
		["you", [["played", Game.span(n.played) if n.played >= 60.0 else ""], ["started", day(game.started)], ["clicks", num.call(game.clicks)], ["lucky", num.call(n.lucky)], ["quests", num.call(game.shifts_worked)]]],
		["gold", [["life", num.call(r.life)], ["best", num.call(g.best_income())], ["from_clicks", num.call(n.from_clicks)], ["from_quests", num.call(n.from_quests)], ["from_raids", num.call(road.reduce(func(x: float, e: Dictionary) -> float: return x + float(e.get("cash", 0.0)) * (1.0 + Raid.BAG * int(e.get("bags", 0))), 0.0))], ["from_away", num.call(n.from_away)]]],
		["town", [["open", many.call(maxi(game.yard_high, r.best) + 1, Rules.STATIONS)], ["bought", num.call(n.bought)], ["prestiges", num.call(r.renewals)], ["rank", PrestigePage.rank_name(game, r.rank) if r.rank > 0 else ""]]],
		["raid", [["wins", num.call(road.size())], ["bosses", many.call(range(GuildState.bosses()).filter(raid.beaten).size(), GuildState.bosses())], ["hits", num.call(hits)], ["critical", num.call(n.critical)], ["hit", num.call(top)], ["damage", num.call(all)], ["part", "%d%%" % roundi(part * 100.0) if part >= 0.005 else ""], ["bags", num.call(goals.value(goals.track("bags")))]]],
		["items", [["mats", num.call(n.mats)], ["made", num.call(crafted)], ["own", num.call(arm.own.size())], ["log", many.call(log_.total_found(), log_.total()) if log_.open() else ""], ["pets", num.call((game.feature("pets") as Pets).have.size())], ["goals", num.call(met)], ["achieve", many.call(a.count(), Achieve.all.size())]]],
		["guild", [["points", num.call(float(me.get("points", 0.0)))], ["joined", day(float(me.joined)) if me.has("joined") and float(me.joined) > 0.0 else ""]]]]:
		var rows: Array = q[1].filter(func(x: Array) -> bool: return x[1] != ""); if not rows.is_empty(): out.append([q[0], rows])
	return out
## Which rows began to count later than the save. The page says so.
func late(id_: String) -> bool: return since > 0.0 and id_ in ["played", "lucky", "from_clicks", "from_quests", "from_away", "bought", "mats", "hits", "critical", "hit", "damage"]
## A line for each boss you have beaten or attacked: {n, name, wins, best, all}.
func boss_rows() -> Array:
	var out := []
	for b in GuildState.bosses():
		var wins := game.road.filter(func(e: Dictionary) -> bool: return int(e.n) % GuildState.bosses() == b).size(); var x: Dictionary = bosses.get(str(b), {}); if wins == 0 and x.is_empty(): continue
		out.append({n = b, name = game.week_info(b).tower, wins = wins, best = float(x.get("best", 0.0)), all = float(x.get("all", 0.0))})
	return out
static func _n1(x: float) -> String: return Goals.count(x) if x < 100000.0 else Kit.num(x)
static func day(at: float) -> String:
	var d := Time.get_date_dict_from_unix_time(int(at) + int(Time.get_time_zone_from_system().bias) * 60); return "%d %s %d" % [d.day, ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][int(d.month) - 1], d.year]


# ---- the page after being away

## What has happened in the clan since you left, the most telling first: [[sign, words, value], ...]. Empty if there is no clan. Online the answer changes once the server has said how things stand.
func news(most := 4) -> Array:
	var g: Guild = game.feature("guild"); var out := []; if not g.has(): return out
	var w: Dictionary = data.away; var s := g.state(); var raid: Raid = game.feature("raid"); var same: bool = then.get("id", "") == s.id; var from: float = then.get("at", INF) if same else INF; var at := raid.phase(); var boss: String = game.week_info(raid.target()).tower
	if at in ["prepare", "fight"]:
		var old: bool = same and int(then.n) == int(s.raid.n) and absf(float(then.raid) - float(s.raid.at)) < 1.0; var now_ := raid.share(); var was := float(then.share) if old and then.stage == at else -1.0
		if at == "fight":
			var hp := ceili((1.0 - now_) * 100.0); if same and was < 0.0: out.append(["e:sword", w.fight % boss, w.still % hp])
			else: var hp_was := ceili((1.0 - was) * 100.0) if was >= 0.0 else hp; out.append(["e:sword", w.health % boss, w.still % hp if hp_was == hp else w.from_to % [hp_was, hp]])
		else: var a := int(maxf(0.0, was) * 100.0); var b := int(now_ * 100.0); out.append(["bags", w.supplies % boss if old or not same else w.start % boss, w.still % b if a == b or was < 0.0 else w.from_to % [a, b]])
	elif not s.last_raid.is_empty() and float(s.last_raid.at) > from: out.append(["e:sword", w.won % game.week_info(int(s.last_raid.n)).tower, ""])
	if same and s.level() > int(then.level): out.append(["moves", w.level % s.level(), ""])
	var late_ := s.log_.filter(func(e: Dictionary) -> bool: return float(e.at) > from); var tasks := late_.filter(func(e: Dictionary) -> bool: return e.what == "goal").size(); if tasks > 0: out.append(["jobs", w.task if tasks == 1 else w.tasks % tasks, ""])
	var new_ := s.members.keys().filter(func(x: String) -> bool: return x != g.link.me and float(s.members[x].joined) > from).map(func(x: String) -> String: return str(s.members[x].name))
	if not new_.is_empty(): out.append(["gang", w.joined % new_[0] if new_.size() == 1 else w.joined_two % new_ if new_.size() == 2 else w.joined_many % [new_[0], new_.size() - 1], ""])
	var built := late_.filter(func(e: Dictionary) -> bool: return e.what == "built"); if not built.is_empty(): out.append(["level", w.built % [Hall.name_(clampi(int(built[0].k), 0, Hall.N - 1)), int(built[0].n)] if built.size() == 1 else w.built_many % built.size(), ""])
	var told := g.unread(); if told > 0: out.append(["gang", w.message if told == 1 else w.messages % told, ""])
	return out.slice(0, most)


## What can be done now, the most useful first: [[where, sign, title, line], ...]. where is what main.gd is told: see _collect_all there.
func ways(most := 3) -> Array:
	var w: Dictionary = data.away.go; var out := []; var raid: Raid = game.feature("raid"); var g: Guild = game.feature("guild"); var c := g.chests()
	if raid.ready(): out.append(["raid", "e:sword", w.attack[0], w.attack[2] if raid.hits() == 1 else w.attack[1] % raid.hits()])
	elif raid.due() and game.page_open("raid") and g.state().may_start(g.link.me, g.now()): out.append(["raid", "e:sword", w.pick[0], w.pick[1]])
	if c > 0: out.append(["company", "bags", w.chest[0], w.chest[2] if c == 1 else w.chest[1] % c])
	if game.can_prestige(): out.append(["rebuild", "moves", w.prestige[0], w.prestige[1] % Game.fmt(game.prestige_gain().times)])
	var card := game._worth_it(); var k := int(card.substr(1)); var r := game.rules; if r.can_afford(k): var many := Panels.buy_count(r, k); out.append([card, "upgrades"] + ([w.open[0] % game.content.stations[k].name, w.open[1] % Kit.cash(r.price(k))] if r.lv[k] == 0 else [w.up[0] % game.content.stations[k].name, w.up[1] % [r.lv[k] + many, Kit.cash(r.price_n(k, many))]]))
	if raid.phase() == "prepare" and range(Raid.BARS).any(raid.can_supply): out.append(["raid", "bags", w.supply[0], w.supply[1]])
	return out.slice(0, most)
