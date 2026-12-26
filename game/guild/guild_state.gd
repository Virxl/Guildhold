class_name GuildState extends RefCounted
## One guild (in much of the code and in all files: clan, its name until 0.16) and everything that belongs to all of its members: who they are, the six buildings, the raid of the week, the clan tasks, the weekly chest, the chat, the clan coins and the renown.
## It knows nothing of the rest of the game, holds only real players, and changes through act() alone. Whoever keeps the one true copy runs this file:
## today that is this PC (local_guild.gd), later a server. Every player sends the same requests, and every number that counts is worked out in here.
## Gold never enters: what a player pays depends on their own income, so rewards are given in minutes of it and each game turns them into gold.
## A request may carry a "rid", any text that is new for every request: sent twice, it counts once and gets the same answer. Time is always the server's: weeks begin on Monday 00:00 UTC, days at 00:00 UTC.
## All numbers and words are in guild.json. The design is in CLANS.md.

const LEADER := "leader"
const OFFICER := "officer"
const MEMBER := "member"
const RANKS: Array[String] = [MEMBER, OFFICER, LEADER]
const ENTRY: Array[String] = ["open", "ask", "closed"]      # who may join: anybody, whoever is let in, nobody
const BARS := 3                                              # the three supplies, and the three kinds of gear
const PREPARE := "prepare"
const FIGHT := "fight"
const MOST := 1000000000
const WEEK := 604800.0
const DAY := 86400.0
const MONDAY := 345600.0                                     # the first Monday there was, in seconds since 1970
const SAY := "say"
const CLAN := "clan"                                         # who brought it, when it was a bonus of a clan task
const LOOK: Array[String] = ["skin", "hair", "tint", "hat", "beard", "cloak", "flame"]
const IN_CHAT: Array[String] = ["joined", "leads", "officer", "level", "start", "won", "chest"]        # what also stands in the chat

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://guild/guild.json"))
static var num: Dictionary = data.numbers

var id := ""
var name := ""
var colour := 0
var crest := 0
var entry := "open"
var made_at := 0.0
var renown := 0
var about := ""                      # one line for those who look for a clan
var pattern := ""                    # of the banner
var patterns: Array = []             # the ones members have bought for the clan
var notice := {}                     # {text, name, at}, or empty
var members := {}                    # id: {name, role, look, rank, joined, seen, points, week_points, coins, owned, title, day, power, worn, can, pace, idle, hits, hits_at, extra, room, talk}
var asked := {}                      # id: {name, role, look, at}: who would like to join
var invited := {}                    # id: {name, by, at}: who may come in whatever `entry` says
var lv: Array[int] = []              # the buildings
var size_ := []                      # how many members the next level of each was counted for
var given := []                      # for each building, who gave how much for the next level
var raid := {}                       # {n, at, stage, size, need, parts, hp, most, damage, hits, quarters, boost}; empty between two raids
var raid_week := -1                  # the week in which the last raid was started
var last_raid := {}                  # {n, at, gave = {id: {supplies, attacks, damage}}}
var stock := 0                       # supplies of each kind, for every member, that wait for the next raid
var won := {}                        # boss: how often the clan has beaten it
var goals := []                      # the clan tasks: {kind, need, by, done, at, bonus}: done is when it was finished, or 0
var next_goal := 0
var clock := 0.0                    # when it is, as far as the clan knows
var log_ := []                       # newest first: {who, name, what, k, n, at}
var week := -1                       # the week the contributions and the chest belong to
var chest := {n = 0, took = {}}      # the weekly chest: how many tasks are done, and how many of its steps each member has had
var ended := {}                      # the week before, until the server has made the ranking of it: {week, n, who}. Not saved
var medals: Array[int] = [0, 0, 0]   # how often the guild was first, second and third in the weekly ranking
var best := 0                        # its best place in a week, or 0
var ranked_for := -1                 # the last week it has had the reward of
var sums := {tasks = 0, gifts = 0, since = 0.0}        # finished tasks and donations, and since when they are counted
var income_until := 0.0              # the clan has more income until then
var chat := []                       # oldest first: {id, what, who, name, rank, text, k, n, at}. what is "say", or one of IN_CHAT
var chat_next := 1
var answers := {}                    # id: the last requests with a rid and what they were answered: [[rid, answer], ...]
var mail := {}                       # id: what waits for that member: {what, n, kind, minutes, at, damage, hits, supplies, coins, mats, late, roll}
var quiet := {}                      # id: until when they may not write in the chat. It stays when they leave and come back
var barred := {}                     # id: until when somebody who was removed cannot come back, unless they are invited
var owed := {}                       # id: what was still waiting for somebody who is no longer a member. Whoever keeps the clan takes it from here at once: it is not saved
var version := 0                     # goes up with every change
var rng := RandomNumberGenerator.new()


func _init() -> void: rng.randomize(); _empty()
func _empty() -> void:
	lv.resize(buildings()); lv.fill(0); size_.clear(); given.clear(); for k in buildings(): size_.append(1); given.append({})
static func buildings() -> int: return data.buildings.size()
static func bosses() -> int: return num.bosses.size()
static func total(by: Dictionary) -> int:
	var n := 0
	for k: String in by: n += int(by[k])
	return n
static func week_of(now: float) -> int: return floori((now - MONDAY) / WEEK)
static func week_start(w: int) -> float: return MONDAY + w * WEEK
static func week_left(now: float) -> float: return week_start(week_of(now) + 1) - now


# ---- requests: act() is the only way to change anything. It answers {ok = true, ...}, or {ok = false, why = "a key in guild.json"}

const OPS: Array[String] = ["join", "ask", "cancel", "refuse", "accept", "decline", "invite", "leave", "remove", "promote", "demote", "hand_over", "edit", "profile", "donate", "start", "stop", "supply", "hit", "progress", "take", "say", "unsay", "mute", "unmute", "buy", "title", "chest"]
func act(who: String, op: String, a: Dictionary, now: float) -> Dictionary:
	if op not in OPS or who == "": return _no("unknown")
	tick(now)
	if op in ["join", "ask", "cancel", "refuse"]: return call("_" + op, who, a, now)        # from those who are not in it
	if not members.has(who): return _no("not_member")
	var rid := str(a.get("rid", "")).left(40); if rid != "": for q: Array in answers.get(who, []): if q[0] == rid: return q[1].duplicate(true)
	there_(who, now, op not in ["profile", "progress", "take"]); var out: Dictionary = _set_profile(who, a) if op == "profile" else call("_" + op, who, a, now)
	if out.ok:
		version += 1; _sense(now)
		if rid != "" and members.has(who):
			if not answers.has(who): answers[who] = []
			answers[who].append([rid, out.duplicate(true)]); if answers[who].size() > int(num.answers): answers[who].pop_front()
	return out
## Somebody is there. Whether they also play is what their game says: after 15 minutes without a click or a key it calls them idle. Whatever only a person does counts too.
func there_(who: String, now: float, plays := false) -> void:
	var m: Dictionary = members[who]; m.seen = maxf(float(m.seen), now); if plays or not m.idle: m.played = maxf(float(m.played), now)
static func _no(why: String) -> Dictionary: return {ok = false, why = why}


## Found a clan. Whoever does it leads it.
static func found(who: String, profile: Dictionary, name_: String, colour_: int, crest_: int, now: float) -> GuildState:
	var g := GuildState.new(); g.id = "%x%08x" % [int(now), g.rng.randi()]; g.made_at = now; g.name = clean(name_); g.colour = clampi(colour_, 0, 11); g.crest = clampi(crest_, 0, data.crests.size() - 1)
	if g.name == "": g.name = data.ui.no_name
	g.clock = now; g.sums.since = now; g.week = week_of(now); g._add(who, profile, now); g.members[who].rank = LEADER; for i in int(num.goals_at_once): g._new_goal(i, now)
	return g
