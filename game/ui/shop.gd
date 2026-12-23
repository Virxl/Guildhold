class_name Shop extends Control
## The page Upgrades: everything you can buy, as a grid of cards. What a card says is worked out in ShopGoods, how it looks is in ShopCard, the words are in shop.json.
## Buying never builds the page again. Cards are only added or moved when a section opens, and then they slide to their new places.

const GAP := 10.0
const LEAST := 178.0             # a card is at least this wide
const HEAD := 32.0               # the line on top that stays
const SECTION := 39.0            # a heading between the cards
const TOP := 14.0
const SIDE := 10.0               # room at the left and right for the light around a card

static var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://ui/shop.json"))
static var left_at := 0.0        # how far down you were when you last left this page

var game: Game
var panels: Panels
var cards := {}                  # id: its card
var goods: ShopGoods
var roll := ShopBits.Roll.new()
var sheet := Control.new()
var head := Control.new()
var over := Control.new()        # the soft edges at the top and bottom
var sky := ShopBits.Fly.new()
var many := ShopBits.Many.new()
var move: ShopBits.Move
var bands := []                  # rows of sections: {y, tall, first, heads = [{x, title, note}]}
var shape := []
var cols := 5
var wide := 190.0
var room := Vector2.ZERO
var wanted := ""
var held: ShopCard
var held_for := 0.0
var last_press := -9999
var tick := 0
var top_y := -2.0


func setup(g: Game, p: Panels) -> void:
	game = g; panels = p; goods = ShopGoods.new(g); room = p.page; if p.fixed == Vector2.ZERO: room.y = clampf(p.get_window().size.y / p.get_window().content_scale_factor - 170.0, 240.0, room.y)
	custom_minimum_size = room; size = room; cols = maxi(4, int((room.x + GAP) / (LEAST + GAP))); wide = (room.x - GAP * (cols - 1)) / cols; ShopCard.brief = false; ShopCard.across = wide - ShopCard.PAD * 2.0
	head.size = Vector2(room.x, HEAD); head.mouse_filter = MOUSE_FILTER_IGNORE; head.draw.connect(_draw_head); roll.position = Vector2(-SIDE, HEAD); roll.size = Vector2(room.x + SIDE + 18.0, room.y - HEAD); roll.add_child(sheet); p._thin_bar(roll.get_v_scroll_bar()); sheet.mouse_filter = MOUSE_FILTER_PASS; sheet.draw.connect(_draw_sheet)
	over.size = room; over.mouse_filter = MOUSE_FILTER_IGNORE; over.draw.connect(_draw_edges); sky.size = room
	for c: Control in [roll, over, head, sky]: add_child(c)
	many.chosen.connect(func() -> void: panels.wants.emit("sound", "tick"); refresh()); add_child(many); var right := room.x
	if p.fixed == Vector2.ZERO: var x := Kit.Icon.new("close", "Close"); x.pressed.connect(p.shut); add_child(x); x.size = x.custom_minimum_size; x.position = Vector2(room.x - 34.0, 0); right -= 46.0
	many.reset_size(); many.position = Vector2(right - many.size.x, 1.0); many.minimum_size_changed.connect(func() -> void: many.reset_size(); many.position.x = right - many.size.x)
	roll.get_v_scroll_bar().value_changed.connect(_rolled); _build(); refresh()
	if left_at > 0.0: _back.call_deferred()
	p.live.append(refresh)


func _back() -> void: await get_tree().process_frame; if is_instance_valid(roll) and roll.is_inside_tree(): roll.go(left_at, false)


# ---- the grid

func _now() -> Array: return [game.rules.can_renew(), (game.feature("raid") as Raid).open(), goods.businesses(cols), game.rules.renewals > 0]


