# Steam store page

Text for Steamworks, and what the owner has to do. Everything here was written without a Steamworks account and without opening Steam's pages. **[check]** means: look at Steam's current pages before relying on it.

## Short description (282 characters, Steam allows 300 [check])

> Build a medieval town, craft equipment and join a guild of real players. Each week the guild gathers supplies and fights a big raid boss together. The town keeps earning while you are away. Free to play, with nothing to buy in the game. Runs in a window or as a strip on your desktop.

## Long description

**Guildmoor is an idle game about a small town and a guild.** You earn gold, open businesses and make your character stronger. With your guild you take on one large raid a week. Every guild member is a real player. There are no computer players in guilds.

**Your town**
- Open twenty businesses, from a farm and a bakery to a gold mine and a royal mint, and level them up. Each one changes its look as it grows.
- The town earns gold while the game is closed, for up to a week. After the first day away it earns less per hour.
- Do quests for gold and crafting materials.
- Prestige: start the town over and earn several times as much for good. There are eight ranks.

**Your guild**
- Create a guild or join one, with a banner, ranks, a message for members and a chat.
- Donate to the guild hall. Its buildings help every member for good.
- Finish guild tasks for bonuses and fill the weekly chest.
- A guild can have up to 20 members. A guild of one works too, and its raids and tasks are sized for one.

**Raids**
- The guild picks one of twelve bosses and gathers Food, Potions and Shields over a few days.
- Then everybody attacks the same boss. You save up to ten attacks, and one comes back every ten minutes.
- A raid that isn't finished in its week goes on. There is no way to lose it.

**Your character**
- Choose Ranger, Mage or Knight, and change at any time.
- Craft weapons, helmets, armor and boots in eight tiers. The best ones need materials from raid bosses.
- Collect twelve pets, and fill a collection log that shows where everything comes from.
- 35 achievements.

**Good to know**
- The game is free. It has no shop for real money, no ads and no paid random items.
- You can play without a connection. Guilds of other players and the chat need one.
- Guilds run on our own server. It keeps your character's name, look and strength, and what you do and write in your guild.
- The game is in English.
- Sound, animations, screen shake, frame rate and text size can be changed in the settings.

## Features to tick in Steamworks

| Feature | Tick it? |
|---|---|
| Single-player | Yes. Everything but other people's guilds works alone and offline. |
| Online co-op | Yes. Raids and guild tasks are shared, but members attack on their own and not in one live match. If Steam's definition needs a live session, tick "MMO" or neither [check]. |
| Steam Achievements | Only once they are entered in Steamworks and tested with the real Steam. |
| Steam Cloud | Only once it is set up and tested on two PCs: see CLOUD.md. |
| In-app purchases | No. |
| Controller support | No. Mouse, with a few keys. |
| Steam Deck | Not tested. Make no claim. |
| Trading cards, Workshop, leaderboards | No, the game has none. |

## Tags

Best first: Idler, Clicker, Free to Play, Medieval, Fantasy, Co-op, Online Co-Op, Multiplayer, 2D, Casual, Crafting, Building, Collectathon, Singleplayer, Relaxing, Indie. Steam only takes tags from its own list [check].

Genre: Casual, Indie, Free to Play. Not "RPG" or "MMO" as main genre: people would expect another game.

## System requirements

| | Minimum | Where it comes from |
|---|---|---|
| Windows | 64-bit Windows 10 | The build is 64-bit only. Windows 11 is where it was tested. Windows 10 is an estimate. |
| Linux | 64-bit, a current distribution | Estimate |
| Processor | Dual core, 2 GHz | Estimate. Measured: about 0.45 of one core on a Ryzen 5 3500X, averaged over two hours of version 0.14 |
| Memory | 4 GB | Estimate with room for the system. Measured: 540 MB in use by version 0.14 after two hours |
| Graphics | OpenGL 3.3, integrated graphics | OpenGL 3.3 is what the engine's Compatibility renderer needs [check against Godot 4.8]. That integrated graphics are fast enough is an estimate: test it on a laptop. Developed on an RTX 3060 |
| Storage | 200 MB | Measured: the Windows program is 117 MB. The rest is for saves and caches |
| Network | Only for guilds and chat | Fact |

"Recommended" can be left empty, or be the same with 8 GB of memory (estimate).

