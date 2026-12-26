class_name Feature extends RefCounted
## One part of the game that sits on top of the yard. Each has a file of its own in play/, is saved under its id, and changes the economy only through the factors below.
## Everything here has a harmless default, so a feature overrides only what it needs.

var game: Game
## The character is put away. The game holds its features and they hold it: without this neither would ever leave the memory.
func let_go() -> void: game = null


func id() -> String: return ""
## A new character: back to nothing.
func reset() -> void: pass
## For the save file. from_dict must take anything, also {} from an older save or damaged data, without failing.
func to_dict() -> Dictionary: return {}
func from_dict(_d: Dictionary) -> void: reset()

# ---- the economy. Call game.boosts() whenever one of these answers changes.
## Multiplies what station k makes / what it costs. 1 is no change.
func rate_factor(_k: int) -> float: return 1.0
func price_factor(_k: int) -> float: return 1.0
## Multiplies what one shift earns.
func shift_factor() -> float: return 1.0
## Multiplies what a click on the chest earns / how many materials quests bring.
func click_factor() -> float: return 1.0
func material_factor() -> float: return 1.0
## Multiplies what raid training costs.
func training_factor() -> float: return 1.0
## Points this adds to one strength for raids: 0 attack, 1 magic, 2 defense. Read each time, so nothing has to be called when it changes.
func raid_points(_bar: int) -> int: return 0

# ---- what happens. All are called after the fact.
## Time has passed, up to a week at once. here is false for time spent away.
func passed(_seconds: float, _here: bool) -> void: pass
func bought(_k: int, _n: int) -> void: pass        # _k is the business, or -1 for the Lockpick and Lucky clicks
func shifts(_count: int) -> void: pass
func rebuilt() -> void: pass
## Training for the raids was bought: many levels of bar 0 guns, 1 tools or 2 horses.
func trained(_bar: int, _many: int) -> void: pass
## A boss has fallen and you had a part in it. e is its entry in game.road: {n, cash, first, part, drops}. Put what you found into e.drops as {id, n}; the page after the raid shows it.
func raided(_e: Dictionary) -> void: pass

# ---- the screen
## Add to a panel. where is "raid", "yard", "company", "rebuild", "away", "lit" or any kind of your own opened with panels.open(kind); box is the column to add to. Called each time the panel is opened.
func panel(_where: String, _box: Control, _panels: Panels) -> void: pass
## A small mark on a button at the right, named after the panel it opens, if something there is worth a look.
func mark(_where: String) -> bool: return false
