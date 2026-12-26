extends Node2D
## The three classes in all eight tiers, large, as in the town, and as black shapes; and with moves every step of a walk and of each weapon: pics shot_folk [moves]
func one(role: int, tier: int, at: Vector2, z: float, held := true) -> Person:
	var look := {skin = [1, 4, 0][role], hair = [1, 3, 2][role], tint = [3, 5, 0][role], hat = [1, 1, 1][role], beard = [0, 0, 1][role], role = role}; if tier > 0: look.gear = {weapon = tier, armor = tier, helmet = tier, boots = tier, amulet = tier, ring = tier}
	var p := Person.new().setup("", Pal.CLOAKS[[0, 1, 2][role]], Pal.FLAMES[role], role, look); p.scale = Vector2.ONE * z; p.position = at; add_child(p); if held: p.armed()
	return p
func snap(n: String) -> void: await get_tree().create_timer(0.5).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://shots/folk_%s.png" % n)
func _ready() -> void:
	get_window().size = Vector2i(1800, 1000); get_window().position = Vector2i(20000, 0); DirAccess.make_dir_recursive_absolute("res://shots"); var a := OS.get_cmdline_user_args(); var any := false
	for k: String in ["tiers", "moves", "bosses", "cost"]:
		if not k in a: continue
		any = true; for c in get_children(): c.queue_free()
		var bg := ColorRect.new(); bg.size = Vector2(1800, 1000); bg.color = Color("8fb27a"); add_child(bg); await call("_" + k); if k != "cost": await snap(k)
	if not any: print("which one? tiers moves bosses cost")
	print("DONE"); get_tree().quit()
func _tiers() -> void:
	for r in 3:
		for t in 9:
			one(r, t, Vector2(100 + t * 196, 225 + r * 240), 5.6).fine(); one(r, t, Vector2(60 + t * 66, 790 + r * 78), 1.7, false); one(r, t, Vector2(690 + t * 66, 790 + r * 78), 1.7)
			var p := one(r, t, Vector2(1290 + t * 56, 790 + r * 78), 1.7); p.modulate = Color.BLACK
## Every boss at a moment of rest, of a blow and of its fall.
func _bosses() -> void:
	var kinds := ["goblin", "spider", "serpent", "troll", "skeleton", "dragon"]; var acts: Array = [["", 0.1], ["strike", 0.36], ["strike", 0.58], ["hurt", 0.06], ["fall", 0.16], ["fall", 1.12]]
	for i in 6: for q in 6: var b := Monster.new().make(kinds[i], q == 0 or i % 2 == 1); add_child(b); b.scale *= 1.05; b.position = Vector2(130 + q * 300, 165 + i * 162); b.t = i * 1.3; if acts[q][0] != "": b.do(acts[q][0])
	for b in get_children(): if b is Monster: var q := int((b.position.x - 130) / 300); b.step(acts[q][1])
func _moves() -> void:
	for r in 3:
		for i in 9: var p := one(r, 4, Vector2(90 + i * 100, 150 + r * 160), 3.6, false); p.t = i * TAU / (9.0 * p.speed * 0.34); p.set_job(Person.Job.WALK); p.goal = 9999.0; p.step(0.0001)
		for i in 8: var p := one(r, 4, Vector2(1000 + i * 100, 150 + r * 160), 3.6); p.pose(["shoot", "cast", "strike"][r], 0.0); p.pose(["shoot", "cast", "strike"][r], (0.08 + i * 0.115) * p.every)
		for i in 8: var p := one(r, 4, Vector2(90 + i * 100, 640 + r * 150), 3.6, i > 3); p.t = i * 1.7; if i > 3: p.pose("stand", 0.0) 
		for i in 8: var p := one(r, 4, Vector2(1000 + i * 100, 640 + r * 150), 3.6, false); p.pose("run", i * TAU / 120.0)
## What forty people cost: the time to move them, and what is drawn in a frame.
func _cost() -> void:
	var all: Array[Person] = []; for i in 40: var p := one(i % 3, 0 if i > 0 else 5, Vector2(40 + i * 42, 300), 1.7, false); p.set_job(Person.Job.WALK if i % 2 else Person.Job.REST); p.goal = 1e6 if i % 2 else p.position.x; all.append(p)
	for i in 20: for p in all: p.step(0.033)
	var a := Time.get_ticks_usec(); for i in 300: for p in all: p.step(0.033)
	var e := Time.get_ticks_usec(); for i in 4: await RenderingServer.frame_post_draw
	var info := func(k: int) -> int: return RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS, k)
	print("DONE one person one step ", snappedf((e - a) / 12000.0, 0.01), " us; calls ", info.call(RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), " triangles ", info.call(RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
	for p in all: p.cape.visible = false; p.head.visible = false; if p.arm2: p.arm2.visible = false
	for i in 4: await RenderingServer.frame_post_draw
	print("DONE without cape, head and far arm: calls ", info.call(RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), " triangles ", info.call(RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
