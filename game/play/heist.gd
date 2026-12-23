class_name Heist extends Feature
## The plan for the week's job. Every target can be done in three ways, and every way needs three people. How well they know the work decides what the plan brings in on Sunday.
## It never fails, and doing nothing costs little: the gang then picks for itself. All the numbers and words are in heist.json.
## Whoever fills a place is a number: 0 is you, 1 to 11 are the gang, -1 is nobody. Only skill() and members() know who is behind it, so that a place can belong to another player later.

const PLACES := 3
const KEEP := 60                 # results kept, for somebody who comes back after a year
const MOST := 1000000

var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/heist.json"))
var n: Dictionary = data.rules
var ui: Dictionary = data.ui
var opened := false              # there are enough people for a plan
var seen := false                # this week's plan has been looked at
var done := 0                    # jobs planned or not, since this began: the gang gets used to it, and the work gets harder
var way := -1                    # the way chosen for this week, or -1
var teams: Array[Array] = []     # for each of the three ways, who is on its three jobs
var held := 0.0                  # what the hideout made before it was moved this week, so that moving on Sunday costs nothing
var paid := -1                   # the last week that was paid
var log_: Array = []             # {n, way, who, fit, hours, cash, planned}: what happened, newest last
var _rate := 0.0
# only while the panel is open
var asking := -1                 # the job you are choosing somebody for
var voice := 0                   # whose turn it is to say something


func id() -> String: return "heist"


func reset() -> void: opened = false; done = 0; paid = -1; log_ = []; _rate = 0.0; voice = 0; _clear()
func _clear() -> void:
	seen = false; way = -1; held = 0.0; asking = -1; teams = []
	for i in PLACES: teams.append([-1, -1, -1])


func to_dict() -> Dictionary: return {opened = opened, seen = seen, done = done, week = game.week_n, way = way, teams = teams, held = held, paid = paid, log = log_}


func from_dict(d: Dictionary) -> void:
	reset(); opened = d.get("opened") is bool and d.opened; done = clampi(int(clampf(Game._n(d, "done", 0.0), 0.0, MOST)), 0, MOST); paid = clampi(int(clampf(Game._n(d, "paid", -1.0), -1.0, MOST)), -1, game.week_n - 1)
	if d.get("log") is Array:
		for x: Variant in d.log.slice(-KEEP): var e := _read(x); if not e.is_empty(): log_.append(e)
	if int(clampf(Game._n(d, "week", -1.0), -1.0, MOST)) != game.week_n: return        # a plan for another week
	seen = d.get("seen") is bool and d.seen; held = maxf(0.0, Game._n(d, "held", 0.0)); way = _whole(d.get("way"), -1, PLACES - 1)
	if d.get("teams") is Array: for w in mini(PLACES, d.teams.size()): teams[w] = _team(d.teams[w], game.crew)


static func _whole(v: Variant, low: int, high: int) -> int:
	if not (v is float or v is int) or not is_finite(float(v)): return low
	return int(v) if float(v) >= low and float(v) <= high else low


## Three places from the save file. Nobody is in two of them, and nobody is there who has not joined.
static func _team(v: Variant, most: int) -> Array:
	var out := [-1, -1, -1]
	if v is Array: for j in mini(PLACES, v.size()): var who := _whole(v[j], -1, most); if who not in out: out[j] = who
	return out


static func _read(x: Variant) -> Dictionary:
	if not x is Dictionary or not x.get("fit") is Array or x.fit.size() != PLACES: return {}
	return {n = _whole(x.get("n"), 0, MOST), way = _whole(x.get("way"), 0, PLACES - 1), who = _team(x.get("who"), 11), fit = x.fit.map(func(f: Variant) -> int: return _whole(f, 0, 2)), hours = clampf(Game._n(x, "hours", 0.0), 0.0, 24.0), cash = maxf(0.0, Game._n(x, "cash", 0.0)), planned = x.get("planned") is bool and x.planned}


# ---- who can do what

func ready() -> bool: return opened and game.crew >= int(n.crew)
func ways(week_ := -1) -> Array: var w: Dictionary = game.week_info(week_); return data.ways.get(w.get("silhouette", ""), data.ways.train)
func people() -> int: return game.crew + 1


