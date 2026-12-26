extends SceneTree
## Which updates the game takes: only a complete one, newer, signed by us, with exactly the files that were signed.
var bad := 0; var n := 0
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
const GOOD := {"version": "0.0.1", "file": "Guildhold-0.0.1-windows.zip", "size": 5, "zip": "594e519ae499312b29433b7dd8a97ff068defcba9755b6d5d00e84c524d67b06", "exe": "2d711642b726b04401627ca9fbac32f5c8530fb1903cc4db02258717921a4881", "sig": "hxCabhJ/dasWHKbjIh+8fYiaJlEXMsegxq86/dYPz2y+dJ4gTgK6Km47sVC/9tc5TdO8y6c23vFvtJyVqpflEipLcOAx0/jx7HkcyYa5ly54ZdE11ndxRxf6oDaNjF6iYRpgslZQ/A4tezMOudJXG73EoH3SA5He5iPdetyVdGlAfKGA4WJXeT+m/mK82iR8OJtE6bX6yu+HcxcVsG3TgmziQ16q4DKOArCd+0i8q/0qhC92ewE9dayl7+sbrG1RGbOJuN8Ua04xmCWSk2IIOn+bYeHJ1jpUpGyg1B1X/oBbWXlH2zHFmqkwmmlo0UqWDypY+rxFwJgio40NG6Taaj8bZLnvAav7iewajYqv0fvQhjlt6bsABIylWnxaznRm4OKqh7lwEKy1S9u4AurLlT48H3l0WmkXg563JiDh0ihiIYIAIAW5VLL5IklcataitHiLGdAba0FB7wyfAq+J3l4f6V3jBpECehy63ghp8J3RSY492ytT8ubasYFR4K7M"}
func with(k: String, v: Variant) -> String: var d := GOOD.duplicate(); d[k] = v; return JSON.stringify(d)
func _init() -> void:
	ok(not Updater.read(JSON.stringify(GOOD)).is_empty(), "one that we signed")
	for q: Array in [["version", "9.9"], ["file", "Other.zip"], ["size", 6], ["zip", "2d711642b726b04401627ca9fbac32f5c8530fb1903cc4db02258717921a4881"], ["exe", "594e519ae499312b29433b7dd8a97ff068defcba9755b6d5d00e84c524d67b06"], ["sig", ""], ["sig", "AAAA"], ["sig", Marshalls.raw_to_base64("x".repeat(384).to_ascii_buffer())], ["version", 1], ["size", -1], ["size", "5"], ["file", "../../x.zip"], ["exe", null]]: ok(Updater.read(with(q[0], q[1])).is_empty(), "changed: %s" % [q])
	for s in ["", "{}", "[]", "null", "<html>Not found</html>", "{\"version\": "]: ok(Updater.read(s).is_empty(), "nonsense: " + s)
	for q: Array in [["0.13", "0.12", true], ["0.10", "0.9", true], ["1.0", "0.99", true], ["0.13.1", "0.13", true], ["0.13", "0.13", false], ["0.13.0", "0.13", false], ["0.9", "0.10", false], ["0.12", "0.13", false]]: ok(Updater.newer(q[0], q[1]) == q[2], "newer: %s" % [q])
	var zip := ProjectSettings.globalize_path("user://t.zip"); var to := ProjectSettings.globalize_path("user://t.exe"); var body := "a program".to_utf8_buffer()
	var z := ZIPPacker.new(); z.open(zip); z.start_file("Guildmoor.exe"); z.write_file(body); z.close_file(); z.close(); var h := HashingContext.new(); h.start(HashingContext.HASH_SHA256); h.update(body); var d := {zip = FileAccess.get_sha256(zip), exe = h.finish().hex_encode()}
	ok(Updater.unpack(zip, to, d) and FileAccess.get_file_as_bytes(to) == body, "unpacked"); ok(not Updater.unpack(zip, to, {zip = d.exe, exe = d.exe}), "another zip"); ok(not Updater.unpack(zip, to, {zip = d.zip, exe = d.zip}), "another program"); ok(not Updater.unpack(zip + "no", to, d), "no zip")
	ok(Updater.inside("linux") == "Guildmoor.x86_64" and Updater.inside("windows") == "Guildmoor.exe" and Updater.list("windows") == "guildmoor-windows.json" and Updater.list("linux") == "guildmoor-linux.json", "each system its own"); var lin := Updater.new(); lin.exe = "/home/a/Guildhold.x86_64"; ok(lin._beside("new") == "/home/a/Guildhold.new.x86_64", "beside it: " + lin._beside("new")); lin.free()
	# putting it in place, and going back when it cannot be
	var u := Updater.new(); u.exe = ProjectSettings.globalize_path("user://Swap.exe"); var put := func(p: String, s: String) -> void: var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(s); f.close()
	put.call(u.exe, "one"); put.call(u._beside("new"), "two"); ok(not u.swap() and FileAccess.get_file_as_string(u.exe) == "one", "not before it is ready")
	u.news = {exe = "two".sha256_text()}; put.call(u._beside("new"), "tw"); u.state = Updater.READY; ok(not u.swap() and FileAccess.get_file_as_string(u.exe) == "one" and not FileAccess.file_exists(u._beside("new")) and u.state == Updater.FAILED, "damaged while it waited: the program stays")
	put.call(u._beside("new"), "two"); u.state = Updater.READY; ok(u.swap() and FileAccess.get_file_as_string(u.exe) == "two" and FileAccess.get_file_as_string(u._beside("old")) == "one", "swapped")
	u.state = Updater.READY; ok(not u.swap() and FileAccess.get_file_as_string(u.exe) == "two", "nothing to put there: the program stays"); u.free()
	# on Steam none of it runs: no request, nothing swapped. Everywhere else it does
	ok(not Updater.steam, "this is not the build for Steam"); Updater.steam = true; u = Updater.new(); root.add_child(u); u.look(); ok(u.state == Updater.OFF and u.net == null, "on Steam nothing is asked for"); Updater.begin(self, true); ok(Updater.one == null, "and nothing is started")
	u.exe = ProjectSettings.globalize_path("user://Swap.exe"); put.call(u._beside("new"), "three"); u.state = Updater.READY; ok(not u.swap() and FileAccess.get_file_as_string(u.exe) == "two", "nor swapped"); Updater.steam = false; u.state = Updater.OFF; u.from = "http://127.0.0.1:9"; u.look(); ok(u.state != Updater.OFF and u.net != null, "without Steam it asks"); u.free()
	# a phone: the same checks, then Android gets the file. dev/update_page.py is the download page, with files signed by our key
	Updater.phone = true; ok(Updater.list("android") == "guildmoor-android.json" and Updater.named("0.18", "android") == "Guildmoor-0.18-android-test.apk", "the names on the download page")
	u = Updater.new(); root.add_child(u); u._heard(true, JSON.stringify(GOOD).to_utf8_buffer()); ok(u.state == Updater.FAILED, "what is meant for a PC is not for a phone"); u.free()
	var at := ""; for x in OS.get_cmdline_user_args(): if x.begins_with("page="): at = x.trim_prefix("page=")
	if at != "": await process_frame; await _phone(at)
	Updater.phone = false
	print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)



