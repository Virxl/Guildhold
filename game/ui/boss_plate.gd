class_name BossPlate extends Button
## The sign over the boss in the town: which raid is on, how far along it is, and one button that does the next thing right here. A click beside the button opens the page Raid.

const WIDE := 288.0
const SLIM := 256.0                  # in a small window
signal act(what: String, arg: Variant)
var button := Kit.button("", "go", 15)
var name_ := ""
var v := 0.0
var right := ""
var line := ""
var blood := false                   # the bar is the health of the boss
var go := false                      # there is something to do here now
var what := ""                       # and what the button does: "supply", "attack", "page" or nothing
var arg: Variant = null
var tip := WIDE / 2                  # where the boss is, for the little point at the foot
var motion := true
var seen := 0.0
var called := 0.0
var had := ""


var wide := WIDE:
	set(x): if x != wide: wide = x; size.x = x; had = ""


func _init() -> void:
	Hud._bare(self); focus_mode = FOCUS_NONE; size = Vector2(WIDE, 56); button.focus_mode = FOCUS_NONE; button.pressed.connect(func() -> void: act.emit(what, arg)); add_child(button); set_process(false)


func put(raid: Raid) -> void:
	var w: Dictionary = Hud.words.raid; var g := raid.game; var at := raid.phase() if raid.open() else ""; var a: String = g.week_info(raid.target()).tower; var x := 0.0; var r := ""; var l := ""; var b := ""; var yes := false; var does := ""; var with: Variant = null; var help := ""
	match at:
		"": var short := maxi(1, Game.CLAN_FROM - g.upgrades()); l = Hud.words.gang_one if short == 1 else Hud.words.gang % short; a = Hud.words.next % a
		"none": a = w.none_title; l = w.none_line; b = w.none; yes = true; does = "page"; with = "company"
		"pick" when raid.next_start() > 0.0: a = w.next_title if raid.state().raid_won() else w.off_title; l = w.next_line % Perks.about(raid.next_start()); b = w.next; yes = true; does = "page"; with = "company"
		"pick": var mine := raid.may_start(); a = w.pick; l = w.pick_line if mine else w.pick_wait; b = w.choose if mine else w.view; yes = true; does = "page"; with = "raid"
		"prepare":
			x = raid.share(); r = w.supplies % int(x * 100.0); var k := next_supply(raid)
			if k >= 0:
				var s := raid.state(); var price := raid.supply_price(k); l = "%s %d / %d" % [GuildState.data.supplies[k].name, s.part(k), int(s.raid.need)]; b = w.bring % [raid.supply_count(k), Kit.cost(price)]; yes = raid.can_supply(k); does = "supply"; with = k
				help = w.bring_tip % [GuildState.data.supplies[k].name, Kit.cash(price)] + ("" if yes else "\n" + ShopGoods.when(g.rules, price))
		"fight":
			x = 1.0 - raid.share(); r = "%d%%" % ceili(x * 100.0); yes = raid.ready(); l = w.hits % [raid.hits(), raid.hits_most()] if yes else w.wait % Game.span(ceilf(raid.next_hit())); var part: float = raid.damage_now() / float(raid.state().raid.most) * 100.0; b = w.attack; does = "attack"; help = w.attack_tip % [Kit.num(raid.damage_now()), ShopGoods.num(part)]
	disabled = not raid.open(); tooltip_text = Hud.words.gang_help if disabled else Hud.words.open; mouse_default_cursor_shape = CURSOR_ARROW if disabled else CURSOR_POINTING_HAND
	x = snappedf(x, 0.002); var key := "%s|%s|%s|%s|%s|%s|%s|%s" % [a, x, r, l, b, yes, at, help]; if key == had: return
	had = key; var fresh := name_ != a or blood != (at == "fight"); name_ = a; v = x; right = r; line = l; go = yes; what = does; arg = with; blood = at == "fight"; if fresh or not motion or not is_visible_in_tree(): seen = v
	else: set_process(true)
	button.visible = b != ""; button.text = b; button.disabled = not yes; button.tooltip_text = help; Kit.paint(button, "go" if yes else "soft")
	size.y = 56.0 if b == "" else 104.0; var bw := maxf(116.0, button.get_combined_minimum_size().x); button.size = Vector2(bw, 34); button.position = Vector2(wide - bw - 12, size.y - 45.0)
	if b != "" and Kit.sans().get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > wide - bw - 42.0: line = l.get_slice(" ", l.get_slice_count(" ") - 3) + " / " + l.get_slice(" ", l.get_slice_count(" ") - 1) if at == "prepare" else l.trim_suffix(" attacks")
	queue_redraw()


