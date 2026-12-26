class_name Guild extends Feature
## Your side of the clan (in code: guild): who you are in it, what you ask of it, and what it gives you. The clan itself is a GuildState, reached only through a GuildLink.
## Rewards arrive as minutes of income, materials and clan coins. The gold is worked out here. All numbers and words are in guild/guild.json.

# "goal" kind: a clan task is finished. "rank" {n, coins}: the place of the guild in last week's ranking. "chest" {n, gold, mats, mat, coins}: you opened one. "shop" {id, gold, mats, mat}: what you bought has arrived.
signal news(what: String, arg: Variant)      # and "quarter" {n, gold, left}, "goal" {kind}, "hall" building, "level" number

var link: GuildLink = LocalGuild.new()
var answer := {}                     # to the last thing you asked, for the page
var waiting: Array = []              # rewards of clan tasks, and chests of last week, that you have not collected yet: {kind, minutes, at, coins, mats}
var muted := {}                      # player id: name. Whom you have blocked: you see no messages, invitations or requests to join from them. They are not told
var chat_seen := 0                   # the last message you have read
var log_seen := 0                    # the clan level you have been shown
var top := 0.0                       # the best income there has been: prices go by this
var _clicks := -1                    # up to where your clicks have been counted
var _lv: Array[int] = []
var _level := 1
var _sent := ""
var _chat_of := ""                   # the clan chat_seen is about
var _made := -1                      # how much you had crafted, and how many of your own goals were collected, when they were last counted
var _met := -1
var _more := 0.0                     # the income bonus the rules know of
var _look_at := 0.0
var _can: Array[String] = []
var _pace := {}                      # what you can do in about 45 minutes, for the size of the clan tasks
var _pace_at := -INF
var _unread := [-1, 0]


func id() -> String: return "guild"
func let_go() -> void: super(); if link: link.close(); link = null
func reset() -> void:
	link = LocalGuild.new() if OnlineGuild.address == "" else OnlineGuild.new(); link.me = _new_id(); if link is OnlineGuild: link.keep = func() -> bool: return game.path == "" or game.save()
	if link is OnlineGuild: link.refused.connect(func(_op: String, cost: float) -> void: game.rules.bank += cost); link.told.connect(func(what: String, why: String) -> void: news.emit("told", {what = what, why = why}))
	waiting.clear(); muted.clear(); chat_seen = 0; log_seen = 0; top = 0.0; _clicks = -1; _lv = []; _level = 1; _sent = ""; _chat_of = ""; _made = -1; _met = -1; _more = 0.0; _look_at = 0.0; _can = []; _pace = {}; _pace_at = -INF; _unread = [-1, 0]
static func _new_id() -> String: return "%08x%08x" % [randi(), int(Time.get_unix_time_from_system()) & 0xffffffff]
## The time of the clan: the server's, if it is online.
func now() -> float: return link.now(game.now())
func to_dict() -> Dictionary: return {me = link.me, link = link.extra(), guild = link.guild.to_dict() if link.guild else null, waiting = waiting, top = top, clicks = _clicks, seen = log_seen, muted = muted, chat = [_chat_of, chat_seen]}
const KEPT := 10000                  # rewards that may wait for you: more than anybody has, so that none is ever lost
func from_dict(d: Dictionary) -> void:
	reset(); if d.get("me") is String and d.me != "": link.me = d.me
	link.guild = GuildState.from_dict(d.get("guild")); if link.guild and not link.has(): link.guild = null
	link.from_extra(d.get("link"))
	top = clampf(Game._n(d, "top", 0.0), 0.0, game.rules.life); _clicks = int(Game._n(d, "clicks", -1)); log_seen = int(Game._n(d, "seen", 0))
	if d.get("waiting") is Array: for m: Variant in d.waiting: if m is Dictionary and (GuildState.data.goals.has(str(m.get("kind", ""))) or m.get("kind") == "chest") and waiting.size() < KEPT: waiting.append({kind = str(m.kind), minutes = clampf(Game._n(m, "minutes", 0.0), 0.0, 600.0), at = Game._n(m, "at", 0.0), coins = int(Game._n(m, "coins", 0)), mats = clampi(int(Game._n(m, "mats", 0)), 0, 1000)})
	if d.get("muted") is Dictionary: for x: Variant in d.muted: if muted.size() < 200: muted[str(x)] = GuildState.clean(str(d.muted[x]))
	if d.get("chat") is Array and d.chat.size() == 2: _chat_of = str(d.chat[0]); chat_seen = int(Raid._num(d.chat[1]))
	_look(false)


