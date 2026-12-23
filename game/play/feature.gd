class_name Feature extends RefCounted
## One part of the game that sits on top of the yard. Each has a file of its own in play/, is saved under its id, and changes the economy only through the factors below.
## Everything here has a harmless default, so a feature overrides only what it needs.

var game: Game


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

# ---- what happens. All are called after the fact.
## Time has passed, up to a week at once. here is false for time spent away.
func passed(_seconds: float, _here: bool) -> void: pass
func bought(_k: int, _n: int) -> void: pass
func shifts(_count: int) -> void: pass
func rebuilt() -> void: pass
## A tower was finished; w is its entry in game.road.
func week(_w: Dictionary) -> void: pass

# ---- the screen
## Add to a panel. where is "yard", "company", "rebuild", "away", "lit" or "road"; box is the column to add to. Called each time the panel is opened.
func panel(_where: String, _box: Control, _panels: Panels) -> void: pass
## A small mark on a button at the right: "yard" or "company" if something there is worth a look.
func mark(_where: String) -> bool: return false
