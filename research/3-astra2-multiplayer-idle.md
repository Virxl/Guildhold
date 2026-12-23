# Clan-first idle games — competitive research

**Research date: 22 December 2026**

The strongest design opportunity is to make **ordinary individual progression an automatic contribution to a shared, persistent project**, with optional coordinated activities providing additional rewards.

Facts below are marked [sourced] with supporting links. Player complaints are qualitative evidence, not estimates of prevalence. Recommendations are my design judgments. Unknown numbers are marked *not found*. Historical mechanics are identified separately where relevant.

## Game research

### 1. Melvor Idle — the single-player benchmark

- **Hook and progress.** Choose a skill, gather materials, manufacture better equipment and unlock increasingly efficient activities. Interdependent skills create the next reason to return. [sourced] [Steam](https://store.steampowered.com/app/1267910/Melvor_Idle/)
- **Maths.** Cumulative XP for level L is `floor(¼ × Σ floor(i + 300 × 2^(i/7)))`, for i from 1 to L−1. Approximately double the XP every seven levels at higher levels. [sourced] [XP formula](https://wiki.biligame.com/melvoridle/经验值)
- **Offline.** 24 hours at normal XP rates. Mods can extend this. [sourced] [Player confirmation](https://www.reddit.com/r/MelvorIdle/comments/14ncww0/)
- **Goes stale.** One completionist reported another three to four months grinding mastery after conventional progression. [sourced] [Discussion](https://www.reddit.com/r/MelvorIdle/comments/1dey28d/)
- **Social.** Single-player. [sourced] [Steam](https://store.steampowered.com/app/1267910/Melvor_Idle/)
- **Take** interconnected production chains. **Avoid** making completion depend on months of repetitive cleanup.

### 2. Milky Way Idle — the strongest overall reference

- **Hook and progress.** Gather, manufacture, trade and specialise. Each skill level above an action's requirement adds 1% efficiency, generating additional actions without additional time. [sourced] [Efficiency](https://milkywayidle.wiki.gg/wiki/Efficiency)
- **Offline.** 10 hours initially, permanently upgradeable to 72, plus 10 with an active pass. Explicit efficiency percentage not found. [sourced] [Store](https://milkywayidle.wiki.gg/wiki/Cowbell_Store)
- **Guilds.** Start with 30 members, gain one every three guild levels, plus building expansions. Members generate one guild XP per 1,000 personal XP before bonuses. Weekly trials use equipment snapshots without interrupting normal production. Eligible members receive tokens worth 50% of base trial points before building bonuses, with another 50% of that payout for participating. Newcomers wait until Friday's reset. Leadership becomes claimable after 30 inactive days. [sourced] [Guild mechanics](https://milkywayidle.wiki.gg/wiki/Guilds)
- **Goes stale.** Established specialists can capture disproportionate market demand. [sourced] [Player analysis](https://www.reddit.com/r/incremental_games/comments/170wc3r/)
- **Take** simultaneous personal and cooperative progression. **Avoid** permanent economic incumbency.

**Deeper mechanics worth studying**

| System | Documented implementation |
|---|---|
| Buildings | 23 buildings, up to level 20. Hall expands membership, Archives increase guild XP, Treasury improves individual rewards, and encampments expand trial participation. [sourced] [Guilds](https://milkywayidle.wiki.gg/wiki/Guilds) |
| Shrines | Five shared shrines establish personal buff ceilings. Purchased personal levels survive guild changes but become inactive or capped according to the destination guild. Refunds return 80%. [sourced] [Shrines](https://milkywayidle.wiki.gg/wiki/Guilds) |
| Trials | Four skilling and two combat trials weekly. Each eligible character can enter one of each type. Unfinished tiers award up to 50% proportionally. [sourced] [Trials](https://milkywayidle.wiki.gg/wiki/Guilds) |
| Parties | Three-player zones and five-player dungeons. Equal XP and drop opportunities, with penalties beyond a 20% combat-level disparity. [sourced] [Experience](https://milkywayidle.wiki.gg/wiki/Experience) |
| Market | Standard sales tax of 4%, special currency bags 18%. Taxes fund five community buffs. [sourced] [Marketplace](https://milkywayidle.wiki.gg/wiki/Marketplace) |

The standout idea is **portable personal investment combined with shared infrastructure**. Players can leave dysfunctional guilds without destroying their accumulated individual upgrades.

### 3. Idle Clans — the most directly applicable reference

- **Hook and progress.** Train skills, acquire equipment, join a clan and watch ordinary actions improve its shared capabilities. Skills reach level 120, with XP capped at 500 million. [sourced] [XP table](https://idleclans.wiki/w/index.php/XP_Table)
- **Offline.** 12 hours initially, six purchasable one-hour upgrades and another six through premium, reaching 24 hours. Supplies must last. Efficiency percentage not found. [sourced] [Beginner guide](https://idleclans.wiki/w/Beginner%27s_Guide) · [Upgrades](https://idleclans.wiki/w/Offline_progress)
- **Social.** Normal clans hold 20 members. Actions generate additional clan skill XP equal to 5% of personal XP. Joining delays contribution for 48 hours. Deputies can claim inactive leadership after 28 days, ordinary members after 90. [sourced] [Clan rules](https://idleclans.wiki/w/Clan)
- **Goes stale.** Players identify frustrating rare pet drops despite daily participation. [sourced] [Reviews](https://apps.apple.com/us/app/idle-clans/id6449681174?platform=iphone&see-all=reviews)
- **Take** automatic contribution through every profession. **Avoid** making ordinary recruits wait to become useful.

**Deeper clan economy**

| System | Documented implementation |
|---|---|
| Houses | Sequential shared purchases require gold, materials, credits and clan skill thresholds. Skill XP rises from +5% to +30% in five-percentage-point steps. [sourced] [Property](https://idleclans.wiki/w/Clan) |
| Vault | Starts with eight slots, reaching 38 through housing. Permission tiers restrict withdrawals. Clan-bound items cannot be withdrawn. [sourced] [Vault](https://idleclans.wiki/w/Clan) |
| Upgrades | Shared credits purchase convenience, additional events and combat benefits. Ordinary events generate four credits per participant per round before premium bonuses. [sourced] [Upgrades](https://idleclans.wiki/w/Clan) |
| Bosses | Any number up to 20 can participate. Attacks combine into collective strikes. Random drops go to living participants, including late arrivals. Purchased modifiers increase loot rolls and expire daily. [sourced] [Bosses](https://idleclans.wiki/w/index.php/Clan_Bosses) · [Loot rules](https://idleclans.wiki/w/index.php/FAQ_%26_Troubleshooting) |
| Weekly quests | Four regular quests, with difficulty scaling by membership and levels. Buff eligibility requires membership when generated. [sourced] [Quests](https://idleclans.wiki/w/Clan) |

The vault's permission structure and permanent property progression are particularly valuable. Boss eligibility based on surviving the final moment creates avoidable resentment.

### 4. IdleMMO — coordinated scheduling

- **Hook and progress.** Select an activity, build equipment and return for increasingly valuable encounters. Guild Mastery progresses through challenges, raids and assaults, reaching level 100 and enabling personal boosts up to 15%. [sourced] [Guild Mastery](https://support.idle-mmo.com/wiki/skills/guild-mastery)
- **Offline.** Main characters receive six hours, rising to eight with membership. Ordinary alternate characters receive four or six respectively. Explicit rate not found. [sourced] [Membership](https://support.idle-mmo.com/wiki/character/membership)
- **Social.** Guild capacity grows from 20 to 25 at guild level 100. Challenges generally award one mark. Leaving or being kicked creates a 24-hour rejoining restriction. [sourced] [Guilds](https://support.idle-mmo.com/wiki/guilds/overview)
- **Raids.** Scheduled lobbies launch automatically. More participants increase guild experience. Individuals earn combat and mastery XP. Early departure forfeits rewards. [sourced] [Raids](https://support.idle-mmo.com/wiki/guilds/raids)
- **Goes stale.** Players describe excessive grinding. [sourced] [Discussion](https://www.reddit.com/r/incremental_games/comments/1eadc0j/)
- **Take** scheduled asynchronous enrolment. **Avoid** penalising involuntarily kicked players.

### 5. Legends of IdleOn — account-wide cooperative bonuses

- **Hook and progress.** Develop multiple specialised characters in parallel. First class selection occurs at level 10. [sourced] [Class guide](https://idleon.guide/subclasses/)
- **Offline.** Estimated active output multiplied by AFK gain rate. Players historically reported 25% base skilling efficiency, increased through talents and upgrades. A particular prayer imposes a ten-hour limit. Universal current cap not found. [sourced] [AFK mechanics](https://www.digitaltq.com/wiki/idleon/beginner-guide) · [Rates](https://www.reddit.com/r/idleon/comments/kqjn39/) · [Prayer](https://www.reddit.com/r/idleon/comments/1rt6pbn/)
- **Social.** Up to 170 members complete daily and weekly objectives for Guild Points. Leaders purchase universal bonuses. A small-guild upgrade offers +96% GP at 11 or fewer members. [sourced] [Developer announcement](https://www.reddit.com/r/incremental_games/comments/lp3t6k/) · [Bonuses](https://idleontoolbox.com/wiki/guild-bonuses)
- **Goes stale.** Absent leaders leave points unspent. Individual contribution records disappear on switching. [sourced] [Leadership complaint](https://www.reddit.com/r/idleon/comments/ovg7fh/) · [Switching](https://www.reddit.com/r/idleon/comments/ymr2n8/)
- **Take** small-group compensation. **Avoid** sole control over accumulated spending.

### 6. Queslar — nested social progression

- **Hook and progress.** Automatically fight, craft and enchant while developing equipment, gathering partners and cooperative parties.
- **Offline.** The original developer documented six-second actions, an upgradeable one-hour starting pool and subsequent 15-second fatigue actions. Fatigue therefore retains 40% throughput for up to 3½ days. [sourced] [Developer explanation](https://www.reddit.com/r/PBBG/comments/htfhxh/)
- **Social.** Villages collectively develop bonuses and form kingdoms whose conquered territory grants shared multipliers. Original parties supported four players. Queslar 2 supports five, with a 20% combined bonus penalty for full parties. Village cap and switching restrictions not found. [sourced] [Original design](https://www.reddit.com/r/PBBG/comments/htfhxh/) · [Current sequel](https://v2.queslar.com/guest)
- **Goes stale.** A returning player reported leaving the sequel following hostile community interactions. [sourced] [Discussion](https://www.reddit.com/r/PBBG/comments/htfhxh/)
- **Take** reduced-rate continuation after exhaustion. **Avoid** allowing hostile social politics to control progression.

### 7. Firestone Idle RPG — layered guild infrastructure

- **Hook and progress.** Assemble an automated combat party, push stages and prestige at stage 45. Hero upgrade costs grow ×1.12 per level. Base prestige currency equals `(gold / 18,000)^0.38685`, approximately doubling per sixfold gold increase. [sourced] [Upgrades](https://firestone-idle-rpg.de/wiki/Gold_Upgrades) · [Prestige](https://firestone-idle-rpg.de/wiki/Prestige)
- **Offline.** Reported 24-hour cap. Gold equals calculated kills per second × gold per kill × elapsed seconds. Active abilities are excluded. [sourced] [FAQ](https://steamcommunity.com/app/1013320/discussions/0/3272435584435565900/) · [Cap](https://steamcommunity.com/app/1013320/discussions/0/596288191849583959/)
- **Social.** Guilds unlock at character level 10. Expeditions automatically donate coins while awarding personal tokens. Membership expands through guild levels. Inactive members are removed after 30 days, with automated leadership succession. [sourced] [Guide](https://steamcommunity.com/sharedfiles/filedetails/?id=2788843533) · [Succession](https://firestone-idle-rpg.de/wiki/Spirit)
- **Goes stale.** Players complain that accumulating scheduled activities turns idling into grinding. [sourced] [Reviews](https://steamcommunity.com/app/1013320/reviews/)
- **Take** dual personal/shared rewards. **Avoid** multiplying daily obligations.

### 8. Idlescape — the operational warning

- **Hook and progress.** Interconnected gathering, crafting, trading and group combat. A documented league progression curve uses `round(10 × L³)` XP. [sourced] [Experience table](https://wiki.idlescape.com/p/Experience_Table)
- **Offline.** 12 hours, extendable to 24. Historically through subscription. Current advertised efficiency percentage not found. [sourced] [FAQ](https://wiki.idlescape.com/p/FAQ) · [2026 developer announcement](https://www.reddit.com/r/ScapeLikes/comments/1wdtq7a/)
- **Social.** Historical group combat guaranteed individual loot slots, allocating unused slots to higher-scoring participants. Current guild cap and departure rules not found. [sourced] [Combat patch](https://wiki.idlescape.com/p/Patch_Notes/2021)
- **Goes stale.** Returning players feared being permanently behind established accounts. [sourced] [Discussion](https://www.reddit.com/r/incremental_games/comments/1f3228i/)
- **Take** guaranteed participation rewards. **Avoid** an economy where newcomers anticipate permanent inferiority.

**Why it shut down.** The 2025 sunset announcement cited volunteer capacity, excessive scope, real-life time constraints, IP complications and anticipated burnout. [sourced] [Developer statement](https://wiki.idlescape.com/p/Patch_Notes/2025)

The project subsequently resumed development. A demo is available, with full release scheduled for 8 January 2027. The developers confirmed a progression wipe. [sourced] [Steam](https://store.steampowered.com/app/2692420/Idlescape/) · [Developer discussion](https://www.reddit.com/r/incremental_games/comments/1wc1ysi/)

There is insufficient evidence to attribute the shutdown primarily to declining player numbers.

### 9. Tap Titans 2 — the raid design benchmark

- **Hook and progress.** Purchase heroes, push stages, prestige and reinvest relics. First guided prestige at stage 60. Hero costs grow ×1.08 per level. [sourced] [Prestige](https://gamehive.helpshift.com/hc/en/3-tap-titans-2/faq/75-should-i-prestige-when/) · [Costs](https://tt2.wiki/en/guides/gold-and-upgrades)
- **Offline.** Progress begins after five minutes, advancing according to Sneak Count, capped at 99% of the highest stage reached. Talent upgrades and equipment increase speed. [sourced] [Official explanation](https://gamehive.helpshift.com/hc/en/3-tap-titans-2/faq/91-can-i-make-any-progress-while-i-m-away-from-the-game-1660581367/)
- **Social.** Clans unlock at stage 100, hold 50 players and receive two raid keys weekly. Attacks last 30 seconds. Daily activities increase shared morale. [sourced] [Raid guide](https://tt2.wiki/en/guides/clan-raids)
- **Goes stale.** Players report excessive attack optimisation and personal damage penalties for strategically useful targeting. [sourced] [Raid criticism](https://www.reddit.com/r/TapTitans2/comments/omzums/)
- **Take** bankable attacks. **Avoid** evaluating contribution exclusively through damage.

**Raid structure**

| Tier | Raid levels | Attacks per cycle | Added complexity |
|---|---:|---:|---|
| 1 | 10 | 3 | Basic targets |
| 2 | 20 | 4 | Armour |
| 3 | 30 | 4 | Area and enemy bonuses |
| 4 | 40 | 5 | Cursed armour |
| 5 | 50 | 6 | Battle scars |
| Master | 190 | 6 | Advanced progression |

[sourced] [Current raid reference](https://tt2.wiki/en/guides/clan-raids). The documented attack cycle is 12 hours. Missed attacks accumulate, while individual card-use restrictions remain. [sourced] [Raid guide](https://www.reddit.com/r/TapTitans2/comments/bjbjni/) · [Developer catch-up update](https://www.reddit.com/r/TapTitans2/comments/ocbiuo/)

**Membership and rewards**

- New members joining during an active raid must wait for the next one. [sourced] [2025 discussion](https://www.reddit.com/r/TapTitans2/comments/1n2lq6m/)
- Historical reports indicate eligible members could receive rewards with zero attacks, while leaving before distribution forfeited rewards. Current exact split not found. [sourced] [Eligibility](https://www.reddit.com/r/TapTitans2/comments/kplje3/) · [Departure](https://www.reddit.com/r/TapTitans2/comments/fhlv3q/)
- Automatic inactivity removal is configurable and originally disabled by default. A three-day option was introduced. Loyalty bonuses reset on departure. [sourced] [Developer settings](https://gamehive.com/blog/tt2-devlog-8-player-and-active-skill-reworking/) · [Patch notes](https://gamehive.com/blog/warped-tap-titans-2-v260-patch-notes/) · [Loyalty](https://tt2.wiki/en/guides/clan-raids)

**Prestige maths.** A community code-derived formula, explicitly unverified against live payouts, gives base relics as `1.5(s−56) + 3×1.21^(s^0.48) + 1.002^(s^k)`, where `k = min(1.0155, 1.005(1+0.0000005s^1.1))` and stage `s` is capped at 180,000. [sourced] [Formula](https://tt2.wiki/en/guides/prestige-relics-and-skill-points)

### 10. Farm RPG — voluntary cooperation

- **Hook and progress.** Grow crops, fulfil requests and reinvest production into crafting. Sawmill upgrade prices increase linearly by 1,000 silver for wood and 1,500 for boards per upgrade. [sourced] [Sawmill](https://farmrpg.com/library.php?id=38)
- **Offline.** Hourly production is constrained by inventory. Excess items disappear. Stamina regenerates by 20 every ten minutes before perks. The farmhouse can bank additional stamina every three hours. [sourced] [Production](https://www.farmrpg.com/library.php?id=237) · [Overflow](https://farmrpg.com/library.php?id=574) · [Farmhouse](https://www.farmrpg.com/library.php?id=31)
- **Social.** Public gifting, trading and mailbox exchanges. Sending requires level 10. Formal clan system not found. [sourced] [Giveaway rules](https://farmrpg.com/library.php?id=1091)
- **Goes stale.** Players describe prolonged crop requirements as “corn jail.” [sourced] [Discussion](https://www.reddit.com/r/FarmRPG/comments/srr6f6/)
- **Take** visible opportunities for generosity. **Avoid** silent destruction of offline overflow.

### 11. Gladiatus — shared capital and server health

- **Hook and progress.** Expeditions generate resources for permanent character training. Guild training infrastructure reduces training costs by two percentage points per building level. [sourced] [Training grounds](https://gladiatus.gamerz-bg.com/guild/training-grounds)
- **Offline.** Historical stable employment lasts one to eight hours, paying level-dependent wages on completion. Cancellation forfeits payment. [sourced] [Official FAQ](https://forum.gladiatus.gameforge.com/forum/thread/57-faq-el-establo-y-la-arena/)
- **Social.** Guilds start with three positions and gain three per expansion. Members donate gold through a recorded bank. Each bank expansion protects another 2% of guild gold. [sourced] [Guild capacity](https://gladiatus.gamerz-bg.com/guild/forum-gladiatorius) · [Bank](https://gladiatus.gamerz-bg.com/guild/bank)
- **Goes stale.** A dominant guild reported virtually no remaining competition and requested server mergers. [sourced] [Player feedback](https://forum.gladiatus.gameforge.com/forum/thread/13529-merges/?postID=215247)
- **Take** transparent collective construction. **Avoid** permanent competitive monopolies.

**Excluded — Soda Dungeon 2.** Its official listing identifies single-player gameplay. No qualifying cooperative progression system was found. [sourced] [Steam](https://store.steampowered.com/app/946050/Soda_Dungeon_2/)

## What makes guilds survive or die?

| Evidence | Finding | Design implication |
|---|---|---|
| Ducheneaut, Yee, Nickell & Moore, CHI 2007 | Median WoW guild size was nine, mean 16.8. Nearly one-quarter disappeared within a month. Surviving guilds experienced approximately 25% monthly membership turnover across size bands. [sourced] [Paper](https://www.nickyee.com/pubs/Ducheneaut%2C%20Yee%2C%20Nickell%2C%20Moore%20-%20Chi%202007.pdf) | Recruitment and replacement must remain continuously available. |
| Same study | Larger membership and dense internal relationships supported survival, while excessively large interconnected subgroups created coordination difficulties. [sourced] [Analysis](https://www.nickyee.com/pubs/Ducheneaut%2C%20Yee%2C%20Nickell%2C%20Moore%20-%20Chi%202007.pdf#page=6) | Allow sizeable rosters with smaller cooperative teams. |
| *Death of a Guild, Birth of a Network* | Leadership continuity mattered because leaders controlled essential organisational functions. Departing strong subgroups could fracture the community. [sourced] [Research](https://journals.sagepub.com/doi/abs/10.1177/1555412014537401) | Distribute administrative authority and automate succession. |
| Nick Yee's Daedalus Project | Players described members leaving when an absent leader refused to transfer authority. [sourced] [Player accounts](https://nickyee.com/daedalus/archives/week_2003_04_27.php) | Provide a recovery mechanism before organisational paralysis develops. |
| Tacticool, Google Play research | D30 retention was **15% among clan joiners versus 3.36% among nonmembers**, approximately 4.46× higher. Interviews highlighted friendship, advice and conversation. [sourced] [Google Play report, p.56](https://services.google.com/fh/files/events/googleplay_games_that_retain_nov_2021.pdf#page=56) | Measure social connection alongside reward collection. Self-selection limits causal interpretation. |
| Kingdom Clash developer retrospective | Clan features accompanied modest improvements in D30, D60 and D365 retention. Developers acknowledged multiple simultaneous influences. [sourced] [Azur Games](https://azurgames.com/blog/building-clan-systems-in-a-midcore-battler/) | Test cooperative features independently wherever possible. |

A reliable numerical estimate of additional churn specifically following leader departure was **not found**.

## 1. Numbers table

All figures inherit the linked sources above. **NF = not found.** Stage thresholds are distinguished from elapsed time. Session length refers to actual play sessions.

| Game | Cost growth | First prestige timing | Offline cap and rate | Clan size | Session length |
|---|---|---|---|---|---|
| Melvor Idle | XP ≈×2/7 levels | NF | 24h, 100% XP | — | NF |
| Milky Way Idle | +1% efficiency/excess level | NF | 10→72h, pass +10h, rate NF | 30+, expandable | NF |
| Idle Clans | Variable XP table | NF | 12→24h, rate NF | 20 normal, 6 group ironman | [5–10 min, anecdotal](https://www.reddit.com/r/incremental_games/comments/1eadc0j/) |
| IdleMMO | NF | NF | 6→8h main, 4→6h alt, rate NF | 20→25 | NF |
| IdleOn | NF | NF | Variable, historical 25% base skilling | 170 | NF |
| Queslar original | NF | NF | 1h base full rate, then 40% for up to 84h | Village NF, party 4 | NF |
| Firestone | ×1.12 | Stage 45 | 24h, calculated DPS | Expandable, absolute cap NF | NF |
| Idlescape | League XP 10L³ | NF | 12→24h, rate NF | NF | NF |
| Tap Titans 2 | ×1.08 heroes | Stage 60 | 99% stage ceiling, variable speed | 50 | NF |
| Farm RPG | +1,000/+1,500 silver | NF | Inventory-limited, 20 stamina/10min | No formal clan found | NF |
| Gladiatus | Variable | NF | Stable 1–8h, level-based wages | 3, +3/expansion | NF |

## 2. Top 8 lessons

Ranked recommendations for our clan-first game.

1. **Make normal play contribute automatically.** Every useful solo activity should advance a visible shared objective. *Idle Clans, Milky Way Idle.*
2. **Protect players from leadership failure.** Give deputies meaningful powers, publish inactivity thresholds and automate succession. *Firestone, Idle Clans, IdleOn.*
3. **Separate personal and collective rewards.** Every successful contribution should produce something individually valuable alongside communal growth. *Milky Way Idle, Firestone.*
4. **Design around partial attendance.** Bank missed attacks, offer proportional completion rewards and let members enrol asynchronously. *Tap Titans 2, Milky Way Idle, IdleMMO.*
5. **Keep small clans viable.** Scale requirements using active membership and compensate smaller groups without making membership reduction optimal. *IdleOn, Idle Clans.*
6. **Make switching survivable.** Preserve personal investment and lifetime contribution history while keeping shared infrastructure with its original owners. *Milky Way Idle, IdleOn.*
7. **Reward strategically useful work.** Recognise gathering, supplying, coordination and difficult target selection alongside damage. *Tap Titans 2, Idle Clans, Farm RPG.*
8. **Keep the operating burden manageable.** Limit mandatory check-ins, interdependent currencies and simultaneous events. *Idlescape, Firestone, Queslar.*

## 3. Three failure modes most likely to kill a clan-first idle game

### 1. The inactive-clan death spiral

Departures reduce collective output, which slows rewards, which encourages further departures. Kingdom Clash explicitly described chest completion slowing from daily to potentially weeks in inactive groups. [sourced] [Developer retrospective](https://azurgames.com/blog/building-clan-systems-in-a-midcore-battler/)

**Countermeasure:** continuously refill vacancies, scale objectives against recent activity, enable voluntary mergers and guarantee baseline individual progression.

### 2. Cooperation becomes compulsory employment

Rigid schedules and contribution rankings encourage members to optimise attendance and personal scores at the expense of enjoyment. Tap Titans 2 players describe precisely this conflict. [sourced] [Raid feedback](https://www.reddit.com/r/TapTitans2/comments/omzums/)

**Countermeasure:** bank participation opportunities, support absences and credit every strategically valuable role. Keep the main cooperative payoff achievable without perfect attendance.

### 3. Established clans capture all meaningful opportunity

Older groups accumulate production bonuses, recruit the strongest players and become difficult to challenge. Newcomers perceive the outcome as predetermined. Milky Way Idle's specialisation complaints and Gladiatus's dominant-server complaints illustrate both economic and competitive versions. [sourced] [Economic feedback](https://www.reddit.com/r/incremental_games/comments/170wc3r/) · [Server feedback](https://forum.gladiatus.gameforge.com/forum/thread/13529-merges/?postID=215247)

**Countermeasure:** diminishing returns on permanent collective power, progression brackets, catch-up opportunities and cooperative objectives spanning multiple clans.

## 4. Least certain

- **Queslar.** Its original fatigue mechanics come from a 2020 developer description. Current sequel behaviour needs separate verification.
- **Idlescape.** Legacy mechanics may change before the planned January 2027 release.
- **Firestone.** The absolute guild capacity and current switching cooldown were not found. The 24-hour offline limit comes from community discussion.
- **Tap Titans 2.** Historical reward eligibility, current inactivity options and current exact individual reward distribution need live verification. The prestige equation is community-derived.
- **IdleOn.** Base AFK percentages may vary by activity and subsequent updates.
- **Cross-game gaps.** Unreported joining cooldowns, inactivity treatment, offline efficiency percentages and session lengths remain *not found*. Absence of documentation does not establish absence of a mechanic.
- **Retention causality.** The observed Tacticool retention difference is compelling, but it cannot establish how much improvement clan membership itself caused.

**Final recommendation:** prototype Idle Clans' automatic contribution, Milky Way Idle's parallel cooperative objectives, Firestone's leadership succession and Tap Titans 2's bankable participation together. Measure whether players return because their individual plans and their clan's progress have become meaningfully connected.