## A clan can be joined or created once the town has grown a little.
func open() -> bool: return link.has() or game.grown(Game.CLAN_FROM)
func has() -> bool: return link.has()
func state() -> GuildState: return link.guild
func me() -> Dictionary: return link.guild.members[link.me] if link.has() else {}
func profile() -> Dictionary:
	var m := game.me; var raid: Raid = game.feature("raid"); return {name = m.name if m.name != "" else "You", role = m.role, look = {skin = m.skin, hair = m.hair, tint = m.tint, hat = m.hat, beard = m.beard, cloak = m.cloak, flame = m.flame}, room = int(GuildState.num.hits_more) if (game.feature("perks") as Perks).has("sweep") else 0, power = raid.strengths(), worn = [raid.worn(0), raid.worn(1), raid.worn(2)], can = _can, pace = _pace, idle = game.last_seen - game.last_touch > 900.0}
func create(name_: String, colour: int, crest: int) -> bool:
	if not open(): return false
	answer = link.create(profile(), name_, colour, crest, game.now()); if not answer.ok: return false
	_clicks = game.clicks; _look(); return true


## Everything you ask goes through here: what GuildState.OPS has, with the same names. While you are in no clan "join", "ask", "cancel" and "refuse" take the id of one, and "invite" takes a name.
func act(op: String, a := {}) -> Dictionary:
	var x := str(a.get("id", "")); var at := now(); var out: Dictionary
	match op:
		"join": out = link.join(x, profile(), at)
		"ask": out = link.ask(x, profile(), at)
		"cancel": out = link.cancel(x, at)
		"refuse": out = link.refuse(x, at)
		"invite": out = link.invite(GuildState.clean(str(a.get("name", ""))), at) if GuildState.clean(str(a.get("name", ""))) != "" else GuildState._no("no_name")
		"move": out = link.move(profile())
		"report": out = link.report(str(a.get("kind", "")), x, str(a.get("why", "")))
		_: out = link.send(op, a, at)
	answer = out; if op == "join" and out.ok: _clicks = game.clicks
	if out.ok: _look(); settle()
	return out


## What the clan gives has changed: levels of the hall, or its own.
func _look(tell := true) -> void:
	var g := state(); var lv: Array[int] = []; var l := 1
	if g: lv.assign(g.lv); l = g.level()
	if lv == _lv and l == _level: return
	if g == null: _more = 0.0        # nothing of it stays
	var was := _lv; var was_l := _level; _lv = lv; _level = l; if not tell: return
	game.boosts()
	for k in mini(was.size(), lv.size()): if lv[k] > was[k]: news.emit("hall", k); (game.feature("hall") as Hall).raised.emit(k)
	if l > was_l and was.size() > 0: news.emit("level", l)