## The supply that is furthest behind and can be brought now; if you can pay for none, the cheapest one that is still needed.
static func next_supply(raid: Raid) -> int:
	var s := raid.state(); var all: Array = range(Raid.BARS).filter(func(b: int) -> bool: return not raid.supply_full(b)); if all.is_empty(): return -1
	all.sort_custom(func(a: int, b: int) -> bool: return [not raid.can_supply(a), 0.0 if raid.can_supply(a) else raid.supply_price(a), s.part(a), a] < [not raid.can_supply(b), 0.0 if raid.can_supply(b) else raid.supply_price(b), s.part(b), b]); return all[0]


## The step you are on is done here.
func call_out() -> void: called = 1.6; set_process(true); queue_redraw()


func _process(d: float) -> void:
	seen = v if absf(seen - v) < 0.002 or not motion else lerpf(seen, v, 1.0 - exp(-d * 7.0)); called = maxf(0.0, called - d); queue_redraw(); if seen == v and called <= 0.0: set_process(false)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); var f := Kit.serif(); var hot := is_hovered() and not disabled; var s := Kit.tab(1 if hot else 0); s.bg.a = 0.95; var edge := Pal.GOLD if hot or go else Pal.GOLD_D
	if called > 0.0: for i in 3: draw_style_box(Kit.flat(Color(1.0, 0.74, 0.32, 0.16 * minf(1.0, called * 1.5)), 10 + i * 3), r.grow(3.0 + i * 4.0))
	var x := clampf(tip, 20.0, size.x - 20.0); s.frame = edge; draw_style_box(s, r); draw_colored_polygon(PackedVector2Array([Vector2(x - 9, size.y - 1), Vector2(x + 9, size.y - 1), Vector2(x, size.y + 8)]), edge); draw_colored_polygon(PackedVector2Array([Vector2(x - 7.4, size.y - 1.5), Vector2(x + 7.4, size.y - 1.5), Vector2(x, size.y + 6)]), s.bg)
	var z := 20; var room := size.x - 28.0 - (54.0 if blood else 118.0 if right != "" else 0.0); while z > 14 and f.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > room: z -= 1
	draw_string(f, Vector2(14, 25), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, z, Pal.CREAM); if right != "": draw_string(Kit.sans(true), Vector2(0, 24), right, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 14, 15, Pal.CREAM)
	if right == "": draw_string(Kit.sans(), Vector2(14, 45), line, HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, 14, Pal.MUTED); return
	var b := Rect2(14, 36, size.x - 28, 12); draw_style_box(Kit.flat(Pal.DEEP, 6, Pal.LINE), b.grow(1)); if seen > 0.0: draw_style_box(Kit.flat(Color("e06a56") if blood else Color("6f9be0"), 6), Rect2(b.position, Vector2(maxf(12.0, b.size.x * seen), 12))); draw_rect(Rect2(b.position + Vector2(6, 2), Vector2(maxf(0.0, b.size.x * seen - 12.0), 2.5)), Color(1, 1, 1, 0.28))
	if blood: for i in [0.25, 0.5, 0.75]: draw_line(Vector2(b.position.x + b.size.x * i, 36), Vector2(b.position.x + b.size.x * i, 48), Color(Pal.DEEP, 0.8), 1.4)
	draw_string(Kit.sans(), Vector2(14, 81), line, HORIZONTAL_ALIGNMENT_LEFT, size.x - 40.0 - button.size.x, 14, Pal.CREAM if go else Pal.MUTED)