## Puts every card in its place. Sections that fit beside each other share a row.
func _build() -> void:
	var first := shape.is_empty(); shape = _now(); var y := TOP; var at := 0; var all := {}; bands = []; var slide: bool = not first and game.settings.motion; var from := roll.scroll_vertical; var stay := 0.0
	if shape[0] and move == null: move = ShopBits.Move.new(); sheet.add_child(move); move.size = Vector2(room.x, ShopBits.Move.TALL); move.position = Vector2(SIDE, TOP); move.pressed.connect(func() -> void: panels.open("rebuild")); stay = 1.0
	elif not shape[0] and move: move.queue_free(); move = null; stay = -1.0
	if move: y += ShopBits.Move.TALL + GAP
	var order: Array[ShopCard] = []
	for s: Array in goods.list(cols):
		var kind: String = s[0]; var ids: Array = s[1]; var joins := at > 0 and at + ids.size() <= cols
		if not joins:
			if at > 0: y += ShopCard.TALL
			at = 0; var top_ := bands.is_empty() and move == null; if not top_: y += SECTION
			bands.append({y = y - (SECTION if not top_ else TOP), heads = [], first = top_})
		bands[-1].heads.append({x = at * (wide + GAP), title = words.heads[kind], kind = kind, note = ""})
		for id: String in ids:
			if at == cols: at = 0; y += ShopCard.TALL + GAP
			var c: ShopCard = cards.get(id); var new_ := c == null
			if new_: c = ShopCard.new(id, kind, goods.name_(kind, id)); c.pressed.connect(_press.bind(c)); c.button_down.connect(_down.bind(c)); c.focus_entered.connect(_focused.bind(c)); goods.fill(c)
			var to := Vector2(SIDE + at * (wide + GAP), y).round(); if new_ or c.size.x != wide: c.fit(wide)
			c.motion = game.settings.motion
			if new_:
				sheet.add_child(c); c.stamp = 0; c.position = to
				if slide: c.modulate.a = 0.0; c.create_tween().tween_property(c, "modulate:a", 1.0, 0.35).set_delay(0.10)
			elif slide and c.position != to: c.create_tween().tween_property(c, "position", to, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			else: c.position = to
			c.home = to; all[id] = c; order.append(c); at += 1
	for id: String in cards: if not all.has(id): cards[id].queue_free()
	cards = all; y += ShopCard.TALL + 14.0; sheet.custom_minimum_size = Vector2(room.x + SIDE * 2.0, y); sheet.size = sheet.custom_minimum_size; _neighbours(order); sheet.queue_redraw(); head.queue_redraw(); _notes()
	many.visible = game.rules.best >= 2 or game.rules.renewals > 0 or (game.feature("raid") as Raid).open()
	if not first and from > 4 and stay != 0.0: _stay.call_deferred(from + stay * (ShopBits.Move.TALL + GAP + SECTION))        # what you were looking at does not move away


func _stay(y: float) -> void: await get_tree().process_frame; if is_instance_valid(roll): roll.go(y, false)


func _neighbours(order: Array[ShopCard]) -> void:
	for i in order.size():
		var c := order[i]; c.focus_neighbor_left = c.get_path_to(order[maxi(0, i - 1)]); c.focus_neighbor_right = c.get_path_to(order[mini(order.size() - 1, i + 1)]); var up: Control = null; var down: Control = null
		for o in order:
			if o.home.y < c.home.y and (up == null or o.home.y > up.home.y or (o.home.y == up.home.y and absf(o.home.x - c.home.x) < absf(up.home.x - c.home.x))): up = o
			if o.home.y > c.home.y and (down == null or o.home.y < down.home.y or (o.home.y == down.home.y and absf(o.home.x - c.home.x) < absf(down.home.x - c.home.x))): down = o
		if up == null: up = move if move else many.list[-1] if many.visible else c
		c.focus_neighbor_top = c.get_path_to(up); c.focus_neighbor_bottom = c.get_path_to(down if down else c)
	if order.is_empty(): return
	if move: move.focus_neighbor_bottom = move.get_path_to(order[0])
	for b in many.list: b.focus_neighbor_bottom = b.get_path_to(move if move else order[0])


# ---- keeping it up to date

func _shown(c: ShopCard) -> bool: return c.home.y + ShopCard.TALL > roll.scroll_vertical - 4.0 and c.home.y < roll.scroll_vertical + roll.size.y + 4.0


func refresh() -> void:
	if not is_inside_tree(): return
	if _now() != shape and held == null and Time.get_ticks_msec() - last_press > 900: _build()        # nothing moves away from under a quick mouse
	var was := ShopCard.brief; tick += 1; for c: ShopCard in cards.values(): if _shown(c): _fill(c)
	if ShopCard.brief != was: for c: ShopCard in cards.values(): c.queue_redraw()
	if move: move.motion = game.settings.motion; var gain := panels._gain(); move.put((words.move.line % [gain, goods.perks.data.experience]) if gain < 1000 else words.move.line_big % [Game.fmt(gain / 100.0 + 1.0), goods.perks.data.experience])
	var b := int(game.rules.best_buy().k); var id := "s%d" % b if b >= 0 and game.rules.best >= 1 else ""; if wanted != "" and wanted != id: id = ""
	for c: ShopCard in cards.values(): if c.best != (c.id == id): c.mark(c.id == id)
	_notes()


func _fill(c: ShopCard) -> void: c.motion = game.settings.motion; goods.fill(c); c.stamp = tick
func _rolled(_v: float) -> void:
	for c: ShopCard in cards.values(): if c.stamp != tick and _shown(c): _fill(c)
	sky.position.y = 0.0; left_at = roll.scroll_vertical; over.queue_redraw(); var y: float = _top().get("y", -1.0); if y != top_y: top_y = y; head.queue_redraw(); sheet.queue_redraw()


## What stands beside a heading: the experience there is to spend.
func _notes() -> void:
	for b: Dictionary in bands: for h: Dictionary in b.heads:
		if h.kind != "perks": continue
		var p := goods.perks; var s: String = words.spend % p.left() if p.can_spend() else words.spend_none % [p.left(), int(p.data.experience)]; if s != h.note: h.note = s; sheet.queue_redraw(); head.queue_redraw()


func _process(d: float) -> void:
	roll.motion = game.settings.motion
	if held == null: return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or not held.is_hovered(): held = null; return
	held_for += minf(d, 0.05)
	if held_for > 0.45: held_for -= 0.12; _buy(held, true)


# ---- buying

func _down(c: ShopCard) -> void: if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): held = c; held_for = 0.0
func _press(c: ShopCard) -> void: _buy(c)
func _buy(c: ShopCard, again := false) -> void:
	last_press = Time.get_ticks_msec(); var got := goods.buy(c, panels.wants)
	if got.is_empty():
		if not again and c.state in [ShopCard.OPEN, ShopCard.NEXT]: c.shake()
		return
	refresh(); c.press_in(); if not game.settings.motion: return
	var m := c.home + Vector2(wide / 2.0 - SIDE, HEAD - roll.scroll_vertical); var said: String = got.say % Kit.cash(got.x) if got.x > 0.0 else got.say
	if got.big == "": sky.rise(c.id, m + Vector2(0, 38), got.x, got.say, Vector2(4.0, room.x - 4.0))
	if got.big != "" or got.fresh: sky.shine(m + Vector2(0, ShopCard.TALL / 2.0), Vector2(wide, ShopCard.TALL), got.big, said if got.big != "" else "", 0.7 if got.get("calm", false) else 1.25 if got.fresh else 1.0)
	if got.big != "" and not got.fresh: panels.wants.emit("sound", "bag")


