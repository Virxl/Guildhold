extends "res://dev/winhands.gd"
## The pets with a real mouse: w7.sh pets click petsclick
## The first pet and its note, the tab, one click to take another along, how it follows and rests, a raid, a small window, animation off, and the strip.
func f() -> Pets: return main.game.feature("pets")
func page() -> PetsPage: var l: Array = main.panels.find_children("*", "PetsPage", true, false); return l[0] if not l.is_empty() else null
func goals() -> GoalsPanel: return main.panels.find_children("*", "GoalsPanel", true, false)[0]
## Without a screen the game takes its window for a minimized one, and the town stands still.
func awake() -> void: await wait(0.4); main.view.process_mode = Node.PROCESS_MODE_INHERIT; await wait(0.2)
func walker() -> Pet.Walker: return main.world.folk.get_node_or_null("Pet")
func words(s: String, z: int, bold := false) -> float: return Kit.sans(bold).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
func fits(tag: String) -> void:
	var p := page(); for c in p.cards:
		var w: float = c.size.x - c._left() - PetsPage.Card.SIDE; ok(words(c.p.name, 17, true) <= w and words(c.says, 14, c.has) <= w and Array(c.lines).all(func(s: String) -> bool: return words(s, 15) <= w), "%s: the words of %s fit in %d: %s %s" % [tag, c.p.id, w, c.says, c.lines])
		ok(c.has or 54.0 + 19.0 * (c.lines.size() - 1) < c.meter.position.y - 4.0, "%s: and leave room for the bar: %s" % [tag, c.p.id]); ok(not c.has or words(c.level, 14) + 8.0 + (words(Pets.ui.full, 14) if f().level(c.p.id) >= Pets.top() else 0.0) <= w, tag + ": and the level")
	ok(p.many.size.x + p.sum.size.x < p.size.x and p.sum.get_global_rect().end.x <= main.panels.get_global_rect().end.x, tag + ": the line on top fits")
