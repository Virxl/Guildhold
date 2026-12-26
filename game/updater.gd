class_name Updater extends Node
## Keeps the game up to date. When the program starts it asks the download page for update.json, and if that names a newer version
## it downloads it, checks it and puts it in the place of the program. Nothing about the player or this PC is sent.
## Only an update signed with our key is ever used: whoever could change the download page could still not change the game.
## server/release.sh makes update.json, and update-linux.json for Linux; both have to be on every release.
## The program is swapped by renaming, which both systems allow while it runs.
## An Android app cannot replace itself. There it only says that a new version is out, and the button opens the download.

signal changed                       # the state is another one

enum {OFF, LOOKING, NEWEST, LOADING, READY, STUCK, FAILED}
const HOME := "https://github.com/Virxl/Guildhold/releases"
const MOST := 400 * 1048576          # no version is ever this large
const KEY := """-----BEGIN PUBLIC KEY-----
MIIBojANBgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEAjnQfL3TKmUwdbOB16YGK
hHdYHpss6gzhsEhiZdhesv/34VdtlkysnOcCYB5sl+hur7Bzze00hnuzpwjwpS24
eC9DL0QMS7cnG94JlM7JLT1HIUCSxfb4ygr3RYnnWOWyvvLZwpdjIsmACumGr+wf
IzAHVKrXBbTnwdP0WGO4TXl5KO96YAsGKT9iqmZNn5xkka8TJXu2ADpAy5uwrFvv
l+dZdoE+16yzi+udBZZ02S13oRg8JXfSa1OMaZ/dQ8VBrKe8NN4ThSz6uSBXG0iI
0W1EuKVmXBS5qyF+8Wy0kGtHbEdEkT97GcvZVTQyvfYFM2k7A0IGfsZMsut/LO4f
7t+G7WDGRMx/Hn5oNLz7swHD7GxXKeu19GxFQRbryn2lkg9XbqY3ujFT+zTQsV+3
FI/uvnawm/NqYSA8/MnnverZk0LUIFtrb2AihrtyCxjyZRyUdQqgbUnxGimxON98
LatNO0M20vCo3j0Md6SPYAqR03q3iMaselj4pV1BapmXAgMBAAE=
-----END PUBLIC KEY-----
"""

static var one: Updater
var state := OFF
var version := ""                    # the new one
var later := false                   # play first: it is put in place when the game closes
var exe := OS.get_executable_path()
var args := OS.get_cmdline_user_args()
var from := HOME
var news := {}
var net: HTTPRequest


static func now_() -> String: return str(ProjectSettings.get_setting("application/config/version"))
static func os_() -> String: return {"Windows": "windows", "Linux": "linux"}.get(OS.get_name(), "")
static var tells := OS.get_name() == "Android"       # it only says so
static func apk(v: String) -> String: return "%s/download/v%s/Guildhold-%s-android-test.apk" % [HOME, v, v]
## Where to get the new version by hand.
func page() -> String: return apk(version) if tells else HOME + "/latest"
## The program in the zip.
static func inside(os: String) -> String: return "Guildhold.x86_64" if os == "linux" else "Guildhold.exe"
static func list(os: String) -> String: return "update-linux.json" if os == "linux" else "update.json"
## On Steam the game is updated by Steam. The build for it has the feature "steam" (export_presets.cfg): there nothing here ever runs, nothing is asked of the download page, and the setting is not shown.
static var steam := OS.has_feature("steam") or OS.has_feature("play")        # Google Play does the same
static func just_done() -> bool: return "--updated" in OS.get_cmdline_user_args()


## Only the program people download updates itself: not the editor, and not the tests unless they bring their own address.
static func begin(tree: SceneTree, on: bool) -> void:
	if one or steam or not OS.has_feature("template") or os_() == "" and not tells: return
	var a := OS.get_cmdline_user_args(); var own := ""; for x in a: if x.begins_with("--update-from="): own = x.trim_prefix("--update-from=")
	if own == "" and "--offscreen" in a: return
	one = Updater.new(); one.name = "Updater"; if own != "": one.from = own
	tree.root.add_child.call_deferred(one); if on: one.ready.connect(one.look, CONNECT_ONE_SHOT)