static func clean(s: String) -> String: return plain(s, int(num.name_length))
## One line of plain text: without signs that cannot be seen or that turn the direction of writing, and without towers of accents.
static func plain(s: String, most: int) -> String:
	var out := ""; var marks := 0
	for c in s.left(most * 4):
		var u := c.unicode_at(0); if u in [9, 10, 13]: u = 32; c = " "
		if u < 32 or (u >= 127 and u < 160) or u == 0xad or (u >= 0x200b and u <= 0x200f) or (u >= 0x2028 and u <= 0x202e) or (u >= 0x2060 and u <= 0x206f) or u == 0xfeff or (u >= 0xd800 and u < 0xe000) or u > 0x10ffff: continue
		marks = marks + 1 if u >= 0x300 and u < 0x370 else 0
		if marks < 3 and not (c == " " and (out == "" or out.ends_with(" "))): out += c
	return out.left(most).strip_edges()


# ---- who belongs to it

func leads(who: String) -> bool: return members.has(who) and members[who].rank == LEADER
## Leaders and officers choose the raids and let people in.
func officer(who: String) -> bool: return members.has(who) and members[who].rank != MEMBER
func room() -> int: return int(num.members)
func _profile(a: Dictionary) -> Dictionary: return {name = clean(str(a.get("name", ""))), role = clampi(int(_n(a.get("role"))), 0, 2), look = _look(a.get("look"))}
## Only what is known about a look, as whole numbers: it comes from another player's game.
static func _look(v: Variant) -> Dictionary:
	var out := {}; if v is Dictionary: for k in LOOK: if v.has(k): out[k] = _whole(v[k], 100)
	return out
static func _three(v: Variant) -> Array: return range(3).map(func(i: int) -> int: return _whole(v[i], 1000000) if v is Array and i < v.size() else 0)
## What a member has besides who they are. d is an older copy, or empty.
func _own(d: Dictionary) -> Dictionary:
	var x := {week_points = _whole(d.get("week_points")), coins = _whole(d.get("coins")), owned = [], title = "", day = {d = 0, n = {}}, power = _three(d.get("power")), worn = _three(d.get("worn")), can = [], pace = {}, idle = d.get("idle") is bool and d.idle, extra = _whole(d.get("extra"), int(num.extra_most)), charge = _whole(d.get("charge"), int(num.skill_every)), talk = []}
	if d.get("owned") is Array: for i: Variant in d.owned: if not item(str(i)).is_empty() and str(i) not in x.owned: x.owned.append(str(i))
	if str(d.get("title", "")) in x.owned: x.title = str(d.title)
	if d.get("day") is Dictionary: x.day = {d = _whole(d.day.get("d")), n = _by(d.day.get("n"))}
	if d.get("can") is Array: for k: String in data.goals: if k in d.can: x.can.append(k)
	if d.get("pace") is Dictionary: for k: String in data.goals: if d.pace.has(k): x.pace[k] = clampi(int(_n(d.pace[k])), int(data.goals[k].least), int(data.goals[k].most))
	if d.get("talk") is Array: for t: Variant in d.talk.slice(-int(num.talk)): x.talk.append(_n(t))
	return x
func _add(who: String, a: Dictionary, now: float) -> void:
	var m := _profile(a); m.merge({rank = MEMBER, joined = now, seen = now, played = now, points = 0, hits = float(num.hits), hits_at = now, room = 0}); m.merge(_own({power = a.get("power"), worn = a.get("worn"), can = a.get("can"), pace = a.get("pace")})); members[who] = m; if not raid.is_empty() and raid.left.has(who): m.hits = 0.0; m.hits_at = float(raid.left[who])        # somebody who left during this raid does not come back with new attacks
	asked.erase(who); invited.erase(who); barred.erase(who); mail[who] = []; version += 1
	for k in buildings(): if given[k].is_empty(): size_[k] = recent(now)        # nobody has begun on this level yet, so it counts everybody who plays
	for g: Dictionary in goals: if g.by.is_empty() and g.done == 0.0: g.need = _goal_need(g.kind)
	_note(who, "joined", 0, 1, now)
func _join(who: String, a: Dictionary, now: float) -> Dictionary:
	if members.has(who): return _no("already")
	if barred_(who, now): return _no("barred")
	if entry != "open" and not invited.has(who): return _no("ask_first" if entry == "ask" else "closed")
	if members.size() >= room(): return _no("no_room")
	_add(who, a, now); return {ok = true}
func _ask(who: String, a: Dictionary, now: float) -> Dictionary:
	if members.has(who): return _no("already")
	if entry == "closed": return _no("closed")
	if barred_(who, now): return _no("barred")
	if asked.size() >= 50: return _no("no_room")
	asked[who] = _profile(a); asked[who].at = now; version += 1; return {ok = true}
func barred_(who: String, now: float) -> bool: return float(barred.get(who, 0.0)) > now and not invited.has(who)
## They no longer want to join, or do not take the invitation.
func _cancel(who: String, _a: Dictionary, _now: float) -> Dictionary: return _gone_from(asked, who)
func _refuse(who: String, _a: Dictionary, _now: float) -> Dictionary: return _gone_from(invited, who)
func _gone_from(list: Dictionary, who: String) -> Dictionary:
	if not list.erase(who): return _no("not_there")
	version += 1; return {ok = true}
## {who = their player id, name}: the server knows the id to a name.
func _invite(who: String, a: Dictionary, now: float) -> Dictionary:
	var x := str(a.get("who", "")).left(64); if not officer(who): return _no("rank")
	if x == "": return _no("not_there")
	if members.has(x): return _no("already_in")
	if asked.has(x): return _accept(who, a, now)
	if members.size() >= room() or invited.size() >= 50: return _no("no_room")
	invited[x] = {name = clean(str(a.get("name", ""))), by = members[who].name, by_id = who, at = now}; return {ok = true}
func _accept(who: String, a: Dictionary, now: float) -> Dictionary:
	var x := str(a.get("who", "")); if not officer(who): return _no("rank")
	if not asked.has(x): return _no("not_there")
	if members.size() >= room(): return _no("no_room")
	_add(x, asked[x], now); return {ok = true}
func _decline(who: String, a: Dictionary, _now: float) -> Dictionary:
	if not officer(who): return _no("rank")
	return {ok = true} if asked.erase(str(a.get("who", ""))) else _no("not_there")
func _leave(who: String, _a: Dictionary, now: float) -> Dictionary:
	if leads(who) and members.size() > 1:        # somebody has to lead: the highest rank, and of those whoever has been here longest
		var next := ""
		for x: String in members: if x != who and (next == "" or RANKS.find(members[x].rank) > RANKS.find(members[next].rank) or (members[x].rank == members[next].rank and members[x].joined < members[next].joined)): next = x
		members[next].rank = LEADER; _note(next, "leads", 0, 1, now)
	_gone(who, now); return {ok = true}
func _remove(who: String, a: Dictionary, now: float) -> Dictionary:
	var x := str(a.get("who", "")); if not members.has(x) or x == who: return _no("not_there")
	if RANKS.find(members[who].rank) <= RANKS.find(members[x].rank): return _no("rank")
	_gone(x, now); barred[x] = now + DAY; if barred.size() > 100: barred.erase(barred.keys()[0])
	return {ok = true}
## What they gave stays. Whatever nobody has to do any more is not asked for either. What they have earned and not collected yet, a weekly chest too, is still theirs: owed.
func _gone(who: String, now: float) -> void:
	if chests(who) > 0: _give_chests(who, now, true)
	if not mail.get(who, []).is_empty(): owed[who] = owed.get(who, []) + mail[who].filter(func(m: Dictionary) -> bool: return m.what != "rank")        # that one only tells of coins, and those stay behind
	if not raid.is_empty(): raid.left[who] = now - _back(who, now) * float(num.hit_every)
	_note(who, "left", 0, 1, now); members.erase(who); mail.erase(who); answers.erase(who)        # chest.took stays: whoever comes back in the same week does not get the same chests again
	for g: Dictionary in goals: if g.done == 0.0 and not members.is_empty(): g.need = mini(int(g.need), maxi(_goal_need(g.kind), total(g.by) + 1))        # a task never asks for the part of somebody who has left
	for k in buildings(): size_[k] = clampi(size_[k], 1, maxi(1, members.size())); _built(k, now)