## How good somebody is at a kind of work. You know a bit of everything.
func skill(who: int, kind: int) -> int:
	if who < 0: return 0
	if who == 0: return int(n.you[0]) + int(float(n.you[1]) * sqrt(done)) + mini(game.rules.renewals, int(n.you[2]))
	var c: Variant = game.feature("crew"); return c.level(who - 1, kind) if c != null else 1


## The level a job asks for. It grows more slowly than somebody who does this work every day.
func need(w: Dictionary) -> int: return maxi(1, roundi((float(n.need[0]) + float(n.need[1]) * sqrt(done)) * float(n[w.trait][0] if w.trait in ["easy", "big"] else 1.0)))
func match_(w: Dictionary, j: int, who: int) -> float: return float(n.empty) if who < 0 else clampf(skill(who, int(w.jobs[j].kind)) / float(need(w)), float(n.empty), 1.0)
## 0 is a good fit, 1 fair, 2 weak.
func fit(w: Dictionary, j: int, who: int) -> int: var m := match_(w, j, who); return 0 if who >= 0 and m >= float(n.fits[0]) else (1 if m >= float(n.fits[1]) else 2)


## The three who do this way best together.
func best_team(w: Dictionary) -> Array:
	var worth: Array[PackedFloat64Array] = []; var out := [-1, -1, -1]; var most := -1.0
	for j in PLACES:
		var row := PackedFloat64Array()
		for who in people(): row.append(match_(w, j, who) + 1e-5 * skill(who, int(w.jobs[j].kind)))
		worth.append(row)
	for a in people():
		for b in people():
			if b == a: continue
			for c in people():
				if c == a or c == b: continue
				var x := worth[0][a] + worth[1][b] + worth[2][c]; if x > most: most = x; out = [a, b, c]
	return out


# ---- what it brings in

## How ready the gang will be on Sunday if you go on as you have this week. What the others will do is known already.
func grade() -> int:
	var f := game.week_done(); var all := (game.week_end - game.week_start) / 3600.0; var own := game.rules.effort_week; var sum := maxf(40.0, own + (1.0 - f) * all * (0.7 if f < 0.1 else clampf(own / maxf(1.0, f * all), 0.0, 1.0)))
	for i in range(1, 12): sum += maxf(40.0, game.effort_of(i, game.week_end))
	return Rules.stage_for(sum)
func _common(g: int, w: Dictionary) -> float: return float(n.base) * (float(n.ready[0]) + float(n.ready[1]) * clampi(g + (int(n.steps) if w.trait == "ready" else 0), 0, 10 + int(n.steps))) * (1.0 + minf(float(n.weeks[1]), float(n.weeks[0]) * done))
## Hours of cash for a plan, when the gang is this ready. Never less than if you had left it to them.
func hours(w: Dictionary, team: Array, g: int) -> float:
	var sum := 0.0
	for j in PLACES: sum += match_(w, j, team[j])
	return maxf(hours_alone(g), _common(g, w) * (float(n.least) + (1.0 - float(n.least)) * sum / PLACES) * float(n[w.trait][1] if w.trait in ["easy", "big"] else 1.0))
## The same if you never made a plan.
func hours_alone(g: int) -> float: return _common(g, {"trait": ""}) * float(n.alone)


## Sunday. Called once for each finished week, also for those you were away for.
func week(w: Dictionary) -> void:
	var at := int(w.n)
	if at <= paid: return
	paid = at
	if ready():
		var planned := way >= 0 and int(teams[way].max()) >= 0; var all := ways(at); var pick := way if way >= 0 else int(game._roll(12, at, 5.0) * 2.999); var plan: Dictionary = all[pick]; var team: Array = teams[pick].duplicate() if planned else _whoever(at)
		var h := hours(plan, team, int(w.stage)) if planned else hours_alone(int(w.stage)); var sum := Rules._mul(maxf(held, game.rules.rate()), h * 3600.0); game.rules._credit(sum)
		log_.append({n = at, way = pick, who = team, fit = range(PLACES).map(func(j: int) -> int: return fit(plan, j, team[j])), hours = h, cash = sum, planned = planned}); if log_.size() > KEEP: log_.pop_front()
		if planned: _extra(plan, team, at)
		done = mini(MOST, done + 1)
	_clear()


