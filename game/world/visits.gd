class_name Visits extends Node
## Shows in the full window what play/events.gd sends by: the visitor on the road, the sign over it, the choice of two, and the quiet line about what is running.
## The strip has no visitors; what came there waits for the window.

var main: Control
var game: Game
var ev: Events
var vista: Vista
var visitor := Visitor.new()
var sign_ := Visitor.Sign.new()
var line: Label
var offer: Offer
var seen := -1


func setup(m: Control) -> void:
	main = m; game = m.game; ev = game.feature("events"); vista = m.vista; vista.fx.add_child(visitor); vista.fx.move_child(visitor, 0); sign_.visible = false; sign_.z_index = 4; vista.fx.add_child(sign_)
	line = m._shadowed(Kit.text("", 13, Pal.MUTED)); line.position = Vector2(80, 82); m.hud.add_child(line); offer = Offer.new(); offer.position = Vector2(24, 112); m.add_child(offer); offer.chose.connect(func(i: int) -> void: _take(i)); seen = ev.serial if ev.now.is_empty() else -1


## The sign is up and asks to be seen.
func showing() -> bool: return sign_.visible or offer.visible


func tick() -> void:
	var busy: bool = not main.watching.is_empty() or vista.playing; ev.hold = busy; ev.quiet = vista.bubble.visible or main.speech.visible
	if ev.serial != seen: seen = ev.serial; offer.shut(); _enter()
	elif ev.now.is_empty(): offer.shut(); visitor.go(false)
	if busy and visitor.state == "in": visitor.position.x = Visitor.STOP.x
	visitor.visible = visitor.state != "" and not busy
	sign_.visible = visitor.ready_() and not ev.quiet and not ev.now.is_empty() and not offer.visible
	if sign_.visible: sign_.motion = game.settings.motion; sign_.kind = ev.now.kind; sign_.position = visitor.position - Vector2(0, 84 if ev.now.kind == "trader" or ev.now.get("back", false) else 74); sign_.queue_redraw()
	if offer.visible and (busy or main.card.visible or main.speech.visible or main.panels.visible): offer.shut()
	if offer.visible: offer.refresh(ev)
	if ev.paid > 0.0 and not busy: main._float("+" + Kit.cash(ev.paid), Vector2(Visitor.STOP.x, Visitor.STOP.y - 50)); main.sound.say("coin"); ev.paid = 0.0
	var s := ev.running(); if s != line.text: line.text = s


func _enter() -> void:
	if ev.now.is_empty(): visitor.visible = false; visitor.state = ""; return
	var fresh: bool = not ev.now.back and ev.now.left > ev.num.patience - 2.0; visitor.come(ev.now.kind, 40 + ev.serial % 40, main.seen.position.x, fresh, game.settings.motion, 2 if ev.now.back else 1)
	if fresh: main.sound.say("page")


func under(m: Vector2) -> Dictionary:
	if ev.now.is_empty() or not visitor.holds(m): return {}
	if main.talker > 0 and main.talker < vista.people.size() and absf(vista.people[main.talker].position.x - m.x) < 12: return {}        # somebody of the crew comes first
	return {what = "visit", say = ev.hint(), at = visitor.position - Vector2(0, 100 if sign_.visible else 70)}


## By a click on it or the E key.
func press(by_key := false) -> void:
	if ev.now.is_empty() or not visitor.ready_() or not main.watching.is_empty(): return
	if offer.visible: offer.shut(); return
	game.touch(); if ev.now.is_empty(): return
	if not ev.asks(): _take(0); return
	main.card.shut(); main.speech.visible = false
	if main.panels.visible: main.panels.shut()
	main.sound.say("tick"); var m: Dictionary
	if ev.now.kind == "hand": m = game.members()[ev.now.who]; m.i = ev.now.who
	else: var p := visitor.who; m = {name = ev.title(), trade = "", cloak = p.cloak, flame = Pal.EMBER, i = 40 + ev.serial % 40}
	offer.ask(m, ev)
	if by_key: offer.both[0].grab_focus.call_deferred()        # then the arrows and Space or Enter do the rest


func _take(choice: int) -> void:
	game.touch(); if ev.now.is_empty(): return
	var got := ev.take(choice); if got.is_empty(): return
	var at := visitor.position; offer.shut(); visitor.go(true); main.sound.say("coin"); vista.strike(at + Vector2(-8, -28)); main.slow = 1.0
	if got.supplies > 0.0: main._float("+$" + Events._n1(got.supplies), at + Vector2(-14, -62))


## Somebody at the road with an offer: who, what they say, and two buttons. Looks and sits like the speech of the crew.
class Offer extends PanelContainer:
	signal chose(i: int)
	var both: Array[Choice] = []
	func _init() -> void: visible = false; mouse_filter = MOUSE_FILTER_STOP; add_theme_stylebox_override("panel", Kit.panel()); custom_minimum_size.x = 392
	func shut() -> void: visible = false
	func ask(m: Dictionary, ev: Events) -> void:
		for c in get_children(): remove_child(c); c.queue_free()
		both.clear(); var all := Kit.col(8); add_child(Kit.pad(all, 14, 13, 14, 15)); add_child(Kit.Trim.new()); var h := Kit.row(14); all.add_child(h); h.add_child(Kit.Face.new(m, 72)); var v := Kit.col(2); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(v); var n := Kit.row(8); v.add_child(n); n.add_child(Kit.text(m.name, 15, Pal.CREAM, "bold")); if m.trade != "": n.add_child(Kit.text(m.trade, 13, Pal.FAINT))
		n.add_child(Kit.push()); var x := Kit.Icon.new("close", "Not now"); x.custom_minimum_size = Vector2(26, 22); x.pressed.connect(shut); n.add_child(x)
		var l := Kit.wrap(ev.data.kinds[ev.now.kind].says, 16, Pal.CREAM, "serif"); l.custom_minimum_size.x = 272; v.add_child(l); all.add_child(Kit.gap(0, 1))
		for i in 2: var b := Choice.new(); b.pressed.connect(func() -> void: chose.emit(i)); all.add_child(b); both.append(b)
		refresh(ev); visible = true; reset_size(); reset_size.call_deferred(); modulate.a = 0.0; create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
	func refresh(ev: Events) -> void:
		if ev.now.is_empty() or not ev.asks(): return
		var o := ev.options(); for i in 2: both[i].put(o[i][0], o[i][1], not o[i][2])


class Choice extends Button:
	var a := ""; var b := ""
	func _init() -> void: custom_minimum_size = Vector2(0, 52); mouse_default_cursor_shape = CURSOR_POINTING_HAND; Kit.card(self, false); add_theme_stylebox_override("disabled", Kit.flat(Color("2b1f1a"), 5, Color("493931")))
	func put(what: String, does: String, off: bool) -> void:
		if what == a and does == b and off == disabled: return
		a = what; b = does; disabled = off; queue_redraw()
	func _draw() -> void: draw_string(Kit.sans(true), Vector2(14, 22), a, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28, 14, Pal.FAINT if disabled else Pal.CREAM); draw_string(Kit.sans(), Vector2(14, 41), b, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28, 13, Pal.FAINT if disabled else Pal.MUTED)
