# Guildhold

A single-player idle game about a fantasy adventurers' guild. The old guild lost to the Black Dragon and broke up. You open its hall again, find eleven members, and beat twelve bosses until the roads are safe and you know why the monsters came back.

The theme, the words everybody uses, prestige and the guild hall are in `GUILD.md` in the folder above.

## How to play
1. Click the treasure chest for your first gold, then buy a better lockpick. A sign at the top says what to do next.
2. Open businesses and upgrade them. They make gold every second. As the town grows, people join your guild.
3. Open **Raid** and spend gold on **Weapons, Magic and Armor**. Your members add to all three. Quests pay some extra gold.
4. When all three bars are full, press **Fight**. A raid never fails. It pays a lot of gold and gives you a star, and every star raises your income for good.
5. Get ready for the next boss. You can go back to an old one for its second and third star.
6. After your first raid the **Guild hall** opens. You and your members donate gold to its six buildings, and every level helps the whole guild for good.
7. Finish **Goals** along the way and collect what they pay. The nearest one is under your gold.

Later you can **prestige**. It asks for stars, not for gold or time. Your gold, businesses and lockpick start over, and you keep your members, stars, raid gear, guild hall, goals and perks. Each prestige raises your income for good, gives you a new rank with something that changes how you play, and earns prestige points for perks.

**Classes.** You pick one of three and can change it at any time for free.

| Class | On raids | All the time |
|---|---|---|
| Ranger | +10% Weapons | Clicks on the chest earn twice as much |
| Mage | +10% Magic | Raids pay 20% more |
| Knight | +10% Armor | Quests are ready sooner |

**Keys.** Space does the next step or upgrades the open business. T talks to whoever has something to say. E deals with whoever stopped on the road. 1 to 5 open the upgrades, the raid, the guild, the goals and the settings. Escape closes a panel and speeds up a raid scene. F11 switches full screen.

**Characters.** There are up to three, each with their own guild and save file (`save.json`, `save_2.json`, `save_3.json`). Settings, "Change character" goes back to the list. Deleting one asks first and renames its file to `.deleted`. The folder is still called "Twelve Fires": that is `config/name` in `project.godot`, and changing it would lose the saves.

## Run it
Start the program from a release, or run this folder with Godot 4.8: `godot --path game`. The game opens in a normal window. Settings, "View" turns it into a strip along the bottom of the desktop, and back.

To try things out quickly, use "Playtest tools" in the settings. "Ready for raid" fills all three bars.

## How the code is laid out
| Where | What |
|---|---|
| `rules.gd` | The numbers: businesses, prices, income, quests, prestige. Nothing on screen |
| `game.gd` | One character's whole game: the rules, the guild, the story, time and the save file |
| `main.gd` | The window, what is on it, keys and clicks |
| `play/` | One file for each part on top of the rules, with its numbers and words in a json beside it. `feature.gd` is what they share |
| `play/goals.gd` | The goals: what each track counts, its steps and what they pay |
| `play/raid.gd` | Bosses, stars, the three strengths and what a raid pays |
| `play/crew.gd`, `perks.gd`, `events.gd`, `improve.gd` | The members' levels and work, perks, visitors on the road, improvements that businesses get by themselves |
| `play/hall.gd` | The guild hall: its buildings, your donations and everybody else's |
| `play/orders.gd` | Not in use. It keeps what older saves have earned |
| `ui/` | The pages (`shop*` is the grid of upgrades, `raid_*` the raid, `gang_page`, `goals_*`), small panels, the pictures on the cards (`thumb*`), the character screens, sound |
| `world/` | The drawn scene: land, businesses, people, bosses, the raid |
| `content.json` | Names of businesses, the members, and the twelve bosses with their towns and clues |
| `first.json` | Character screens, classes, the opening, the first steps, what people say when they join |
| `story.json` | The question before each raid, two answers and how it went, and the ending |
| `talk.json` | What the members tell you |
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
Say it plainly, in short sentences. A button says what happens when you press it. The members talk like working people: what happened, what they need, what they think. Nothing suggests leaving the game. No old-fashioned speech and no jokes about fantasy. Use they/them for the player. The words to use are listed in `GUILD.md`.

The story in short: ward stones kept the monsters off the roads, and they need a new crystal every year. Harrow, the queen's steward, kept the crystal money and sent the old guild glass. The stones went dark, the monsters came back, and the old guild went up to the Black Dragon with crystals that did nothing.