## Take what waits for you in the clan, and turn it into gold and materials.
func settle() -> void:
	var g := state(); var all: Array = link.letters(); if g and not g.mail.get(link.me, []).is_empty(): all.append_array(link.send("take", {}, now()).get("mail", []))
	for m: Dictionary in all:
		match m.what:
			"goal": waiting.append({kind = m.kind, minutes = m.minutes, at = m.at, coins = int(m.coins), mats = 0}); news.emit("goal", m.kind)
			"quarter": var raid: Raid = game.feature("raid"); var x := raid.gold(float(m.minutes)); game.rules._credit(x); news.emit("quarter", {n = int(m.n), gold = x, left = g.raid.hp / g.raid.most if g and not g.raid.is_empty() else 0.0})
			"raid": (game.feature("raid") as Raid).won_(m)
			"rank": if float(m.at) >= GuildState.week_start(GuildState.week_of(now())): news.emit("rank", {n = int(m.n), coins = int(m.coins)})        # the coins are yours already. One from an earlier week is no news any more
			"chest" when m.late: waiting.append({kind = "chest", minutes = m.minutes, at = m.at, coins = int(m.coins), mats = int(m.mats)})
			"chest", "shop": var x := goal_gold(m.minutes); game.rules._credit(x); news.emit(m.what, {id = m.kind, n = int(m.n), gold = x, mats = int(m.mats), mat = _materials(int(m.mats)), coins = int(m.coins)})
## So many of the best material quests bring you now. Says which.
func _materials(n: int) -> String:
	var a: Armory = game.feature("armory"); var from := a.common(); if n < 1 or from.is_empty(): return ""
	a.give(from[0], n); return from[0]


# ---- clan tasks and the weekly chest

func goal_gold(minutes := -1.0) -> float: return Rules._mul((minutes if minutes >= 0.0 else float(GuildState.num.goal_minutes)) * 60.0, income())
## What all of it would bring now.
func waits() -> float: return waiting.reduce(func(x: float, m: Dictionary) -> float: return x + goal_gold(m.minutes), 0.0)
## Collect all finished clan tasks. Says how much gold it was.
func collect() -> float:
	var sum := 0.0; for m: Dictionary in waiting: sum += goal_gold(m.minutes); _materials(int(m.get("mats", 0)))
	waiting.clear(); game.rules._credit(sum); return sum
func coins() -> int: return int(me().coins) if has() else 0
## The share your income is higher now, thanks to a clan task. rate_factor() counts it already.
func bonus_income() -> float: return state().bonus_income(now()) if has() else 0.0
func chests() -> int: return state().chests(link.me) if has() else 0
## What a minute counts for, in prices and rewards: your income, but right after a prestige a small share of the best it has been. Otherwise a reward saved up for a prestige would buy the whole town back, and nobody could pay for a supply.
func income() -> float: return maxf(game.rules.rate(), best_income() * float((game.feature("goals") as Goals).num.after_move))
## A raid pays by the best income there has been: a week of work is worth the same whenever it ends.
func best_income() -> float: return maxf(maxf(top, game.rules.rate()), float((game.feature("goals") as Goals).top.rate))


# ---- the chat

## What you see of it: without those you have hidden.
func messages() -> Array: return state().chat.filter(func(e: Dictionary) -> bool: return not muted.has(e.who) or e.what != GuildState.SAY) if has() else []
## Messages from others since you last looked.
func unread() -> int:
	if not has(): return 0
	var g := state(); if g.id != _chat_of: _chat_of = g.id; chat_seen = g.chat_next - 1; _unread = [-1, 0]
	if _unread[0] != g.version: _unread = [g.version, messages().reduce(func(n: int, e: Dictionary) -> int: return n + int(e.what == GuildState.SAY and e.who != link.me and int(e.id) > chat_seen), 0)]
	return _unread[1]
func read() -> void: if has() and unread() >= 0: chat_seen = state().chat_next - 1; _unread = [-1, 0]
func mute(x: String, on := true, name_ := "") -> void:
	if not on: muted.erase(x)
	elif x != "" and x != link.me and muted.size() < 200:
		muted[x] = name_; if has(): for q: Dictionary in [state().members, state().asked]: if q.has(x): muted[x] = q[x].name
		if has() and state().asked.has(x) and state().officer(link.me): link.send("decline", {who = x}, now())
		if muted[x] == "" and has(): for e: Dictionary in state().chat: if e.who == x: muted[x] = e.name
	_unread = [-1, 0]
