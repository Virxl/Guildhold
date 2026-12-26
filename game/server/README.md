# The clan server

Clans are shared between players, so one place has to keep the true copy. This server does that and nothing else: gold, gear and upgrades stay in each player's save.
It runs the same rules as the game (`guild/guild_state.gd`), as a Godot program without a window.

## Running it

On your own PC, from the game's folder:

    godot --headless --path . --script res://server/main.gd -- port=8420 data=user://clans
    godot --path . -- --clan-server=ws://127.0.0.1:8420

For a real server, `server/pack.sh <folder>` collects the few files it needs. Run `godot --headless --path <folder> --import` there once, then start it with `deploy/guildhold-clans.service`. It listens on 127.0.0.1 only. A web server such as Caddy stands in front of it and does the encryption: `reverse_proxy 127.0.0.1:8420`.
The game connects to the address in `guild/guild.json`, `"server"`. If that is empty, clans stay on the PC, as before.

## What it keeps

In the data folder: `clans/<id>.json`, one for each clan, and `players.json` with each player's id, name, clan and a hash of their key. Changes are written every five seconds.
- `accounts.json`: the accounts. The login name, when it was made and last used, which characters are in it, and hashes of the password, of the recovery code and of the devices that are logged in. No email and no address, and nothing a password could be read from.
- `saves/<login name>_<0 to 2>.json`: the last save of each character in an account, as text. `.bak` is the one before, `.gone` one that was deleted, until the next one in its place is. Written at once.
- `reports.jsonl`: what players have reported, one on each line, with the last 20 messages of that chat. `reports_done.txt`: the numbers of the closed ones. At 20 MB the file is put aside as `reports_1.jsonl` and so on, and the open ones go on in a new one. At most 300 new reports an hour are taken.
- `banned.txt`: one player id on each line. They are sent away.
- `filter.txt`: your own words for the word filter, besides those in `server/words.txt`. Numbers like 45s or 15hits are never taken for letters. One on each line: `word` is a word of its own, `word*` the beginning of one, `*word*` anywhere in one, `+word` is always allowed. It is read again every ten seconds. Spaces, dots, digits for letters, accents and repeated letters do not get around it. In messages, descriptions and notices the word becomes stars. A clan with such a name is refused, and a player with one is shown to others as "Player" and a number.
- `orders/`: the way for `admin.sh` to talk to the server.
- `stop`: create this file and the server saves everything and ends.
- `status.json`: how many are connected, and the number of the last report.

## Looking after it

`server/admin.sh` works while the server runs. Nothing has to be restarted, and no port is opened. On the server, log in and type:

    cd /opt/guildhold/server/server
    sudo ./admin.sh reports

1. `reports` lists the open reports. Each begins with its number.
2. `report 12` shows report 12 with the last messages of that chat, as the server had them. Deleted ones are marked.
3. Do something about it, if it needs it. `r12` means the player report 12 is about:
   - `silence r12 3`: they can write no messages for 3 days, and cannot change their clan's name, description or notice. `unsilence r12` ends it.
   - `rename r12 "New name"`: another name. It stays, whatever their game says. `rename r12` gives them back their own.
   - `rename-clan r12 "New name"`: the same for the clan. Its leader can change it again, so silence the leader too if that happens.
   - `ban r12`: they can no longer use online clans, and leave their clan; if they led it, an officer leads it now. What they had earned waits for them. A clan with nobody else in it stays, closed. `unban` ends it. Their own game goes on.
4. `done 12` closes the report.

Instead of `r12` a name or an id works too: `silence "Red Fox" 7`. Names with spaces need the quotes. `r` and a number always means the report, also if a player is called r12: use the id for them. If several players have the name, it lists their ids. `find fox` looks for players and clans.
If the data is somewhere else: `DATA=/some/folder ./admin.sh reports`.
Whoever is silenced sees for how long. Whoever is reported is never told.

## Who is who

Without an account a game makes up an id and a secret key for each character and keeps them in its save. The first to show an id owns it. Whoever loses the save loses the character, and its place in the clan.

With an account the login takes the place of the key: `server/accounts.gd`. The game turns the password into something else before it sends it, and the server does so once more with a salt of its own. After five wrong tries a login name has to wait 30 seconds between tries.
- A character is on one device at a time. When another one opens it, the server asks the first to save and let go. If it does not answer within four seconds it loses the character, and what it sends after that is refused.
- Each save has a number, and a save is only taken on top of the one the device has seen. If a character was played on two devices without a connection, the game asks which one to keep, and puts the other one aside as a file.
- A forgotten password: only the recovery code helps. There is no email address to send anything to. Do not reset a password because somebody asks for it: you cannot know who they are.
- With less than 2 GB left on the disk nobody can make an account or add a character. Everybody else goes on.
- Deleting an account, in the game under Settings, Game, Account, deletes its characters and takes them out of their clans at once. Backups of the server keep them until they are replaced.

## Rewards are paid once

A game says which rewards are in its save, and only then does the server let go of them. It remembers the last 200 of each player. The same chest, raid, clan task or purchase always has the same number, so it is known again even if the server had to go back a few seconds.
Games before 0.15 forget, when they leave a clan, what they have taken and not yet confirmed. The server then cannot know whether a reward has arrived. Losing a whole raid payment would be worse than paying it twice, so such a reward comes once more with the next clan. After that it is gone, however often somebody leaves and joins. At worst somebody with an old game gets a reward twice, never three times.

## Who is there and who plays

`seen` is when the game of a member was last connected, `played` when somebody last used it: a game says that it is idle after 15 minutes. Others may start a raid if no leader or officer has played for three days, and the size of a raid, of clan tasks and of the hall goes by who has played in that time. Games and clans from before that have no `played` count as playing while they are connected.

## What it cannot do

- Damage and donations are limited by the clan's rules (attacks per day, one supply at a time), but the server cannot see whether somebody really had the gold. Somebody who changes their game can help their own clan more than they should. They cannot change another clan.
- It limits what one connection may send, new players a minute and connections in total, but not connections from one address. If that is ever abused, limit it in front of the server.

## Messages

JSON over a WebSocket; from 900 bytes on gzipped. `hello {v, id, key, profile}` comes first and is answered with `hi`. After that `act {q, op, a}` for everything a member does, `create`, `join`, `ask`, `cancel`, `refuse`, `invite`, `report {kind, id, why}` and `find`. The server sends `re` (the answer to q), `clan` (the parts of the clan that changed), `none` (you have no clan), `mine` (your requests and invitations), `found` and `told`.
Since 0.15 `hello` says `level = 2`, and `hi` says in `can` what the server knows. Only such games get `you` (their name as others see it, and until when they are silenced) and `owed` (rewards of a clan they are no longer in), which they answer with `took {rolls}`. An older game gets those rewards with the mail of its next clan. For `muted`, `silenced` and `barred` an older game gets the nearest reason it has words for. A game talking to an older server hides the buttons that server does not know.
When it ends a connection, the reason is in the close frame: `version`, `key`, `banned`, `elsewhere`, `busy`, `too_fast` or `unknown`.

Tests: `dev/test_words.gd` (the word filter), `dev/test_online_*.gd`, `dev/onlineclick.tscn` (the Clan page with a mouse), `dev/load_online.gd` (many players at once).