## Three of the gang who have nothing better to do.
func _whoever(at: int) -> Array:
	var all: Array = range(1, game.crew + 1); all.sort_custom(func(a: int, b: int) -> bool: return game._roll(a, at, 6.0) < game._roll(b, at, 6.0)); return all.slice(0, PLACES)


func _extra(plan: Dictionary, team: Array, at: int) -> void:
	match plan.trait:
		"trust": var o: Variant = game.feature("orders"); if o != null: o.goodwill[at % 12] = mini(MOST, o.goodwill[at % 12] + int(n.trust)); game.boosts()
		"learn":
			var c: Variant = game.feature("crew"); if c == null: return
			for j in PLACES: if team[j] > 0: c.hours[team[j] - 1][int(plan.jobs[j].kind)] += float(n.practice)
			c.version += 1; c.settle()


func passed(_seconds: float, _here: bool) -> void:
	_rate = game.rules.rate()
	if not opened and game.crew >= int(n.crew) and game.now() - game.started >= float(n.after_minutes) * 60.0: opened = true
func rebuilt() -> void: held = maxf(held, _rate)


# ---- what you decide

func choose(w: int) -> void: way = clampi(w, 0, PLACES - 1)
## Put somebody on a job. If they had another one, the two change places.
func put(j: int, who: int) -> void:
	if way < 0 or who > game.crew: return
	var t := teams[way]; var other := t.find(who) if who >= 0 else -1
	if other >= 0: t[other] = t[j]
	t[j] = who; voice = j
func put_best() -> void: if way >= 0: teams[way] = best_team(ways()[way]); voice = 0


# ---- words

static func about(h: float) -> String: return ("%.1f" % h).trim_suffix(".0") + (" hour" if absf(h - 1.0) < 0.05 else " hours")
static func _small(s: String) -> String: return s.left(1).to_lower() + s.substr(1)
func trait_line(w: Dictionary) -> String: var s: String = data.traits[w.trait]; return s % int(n.trust) if w.trait == "trust" else s
func kind_name(kind: int) -> String: var c: Variant = game.feature("crew"); return c.words.kinds[kind].name if c != null else ""
func name_of(who: int, m: Array) -> String: return ui.you if who == 0 else m[who].name


## What one of the three says about their job. You say nothing, and neither do people without a name.
func line_of(w: Dictionary, team: Array, m: Array) -> Array:
	if game.settings.solo: return []
	for i in PLACES:
		var j := (voice + i) % PLACES
		if team[j] > 0: return [m[team[j]].name, data.weak[int(w.jobs[j].kind)] if fit(w, j, team[j]) == 2 else w.jobs[j].says]
	return []


## How one job of a finished week went.
func went(e: Dictionary, j: int, m: Array) -> String:
	var job: Dictionary = ways(e.n)[e.way].jobs[j]; return ui.nobody % job.name if e.who[j] < 0 else "%s %s" % [name_of(e.who[j], m), job.rough if e.fit[j] == 2 else job.good]


# ---- the screen

func mark(where: String) -> bool: return where == "company" and ready() and not seen


## After Sunday: how each job went, on the card that shows the week's result.
func panel(where: String, box: Control, _panels: Panels) -> void:
	if where != "lit" or game.road.is_empty(): return
	var from := int(game.road[game.unseen].n) if game.unseen >= 0 and game.unseen < game.road.size() else int(game.road[-1].n); var all := log_.filter(func(x: Dictionary) -> bool: return int(x.n) >= from)
	if all.is_empty(): return
	var e: Dictionary = all[-1]; var w: Dictionary = ways(e.n)[e.way]; var m := game.members(); var cash := 0.0; var h := 0.0
	for x: Dictionary in all: cash += x.cash; h += x.hours
	var v := Kit.col(7); v.add_child(Kit.rule()); var top := Kit.row(8); top.add_child(Kit.wrap(ui.result_many % all.size() if all.size() > 1 else ((ui.result if e.planned else ui.result_auto) % _small(w.name)), 14, Pal.CREAM, "bold")); top.add_child(Kit.text(ui.paid % Game.fmt(cash), 16, Pal.EMBER, "bold")); v.add_child(top)
	for j in PLACES:
		var r := Kit.row(9); var who: int = e.who[j]
		if who >= 0: m[who].i = who; r.add_child(Kit.Face.new(m[who], 30))
		else: r.add_child(Empty.new(30))
		var l := Kit.wrap(went(e, j, m), 14, Pal.CREAM.darkened(0.06)); l.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.add_child(l); v.add_child(r)
	if e.planned and ui.got.has(w.trait): v.add_child(Kit.wrap(ui.got[w.trait] % [game.week_info(e.n).town, int(n.trust)] if w.trait == "trust" else ui.got[w.trait], 13, Pal.GOOD))
	box.add_child(v); box.move_child(v, -2)


