# Baseline v1: a crew-first idle game for Steam

> The rules below still hold. Their words are from the older setting; [WESTERN.md](WESTERN.md) has the table of what each thing is called now, and adds the heist plan.

22 December 2026. Worked out by Claude, Astra-1 and Astra-2. Both Astras signed off as "agree with changes". Their changes are in, except one on merging that the simulation contradicts.
**Decided by you:** Steam release, free to play, a relatively serious medieval fantasy. The engine is Godot, tested on your PC. Single player for now, with the simulated company, and no servers bought until the game has proved itself (decided 23 December 2026). **Still yours to decide:** the name. The theme we recommend is in [THEME.md](THEME.md). Words like "station" and "marks" are placeholders.

Labels: **[sim]** the simulation measured it. **[rule]** we chose it, and the simulation includes it. **[judgment]** our opinion, not tested.

## The game in three sentences

You run a small workshop that keeps producing whether the game is open or not. Eleven other seats around you hold your crew, and every hour anyone's workshop runs also builds one shared project that is finished every week. Your crewmates' characters work along the bottom of your screen, and the first thing you see when you come back is what they did for you.

## The loop

| When | What you do | Why it should feel good |
|---|---|---|
| Each visit, 5-10 minutes | Collect, spend, send your rallies, point your workshop at one part of the project | Progress is waiting, and people helped you |
| Every few days | **Renew**: restart the workshop with a permanent boost, and pick 1 of 3 plans for the next run (now tested: see [game/README.md](game/README.md)) | You are usually ahead of your old self by your next visit or two **[sim]** |
| Every week | The project is finished and pays out | A visible thing you made together, that changes next week |
| Over months | 20 stations, permanent tools, a hall of finished projects | You can point at it |

One visit a day keeps nearly all your time counting. Visiting more often still helps: you spend and renew sooner, and waiting rallies don't hit their cap.

## First session

*Changed on 23 December after the first playtest: "it shouldn't just throw you in", "very rushed", "more intuitive". Times are measured in the game itself.*

| Time | What happens |
|---|---|
| Before | A title, then you make yourself: name, look, old trade, flame, and a name for your company. Five short lines say why you came |
| First minute | One thing on screen: a pale stone to break. Ten blows, then the first upgrade |
| 2 minutes | The first staked plot. You build a handcart by clicking the ground it stands on |
| 2 and a half minutes | Anwen, the mason, walks up the road. The others follow one by one, two or three minutes apart, and all eleven are there after 25 minutes |
| 6 minutes | Third station |
| 14 minutes | Fourth station |
| 30 minutes | Fifth station, and 54 purchases made, where the first test build had 154 |

The longest wait for something to buy in the first half hour is 58 seconds.

## Your workshop

- **Stations [rule].** Station *k* (0 to 19) starts at `10 × 16^k × 1.25^(k(k-1)/2)`, and each level costs 13% more than the last. One level makes `0.5 × 9^k` a second. Every 25 levels doubles that station. One button buys up to the next doubling. A click makes 1 good; the simulation assumes two a second for the first two minutes only.
- **Suggested buy [rule].** The game marks the purchase that pays back soonest, so nobody needs a guide. It matters: someone who always buys the cheapest thing instead ends up about 26 days behind by day 98 **[sim]**.
- **Renewal [rule].** Your total Insight is `(lifetime goods ÷ 30,000,000)^0.45`, rounded down. It is a running total, never added twice, and each point is +5% output. The first renewal needs 10 Insight (about 5 billion goods), so it is worth at least +50%. Later ones need new Insight. Every renewal hands you 2 hours of your old output to start with, which does not count towards Insight. First renewal: about day 1 for a regular, day 3 for a casual **[sim]**. In the game, later renewals wait until total Insight has roughly tripled (until it passes 10 billion, then a quarter more). That halves how often you rebuild over six months and reaches the same stations.
- **Away time [rule].** Full speed for 24 hours, then quarter speed up to 7 days. The same with the game open or closed. Never sold.
- **Tools [rule].** Bought with marks from the weekly project. Each is a permanent +12%, multiplying. The first costs 6 marks and each later one costs 2 more. Every fifth tool should be a choice between two that change how the workshop plays **[judgment]**.

## The crew: three features, no more

**1. Rally (daily) [rule].** You gain one every 4 hours and hold up to 6. Each gives you 30 minutes of production and a crewmate 30 minutes of *theirs*. One click sends them all. They spread evenly and cannot be aimed, and at most 3 hours of help can be waiting for anyone. In crews with fewer than five active people, helpers send some at half strength.

**2. The project (weekly).**
- Every hour your workshop runs is 1 effort, up to 24 between visits. **Effort counts time, never power**, so an hour from a beginner is worth the same as an hour from a veteran. **[rule]**
- **The helper rule:** each of the 12 seats counts as whichever is higher, 40 or the effort put in from it this week. If someone is replaced mid-week, both people's effort counts. **[rule]**
- **Every project gets finished.** Effort decides how grand it is: 10 stages, one per 180 effort. **[rule]**
- Each project has three parts. You choose which part your effort goes to, and the part that gets the most gives everyone's workshop a twist next week. So the choice each visit is a real one, and "auto" costs you nothing. The three twists are close to even: always picking the same one is worth 2 to 3 days by day 98 **[sim]**. The other results here were measured without any twist.

