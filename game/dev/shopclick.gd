extends "res://dev/winhands.gd"
## Buys on the page Upgrades with a real mouse and keyboard: wt.sh shop check shopclick --save=user://shopclick.json [--strip] [--window=960x560]
var g: Game; var r: Rules; var raid: Raid; var clicks: Clicks
func card(id: String) -> ShopCard: return shop().cards.get(id)
func seen(c: Control) -> bool: return shop().roll.get_global_rect().grow(2.0).encloses(c.get_global_rect())
func press(id: String) -> void: shop()._see(card(id), false); await wait(0.1); await click(mid(card(id)))
func mouse(down: bool, at: Vector2) -> void: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at * main.K; e.global_position = e.position; Input.parse_input_event(e); await get_tree().process_frame
func calm() -> void: shop().last_press = -9999; await wait(0.7)
## Nothing on top of anything else, everything as wide as the page, and no word wider than its card.
func tidy(what: String) -> void:
	await wait(0.5); var all: Array = shop().cards.values(); var right := 0.0; var clash := 0; var long := ""
	for c: ShopCard in all:
		right = maxf(right, c.position.x + c.size.x); var in_ := c.size.x - ShopCard.PAD * 2.0
		for o: ShopCard in all: if o != c and Rect2(o.position, o.size).intersects(Rect2(c.position, c.size)): clash += 1; print("DONE clash ", c.id, c.position, c.home, " ", o.id, o.position, o.home)
		var a := c.line(); if ShopCard.wide(a, c.face(a)[0], c.face(a)[1]) + (ShopCard.COIN if c.money else 0.0) + ShopCard.wide(c.gain, true) + 5.0 > in_: long += "%s: %s %s; " % [c.id, a, c.gain]
		if ShopCard.wide(c.many) + ShopCard.wide(c.cost, true, 15) + (0.0 if c.kind == "perks" else 17.0) + 24.0 > c.size.x - 12.0: long += "%s: %s %s; " % [c.id, c.many, c.cost]
		if ShopCard.wide(c.note) > in_ * (1.8 if c.state == ShopCard.LATER else 0.6) or (c.kind != "perks" and ShopCard.wide(c.title, true, 15) > in_) or (c.best and ShopCard.wide(c.badge, true) + ShopCard.wide(Shop.words.best, true) + 56.0 > c.size.x): long += c.id + "; "
	ok(clash == 0, what + ": no card lies on another"); ok(long == "", what + ": every word fits " + long); ok(all.size() < shop().cols or (main.big and r.best < 1) or absf(right - Shop.SIDE - shop().room.x) < 1.5, "%s: the grid is as wide as the page (%s of %s)" % [what, right, shop().room.x])
	ok((main.side if main.big else main.panels).get_global_rect().grow(1.0).encloses(Rect2(shop().global_position, shop().size)), what + ": the page fits"); ok(all.filter(func(c: ShopCard) -> bool: return c.best).size() <= 1, what + ": one best buy at the most")
func yard(l: Array, moves := 0) -> void:
	r.renewals = moves; for k in 20: r.lv[k] = l[k] if k < l.size() else 0
	r.best = l.size() - 1; r.rate(); g.boosts(); await calm()