func _promote(who: String, a: Dictionary, now: float) -> Dictionary: return _set_rank(who, str(a.get("who", "")), OFFICER, now)
func _demote(who: String, a: Dictionary, now: float) -> Dictionary: return _set_rank(who, str(a.get("who", "")), MEMBER, now)
func _set_rank(who: String, x: String, to: String, now: float) -> Dictionary:
	if not leads(who): return _no("rank")
	if not members.has(x) or x == who: return _no("not_there")
	if to == OFFICER and members[x].rank != OFFICER: _note(x, "officer", 0, 1, now)
	members[x].rank = to; return {ok = true}
func _hand_over(who: String, a: Dictionary, now: float) -> Dictionary:
	var x := str(a.get("who", "")); if not leads(who): return _no("rank")
	if not members.has(x) or x == who: return _no("not_there")
	members[who].rank = OFFICER; members[x].rank = LEADER; _note(x, "leads", 0, 1, now); return {ok = true}
## The leader changes everything, officers only the notice.
func _edit(who: String, a: Dictionary, now: float) -> Dictionary:
	if not officer(who) or (not leads(who) and a.keys().any(func(k: Variant) -> bool: return str(k) not in ["notice", "rid"])): return _no("rank")
	if a.has("name"):
		var s := clean(str(a.name)); if s == "": return _no("no_name")
		name = s
	if a.has("about"): about = plain(str(a.about), int(num.about))
	if a.has("notice"): var s := plain(str(a.notice), int(num.notice)); notice = {} if s == "" else {text = s, name = members[who].name, at = now}
	if a.has("pattern") and (str(a.pattern) == "" or str(a.pattern) in patterns): pattern = str(a.pattern)
	colour = clampi(int(_n(a.get("colour", colour))), 0, 11); crest = clampi(int(_n(a.get("crest", crest))), 0, data.crests.size() - 1); if str(a.get("entry")) in ENTRY: entry = str(a.entry)
	return {ok = true}
## Your name, class, look or strength have changed, what you could do for a task, or you may save up more attacks.
func _set_profile(who: String, a: Dictionary) -> Dictionary:
	var m: Dictionary = members[who]; var p := _profile(a); if p.name == "": p.name = m.name
	m.merge(p, true); m.room = clampi(int(_n(a.get("room"))), 0, int(num.hits_more)); var x := _own({power = a.get("power"), worn = a.get("worn"), can = a.get("can"), pace = a.get("pace"), idle = a.get("idle")}); for k in ["power", "worn", "can", "pace", "idle"]: m[k] = x[k]
	if not m.idle: m.played = maxf(float(m.played), float(m.seen))
	return {ok = true}


# ---- the buildings. A level needs a number of donations for every member there is, and it does not matter who gives them

static func top_level() -> int: return num.need.size()
func full(k: int) -> bool: return lv[k] >= top_level()
func need(k: int) -> int: return int(num.need[mini(lv[k], top_level() - 1)]) * int(size_[k])
func have(k: int) -> int: return total(given[k])
func levels() -> int: return lv.reduce(func(a: int, b: int) -> int: return a + b, 0)
func _donate(who: String, a: Dictionary, now: float) -> Dictionary:
	var k := int(_n(a.get("k"), -1)); if k < 0 or k >= buildings(): return _no("unknown")
	if full(k): return _no("full")
	given[k][who] = int(given[k].get(who, 0)) + 1; _earn(who, "donate"); _note(who, "gave", k, 1, now); sums.gifts = mini(MOST, int(sums.gifts) + 1); _count("donate", who, 1, now); return {ok = true, up = _built(k, now)}
func _built(k: int, now: float) -> bool:
	if full(k) or have(k) < need(k): return false
	lv[k] += 1; given[k] = {}; size_[k] = recent(now); _renown(int(num.renown_building), now); _note("", "built", k, lv[k], now); return true
## What building k multiplies by.
func bonus(k: int, more := 0) -> float: var b: Dictionary = data.buildings[k]; return pow(float(b.times), lv[k] + more) if b.has("times") else 1.0 + (lv[k] + more) * float(b.add) / 100.0


# ---- renown: the clan earns it together, and every level raises everybody's income and lets the clan fight stronger bosses

static func renown_for(level_: int) -> int:
	var x := 0.0
	for i in range(1, level_): x += float(num.level_first) + float(num.level_step) * (i - 1)
	return int(x)
func level() -> int:
	var l := 1
	while l < int(num.level_most) and renown >= renown_for(l + 1): l += 1
	return l
## How far it is from this level to the next, from 0 to 1.
func level_share() -> float: var l := level(); return 1.0 if l >= int(num.level_most) else (renown - renown_for(l)) / float(renown_for(l + 1) - renown_for(l))
func level_factor() -> float: return pow(float(num.level_times), level() - 1)
func _renown(n: int, now: float) -> void:
	var l := level(); renown = mini(MOST, renown + n)
	if level() > l: _note("", "level", 0, level(), now)


# ---- the raid of the week. The clan picks a boss, gets three supplies ready together, and then everybody attacks the same boss until it falls.
# One can be started every week, the first win of a clan aside. One that is not finished simply goes on in the next.

static func boss(n: int) -> Dictionary: return num.bosses[n]
func unlocked(n: int) -> bool: return n >= 0 and n < bosses() and level() >= int(boss(n).level)
## Seconds until the clan may start its next raid, 0 if that is now.
func next_raid(now: float) -> float: return 0.0 if raid_week < week_of(now) else week_start(raid_week + 1) - now
## Whether the raid of this week was won. If not, and there is none, somebody has called it off.
func raid_won() -> bool: return not last_raid.is_empty() and week_of(float(last_raid.at)) >= raid_week
## How many members have played in the last three days. A raid and a new hall level count these, so that nobody has to do the part of somebody who has stopped.
func recent(now: float) -> int: return maxi(1, members.values().filter(func(m: Dictionary) -> bool: return now - float(m.played) < float(num.recent)).size())
## Leaders and officers start the raids. If none of them has played for three days any member can, so that a clan does not stand still.
func may_start(who: String, now: float) -> bool: return officer(who) or (members.has(who) and not members.keys().any(func(x: String) -> bool: return officer(x) and now - float(members[x].played) < float(num.recent)))
func _start(who: String, a: Dictionary, now: float) -> Dictionary:
	var n := int(_n(a.get("n"), -1)); if not may_start(who, now): return _no("rank")
	if not raid.is_empty(): return _no("raid_on")
	if next_raid(now) > 0.0: return _no("this_week")
	if not unlocked(n): return _no("locked")
	var size := recent(now); var b := boss(n); var most := float(b.hp) * size; raid_week = week_of(now)
	raid = {n = n, at = now, stage = PREPARE, size = size, need = int(b.supplies) * size, parts = [{}, {}, {}], hp = most, most = most, damage = {}, hits = {}, quarters = 0, boost = 0, roles = {}, left = {}, open = 0, spot = {}}; _note(who, "start", n, 1, now); var had := stock; stock = 0; if had > 0: _supplies(had, now)
	return {ok = true}
func _stop(who: String, _a: Dictionary, now: float) -> Dictionary:
	if not officer(who): return _no("rank")
	if raid.is_empty(): return _no("no_raid")
	if raid.quarters == 0: raid_week = -1        # nothing has been paid for it, so another can take its place
	_note(who, "stop", raid.n, 1, now); raid = {}; return {ok = true}