## Invitations and requests to join, without those of players you have blocked. One from before 0.15 has only a name.
func invitations() -> Array: return link.invitations().filter(func(c: Dictionary) -> bool: return not muted.has(str(c.by_id)) if str(c.get("by_id", "")) != "" else str(c.get("by", "")) not in muted.values())
func asking() -> Dictionary:
	var out := {}; if has(): for x: String in state().asked: if not muted.has(x): out[x] = state().asked[x]
	return out
## Why you cannot write in the chat now, and for how many seconds: ["muted", 3600.0], or ["", 0.0].
func hushed() -> Array:
	var a := state().quiet_left(link.me, now()) if has() else 0.0; var b := maxf(0.0, link.silent - now()); return ["silenced", b] if b > a else ["muted", a] if a > 0.0 else ["", 0.0]


# ---- what you do counts for the clan

func shifts(n: int) -> void: if has(): act("progress", {kind = "quest", n = n})
func bought(_k: int, n: int) -> void: if has(): act("progress", {kind = "upgrade", n = n})
func passed(_seconds: float, _here: bool) -> void:
	top = maxf(top, game.rules.rate()); if not has(): _look(); settle(); return        # a clan you have left may still owe you something
	if _clicks < 0 or _clicks > game.clicks: _clicks = game.clicks
	if game.clicks > _clicks: var n := game.clicks - _clicks; _clicks = game.clicks; link.send("progress", {kind = "click", n = n}, now())
	if absf(game.now() - _look_at) >= 1.0: _look_at = game.now(); _tell()
	if not _in_time(link.guild, now()): link.guild.version += 1
	link.tick(now()); settle(); _look(); var more := bonus_income(); if more != _more: _more = more; game.boosts()
## A clan on this PC follows this PC's clock. If that was ahead and has been put right, nothing may wait for the wrong day: no raid would start for as long as it was ahead. False if something had to be put right.
func _in_time(g: GuildState, t: float) -> bool:
	if link.get("remote"): return true
	var w := GuildState.week_of(t); var late := t + 120.0; var fine := true
	if g.week > w or g.raid_week > w: g.week = mini(g.week, w); g.raid_week = mini(g.raid_week, w); fine = false
	if g.income_until > t + float(GuildState.num.income_most) * 60.0: g.income_until = 0.0; fine = false
	for m: Dictionary in g.members.values(): for k: String in ["hits_at", "seen", "played"]: if float(m[k]) > late: m[k] = t; fine = false
	for q: Dictionary in g.goals: if float(q.done) > late: q.done = t; fine = false
	return fine
## Put the bonus of a clan task to what it is at this moment, also when time is made up for. Says for how many seconds that stays so: income is counted up to there.
func bonus_from(at: float) -> float:
	var on := has(); var t := link.now(at); var more := state().bonus_income(t) if on else 0.0; if more != _more: _more = more; game.boosts()
	return state().income_until - t if on and more > 0.0 else INF
## What you have crafted and which goals you have finished counts for the tasks, and the others see who you are.
func _tell() -> void:
	var a: Armory = game.feature("armory"); var goals: Goals = game.feature("goals"); var made := a.own.keys().filter(func(x: String) -> bool: return a.crafted(x)).size(); var met := 0; for t: Dictionary in goals.tracks: met += goals.passed_steps(t, float(goals.had.get(t.id, 0.0)))
	for q: Array in [["craft", _made, made], ["goal", _met, met]]: if q[1] >= 0 and q[2] > q[1]: link.send("progress", {kind = q[0], n = q[2] - q[1]}, now())
	_made = made; _met = met; _can = []; if not muted.is_empty() and state().officer(link.me): for x: String in state().asked.keys(): if muted.has(x): link.send("decline", {who = x}, now())        # they are not told why
	if game.page_open("gear") and Armory.all.any(func(x: Dictionary) -> bool: return a.crafted(x.id) and not a.owned(x.id) and x.needs.keys().all(func(m: String) -> bool: return a.count(m) >= int(x.needs[m]) or (Armory.mats[m].has("opens") and a.opened(m) and a.count(m) * 3 >= int(x.needs[m])))): _can.append("craft")
	if absf(now() - _pace_at) >= 300.0: _pace_at = now(); _measure()
	if int(_pace.get("goal", 0)) > 0: _can.append("goal")
	var p := profile(); var key := str(p); if key != _sent: _sent = key; link.send("profile", p, now())


