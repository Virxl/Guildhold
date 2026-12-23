# Station improvements

23 December 2026. How other idle games give each building character, what players say about it, and what we took. [read] means the page itself was read, [excerpt] means only the part shown by a search. Everything marked **Ours** is my own judgement.

## What works, and where

| Game | What it does | Why it works |
|---|---|---|
| AdVenture Capitalist | A business runs twice as fast at 25, 50, 100, 200, 300 and 400 units, and again when all of them get there. Guides call it climbing the ladder. [Wiki](https://adventure-capitalist.fandom.com/wiki/Businesses), [Steam thread](https://steamcommunity.com/app/346900/discussions/0/618458030681519409) [excerpt] | Plain purchases become steps towards a number you can see. We already have this: output doubles every 25 levels |
| Cookie Clicker | 15 upgrades per building, each doubling it. Synergies link two buildings: the higher one gets +5% per building of the lower kind, the lower one +0.1% back. [Wiki](https://cookieclicker.wiki.gg/wiki/Buildings) [read] | Synergies give old buildings a purpose. The doublings are never a decision: you buy all of them |
| Antimatter Dimensions | Its study tree splits into paths suited to active, passive and idle play. One path at a time, and you can take it all back at the next reset. [Steam thread](https://steamcommunity.com/app/1399720/discussions/0/3770109979122558558), [player guide](https://cal1.lr.ggtyler.dev/r/AntimatterDimensions/comments/nt0udk/common_places_players_get_stuck_and_how_to_get) [excerpt] | The options fit ways of playing, and the reset makes trying things safe |
| Idle Miner Tycoon | Shaft, lift and warehouse must keep pace with each other, and managers make upgrades cheaper or output faster. [Guide](https://www.bluestacks.com/blog/game-guides/idle-miner-tycoon/idt-beginner-guide-en.html) [excerpt] | A chain is easy to understand: this feeds that |
| the Gnorp Apologue | Builds from talents and upgrades, tested over several runs. [Review summary](https://vaporlens.app/app/1473350/the_gnorp_apologue) [read] | Trying combinations is what its fans praise most |

## What goes wrong

- **The wall of icons.** Cookie Clicker ended up adding a "Buy all" button, and players of another version ask for one too, because buying them one by one is only clicking ([wiki](https://cookieclicker.wiki.gg/wiki/Prestige), [comment](https://itch.io/post/10619643)) [excerpt]. If you will own everything in the end, there is nothing to choose.
- **Choices that ruin a run.** The Gnorp Apologue is criticised for builds that cannot be undone, options that do nothing, and rules you need a wiki for [read].
- **Options that change nothing you do.** A developer of seven idle games says a good upgrade changes how you play, and advises showing only the next two or three ([post](https://dev.to/aguier/i-built-7-idle-games-in-30-days-what-i-learned-about-incremental-design-5d3f)) [read].

## What we built (Ours)

- **One question at each of three levels.** At 25: cheaper upgrades here, or a stronger station further down the chain? At 50: more all the time, or a little more once you are away? At 100: more here, help for a later station, or better shifts? No level 200: by then a station makes under 1% of the income, so the choice would be empty.
- **You can never own both.** That is what turns an upgrade into a decision and keeps the list from growing.
- **Free.** A price would add a second kind of saving next to the levels, and a mark on Yard for something you cannot afford. You have already paid for the levels. The question should be "which", not "when".
- **It ends with the rebuild.** A pick you regret lasts a few days. Neither option ever lowers income or raises a price, whatever you pick.
- **No repeated chore.** At day 30 a rebuilt yard passes more than 30 of these levels within minutes. One link takes the same as last time, and choosing something else first is respected.
- **Chains go forward.** Early stations soon make almost nothing, so help sent backwards would be a trap. The mill helps the saw pit and the ironworks, so that it is worth taking.

## Numbers

Measured with `game/dev/pace_improve.gd`: six starts, two visits a day. Compared with a game without improvements, and depending on how you choose: no difference in the first half hour, x1.6 to x2.2 at day 7, x2.6 to x2.9 at day 30.

The same yard, that minute, makes only 1% to 14% more at day 30. The rest is an early lead that grows, because income grows about 1.7 times a day. x2.9 is about two days ahead. This is why the percentages are small: at 2.5 times the strength day 30 comes out at x9 to x25. `strength` in `game/play/improve.json` scales them all.

For clans later: a crew could see each other's yards, and members who chose differently would have something to compare. Nothing here depends on other people.
