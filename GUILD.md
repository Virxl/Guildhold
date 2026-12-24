Note: this is the history of 0.5. There is no team any more, and guilds are called clans. CLANS.md replaces the parts of this file about raids, stars, members, the guild hall and prestige.

# Version 0.5: Guildhold
The user asked for: "think up a new theme that appeals to majority of peoples interests, make early game progression faster, and then scale it down later, however add a prestige system that rewards prestiges, we don't want prestiges to be something you can spam however." And: "use shop titans as an inspiration for what i want with the clan system, everyone has to chip in for upgrades etc that benefit everyone in the clan."
Earlier wishes that still hold: relatively serious, very visually pleasing, little clutter, a really nice UI, a grid of upgrades like Melvor, plain realistic wording (no poetic or cute lines, no jokes), conventional menus, simple little characters with stickman faces, not overwhelming, somebody who hardly plays games sees at once what to do, raids are what you work towards, upgrades feel like upgrades, repetitive but rewarding. Never encourage leaving the game. Single player for now: the other members are played by the computer. Nothing online, nothing to pay for. No sleeping giants.

## The theme: a fantasy adventurers' guild
You run a guild. Your guild town earns gold, members join, together you beat raid bosses, and everybody pays into the guild hall. The old guild was beaten by the Black Dragon and split up; you reopen its hall with a chest and a few coins. Working title: **Guildhold**. The save folder and config/name stay "Twelve Fires".
Look: a green valley late on a clear afternoon: blue sky, mountains, a castle far off, timber and stone houses with blue roofs, banners, warm windows. Bright and rich, not dark brown and orange. The interface is deep navy with thin gold edges and cream text; the one bright gold (Pal.EMBER) only marks what you can do now. Nothing western left over: no cowboy hats, guns, trains, cactus, saloon doors, wanted posters, dollar signs.

## Words everybody uses exactly (ids and JSON keys stay as they are)
| Was | Is |
|---|---|
| cash, $ | gold: "1.2k gold" in a sentence, a coin picture and "1.2k" on buttons. Kit.cash(x) gives "1.2k gold", Kit.cost(x) "1.2k" |
| the gang, gang member (the eleven) | the team, team member. "Guild" means real players only |
| hideout | guild town, or town |
| strongbox / crowbar / lucky clicks | treasure chest / Lockpick / Lucky clicks |
| Guns, Tools, Horses (0, 1, 2) | Weapons, Magic, Armor |
| Gunslinger, Safecracker, Rider (0, 1, 2) | Ranger (Weapons), Mage (Magic), Knight (Armor) |
| raid, target | raid, boss. "Fight" is the button in the raid |
| small job | quest |
| move the hideout | prestige. "Prestige" is a word players know: use it |
| experience | prestige points |
| perks | perks |

Menu: Upgrades, Raid, Guild, Goals, Settings. The page Guild has two tabs: Guild hall and Members.

The 20 businesses in order, 0 to 19: Treasure chest, Farm, Food stall, Bakery, Quarry, Stables, Blacksmith, Potion shop, Inn, Market, Mage tower, Fishing dock, Harbor, Theater, Gem mine, Arena, Gold mine, Bank, Royal mint, Griffin roost.
The 12 bosses in order (silhouette = the kind of monster): Goblin Chief (goblin), Cave Spider (spider), River Serpent (serpent), Stone Troll (troll), Skeleton King (skeleton), Red Dragon (dragon), Goblin Warlord (goblin), Spider Queen (spider), Sea Serpent (serpent), Troll King (troll), Bone Lord (skeleton), Black Dragon (dragon). The second six are the same monsters, clearly bigger and meaner: other colours, horns, crowns, scars. Lands are plains (green fields), desert (dry autumn hills and ruins), mountains (snow and pines): the keys stay.
The members, index 0 to 10: Ada Crane, Walt Pruitt, Silas Boone, Nell Ortega, Otis Brandt, Kit Tully, Delia Marsh, Ike Ransom, Mabel Rusk, Rufus Eads, Asa Merritt become Ada, Walt, Silas, Nell, Otis, Kit, Delia, Ike, Mabel, Rufus, Asa: first names only, in every file that uses the full name as a key.

## Prestige (the numbers are the economy's to settle, the shape is fixed)
- It cannot be spammed: every prestige asks for boss stars won, not for gold or time. The first asks for 4 stars, then about 8, 12, 17, 22, 27, 32, 36 and so on. Stars are never lost, so each threshold is met once, and there are only as many prestiges as thresholds.
- What it costs: gold, businesses and lockpick levels start again.
- What stays: members, stars, raid gear, the guild hall, goals, perks.
- What it gives: income times 3 or more for good (large enough that you are back where you were in well under a fifth of the time, and then clearly further), prestige points for perks, a rank with a badge beside your name (Bronze, Silver, Gold, Platinum, Diamond, Master, Champion, Legend), and one named unlock per rank that changes how you play.
- The reward is fixed. Waiting longer never makes it better, so there is nothing to calculate.
- The page always says what the next one needs ("2 more stars") and what it gives.
- Old saves: `renewals` and `insight` from before keep what they gave (no save loses income, levels, gold or perks) but stop growing.

## The guild hall (after Shop Titans' guild city)
- Six buildings that belong to the whole guild. A level needs a number of donations from everybody together: you and the members. Every level helps the whole guild for good.
- Shop Titans' rule that works: each donation costs you more than your last one in the same building, so spreading out and everybody taking part beats one person paying for all. A donation costs minutes of your current income, so it always means something.
- Members donate by themselves, a few times a day each, better members more often, also while you are away; you can see who gave what. They can never finish a level without you: at least a third of every level is yours.
- The save keeps your own donations apart from everybody else's, per building, because real clans come later and your share will go with you.
- The buildings: Training yard (raid strength), Treasury (all income), Workshop (businesses cost less), Tavern (members donate more often, quests pay more), Library (members learn faster), Vault (clicks pay more). Every level must be worth having: 5% or more, never 0.5%.
- Opens with the first raid won. The first building level comes within a few minutes of that.

## Pace (measured with dev/pace.gd and dev/beginner)
A guild of three in about 2 minutes, the first raid at 4 to 6, the second near 10 to 12, the third near 20, the first prestige after about 2 hours of play or on the first evening. Then slower: second prestige on day 2 to 3, third around day 5, fourth around day 9 to 10, later ones one to two weeks each. The last businesses open in weeks, not on day 4. Never two raids ready within two minutes. There is always something to buy within a minute while you play, and a typical purchase late on still adds at least 2% of all income.
