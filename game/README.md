# Twelve Riders

A single-player idle game set in the Old West. The railroad blames your gang for a payroll robbery you didn't do. You build up a hideout, find eleven people, and rob twelve targets until you can prove who did it.

The rules and the words of this version are in `RAIDS.md` in the folder above. The story and the people are in `WESTERN.md`; its weekly calendar no longer holds.

## How to play
1. Click the strongbox for your first cash, then buy a better crowbar. A sign at the top says what to do next.
2. Open businesses and upgrade them. They make cash every second. As the hideout grows, people join your gang.
3. Open **Raid** and spend cash on **Guns, Tools and Horses**. Your gang adds to all three. Small jobs pay some extra cash.
4. When all three bars are full, press **Start the raid**. A raid never fails. It pays a lot of cash and gives you a star, and every star raises your income for good.
5. Get ready for the next target. You can go back to an old one for its second and third star.
6. Finish **Goals** along the way and collect what they pay. The nearest one is under your cash.

Later you can move the hideout: your businesses start over, and you keep your raids, stars, gang and training. Each move raises your income for good and earns experience, which buys perks.

**Classes.** You pick one of three and can change it at any time for free.

| Class | On raids | All the time |
|---|---|---|
| Gunslinger | +10% Guns | Clicks on the strongbox earn twice as much |
| Safecracker | +10% Tools | Raids pay 20% more |
| Rider | +10% Horses | Small jobs are ready sooner |

**Keys.** Space does the next step or upgrades the open business. T talks to whoever has something to say. E deals with whoever stopped on the road. 1 to 5 open the raid, the hideout, the gang, the goals and the settings. Escape closes a panel and speeds up a raid scene. F11 switches full screen.

**Characters.** There are up to three, each with their own hideout and save file (`save.json`, `save_2.json`, `save_3.json`). Settings, "Change character" goes back to the list. Deleting one asks first and renames its file to `.deleted`. The folder is still called "Twelve Fires": that is `config/name` in `project.godot`, and changing it would lose the saves.

## Run it
Start `Twelve Riders.exe` from a release, or run this folder with Godot 4.8: `godot --path game`. The game opens in a normal window. Settings, "View" turns it into a strip along the bottom of the desktop, and back.

To try things out quickly, use "Playtest tools" in the settings. "Ready for raid" fills all three bars.

## How the code is laid out
| Where | What |
|---|---|
| `rules.gd` | The numbers: businesses, prices, income, small jobs, moving. Nothing on screen |
| `game.gd` | One character's whole game: the rules, the gang, the story, time and the save file |
| `main.gd` | The window, what is on it, keys and clicks |
| `play/` | One file for each part on top of the rules, with its numbers and words in a json beside it. `feature.gd` is what they share |
| `play/goals.gd` | The goals: what each track counts, its steps and what they pay |
| `play/raid.gd` | Targets, stars, the three strengths and what a raid pays |
| `play/crew.gd`, `perks.gd`, `events.gd`, `improve.gd` | The gang's levels and work, perks, visitors on the road, improvements that businesses get by themselves |
| `play/orders.gd` | Not in use. It keeps what older saves have earned |
| `ui/` | The pages (`shop*` is the grid of upgrades, `raid_*` the raid, `gang_page`, `goals_*`), small panels, the pictures on the cards (`thumb*`), the character screens, sound |
| `world/` | The drawn scene: land, businesses, people, targets, the raid |
| `content.json` | Names of businesses, the gang, the twelve targets and the plans for moving |
| `first.json` | Character screens, classes, the opening, the first steps, what people say when they join |
| `story.json` | The question before each raid, two answers and how it went, and the ending |
| `talk.json` | What the gang tells you |
| `dev/` | Checks and pictures |

Sound and music are made by two scripts, `tools/make_sounds.py` and `tools/make_music.py` in the folder above.

## Test it
From this folder, with the Godot console program:
- `--headless --path . --script res://dev/test_rules.gd`, and the same with `test_game`, `test_crew`, `test_perks`, `test_events` and `test_improve`: the rules, each part and the save file
- `--headless --path . --script res://dev/pace.gd`: how long each raid takes to get ready for
- `--path . res://dev/winhands.tscn -- --offscreen --save=user://winhands.json`: plays the window with a real mouse and keyboard. `hands` does the same for the strip (add `--strip`), `castclick` for the character screen, `hand_events` for the visitors
- `--path . res://dev/shot_raid.tscn -- --offscreen --save=user://shotraid.json middle`: pictures of every panel, in `shots/`. `early` and `late` show other moments, and `raid` shows a whole raid
- `oldsave` and `whole` show what somebody with an older save sees. Give them a COPY of a save

Always pass `--save=` with a name of its own, so that a test never touches a real character.

With Python: `python dev/words.py` checks the texts for words that no longer fit the game, lost placeholders, lines that got too long and names nobody has. `python dev/words.py <commit>` compares with that commit.

## Wording
Say it plainly, in short sentences. A button says what happens when you press it. The gang talk like working people: what happened, what they need, what they think. Nothing suggests leaving the game. Nobody is shot. Use they/them for the player. The words to use are listed in `RAIDS.md`.
