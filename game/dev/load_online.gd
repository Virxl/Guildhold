extends SceneTree
## Many players at once against a server that is already running: --script res://dev/load_online.gd -- --clan-server=ws://127.0.0.1:18777 [players=200] [seconds=20]
var all: Array[OnlineGuild] = []; var count := 200; var secs := 20.0; var t0 := 0; var next := 0.0; var late: Array[float] = []; var asked := {}; var made := false; var acts := 0; var bytes := 0
func who(i: int) -> Dictionary: return {name = "Load %d" % i, role = i % 3, look = {skin = 1}, room = 0, power = [30, 30, 30], worn = [0, 0, 0], can = []}
func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("players="): count = int(a.get_slice("=", 1))
		if a.begins_with("seconds="): secs = float(a.get_slice("=", 1))
	for i in count: var o := OnlineGuild.new(); o.me = "load-%d-%d" % [Time.get_ticks_usec() % 100000, i]; all.append(o)
	t0 = Time.get_ticks_msec(); Engine.max_fps = 60
func _process(_d: float) -> bool:
	var t := (Time.get_ticks_msec() - t0) / 1000.0; var now := Time.get_unix_time_from_system()
	for i in all.size(): if t > i * 0.01: all[i].poll(who.bind(i))
	for i in all.size():
		var o := all[i]; if asked.has(i) and o.waiting.is_empty(): late.append(Time.get_ticks_msec() - asked[i]); asked.erase(i)
	if t < next: return false
	next = t + 1.0
	for i in all.size():
		var o := all[i]; if not o.there: continue
		var boss := i - i % 20
		if not o.has() and i == boss: o.create(who(i), "Guild %d" % boss, 1, 1, now)
		elif not o.has() and all[boss].has(): o.join(all[boss].guild.id, who(i), now)
		if not o.has(): continue
		if randf() < 0.7: o.send("progress", {kind = "click", n = randi() % 9 + 1}, o.now(now)); acts += 1
		if randf() < 0.3 and o.waiting.is_empty(): var k := randi() % 3; var r := o.send(["donate", "say", "donate"][k], [{k = randi() % 6}, {text = "Hello everybody"}, {k = randi() % 6}][k], o.now(now)); acts += 1; if r.ok: asked[i] = Time.get_ticks_msec()
	if t < secs: return false
	late.sort(); print("RESULT %d players, %d connected, %d in guilds, %d requests, %d answers: half within %d ms, 99%% within %d ms" % [count, all.filter(func(o: OnlineGuild) -> bool: return o.there).size(), all.filter(func(o: OnlineGuild) -> bool: return o.has()).size(), acts, late.size(), late[late.size() / 2] if late.size() else -1, late[int(late.size() * 0.99)] if late.size() else -1]); return true