func part(b: int) -> int: return 0 if raid.is_empty() else mini(raid.need, total(raid.parts[b]))
## So many of each supply for every member, from a clan task. Before a raid they wait for it.
func _supplies(n: int, now: float) -> void:
	if raid.is_empty(): stock = mini(int(num.stock_most), stock + n); return
	if raid.stage != PREPARE: return
	for b in BARS: var x := mini(n * int(raid.size), int(raid.need) - part(b)); if x > 0: raid.parts[b][CLAN] = int(raid.parts[b].get(CLAN, 0)) + x
	_gathered(now)
## A supply for the raid. Your own class brings two at a time.
func _supply(who: String, a: Dictionary, now: float) -> Dictionary:
	var b := int(_n(a.get("b"), -1)); if b < 0 or b >= BARS: return _no("unknown")
	if raid.is_empty() or raid.stage != PREPARE: return _no("no_raid")
	if part(b) >= int(raid.need): return _no("full")
	var n := mini(int(num.supply_own) if role_of(who) == b else 1, int(raid.need) - part(b)); _role(who); _bring(who, b, n, now); _count("supply", who, n, now); return {ok = true, n = n, fight = raid.stage == FIGHT}
## Your class for this raid is the one you had when you first helped. Changing it later does not double another supply.
func role_of(who: String) -> int: return int(raid.roles[who]) - 1 if not raid.is_empty() and raid.roles.has(who) else int(members[who].role)
func _role(who: String) -> void: if not raid.roles.has(who): raid.roles[who] = int(members[who].role) + 1        # counted from 1, because a 0 is not kept
func _bring(who: String, b: int, n: int, now: float) -> void:
	n = mini(n, int(raid.need) - part(b)); if n <= 0: return
	raid.parts[b][who] = int(raid.parts[b].get(who, 0)) + n; _earn(who, "supply"); _note(who, "supply", b, n, now); _gathered(now)
func _gathered(now: float) -> void:
	if range(BARS).all(func(x: int) -> bool: return part(x) >= int(raid.need)): raid.stage = FIGHT; _note("", "fight", raid.n, 1, now); for x: String in members: members[x].hits = float(hits_most(x)); members[x].hits_at = now
func hits_most(who: String) -> int: return int(num.hits) + int(members[who].room)
## Attacks come back one by one, whether you play or not.
func _back(who: String, now: float) -> float: var m: Dictionary = members[who]; return minf(hits_most(who), maxf(0.0, float(m.hits)) + maxf(0.0, now - float(m.hits_at)) / float(num.hit_every))
## With the extra ones from clan tasks, which are more than you can save up otherwise.
func hits(who: String, now: float) -> float: return _back(who, now) + int(members[who].extra)
func next_hit(who: String, now: float) -> float: var h := _back(who, now); return 0.0 if h >= hits_most(who) else (1.0 - fmod(h, 1.0)) * float(num.hit_every)
## What gear is worth against this boss. Every 5 in one kind of gear multiply what that kind does, 25 by 1.25. (Until 0.17 only every 25 did, so most training was hardly felt.)
static func gear_worth(x: int) -> float: return x * pow(float(num.gear_times), mini(x / int(num.gear_every), 2000))
static func damage_of(gear: Array, n: int) -> float:
	var sum := 0.0
	for b in BARS: sum += gear_worth(clampi(int(_n(gear[b])), 0, 1000000)) * float(num.weak[boss(n).weak][b])
	return sum
func damage(gear: Array) -> float: return damage_of(gear, raid.n) * bonus(int(num.yard)) * (1.0 + raid_bonus())
## The share clan tasks have added to everybody's damage, until this raid is won: 0.06 is 6% more. _hit() counts it already.
func raid_bonus() -> float: return 0.0 if raid.is_empty() else int(raid.boost) / 100.0
## The special attack of a class. Every plain attack charges it by one, at skill_every it is ready, and it takes an attack like any other. A game asks for it with how = "skill"; whether it is ready is counted here.
## Ranger: does skill_ranger times the damage. Mage: every strength counts skill_mage times, whatever the boss resists. Knight: the next attacks of the guild, open_hits of them, do open_more percent more.
func charge(who: String) -> int: return mini(int(num.skill_every), int(members[who].charge))
func charged(who: String) -> bool: return charge(who) >= int(num.skill_every)
## So many of the next attacks do more damage, because of a Knight.
func opened() -> int: return 0 if raid.is_empty() else int(raid.get("open", 0))
func open_bonus() -> float: return 1.0 + float(num.open_more) / 100.0 if opened() > 0 else 1.0
func skill_damage(gear: Array, role: int) -> float:
	if role == 1: return gear.reduce(func(sum: float, x: Variant) -> float: return sum + gear_worth(clampi(int(_n(x)), 0, 1000000)), 0.0) * float(num.skill_mage) * bonus(int(num.yard)) * (1.0 + raid_bonus())
	return damage(gear) * (float(num.skill_ranger) if role == 0 else 1.0)
## After some plain attacks the boss shows a weak spot to this member, and one attack with how = "spot" does spot_more percent more. When it shows follows from the raid and the number of the attack, so that no game can choose it.
func spot(who: String) -> bool: return not raid.is_empty() and raid.get("spot", {}).has(who)
func _shows(who: String) -> bool: return _roll_of(["spot", int(raid.at), who, int(raid.hits[who])]) % 100 < int(num.spot_chance)
func _hit(who: String, a: Dictionary, now: float) -> Dictionary:
	if raid.is_empty() or raid.stage != FIGHT: return _no("no_raid")
	var h := hits(who, now); if h < 1.0: return _no("no_hits")
	if not a.get("gear") is Array or a.gear.size() != BARS: return _no("unknown")
	h = _back(who, now); if h < 1.0: members[who].extra = int(members[who].extra) - 1
	_role(who); members[who].hits = h - 1.0 if h >= 1.0 else h; members[who].hits_at = now; var lucky := (rng.randf() if str(a.get("rid", "")) == "" else (str(a.rid).hash() % 10007) / 10007.0) < float(num.critical); var m: Dictionary = members[who]; var how := str(a.get("how", "")); if not (how == "skill" and charged(who) or how == "spot" and spot(who)): how = ""        # what is not there is a plain attack
	var role := role_of(who); var x := (skill_damage(a.gear, role) if how == "skill" else damage(a.gear) * (1.0 + float(num.spot_more) / 100.0 if how == "spot" else 1.0)) * open_bonus()
	x = minf(maxf(1.0, x * (float(num.critical_times) if lucky else 1.0)), float(raid.hp)); raid.open = maxi(0, opened() - 1); m.charge = 0 if how == "skill" else mini(int(num.skill_every), charge(who) + 1); if how == "skill" and role == 2: raid.open = mini(int(num.open_most), opened() + int(num.open_hits))
	if how == "spot": raid.spot.erase(who)
	raid.hp = maxf(0.0, float(raid.hp) - x); if raid.hp < float(raid.most) * 1e-9: raid.hp = 0.0
	raid.damage[who] = float(raid.damage.get(who, 0.0)) + x; raid.hits[who] = int(raid.hits.get(who, 0)) + 1; _earn(who, "hit"); _note(who, "skill" if how == "skill" else "hit", role if how == "skill" else int(raid.n), 1, now); _count("hit", who, 1, now)
	var out := {ok = true, damage = x, critical = lucky, won = false, how = how, spot = how == "" and raid.hp > 0.0 and hits(who, now) >= 1.0 and _shows(who)}; if out.spot: raid.get_or_add("spot", {})[who] = 1
	while raid.quarters < 3 and raid.hp <= float(raid.most) * (0.75 - 0.25 * raid.quarters): raid.quarters += 1; _send(helpers(), {what = "quarter", n = raid.n, minutes = float(boss(raid.n).minutes) * float(num.quarter), at = now, roll = _roll_of(["quarter", raid.at, raid.quarters])})
	if raid.hp <= 0.0: out.won = true; _win(now)
	return out
## Everybody who has brought a supply or attacked.
func helpers() -> Array:
	var out := []; if raid.is_empty(): return out
	for x: String in members: if raid.hits.has(x) or raid.parts.any(func(p: Dictionary) -> bool: return p.has(x)): out.append(x)
	return out