func _until(u: Updater, s: Array) -> void:
	for i in 600:
		if u.state in s: return
		await create_timer(0.05).timeout
func _phone(at: String) -> void:
	var given: Array[String] = []; var answer := [OK]; Updater.opens = func(p: String) -> int: given.append(p); return answer[0]
	var made := func() -> Updater: var u := Updater.new(); u.from = at; root.add_child(u); return u
	ProjectSettings.set_setting("application/config/version", "0.0.1"); Updater.costs = func() -> bool: return true
	var u: Updater = made.call(); DirAccess.make_dir_recursive_absolute(u._folder()); for f in DirAccess.get_files_at(u._folder()): u._drop(u._folder() + "/" + f)
	u.look(); await _until(u, [Updater.STUCK, Updater.FAILED]); ok(u.state == Updater.STUCK and u.asks and u.version != "" and DirAccess.get_files_at(u._folder()).is_empty(), "on mobile data it asks first: %s" % u.state)
	u.go(); ok(u.state == Updater.LOADING, "and then loads"); await _until(u, [Updater.READY, Updater.FAILED]); ok(u.state == Updater.READY and FileAccess.get_sha256(u.new_()) == u.news.exe and not FileAccess.file_exists(u._folder() + "/update.zip"), "all there and checked")
	ok(not u.swap() and u.state == Updater.READY and given.is_empty(), "closing the game changes nothing"); u.go(); ok(given == [u.new_()] and u.new_().is_absolute_path() and u.new_().ends_with("-android-test.apk"), "Android gets the file: %s" % [given]); var file := u.new_(); u.free()
	u = made.call(); u.look(); await _until(u, [Updater.STUCK, Updater.READY, Updater.FAILED]); ok(u.state == Updater.READY, "the next time it is not loaded again, and nobody is asked"); answer[0] = FAILED; ok(not u.install() and u.state == Updater.STUCK and not u.asks, "Android did not take it"); given.clear(); u.go(); ok(given == [Updater.apk(u.version)], "then by hand: %s" % [given])
	answer[0] = OK; u.state = Updater.READY; var f := FileAccess.open(file, FileAccess.READ_WRITE); f.seek(1000); f.store_string("changed"); f.close(); given.clear(); ok(not u.install() and u.state == Updater.FAILED and given.is_empty() and not FileAccess.file_exists(file), "changed while it waited: never given to Android"); u.free()
	Updater.costs = func() -> bool: return false
	u = made.call(); u.look(); await _until(u, [Updater.READY, Updater.STUCK, Updater.FAILED]); ok(u.state == Updater.READY, "without a limit it loads by itself")
	u.tidy(); ok(FileAccess.file_exists(file), "what waits stays"); ProjectSettings.set_setting("application/config/version", u.version); u.tidy(); ok(not FileAccess.file_exists(file), "once installed the file goes"); u.state = Updater.OFF; u.look(); await _until(u, [Updater.NEWEST, Updater.FAILED]); ok(u.state == Updater.NEWEST, "and this one is the newest"); u.free()
	ProjectSettings.set_setting("application/config/version", "0.0.1"); u = made.call(); u.from = at + "/bad"; u.look(); await _until(u, [Updater.READY, Updater.STUCK, Updater.FAILED]); ok(u.state == Updater.FAILED and DirAccess.get_files_at(u._folder()).is_empty(), "another file than the signed one is thrown away: %s" % u.state); u.free(); Updater.opens = OS.shell_open
