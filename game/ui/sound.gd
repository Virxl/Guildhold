class_name Sound extends Node
## Everything you hear. The files are made by tools/make_sounds.py and tools/make_music.py, all equally loud within their group; how loud a thing is here follows from how rare it is.

# file or files, volume in dB, how much the pitch may wander, how many at once, seconds before the next, and if need be the pitch and where in the file to begin
const KINDS := {
	stone = [["stone_1", "stone_2", "stone_3", "stone_4", "stone_5", "stone_6", "stone_7", "stone_8"], -9.0, 0.045, 3, 0.10], coin = [["coin_1", "coin_2", "coin_3", "coin_4", "coin_5"], -8.0, 0.012, 3, 0.16], build = [["open"], -6.0, 0.0, 1, 1.5], bonus = [["bonus"], -6.0, 0.0, 2, 0.8], page = [["page"], -8.0, 0.045, 1, 0.3], tick = [["tick"], -9.0, 0.04, 1, 0.1],
	arrive = [["arrive"], -6.0, 0.0, 1, 5.0], goal = [["goal_1", "goal_2"], -6.0, 0.0, 1, 4.0], pet = [["pet"], -5.5, 0.0, 1, 4.0], find = [["find"], -5.0, 0.0, 1, 4.0], crown = [["crown"], -4.0, 0.0, 1, 8.0], message = [["message"], -7.0, 0.0, 1, 6.0], bell = [["bell"], -11.0, 0.0, 1, 8.0], rebuild = [["rebuild"], -7.0, 0.0, 1, 3.0], dark = [["dark"], -8.0, 0.0, 1, 5.0],
	# a raid: its music has its high point at 16.8 in the file, 13.6 after it begins here. A hoof is a knock on wood, slowed down
	raid = [["music_sunday"], -5.0, 0.0, 1, 5.0, 1.0, 3.2], hoof = [["stone_1", "stone_2", "stone_3", "stone_4", "stone_5", "stone_6", "stone_7", "stone_8"], -20.0, 0.08, 5, 0.07, 0.58], wood = [["build"], -12.0, 0.08, 2, 0.15, 1.15], blast = [["great_fire"], -4.0, 0.0, 1, 3.0, 0.90], fall = [["fall"], -3.0, 0.0, 1, 3.0], cheer = [["win"], -6.0, 0.0, 1, 2.0], bag = [["coin_1", "coin_2", "coin_3", "coin_4", "coin_5"], -4.0, 0.05, 4, 0.0, 1.12],
	strike = [["strike_1", "strike_2", "strike_3", "strike_4"], -9.0, 0.06, 4, 0.06], arrow = [["arrow_1", "arrow_2", "arrow_3"], -10.0, 0.07, 4, 0.06], spell = [["spell_1", "spell_2"], -9.0, 0.04, 3, 0.12], roar = [["roar_1", "roar_2"], -7.0, 0.05, 1, 1.5], win = [["music_win"], -5.0, 0.0, 1, 6.0], level = [["level"], -6.0, 0.0, 1, 1.0], rank = [["rank"], -5.0, 0.0, 1, 4.0],
	shot = [["arrow_1", "arrow_2"], -10.0, 0.07, 4, 0.06], fuse = [["spell_1", "spell_2"], -14.0, 0.04, 2, 0.4]}        # the last two are older names
const LOOPS := {fire_loop = -20.0, night_loop = -10.0}
const PIECES := {music_yard = -8.5, music_yard_2 = -9.5, music_yard_3 = -8.5, music_evening = -8.5, music_title = -8.0}        # one at a time, on one player
const WHEN := {day = ["music_yard", "music_yard_3", "music_title"], evening = ["music_evening"], night = ["music_yard_2"]}        # by the light over the town
const MUSIC: Array[String] = ["raid", "win"]        # these follow the slider of the music
const HUSH := {build = 1.6, find = 2.6, crown = 5.5, rank = 3.5, dark = 3.0}        # the music makes room for these, for so many seconds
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
var hour := Callable()       # the time of day over the town from 0 to 1, or less than 0 without one
var part_ := ""              # the part of the day the piece is for
var wanted := ""             # a piece that is still being read, beside the game and not in its way
var words := -1              # messages in the chat you have not read
var look := 0.0
var played: Array[String] = []        # for the tests


func setup(g: Game, silent: bool) -> void:
	game = g
	for b in ["Music", "Effects"]: if AudioServer.get_bus_index(b) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	if AudioServer.get_bus_effect_count(0) == 0: var l := AudioEffectHardLimiter.new(); l.ceiling_db = -1.0; AudioServer.add_bus_effect(0, l)
	AudioServer.set_bus_mute(0, silent); away = game.settings.hush and not DisplayServer.window_is_focused(); AudioServer.set_bus_volume_db(0, -80.0 if away else 0.0)
	for k: String in KINDS:
		for f: String in KINDS[k][0]: files[f] = load("res://sounds/%s.wav" % f)
		voices[k] = []
		for i in int(KINDS[k][3]): var p := AudioStreamPlayer.new(); p.bus = "Music" if k in MUSIC else "Effects"; add_child(p); voices[k].append(p)
	for k: String in LOOPS: loops[k] = _player("Effects"); loops[k].stream = _loop(k)
	loops.music = _player("Music")
	(loops.fire_loop as AudioStreamPlayer).play(); (loops.night_loop as AudioStreamPlayer).play(); _fade("fire_loop", LOOPS.fire_loop, 2.5); _fade("night_loop", LOOPS.night_loop, 2.5); rest = _now() + 1.5; levels()


