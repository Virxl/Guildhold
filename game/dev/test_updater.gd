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
	var z := ZIPPacker.new(); z.open(zip); z.start_file("Guildhold.exe"); z.write_file(body); z.close_file(); z.close(); var h := HashingContext.new(); h.start(HashingContext.HASH_SHA256); h.update(body); var d := {zip = FileAccess.get_sha256(zip), exe = h.finish().hex_encode()}
	ok(Updater.unpack(zip, to, d) and FileAccess.get_file_as_bytes(to) == body, "unpacked"); ok(not Updater.unpack(zip, to, {zip = d.exe, exe = d.exe}), "another zip"); ok(not Updater.unpack(zip, to, {zip = d.zip, exe = d.zip}), "another program"); ok(not Updater.unpack(zip + "no", to, d), "no zip")
	# putting it in place, and going back when it cannot be
	var u := Updater.new(); u.exe = ProjectSettings.globalize_path("user://Swap.exe"); var put := func(p: String, s: String) -> void: var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(s); f.close()
	put.call(u.exe, "one"); put.call(u._beside("new"), "two"); ok(not u.swap() and FileAccess.get_file_as_string(u.exe) == "one", "not before it is ready"); u.state = Updater.READY; ok(u.swap() and FileAccess.get_file_as_string(u.exe) == "two" and FileAccess.get_file_as_string(u._beside("old")) == "one", "swapped")
	u.state = Updater.READY; ok(not u.swap() and FileAccess.get_file_as_string(u.exe) == "two", "nothing to put there: the program stays"); u.free()
	print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
