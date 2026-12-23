# Orders: short and middle-term goals

What other games do between "buy the next level" and the big milestone, and what this board takes from it. Points marked **(judgement)** are ours, not a source's.

## What works
- **A small board of plain requests, no deadline, the player picks.** Township's helicopter board says "You decide which orders to complete"; an order that doesn't suit can be deleted and another comes after a while ([Playrix help](https://playrix.helpshift.com/hc/en/3-township/faq/15031-helicopter-pad)). A players' guide says they have no time limit (seen only as a search extract).
- **Two kinds of pay that pull against each other.** In Hay Day each truck order leans towards coins or towards experience, each between 50% and 150% of the goods' value, so players choose orders by what they need now and tear up the rest; a new ticket takes about half an hour ([player analysis](https://justhayday.boards.net/thread/317/legacy-measure-products-value-fixed)).
- **A reward that lasts makes a goal matter.** Every normal Cookie Clicker achievement adds milk, which upgrades turn into production ([wiki](https://cookieclicker.wiki.gg/wiki/Achievement), [guide](https://cookie-clicker2.org/guides/cookie-clicker-achievements-guide-milk-kittens)). By contrast AdVenture Capitalist's achievements were called dull by a critic ([Wikipedia](https://en.wikipedia.org/wiki/AdVenture_Capitalist)).
- **Pay that grows with the player.** Melvor's casual tasks stay useful because their pay scales with township level ([thread](https://steamcommunity.com/app/1267910/discussions/0/3882722797155141444)).

## What players dislike
- **Having to turn up.** Daily quests are fine while they give direction to time you wanted to spend anyway and survive a missed day; they turn sour once they cost something to miss ([Out of Games](https://outof.games/news/9981-the-best-daily-quests-know-when-to-leave-you-alone/), [PC Gamer](https://www.pcgamer.com/daily-quests-arent-fun-theyre-tedious)).
- **Demands out of proportion.** Melvor's potion tasks needed days of grinding for the same pay as easy ones ([thread](https://steamcommunity.com/app/1267910/discussions/0/3882722797155141444)); gating rewards behind 95 tasks was cut to 85 within two days of complaints ([thread](https://steamcommunity.com/app/1267910/discussions/0/3823048293516778888)).
- **Deadlines with rare pay.** Egg, Inc. contracts are timed and pay permanent eggs; the developer has written that being behind on them can be demotivating for new players ([post, seen only as a search extract](https://medium.com/@kevin_67107/egg-inc-goes-ultra-c70c306e2217)).

Not found: good sources on Idle Champions, Clicker Heroes or AdVenture Communist missions. Nothing here rests on them. The Egg, Inc. and Hay Day wikis refused automated reading. The PC Gamer, Cookie Clicker guide and Wikipedia points come from extracts, not the full pages.

## What we built from it (judgement)
| Lesson | Here |
|---|---|
| No deadlines | An order stays until it is finished. Being away counts towards it |
| Never out of reach | The yard's next hour, 14 hours or 60 hours are worked out by the game's own rules at a visit every 7 hours, and 75% of that is asked. After a rebuild an order can only get easier |
| Never a loss | Levels for one station cost at most half of what the order pays in supplies |
| Not a chore | Places refill 4, 20 and 60 hours after their last order came. Hurrying gains nothing, and an empty board is a fine board |
| Two kinds of pay | Supplies now (varying by a quarter either way) or goodwill, which is kept for good |
| A reason to play differently | A town's goodwill helps particular stations, shifts or prices, so which town you work for depends on how you play. Orders also ask for stations the advice passes over |
| Swap freely | One swap every eight hours, three saved up |

In the simulation supplies are ahead for the first two weeks, a mix has caught up by day 30, and goodwill or a mix is ahead by day 60 (`game/dev/pace_orders.gd`).

## For clans later (judgement)
An order is a town, a kind of work, an amount needed and an amount done. "Earn", "work shifts" and "make upgrades" add up across people, so a shared order is the same thing with everybody's amounts added and the need multiplied by the number of members. Each member could still choose their own pay, and goodwill could be the company's. Shared orders should keep having no deadline, and nobody's share should be shown as a shortfall.
