extends "res://dev/winhands.gd"
## The achievements with a real mouse: the note, the tab, the cards in several windows, and the settings of the build for Steam. With "pics" it also takes pictures.
func f() -> Achieve: return main.game.feature("achieve")
func page() -> AchievePage: var l: Array = main.panels.find_children("*", "AchievePage", true, false); return l[0] if not l.is_empty() else null
func goals() -> GoalsPanel: return main.panels.find_children("*", "GoalsPanel", true, false)[0]
func words(s: String, z: int, bold := false) -> float: return Kit.sans(bold).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
func snap(k: String) -> void:
	if "pics" not in OS.get_cmdline_user_args(): return
	await wait(0.8); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://achieve_%s.png" % k)
func fits(tag: String) -> void:
	for c in page().cards: var w: float = c.size.x - AchievePage.Card.LEFT - 12.0; ok(words(c.a.name, 16, true) <= w and words(c.a.says, 14) <= w and c.meter.size.x >= 40.0, "%s: the words of %s fit in %d" % [tag, c.a.id, w])
	var last := goals().tabs[4]; ok(last.get_global_rect().end.x < main.panels.get_global_rect().end.x - 40.0, tag + ": the tabs fit")
func updates_shown() -> bool: return main.panels.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == Hud.words.update.auto)
func _ready() -> void:
	var arg := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("--save="): arg = a.trim_prefix("--save=")
	for e in ["", ".bak"]: if FileAccess.file_exists(arg + e): DirAccess.remove_absolute(arg + e)
	await get_tree().process_frame; (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.8); ok(Platform.tried and not Platform.here() and get_tree().root.get_node_or_null("Platform") == null, "without Steam nothing is added")
	var g: Game = main.game; var r := g.rules; g.made = true; g.me.name = "Rowan"; g.settings.sound_vol = 0; g.met.append("grown"); (g.feature("guild") as Guild).create("Iron Wolves", 1, 1); for k in 6: r.lv[k] = [28, 22, 14, 9, 6, 2][k]
	r.best = 5; r.life = 2.4e6; g.clicks = 640; g.shifts_worked = 34; g.boosts(); await wait(4.0)
	var notes: Array = main.toasts.all.filter(func(t: Toasts.Toast) -> bool: return t.title.contains("chievement")); ok(f().count() >= 5, "earned: %s" % [f().have.keys()]); ok(notes.size() <= 1, "one note for all of them: %d" % notes.size())
	GoalsPanel.tab = 0; main._go("goals"); await wait(0.5); ok(goals().tabs.size() == 6 and goals().tabs[4].visible, "the tab is there"); ok(goals().tabs[4].mark, "and marked"); await click(mid(goals().tabs[4])); await wait(0.4)
	ok(page().is_visible_in_tree() and not goals().bar.is_visible_in_tree() and not goals().log_.is_visible_in_tree() and not goals().pets_.is_visible_in_tree(), "alone on the page"); ok(page().cards.size() == Achieve.all.size() and f().fresh.is_empty(), "all are listed, and looked at"); ok(not f().has((page().grid.order[0] as AchievePage.Card).a) and f().has((page().grid.order[-1] as AchievePage.Card).a), "what is open comes first")
	await snap("1280x720" if get_window().size.x < 1400 else "large"); for z: Vector2i in [Vector2i(1280, 720), Vector2i(960, 560), Vector2i(1920, 1080), Vector2i(1000, 1300)]: get_window().size = z; await wait(0.5); main._go("yard"); main._go("goals"); await wait(0.4); ok(GoalsPanel.tab == 4, "the tab is remembered"); fits(str(z)); await snap("%dx%d" % [z.x, z.y])
	get_window().size = Vector2i(1280, 720); await wait(0.4); var had := f().count(); g.clicks = 1000; await wait(4.0); ok(f().count() == had + 1 and f().have.has("CLICKS_1000"), "one more while you look")
	for i in [0, 1, 4]: await click(mid(goals().tabs[i])); await wait(0.15); ok([goals().bar, goals().log_, null, null, page()][i].is_visible_in_tree(), "tab %d" % i)
	GoalsPanel.tab = 0; main.panels.part = "game"; main._go("settings"); await wait(0.4); ok(updates_shown(), "the setting for updates is there"); main._go("yard"); await wait(0.2); Updater.steam = true; main.panels.part = "game"; main._go("settings"); await wait(0.4); ok(main.panels.kind == "settings" and not updates_shown(), "but not on Steam"); await snap("settings_steam"); Updater.steam = false
	print("RESULT %d checks, %d failed" % [n, bad]); print("DONE"); get_tree().quit(1 if bad else 0)