const PLAYING := 1.75                # quests pay three minutes of income every four, so whoever plays earns this much more than the town
## A clan task is as large as what those who play can do in about 45 minutes. Only your own game knows what that is for you. Looked at every five minutes.
func _measure() -> void:
	var r := game.rules; var s := float(GuildState.num.task_minutes) * 60.0; var near := 0; var goals: Goals = game.feature("goals")
	for g: Dictionary in goals.list():
		if g.done: var w := goals.waiting(g.t); near += w.y - w.x
		elif g.eta < s: near += 1
	_pace = {quest = floori(r.charges + s * game.job_speed() / Rules.JOB_HERE), upgrade = r.levels_in(s * PLAYING, int(GuildState.data.goals.upgrade.most)), goal = mini(near, int(GuildState.data.goals.goal.most))}


func rate_factor(_k: int) -> float: return state().level_factor() * (1.0 + _more) if has() else 1.0
## How many things wait on its page: rewards, chests, messages, and requests to join if you can answer them.
func waits_for_you() -> int: return waiting.size() + chests() + unread() + (asking().size() if has() and state().officer(link.me) else 0)
func mark(where: String) -> bool: return where == "company" and (not waiting.is_empty() or (open() and not has()) or chests() > 0 or unread() > 0 or (has() and state().officer(link.me) and not asking().is_empty()))


# ---- a save from before the clan was shared: its hall, its progress and its raids go into a clan of your own

func adopt(hall: Dictionary, stars: Array) -> void:
	if has() or (game.road.is_empty() and game.week_n == 0 and not (hall.get("opened") is bool and hall.opened)): return
	var n: String = game.me.company if str(game.me.company).strip_edges() != "" else (str(GuildState.data.ui.own_name) % game.me.name).left(int(GuildState.num.name_length))
	link.create(profile(), n, game.me.cloak, [2, 3, 0][game.me.role], game.now()); var g := state(); var b: Dictionary = hall.buildings if hall.get("buildings") is Dictionary else {}
	for k in GuildState.buildings():
		var x: Variant = b.get(GuildState.data.buildings[k].id); if not x is Dictionary: continue
		g.lv[k] = GuildState._whole(x.get("level"), GuildState.top_level()); if g.full(k): continue
		var part := (GuildState._n(x.get("mine")) + GuildState._n(x.get("others"))) / OLD_NEED[g.lv[k]]; var gave := clampi(floori(part * g.need(k)), 0, g.need(k) - 1); if gave > 0: g.given[k] = {link.me: gave}
		g.members[link.me].points += GuildState._whole(x.get("mine_all"))
	for i in stars.size(): var at := str(i % GuildState.bosses()); g.won[at] = int(g.won.get(at, 0)) + int(stars[i])
	# every boss it has met stays open to it, and what it has built and won counts
	var worth := g.levels() * int(GuildState.num.renown_building); for i in stars.size(): worth += int(GuildState.boss(mini(i, GuildState.bosses() - 1)).renown)
	g.renown = maxi(worth, GuildState.renown_for(int(GuildState.boss(mini(game.week_n, GuildState.bosses() - 1)).level))); g.log_.clear(); log_seen = g.level(); _look(false)
const OLD_NEED: Array[float] = [3.0, 9.0, 20.0, 40.0, 75.0, 130.0, 200.0, 290.0, 400.0, 520.0]
