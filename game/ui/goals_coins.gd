class_name GoalsCoins extends Control
## What you see and hear when a goal is collected: coins that fly from where you clicked to your cash, or little stars for something that lasts.

const MANY := 15
const LAST := 0.62
const GAP := 0.02                    # between one coin and the next
const SAID := 1.6                    # how long the words stay
var from := Vector2.ZERO
var to := Vector2.ZERO
var stars := 0                       # this many of them are stars
var t := 0.0
var landed := false
var land := Callable()
var words := ""                      # what you got, rising beside the goal
var words_at := Vector2.ZERO
var words_from := 0.0


## Collect one goal, or all of them with "". at is where it was clicked. Nothing happens if there is nothing to collect.
static func take(main: Control, id_: String, at: Vector2) -> Dictionary:
	var game: Game = main.game; var g: Goals = game.feature("goals"); game.touch(); var got := g.collect(id_) if id_ != "" else g.collect_all()
	if got.steps == 0: return got
	var lasts: bool = got.income > 0 or got.train.max() > 0; main.sound.say("coin"); if lasts: main.sound.say("goal")
	main.slow = 1.0
	if not main.big: return got
	var say := ("+" if got.cash > 0.0 else "") + ", ".join(g.reward_text(got).split(", ").slice(0, 2)); var tr: Control = main.tracker; var by: Vector2 = tr.global_position + Vector2(tr.size.x + 24.0, tr.size.y * 0.5 + 8.0)        # beside the tracker, where nothing else is written
	if not game.settings.motion: main._float(say, main._to_world(by + Vector2(10, 0))); return got
	var c := GoalsCoins.new(); c.from = at; c.to = main.purse.get_global_rect().position + Vector2(22, 34); c.stars = 0 if not lasts else (MANY if got.cash <= 0.0 else 5); c.words = say; c.words_at = by; c.words_from = 0.0 if tr.get_global_rect().has_point(at) else LAST * 0.8
	c.land = func() -> void: main.sound.say("coin")
	main.add_child(c); return got


func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE; z_index = 5
func _process(d: float) -> void:
	t += d; queue_redraw()
	if not landed and t > LAST: landed = true; land.call()
	if t > maxf(LAST + MANY * GAP + 0.5, words_from + SAID): queue_free()


func _draw() -> void:
	var glow := clampf(1.0 - (t - LAST) / 0.8, 0.0, 1.0) if t > LAST else 0.0
	if glow > 0.0: draw_texture_rect(Pal.glow_tex(), Rect2(to - Vector2(70, 60), Vector2(190, 120)), false, Color(1.0, 0.75, 0.35, 0.55 * glow))
	var w := (t - words_from) / SAID
	if w > 0.0 and w < 1.0:
		var up := 26.0 * (1.0 - pow(1.0 - w, 3.0)); var a := minf(w * 12.0, clampf((1.0 - w) * 4.0, 0.0, 1.0)); var f := Kit.serif(); draw_string_outline(f, words_at - Vector2(0, up), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, Color(0.06, 0.03, 0.04, 0.7 * a)); draw_string(f, words_at - Vector2(0, up), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.89, 0.67, a))
	for i in MANY:
		var u := (t - i * GAP) / LAST
		if u <= 0.0 or u >= 1.0: continue
		var side := from + Vector2.from_angle(TAU * Pal.hash1(i * 3.7) ) * Vector2(96, 60) * (0.5 + Pal.hash1(i * 1.9)) + Vector2(0, -24); var s := u * u * (3.0 - 2.0 * u); var a := from.lerp(side, s); var p := a.lerp(side.lerp(to, s), s)        # out of the button first, then home
		var fade := minf(1.0, (1.0 - u) * 8.0); var r := 5.0 + 2.0 * Pal.hash1(i * 5.3)
		if i % MANY < stars: draw_colored_polygon(Kit.star(p, r + 3.0), Color(0.23, 0.12, 0.03, 0.8 * fade)); draw_colored_polygon(Kit.star(p, r + 1.6), Color(1.0, 0.86, 0.52, fade)); continue
		var turn := absf(cos(t * 11.0 + i)) * 0.7 + 0.3; draw_set_transform(p, 0.0, Vector2(turn, 1.0)); draw_circle(Vector2.ZERO, r + 1.2, Color(0.36, 0.20, 0.05, fade), true, -1, true); draw_circle(Vector2.ZERO, r, Color(0.96, 0.72, 0.28, fade), true, -1, true); draw_circle(Vector2(-r * 0.2, -r * 0.25), r * 0.55, Color(1.0, 0.89, 0.58, fade), true, -1, true); draw_set_transform(Vector2.ZERO)
