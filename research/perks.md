# Rebuilding and the long term

What makes starting over satisfying in other idle games, and what the perks in Twelve Fires take from it. Checked on 23 December 2026. Lines marked **(own judgement)** are mine, not a source's.

## What works, and where

| What | Where | Taken over |
|---|---|---|
| **The run after is plainly faster.** Stages that took long go by quickly, and that is the reward | [Wikipedia on the genre](https://en.wikipedia.org/wiki/Incremental_game), [a developer after seven idle games](https://dev.to/aguier/i-built-7-idle-games-in-30-days-what-i-learned-about-incremental-design-5d3f) | The rebuild panel says how long catching up takes, played through with the real rules |
| **Lasting things that skip what you have already mastered.** The first four of these upgrades in Antimatter Dimensions start every reset with 1, 2, 3 and 4 boosts already done, for 20, 40, 80 and 300 points. Later milestones keep upgrades and automate steps one at a time | Game source: [upgrades](https://github.com/IvarK/AntimatterDimensionsSourceCode/blob/master/src/core/secret-formula/infinity/infinity-upgrades.js), [milestones](https://github.com/IvarK/AntimatterDimensionsSourceCode/blob/master/src/core/secret-formula/eternity/eternity-milestones.js) | Keep some levels, Leave them standing, Supplies set aside |
| **A full refund.** Trimps returns 100% of what a perk cost, once a run or at the portal | [Trimps wiki, Respec](https://trimps.fandom.com/wiki/Respec) (read through a search result, the page itself refused) | All perks back for nothing at any rebuild |
| **Kinds of player get their own set.** Clicker Heroes has idle, active and hybrid builds | [Clicker Heroes wiki, Builds](https://clickerheroes.fandom.com/wiki/Builds) (same limit) | Three groups, each saying whom it suits |
| **Permanent research that survives everything**, a little at a time | [Egg, Inc. guide](https://www.levelwinner.com/egg-inc-tips-cheats-guide-build-biggest-egg-farm/) | Two or three levels each, about eight months for all of it |
| **Resets with slow and fast parts**, not one fixed rhythm. Doubling the reward takes about 4 times the earnings in Realm Grinder, 8 in Cookie Clicker, 128 in Egg, Inc. | [The Math of Idle Games, part 3](https://gamedeveloper.com/design/the-math-of-idle-games-part-iii) | Rebuild rhythm left alone; the perks change the hours around it |

## What players complain about

- **Copying a wiki.** ["It is not a game anymore"](https://steamcommunity.com/app/610080/discussions/0/4523386962650954527) when you paste builds to progress (Realm Grinder). Revolution Idle players say much the same: the game sends them [to a wiki or Discord](https://vaporlens.app/app/2763740/revolution_idle.md).
- **Somebody else's calculator decides.** Ask on the Clicker Heroes forum which ancients to buy and [the answer is a calculator](https://steamcommunity.com/app/363970/discussions/0/152392786910057089) to paste your save into.
- **Slowness and grind.** The two largest complaints about Revolution Idle in that summary of its reviews, about a third and a fifth of the mentions. Frustration at resets is far smaller, about 6%.
- **Currency with nothing to spend it on**, so that resets turn into a loop: [itch.io comment](https://itch.io/post/2372267).

I found nothing solid on NGU Idle's or Kittens Game's perks beyond guides, so nothing here rests on them.

## What we built from it

- **Experience.** Each rebuild earns 2, always. The first rebuild pays for exactly one perk. It is worked out from the number of rebuilds and never stored, so it cannot be lost, and older saves get theirs at once.
- **13 perks in three groups.** Spending in a group opens its next perk, which is what makes focus worthwhile. Two plans at once opens after 20 rebuilds, about two months in.
- **Ten of the thirteen change when or how you play** (rebuilding, time away, shifts, first minutes back, plans). Three are plain percentages.
- **Numbers small on purpose (own judgement).** In this economy a lasting +5% income becomes about +40% supplies made after two months, because everything feeds the next rebuild. A perk that reads as modest is not.
- **No right order (measured).** `game/dev/long_perks.gd` plays five ways of spending against no perks, with the same uneven visits. Supplies made so far, as a multiple of having no perks. Days 14 and 60 are averages of five runs, day 180 is one run.

| Spends on | Two visits a day: day 14 / 60 / 180 | Five visits a day | Every other day |
|---|---|---|---|
| At the yard | 1.82 / 1.75 / 2.97 | 1.53 / 1.82 / 3.19 | 1.08 / 1.29 / 2.33 |
| Time away | 1.48 / 1.70 / 2.87 | 1.50 / 1.54 / 2.72 | 1.05 / 1.54 / 2.96 |
| Stations | 1.16 / 1.76 / 2.77 | 1.27 / 1.78 / 2.84 | 1.01 / 1.43 / 2.13 |
| Cheapest first | 1.90 / 1.87 / 3.41 | 1.53 / 1.84 / 3.10 | 1.09 / 1.74 / 2.50 |
| At random | 2.00 / 2.04 / 3.30 | 1.55 / 2.00 / 3.12 | 1.06 / 1.70 / 3.08 |

The best choice on day 60 is 20%, 30% and 35% ahead of the worst. The 35% is somebody who comes every other day and buys the perks for frequent visitors.

## Later, for clans (own judgement)

Perks change the yard only, never tower hours or marks, so a rebuild or a refund can never hurt the others. A clan could show which group each member leans towards; nobody would need to be told what to pick.
