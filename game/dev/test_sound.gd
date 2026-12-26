extends SceneTree
## godot --headless --path . --script res://dev/test_sound.gd     Every sound is there, small, ready in time, and follows its slider.
var bad := 0; var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", what)
func wait(s: float) -> void: await create_timer(s).timeout
func _init() -> void:
	await process_frame
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = "user://test_sound.json"; g.start(); g.settings.hush = false; g.settings.mute = false
	# files
	var used := {}; for k: String in Sound.KINDS: for f: String in Sound.KINDS[k][0]: used[f] = true
	for k: String in Sound.LOOPS.keys() + Sound.PIECES.keys(): used[k] = true
	var bytes := 0; var long_ := 0.0
	for f: String in used:
		var path := "res://sounds/%s.wav" % f; ok(ResourceLoader.exists(path), "%s is there" % f); if not ResourceLoader.exists(path): continue
		var s: AudioStreamWAV = load(path); ok(s.format == AudioStreamWAV.FORMAT_QOA, "%s is packed" % f); bytes += s.data.size(); if f.begins_with("music_"): long_ += s.get_length()
	for f in DirAccess.get_files_at("res://sounds"): if f.ends_with(".wav"): ok(used.has(f.get_basename()), "%s is used" % f)
	ok(bytes < 40e6, "together %.1f MB" % (bytes / 1e6)); ok(long_ > 700.0, "music for %.1f minutes" % (long_ / 60.0))
	for d: String in Sound.WHEN: for k: String in Sound.WHEN[d]: ok(Sound.PIECES.has(k), k)
	for k: String in Sound.HUSH: ok(Sound.KINDS.has(k), k)
	for p: String in ["message", "stone", "coin", "bonus", "goal", "build", "find", "crown"]: ok(Sound.KINDS.has(p), p)
	# ready
	var snd := Sound.new(); root.add_child(snd); var t := Time.get_ticks_usec(); snd.setup(g, false); var took := (Time.get_ticks_usec() - t) / 1000.0; ok(took < 400.0, "ready in %.0f ms" % took)
	for k: String in Sound.KINDS: for p: AudioStreamPlayer in snd.voices[k]: ok(p.bus == ("Music" if k in ["raid", "win"] else "Effects"), "%s has a slider" % k)
	ok(snd.loops.music.bus == "Music" and snd.loops.fire_loop.bus == "Effects", "the long ones too")
	# the time of day picks the piece, and reading it does not hold up the game
	var at := [0.3]; snd.hour = func() -> float: return at[0]
	snd.rest = 0.0; t = Time.get_ticks_usec(); snd._play(); took = (Time.get_ticks_usec() - t) / 1000.0; ok(took < 8.0, "asked for in %.1f ms" % took); ok(snd.piece in Sound.WHEN.day, "by day " + snd.piece)
	for i in 100: if snd.wanted != "": await wait(0.05)
	ok(snd.wanted == "" and snd.loops.music.playing and snd.loops.music.stream.get_length() > 100.0, "it plays")
	for q: Array in [[0.7, "music_evening"], [0.9, "music_yard_2"]]:
		at[0] = q[0]; await wait(1.3); ok(not snd.playing and snd.part_ != "", "the light changes, the piece fades"); snd.rest = 0.0; await wait(1.0); ok(snd.piece == q[1], "%.1f: %s" % [q[0], snd.piece])
	at[0] = 0.02; ok(snd.part() == "day", "the morning is day"); at[0] = -1.0; ok(snd.part() in ["any", "night"], "without a time of day all of them")
	var last := ""; for i in 12:
		snd._play(); if snd.part_ == "any": ok(snd.piece != last, "never the same twice")
		last = snd.piece
	# large sounds make room; a won raid has its own piece
	at[0] = 0.9; snd._play(); for i in 100: if snd.wanted != "": await wait(0.05)
	await wait(1.6); var before: float = snd.loops.music.volume_db; snd.say("crown"); await wait(0.5); ok(snd.loops.music.volume_db < before - 6.0, "the music makes room: %.1f from %.1f" % [snd.loops.music.volume_db, before])
	snd.scene(true); snd.say("raid"); ok(snd.voices.raid[0].playing, "the raid has music"); snd.say("win"); await wait(1.5); ok(not snd.voices.raid[0].playing and snd.voices.win[0].playing, "which gives way when it is won"); snd.scene(false)
	# no click sounds the same as the one before
	snd.played.clear(); var takes := {}; for i in 24:
		snd.last.erase("stone"); for p: AudioStreamPlayer in snd.voices.stone: p.stop()
		snd.say("stone"); takes[snd.voices.stone[0].stream] = true
	ok(takes.size() == 8, "eight kinds of clicks: %d" % takes.size())
	# the sliders
	for q: Array in [["music_vol", "Music"], ["sound_vol", "Effects"]]:
		g.settings[q[0]] = 0; snd.levels(); ok(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(q[1])) < -70.0, "%s off" % q[1]); g.settings[q[0]] = 50; snd.levels(); var half := AudioServer.get_bus_volume_db(AudioServer.get_bus_index(q[1])); g.settings[q[0]] = 100; snd.levels(); ok(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(q[1])) > half + 6.0, "%s louder" % q[1])
	print("sounds in memory: %.1f MB all, music %.1f minutes" % [bytes / 1e6, long_ / 60.0])
	snd.queue_free(); await process_frame
	for f in DirAccess.get_files_at("user://"): if f.begins_with("test_sound"): DirAccess.remove_absolute("user://" + f)
	print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
