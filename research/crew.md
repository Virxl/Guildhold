# The crew as people you manage: what other games teach

Looked up 2026-12-23. "Read" means I opened the page. "Excerpt" means I only saw what a search returned, because the page refused me or was down. Everything marked **[judgment]** is my own.

## What works

| Lesson | Where it comes from |
|---|---|
| **Placing people should mostly look after itself.** In Melvor Idle's Township, workers take a job when they join and only move when that job disappears; one player says this is why they "haven't really had to worry about them". | [Melvor Idle, Steam thread](https://steamcommunity.com/app/1267910/discussions/0/6006138415314418644) (read) |
| **But say so on screen.** In the same thread the first poster cannot find how to assign anybody, and others feel the automation takes the decision away from them. | same (read) |
| **Automatic placing is noticed and wanted.** It is one of the features reviewers of Factory Town Idle bring up most (31 mentions). About 40 call the game not truly idle because it needs constant attention. One long negative review says its automatic placing gets worse as the town grows, too late to undo. | [Review summary](https://vaporlens.app/app/2207490/factory_town_idle) (read), [the negative review](https://rawg.io/reviews/1912858) (excerpt) |
| **Never take skill away.** Kittens Game lets unused skills rust. Players ask how to stop it, and a late upgrade removes it. | [Reddit thread](https://reddit.sudovanilla.org/r/kittensgame/comments/13up765/skill_rust) (excerpt) |
| **Do not let everybody end up good at everything.** In Kittens Game the skill bonus is small early and later "all your kittens are good at every job", so who does what stops mattering. | [Reddit thread](https://cal1.lr.ggtyler.dev/r/kittensgame/comments/12eo48i/does_manage_jobs_really_do_anything) (excerpt) |
| **Managers from a draw lock people out.** Before 2022 it was random which manager you got in Idle Miner Tycoon, few Super Managers were free, and only one daily player in ten owned more than one. The developer rebuilt it so that all can be earned. | [Developer's post](https://kolibrigames.com/blog/introducing-super-manager-2-0/) (read) |
| **Swapping for a gain every few hours is a chore.** Warzone Idle players call it tedious and ask for a limit on it. | [Forum thread](https://www.warzone.com/Forum/528049?Offset=50) (excerpt) |
| **Skill from use gives idle time a purpose.** Melvor gives every item its own mastery level, and rebuilt the system in 2020 because its sense of progress was "sub-par at best". | [Patch notes](https://wiki.melvoridle.com/w/V0.17), [Mastery](https://wiki.melvoridle.com/w/Mastery) (excerpts) |
| **People care about persons, not slots.** The connection to your colonists was "the goal of the design from the beginning" in RimWorld. PC Gamer's review disagreed and called them worker drones. | [Developer's reply](https://devtrackers.gg/rimworld/p/cf58c1e8-what-makes-rimworld-addicting) (read), [review](https://www.pcgamer.com/uk/rimworld-review/) (excerpt) |

I found nothing reliable about Egg, Inc. or Idle Slayer on this subject, so nothing here rests on them.

## What we did with it

- **You choose the kind of work, the person finds the station.** Five kinds instead of twenty stations. A choice survives new stations and rebuilds, so it is made once. **[judgment]**
- **One button, and it keeps working.** Whoever you have not chosen for goes where they help most, and moves when the yard changes. It never makes the yard poorer.
- **The price is shown before you click:** "+2.9% supplies" or "−20% supplies", worked out for the whole yard.
- **Trades stay different.** Their own trade is learned at full speed, a second at 70%, the rest at 45%. There is one mason and there are six stations of stonework, so somebody else has to learn it.
- **Skill never goes down**, grows at full speed while away, and half speed without a station. Level = 1 + 1.2 × √hours, and each level adds 2%. (It was 2 × √hours when the table below was measured; slowed when the five features were put together.)
- **Nothing is drawn, bought or lost.** The same eleven, whom you already know from their stories, and a line from each about the work they are doing.

## What it is worth (`dev/pace_crew.gd`)

Two visits a day, against a yard where nobody is put to work:

| | Day 1 | Day 7 | Day 30 | Day 90 |
|---|---|---|---|---|
| Supplies a second, the button | ×1.20 | ×1.50 | ×1.90 | ×2.81 |
| Supplies a second, three people learning stonework early | ×1.20 | ×1.50 | ×1.96 | ×2.83 |
| Lifetime supplies, the button | ×1.1 | ×14 | ×93 | ×200 |

First half hour: 4.8% more supplies, 55 things bought instead of 54. Choosing by hand wins 2 to 4% at its best. Changing everybody's work every day loses about as much. Lifetime grows much more than the bonus because every rebuild multiplies it again; that is true of any bonus in this game.

## Later, for clans

Lending a skilled person to a friend's yard for a week would suit this well: it costs the lender little, since skill comes back with them. It should pay in learning, not in supplies, so that nobody feels they have to. **[judgment]**