What it pays, in marks **[rule]**:

| Part | Amount |
|---|---|
| Your own work | 1 per 8 effort, up to 18 |
| Shared, by stage 1 to 10 | 2, 4, 6, 8, 9, 10, 11, 12, 13, 14 in total. Paid in full from 96 effort (four full days) and in proportion below that, rounded |

*Example:* a regular with 150 effort in a stage 7 crew gets 18 + 11 = 29. Alone, at stage 3, 18 + 6 = 24.

**3. The hall (forever) [judgment].** Every finished project stays on display with the names of its builders. It gives no power, so an old crew is prouder, not stronger.

## How it treats people

| Who | What happens |
|---|---|
| **Solo player** | Same screens, with 11 helpers. A solo regular gets stage 3 and 24 marks a week against 29, and is 10 days behind a crewed regular after 98 days, 51 after a year. A solo casual is 5 days behind after 98 **[sim]** |
| **3 friends** | Stage 4, 26 marks, 4 days behind at day 98 **[sim]** |
| **Crew three-quarters gone** | With nine members gone for good: stage 3-4, 25 marks, 6 days behind **[sim]** |
| **Late joiner** in a 60-day-old crew | Six weeks after joining, level with someone who started in a brand-new crew. Earns 27 marks a week against a veteran's 29 **[sim]** |
| **A week's holiday** | Costs about 5 days of progress **[sim]**. The seat is covered by its helper |
| **Away 14 days** | The seat can be refilled. Coming back, you are a guest until one frees up, which could take a while. Guests are paid and rallied as normal, but only the best 12 count, so a crew gains nothing by collecting guests **[judgment]** |
| **Freeloader**, one visit a week | 6 marks against 31. They use a seat but lower nobody's pay **[sim]** |
| **Leaving, or being kicked** | You keep all marks and tools. Effort already given stays with that crew's project and you are still paid for it, so kicking someone before payday gains nothing. No waiting period **[judgment]** |
| **Crew-hopping** | Your own marks are paid once, on your week's total. Shared marks come from one crew only, whichever pays you most, based on effort given there. Last-day hopping earns little. Four full days in a stronger crew does earn its full share, and we allow that: you did the work, and it costs that crew nothing **[judgment]** |
| **Absent leader** | After 14 days an active member stands in. The founder gets the role back on return, but cannot dissolve or merge the crew alone. Nobody is ever removed automatically **[judgment]** |
| **Shrinking crew** | Under half full, it is offered a merge that keeps both halls. This is the rule that keeps crews alive **[sim, if half of offers are accepted each week and our guessed quit rates hold]** |
| **Someone with 9 extra accounts** | Earns 30 marks a week, against 24 alone and 32 in a full crew of regulars. So it does pay, but joining real people pays as well for less work **[sim]** |
| **Someone who edits their save** | Gets a silly workshop and nothing else. The server owns project time, membership and marks; there is nothing to trade and no ranking to top **[judgment]** |

Filling an empty seat can never lower a crew's result. That follows from the helper rule. (Swapping a busy member for an idle one still can.)

**Why 12 seats.** We simulated a launch rush that dries up, using guessed quit rates, and counted settled players left with under four active crewmates: 37% at 6 seats, 28% at 8, 4% at 9 and 2% at 12. So anything from 9 up survives, and 12 is our choice for headroom. Without merging, even 12 fails (60%). Free players may quit faster, so we also ran 25% faster quitting: 5% at 12 seats, 9% at 9. So 12 stays.

## What the simulation says overall

- **Pace.** The longest quiet stretch between personal milestones averages 5-7 days over the first 90. **One target is missed:** we wanted casuals never above 8 days, and the worst runs reach 9 to 11. The weekly project payout falls inside those gaps.
- **Casual against keen.** In the same crew, a casual reaches a regular's day-30 point around day 52.
- **Rallies matter.** Without them a crew member ends up about 10 days behind by day 98, and a solo player 8. If players find them a chore, cut them and speed up the workshop to match.
- **Two engines agree.** Astra-1 built a second simulation from the written rules alone; Claude then updated its rules to this version. Effort, stages and marks match within about 6%, and both put the solo gap at 10 days. That comparison and a separate code review found several bugs in Claude's version, all now fixed.

Full tables: [sim/results.md](sim/results.md). To rerun: `python run.py` inside `sim`, about a minute. Add numbers (`python run.py 10 11 12`) to try different luck. The second engine is `python check_engine.py`, and `python twists.py` tests the weekly bonuses.

## Where we disagreed

