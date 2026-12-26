class_name GuildLink extends RefCounted
## The way to a clan. The game only ever talks to this: it reads `guild`, the last known copy, and asks for changes with send().
## local_guild.gd keeps the one true copy on this PC. An online link would do the same request on its copy at once, send it on, and take over
## whatever copy the server answers with: receive(). Nothing else in the game would change. See CLANS.md.
## Everything about other people's clans answers "offline" here. search(), requests() and invitations() say what is known now; an online link
## emits `changed` when more has arrived, and the page asks again.

signal changed

var me := ""                         # your player id, the same in every clan
var guild: GuildState
var kept: Array = []                # what a clan you are no longer in still owed you
var silent := 0.0                    # until when the clan server takes no messages from you, in its time
var seen_as := ""                    # the name others see, if the server does not let yours through


func online() -> bool: return false
## Whether whoever keeps the clan knows "mute", "report" and so on. An older server does not.
func can(what: String) -> bool: return what == "mute"
## What clans you have left still owed you. It is given once: afterwards it is yours.
func letters() -> Array: var out := kept; kept = []; return out
## Tell the people who run the server about a message (its id), a player or a clan. Why is one of the keys of "report_why" in guild.json.
func report(_kind: String, _id: String, _why: String) -> Dictionary: return GuildState._no("offline")
## Called every frame while you play. p gives your profile.
func poll(_p: Callable) -> void: pass
func close() -> void: pass
func unsaid() -> Array: return []        # rewards this game has, which the server does not know of yet
func now(t: float) -> float: return t        # the time of whoever keeps the clan, for the time on this PC
func tick(t: float) -> void: if guild: guild.tick(t)
func can_move() -> bool: return false
func move(_profile: Dictionary) -> Dictionary: return GuildState._no("offline")
func paid(_cost: float) -> void: pass         # what the last request has cost
func saved(_only: Variant = null) -> void: pass                    # the game is saved
func extra() -> Dictionary: return {}
func from_extra(_d: Variant) -> void: pass
func has() -> bool: return guild != null and guild.members.has(me)
## Your request. The answer is the one from GuildState.act(). An online link sends once(a), so that it can repeat a request that got no answer.
func send(_op: String, _a: Dictionary, _now: float) -> Dictionary: return GuildState._no("offline")
func create(_profile: Dictionary, _name: String, _colour: int, _crest: int, _now: float) -> Dictionary: return GuildState._no("offline")

# ---- other people's clans

## Clans whose name contains the text, or some with room if it is empty: what card() gives.
func search(_text: String) -> Array: return []
## The guilds that did most this week: {week, all, mine, count}. Empty until it is here. A server from 0.18 on also says how the last week ended: last = {week, all, mine}. Only if can("ranking").
func ranking() -> Dictionary: return {}
func join(_id: String, _profile: Dictionary, _now: float) -> Dictionary: return GuildState._no("offline")
func ask(_id: String, _profile: Dictionary, _now: float) -> Dictionary: return GuildState._no("offline")
## Take back what you have asked for.
func cancel(_id: String, _now: float) -> Dictionary: return GuildState._no("offline")
## The clans you have asked and that have not answered yet, as cards.
func requests() -> Array: return []
## The clans that would like to have you: cards with `by`, who invited you. join() takes one, refuse() does not.
func invitations() -> Array: return []
func refuse(_id: String, _now: float) -> Dictionary: return GuildState._no("offline")
## Invite somebody to your clan by their name.
func invite(_name: String, _now: float) -> Dictionary: return GuildState._no("offline")


## A newer copy has arrived.
func receive(d: Dictionary) -> bool:
	var g := GuildState.from_dict(d); if g == null or (guild and g.id == guild.id and g.version < guild.version): return false
	guild = g; changed.emit(); return true
## The request with a number of its own: the server counts it once, however often it arrives.
static func once(a: Dictionary) -> Dictionary: var out := a.duplicate(); out.rid = "%08x%08x" % [randi(), randi()]; return out
static func card(g: GuildState) -> Dictionary: return {medals = g.medals.duplicate(), id = g.id, name = g.name, colour = g.colour, crest = g.crest, pattern = g.pattern, about = g.about, level = g.level(), members = g.members.size(), room = g.room(), entry = g.entry}