## What a member has given to the raid that is on.
func gave(who: String) -> Dictionary: return {supplies = 0, attacks = 0, damage = 0.0} if raid.is_empty() else {supplies = raid.parts.reduce(func(n: int, p: Dictionary) -> int: return n + int(p.get(who, 0)), 0), attacks = int(raid.hits.get(who, 0)), damage = float(raid.damage.get(who, 0.0))}
func _win(now: float) -> void:
	if won.is_empty(): raid_week = -1        # the first one is short, and does not use up the week
	var n: int = raid.n; won[str(n)] = int(won.get(str(n), 0)) + 1
	if won[str(n)] == 1: for x: String in members: members[x].hits = float(hits_most(x)); members[x].hits_at = now        # the first win over a boss: everybody can go on at once
	var all := {}; var brought := {}; for x: String in helpers(): all[x] = gave(x); if all[x].supplies > 0: brought[x] = all[x].supplies
	last_raid = {n = n, at = now, gave = all}; for x: String in all: _coins(x, int(num.coins.raid))
	_send(all.keys(), {what = "raid", n = n, minutes = float(boss(n).minutes), at = now, damage = raid.damage.duplicate(), hits = raid.hits.duplicate(), roles = raid.roles.duplicate(), supplies = brought, coins = int(num.coins.raid), mats = int(num.raid_mats), roll = _roll_of(["raid", raid.at, n])}); raid = {}; _note("", "won", n, 1, now); _renown(int(boss(n).renown), now); _fill(int(num.chest_raid), now)


# ---- the clan tasks: three at a time, smaller than a raid. What everybody does anyway is counted together, and each has a bonus that helps the clan

## Who plays now, or did in the last half hour. A task is made for them: it does not ask for the part of somebody who is asleep, or who only left the game open. If nobody does, whoever was here last.
func here() -> Array:
	var on := members.keys().filter(func(x: String) -> bool: return clock - float(members[x].seen) < float(num.here) and not members[x].idle); if not on.is_empty() or members.is_empty(): return on
	return [members.keys().reduce(func(a: String, b: String) -> String: return b if float(members[b].seen) > float(members[a].seen) else a)]
## Who of them could do this kind of task: only their own games know what is left to craft, or which goals are open.
func _can_do(kind: String) -> Array: return here().filter(func(x: String) -> bool: return pace(x, kind) > 0 and (kind in members[x].can or not data.goals[kind].get("ask", false)))
func able(kind: String) -> int: return _can_do(kind).size()
## What one member can do in about 45 minutes of play. Their own game works it out: ten upgrades are a minute for a new town and hours for a large one. An older game does not say, and gets the usual.
func pace(who: String, kind: String) -> int:
	if kind == "hit": return clampi(floori(hits(who, clock)) + int(float(num.task_minutes) * 60.0 / float(num.hit_every)), int(data.goals.hit.least), int(data.goals.hit.most))
	return int(members[who].pace.get(kind, data.goals[kind].need))
func _goal_need(kind: String) -> int: return _even(_can_do(kind).reduce(func(sum: int, x: String) -> int: return sum + pace(x, kind), 0))
## A number that is easy to read: 7, 25, 140, 1500.
static func _even(n: int) -> int: return maxi(1, n) if n < 20 else roundi(n / 5.0) * 5 if n < 100 else roundi(n / 10.0) * 10 if n < 1000 else roundi(n / 100.0) * 100
## Whether a task of this kind can be done now. A new one also needs enough left to do.
func _fits(kind: String, fresh := false) -> bool:
	match kind:
		"supply": return not raid.is_empty() and raid.stage == PREPARE and (not fresh or range(BARS).reduce(func(n: int, b: int) -> int: return n + int(raid.need) - part(b), 0) >= 2 * _goal_need(kind))
		"hit": return not raid.is_empty() and raid.stage == FIGHT and (not fresh or float(raid.hp) > float(raid.most) * 0.1)
		"donate": return range(buildings()).any(func(k: int) -> bool: return not full(k))
	return able(kind) > 0
func bonuses() -> Array: return ["supplies", "income", "coins"] if raid.is_empty() else ["supplies", "damage", "income"] if raid.stage == PREPARE else ["damage", "attacks", "income"]
func _new_bonus(i: int) -> String:
	var all := bonuses().filter(func(b: String) -> bool: return (b != "damage" or int(raid.boost) < int(num.boost_most)) and (b != "supplies" or not raid.is_empty() or stock < int(num.stock_most)))
	var free := all.filter(func(b: String) -> bool: return range(goals.size()).all(func(q: int) -> bool: return q == i or goals[q].bonus != b or goals[q].done > 0.0)); return (free if not free.is_empty() else all)[0]
func _new_goal(i: int, now: float) -> void:
	var kinds: Array = data.goals.keys(); var kind := ""
	for q in kinds.size():
		var k: String = kinds[(next_goal + q) % kinds.size()]
		if _fits(k, true) and not goals.any(func(o: Dictionary) -> bool: return o.kind == k): kind = k; next_goal = (next_goal + q + 1) % kinds.size(); break
	if kind == "": kind = "quest"
	var g := {kind = kind, need = _goal_need(kind), by = {}, done = 0.0, at = now, bonus = ""}
	if i < goals.size(): goals[i] = g
	else: goals.append(g)
	g.bonus = _new_bonus(i); version += 1
## A task nobody can do any more makes room for another, and what has been done for it counts there.
func _swap(i: int, now: float) -> void:
	var old: Dictionary = goals[i]; _new_goal(i, now); for q in 4: if int(goals[i].need) < 2 and not old.by.is_empty(): _new_goal(i, now)        # one that is a single thing to do has no room for it
	var g: Dictionary = goals[i]; var left := int(g.need) - 1
	for x: String in old.by: var n := mini(left, maxi(1, floori(float(old.by[x]) / float(old.need) * int(g.need)))); if n > 0: g.by[x] = n; left -= n
func _sense(now: float) -> void:
	for i in goals.size():
		var g: Dictionary = goals[i]; if g.done > 0.0: continue
		if g.at == 0.0: g.at = now
		_ease(g)
		if not _fits(g.kind) or now - float(g.at) >= float(num.goal_old): _swap(i, now)
		elif g.bonus not in bonuses(): g.bonus = _new_bonus(i); version += 1
## What is left of a task is never more than those who are here can do. It gets smaller when somebody stops playing, and never larger.
func _ease(g: Dictionary) -> void:
	if able(g.kind) < 1: return
	var did := total(g.by); var fair := _goal_need(g.kind); if int(g.need) - did > ceili(fair * 1.25): g.need = mini(int(g.need), maxi(did + 1, _even(did + fair))); version += 1
func _count(kind: String, who: String, n: int, now: float) -> void:
	for g: Dictionary in goals:
		if g.kind != kind or g.done > 0.0 or n <= 0: continue
		g.by[who] = int(g.by.get(who, 0)) + mini(n, int(g.need) - total(g.by))
		if total(g.by) >= int(g.need): _finish(g, now)
func _finish(g: Dictionary, now: float) -> void:
	sums.tasks = mini(MOST, int(sums.tasks) + 1); g.done = maxf(now, 1.0); var who: Array = g.by.keys().filter(func(x: String) -> bool: return members.has(x)); if g.bonus not in bonuses(): g.bonus = "income"
	var coins := int(num.coins.goal) + (int(num.bonus.coins) if g.bonus == "coins" else 0); for x: String in who: _point(x); _coins(x, coins)
	_send(who, {what = "goal", kind = g.kind, minutes = float(num.goal_minutes), at = now, coins = coins, roll = _roll_of(["goal", g.at, g.kind])}); _note("", "goal", data.goals.keys().find(g.kind), 1, now)
	match g.bonus:
		"supplies": _supplies(int(num.bonus.supplies), now)
		"damage": raid.boost = mini(int(num.boost_most), int(raid.boost) + int(num.bonus.damage))
		"attacks": for x: String in who: members[x].extra = mini(int(num.extra_most), int(members[x].extra) + int(num.bonus.attacks))
		"income": income_until = minf(maxf(income_until, now) + float(num.bonus.income) * 60.0, now + float(num.income_most) * 60.0)
	_renown(int(num.renown_goal), now); _fill(1, now)
