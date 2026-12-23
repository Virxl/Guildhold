# The western: plan

The user's idea, 23 December 2026: everyone is a bandit, it looks like a western, and the clan plans group heists together on trains and the like. Until there are servers the gang is played by the computer. This branch (`western`) replaces the medieval setting. `playable` keeps the medieval version.

Working title: **Twelve Riders** (you and your gang of eleven). The save folder keeps its old name, so nobody loses a character.

## The rules
Version 0.3 put raids first and took away the weekly calendar, the job plan, favors and gold bars: see `RAIDS.md`. What follows is the story and the people, which stay.

## Tone
A story about thieves, told plainly. Targets are railroads, banks and mine owners. Nobody is shot. No slurs, no Native Americans as scenery, no mock accents.

## Names and terms (everybody uses exactly these)
The story: a railroad payroll was robbed and your gang was blamed for it. You didn't do it. Each raid takes something that belongs to the railroad or its friends, the town gets its money back, and you find one more piece of proof that the railroad robbed itself for the insurance. The man who did it is **Voss**, on the orders of **the Chairman**. Jobs, towns, lands and clues are in `content.json` under `weeks` and are final.

The gang, in this order (index 0 to 10; the order, `kind`, and all ids stay as they were):
| # | Name | Trade | Best at, then | Who they are |
|---|---|---|---|---|
| 0 | Ada Crane | Safecracker | 0, 4 | Plans things, calm, first to join. Learned locks from her aunt |
| 1 | Walt Pruitt | Wagon driver | 1, 4 | Practical, proud of his wheels |
| 2 | Silas Boone | Card player | 2, 3 | Early riser, dry |
| 3 | Nell Ortega | Moonshiner | 3, 0 | Up all night with the still |
| 4 | Otis Brandt | Gunsmith | 4, 0 | Works hard, says little |
| 5 | Kit Tully | Horse thief | 1, 2 | Young, quick, writes home to their mother |
| 6 | Delia Marsh | Fence | 3, 2 | Sells what the gang brings in. Careful, proud of good work |
| 7 | Ike Ransom | Stage robber | 1, 0 | Fifty-three, twenty years on this road |
| 8 | Mabel Rusk | Con artist | 2, 3 | Checks everything twice. Father hasn't spoken to her since she left |
| 9 | Rufus Eads | Telegraph man | 4, 2 | Older, bad knees, losing his hearing, training somebody |
| 10 | Asa Merritt | Powder man | 0, 1 | Never stayed anywhere long, last to join |

Kinds of work (`crew.json` kinds, 0 to 4): Safes and blasting [0, 4, 14, 16]; Riding and driving [1, 5, 11, 12, 19]; Cards and talk [2, 8, 13, 15]; Trading [3, 9, 17, 18]; Tools and machines [6, 7, 10].

The 20 businesses, in order: Strongbox, Wagon, Card table, Still, Smelter, Horse corral, Print shop, Gunsmith, Saloon, General store, Telegraph office, Cattle ranch, Freight yard, Hotel, Silver mine, Gambling hall, Oil well, Private bank, Land office, Railroad. (0 is a strongbox you click and a crowbar you upgrade. 6 prints false banknotes. 10 listens in for payroll shipments.)

You can have been: Gambler (emblem `spade`), Rustler (`horseshoe`), Prospector (`pick`), Bounty hunter (`star`), Ranch hand (`rope`), Barkeeper (`bottle`).

| Was | Is |
|---|---|
| supplies | cash, written $1.2k where it is an amount |
| yard | hideout |
| station | business |
| company, crew | the gang; a worker is a gang member |
| build / upgrade a station | open / upgrade a business |
| shift, Work a shift | raid, Go on a raid |
| tower, light the tower | the job, pull the job |
| walls, gate, beacon (keys stay) | Scouting, Gear, Getaway |
| grade 1 to 10 | how ready the gang is, 1 to 10 |
| Towers / the lit road | Past jobs |
| marks | gold bars |
| rebuild the yard | move the hideout (the law is getting close) |
| orders, goodwill | favors, trust |
| apprentices | recruits |

Title: Twelve Riders. American spelling. Wording: plain, direct, what a real person would say. Short sentences. No poetic lines, no puns, no "yeehaw", no mock accent, no swearing. Labels say what they do. Nobody is killed. Keep every text about as long as the one it replaces, because the boxes are sized for that.
