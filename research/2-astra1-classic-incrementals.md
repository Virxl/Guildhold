# Clan-first idle game research

**22 December 2026 · 14 games · Mechanics and economy design**

The strongest opportunity is a game where **personal progression makes you more useful to other people, and collective achievement changes what you can do next**. Several existing games demonstrate parts of that relationship. Few make it the foundation of their entire economy.

**Evidence key:** [[sourced]](https://www.kongregate.com/en/pages/the-math-of-idle-games-part-i) indicates linked evidence. Player-reported timings are illustrative, not population averages. [from memory] indicates unconfirmed mechanics. “Not found” means insufficient evidence. Recommendations are my design judgments.

## Game-by-game research

### 1. Cookie Clicker

- **Hook and progress.** Clicking becomes automated production, then optimisation of temporary bonuses. Buildings cost `base × 1.15ⁿ`. Prestige levels equal `floor((lifetime cookies / 10¹²)⅓)`. The community recommends first ascending at 365 levels. One player reports five days. [[sourced]](https://cookieclicker.wiki.gg/wiki/Buildings) [[sourced]](https://cookieclicker.wiki.gg/wiki/Ascension) [[sourced]](https://www.reddit.com/r/CookieClicker/comments/1uyfrcw/)
- **Offline.** Initially zero. Heavenly upgrades unlock 5% production for one hour, then 0.5%. Maximum is 91% for 176 hours, then 9.1%. [[sourced]](https://cookieclicker.wiki.gg/wiki/Offline_Cookie_Production)
- **Stale and social.** Late building targets become painfully slow, encouraging elaborate bonus combinations. Single-player. [[sourced]](https://www.reddit.com/r/CookieClicker/comments/1o7x48u/) [[sourced]](https://cookieclicker.wiki.gg/wiki/General_Combo_Guide) [[sourced]](https://store.steampowered.com/app/1454400/Cookie_Clicker/)
- **Take:** Unlock increasingly generous offline progression. **Avoid:** Making rare bonus combinations the only practical advancement route.

### 2. AdVenture Capitalist

- **Hook and progress.** Buying businesses, automating them through managers and reaching ownership milestones creates frequent early breakthroughs. Lemonade stands cost ×1.07 per purchase. Earth’s cumulative angel entitlement is `150√(lifetime earnings / 10¹⁵)`. Each unspent angel initially adds 2% profit. A player estimate puts 100 angels at one or two days. [[sourced]](https://www.kongregate.com/en/pages/the-math-of-idle-games-part-i) [[sourced]](https://teemo.dev/game-design/adventure-capitalist/wiki/currencies/angel-investors/) [[sourced]](https://www.reddit.com/r/AdventureCapitalist/comments/kgrtii/)
- **Offline.** Uncapped. Managed businesses pay completed cycles at 100%. Temporary boosts count for their remaining duration. [[sourced]](https://teemo.dev/game-design/adventure-capitalist/wiki/features/offline-earnings/)
- **Stale and social.** Players describe severe progression stalls on the Moon. No persistent cooperative economy found. [[sourced]](https://www.reddit.com/r/AdventureCapitalist/comments/1da79pc)
- **Take:** Make automation an exciting permanent capability. **Avoid:** Long stretches without meaningful purchasing decisions.

### 3. Clicker Heroes

- **Hook and progress.** Recruit heroes, overcome bosses and ascend for permanent power. Hero prices grow ×1.07. Every 2,000 combined hero levels grants one Hero Soul, initially worth +10% DPS. First ascension around zone 130, reportedly within a couple of days. [[sourced]](https://teemo.dev/game-design/clicker-heroes/systems/heroes-and-upgrades/) [[sourced]](https://blog.clickerheroes.com/how-to-progress-through-clicker-heroes-zones/) [[sourced]](https://www.reddit.com/r/ClickerHeroes/comments/18tvueu)
- **Offline.** Uncapped zone simulation using idle DPS and Ancient bonuses. Failed bosses halt advancement while farming continues. [[sourced]](https://teemo.dev/game-design/clicker-heroes/wiki/mechanics/offline-progress/)
- **Social.** Clans unlock at zone 50, maximum ten. Daily Immortals use separate classes whose damage triples each level. Best individual attempts combine. Members can check in after victory for rewards. Leaving preserves class level but loses unspent Immortal Souls. Join cooldown not found. [[sourced]](https://steamdb.info/patchnotes/5057196/) [[sourced]](https://teemo.dev/game-design/clicker-heroes/systems/clan-raids-and-immortals/) [[sourced]](https://www.reddit.com/r/ClickerHeroes/comments/gzz87z)
- **Stale.** Inactive rosters and dependence on powerful members. [[sourced]](https://www.reddit.com/r/ClickerHeroes/comments/1ctsqrr)
- **Take:** Separate cooperative progression. **Avoid:** Exponential differences between teammates.

### 4. Realm Grinder

- **Hook and progress.** Factions change the value of buildings, spells and play styles. Buildings normally cost ×1.15. Early gem requirements follow `coins = 5×10¹¹ × gems × (gems+1)`. Abdication activates earned gems. One player reached their first abdication within three hours. [[sourced]](https://store.steampowered.com/app/610080/Realm_Grinder/) [[sourced]](https://musicfamily.org/realm/BuildingAlignments/) [[sourced]](https://musicfamily.org/realm/Reset/) [[sourced]](https://www.reddit.com/r/realmgrinder/comments/17wxoxw)
- **Offline.** Eligible production without active spells is multiplied by the offline-production statistic. Faction upgrades alter it. Basic autocasting generates 10% of online mana regeneration offline. Hard cap not found. [[sourced]](https://www.reddit.com/r/realmgrinder/comments/gl068d)
- **Stale and social.** Players encounter opaque progression walls around reincarnation 20 when research becomes important. Single-player. [[sourced]](https://www.reddit.com/r/realmgrinder/comments/hm0c7s)
- **Take:** Give players genuinely different economic specialisations. **Avoid:** Progression requiring external build guides.

### 5. Antimatter Dimensions

- **Hook and progress.** Higher dimensions manufacture lower dimensions, creating accelerating production. Purchases in groups of ten increase multipliers and prices. First-dimension prices initially increase ×1,000 per ten purchases. Infinity occurs around `1.8×10³⁰⁸`. Players report roughly 7.5 hours optimised or two days casually. [[sourced]](https://antimatterdimensions.wiki.gg/wiki/Antimatter_Dimension) [[sourced]](https://antimatterdimensions.wiki.gg/wiki/Infinity) [[sourced]](https://www.reddit.com/r/AntimatterDimensions/comments/1bez49w/)
- **Offline.** Elapsed time is divided into simulation ticks. Increasing the tick budget improves autobuyer accuracy, at the expense of loading time. No simple percentage or fixed elapsed-time cap. [[sourced]](https://www.reddit.com/r/AntimatterDimensions/comments/e8hfvk)
- **Stale and social.** Eternity challenges can leave players stuck for months. No cooperative system found. [[sourced]](https://www.reddit.com/r/AntimatterDimensions/comments/1x4s274/)
- **Take:** Let production systems manufacture other productive capacity. **Avoid:** Automation settings that quietly determine progression efficiency.

### 6. Kittens Game

- **Hook and progress.** Survive food shortages, grow a settlement and assign specialised workers. Catnip fields cost ×1.12 and huts initially ×2.5. Resetting awards one Paragon per kitten above 70. Community guidance suggests 130 kittens after roughly one to three weeks. [[sourced]](https://wiki.kittensgame.com/en/game-tabs/bonfire) [[sourced]](https://wiki.kittensgame.com/en/general-information/game-mechanics) [[sourced]](https://www.reddit.com/r/kittensgame/comments/dnqwnt)
- **Offline.** Browser Redshift credits one game day per two real seconds. Initially capped at ten game years, approximately 2.22 hours. Reaching calendar year 1,000 or earning Paragon increases this to 40 years, approximately 8.89 hours. [[sourced]](https://wiki.kittensgame.com/en/game-tabs/time)
- **Stale and social.** Titanium trading and intermediate resource bottlenecks feel grindy. No clan system found. [[sourced]](https://www.reddit.com/r/kittensgame/comments/bxvfo2)
- **Take:** Create valuable economic specialisations. **Avoid:** Mandatory resources monopolised by one activity.

### 7. Universal Paperclips

- **Hook and progress.** A simple price-and-production problem expands into automation, research and autonomous exploration. The first AutoClipper costs $5, subsequent prices follow `1.1ⁿ + 5`. Optional endgame restarts add 10% demand or creativity speed. One player reported a 30-hour first completion. [[sourced]](https://frameadvance.net/sources/universal-paperclips-main-js/) [[sourced]](https://frameadvance.net/mechanics/prestige/) [[sourced]](https://www.reddit.com/r/pAIperclip/comments/7gh0ss/)
- **Offline.** Original browser version earns nothing while closed. No offline upgrade found. [[sourced]](https://driveyourway.org/blog/management-games-that-keep-running)
- **Stale and social.** Misallocated exploration resources can collapse probe populations and force tedious recovery. Single-player. [[sourced]](https://www.reddit.com/r/universalpaperclips/comments/1yinfgh/) [[sourced]](https://en.wikipedia.org/wiki/Universal_Paperclips)
- **Take:** Introduce new kinds of decisions as scale increases. **Avoid:** Resource configurations that can destroy hours of progress without warning.

### 8. A Dark Room

- **Hook and progress.** One fire-lighting action gradually reveals settlement management, exploration and survival. Huts cost `100 + 50n` wood. Completing the game saves fractions of selected supplies in a discoverable cache for the next playthrough. First completion timing not found. [[sourced]](https://press.doublespeakgames.com/adr/index.html) [[sourced]](https://raw.githubusercontent.com/doublespeakgames/adarkroom/master/script/room.js) [[sourced]](https://frameadvance.net/sources/adarkroom-source/)
- **Offline.** Original browser code restores saved state without an elapsed-time production calculation. Effectively zero closed-game income. [[sourced]](https://raw.githubusercontent.com/doublespeakgames/adarkroom/master/script/engine.js)
- **Stale and social.** Players describe the opening as boring before exploration begins. The cited complaint concerns the mobile edition. No multiplayer found. [[sourced]](https://apps.apple.com/us/app/a-dark-room/id736683061?see-all=reviews)
- **Take:** Reveal capabilities through discovery. **Avoid:** Delaying the interesting decisions until after a repetitive opening.

### 9. NGU Idle

- **Hook and progress.** Allocate energy to training, defeat bosses and rebirth for stronger attack and defence. Rebirth strength incorporates boss records, elapsed time and Blood Magic. Training adds one factor per 10,000 attack-training levels. Early 30-minute rebirth cycles are recommended. Training caps can fall 10% per rebirth. [[sourced]](https://sayolove.github.io/ngu-guide/en/chapters/chapter-1/)
- **Offline.** Training, allocated systems, eligible Titan kills and tower rewards advance. Ordinary equipment drops and boss pushing do not. Tower and automatic-kill unlocks expand offline utility. Overall cap and equivalent percentage not found. [[sourced]](https://steamcommunity.com/app/1147690/discussions/0/2278205083638630650/)
- **Stale and social.** Players identify walls around Meta Lands and tedious recurring maintenance. Single-player. [[sourced]](https://www.reddit.com/r/nguidle/comments/hpp1xz) [[sourced]](https://store.steampowered.com/app/1147690)
- **Take:** Prestige should permanently reduce management overhead. **Avoid:** Accumulating mandatory daily chores.

### 10. Trimps

- **Hook and progress.** Balance population between labour, reproduction and fighting. Complete the special map at zone 20 to unlock the Portal and spend Helium on permanent perks. Standard exponential perks cost `ceil(n/2 + base × 1.3ⁿ)`. An experienced recorded first Portal took approximately ten gameplay hours. [[sourced]](https://store.steampowered.com/app/1877960/Trimps/) [[sourced]](https://www.reddit.com/r/Trimps/comments/13nrc7p) [[sourced]](https://raw.githubusercontent.com/Grimy/Grimy.github.io/master/src/perks.ts) [[sourced]](https://www.youtube.com/watch?v=guVRgMtvP4Y)
- **Offline.** Time Warp simulates 24 hours tick-for-tick and permits one manual map per eight hours. Hybrid mode awards resource production for additional absence. Excess-time efficiency not found. [[sourced]](https://trimps.github.io/updates.html)
- **Stale and social.** Players report repetitive Helium farming around zone 220. Single-player. [[sourced]](https://www.reddit.com/r/Trimps/comments/1v0ev9y)
- **Take:** Preserve strategic choices during offline settlement. **Avoid:** Making repetitive resets the dominant strategy indefinitely.

### 11. Egg, Inc.

- **Hook and progress.** Expand population, transport capacity and research, graduate to more valuable production and prestige for Soul Eggs. Contemporary players report Soul Egg gains proportional to `run earnings^0.21`. First prestige around the Rocket Fuel stage is documented anecdotally. [[sourced]](https://www.reddit.com/r/EggsInc/comments/1p409br/) [[sourced]](https://www.reddit.com/r/EggsInc/comments/1cv0u1m)
- **Offline.** Silos initially hold one hour each. Research adds six minutes per level, reaching three hours each. Standard capacity is two silos, upgraded capacity ten, producing maximum windows of six and 30 hours. Players report base away earnings of 50% and 100% respectively, before other modifiers. [[sourced]](https://incrementalgames.org/guides/how-to-implement-offline-progress) [[sourced]](https://www.reddit.com/r/EggInc/comments/hz1tv7) [[sourced]](https://www.reddit.com/r/EggsInc/comments/1bxbbjm)
- **Stale.** Contributors complain that freeloaders receive almost identical rewards and scores. [[sourced]](https://www.reddit.com/r/EggsInc/comments/1xmlued/)
- **Take:** Shared production deadlines. **Avoid:** Making individual effort difficult to distinguish.

#### Contract co-op deep dive

This is the most directly relevant reference.

| Mechanic | Documented behaviour |
|---|---|
| **Group size** | Contract-specific limits. Examples include four-player, 20-player and 50-player contracts. These are temporary groups. [[sourced]](https://www.youtube.com/watch?v=bX7yzADWuR0) [[sourced]](https://www.reddit.com/r/EggsInc/comments/1xmlued/) [[sourced]](https://www.reddit.com/r/EggsInc/comments/1vas72q/) |
| **Contribution** | Players operate separate farms. Delivered eggs accumulate towards collective thresholds. Everyone eligible receives each milestone reward when reached. [[sourced]](https://www.reddit.com/r/EggsInc/comments/u1j4cl) |
| **Tokens** | Contract-specific timers generate boost tokens. Players can gift them, obtain extras from deliveries and spend them for production acceleration. One documented contract granted a token every 20 minutes over nine days. [[sourced]](https://www.youtube.com/watch?v=bX7yzADWuR0) [[sourced]](https://www.reddit.com/r/EggsInc/comments/1vmzfbu/) |
| **Deadlines** | The group must meet delivery targets within the contract duration. A 12-hour final reporting window accommodates unreported offline production and evaluation. [[sourced]](https://medium.com/@kevin_67107/whats-with-the-yellow-scroll-6ebfe07347bc) |
| **Contract score** | Base points depend on duration and grade, then completion, contribution, completion speed and teamwork modify the result. The developer identifies completion speed as particularly important. [[sourced]](https://medium.com/@kevin_67107/how-contract-points-cs-are-calculated-20ccadf1635e) |
| **Fair share** | Individual delivery is compared with total credited deliveries, constrained by grade goals, divided by **maximum group capacity**. The published contribution modifiers largely span 50–120%. [[sourced]](https://medium.com/@kevin_67107/how-contract-points-cs-are-calculated-20ccadf1635e) |
| **Scoring changes** | Fall 2025 removed direct token-scoring benefits for AA/AAA contracts. Chicken-run credit was capped at `min(group size − 1, 20)`. Artifact scoring was also capped. The developer explicitly identified undesirable incentives. [[sourced]](https://medium.com/@kevin_67107/changes-to-cs-4ff41a7ed1e4) |
| **Freeloading** | Low contribution, poor teamwork and desertion affect grade progression. Players can remove sufficiently inactive or underperforming participants. Exact current kick thresholds are uncertain. [[sourced]](https://medium.com/@kevin_67107/how-contract-points-cs-are-calculated-20ccadf1635e) [[sourced]](https://www.reddit.com/r/EggsInc/comments/1xttch6/) |
| **Joining and leaving** | Late joiners can inherit an advanced contract. Players report abandonment penalties beyond approximately 50% completion, including for late arrivals. Fixed rejoin cooldown not found. [[sourced]](https://www.reddit.com/r/EggsInc/comments/1yqcb8j/) |

**Design implication:** Separate the collective reward, personal contribution reward and reputation assessment. A player who joins late should receive a contribution expectation proportional to their remaining opportunity. Record support actions according to their actual economic benefit.

### 12. Idle Slayer

- **Hook and progress.** Active movement, combat and quests feed equipment purchases and an ascension tree. Equipment prices grow ×1.15. The next Slayer Point costs `12 + 4 × lifetime points`, including unclaimed points. First ascension around 20–25 points is community guidance. [[sourced]](https://www.reddit.com/r/idleslayer/comments/1et6rnu) [[sourced]](https://gameplay.tips/guides/11825-idle-slayer.html) [[sourced]](https://www.reddit.com/r/idleslayer/comments/vetbu1)
- **Offline.** Players report uncapped elapsed time. Offline combat depends on weapon effectiveness and dedicated upgrades. The idle stone reaches its speed cap at 32 levels, with overcharge enabling approximately one kill per 0.05 seconds. [[sourced]](https://www.reddit.com/r/idleslayer/comments/1lvwczj) [[sourced]](https://www.reddit.com/r/idleslayer/comments/1nfenil) [[sourced]](https://www.reddit.com/r/idleslayer/comments/1u1wfdb/)
- **Stale and social.** Time-gated Divinity Points frustrate players. Single-player. [[sourced]](https://www.reddit.com/r/idleslayer/comments/lx3h2d) [[sourced]](https://store.steampowered.com/app/1353300/Idle_Slayer)
- **Take:** Make offline specialisation viable. **Avoid:** Time gates unaffected by player decisions.

### 13. Idle Miner Tycoon

- **Hook and progress.** Balance extraction, transport and distribution, then automate bottlenecks. Individual mines can prestige six times for higher earnings. Exact growth varies, with early-game pricing experiments reported in 2026. [[sourced]](https://kolibri-games.helpshift.com/hc/en/3-idle-miner-tycoon/faq/48-how-does-the-prestige-system-work/) [[sourced]](https://www.reddit.com/r/IdleMinerTycoon/comments/1ribwq8/)
- **Offline.** Community reports indicate approximately 10% base active income, modified by dedicated bonuses, capped at 30 days. [[sourced]](https://www.reddit.com/r/IdleMinerTycoon/comments/f8hgbn) [[sourced]](https://www.reddit.com/r/IdleMinerTycoon/comments/guyj8t)
- **Social.** Friends joining expeditions shorten completion time. All participants claim rewards. Players report five participants maximum, with five expeditions daily officially documented. Departure and inactivity penalties not found. [[sourced]](https://kolibri-games.helpshift.com/hc/en/3-idle-miner-tycoon/faq/49-what-are-expeditions/) [[sourced]](https://www.reddit.com/r/IdleMinerTycoon/comments/117lpfv) [[sourced]](https://kolibri-games.helpshift.com/hc/en/3-idle-miner-tycoon/faq/204-how-many-friends-can-i-invite-to-my-expeditions/)
- **Stale.** Repeated Mainland runs for manager upgrades. [[sourced]](https://www.reddit.com/r/IdleMinerTycoon/comments/jni7dy)
- **Take:** Every helper immediately reduces waiting. **Avoid:** Cooperation reduced to invitations.

### 14. Idle Champions of the Forgotten Realms

- **Hook and progress.** Formation optimisation, character synergies and increasingly difficult encounters. Completing adventures earns Favor, with each unspent unit providing +1% gold find. [[sourced]](https://www.reddit.com/r/idlechampions/comments/npjiu3)
- **Offline.** Formation simulation. The developer originally documented approximately one area per minute when survivable. Current exact speed and cap not found. [[sourced]](https://dev4.djartsgames.ca/~codename/?end_date=2020-01-31&page=blog&start_date=2020-01-01)
- **Social.** Trials accommodate five players over seven days. Damage exponents and daily objectives contribute shared DPS. Participants commit before starting and cannot leave. Minimum six days between starts. Rewards settle after check-ins or 24 hours. Zero contributors in runs longer than three days lose difficulty advancement. [[sourced]](https://www.reddit.com/r/idlechampions/comments/1049itm/) [[sourced]](https://dev4.djartsgames.ca/~codename/?category_id=256&end_date=2022-10-31&page=blog&start_date=2022-10-01)
- **Stale.** Players resent inactive teammates receiving equal currency. [[sourced]](https://www.reddit.com/r/idlechampions/comments/1i04rsn)
- **Take:** Compress individual power logarithmically. **Avoid:** Unbreakable commitments with unreliable teammates.

## Published mathematics and prestige pacing

Anthony Pecorella’s three-part Kongregate series provides a practical foundation for modelling the economy.

### Part I — Generator economics

[[sourced]](https://www.kongregate.com/en/pages/the-math-of-idle-games-part-i)

For base price \(b\), growth factor \(r\), ownership \(n\), production \(p\) and multiplier \(M\):

\[
C_{\text{next}}=br^n,\qquad P=npM
\]

Buying another \(k\) units costs:

\[
C_{\text{bulk}}=br^n\frac{r^k-1}{r-1}
\]

Exponential costs eventually outrun polynomial production. Ownership milestones temporarily restore purchasing momentum. Evaluate upgrades by marginal production gained per unit of cost.

### Part II — Generators producing generators

[[sourced]](https://www.kongregate.com/en/pages/the-math-of-idle-games-part-ii)

With unit production rates, a chain of \(n\) generators produces approximately:

\[
P_{\text{cumulative}}(t)=\frac{t^n}{n!}
\]

Adding production layers changes the growth curve itself. This offers a particularly useful foundation for cooperative supply chains where different players improve different inputs.

### Part III — Prestige

[[sourced]](https://www.kongregate.com/en/pages/the-math-of-idle-games-part-iii)

For prestige entitlement \(P=aC^\alpha\), doubling entitlement requires earnings to increase by \(2^{1/\alpha}\).

| Exponent | Earnings needed to double entitlement |
|---|---:|
| 0.5 | 4× |
| ⅓ | 8× |
| 0.21 | ≈27.1× |
| 0.14 | ≈141.4× |

These are calculated consequences of the sourced formula. Pecorella’s historical Egg, Inc. example uses 0.14, while contemporary players report 0.21.

Lifetime earnings produce diminishing returns from identical runs. Record-based prestige demands further progress. Run-based prestige permits repeated farming at an efficient stopping point.

**Pacing recommendation:** Model the first several resets across active, casual and offline-heavy play styles. Measure time to recover previous production, time to exceed the previous frontier and time to reach another meaningful decision. Pecorella recommends varying reset cadence through milestone interactions. A universally validated first-prestige duration was not found.

For a clan-first game, personal prestige should **preserve already-earned clan contributions**. Otherwise the optimal personal reset may actively harm teammates.

## 1. Numbers table

Figures inherit the linked evidence above. Timing includes observed examples and recommended milestones. Session length means actual play-session duration.

| Game | Cost growth | First prestige timing | Offline cap and rate | Clan size | Session length |
|---|---|---|---|---|---|
| Cookie Clicker | ×1.15 | 365 levels, 5 days reported | 176h at 91%, then 9.1% maximum | — | Not found |
| AdVenture Capitalist | ×1.07 lemonade | 1–2 days reported | Uncapped, 100% managed | — | Not found |
| Clicker Heroes | ×1.07 | Zone 130, ~2 days | Uncapped, idle simulation | 10 | Not found |
| Realm Grinder | ×1.15 | Under 3h reported | Variable, cap not found | — | Not found |
| Antimatter Dimensions | ×1,000 per ten, first tier | 7.5h–2 days reported | Tick simulation | — | Not found |
| Kittens Game | ×1.12 fields, ×2.5 huts | 1–3 weeks | 2.22–8.89h simulated | — | Not found |
| Universal Paperclips | \(5+1.1^n\) | 30h first completion reported | 0% browser | — | Not found |
| A Dark Room | +50 wood per hut | Completion | 0% browser | — | Not found |
| NGU Idle | Not found | ~30min early cycles | System-specific | — | Not found |
| Trimps | ×1.3 component, perks | Zone 20, ~10h recorded | 24h full simulation, partial thereafter | — | Not found |
| Egg, Inc. | Not found | Rocket Fuel reported | 6–30h maximum, 50–100% base | Variable, 50 observed | Not found |
| Idle Slayer | ×1.15 equipment | 20–25 points | Uncapped reported, variable | — | Not found |
| Idle Miner Tycoon | Variable | Not found | 720h, ~10% base reported | 5 expedition | Not found |
| Idle Champions | Not found | Not found | Simulated, cap not found | 5 trial | Not found |

## 2. Top 8 lessons

1. **Make cooperation change production.** Give members economic reasons to interact throughout a run. *Egg, Inc., Idle Miner Tycoon.*
2. **Protect asynchronous participation.** Allow delayed reporting, post-completion claims and recoverable absences. *Egg, Inc., Clicker Heroes.*
3. **Compress power differences.** Use diminishing contribution curves or independent cooperative progression so beginners remain useful. *Idle Champions, Clicker Heroes.*
4. **Reward support by its outcome.** Measure accelerated completion and useful assistance. *Egg, Inc., Idle Miner Tycoon.*
5. **Separate personal and collective prestige.** Preserve collective achievement through individual resets. *Realm Grinder, Trimps, Clicker Heroes.*
6. **Offer complementary specialisations.** Give different schedules and play styles distinct economic value. *Realm Grinder, Kittens Game, Idle Slayer.*
7. **Automate solved problems.** Progression should retire repetitive work as new decisions emerge. *NGU Idle, Antimatter Dimensions, AdVenture Capitalist.*
8. **Change the game as scale increases.** Introduce new systems and collective objectives at major milestones. *Universal Paperclips, A Dark Room, Trimps.*

## 3. Three failure modes most likely to kill a clan-first idle game

### 1. The most committed players feel exploited

An Egg, Inc. player reported contributing 30% more than another account for only 3% additional score. Idle Champions players similarly complain about equal rewards for absent teammates. [[sourced]](https://www.reddit.com/r/EggsInc/comments/1xmlued/) [[sourced]](https://www.reddit.com/r/idlechampions/comments/1i04rsn)

**Mitigation:** Guarantee a collective baseline, add meaningful personal rewards and distinguish inactivity from genuine low-power participation.

### 2. Clan membership becomes an attendance obligation

Clicker Heroes leaders describe the administrative burden of managing raid rotations. Egg, Inc. players report removal before offline contributions register. [[sourced]](https://www.reddit.com/r/ClickerHeroes/comments/1ayabgo/) [[sourced]](https://www.reddit.com/r/EggsInc/comments/1xttch6/)

**Mitigation:** Support declared absences, flexible contribution windows, transparent activity records and fair replacement rules.

### 3. Veterans make everyone else irrelevant

Clicker Heroes triples raid damage per class level. A five-level advantage therefore produces **243× damage**. Players describe entire clans depending on individual carriers. [[sourced]](https://teemo.dev/game-design/clicker-heroes/systems/clan-raids-and-immortals/) [[sourced]](https://www.reddit.com/r/ClickerHeroes/comments/1ctsqrr)

**Mitigation:** Separate personal wealth from cooperative effectiveness, cap marginal contribution and create objectives requiring complementary capabilities.

## 4. Least certain

- **Egg, Inc.** Exact current kick thresholds, contract-unlock requirements, late-join scoring adjustments and whether every historical contract uses the revised scoring system.
- **Offline calculations.** Realm Grinder, NGU Idle and Idle Champions lack sufficiently complete current public specifications. Idle Miner Tycoon’s 30-day cap comes from older player reports.
- **First-prestige timings.** These are examples, recommendations and recorded runs. No representative cohort-level measurements were found.
- **Session lengths.** Reliable game-specific averages were not found for these titles.
- **Platform differences.** Browser, desktop and mobile versions can implement different offline and progression rules. Browser-specific results above should remain version-specific.

**Overall recommendation:** Prototype the cooperative economy first. Test whether joining a functioning group immediately creates useful decisions, whether a newcomer can meaningfully help established members, and whether the group can survive the unexpected absence of its strongest contributor. These are the central design tests for a clan-first incremental game.