## A place nobody has been picked for.
class Empty extends Control:
	func _init(z := 36.0) -> void: custom_minimum_size = Vector2(z, z); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func _draw() -> void: var c := Color("887166"); draw_rect(Rect2(Vector2(0.75, 0.75), size - Vector2(1.5, 1.5)), c, false, 1.5); var m := size / 2; draw_line(m - Vector2(5, 0), m + Vector2(5, 0), c, 1.8, true); draw_line(m - Vector2(0, 5), m + Vector2(0, 5), c, 1.8, true)


## The Job tab: what is robbed and when, how it is done, and who does what. Panels hands over the tab and adds where you help below it.
## True if there is room for more below.
func job(panels: Panels) -> bool:
	var box := panels.body; seen = true
	if not panels.visible: asking = -1; voice = (voice + 1) % PLACES
	var all := ways(); var m := game.members(); var again := func() -> void: if panels.kind == "company" and panels.tab == 1: panels.open("company")
	for i in m.size(): m[i].i = i
	if way < 0: asking = -1
	if asking >= 0: _ask(all[way], m, box, again); return false
	var cards := Kit.row(8); box.add_child(cards)
	for i in PLACES: cards.add_child(_way(all[i], i, again))
	if way < 0:
		var hint := Kit.wrap("", 14, Pal.MUTED); box.add_child(hint); var say := func() -> void: hint.text = ui.none % about(hours_alone(grade()))
		say.call(); panels.live.append(say); return true
	var w: Dictionary = all[way]; var team: Array = teams[way]; var list := Kit.col(4); box.add_child(list)
	for j in PLACES: list.add_child(_place(w, j, team[j], m, again))
	var says := line_of(w, team, m)
	if not says.is_empty(): var q := Kit.text("“%s”  %s" % [says[1], str(says[0]).split(" ")[0]], 14, Pal.MUTED, "serif"); q.clip_text = true; list.add_child(Kit.pad(q, 2, 3, 0, 0))
	var foot := Kit.row(12); var t := Kit.col(0); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; var a := Kit.text("", 16, Pal.CREAM, "bold"); var b := Kit.text("", 13, Pal.MUTED); t.add_child(a); t.add_child(b); foot.add_child(t)
	var go := Kit.button(ui.best, "go" if -1 in team else "soft", 14); go.custom_minimum_size = Vector2(118, 38); go.size_flags_vertical = Control.SIZE_SHRINK_CENTER; go.pressed.connect(func() -> void: game.touch(); put_best(); again.call()); foot.add_child(go); box.add_child(foot)
	var sum := func() -> void: var h := hours(w, team, grade()); a.text = ui.take % about(h); b.text = ui.take_line % Game.fmt(Rules._mul(maxf(held, game.rules.rate()), h * 3600.0))
	sum.call(); panels.live.append(sum); return true


## One of the three ways, as a card.
func _way(w: Dictionary, i: int, again: Callable) -> Button:
	var b := Button.new(); Kit.card(b, way == i); b.custom_minimum_size = Vector2(0, 122); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; var v := Kit.col(3)
	var h := Kit.row(0); var name_ := Kit.wrap(w.name, 14, Pal.CREAM, "bold"); h.add_child(name_); if way == i: var tick := Kit.Tick.new(); tick.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; h.add_child(tick)
	v.add_child(h); v.add_child(Kit.wrap(w.line, 12, Pal.MUTED)); v.add_child(Kit.push()); v.get_child(-1).size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(Kit.wrap(trait_line(w), 12, Pal.GOOD)); _fill(b, v, 11, 8)
	b.pressed.connect(func() -> void: game.touch(); choose(i); again.call()); return b


