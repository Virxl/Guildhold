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

In the data folder: `clans/<id>.json`, one for each clan, and `players.json` with each player's id, name, clan and a hash of their key. No email, no password, no address. Changes are written every five seconds.
- `banned.txt`: one player id on each line. They are sent away.
- `filter.txt`: one word on each line. It is replaced with stars in names, messages and notices.
- `stop`: create this file and the server saves everything and ends.
- `status.json`: how many are connected.

## Who is who

There is no sign-up. A game makes up an id and a secret key for each character and keeps them in its save. The first to show an id owns it. Whoever loses the save loses the character, and its place in the clan.

## What it cannot do

- Damage and donations are limited by the clan's rules (attacks per day, one supply at a time), but the server cannot see whether somebody really had the gold. Somebody who changes their game can help their own clan more than they should. They cannot change another clan.
- It limits what one connection may send, new players a minute and connections in total, but not connections from one address. If that is ever abused, limit it in front of the server.

## Messages

JSON over a WebSocket; from 900 bytes on gzipped. `hello {v, id, key, profile}` comes first and is answered with `hi`. After that `act {q, op, a}` for everything a member does, `create`, `join`, `ask`, `cancel`, `refuse`, `invite` and `find`. The server sends `re` (the answer to q), `clan` (the parts of the clan that changed), `none` (you have no clan), `mine` (your requests and invitations), `found` and `told`. When it ends a connection, the reason is in the close frame: `version`, `key`, `banned`, `elsewhere`, `busy`, `too_fast` or `unknown`.

Tests: `dev/test_online_*.gd`, `dev/onlineclick.tscn` (the Clan page with a mouse), `dev/load_online.gd` (many players at once).
