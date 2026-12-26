extends LocalGuild
## Stands in for online play in pictures and click tests only: it knows some made-up clans, and answers like a server would.

var clans: Array = []; var mine: Array = []; var calls: Array = []; var sent: Array = []


func _init() -> void:
	var names := ["Silver Oak", "Night Watch", "The Lantern Company", "Stonebridge", "Red Falcons", "Order of the Quiet River", "Copper Hill", "Greywater", "Winter Guard", "Free Traders", "Long Road", "Hearth and Iron"]
	var about := ["We raid every week. New players are welcome.", "Daily players, all bosses up to the Hill Giant.", "", "Small guild, relaxed, English and German.", "Please donate to the hall a few times a day.", "We are building the hall first and raid on weekends, everybody who plays regularly is welcome."]
	for i in names.size(): clans.append({id = "c%d" % i, name = names[i], colour = (i * 3) % 8, crest = i % 6, pattern = ["", "split", "", "stripes", "checks"][i % 5], about = about[i % 6], level = 14 - i, members = [18, 20, 7, 3, 12, 15][i % 6], room = 20, entry = ["open", "ask", "ask", "open", "closed"][i % 5], medals = [[3, 1, 0], [0, 0, 0], [0, 2, 4], [0, 0, 1], [0, 0, 0], [1, 0, 0]][i % 6], on = [2, 0, 0, 1][i % 4] if i < 5 else 0, ago = 86400.0 * [0, 0, 1, 0, 2, 3, 5, 6, 8, 9, 11, 20][i]})
	clans[3].barred = 81600.0; calls = [clans[4].merged({by = "Rowan", by_id = "x1"}), clans[9].merged({by = "Clara"})]; mine = [clans[2]]
func online() -> bool: return true
func can(_what: String) -> bool: return true
func report(kind: String, id: String, _why: String) -> Dictionary: sent.append([kind, id]); return {ok = true}
func _find(all: Array, id: String) -> Dictionary:
	for c: Dictionary in all: if c.id == id: return c
	return {}
func search(text: String) -> Array: return clans.filter(func(c: Dictionary) -> bool: return text == "" or str(c.name).containsn(text))
func requests() -> Array: return mine
## The made-up guilds, and yours among them or behind them.
var own_place := 4
func ranking() -> Dictionary:
	if guild == null: return {}
	var all := clans.slice(0, 11).map(func(c: Dictionary) -> Dictionary: return {id = c.id, name = c.name, colour = c.colour, crest = c.crest, pattern = c.pattern, level = c.level, members = c.members, medals = c.medals}); var you := {id = guild.id, name = guild.name, colour = guild.colour, crest = guild.crest, pattern = guild.pattern, level = guild.level(), members = guild.members.size(), medals = guild.medals}
	if own_place <= 20: all.insert(own_place - 1, you)
	for i in all.size(): all[i].place = i + 1; all[i].points = 1250 if i == 0 else maxi(1, 60 - i * 5)
	if own_place > 20: you.place = own_place; you.points = 1
	return {week = 1, all = all, mine = you if own_place > 0 else {}, count = 30, last = {week = 0, all = clans.slice(1, 4).map(func(c: Dictionary) -> Dictionary: return {id = c.id, name = c.name, colour = c.colour, crest = c.crest, pattern = c.pattern, place = clans.find(c), points = 60 - clans.find(c) * 14}), mine = {place = 7, points = 12, coins = 10} if own_place != 23 else {}}}
func invitations() -> Array: return calls
func ask(id: String, _p: Dictionary, _now: float) -> Dictionary: mine.append(_find(clans, id)); return {ok = true}
func cancel(id: String, _now: float) -> Dictionary: mine = mine.filter(func(c: Dictionary) -> bool: return c.id != id); return {ok = true}
func refuse(id: String, _now: float) -> Dictionary: calls = calls.filter(func(c: Dictionary) -> bool: return c.id != id); return {ok = true}
func invite(name_: String, _now: float) -> Dictionary: sent.append(name_); return {ok = true}
func join(id: String, p: Dictionary, now: float) -> Dictionary:
	var c := _find(clans, id); if c.is_empty() or has(): return GuildState._no("no_clan")
	var g := GuildState.found("boss", {name = "Rowan", role = 0, look = {}}, c.name, c.colour, c.crest, now - 9e5); g._add(me, p, now); guild = g; calls.clear(); mine.clear(); changed.emit(); return {ok = true}