# ---- showing the way

## The card that the step you are on asks for, or "": it is marked quietly, all the time.
func want(id: String) -> void:
	if id == wanted: return
	var first := wanted == "" and tick < 3; if cards.has(wanted): cards[wanted].ask_for(false)
	wanted = id if cards.has(id) else ""; if wanted == "": return
	cards[id].motion = game.settings.motion; cards[id].ask_for(true); _see(cards[id], not first)


## Bring a card into view and let it light up once.
func point(id: String) -> void:
	if not cards.has(id): return
	var c: ShopCard = cards[id]; c.motion = game.settings.motion; _see(c); c.call_out()


func _see(c: Control, soft := true) -> void:
	var y: float = c.home.y if c is ShopCard else c.position.y; var from := roll.to if roll.is_processing() else float(roll.scroll_vertical); var least := y + ShopCard.TALL + 16.0 - roll.size.y; var most := y - (SECTION if y > 100.0 else TOP) - 4.0
	if from < least or from > most: roll.go(clampf(from, minf(least, most), most), soft)


func _focused(c: ShopCard) -> void: if c.has_focus(true): _see(c)


## The arrow keys step into the grid even when nothing in it was chosen yet.
func _unhandled_key_input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or e.keycode not in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT] or not is_visible_in_tree() or cards.is_empty() or (panels.pop and panels.pop.visible): return
	var on := get_viewport().gui_get_focus_owner(); if on != null and is_ancestor_of(on) and on.has_focus(true): return
	var c: ShopCard = on if on is ShopCard else cards.get(wanted, null)
	if c == null: for o: ShopCard in cards.values(): if _shown(o): c = o; break
	if c: c.grab_focus(); _see(c); get_viewport().set_input_as_handled()


# ---- drawing

## The headings of the row of sections at the top stay in sight, on the line with the choice of how many to buy.
func _draw_head() -> void:
	var on := _top()
	if on.is_empty(): _title(head, 0.0, 25.0, words.title, "", 22); return
	for h: Dictionary in on.heads: _title(head, h.x, 25.0, h.title, h.note, 22)


func _top() -> Dictionary:
	var on := {}; for b: Dictionary in bands: if b.first or b.y <= roll.scroll_vertical: on = b
	return on


func _draw_sheet() -> void:
	var on := _top(); for b: Dictionary in bands: if b != on: for h: Dictionary in b.heads: _title(sheet, SIDE + h.x, b.y + 25.0, h.title, h.note, 20)


static func _title(on: Control, x: float, y: float, s: String, note: String, z: int) -> void:
	on.draw_string(Kit.serif(), Vector2(x + 1, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, Pal.CREAM); if note == "": return
	on.draw_string(Kit.sans(), Vector2(x + Kit.serif().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x + 14, y - 1), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.MUTED)


func _draw_edges() -> void:
	var c := Color("1c130f") if panels.fixed != Vector2.ZERO else Color("271a13"); var none := Color(c, 0.0); var w := room.x + 6.0
	if roll.scroll_vertical > 2: over.draw_polygon(PackedVector2Array([Vector2(-6, HEAD), Vector2(w, HEAD), Vector2(w, HEAD + 14), Vector2(-6, HEAD + 14)]), PackedColorArray([c, c, none, none]))
	if roll.scroll_vertical < roll.most() - 2.0: over.draw_polygon(PackedVector2Array([Vector2(-6, room.y - 20), Vector2(w, room.y - 20), Vector2(w, room.y), Vector2(-6, room.y)]), PackedColorArray([none, none, Color(c, 0.9), Color(c, 0.9)]))
