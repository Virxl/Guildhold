# Something to do while you watch, and coming back

What small events in idle games do well and badly, and what Twelve Fires takes from it. Goes with `game/play/events.gd`. **[S]** is from a source, **[J]** is my own judgement.

## What works, and where
- **Cookie Clicker's golden cookie.** Appears every 5 to 15 minutes at first and stays 13 seconds. The two common results are a lump sum (at most 15 minutes of income) and seven times the income for 77 seconds **[S1]**. Players name it as the main reason to stay active, and some like a middle way: leave it in the background, listen for the chime, click, go back to work **[S2, S3]**.
- **Egg, Inc.** A drone that drops money when you catch it, and one button to hold instead of tapping. A reviewer enjoyed both; a user complaint is that a tap on a drone can hit the building behind it **[S4]**.
- **Idle Slayer.** Boxes and bonus stages break up the running. Those who like them like what they pay **[S5]**.
- **Coming back.** Timers of different length let people with different habits each find something ready, and leaving should cost little **[S6]**.

## What goes wrong
- **Strong effects that multiply each other.** Players work out that a few seconds of clicking under two golden cookies is worth dozens of hours of production. One calls the game "NOT idle friendly" without mods; others use click macros and auto-clickers **[S2, S3]**.
- **Watching the clock.** 13 seconds is short enough that you have to be looking. Cookie Clicker has a switch that turns golden cookies off for people who want to idle **[S3 and search results for its forum; I did not open the wiki page of the switch]**.
- **Interruptions.** Idle Slayer players call bonus stages a waste of two minutes and want to block them; an option to do so was removed and is missed **[S5]**.
- **Hands.** In a comment on a Clicker Heroes review a reader says it isn't worth the strain on the hands **[S7]**. Similar remarks turned up in search results for small itch.io games. I found no figures on how common this is.
- **Rerolling.** In Kittens Game, pausing and resuming gave a new rare event each time until it was fixed **[S8, read in the search result only]**.

## What we do **[J]**
| Lesson | In the game |
|---|---|
| Nobody should have to be quick | They wait two and a half minutes. The clock stops while you are not there, on Sunday, and while one of the crew wants to speak. The gap counts from arrival, so quick hands earn nothing extra |
| No combinations | Boosts are paid out as supplies, not as a factor. Shifts and time away can't be multiplied by them, and two never run at once |
| One click, or one choice | Five kinds take a single click. Three ask you to choose, with both numbers shown: now or more over eight minutes, now or at your next return, spend now to get more back |
| Don't keep people in front of the screen | Six at the normal pace each day, about eight minutes apart, then half as often |
| Nothing pops up | They come along the road and stand by the tower. Ignore them and they leave |
| Missing is not losing | Return after an hour or more and one cart waits. It carries a minute of supplies for each hour away, twelve at most. Left standing, it keeps its load for next time |
| No reroll | What is here, how long it stays and what comes next are all saved |
| No luck in the reward | What you get is written at the pointer before you click |

**Left out:** the strip view has no events. It is 224 pixels high, meant for the edge of your eye, and a sign there would be exactly the nagging described above. The cart still waits when you open the window.

**Later, with clans:** "needs a hand" and "borrow a wheel" would work between real players: one asks, another helps when they next look in, and both are paid. "Leave it for another day" is already that pattern with nobody at the other end.

## Measured (`dev/sim_events.gd`)
| | |
|---|---|
| Income while the game is open, at the normal pace (the first six a day) | +16% always taking the first choice, +14% the second |
| The same in one very long sitting (40 hours) | +8.5% |
| First half hour | 3 events; 55 things bought instead of 54; as far as without them about a minute earlier (3.6%) |
| Two visits of 5 minutes a day | 1 event a visit, 3.8% more supplies |
| Three visits of 30 minutes | 9 a day, 3.6% |
| One sitting of 3 hours | 15 a day, 4.7% |
| At once, or a hundred seconds late | within 3% of each other |

Lifetime supplies, in powers of ten ahead of somebody who ignores them all: day 7 between -0.09 and 0.32, day 30 between 0.01 and 0.09. The day 7 figure is mostly the luck of when a rebuild falls, so read the shares above instead.

## Sources
- S1 https://cookieclicker.wiki.gg/wiki/Golden_Cookie
- S2 https://steamcommunity.com/app/1454400/discussions/0/3205995441650905609
- S3 https://steamcommunity.com/app/1454400/discussions/0/3488626756866585923
- S4 https://m-s-y.com/en/app/review/egg-inc/
- S5 https://steamcommunity.com/app/1353300/discussions/0/7264963821760958952
- S6 https://ericguan.substack.com/p/idle-game-design-principles
- S7 https://www.honestgamers.com/13312/pc/clicker-heroes/review.html
- S8 https://bitbucket.org/bloodrizer/kitten-game/issues/69/exploit-after-receiving-a-rare