func _ready() -> void: get_tree().create_timer(8.0).timeout.connect(func() -> void: _drop(_beside("old")))        # the version before, once this one runs


func _beside(what: String) -> String: return "%s.%s.%s" % [exe.get_basename(), what, exe.get_extension()]
func _drop(p: String) -> void: if FileAccess.file_exists(p): DirAccess.remove_absolute(p)
func _now_is(s: int) -> void: state = s; if one == self and "--update-from=" in " ".join(args): print("update: ", ["off", "looking", "newest", "loading", "ready", "stuck", "failed"][s], " ", version)
func _say(s: int) -> void: _now_is(s); changed.emit()


func look() -> void:
	if steam or state in [LOOKING, LOADING, READY]: return
	_say(LOOKING); _ask(from + "/latest/download/" + list(os_()), "", 12.0, 16384, _heard)


func _ask(url: String, file: String, seconds: float, most: int, then: Callable) -> void:
	if net: net.queue_free()
	net = HTTPRequest.new(); net.use_threads = true; net.timeout = seconds; net.body_size_limit = most; net.download_file = file; net.set_tls_options(Roots.trust()); add_child(net)
	net.request_completed.connect(func(how: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void: then.call(how == HTTPRequest.RESULT_SUCCESS and code == 200, body))
	if net.request(url, ["User-Agent: Guildhold"]) != OK: then.call(false, PackedByteArray())


func _heard(ok: bool, body: PackedByteArray) -> void:
	news = read(body.get_string_from_utf8()) if ok else {}
	if news.is_empty(): _say(FAILED); return
	if news.file != "Guildhold-%s-%s.zip" % [news.version, os_() if not tells else "windows"]: _say(FAILED); return        # signed, but for another system
	version = news.version
	if not newer(version, now_()): _say(NEWEST); return
	if just_done(): _say(FAILED); return        # it was just put in place and still is not here: once is enough
	if tells or not _can_write(): _say(STUCK); return
	_say(LOADING); WorkerThreadPool.add_task(func() -> void: var there: bool = FileAccess.file_exists(_beside("new")) and FileAccess.get_sha256(_beside("new")) == news.exe; _fetch.call_deferred(there))


func _fetch(there: bool) -> void:
	if there: _say(READY); return        # downloaded the last time
	DirAccess.make_dir_recursive_absolute(_folder()); _ask("%s/download/v%s/%s" % [from, version, news.file], _folder() + "/update.zip", 3600.0, int(news.size) + 1, _loaded)
func _folder() -> String: return ProjectSettings.globalize_path("user://update")


func _loaded(ok: bool, _b: PackedByteArray) -> void:
	if not ok: _drop(_folder() + "/update.zip"); _say(FAILED); return
	var zip := _folder() + "/update.zip"; var to := _beside("new"); var n := news
	WorkerThreadPool.add_task(func() -> void: var good := unpack(zip, to, n); _unpacked.call_deferred(good))
func _unpacked(good: bool) -> void:
	_drop(_folder() + "/update.zip"); if not good: _drop(_beside("new"))
	_say(READY if good else FAILED)


## From the zip to the program beside this one. Both have to be exactly what was signed.
static func unpack(zip: String, to: String, n: Dictionary) -> bool:
	if FileAccess.get_sha256(zip) != n.zip: return false
	var z := ZIPReader.new(); if z.open(zip) != OK: return false
	var b := z.read_file(inside(os_())); z.close(); if b.is_empty(): return false
	var f := FileAccess.open(to, FileAccess.WRITE); if f == null: return false
	var kept := f.store_buffer(b); f.close(); if OS.get_name() == "Linux" and FileAccess.set_unix_permissions(to, 0x1ed) != OK: return false        # rwxr-xr-x: it can be started
	return kept and FileAccess.get_sha256(to) == n.exe


## How much is there, from 0 to 1.
func share() -> float: return 1.0 if state == READY else clampf(float(net.get_downloaded_bytes()) / maxf(1.0, float(news.get("size", 1))), 0.0, 1.0) if net and state == LOADING else 0.0


func _can_write() -> bool:
	var p := _beside("try"); var f := FileAccess.open(p, FileAccess.WRITE); if f == null: return false
	f.close(); return DirAccess.remove_absolute(p) == OK


## The new program takes the name of this one. If that fails half way, everything is put back.
func swap() -> bool:
	if steam or state != READY: return false
	if not _whole(): _drop(_beside("new")); _now_is(FAILED); return false        # it has waited since the download, perhaps for hours
	var old := _beside("old"); _drop(old)
	if FileAccess.file_exists(old) or DirAccess.rename_absolute(exe, old) != OK: return false
	if DirAccess.rename_absolute(_beside("new"), exe) == OK: _now_is(NEWEST); return true
	DirAccess.rename_absolute(old, exe); return false


## Whether the program that waits is still exactly the one that was signed, and can be started.
func _whole() -> bool:
	var p := _beside("new"); if not FileAccess.file_exists(p) or FileAccess.get_sha256(p) != str(news.get("exe", "")): return false
	return OS.get_name() != "Linux" or FileAccess.get_unix_permissions(p) & 0x40 != 0 or FileAccess.set_unix_permissions(p, 0x1ed) == OK


## Swap, and start the new one as soon as this one has let go of everything.
func restart() -> bool:
	if not swap(): _say(FAILED); return false
	var a := PackedStringArray(["--headless"]) if "--offscreen" in args else PackedStringArray(); a.append("--"); for x in args: if x != "--updated": a.append(x)
	a.append("--updated"); if OS.get_name() != "Linux": OS.set_restart_on_exit(true, a); return true
	# Linux would start the old one, which it still knows under its new name. A shell waits until this one is gone, at most ten seconds.
	var sh := PackedStringArray(["-c", "n=0; while kill -0 $0 2>/dev/null && [ $n -lt 50 ]; do sleep 0.2; n=$((n+1)); done; exec \"$@\"", str(OS.get_process_id()), exe]); sh.append_array(a); return OS.create_process("/bin/sh", sh) > 0


# ---- what is in update.json

## Empty unless it is complete and signed by us.
static func read(text: String) -> Dictionary:
	var j := JSON.new(); if j.parse(text) != OK or not j.data is Dictionary: return {}
	var d: Dictionary = j.data; for k: String in ["version", "file", "zip", "exe", "sig"]: if not d.get(k) is String: return {}
	if not (d.get("size") is float or d.get("size") is int) or d.size <= 0 or d.size > MOST: return {}
	if not _plain(d.version, "0123456789.") or not _plain(d.file, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-") or not d.file.ends_with(".zip"): return {}
	var key := CryptoKey.new(); if key.load_from_string(KEY, true) != OK: return {}
	var sig := Marshalls.base64_to_raw(d.sig); if sig.size() != 384: return {}
	return d if Crypto.new().verify(HashingContext.HASH_SHA256, words(d).sha256_buffer(), sig, key) else {}
static func words(d: Dictionary) -> String: return "guildhold update\n%s\n%s\n%d\n%s\n%s\n" % [d.version, d.file, int(d.size), d.zip, d.exe]
static func _plain(s: String, of: String) -> bool:
	for c in s: if not of.contains(c): return false
	return s != "" and s.length() < 80


## 0.10 comes after 0.9.
static func newer(a: String, b: String) -> bool:
	var x := a.split("."); var y := b.split(".")
	for i in maxi(x.size(), y.size()):
		var p := int(x[i]) if i < x.size() else 0; var q := int(y[i]) if i < y.size() else 0
		if p != q: return p > q
	return false
