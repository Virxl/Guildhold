extends "res://dev/shot_back.gd"
## Pictures of the update card on the title and of the button in Settings, as on a phone: shot_update.tscn -- --save=user://shot_update.json --phone --window=1600x720. Writes user://b_up_<what>.png and presses what is there.
var bad := 0
func ok(yes: bool, what: String) -> void: if not yes: bad += 1; print("FAIL ", what)
func _ready() -> void:
	var given := []; Updater.phone = true; Updater.opens = func(p: String) -> int: given.append(p); return OK
	var can := [false]; Updater.allowed = func() -> bool: return can[0]
	var u := Updater.new(); Updater.one = u; get_tree().root.add_child.call_deferred(u); u.version = "0.20"; u.news = {size = 46397993, exe = "x".sha256_text(), version = "0.20", file = "x"}; await wait(0.2)
	DirAccess.make_dir_recursive_absolute(u._folder()); var f := FileAccess.open(u.new_(), FileAccess.WRITE); f.store_string("x"); f.close()
	main = load("res://main.tscn").instantiate(); add_child(main); await wait(2.0); var c: UpdateCard = main.front.find_children("*", "UpdateCard", true, false)[0]; var glass := get_viewport().get_visible_rect()
	for q: Array in [["ask", Updater.STUCK, true], ["load", Updater.LOADING, false], ["allow", Updater.READY, false], ["give", Updater.READY, false]]:
		can[0] = q[0] == "give"; u.asks = q[2]; u._say(q[1]); await snap("up_" + q[0], 0.6); ok(c.visible and glass.encloses(c.box.get_global_rect()), q[0] + " fits: %s" % c.box.get_global_rect())
		if q[0] == "allow": ok(given.is_empty(), "nothing opens before it is explained"); c.yes.pressed.emit(); ok(given.size() == 1, "the button gives it to Android")
		if q[0] == "give": ok(given.size() == 2 and given[1] == u.new_(), "and once by itself when allowed"); u._say(Updater.READY); await wait(0.2); ok(given.size() == 2, "only once"); c.no.pressed.emit(); ok(not c.visible, "not now")

	u._drop(u.new_()); print("RESULT done, %d failed" % bad); get_tree().quit()
