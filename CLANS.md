> **Since 0.17 the word on screen is guild again, not clan.** Everything else here still holds. In the code, the files and what the game and the server say to each other, "clan" stays, so that older games can go on playing.

# Version 0.7: no team, clans at the center (read this first, it wins over everything below)
The team of computer players goes, and a real clan system takes its place.
- The eleven named people are gone: no Team page, nobody joins, nobody talks, no stories, no figures at work in town. You are one character. The only other people are real players: the members of your clan.
- The word everywhere on screen is **clan** (clan hall, clan level, clan goals), never guild, team, crew or gang. In code the names stay (`Guild`, `guild_state.gd`, page kind `company`).
- No server yet: with one member everything works and looks finished, and what needs other players says so plainly in one line. Never invent members, clans or messages.
- A clan is the center of the game, as in Shop Titans: find or create one, chat, ranks, contributions, a hall everybody donates to, shared goals, raids.
- Pictures of raids show you and the clan members who take part, with their own looks, nobody else.
- The dock: Upgrades, Clan, Raid, Equipment, Goals. Your class and title are changed from your face in the top bar.
- Library (was: the team learns faster): quests bring more materials.
- Raids are big projects of about a week, with smaller clan tasks in between that give bonuses:
  - **The raid is the clan's project of the week.** One can be started each week (from Monday 00:00 UTC); one that is not finished goes on, nothing is lost. The first raid of a clan is short and does not count for the week. Gathering takes two to three days and the fight about three, for one member who plays a few times a day; everything grows with the number of members.
  - A win pays a week's work: gold, a lot of the boss's own material, and from the late bosses a ring or amulet (even chance, certain on the second win).
  - **Clan tasks**: three at a time, twenty minutes to an hour each. A finished one pays everybody who helped and gives the clan a bonus shown beforehand: raid supplies, raid damage, attacks, or more income for an hour. The small tasks help the big raid.
  - **Weekly chest**: finished tasks and the raid fill it in three steps.
- Whoever had the team in an older save keeps its income bonus and its raid points (`play/crew.gd` only holds those).

# Version 0.6: shared guilds, raids together, equipment, collection log, one screen
What this version is for:
- Raids are something a clan works toward together, as in Shop Titans, without stars or level completions. No computer players in clans. The clan system is built for multiplayer but stays offline for now, and members reach shared goals by contributing.
- Craftable equipment to wear in raids, and a collection log with exclusive rewards; the harder pages give a lasting bonus. The highest tiers come only from bosses.
- One screen, with icons that open the menus, and as much quality of life as possible.
Earlier wishes that still hold: relatively serious; very visually pleasing; little clutter; a really nice UI; upgrades in a grid like Melvor; plain realistic wording (no poetic, cute or joking lines); conventional menus; simple little characters with stickman faces; not overwhelming; somebody who hardly plays games sees at once what to do; raids are what you work towards; upgrades feel like upgrades. Never encourage leaving the game. No servers, nothing online yet, nothing to pay for. This file replaces what GUILD.md says about raids, stars, members, the hall and prestige.

## How it is built
- `guild/guild_state.gd`: one guild and all its rules, with no link to the rest of the game. Changes only through `act(who, op, args, now)`. A server can run this file as it is. `guild/guild.json`: its numbers and every word about guilds and raids (`ui`, `raid`, `log`, `why`, `supplies`, `crests`, `goals`).
- `guild/guild_link.gd`: how the game reaches a guild. `local_guild.gd` keeps it on this PC today. An online link replaces it later; nothing else changes.
- `play/guild.gd` (`Guild`), `play/raid.gd` (`Raid`), `play/hall.gd` (`Hall`): your side of it. Pages call these, never GuildState.act.
- The only real member is the player. **Never invent members.** Pages must still work with 20 members and all ranks: test with extra members put into `link.guild` in a dev script.
- A `Feature` (`play/feature.gd`) is one part of the game with its own save. Its factors (`rate_factor`, `price_factor`, `shift_factor`, `click_factor`, `learn_factor`, `raid_points(bar)`) change the economy; call `game.boosts()` after a change of the first three. `raided(e)` tells it that a boss fell; `e.roll` seeds what is found.
- The screen sends commands with `panels.wants.emit(what, arg)`; `main.gd _do` carries them out: `found [name, colour, crest]`, `guild [op, args]`, `donate k`, `guild_collect`, `raid_start n`, `supply b`, `attack`, `train [bar, many]`, `page id`, `sound name`. `main.struck(out)` fires after each attack.
- Pages (`Panels.PAGES`): yard (Upgrades), raid, gear (Equipment), company (Guild), team, goals, settings. `Feature.panel(where, box, panels)` fills a page; `Feature.mark(where)` puts a dot on its icon.

## Words
Team = the eleven people who work in your town and come along to raids (they were "guild members"; never call them that). Guild = real players only. Raid strengths (bars 0, 1, 2): Attack, Magic, Defense. Supplies: Food, Potions, Shields. Equipment = what you wear. Collection log. Trophy = the +8% income from the first win over a boss. No stars anywhere.

## Raids
Leader or officer picks a boss the guild's level has opened. Step 1: the guild gathers three supplies (gold, or quests by themselves; your own class brings 2). Step 2: everybody attacks one shared health bar. 10 attacks saved up, one back every 10 minutes. Gold at 75, 50 and 25% health and most at the end, for everybody who helped. Any boss can be fought again. No timer to lose against.

## Prestige
Asks for gold earned in all (`Rules.RANK_GOLD`). `game.prestige_share()` for a bar.

## Equipment (`play/armory.gd`, id "armory")
Six places: weapon, helmet, armor, boots, ring, amulet. Crafted from materials and gold. Materials come from quests (common), and every boss drops its own. Tiers 1–5 are crafted from common materials (some with a little boss material from tier 3). **Tiers 6–8 need boss materials, so only raids give them**; rings and amulets of those tiers drop whole from bosses, rarely, with a guarantee after enough wins. Weapon, helmet, armor, boots add points to Attack, Magic, Defense; rings and amulets add points or a town bonus (income, quests, clicks). A full set adds to each strength, tier by tier, about 3, 6, 10, 15, 21, 30, 40, 52.
Interface for others: `owned(id) -> bool`, `items() -> Array` of `{id, name, slot, tier, boss}` (boss -1 if none), `worn_id(slot)`, `found_material(id) -> bool`, `materials() -> Array` of `{id, name, boss}`, signal `got(id)`.

## Collection log (`play/collection.gd`, id "collection")
Pages of things to find or do: each boss beaten, everything each boss drops, every crafted set, rare finds from quests and from the chest, businesses, the guild. An easy page gives something exclusive to wear or show (a title, a cloak colour, a hat). A hard page gives a lasting bonus (income, quests, clicks, raid strength). Always visible: what is missing and where it comes from. Shown as a second tab of Goals.

## One screen
The town fills the window and never goes away. A slim bar on top: who you are, gold, income, rank. A dock of icons opens each menu as a window over the town, closed with X, Esc, the same icon or a click outside. The current raid and the next step stay visible. The chest stays clickable.
