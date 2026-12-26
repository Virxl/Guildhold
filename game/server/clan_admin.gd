extends RefCounted
## What the owner of the server can do while it runs, and the reports of players. There is no open port for it: admin.sh puts an order into the folder orders/ in the data folder,
## the server carries it out within a second and writes the answer beside it. An order is a text file, one word or name on each line: "silence", "Ben", "3".
## Reports stand in reports.jsonl, one on each line. reports_done.txt has the numbers of those that are dealt with.

const MOST := 20000000               # bytes of reports. Then the file is put aside as reports_1.jsonl, reports_2.jsonl and so on, and a new one begins with those that are still open
const AN_HOUR := 300                 # new reports, from everybody together
const WORDS := {reports = 1, report = 1, done = 1, status = 0, find = 1, silence = 2, unsilence = 1, ban = 1, unban = 1, rename = 2, "rename-clan" = 2, "rename-guild" = 2}        # how many belong to an order
var last := 0                        # the number of the last report
var hour := 0; var in_hour := 0; var most := MOST


func start(s: ClanServer) -> void:
	DirAccess.make_dir_recursive_absolute(s.folder + "/orders"); for r: Dictionary in _reports(s, true): last = maxi(last, int(r.n))
	for l: String in s._lines("reports_done.txt"): last = maxi(last, l.to_int())
func poll(s: ClanServer) -> void:
	for f in DirAccess.get_files_at(s.folder + "/orders"):
		if not f.ends_with(".do"): continue
		var path := s.folder + "/orders/" + f; var a: Array = Array(FileAccess.get_file_as_string(path).split("\n")).map(func(l: String) -> String: return l.strip_edges()); while not a.is_empty() and a[-1] == "": a.pop_back()
		if DirAccess.remove_absolute(path) != OK: continue        # one that cannot be taken away would be done again and again
		var says := _safe(order(s, a)); var g := FileAccess.open(path + ".tmp", FileAccess.WRITE); if g == null: continue
		g.store_string(says + "\n"); g.close(); DirAccess.rename_absolute(path + ".tmp", path.trim_suffix(".do") + ".done"); print("Admin: %s -> %s" % [_safe(" ".join(a)), says.get_slice("\n", 0)])
## Without signs that would do something to the window it is read in.
static func _safe(x: String) -> String:
	var out := ""; for c in x: var u := c.unicode_at(0); out += "?" if (u < 32 and u != 10) or (u >= 127 and u < 160) or (u >= 0x202a and u <= 0x202e) or (u >= 0x2066 and u <= 0x2069) else c
	return out


# ---- reports

func _file(s: ClanServer) -> String: return s.folder + "/reports.jsonl"
func keep(s: ClanServer, r: Dictionary) -> bool:
	var h := int(s.now() / 3600.0); if h != hour: hour = h; in_hour = 0
	if in_hour >= AN_HOUR: return false
	var p := _file(s); if FileAccess.file_exists(p) and FileAccess.get_size(p) > most: _aside(s, p)
	var f := FileAccess.open(p, FileAccess.READ_WRITE) if FileAccess.file_exists(p) else FileAccess.open(p, FileAccess.WRITE); if f == null: push_error("Cannot write " + p); return false
	r = {n = last + 1}.merged(r); f.seek_end(); var ok := f.store_string(JSON.stringify(r, "", false, true) + "\n"); f.close(); if ok: last += 1; in_hour += 1
	return ok
func _aside(s: ClanServer, p: String) -> void:
	var open := _reports(s); var i := 1; while FileAccess.file_exists("%s/reports_%d.jsonl" % [s.folder, i]): i += 1
	if DirAccess.copy_absolute(p, "%s/reports_%d.jsonl" % [s.folder, i]) != OK: return        # then it only grows
	var text := ""; for r: Dictionary in open.slice(-1000): text += JSON.stringify(r, "", false, true) + "\n"
	_put(p, text, "")
func _reports(s: ClanServer, all := false) -> Array:
	var out := []; if not FileAccess.file_exists(_file(s)): return out
	var done := {}; if not all: for l: String in s._lines("reports_done.txt"): done[l.to_int()] = true
	for l in FileAccess.get_file_as_string(_file(s)).split("\n", false): var j := JSON.new(); if j.parse(l) == OK and j.data is Dictionary and j.data.has("n") and not done.has(int(j.data.n)): out.append(j.data)
	return out
