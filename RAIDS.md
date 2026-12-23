# Version 0.3: raids first, and much simpler

The user, 23 December 2026: "don't encourage people to leave the game, and make it less overwhelming, 3 main classes each with distinct roles but not so much that your role dictates the entire gameplay. also make raids a big thing you work towards ... i want gameplay to feel rewarding even while repetitive, make things to grind towards, make the UI easier to understand, I want someone with little game knowledge to be able to pick up the game and understand the direction to take".

## The game in four lines (everything on screen should serve these)
1. Your hideout makes cash. Spend it on businesses to make more cash.
2. Spend cash on **Guns, Tools and Horses** until the next raid's three bars are full.
3. **Start the raid**: big cash, a star, and more income for good. The next target opens.
4. Go back to old targets for their second and third star. Finish goals on the way.

## What is new in the rules (already built: read `game/play/raid.gd`, `game.gd`, `play/feature.gd`)
- No weeks, no Sunday, no calendar. `game.week_n` is the next target nobody has robbed yet (0 to 11 are the twelve in `content.json`, then they come round again, harder). `raid.target()` is what you are getting ready for, `raid.aim` lets you go back for a star.
- `raid.need(n, bar)`, `have(bar)`, `met(bar)`, `ready()`, `share()` (0 to 1), `cost(bar, many)`, `buy_count(bar)`, `train(bar, many)`, `pay(n)`, `minutes(n)`, `stars_of(n)`, `star(n)`, `choose(n)`, `start()` (gives cash and star at once, returns the entry `{n, star, cash, bags, at}` that also goes into `game.road`), `grab(entry)` (one money bag during the scene, +5% cash each, ten at most).
- A strength = training you bought + the gang (each person adds 1, and 1 more per 4 levels) + 10% if it is your class. Raids never fail; you can only start when all three are full.
- Every star: +8% income for good. A raid pays 15 to 45 minutes of income.
- Three classes, `me.role`: 0 **Gunslinger** (+10% Guns, clicks earn double), 1 **Safecracker** (+10% Tools, raids pay 20% more), 2 **Rider** (+10% Horses, small jobs ready 25% sooner). `game.set_role(i)` changes it at any time, free. The gang's eleven each have one too (`members()[i].role`). `first.maker.classes[i]` has name, emblem, raid, daily.
- **Small jobs** (what used to be called raids or shifts): one every 4 minutes while you play (24 when you don't), up to six wait, each pays 3 minutes of income. `rules.charges`, `game.take_shifts()`.
- `game.click()`: a click on the strongbox earns 0.1 s of income, at least $1.
- Improvements for businesses are fitted by themselves (`improve.auto()`), and the gang choose their own work. Nothing on screen asks about either any more.
- Favors for towns, the job plan and the weekly work are gone from the screen.
- Pace (`dev/pace.gd`): first raid after about 15 minutes, the fifth after about 2 hours of play, all twelve in about 4 days with five visits a day, all three stars in about two weeks.

## Words (everybody uses exactly these)
raid, target, star, Guns, Tools, Horses, "Start the raid", small job, goal, hideout, business, gang, class, cash, income, move the hideout. Never: week, Sunday, shift, job plan, scouting, getaway, gold bar, mark, favor, effort.
- Plain and realistic. Short sentences that say what a thing does. No poetic, cute or clever lines. A button says what happens when you press it.
- **Nothing may suggest leaving, closing the game, coming back later or taking a break**, and nothing may praise what happens while you are gone. The card "While you were away" stays, because it only says what you got.
- Nobody is shot. Nobody is hurt.
- They/them for the player.

## Look
Keep the style that is there: dark wood panels, cream serif titles, one amber accent, little people with stickman faces (two dots and a line). Big enough to read at 1280x720: nothing below 14 px except hints. One main thing per panel. If something is not needed to decide what to do next, leave it out or put it in a tooltip.

## Who owns which files
| Branch | Does | Files |
|---|---|---|
| west-raidscene | The raid as a show in three parts, with money bags to click | `world/*.gd`, `ui/sound.gd`, in `main.gd` only `_show_raid`, `_scene_done`, `_caption` and clicks while `watching` |
| west-raidpanel | The Raid panel, the list of targets with stars, the result card | `play/raid.gd` from "# ---- the screen" down, `play/raid.json`, new `ui/raid_*.gd`, in `ui/panels.gd` only `_road`, `Mini`, `_lit`, `_closing`, `_page` |
| west-goals | Goals (milestones) to grind towards | new `play/goals.gd`, `play/goals.json`, `ui/goals_*.gd`, in `main.gd` only the few lines that add the button and the tracker, `game.gd` only the FEATURES line |
| west-simple | Making a character with the three classes, the main window, the hideout, gang and settings panels, the first half hour | `ui/start.gd`, `ui/card.gd`, `ui/kit.gd`, `play/crew.gd` screen part, `play/improve.gd` screen part, `play/perks.gd` screen part, the rest of `ui/panels.gd` and `main.gd` |
| west-words | Every text that is there now | values in `content.json`, `first.json`, `story.json`, `talk.json`, `play/perks.json`, `play/crew.json`, `play/events.json`, `play/improve.json`, `game/README.md` |
| western (me) | Rules, balance, tests of the rules | `rules.gd`, `game.gd`, `play/raid.gd` above the screen part, `dev/test_*.gd`, `dev/pace.gd` |

Need something in a file you don't own? Do the smallest change that works and say so in your report. New texts of your own go in your own json.
