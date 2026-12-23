class_name Sound extends Node
## Everything you hear. The files are made by tools/make_sounds.py and tools/make_music.py. Quiet by design: the church bell is kept for Sunday.

# file or files, volume in dB, how much the pitch may wander, how many at once, seconds before the next
const KINDS := {
	stone = [["stone_1", "stone_2", "stone_3", "stone_4", "stone_5"], -10.0, 0.055, 2, 0.12], coin = [["coin_1", "coin_2", "coin_3"], -8.0, 0.03, 2, 0.18], build = [["build"], -7.0, 0.025, 1, 2.0], page = [["page"], -8.0, 0.045, 1, 0.3], tick = [["tick"], -9.0, 0.04, 1, 0.1],
	arrive = [["arrive"], -6.0, 0.0, 1, 5.0], goal = [["goal"], -6.0, 0.0, 1, 4.0], flame = [["flame"], -17.0, 0.065, 1, 0.9], fire = [["great_fire"], -13.0, 0.0, 1, 5.0], bell = [["bell"], -11.0, 0.0, 1, 8.0], sunday = [["music_sunday"], -4.0, 0.0, 1, 5.0], rebuild = [["rebuild"], -7.0, 0.0, 1, 3.0], dark = [["dark"], -8.0, 0.0, 1, 5.0]}
const LOOPS := {fire_loop = -13.0, night_loop = -10.0}
const PIECES := {music_yard = -8.0, music_yard_2 = -8.0, music_yard_3 = -9.5, music_title = -6.0}        # one at a time, on one player
const STEPS: Array[float] = [-80.0, -2.0, 8.0]        # off, quiet, full; the files leave plenty of room

var game: Game
var files := {}
var last := {}
var voices := {}
var loops := {}
var bag := {}
var rest := 0.0              # when the music next changes between playing and resting
var playing := false
var piece := ""
var front := false
var scene_on := false
var away := false
var fades := {}
var hush: Tween
var played: Array[String] = []        # for the tests


func setup(g: Game, silent: bool) -> void:
	game = g
	for b in ["Music", "Effects"]: if AudioServer.get_bus_index(b) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	if AudioServer.get_bus_effect_count(0) == 0: var l := AudioEffectHardLimiter.new(); l.ceiling_db = -1.0; AudioServer.add_bus_effect(0, l)
	AudioServer.set_bus_mute(0, silent); away = game.settings.hush and not DisplayServer.window_is_focused(); AudioServer.set_bus_volume_db(0, -80.0 if away else 0.0)
	for k: String in KINDS:
		for f: String in KINDS[k][0]: files[f] = load("res://sounds/%s.wav" % f)
		voices[k] = []
		for i in int(KINDS[k][3]): var p := AudioStreamPlayer.new(); p.bus = "Music" if k == "sunday" else "Effects"; add_child(p); voices[k].append(p)
	for k: String in LOOPS: loops[k] = _player("Effects"); loops[k].stream = _loop(k)
	loops.music = _player("Music")
	(loops.fire_loop as AudioStreamPlayer).play(); (loops.night_loop as AudioStreamPlayer).play(); _fade("fire_loop", LOOPS.fire_loop, 2.5); _fade("night_loop", LOOPS.night_loop, 2.5); rest = _now() + 1.5; levels()


func _player(bus: String) -> AudioStreamPlayer: var p := AudioStreamPlayer.new(); p.bus = bus; p.volume_db = -60.0; add_child(p); return p
func _loop(k: String) -> AudioStreamWAV: var s: AudioStreamWAV = load("res://sounds/%s.wav" % k); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = int(s.get_length() * s.mix_rate); return s


## Fades into a piece. Late at night it is mostly the calm one; otherwise never the same twice running.
func _play(k := "") -> float:
	if k == "":
		var from: Array = ["music_yard", "music_yard_2", "music_yard_3"]; var h: int = Time.get_datetime_dict_from_system().hour
		if (h >= 22 or h < 6) and piece != "music_yard_2": k = "music_yard_2"
		else: from.erase(piece); k = from[randi() % from.size()]
	piece = k; var p: AudioStreamPlayer = loops.music; p.stream = _loop(k); p.volume_db = -40.0; p.play(); _fade("music", PIECES[k], 4.0); playing = true; return p.stream.get_length()


## The title has a piece of its own.
func title(on: bool) -> void:
	front = on
	if on: _play("music_title")
	else: _fade("music", -60.0, 2.5); playing = false; rest = _now() + 7.0


func _now() -> float: return Time.get_ticks_msec() / 1000.0


func levels() -> void:
	var low := 5.0 if game.settings.strip else 0.0; AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), STEPS[clampi(game.settings.music, 0, 2)] - low); AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Effects"), STEPS[clampi(game.settings.sounds, 0, 2)] - low)


func say(k: String) -> void:
	var q: Array = KINDS[k]; var t := _now()
	if t - float(last.get(k, -99.0)) < q[4]: return
	for p: AudioStreamPlayer in voices[k]:
		if p.playing: continue
		if bag.get(k, []).is_empty(): var fresh: Array = q[0].duplicate(); fresh.shuffle(); bag[k] = fresh
		p.stream = files[bag[k].pop_back()]; p.volume_db = q[1]; p.pitch_scale = 1.0 + randf_range(-q[2], q[2]); p.play(); last[k] = t; played.append(k); return


func _fade(k: String, to: float, s: float) -> Tween:
	if fades.has(k) and fades[k].is_valid(): fades[k].kill()
	var t := create_tween(); fades[k] = t; t.tween_property(loops[k] if loops.has(k) else voices[k][0], "volume_db", to, s); return t


func _process(_d: float) -> void:
	var gone: bool = game.settings.hush and not DisplayServer.window_is_focused()
	if gone != away:
		if hush: hush.kill()
		away = gone; hush = create_tween(); hush.tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001))), db_to_linear(AudioServer.get_bus_volume_db(0)), 0.0 if gone else 1.0, 0.8)
	if scene_on or front or _now() < rest: return
	if not playing: rest = _now() + _play() * 2.0
	else: _fade("music", -60.0, 5.0); playing = false; rest = _now() + randf_range(60.0, 110.0)        # then let the night be heard


## How loud a bus is right now, in dB, for the tests.
static func loud(bus: String) -> float: return AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index(bus), 0)


## Sunday has its own music. the hideout's stops first and comes back a while after.
func scene(on: bool) -> void:
	scene_on = on; _fade("music", -60.0, 1.8); playing = false; rest = _now() + 9.0
	var p: AudioStreamPlayer = voices.sunday[0]
	if on: _fade("sunday", -60.0, 0.05).kill(); p.stop(); last.erase("sunday"); last.erase("bell"); last.erase("fire")
	elif p.playing: _fade("sunday", -60.0, 2.0).tween_callback(p.stop)


func cue(k: String) -> void:
	if k in KINDS: say(k)
