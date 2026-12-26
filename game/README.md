# Guildhold

A fantasy idle game built around guilds. You rebuild a town, join or create a guild, and work together toward a big raid boss every week. After twelve bosses they come round again.

The design of version 0.7 is in `CLANS.md` in the folder above. The theme and the words everybody uses are in `GUILD.md`; where the two differ, `CLANS.md` counts.

**Words.** On screen it is always a **guild**, and every member is a real player. In the code the same thing is called guild (`Guild`, `guild_state.gd`, page kind `company`). It is offline for now, with you as the only member.

## How to play
1. Click the treasure chest for your first gold, then buy a better lockpick. A sign at the top says what to do next.
2. Open businesses and upgrade them. They make gold every second.
3. Once the town has grown a little, guilds open. Create one and start this week's raid. Quests pay some extra gold and bring supplies. Three guild tasks at a time give bonuses.
4. **Step 1:** gather Food, Potions and Shields. **Step 2:** attack the boss until its health is gone. A boss can be fought again, and there is no time limit.
5. Train Attack, Magic and Defense, craft equipment, and donate to the guild hall. The collection log shows what is still missing.
6. Finish **Goals** along the way and collect what they pay.

Later you can **prestige**. It asks for gold earned in all. Your gold, businesses and lockpick start over, and you keep your guild, raid training, equipment, collection log, goals and perks. Each prestige raises your income for good, gives you a new rank with something that changes how you play, and earns prestige points for perks.

**Classes.** You pick one of three and can change it at any time for free.

| Class | On raids | All the time |
|---|---|---|
| Ranger | +10% Attack | Clicks on the chest earn twice as much |
| Mage | +10% Magic | Raids pay 20% more |
| Knight | +10% Defense | Quests are ready sooner |

**Keys.** Space does the next step or upgrades the open business. E deals with whoever stopped on the road. 1 to 6 open Upgrades, Guild, Raid, Equipment, Goals and Settings. Escape closes a menu and speeds up a raid scene. F11 switches full screen.

**Characters.** There are up to three, each with their own town, guild and save file (`save.json`, `save_2.json`, `save_3.json`). Settings, "Change character" goes back to the list. Deleting one asks first and renames its file to `.deleted`. The folder is still called "Twelve Fires": that is `config/name` in `project.godot`, and changing it would lose the saves.

## Run it
Start the program from a release, or run this folder with Godot 4.8: `godot --path game`. The game opens in a normal window. Settings, "View" turns it into a strip along the bottom of the desktop, and back.

To try things out quickly, use "Playtest tools" in the settings.

## How the code is laid out
| Where | What |
|---|---|
| `rules.gd` | The numbers: businesses, prices, income, quests, prestige. Nothing on screen |
| `game.gd` | One character's whole game: the rules, the first steps, time and the save file |
| `guild/` | One guild and all its rules (`guild_state.gd`), its numbers and words (`guild.json`), and how the game reaches it (`guild_link.gd`, `local_guild.gd`) |
| `main.gd` | The window, what is on it, keys and clicks |
| `play/` | One file for each part on top of the rules, with its numbers and words in a json beside it. `feature.gd` is what they share |
| `play/goals.gd` | The goals: what each track counts, its steps and what they pay |
| `play/guild.gd`, `raid.gd`, `hall.gd` | Your side of the guild, the raid and the guild hall. Pages call these |
| `play/armory.gd`, `collection.gd` | Equipment and crafting, and the collection log |
| `play/perks.gd`, `events.gd`, `improve.gd`, `crew.gd` | Perks, visitors on the road, improvements that businesses get by themselves; `crew.gd` only keeps what old saves had from the team of 0.6 |
| `play/orders.gd` | Not in use. It keeps what older saves have earned |
| `ui/` | The pages (`shop*` is the grid of upgrades, `raid_*` the raid, `guild_*` the guild, `class_page`, `goals_*`), small panels, the pictures on the cards (`thumb*`), the character screens, sound |
| `world/` | The drawn scene: land, businesses, people, bosses, the raid |
| `content.json` | Names of businesses and the twelve bosses |
| `first.json` | Character screens, classes, the opening and the first steps |
| `dev/` | Checks and pictures |

Sound and music are made by two scripts, `tools/make_sounds.py` and `tools/make_music.py` in the folder above.

## Test it
From this folder, with the Godot console program:
- `--headless --path . --script res://dev/test_rules.gd`, and the same with `test_game`, `test_guild`, `test_raid`, `test_hall`, `test_crew`, `test_perks`, `test_events` and `test_improve`: the rules, each part and the save file
- `--headless --path . --script res://dev/pace.gd`: how long each raid takes to get ready for
- `--path . res://dev/winhands.tscn -- --offscreen --save=user://winhands.json`: plays the window with a real mouse and keyboard. `hands` does the same for the strip (add `--strip`), `castclick` for the character screen, `hand_events` for the visitors
- `--path . res://dev/shot_raid.tscn -- --offscreen --save=user://shotraid.json middle`: pictures of every panel, in `shots/`. `early` and `late` show other moments, and `raid` shows a whole raid
- `oldsave` and `whole` show what somebody with an older save sees. Give them a COPY of a save

Always pass `--save=` with a name of its own, so that a test never touches a real character.

With Python: `python dev/words.py` checks the texts for words that no longer fit the game (such as team, or guild for guild), lost placeholders and lines that got too long. `python dev/words.py <commit>` compares with that commit.

## Wording
Say it plainly, in short sentences. A button says what happens when you press it. Nothing suggests leaving the game. No old-fashioned speech and no jokes about fantasy. Use they/them for the player. The words to use are listed in `GUILD.md`.

The story in short: ward stones kept the monsters off the roads, and they need a new crystal every year. Harrow, the queen's steward, kept the crystal money and sent the old guild glass. The stones went dark, the monsters came back, and the old guild went up to the Black Dragon with crystals that did nothing.