## The share the clan has more income now, thanks to a clan task: 0.1 is 10% more.
func bonus_income(now: float) -> float: return float(num.income_more) / 100.0 if now < income_until else 0.0


# ---- the weekly chest: every finished task and the raid fill it. Each step gives a chest to every member, also to one who came later or has done nothing this week

func chest_steps() -> int: return num.chest.filter(func(c: Dictionary) -> bool: return int(chest.n) >= int(c.need)).size()
## How many chests wait for this member.
func chests(who: String) -> int: return maxi(0, chest_steps() - int(chest.took.get(who, 0))) if members.has(who) else 0
func _fill(n: int, now: float) -> void:
	var was := chest_steps(); chest.n = int(chest.n) + n
	for k in range(was, chest_steps()): _note("", "chest", k, k + 1, now)
func _chest(who: String, _a: Dictionary, now: float) -> Dictionary:
	var n := chests(who); if n < 1: return _no("no_chest")
	_give_chests(who, now, false); return {ok = true, n = n}
## The same chest has the same roll whenever it is given, so that nobody can have it twice if the server has to begin again from an older file. So have raids, tasks and what is bought.
func _give_chests(who: String, now: float, late: bool) -> void:
	for k in range(chest_steps() - chests(who), chest_steps()): var c: Dictionary = num.chest[k]; _coins(who, int(c.coins)); _send([who], {what = "chest", n = k, minutes = float(c.minutes), mats = int(c.mats), coins = int(c.coins), at = now, late = late, roll = _roll_of(["chest", week, k, who])})
	chest.took[who] = chest_steps()
## A new week has begun. Chests nobody has opened go into the mail.
func _roll(now: float) -> void:
	var w := week_of(now); if w <= week: return
	if week >= 0:
		ended = {week = week, n = int(chest.n), who = members.keys()}; for x: String in members: if chests(x) > 0: _give_chests(x, now, true)
		for x: String in members: members[x].week_points = 0
		chest = {n = 0, took = {}}; version += 1
	week = w
## Guild coins for a place in the ranking of a week, for each member: more for the first three, a little for every guild with enough points, and 0 for one with fewer.
static func rank_coins(place: int, points: int) -> int: return 0 if place < 1 or points < int(num.rank.least) else int(num.rank.first[place - 1]) if place <= num.rank.first.size() else int(num.rank.all)
## The server has made the ranking of week w. Whoever was a member when it ended gets the coins at once, and a letter that says so. The same week never counts twice.
func ranked(w: int, place: int, points: int, who: Array, now: float) -> bool:
	if w == ranked_for: return false
	ranked_for = w; version += 1; var coins := rank_coins(place, points); if coins < 1: return false
	best = place if best < 1 else mini(best, place); if place <= 3: medals[place - 1] = mini(MOST, medals[place - 1] + 1)
	for x: String in who: if members.has(x): _coins(x, coins); _send([x], {what = "rank", n = place, coins = coins, at = now, roll = _roll_of(["rank", w, x])})
	_note("", "rank", 0, place, now); return true


## What you did while playing: {kind = "quest", n = 3}. A quest also brings a supply for the raid.
func _progress(who: String, a: Dictionary, now: float) -> Dictionary:
	var kind := str(a.get("kind", "")); var n := clampi(int(_n(a.get("n"))), 0, 100000); if not data.goals.has(kind) or not data.goals[kind].get("own", false) or n < 1: return _no("unknown")
	_count(kind, who, n, now); var brought := 0
	for i in mini(n, 50) if kind == "quest" else 0:
		if raid.is_empty() or raid.stage != PREPARE: break
		var low := 0
		for b in BARS: if part(b) < part(low): low = b
		_bring(who, low, 1, now); brought += 1
	_count("supply", who, brought, now); return {ok = true}


# ---- the chat

func _say(who: String, a: Dictionary, now: float) -> Dictionary:
	var s := plain(a.text, int(num.text)) if a.get("text") is String else ""; if s == "": return _no("no_text")
	var no := not_say(who, now); if no != "": return _no(no)
	var m: Dictionary = members[who]; m.talk.append(now); _line({what = SAY, who = who, name = m.name, rank = m.rank, text = s, k = 0, n = 1, at = now}); return {ok = true, id = chat_next - 1}
## Why somebody cannot write now, or "".
func not_say(who: String, now: float) -> String:
	if quiet_left(who, now) > 0.0: return "muted"
	var m: Dictionary = members[who]; m.talk = m.talk.filter(func(t: float) -> bool: return now - t < float(num.talk_in) and t <= now); return "slow" if m.talk.size() >= int(num.talk) else ""
## What happened never takes more than its part of the chat, so that people coming and going cannot push out what was said.
func _line(e: Dictionary) -> void:
	e.id = chat_next; chat_next += 1; chat.append(e); var other := chat.filter(func(x: Dictionary) -> bool: return x.what != SAY)
	if other.size() > int(num.chat_other): chat.erase(other[0])
	elif chat.size() > int(num.chat): chat.pop_front()
## Your own message, or anybody's if you are the leader or an officer.
func _unsay(who: String, a: Dictionary, _now: float) -> Dictionary:
	for i in chat.size():
		if int(chat[i].id) != int(_n(a.get("id"), -1)) or chat[i].what != SAY: continue
		if chat[i].who != who and not officer(who): return _no("rank")
		chat.remove_at(i); return {ok = true}
	return _no("not_there")

## Leaders and officers can keep a member of a lower rank from writing in the chat for a day.
func _mute(who: String, a: Dictionary, now: float) -> Dictionary: return _hush(who, str(a.get("who", "")), now + float(num.quiet) * 3600.0)
func _unmute(who: String, a: Dictionary, _now: float) -> Dictionary: return _hush(who, str(a.get("who", "")), 0.0)
func _hush(who: String, x: String, until: float) -> Dictionary:
	if not may_mute(who, x): return _no("not_there" if not members.has(x) else "rank")
	quiet.erase(x); if until > 0.0: quiet[x] = until
	return {ok = true}
func may_mute(who: String, x: String) -> bool: return officer(who) and members.has(x) and RANKS.find(members[who].rank) > RANKS.find(members[x].rank)
## Seconds until this member may write again.
func quiet_left(who: String, now: float) -> float: return maxf(0.0, float(quiet.get(who, 0.0)) - now)


# ---- clan coins and what they buy

static func item(x: String) -> Dictionary:
	for i: Dictionary in data.shop: if i.id == x: return i
	return {}
## How many more of it this member can buy today.
func left_today(who: String, x: String, now: float) -> int: var m: Dictionary = members[who]; var i := item(x); return int(i.get("daily", 1)) - (int(m.day.n.get(x, 0)) if int(m.day.d) == floori(now / DAY) else 0)
func owns(who: String, x: String) -> bool: return x in members[who].owned or x in patterns
## Why this member cannot buy it now: a key in guild.json, or "" if they can.
func why_not(who: String, x: String, now: float) -> String:
	var i := item(x); var m: Dictionary = members[who]; if i.is_empty(): return "unknown"
	if owns(who, x): return "owned"
	if level() < int(i.get("level", 1)): return "locked"
	if i.has("daily") and left_today(who, x, now) < 1: return "sold_out"
	if x == "attacks" and (raid.is_empty() or raid.stage != FIGHT): return "no_fight"
	if x == "attacks" and _back(who, now) >= hits_most(who): return "hits_full"
	return "" if int(m.coins) >= int(i.price) else "no_coins"