## One of the three jobs, with who does it and how well that suits them.
func _place(w: Dictionary, j: int, who: int, m: Array, again: Callable) -> Button:
	var b := Button.new(); Kit.card(b, false); b.custom_minimum_size = Vector2(0, 44); b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; var h := Kit.row(10); var kind := int(w.jobs[j].kind)
	h.add_child(Kit.Face.new(m[who], 36) if who >= 0 else Empty.new(36)); var v := Kit.col(-2); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.size_flags_vertical = Control.SIZE_SHRINK_CENTER; v.add_child(Kit.text(w.jobs[j].name, 14, Pal.CREAM, "bold")); v.add_child(Kit.text("%s  ·  %s" % [ui.choose if who < 0 else name_of(who, m), kind_name(kind)], 13, Pal.MUTED)); h.add_child(v)
	var r := Kit.col(-2); r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if who >= 0: r.add_child(_fit(fit(w, j, who), 13))
	r.add_child(Kit.text(ui.needs % need(w) if who < 0 else ui.level % [skill(who, kind), need(w)], 12, Pal.FAINT))
	for l: Label in r.get_children(): l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(r); _fill(b, h, 6, 0, 12); b.pressed.connect(func() -> void: game.touch(); asking = j; again.call()); return b


func _fit(f: int, size: int) -> Label: return Kit.text(ui.fits[f], size, [Pal.GOOD, Pal.CREAM, Color("e79a78")][f], "bold")


## Lay something over a button without taking its clicks.
static func _fill(b: Button, c: Control, x: int, y: int, right := -1) -> void:
	var p := Kit.pad(c, x, y, right if right >= 0 else x, y); p.set_anchors_preset(Control.PRESET_FULL_RECT); b.add_child(p); p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for q in p.find_children("*", "Control", true, false): (q as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


## Who should do it? Everybody, the best first.
func _ask(w: Dictionary, m: Array, box: Control, again: Callable) -> void:
	var j := asking; var kind := int(w.jobs[j].kind); var team: Array = teams[way]
	var back := Kit.link(ui.back); back.pressed.connect(func() -> void: asking = -1; again.call()); box.add_child(back)
	var t := Kit.col(1); t.add_child(Kit.text(ui.who % _small(w.jobs[j].name), 18, Pal.CREAM, "serif")); t.add_child(Kit.text(ui.who_line % [kind_name(kind), need(w)], 13, Pal.MUTED)); box.add_child(t)
	var list := GridContainer.new(); list.columns = 2; list.add_theme_constant_override("h_separation", 8); list.add_theme_constant_override("v_separation", 5); box.add_child(list)
	var order: Array = range(people()); order.sort_custom(func(a: int, b: int) -> bool: var x := skill(a, kind); var y := skill(b, kind); return x > y if x != y else a < b)
	for who: int in order:
		var b := Button.new(); Kit.card(b, team[j] == who); b.custom_minimum_size = Vector2(0, 58 if team.has(who) and team[j] != who else 50); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; var h := Kit.row(9); h.add_child(Kit.Face.new(m[who], 38)); var v := Kit.col(-1); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var other := team.find(who); v.add_child(Kit.text(name_of(who, m), 14, Pal.CREAM, "bold")); var l := Kit.row(6); l.add_child(_fit(fit(w, j, who), 13)); l.add_child(Kit.text(ui.cell % skill(who, kind), 13, Pal.MUTED)); v.add_child(l)
		if other >= 0 and other != j: var busy := Kit.text(ui.busy % _small(w.jobs[other].name), 12, Pal.FAINT); v.add_child(busy)
		h.add_child(v); if team[j] == who: h.add_child(Kit.Tick.new())
		_fill(b, h, 6, 0, 10); b.pressed.connect(func() -> void: game.touch(); put(j, who); asking = -1; again.call()); list.add_child(b)