func _ready() -> void:
	for e in ["", ".bak"]: if FileAccess.file_exists("user://petsclick.json" + e): DirAccess.remove_absolute("user://petsclick.json" + e)
	await get_tree().process_frame; (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.3); var g: Game = main.game; g.reset(); await wait(0.5); await awake(); g.made = true; g.me.name = "Wren"; var r := g.rules
	ok(walker() != null and not walker().visible, "nobody follows you at first"); g.met.append("grown"); (g.feature("guild") as Guild).create("Iron Wolves", 1, 1); for k in 5: r.lv[k] = 5; 
	r.life = 5000.0; r.rate(); await wait(1.3); main._go("goals"); await wait(0.3); ok(page() != null and not goals().tabs[2].visible and f().have.is_empty(), "no tab before the first pet"); main._go("yard"); await wait(0.2)
	r.lv[5] = 1; r.rate(); await wait(1.5); ok(f().with == "dog" and walker().visible and walker().pet.kind == "dog", "the dog is there"); var notes: Array = main.toasts.all.filter(func(t: Toasts.Toast) -> bool: return t.title == "New pet: Dog"); ok(notes.size() == 1, "one note says so")
	main._go("goals"); await wait(0.3); ok(GoalsPanel.tab == 0 and goals().tabs[2].visible, "Goals still opens where it was, with the new tab"); main._go("yard"); await wait(0.2)
	if not notes.is_empty(): await click(mid(notes[0])); await wait(0.4)
	ok(main.panels.kind == "goals" and GoalsPanel.tab == 2 and page().is_visible_in_tree(), "a click on it leads to the pets"); ok(page().cards.size() == 12 and page().cards[0].on and not page().cards[0].button.visible and page().cards[0].new_ and page().cards.slice(1).all(func(c: PetsPage.Card) -> bool: return not c.button.visible), "twelve cards, the dog is with you, nothing to press on the others"); ok(f().fresh.is_empty(), "seen"); fits("first")
	for i in [0, 1, 2]: await click(mid(goals().tabs[i])); await wait(0.15); ok([goals().bar, goals().log_, goals().pets_][i].is_visible_in_tree() and [goals().bar, goals().log_, goals().pets_].filter(func(c: Control) -> bool: return c.is_visible_in_tree()).size() == 1, "tab %d shows its page alone" % i)
	# another one while you look
	g.clicks = 2000; await wait(1.6); var cat := page().cards[1]; ok(cat.has and cat.button.visible and cat.new_ and f().with == "dog", "a second pet appears on the page"); await click(mid(cat.button)); await wait(0.3); ok(f().with == "cat" and cat.on and not cat.button.visible and page().cards[0].button.visible, "one click takes it along"); ok(walker().pet.kind == "cat", "and it is in the town"); await key(KEY_ESCAPE); ok(not main.panels.visible, "Escape leads back")
	# it follows and rests
	var you: Person = main.world.people[0]; you.position.x = 200.0; you.set_job(Person.Job.WALK); you.goal = 330.0; you.speed = 60.0; var went := 0.0; var gap := []; for i in 14: await wait(0.1); went = maxf(went, walker().pet.go); gap.append(you.position.x - walker().position.x)
	ok(went > 0.5 and gap[-1] > 0.0 and gap[-1] < 115.0, "it walks behind you: %s, %s" % [went, gap]); await wait(1.4); you.set_job(Person.Job.REST); you.wait = 60.0; you.goal = you.position.x; await wait(4.6); ok(not walker().walks and walker().pet.low > 0.9 and absf(walker().position.x - you.position.x) < 60.0, "and rests when you do: %s" % walker().pet.low)
	you.set_job(Person.Job.WALK); you.goal = 200.0; you.speed = 60.0; await wait(1.8); ok(walker().position.x > you.position.x and walker().pet.scale.x < 0.0, "on the way back it is behind you again"); main._people(); await wait(0.3); ok(walker() != null and main.world.folk.get_children().filter(func(c: Node) -> bool: return c is Pet.Walker).size() == 1 and walker().get_index() == main.world.folk.get_child_count() - 1, "still one when the people are set down again")
	# a raid
	var raid: Raid = g.feature("raid"); raid.start(0); for b in 3: raid.state()._bring(raid.guild().link.me, b, 9999, g.now())
	raid.state().raid.hp = 1.0; await wait(0.4); await click(mid(main.head.button)); await wait(1.6); ok(not main.watching.is_empty() and not walker().is_visible_in_tree(), "it stays at home during a raid"); main.world.hurry(); main.world.show_.finish(); await wait(0.6); main.pop.shut(); await wait(1.8); ok(main.watching.is_empty() and walker().is_visible_in_tree(), "and is back after it")
	# every pet, large and small windows
	for q: Dictionary in Pets.all: f().have[q.id] = Pets.most()
	f()._add_up(); f().serial += 1; GoalsPanel.tab = 2
	for z: Vector2i in [Vector2i(1600, 900), Vector2i(1280, 720), Vector2i(960, 560), Vector2i(2560, 1080), Vector2i(1000, 1300)]:
		get_window().size = z; await wait(0.5); main._go("goals"); await wait(0.4); ok(on_screen(main.panels.get_global_rect()), "%s: on screen" % z); fits(str(z)); var had := f().have; f().have = {}; f().have.dog = 0.0; f().with = "dog"; f().serial += 1; page().refresh(); await get_tree().process_frame; fits("%s, none" % z); f().have = had; page().refresh(); main._go("yard"); await wait(0.1)
	get_window().size = Vector2i(1600, 900); await wait(0.4); g.settings.motion = false; main._apply(); await wait(0.3); f().take("raven"); await wait(0.3); var at := walker().position; await wait(0.6); ok(walker().pet.kind == "raven" and walker().position == at and walker().visible, "without animation it stands still beside you"); g.settings.motion = true; main._apply()
	# saved, and in the strip
	main._do("set", ["strip", true]); await settled(); main = get_tree().current_scene; await wait(0.6); await awake(); ok(not main.big and f().with == "raven" and walker() != null and walker().visible, "the strip has it too"); GoalsPanel.tab = 2; await click(mid(main.icons.goals)); await wait(0.4); ok(main.panels.kind == "goals" and on_screen(main.panels.get_global_rect()) and page().is_visible_in_tree(), "with its page"); fits("strip"); await click(mid(page().cards[0].button)); ok(f().with == "dog", "and the same click")
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)