static func _when(t: float) -> String: return Time.get_datetime_string_from_unix_time(int(t), true).left(16)
static func _head(r: Dictionary) -> String:
	var what: String = {"line": "said: \"%s\"" % r.get("line", {}).get("text", ""), "player": "the player", "clan": "the guild %s" % r.clan_name}.get(r.kind, "?")
	return "%d  %s  %s: %s (%s), %s. Reported by %s" % [int(r.n), _when(float(r.at)), {"hate": "INSULTS OR HATE", "spam": "SPAM", "name": "BAD NAME", "other": "SOMETHING ELSE"}.get(r.why, "?"), r.name, str(r.who).c_escape(), what, r.by_name]


# ---- orders

func order(s: ClanServer, a: Array) -> String:
	var what: String = a[0] if a.size() > 0 else ""; var x: String = a[1] if a.size() > 1 else ""; var y: String = a[2] if a.size() > 2 else ""
	if a.size() - 1 > int(WORDS.get(what, 9)): return "Too many words. A name with spaces needs quotes: \"Red Fox\". Nothing was done."
	match what:
		"reports": var all := _reports(s, x == "all"); return "No open reports." if all.is_empty() else "\n".join(all.slice(-50).map(_head))
		"report": return _show(s, x.to_int())
		"done": return _done(s, x)
		"status": return "%s\nOpen reports: %d" % [JSON.stringify(s.stats()), _reports(s).size()]
		"find": return _find(s, x)
		"rename-clan", "rename-guild": return _rename_clan(s, x, y)
		"silence", "unsilence", "ban", "unban", "rename":
			var id := player(s, x); if id == "" or not s.players.has(id): return id if id != "" else "No player \"%s\". Use find to look for the id." % x
			return call("_" + what, s, id, y)
	return "Unknown order \"%s\"." % what
## Somebody by their id, by r and the number of a report for the one it is about, or by a name only one player has. Anything else in the answer says what is wrong.
func player(s: ClanServer, x: String) -> String:
	if _number(x): var r := _report_(s, x); return "No report %s." % x.substr(1) if r.is_empty() else str(r.who)
	if s.players.has(x): return x
	var all: Array = s.names.get(x.to_lower(), {}).keys(); return "" if all.is_empty() else all[0] if all.size() == 1 else "Several players have that name. Use the id:\n" + "\n".join(all.map(_who.bind(s)))
static func _number(x: String) -> bool: return x.length() > 1 and x[0] in ["r", "R"] and x.substr(1).is_valid_int()
func _report_(s: ClanServer, x: String) -> Dictionary:
	for r: Dictionary in _reports(s, true): if int(r.n) == x.substr(1).to_int(): return r
	return {}
func _who(id: String, s: ClanServer) -> String:
	var p: Dictionary = s.players[id]; var out := "%s  %s" % [id.c_escape(), p.name if p.name != "" else "(no name)"]; if s.clans.has(p.clan): out += "  in %s (%s)" % [s.clans[p.clan].g.name, p.clan]
	if float(p.get("silent", 0.0)) > s.now(): out += "  silenced until %s" % _when(float(p.silent))
	return out + ("  BANNED" if s.banned.has(id) else "") + ("  online" if s.here.has(id) else "  last seen %s" % _when(float(p.seen)))
func _find(s: ClanServer, x: String) -> String:
	if x == "": return "Find what?"
	var out := []; for id: String in s.players: if id == x or str(s.players[id].name).containsn(x): out.append("player  " + _who(id, s)); if out.size() >= 30: break
	for id: String in s.clans: var g: GuildState = s.clans[id].g; if id == x or g.name.containsn(x): out.append("guild    %s  %s  %d members" % [id, g.name, g.members.size()]); if out.size() >= 60: break
	return "Nothing found." if out.is_empty() else "\n".join(out)
func _show(s: ClanServer, n: int) -> String:
	for r: Dictionary in _reports(s, true):
		if int(r.n) != n: continue
		var out := [_head(r), "Guild: %s (%s)" % [r.clan_name, r.clan], "Description: %s" % r.about, "Notice: %s%s" % [r.notice, " (by %s)" % r.notice_by if r.notice != "" else ""], "Last messages:"]; for e: Dictionary in r.chat: out.append("  %s  %s: %s%s" % [_when(float(e.at)), e.name, e.text, "   [deleted]" if e.has("deleted") else ""])
		return "\n".join(out)
	return "No report %d." % n
