# Twelve Riders, first playable

A western. A railroad blames your gang for a payroll robbery it staged itself. You build up a hideout, find eleven people, and rob one target a week until you can prove it. The names and terms are in `WESTERN.md` in the folder above.

Start `Twelve Riders.exe` from a release, or run this folder with Godot 4.8 (`godot --path game`). The game opens in a normal window that you can resize, maximize or make full screen (F11). Settings, "View" turns it into a slim strip along the bottom of the desktop, and back.

**Characters.** The game opens on the character screen: up to three, each with their own hideout and save file (`save.json`, `save_2.json`, `save_3.json`). Settings > Change character goes back to it. A save from before characters existed shows as Unnamed until you give it a name and look. Deleting asks first and renames the file to `.deleted`. Sound and window settings are shared. Saves from the medieval version still load. The folder they are in is still called "Twelve Fires": that is `config/name` in `project.godot`, and changing it would lose them.

**Controls:** click the strongbox, a business, a marked plot, a person, the target, or an old one on the horizon. The bar at the bottom says what to do next and shows you where. Space does the next step or upgrades the open business; T talks to whoever has something to say; E deals with whoever stopped on the road; 1, 2, 3 and 4 open the hideout, the gang, past jobs and the settings; Escape closes, and hurries a Sunday.

**To see the point of the game quickly:** Settings, then "To Sunday". The other playtest buttons skip an hour, eight hours or a day.

## In this version
All 20 businesses, moving the hideout with three plans, raids, gear, the weekly job in 12 towns with six kinds of target (train, bank, stagecoach, bridge, riverboat, mine), the heist on Sunday, past jobs with replays, saving, time away. A story: each week one of the gang asks you for a decision and later tells you how it went, the clues lead to whoever robbed the first payroll, and a second round shows what became of everybody. That is 24 weeks of writing; after that the towns go on without new pages.

The first hour teaches one thing at a time: 17 steps, and each part of the screen appears when it first means something. The eleven arrive one by one as the hideout grows. Each has something new to tell you once a day, and notices what you used to do for a living.

Sound and music are made by two scripts (`tools/make_sounds.py`, `tools/make_music.py`); nothing is downloaded.

## The six features in `play/`

Each is one file with its numbers and words in a json beside it. The first five have a note in `research/` on the games they learned from. They come one at a time.

| Feature | From about | What you decide |
|---|---|---|
| Visitors on the road (`events`) | 10 minutes | Take what comes up the road, or choose one of two offers |
| Gang work (`crew`) | 20 minutes | Who works at what: best now, or learning for later |
| The heist plan (`heist`) | 25 minutes and 3 people | One of three ways to do the week's job, and who does its three parts |
| Favors (`orders`) | 32 minutes | Cash now, or trust with that town for good |
| Improvements (`improve`) | 40 minutes, at levels 25, 50 and 100 | One of two for each business, until the next move |
| Perks (`perks`) | the first move, day 2 or 3 | Which way of playing to back: at the hideout, away, or businesses |

**The heist plan** never fails. A good plan pays about 2 to 6 hours of cash on Sunday; without one the gang picks for itself and brings in about 1 to 1.5. Over 30 days with two visits a day it is 0.4% of all cash, so nobody falls behind by leaving it alone. Whoever fills a place is a number that only `skill()` and `members()` look up, so a place can belong to another player once there are online gangs.

`dev/together.gd` plays the whole game with all of them. Measured before the heist plan was added: two visits a day, average of three runs, without them and with them:

| | Without | With |
|---|---|---|
| Things bought in the first half hour | 54 | 56 |
| Day 7: businesses / moves | 10 / 5 | 11 / 6 |
| Day 30 | 15 / 15 | 15 / 16 |
| Day 90 | 17 / 30 | 18 / 41 |
| Day 180 (one run) | 18 / 47 | 19 / 59 |

## Not in this version
Real other players (the gang is simulated), a server, Steam, an installer.

## The three plans for moving
Measured with the shipped rules (`dev/pace.gd`), over 56 days, as orders of magnitude (powers of ten) of lifetime cash ahead of having no plan. Two visits a day / five visits a day.

| Plan | Day 14 | Day 28 | Day 56 |
|---|---|---|---|
| Better small businesses: your first six make five times as much | 1.30 / 0.82 | 0.54 / 0.29 | 0.18 / 0.00 |
| Focus on your best business: it makes 25% more | 0.52 / 0.59 | 0.49 / 0.44 | 0.34 / 0.27 |
| Cheaper prices: opening and upgrading cost 20% less | 0.54 / 0.62 | 0.47 / 0.40 | 0.32 / 0.23 |

## Pace
Measured with the shipped rules: `dev/pace.gd` and `dev/long.gd`.

The first hideout has its own prices, so that the beginning is slow enough to read. Older saves keep the prices they had until they move.

| | First version | Second | Now |
|---|---|---|---|
| Things bought in the first half hour | 107 | 154 | 54 |
| Longest wait for something to buy, first half hour | 108 s | 55 s | 58 s |
| Second, third, fourth business | | | 2, 6 and 14 minutes |
| Moves by day 14 / 60 / 180, two visits a day | 25 / 56 / 81 | 9 / 21 / 45 | 8 / 19 / 44 |
| Moves by day 14 / 60 / 180, a visit every other day | 6 / 29 / 51 | 3 / 12 / 30 | 3 / 12 / 30 |
| Businesses reached by day 180, two visits a day | 18 of 20 | 18 of 20 | 18 of 20 |

## Known gaps
- Nobody has played the six features for days yet: how they feel over weeks comes from a simulation.
- The sound has been measured, not judged: nobody has listened to it for an evening yet.
- Someone who plays at random moments can still go about 11 days between new businesses, doublings or moves (Astra-1's model). The weekly job and the story pages fill that gap; an automatic upgrade was tried on paper and left out.
- In the strip view, clicks on the visible strip go to the game, not to whatever is behind it. Folding the scene away leaves only the slim bar.
- Putting the PC clock back and forward again pays that time twice. The online version's server will own the clock.

## Checks
From this folder, with the Godot console program:
- `--headless --path . --script res://dev/test_rules.gd` and `res://dev/test_game.gd`: rules, time, weeks, saves
- `--headless --path . --script res://dev/pace.gd`: how fast it plays, and the plans for moving
- the same with `res://dev/long.gd`: half a year at three ways of playing
- `--path . res://dev/winhands.tscn -- --offscreen --save=user://winhands.json`: plays the window with a real mouse and keyboard, at eight window shapes
- `--path . res://dev/hands.tscn -- --offscreen --strip --save=user://hands.json`: the same for the strip
- `oldsave` with a COPY of a save: what somebody with an older save sees
- `dev/test_together.gd`: the features in one game; `dev/test_<feature>.gd`: each by itself; `hand_events`: the visitors with a real mouse; `whole`: pictures of everything on a COPY of a save
- `castclick`: makes, switches and deletes characters with a real mouse; `cast`: pictures of the character screen
- `winsizes`: the full window at eight sizes
- `firsthour`: pictures of the title, the maker, the opening and the first steps
- `winshoot`, `story`, `view` (window) and `shoot`, `sizes` (with `--strip`): pictures of every screen, in `shots/`
- `west` (`--only=<week>` or `--only=job`): the land and every target; `shot_heist`: the plan
- `cost`: where the drawing time goes

## Wording

Say it plainly. The gang talk like working people: what happened, what they need, what they think. No riddles, no decorated descriptions, no hints that need decoding. Goals and help say what to click and what it does.
