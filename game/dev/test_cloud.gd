extends SceneTree
## One save on two PCs, one after the other, as Steam Cloud carries it: the six files of steam/CLOUD.md go from one folder to the other when the game is closed, and nothing else does.
var bad := 0; var n := 0
func ok(yes: bool, what: String) -> void: n += 1; if not yes: bad += 1; print("FAIL ", what)
const FILES: Array[String] = ["save.json", "save.json.bak", "save_2.json", "save_2.json.bak", "save_3.json", "save_3.json.bak"]
var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
func at(pc: String, i := 0) -> String: return Game.slot_path("user://cloud_%s/save.json" % pc, i)
func on(pc: String, i := 0) -> Game: var g := Game.new(content); g.path = at(pc, i); g.start(); return g
## Files that are gone on one side go on the other too.
func carry(from: String, to: String) -> void:
	for f in FILES:
		var a := "user://cloud_%s/%s" % [from, f]; var b := "user://cloud_%s/%s" % [to, f]
		if FileAccess.file_exists(a): var o := FileAccess.open(b, FileAccess.WRITE); o.store_buffer(FileAccess.get_file_as_bytes(a)); o.close()
		elif FileAccess.file_exists(b): DirAccess.remove_absolute(b)
func wipe() -> void:
	for pc in ["a", "b"]:
		var d := "user://cloud_%s" % pc; DirAccess.make_dir_recursive_absolute(d); for f in DirAccess.get_files_at(d): DirAccess.remove_absolute(d.path_join(f))
func clan(g: Game) -> Guild: return g.feature("guild")

func _init() -> void:
	wipe(); OnlineGuild.address = ""; var g := on("a"); g.made = true; g.me.name = "Rowan"; for k in 6: g.rules.lv[k] = 9 - k
	g.clicks = 1500; g.boosts()
	clan(g).create("Iron Wolves", 1, 1); var link := OnlineGuild.new(); link.me = clan(g).link.me; link.guild = clan(g).link.guild; link.key = "k".repeat(48); link.remote = true; link._put("donate", {k = 1, n = 1}); clan(g).link = link; (g.feature("achieve") as Achieve).look()
	var id := link.me; var rid: String = link.waiting[0].a.rid; ok(g.save() and g.save(), "saved twice, so there is a backup"); carry("a", "b")

	# the second PC
	var was := OnlineGuild.address; OnlineGuild.address = "ws://127.0.0.1:9"; var h := on("b"); var l := clan(h).link as OnlineGuild
	ok(h.loaded and h.me.name == "Rowan" and h.clicks == 1500, "the same character"); ok(l != null and l.me == id and l.key == link.key and l.remote and l.has() and l.guild.name == "Iron Wolves", "the same member of the same guild, with the same key: %s" % [[l.me == id, l.key == link.key, l.remote, l.has(), l.guild.name if l.guild else "none"]]); ok(l.waiting.size() == 1 and l.waiting[0].a.rid == rid, "a request that was not answered keeps its number, so the server counts it once")
	ok((h.feature("achieve") as Achieve).has(Achieve.by_id.CLICKS_1000), "and what has been earned"); h.clicks = 1800; h.touch(); ok(h.save(), "played on"); ok(not FileAccess.file_exists(at("b") + ".lock"), "no lock comes along"); carry("b", "a")
	g = on("a"); ok(g.loaded and g.clicks == 1800 and clan(g).link.me == id, "back on the first with what was done on the second")

	# another clock: nothing is lost
	h = on("b"); var bank := h.rules.bank; var life := h.rules.life; h.last_seen = h.now() + 7200.0; h.last_touch = h.last_seen; h.save(); h = on("b"); h.visit(); ok(h.rules.bank >= bank and h.rules.life >= life and absf(h.last_seen - h.now()) < 5.0, "a PC whose clock is two hours behind carries on from there")

	# who was played last, when all files have the time of the download
	wipe(); for i in [0, 2, 1]: g = on("a", i); g.made = true; g.last_seen = 1.0e9 + [100, 300, 200][i]; g.save()
	carry("a", "b"); ok(Game.newest(at("b")) == 1 and Game.newest(at("a")) == 1, "the character played last is known on both"); ok(Game.newest("user://cloud_b/none.json") == 0, "and without saves it is the first")

	# a character taken off the list on one PC does not come back on the other
	g = on("a", 1); g.save(); g.save(); carry("a", "b"); g = on("a", 1); ok(g.remove(), "deleted on the first"); carry("a", "b"); ok(Game.characters(at("b"), content)[1] == null and Game.characters(at("b"), content)[0] != null, "gone on the second, and only that one")
	OnlineGuild.address = was; wipe(); print("RESULT %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