func _done(s: ClanServer, x: String) -> String:
	if not x.is_valid_int(): return "Which report?"
	if x.to_int() < 1 or x.to_int() > last: return "No report %s." % x
	x = str(x.to_int()); if x in s._lines("reports_done.txt"): return "Report %s is closed already." % x
	return _add(s, "reports_done.txt", x, "Report %s is closed." % x)
func _add(s: ClanServer, file: String, line: String, says: String) -> String:
	var p := s.folder + "/" + file; var had := FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""; if had != "" and not had.ends_with("\n"): had += "\n"
	return _put(p, had + line + "\n", says)
func _put(p: String, text: String, says: String) -> String:
	var f := FileAccess.open(p + ".tmp", FileAccess.WRITE); if f == null or not f.store_string(text): return "Cannot write %s." % p
	f.close(); return says if DirAccess.rename_absolute(p + ".tmp", p) == OK else "Cannot write %s." % p


func _silence(s: ClanServer, id: String, y: String) -> String:
	if not y.is_valid_float() or float(y) <= 0.0: return "For how many days?"
	s.players[id].silent = s.now() + minf(float(y), 36500.0) * 86400.0; s.players_dirty = true; s._you(id); return "%s can write nothing until %s." % [s.players[id].name, _when(s.players[id].silent)]
func _unsilence(s: ClanServer, id: String, _y: String) -> String: s.players[id].erase("silent"); s.players_dirty = true; s._you(id); return "%s can write again." % s.players[id].name
func _ban(s: ClanServer, id: String, _y: String) -> String:
	if s.banned.has(id): return "%s is banned already." % s.players[id].name
	if not ClanServer.id_ok(id): return "The server does not let this id in any more."
	var out := _add(s, "banned.txt", "%s  # %s, %s" % [id, s.players[id].name, _when(s.now())], "%s is banned." % s.players[id].name); s._lists(); if s.banned.has(id): s.put_out(id)
	return out
func _unban(s: ClanServer, id: String, _y: String) -> String:
	if not s.banned.has(id): return "%s is not banned." % s.players[id].name
	var keep_ := Array(FileAccess.get_file_as_string(s.folder + "/banned.txt").split("\n", false)).filter(func(l: String) -> bool: return l.strip_edges().get_slice(" ", 0) != id); var out := _put(s.folder + "/banned.txt", "".join(keep_.map(func(l: String) -> String: return l + "\n")), "%s can play in guilds again." % s.players[id].name); s._lists(); return out
## The name stays, whatever their game says. Without a new name they get back their own.
func _rename(s: ClanServer, id: String, y: String) -> String:
	var n := GuildState.clean(y); var was: String = s.players[id].name
	if n == "":
		if not s.players[id].has("given"): return "Which name?"
		s.players[id].erase("given"); s.players_dirty = true; return "The name of %s is free again. It changes the next time they play." % was
	s.players[id].given = n; s._call(id, n)
	for k: ClanServer.Clan in s.clans.values():        # where the name stands already
		var g := k.g; var hit := false
		for q: Dictionary in [g.members, g.asked, g.invited]: if q.has(id): q[id].name = n; hit = true
		for e: Dictionary in g.chat + g.log_ + k.cut: if e.who == id: e.name = n; hit = true
		if hit: g.version += 1; s._touched(k)
	return "%s is now called %s." % [was, n]
func _rename_clan(s: ClanServer, x: String, y: String) -> String:
	var n := GuildState.clean(y); var about := _report_(s, x) if _number(x) else {}; if _number(x) and about.is_empty(): return "No report %s." % x.substr(1)
	var all: Array = ([about.clan] if s.clans.has(about.clan) else []) if not about.is_empty() else [x] if s.clans.has(x) else s.clans.keys().filter(func(id: String) -> bool: return s.clans[id].g.name.to_lower() == x.to_lower())
	if all.size() != 1: return "No guild \"%s\"." % x if all.is_empty() else "Several guilds have that name. Use the id: " + ", ".join(all)
	if n == "": return "Which name?"
	var k: ClanServer.Clan = s.clans[all[0]]; var was := k.g.name; k.g.name = n; k.g.version += 1; s._touched(k); return "%s is now called %s." % [was, n]