func _buy(who: String, a: Dictionary, now: float) -> Dictionary:
	var x := str(a.get("id", "")); var no := why_not(who, x, now); if no != "": return _no(no)
	var i := item(x); var m: Dictionary = members[who]; m.coins = int(m.coins) - int(i.price)
	if i.has("daily"):
		var today := floori(now / DAY); if int(m.day.d) != today: m.day = {d = today, n = {}}
		m.day.n[x] = int(m.day.n.get(x, 0)) + 1
	match str(i.kind):
		"attacks": m.hits = float(hits_most(who)); m.hits_at = now
		"title": m.owned.append(x); m.title = x
		"pattern": patterns.append(x); _note(who, "pattern", data.shop.find(i), 1, now)
		_: _send([who], {what = "shop", kind = x, minutes = float(i.get("minutes", 0)), mats = int(i.get("mats", 0)), at = now, roll = _roll_of(["shop", x, who, m.joined, m.day.d, m.day.n.get(x, 0)])})
	return {ok = true}
## Which of your titles stands by your name; "" for none.
func _title(who: String, a: Dictionary, _now: float) -> Dictionary:
	var x := str(a.get("id", "")); if x != "" and x not in members[who].owned: return _no("not_there")
	members[who].title = x; return {ok = true}


# ---- what waits for a member, until their game has taken it

## A number that is always the same for the same thing.
func _roll_of(what: Array) -> int: return (id + JSON.stringify(what.map(func(x: Variant) -> Variant: return str(roundi(float(x) * 1000.0)) if x is float or x is int else x))).sha256_text().left(8).hex_to_int() & 0x7fffffff
func _send(to: Array, m: Dictionary) -> void:
	m.merge({n = 0, kind = "", minutes = 0.0, damage = {}, hits = {}, roles = {}, supplies = {}, coins = 0, mats = 0, late = false, roll = rng.randi() & 0x7fffffff})        # roll: what each finds is decided here, not by their own game
	for x: String in to: if mail.has(x): mail[x].append(m.duplicate(true)); if mail[x].size() > int(num.mail): mail[x].pop_front()
## All of it, or only what has one of these rolls: an online game says which it has in its save.
func _take(who: String, a: Dictionary, _now: float) -> Dictionary:
	var out: Array = mail[who]; mail[who] = []; if not a.get("rolls") is Array: return {ok = true, mail = out}
	var got := {}; for r: Variant in a.rolls: got[int(_n(r))] = true
	mail[who] = out.filter(func(m: Dictionary) -> bool: return not got.has(int(m.roll))); return {ok = true}


## Time passes: a new week, and new tasks in the place of those that are done.
func tick(now: float) -> void:
	clock = now; if sums.since <= 0.0: sums.since = now
	_roll(now); for i in goals.size(): if goals[i].done > 0.0 and now - float(goals[i].done) >= float(num.goal_rest): _new_goal(i, now)
	for x: String in invited.keys(): if now - float(invited[x].at) > 2.0 * WEEK: invited.erase(x); version += 1
	for x: String in asked.keys():        # nobody has answered for two weeks
		if float(asked[x].at) <= 0.0: asked[x].at = now
		elif now - float(asked[x].at) > 2.0 * WEEK: asked.erase(x); version += 1
	for x: String in barred.keys(): if float(barred[x]) <= now: barred.erase(x); version += 1
	for x: String in quiet.keys(): if float(quiet[x]) <= now: quiet.erase(x); version += 1
	_sense(now)


func _point(who: String) -> void: var m: Dictionary = members[who]; m.points = mini(MOST, int(m.points) + 1); m.week_points = mini(MOST, int(m.week_points) + 1)
func _coins(who: String, n: int) -> void: members[who].coins = clampi(int(members[who].coins) + n, 0, MOST)
## One contribution: a donation, a supply or an attack.
func _earn(who: String, what: String) -> void: _point(who); _coins(who, int(num.coins[what]))
func _note(who: String, what: String, k: int, n: int, now: float) -> void:
	if what in IN_CHAT and not (what in ["joined", "leads", "officer"] and chat.any(func(e: Dictionary) -> bool: return e.what == what and e.who == who and now - float(e.at) < 900.0)): _line({what = what, who = who, name = members[who].name if members.has(who) else "", rank = "", text = "", k = k, n = n, at = now})
	for i in mini(log_.size(), 8):        # the same again within a few minutes keeps to one line
		var e: Dictionary = log_[i]
		if who != "" and e.who == who and e.what == what and int(e.k) == k and now - float(e.at) < 900.0: e.n = int(e.n) + n; e.at = now; log_.remove_at(i); log_.push_front(e); return
	log_.push_front({who = who, name = members[who].name if members.has(who) else "", what = what, k = k, n = n, at = now}); if log_.size() <= int(num.log): return
	var i := log_.size() - 1; if log_[i].what in ["gave", "built"] and log_.filter(func(e: Dictionary) -> bool: return e.what in ["gave", "built"]).size() <= 12: while i > 0 and log_[i].what in ["gave", "built"]: i -= 1        # the last donations stay, the hall lists them
	log_.remove_at(i)


# ---- as plain data, for a save file or to send. from_dict takes anything without failing, and gives null if it is no clan

func to_dict() -> Dictionary: return {id = id, name = name, colour = colour, crest = crest, entry = entry, about = about, pattern = pattern, patterns = patterns, notice = notice, made_at = made_at, renown = renown, members = members, asked = asked, invited = invited, lv = lv, size = size_, given = given, raid = raid, raid_week = raid_week, last_raid = last_raid, stock = stock, week = week, chest = chest, medals = medals, best = best, ranked_for = ranked_for, sums = sums, income_until = income_until, chat = chat, chat_next = chat_next, answers = answers, won = won, goals = goals, next_goal = next_goal, log = log_, mail = mail, quiet = quiet, barred = barred, version = version}
static func _n(v: Variant, other := 0.0) -> float: return float(v) if (v is float or v is int) and is_finite(float(v)) else other
static func _whole(v: Variant, most := MOST) -> int: return int(clampf(_n(v), 0.0, float(most)))
static func _by(v: Variant, whole := true) -> Dictionary:
	var out := {}
	if v is Dictionary: for k: Variant in v: var x := clampf(_n(v[k]), 0.0, 1e300); if x > 0.0 and out.size() < 1000: out[str(k).left(64)] = _whole(x) if whole else x
	return out
