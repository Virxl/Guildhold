class_name Sound extends Node
## Everything you hear. The files are made by tools/make_sounds.py and tools/make_music.py. Quiet by design: the bell is kept for raids.

# file or files, volume in dB, how much the pitch may wander, how many at once, seconds before the next, and if need be the pitch and where in the file to begin
const KINDS := {
	stone = [["stone_1", "stone_2", "stone_3", "stone_4", "stone_5"], -10.0, 0.055, 2, 0.12], coin = [["coin_1", "coin_2", "coin_3"], -8.0, 0.03, 2, 0.18], build = [["build"], -7.0, 0.025, 1, 2.0], page = [["page"], -8.0, 0.045, 1, 0.3], tick = [["tick"], -9.0, 0.04, 1, 0.1],
	arrive = [["arrive"], -6.0, 0.0, 1, 5.0], goal = [["goal"], -6.0, 0.0, 1, 4.0], bell = [["bell"], -11.0, 0.0, 1, 8.0], rebuild = [["rebuild"], -7.0, 0.0, 1, 3.0], dark = [["dark"], -8.0, 0.0, 1, 5.0],
	# a raid: its music has its high point at 16.8 in the file, 13.6 after it begins here. A hoof is a knock on wood, slowed down
	raid = [["music_sunday"], -4.0, 0.0, 1, 5.0, 1.0, 3.2], hoof = [["stone_1", "stone_2", "stone_3", "stone_4", "stone_5"], -21.0, 0.08, 5, 0.07, 0.58], wood = [["build"], -12.0, 0.08, 2, 0.15, 1.15], blast = [["great_fire"], -4.0, 0.0, 1, 3.0, 0.90], cheer = [["win"], -6.0, 0.0, 1, 2.0], bag = [["coin_1", "coin_2", "coin_3"], -4.0, 0.05, 4, 0.0, 1.12],
	strike = [["strike_1", "strike_2", "strike_3"], -9.0, 0.06, 4, 0.06], arrow = [["arrow_1", "arrow_2"], -10.0, 0.07, 4, 0.06], spell = [["spell_1", "spell_2"], -9.0, 0.04, 3, 0.12], roar = [["roar_1", "roar_2"], -7.0, 0.05, 1, 1.5], win = [["win"], -6.0, 0.0, 1, 2.0], level = [["level"], -6.0, 0.0, 1, 1.0], rank = [["rank"], -5.0, 0.0, 1, 4.0],
	shot = [["arrow_1", "arrow_2"], -10.0, 0.07, 4, 0.06], fuse = [["spell_1", "spell_2"], -14.0, 0.04, 2, 0.4]}        # the last two are older names
const LOOPS := {fire_loop = -20.0, night_loop = -10.0}
const PIECES := {music_yard = -8.0, music_yard_2 = -8.0, music_yard_3 = -9.5, music_title = -6.0}        # one at a time, on one player
const FULL := 8.0        # dB at 100: the files leave plenty of room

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
		for i in int(KINDS[k][3]): var p := AudioStreamPlayer.new(); p.bus = "Music" if k == "raid" else "Effects"; add_child(p); voices[k].append(p)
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
	var s := game.settings; var low := 5.0 if s.strip else 0.0; var all := 0.0 if s.mute else clampf(s.volume / 100.0, 0.0, 1.0)
	for q: Array in [["Music", s.music_vol], ["Effects", s.sound_vol]]: AudioServer.set_bus_volume_db(AudioServer.get_bus_index(q[0]), strength(q[1] / 100.0 * all) + FULL - low)
## A slider from 0 to 1 in dB. Squared, because half way should sound half as loud.
static func strength(x: float) -> float: return -88.0 if x <= 0.0 else maxf(-88.0, linear_to_db(x * x))


func say(k: String) -> void:
	var q: Array = KINDS[k]; var t := _now()
	if t - float(last.get(k, -99.0)) < q[4]: return
	for p: AudioStreamPlayer in voices[k]:
		if p.playing: continue
		if bag.get(k, []).is_empty(): var fresh: Array = q[0].duplicate(); fresh.shuffle(); bag[k] = fresh
		p.stream = files[bag[k].pop_back()]; p.volume_db = q[1]; p.pitch_scale = (q[5] if q.size() > 5 else 1.0) * (1.0 + randf_range(-q[2], q[2])); p.play(q[6] if q.size() > 6 else 0.0); last[k] = t; played.append(k); return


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


## A raid has its own music. The hideout's stops first and comes back a while after.
func scene(on: bool) -> void:
	scene_on = on; _fade("music", -60.0, 1.8); playing = false; rest = _now() + 9.0
	var p: AudioStreamPlayer = voices.raid[0]
	if on: _fade("raid", -60.0, 0.05).kill(); p.stop(); for k: String in ["raid", "bell", "blast"]: last.erase(k)
	elif p.playing: _fade("raid", -60.0, 2.0).tween_callback(p.stop)


func cue(k: String) -> void:
	if k in KINDS: say(k)