Before the release, measure once on a weak laptop with integrated graphics and correct this table.

## Content survey

| Question | Answer |
|---|---|
| Do players meet other players? | Yes. A guild has a text chat, and members choose their name, the guild's name, its description and its message. No voice, pictures or private messages. |
| How is chat kept in order? | Version 0.15 adds reports with a reason, blocking a player, muting and deleting messages by guild leaders and officers, and a word filter on the server. Check that they are in the build before answering. Somebody has to read the reports. |
| Purchases | None. |
| Gambling, or random items for money | None. See below. |
| Violence | Mild. Simple drawn figures fight monsters. No blood or gore. |
| Sexual content, nudity, drugs | None. One of the twenty businesses is an inn. If the survey asks about alcohol, say that an inn can be seen in the town and that nobody drinks as part of the game. |
| Personal data | No account is needed. The guild server keeps a random player id, the character's name, look and strength, and what is done and written in the guild. Whoever makes an account, to play the same characters on several devices, also gives a login name and a password; the server keeps the name, a hash of the password and the saves of the characters. No email. An account can be deleted in the game. A privacy policy page is needed [check]. |
| AI-generated content | **Yes, say so.** The pictures are drawn by the game's own code, and no image generator was used. That code, the texts, the music and the sounds were made with AI tools (RELEASE.md). Nothing is generated while the game runs. |

Suggested text for the AI question: "The game's code, texts, music and sound effects were made with the help of AI tools. All pictures are drawn by the game's own code. No image generator was used. Nothing is generated by AI while you play."

**Chance in the game, checked in the files:** lucky clicks, rare finds from quests and from the treasure chest, rings and amulets from raid bosses, some pets, critical hits, and the choice of guild tasks. All are free. Nothing can be bought with real money: the game has no payment code, and guild coins, the currency of the guild shop, are only earned by playing. The guild shop sells fixed things, not random ones. Every rare find comes for certain after a number of tries that the game shows.

## What only the owner can do

Nobody else can do these for you: they need your identity, your bank details or your signature.

1. **Name check.** Search for "Guildmoor" on Steam, in a search engine, and in the trademark registers of the EU and the USA. Do this first, as a change of name later touches every picture.
2. **Create the Steamworks account** at partner.steamgames.com, as a person or a company. The name you enter must be your legal name, the same as on the bank account.
3. **Sign the agreements** and pay the app fee. It was 100 US dollars per game, and paid back only after a certain amount of sales, which a free game without purchases will not reach [check].
4. **Tax and bank forms.** They are asked for even if the game is free [check]. Verification can take from days to weeks.
5. **Waiting time.** There has been a wait of 30 days between paying the fee and the first release [check].
6. **Create the app** as a free game. Pick "free" at the start: changing between free and paid later is not simple [check]. You get an app ID and depot IDs.
7. **Tell us the app ID.** It goes into `game/project.godot`, `[steam]`, `app_id`. It is not a secret. Passwords and Steam Guard codes are: never put them in a file or a chat.
8. **Fill in the store page** with the text above and the pictures in `steam/`. Compare their sizes with Steam's current list [check]. A trailer is still needed.
9. **Privacy policy and a support address.** Both are needed for a game with a server and a chat [check]. Use an address you don't mind being public.
10. **Answer the content survey** with the table above. You sign for it, so read each answer.
11. **Put up "Coming soon"** once the page is approved. It has had to be up for at least two weeks before release [check]. Reviews of the page took about 3 to 5 working days [check].
12. **Enter the achievements** and upload their pictures: see ACHIEVEMENTS.md.
13. **Set up Steam Cloud**: see CLOUD.md.
14. **Upload the build**: see BUILD.md. You sign in to the upload tool yourself.
15. **Send the build for review** at least a week before the date you want [check].
16. **Test it yourself from Steam** on two PCs: start, guild, an achievement, cloud save. Then press "Release".

## Before the release, in the game

- The connection to Steam has only been tested against a stand-in. It needs a day of testing with the real app ID.
- The player's copy from GitHub and the one from Steam use the same save folder on a PC. That is intended: a player can change over and keeps everything. Only one can be open at a time.
- Both must be the same version, or the guild server may turn one of them away. Release both on the same day.