func _ready() -> void:
	for x in OS.get_cmdline_user_args(): if x.begins_with("--save="): for f in [x.trim_prefix("--save="), x.trim_prefix("--save=") + ".bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	(load("res://main.gd") as GDScript).set("inside", true); await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.8); g = main.game; r = g.rules; raid = g.feature("raid"); clicks = g.feature("clicks"); ShopGoods.mode = "next"
	g.made = true; g.me.name = "Rowan"; g.clicks = 12; g.feature("events").next = 1e9; if not main.big: main._toggle("yard")
	else: main._layout()
	# the first minutes
	await wait(2.8); ok(shop() != null and shop().cards.size() == clicks.list().size() + (2 if main.big else maxi(3, shop().cols - 2)), "a few cards to begin with: %d" % shop().cards.size()); ok(not shop().many.visible, "and no choice of how many yet"); await tidy("the start")
	if main.big: ok(shop().wanted != "" and card(shop().wanted).asked, "one card is marked: " + shop().wanted); ok(shop().cards.values().filter(func(c: ShopCard) -> bool: return c.asked).size() == 1, "and only one")
	r.bank = 0.0; await wait(0.3); var c := card("s0"); ok(not c.can and c.fill < 0.2, "no cash: the price is dark"); await click(mid(c)); ok(r.lv[0] == 1, "and nothing is bought")
	r.bank = r.price(0) * 0.5; await wait(0.3); ok(c.fill > 0.45 and c.fill < 0.6, "half the cash fills half of it: %.2f" % c.fill); r.bank = r.price(0); await wait(0.3); ok(c.can and c.n == 1, "enough cash lights it up"); var same := c.get_instance_id(); await click(mid(c)); ok(r.lv[0] == 2, "one click buys one level"); ok(card("s0").get_instance_id() == same and c.badge == "Lv 2", "on the same card: " + c.badge); ok("coin" in main.sound.played, "with a sound")
	ok(shop().sky.words.size() == 1 and shop().sky.words[0].s.contains("a second"), "it says what it gave"); var next := 2 + r.to_next_doubling(0); r.bank = r.price_n(0, next - 2) * 1.01; await wait(0.3); await click(mid(c)); ok(r.lv[0] == next, "it buys up to the next bonus: %d" % r.lv[0]); ok(shop().sky.suns.size() == 1 and shop().sky.suns[0].word.begins_with("×"), "and that is celebrated")
	await click(mid(card("crowbar"))); ok(clicks.level("crowbar") > 0, "a better crowbar for clicks: %d" % clicks.level("crowbar")); r.bank = 1e4; await wait(0.3); ok(card("s1").state == ShopCard.NEXT and (card("s2") == null if main.big else card("s2").state == ShopCard.LATER), "the next business has a price, and the one after it is not there yet or locked"); if card("s2"): await click(mid(card("s2"))); ok(r.lv[2] == 0, "a lock does nothing")
	r.bank = 1e4; await wait(0.3)
	await click(mid(card("s1"))); ok(r.lv[1] == 1 and card("s1").state == ShopCard.OPEN and not card("s1").thumb.locked and (main.big or card("s2").state == ShopCard.NEXT), "a business opens and the next one comes near"); ok("build" in main.sound.played, "with a sound of its own")
	# more of it: the grid grows, but not under a quick mouse
	r.bank = 1e6; await calm(); await calm(); await click(mid(card("s2"))); var there := card("s2").position; await wait(0.3); ok(card("s2").position == there and shop().cards.size() < 20, "nothing moves while you click"); await wait(1.6); ok(card("s4") != null and card("s2").get_instance_id() != 0, "then there is more"); ok(shop().many.visible, "and the choice of how many"); await tidy("a few businesses")
	ok(card("guns") == null, "no training before the first raid"); g.met.append("grown"); main._people(); await yard([24, 14, 9, 3]); ok(shop().cards.size() == clicks.list().size() + 3 + shop().goods.businesses(shop().cols, main.big) and card("guns").state == ShopCard.OPEN, "a gang of three opens the raid training"); await tidy("the raid gear")
	r.bank = raid.cost(0) * 1.01; await wait(0.3); var had := raid.have(0); await press("guns"); ok(raid.have(0) > had, "guns are bought here too: %s" % card("guns").now_); r.bank = 1e12; await wait(0.3); had = raid.have(0); await press("guns"); ok(raid.have(0) > had and card("guns").state == ShopCard.OPEN, "and there is always more of it")
	# how many at a time
	var chosen := {}; for b in shop().many.list: chosen[b.get_meta("id")] = b
	await click(mid(chosen.one)); r.bank = 1e12; await wait(0.3); var l := r.lv[1]; await press("s1"); ok(r.lv[1] == l + 1, "one at a time"); await click(mid(chosen.ten)); await press("s1"); ok(r.lv[1] == l + 11, "ten at a time"); r.bank = r.price_n(1, 9); await wait(0.3); ok(not card("s1").can and card("s1").many == "+10", "ten are ten, even when there is no cash for them")
	await click(mid(chosen.max)); var left := r.price_n(1, 37) * 1.0001; r.bank = left; await wait(0.3); l = r.lv[1]; ok(card("s1").n >= 37, "as many as there is cash for: %d" % card("s1").n); await press("s1"); ok(r.lv[1] >= l + 37 and r.bank < r.price(1), "and all of them are bought"); if not main.big: main.panels.open("yard")
	await wait(0.3); ok(ShopGoods.mode == "max", "the choice is remembered"); ShopGoods.mode = "one"; shop().many.show_it()
	# what a card promises is what you get
	for q: Array in [["next", [24, 14, 9, 3]], ["ten", [24, 14, 9, 3]], ["one", [24, 49, 99, 3]], ["ten", [95, 45, 20, 5]]]:
		ShopGoods.mode = q[0]; await yard(q[1]); for k in 4:
			r.bank = 1e40; shop().refresh(); var n_ := card("s%d" % k).n; var says := shop().goods.adds(k, n_); var rate := r.rate(); var pay := r.price_n(k, n_); var bank := r.bank; r.buy(k, n_); ok(absf(r.rate() - rate - says) < says * 0.001 and absf(bank - r.bank - pay) <= bank * 1e-12, "%s, business %d, +%d: %s promised, %s given" % [q[0], k, n_, says, r.rate() - rate])
	# holding, wheel, keys
	ShopGoods.mode = "one"; await yard([24, 14, 9, 3]); r.bank = 1e9; await wait(0.3); shop()._see(card("s0"), false); await wait(0.1); l = r.lv[0]; var at := mid(card("s0")); await click(at); await mouse(true, at); await wait(1.3); await mouse(false, at); var got := r.lv[0] - l; ok(got >= 3, "holding the button goes on buying: %d" % got); await wait(0.4); ok(r.lv[0] == l + got, "and letting go stops it")
	shop().roll.go(0.0, false); var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_WHEEL_DOWN; e.pressed = true; e.factor = 1.0; e.position = mid(shop().roll) * main.K; e.global_position = e.position; Input.parse_input_event(e); e = e.duplicate(); e.pressed = false; Input.parse_input_event(e); await wait(0.5); ok(shop().roll.scroll_vertical > 60, "the wheel scrolls: %d" % shop().roll.scroll_vertical)
	shop().roll.go(0.0, false); await wait(0.1); get_viewport().gui_release_focus(); await key(KEY_RIGHT); var on := get_viewport().gui_get_focus_owner(); ok(on is ShopCard, "an arrow key steps into the grid"); await key(KEY_RIGHT); var two := get_viewport().gui_get_focus_owner(); ok(two is ShopCard and two != on and two.home.x > on.home.x, "right goes right"); await key(KEY_DOWN); two = get_viewport().gui_get_focus_owner(); ok(two is ShopCard and two.home.y > on.home.y, "down goes down")
	for i in 5: await key(KEY_DOWN)
	await wait(0.6); two = get_viewport().gui_get_focus_owner(); ok(two is ShopCard and seen(two), "and the page follows"); card("s1").grab_focus(); l = r.lv[1]; await wait(0.4); await key(KEY_ENTER); ok(r.lv[1] == l + 1, "Enter buys")
	# being shown the way
	var last := "s%d" % (shop().goods.businesses(shop().cols, main.big) - 1); var near_ := "s%d" % (int(last.trim_prefix("s")) - 1); shop().roll.go(0.0, false); shop().point(near_); await wait(0.9); ok(seen(card(near_)), "a card is brought into view"); shop().point("nothing"); main.set_process(false); shop().want(last); await wait(0.9); ok(seen(card(last)) and card(last).asked, "so is the one the step asks for"); main.set_process(true); shop().want(""); ok(not card(last).asked, "and the mark goes away")
	# all of it, with perks and the way out
	r.insight = 40; r.tools = 0; await yard([330, 315, 300, 285, 270, 255, 240, 225, 210, 195, 180, 165, 150, 135, 120, 105, 90, 75, 60, 45], 7); clicks.levels.crowbar = 48; r.bank = r.rate() * 80.0; r.life = 1.0; await calm(); await tidy("everything open"); ok(shop().cards.size() == clicks.list().size() + 3 + shop().goods.businesses(shop().cols, main.big) + shop().goods.perks.data.perks.size(), "perks join the grid"); await press("long"); ok(int(shop().goods.perks.levels.long) == 1 and card("long").badge == "1 of 3", "a perk is learned with one click: %s, %s" % [shop().goods.perks.levels.long, card("long").badge])
	r.insight = 0; await yard([24, 14, 9, 3]); r.rank = 1; r.life = Rules.RANK_GOLD[1] * 0.2; await calm(); await calm(); ok(shop().move != null and not shop().move.ready_, "the next rank is shown: rank %d, %s of %s, %s a second" % [r.rank, r.life, g.prestige_need(), r.rate()]); await tidy("with the next rank"); r.life = Rules.RANK_GOLD[1] * 1.2; await calm(); await calm(); ok(shop().move != null and shop().move.ready_, "the next rank is ready"); shop().roll.go(0.0, false); await wait(0.5); await tidy("with prestige ready"); await click(mid(shop().move)); await wait(0.3); var over: Panels = main.pop if main.big else main.panels; ok(over.kind == "rebuild", "which leads to the question: %s, %s" % [over.kind, get_viewport().gui_get_hovered_control()]); over.shut(); if not main.big: main._toggle("yard")
	await yard([330, 315, 300, 285, 270, 255, 240, 225, 210, 195, 180, 165, 150, 135, 120, 105, 90, 75, 60, 45], 7)
	for big_: float in [1.0, 999.0]: r.insight = 0; r.bank = 9.99e17 * big_; ShopGoods.mode = "max"; await calm(); await tidy("large numbers")
	# without animation, and how long it takes
	g.settings.motion = false; ShopGoods.mode = "one"; r.bank = r.price(0) * 9.0; await wait(0.4); shop().roll.go(0.0); l = r.lv[0]; await press("s0"); ok(r.lv[0] == l + 1 and card("s0").scale == Vector2.ONE and shop().sky.words.is_empty() and not card("s0").is_processing(), "without animation it is simply bought: +%d %s %d" % [r.lv[0] - l, card("s0").scale, shop().sky.words.size()]); g.settings.motion = true
	for m: String in ["next", "max"]:
		ShopGoods.mode = m; shop().refresh(); var t := Time.get_ticks_usec(); for i in 100: r.bank *= 1.0001; shop().refresh()
		var us := (Time.get_ticks_usec() - t) / 100.0; print("RESULT an update takes %d microseconds (%s)" % [us, m]); ok(us < 1500.0, "an update is quick"); if us >= 1500.0: _where()
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
## Where the time of an update goes.
func _where() -> void:
	var by := {}; for c: ShopCard in shop().cards.values():
		if not shop()._shown(c): continue
		var t := Time.get_ticks_usec(); for i in 100: r.bank *= 1.0001; shop()._fill(c)
		by[c.id] = (Time.get_ticks_usec() - t) / 100
	var t := Time.get_ticks_usec(); for i in 100: r.bank *= 1.0001; r.best_buy()
	print("RESULT best_buy %d, cards %s" % [(Time.get_ticks_usec() - t) / 100, by])
