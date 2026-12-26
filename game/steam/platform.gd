class_name Platform extends Node
## The way to Steam. The game never needs it: without the extension GodotSteam there is no singleton "Steam", nothing here is even added to the tree, and every call does nothing.
## The extension is looked for by name while the game runs, so that no script depends on it. It is not part of this repository; steam/BUILD.md says where it goes.
## NOT TESTED with the real Steam: there was no account and no extension when this was written. dev/test_achieve.gd runs it against a stand-in with the same names.
## Names used, from the documentation of GodotSteam 4: steamInitEx, run_callbacks, getAchievement, setAchievement, storeStats.

const APP := "steam/app_id"          # the number Steam gives the game, in project.godot. Not there yet: 0 leaves it to Steam, which tells a game that it has started itself

static var one: Platform
static var tried := false
static var said := ""                # why there is no Steam, for the log
static var sent := {}                # achievements Steam has been told of since the start
var api: Object


static func app_id() -> int: var v: Variant = ProjectSettings.get_setting(APP, 0); return maxi(0, int(v)) if v is int or v is float or v is String else 0
static func here() -> bool: return one != null


## Once, at the start. False if the game runs without Steam.
static func begin(tree: SceneTree) -> bool:
	if tried: return one != null
	tried = true
	if not Engine.has_singleton("Steam"): said = "no extension"; return false
	var x := Engine.get_singleton("Steam"); said = _open(x); if said != "": print("steam: ", said); return false
	one = Platform.new(); one.name = "Platform"; one.api = x; one.process_mode = Node.PROCESS_MODE_ALWAYS; tree.root.add_child.call_deferred(one); return true


## Empty if Steam is there and knows the game.
static func _open(x: Object) -> String:
	for m in ["run_callbacks", "getAchievement", "setAchievement", "storeStats"]: if not x.has_method(m): return "another version of the extension: no " + m
	var out: Variant
	if x.has_method("steamInitEx"): out = x.call("steamInitEx", true, app_id(), false) if x.get_method_argument_count("steamInitEx") == 3 else x.call("steamInitEx", app_id(), false)        # older versions ask first whether to fetch the statistics
	elif x.has_method("steamInit"): out = x.call("steamInit")
	else: return "another version of the extension: no start"
	if out is Dictionary: return "" if int(out.get("status", 1)) == 0 else "not started: %s" % out.get("verbal", "no reason given")        # 0 is k_ESteamAPIInitResult_OK
	return "" if out == true else "not started"


func _process(_d: float) -> void: api.call("run_callbacks")


## Tell Steam what has been earned. Each is told once, and one that Steam already has is left alone. Cheap to call again.
static var unsent := false; static var again := 0
static func earned(ids: Array) -> void:
	if one == null: return
	var fresh := false
	for id: String in ids:
		if sent.has(id): continue
		var was: Variant = one.api.call("getAchievement", id)        # {ret, achieved}. ret is false while Steam does not know it, or has not sent the list yet
		if not was is Dictionary or was.get("ret") != true: continue        # asked again the next time
		if was.get("achieved") == true: sent[id] = true
		elif one.api.call("setAchievement", id) == true: sent[id] = true; fresh = true
	unsent = unsent or fresh; var t := Time.get_ticks_msec(); if unsent and (fresh or t >= again): unsent = not is_same(one.api.call("storeStats"), true); again = t + 60000        # what Steam did not take is sent again a minute later