static func from_dict(d: Variant) -> GuildState:
	if not d is Dictionary or not d.get("members") is Dictionary or str(d.get("id", "")) == "": return null
	var g := GuildState.new(); g.id = str(d.id); g.name = clean(str(d.get("name", ""))); if g.name == "": g.name = data.ui.no_name
	g.colour = _whole(d.get("colour"), 11); g.crest = _whole(d.get("crest"), data.crests.size() - 1); g.entry = str(d.get("entry")) if str(d.get("entry")) in ENTRY else "open"; g.made_at = _n(d.get("made_at")); g.renown = _whole(d.get("renown")); g.version = _whole(d.get("version")); g.next_goal = _whole(d.get("next_goal"), data.goals.size() - 1)
	for x: Variant in d.members:
		var m: Variant = d.members[x]; if not m is Dictionary or g.members.size() >= int(num.members): continue
		var p := g._profile(m); p.merge({rank = str(m.get("rank")) if str(m.get("rank")) in RANKS else MEMBER, joined = _n(m.get("joined")), seen = _n(m.get("seen")), played = _n(m.get("played"), _n(m.get("seen"))), points = _whole(m.get("points")), room = _whole(m.get("room"), int(num.hits_more)), hits = clampf(_n(m.get("hits")), 0.0, float(num.hits) + float(num.hits_more)), hits_at = _n(m.get("hits_at"))}); p.merge(g._own(m)); g.members[str(x)] = p; g.mail[str(x)] = []
	if g.members.is_empty(): return null
	var lead := ""
	for x: String in g.members:
		if g.members[x].rank == LEADER:
			if lead == "": lead = x
			else: g.members[x].rank = OFFICER
	if lead == "": g.members[g.members.keys()[0]].rank = LEADER
	if d.get("asked") is Dictionary: for x: Variant in d.asked: if d.asked[x] is Dictionary and not g.members.has(str(x)) and g.asked.size() < 50: g.asked[str(x)] = g._profile(d.asked[x]); g.asked[str(x)].at = _n(d.asked[x].get("at"))
	if d.get("invited") is Dictionary: for x: Variant in d.invited: if d.invited[x] is Dictionary and not g.members.has(str(x)) and g.invited.size() < 50: g.invited[str(x)] = {name = clean(str(d.invited[x].get("name", ""))), by = clean(str(d.invited[x].get("by", ""))), by_id = str(d.invited[x].get("by_id", "")).left(64), at = _n(d.invited[x].get("at"))}
	for v: Dictionary in g.invited.values():        # from before 0.15 it has only a name: if just one member is called that, it was them
		if v.by_id == "": var who := g.members.keys().filter(func(x: String) -> bool: return g.members[x].name == v.by); if who.size() == 1: v.by_id = who[0]
	g.about = plain(str(d.get("about", "")), int(num.about)); if d.get("patterns") is Array: for x: Variant in d.patterns: if item(str(x)).get("kind") == "pattern" and str(x) not in g.patterns: g.patterns.append(str(x))
	if str(d.get("pattern", "")) in g.patterns: g.pattern = str(d.pattern)
	if d.get("notice") is Dictionary: var s := plain(str(d.notice.get("text", "")), int(num.notice)); if s != "": g.notice = {text = s, name = clean(str(d.notice.get("name", ""))), at = _n(d.notice.get("at"))}
	g.raid_week = maxi(-1, int(_n(d.get("raid_week"), -1.0))); g.week = maxi(-1, int(_n(d.get("week"), -1.0))); g.stock = _whole(d.get("stock"), int(num.stock_most)); g.income_until = _n(d.get("income_until"))
	if d.get("chest") is Dictionary: g.chest = {n = _whole(d.chest.get("n")), took = _by(d.chest.get("took"))}
	if d.get("medals") is Array: for i in mini(3, d.medals.size()): g.medals[i] = _whole(d.medals[i])
	g.best = _whole(d.get("best")); g.ranked_for = maxi(-1, int(_n(d.get("ranked_for"), -1.0))); if d.get("sums") is Dictionary: g.sums = {tasks = _whole(d.sums.get("tasks")), gifts = _whole(d.sums.get("gifts")), since = maxf(0.0, _n(d.sums.get("since")))}
	if d.get("last_raid") is Dictionary and d.last_raid.get("gave") is Dictionary:
		g.last_raid = {n = _whole(d.last_raid.get("n"), bosses() - 1), at = _n(d.last_raid.get("at")), gave = {}}
		for x: Variant in d.last_raid.gave: var q: Variant = d.last_raid.gave[x]; if q is Dictionary and g.last_raid.gave.size() < 1000: g.last_raid.gave[str(x)] = {supplies = _whole(q.get("supplies")), attacks = _whole(q.get("attacks")), damage = clampf(_n(q.get("damage")), 0.0, 1e300)}
	if d.get("chat") is Array: for e: Variant in d.chat.slice(-int(num.chat)): if e is Dictionary and e.get("what") is String and (e.what == SAY or e.what in IN_CHAT): g.chat.append({id = _whole(e.get("id")), what = e.what, who = str(e.get("who", "")).left(64), name = clean(str(e.get("name", ""))), rank = str(e.get("rank")) if str(e.get("rank")) in RANKS else "", text = plain(str(e.get("text", "")), int(num.text)), k = _whole(e.get("k"), 11), n = _whole(e.get("n")), at = _n(e.get("at"))})
	g.quiet = _by(d.get("quiet"), false); g.barred = _by(d.get("barred"), false); g.chat_next = maxi(_whole(d.get("chat_next")), 1); for e: Dictionary in g.chat: g.chat_next = maxi(g.chat_next, int(e.id) + 1)
	if d.get("answers") is Dictionary: for x: Variant in d.answers: if g.members.has(str(x)) and d.answers[x] is Array: g.answers[str(x)] = d.answers[x].slice(-int(num.answers)).filter(func(q: Variant) -> bool: return q is Array and q.size() == 2 and q[0] is String and q[1] is Dictionary)
	for k in buildings():
		if d.get("lv") is Array and k < d.lv.size(): g.lv[k] = _whole(d.lv[k], top_level())
		g.size_[k] = clampi(_whole(d.size[k]) if d.get("size") is Array and k < d.size.size() else g.members.size(), 1, int(num.members)); if d.get("given") is Array and k < d.given.size() and not g.full(k): g.given[k] = _by(d.given[k])
		if g.have(k) >= g.need(k): g.given[k] = {}
	g.won = _by(d.get("won")); g.raid = g._raid_from(d.get("raid"))
	if d.get("goals") is Array: for q: Variant in d.goals: if q is Dictionary and data.goals.has(str(q.get("kind", ""))) and g.goals.size() < int(num.goals_at_once): g.goals.append({kind = str(q.kind), need = maxi(1, _whole(q.get("need"))), by = _by(q.get("by")), done = maxf(0.0, _n(q.get("done"))), at = _n(q.get("at")), bonus = str(q.get("bonus")) if num.bonus.has(str(q.get("bonus"))) else ""})
	while g.goals.size() < int(num.goals_at_once): g._new_goal(g.goals.size(), 0.0)        # their time begins with the first request
	if d.get("log") is Array: for e: Variant in d.log: if e is Dictionary and g.log_.size() < int(num.log) and data.log.has(str(e.get("what", ""))): g.log_.append({who = str(e.get("who", "")).left(64), name = clean(str(e.get("name", ""))), what = str(e.what), k = _whole(e.get("k"), 11), n = _whole(e.get("n")), at = _n(e.get("at"))})
	if d.get("mail") is Dictionary: for x: Variant in d.mail: if g.mail.has(str(x)): g.mail[str(x)] = letters_(d.mail[x])
	return g
## A list of mail as it may be read by anybody.
static func letters_(v: Variant) -> Array:
	var out := []; if v is Array: for m: Variant in v.slice(-400): if m is Dictionary and m.get("what") in ["quarter", "raid", "goal", "shop", "chest", "rank"]: out.append({what = m.what, n = _whole(m.get("n"), bosses() - 1 if m.what != "rank" else MOST), minutes = clampf(_n(m.get("minutes")), 0.0, 6000.0), at = _n(m.get("at")), kind = str(m.get("kind", "")).left(40), damage = _by(m.get("damage"), false), hits = _by(m.get("hits")), roles = _by(m.get("roles")), supplies = _by(m.get("supplies")), coins = _whole(m.get("coins")), mats = _whole(m.get("mats"), 10000), late = m.get("late") is bool and m.late, roll = _whole(m.get("roll"), 0x7fffffff)})
	return out
func _raid_from(v: Variant) -> Dictionary:
	if not v is Dictionary or v.is_empty() or not v.get("parts") is Array or v.parts.size() != BARS: return {}
	var most := clampf(_n(v.get("most")), 0.0, 1e300); var hp := clampf(_n(v.get("hp")), 0.0, most); if hp <= 0.0 or not v.get("stage") in [PREPARE, FIGHT]: return {}
	return {n = _whole(v.get("n"), bosses() - 1), at = _n(v.get("at")), stage = v.stage, size = maxi(1, _whole(v.get("size"))), need = maxi(1, _whole(v.get("need"))), parts = v.parts.map(func(p: Variant) -> Dictionary: return _by(p)), hp = hp, most = most, damage = _by(v.get("damage"), false), hits = _by(v.get("hits")), quarters = _whole(v.get("quarters"), 3), boost = _whole(v.get("boost"), int(num.boost_most)), roles = _by(v.get("roles")), left = _by(v.get("left"), false), open = _whole(v.get("open"), int(num.open_most)), spot = _by(v.get("spot"))}