func _player(bus: String) -> AudioStreamPlayer: var p := AudioStreamPlayer.new(); p.bus = bus; p.volume_db = -60.0; add_child(p); return p
func _loop(k: String) -> AudioStreamWAV: return _round(load("res://sounds/%s.wav" % k))
func _round(s: AudioStreamWAV) -> AudioStreamWAV: s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = int(s.get_length() * s.mix_rate); return s


## Which part of the day it is. Without the changing light it follows the clock of the computer, and only late at night.
func part() -> String:
	var u: float = hour.call() if hour.is_valid() else -1.0
	if u < 0.0: var h: int = Time.get_datetime_dict_from_system().hour; return "night" if h >= 22 or h < 6 else "any"
	return "day" if u < 0.67 or u > 0.985 else "evening" if u < 0.815 else "night"


## Picks a piece for the time of day, never the same twice running if there is another, and has it read in the background.
func _play(k := "") -> void:
	if k == "":
		part_ = part(); var from: Array = PIECES.keys().map(func(x: Variant) -> String: return str(x)) if part_ == "any" else WHEN[part_].duplicate()
		if from.size() > 1: from.erase(piece)
		k = from[randi() % from.size()]
	piece = k; playing = true; wanted = k; rest = INF; var path := "res://sounds/%s.wav" % k; if not asked.has(path): asked[path] = true; ResourceLoader.load_threaded_request(path)


var asked := {}                      # files that are being read. Each has to be taken once, also when nobody wants it any more, or it stays in memory
func _leave() -> void:
	for path: String in asked.keys():
		if path == "res://sounds/%s.wav" % wanted: continue
		var at := ResourceLoader.load_threaded_get_status(path); if at == ResourceLoader.THREAD_LOAD_IN_PROGRESS: continue
		asked.erase(path); if at != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE: ResourceLoader.load_threaded_get(path)
func _begin() -> void:
	var path := "res://sounds/%s.wav" % wanted; var at := ResourceLoader.load_threaded_get_status(path)
	if at == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
	asked.erase(path); var s: AudioStreamWAV = ResourceLoader.load_threaded_get(path) if at != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE else null; wanted = ""
	if not s: rest = _now() + 60.0; playing = false; return
	var p: AudioStreamPlayer = loops.music; p.stream = _round(s); p.volume_db = -30.0; p.play(); _fade("music", PIECES[piece] + (2.0 if front else 0.0), 1.5); rest = _now() + s.get_length() - 2.0        # once through, the end of a piece is quiet


func _stop(s: float) -> void: _fade("music", -60.0, s).tween_callback((loops.music as AudioStreamPlayer).stop); playing = false; wanted = ""


## The title has a piece of its own.
func title(on: bool) -> void:
	front = on
	if on: _play("music_title")
	else: _stop(2.5); rest = _now() + 7.0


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
		p.stream = files[bag[k].pop_back()]; p.volume_db = q[1]; p.pitch_scale = (q[5] if q.size() > 5 else 1.0) * (1.0 + randf_range(-q[2], q[2])); p.play(q[6] if q.size() > 6 else 0.0); last[k] = t; played.append(k); _room(k); return


## A large sound has the air to itself, and the music comes back after it. A won raid has its own piece.
func _room(k: String) -> void:
	if k == "win" and (voices.raid[0] as AudioStreamPlayer).playing: _fade("raid", -60.0, 1.2).tween_callback((voices.raid[0] as AudioStreamPlayer).stop)
	if not HUSH.has(k) or not playing or wanted != "": return
	var t := _fade("music", PIECES[piece] - 11.0, 0.25); t.tween_interval(HUSH[k]); t.tween_property(loops.music, "volume_db", PIECES[piece], 2.5)


## Once a second: a new message from somebody else, and whether the light has changed.
func _look() -> void:
	var g: Guild = game.feature("guild") as Guild; var n := g.unread() if g and g.has() else 0
	if n > words and words >= 0 and not front: say("message")
	words = n
	if scene_on or front or part_ == "" or part() == part_: return
	part_ = part()
	if playing: _stop(7.0); rest = _now() + 9.0
	else: rest = minf(rest, _now() + 4.0)


func _fade(k: String, to: float, s: float) -> Tween:
	if fades.has(k) and fades[k].is_valid(): fades[k].kill()
	var t := create_tween(); fades[k] = t; t.tween_property(loops[k] if loops.has(k) else voices[k][0], "volume_db", to, s); return t


func _process(_d: float) -> void:
	var gone: bool = (game.settings.hush or Phone.real) and not DisplayServer.window_is_focused()        # on a phone somebody is calling, and there is no setting for it
	if gone != away:
		if hush: hush.kill()
		away = gone; hush = create_tween(); hush.tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001))), db_to_linear(AudioServer.get_bus_volume_db(0)), 0.0 if gone else 1.0, 0.8)
	if wanted != "": _begin()
	if not asked.is_empty(): _leave()
	if _now() > look: look = _now() + 1.0; _look()
	if scene_on or front or _now() < rest: return
	if not playing: _play()
	else: _stop(5.0); rest = _now() + randf_range(30.0, 60.0)        # then let the valley be heard


## How loud a bus is right now, in dB, for the tests.
static func loud(bus: String) -> float: return AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index(bus), 0)


## A raid has its own music. The hideout's stops first and comes back a while after.
func scene(on: bool) -> void:
	scene_on = on; _stop(1.8); rest = _now() + 9.0
	var p: AudioStreamPlayer = voices.raid[0]
	if on: _fade("raid", -60.0, 0.05).kill(); p.stop(); for k: String in ["raid", "bell", "blast"]: last.erase(k)
	elif p.playing: _fade("raid", -60.0, 2.0).tween_callback(p.stop)


func cue(k: String) -> void:
	if k in KINDS: say(k)