| Question | Positions | Settled by |
|---|---|---|
| Crew size | Claude 20, both Astras 6 | The survival simulation: 6 and 8 fail, 9 and up hold. We took 12 |
| Reward split | Claude mostly shared, Astra-1 80% personal, Astra-2 60% | Personal work is 56% of the largest possible payout, 62% of a typical regular's. Some Egg, Inc. and Idle Champions players resent equal pay for unequal work, and it halves the solo gap |
| Should crews give power? | Astra-1 cosmetics only, the others some | A little, as long as solo stays close |
| Trade bonus for matching work | Claude wanted +25% | Cut. Astra-2 showed it broke "time, never power" and wasn't a real choice |
| Catch-up boost for late joiners | Claude wanted one | Cut. Late joiners are already level without it |
| Lock crews for the whole week | Astra-2 wanted it, to stop hopping | Not adopted, because it shuts out newcomers. Some mid-week hopping remains, and we accept it |

## Answers to real player complaints

We sampled 644 negative Steam reviews across 25 idle games and kept the specific, repeated, fixable ones. All 20 are in [research/4-player-complaints.md](research/4-player-complaints.md). The ones that shaped this most:

- **Selling offline time** (Scapewatch's top negative reviews): 24 hours for everyone, never sold.
- **Losing your guild for being away** (Firestone, Milky Way Idle): leadership is lent, never taken.
- **Long dead stretches** (most games in the sample): a measured target, and the one we still miss for casuals.
- **False bans, bots and item markets** (TBH: Task Bar Hero): no trading, no rankings, no scanning the player's PC.
- **Server down, game unplayable** (Melvor Idle): the workshop runs and saves on your PC. Only crew features need the server.
- **Background games that hog the PC or get in the way**: a fixed CPU and memory budget, click-through, resize, hide, a frame-rate cap, reduced motion and no strobing, all from day one. Data collection is opt-in.

## Honest doubts

1. **Clans may not matter much.** One large study of a mobile team game linked clan membership to about 4% more play time. The workshop has to be fun on its own.
2. **Some desktop-idle players don't want guilds**, and say so in reviews. That is why solo is a full way to play.
3. **You would not be first.** TBH: Task Bar Hero added 40-player guilds on 17 December 2026. Our edge would be a game built around the crew from the start.
4. **Crewmates could feel like timers.** Both Astras named this as the main danger. The weekly twist, the rally report and the shared strip are our answer, and no simulation can test them.
5. **Month three is thin.** After day 90, new stations are rare and most tools are the same +12%.

**Only real players can tell us:** whether "Mara ran your workshop for 2 hours" feels good; whether people choose a project part or leave it on auto; whether strangers form crews that last and accept merges; the true quit rates; and whether the strip is charming or in the way after a week.

## Still open, with our recommendation

| Decision | Recommendation | Why, and the catch |
|---|---|---|
| Engine | Godot 4.8, plus a small server for crews | Tested on your PC: the see-through strip works and clicks above it reach other programs. The first playable uses 8-15% of one CPU core (4% with the scene folded away) and about 220 MB. Unity was ruled out on fit and disk space, not by a side-by-side test |
| Theme | Twelve Fires: a company rebuilds a dark road one tower a week, and each member carries a flame to light it. See [THEME.md](THEME.md) | Medieval fantasy is your decision; this version of it is our recommendation. The catch: it is Steam's most crowded setting. Turned down along the way: a sleeping giant, mice in a costume |
| Name | Twelve Fires, as a working title | No Steam game of that name in a quick search. It still needs a trademark check |

## Free to play: how it earns without annoying people

Decided: the game is free. The rest here is our recommendation **[judgment]**.

- **Sell looks only:** clothes, tools, workshop styles, nameplates, and one permanent supporter pack. Real prices, shown up front.
- **Never sell** time, speed, marks, tools, seats or project results. No premium currency, random boxes, countdowns or reminders to buy.
- **Plenty to earn free,** so a free player never looks like a second-class one.
- **Free accounts are easier to abuse.** Nine extra accounts already pay a little (30 marks a week against 24 alone). The server caps effort by the clock and nothing can be traded or sold, so a bot farm has nothing to cash in.

**The main risk is income, not fairness.** Bongo Cat, a free desktop game with paid cosmetics, peaked around 170,000 players a day in 2025, and its developer still reported only about $3,000 a month profit ([Automaton, June 2025](https://automaton-media.com/articles/newsjp/bongo-cat-20250627-346431/)). So keep the server cheap and test early whether people want to buy anything.

## Left out on purpose

Clan wars, rankings, trading, global chat, streaks, daily quests, seasons, gacha and a clan bank. Each is in the complaints, or adds work before the core is proven.

## Next step

**Now:** make the single-player game good, from your own testing. The test below, with real crews, waits until you decide to go online.

Build a rough playable slice: five stations, renewal with its three plans, the desktop strip, and a crew of 12 with rallies and one three-part project. Run it for two weeks with 60 or so people, half in real crews and half with helpers only.

That is too few people to prove anything about retention. It is enough to learn whether anyone remembers a crewmate's name, makes a choice because of the crew, or misses it when it's gone. If nobody does, change the idea before building the rest.
