#!/bin/bash
# Puts what the clan server needs into a folder: server/pack.sh <folder>. Nothing of the game goes with it except the clan rules.
set -e; cd "$(dirname "$0")/.."; [ -n "$1" ] || { echo "which folder?"; exit 1; }
mkdir -p "$1/server" "$1/guild"; cp server/deploy/project.godot "$1/"; cp server/clan_server.gd server/main.gd server/word_filter.gd server/clan_admin.gd server/accounts.gd server/words.txt server/admin.sh "$1/server/"; cp guild/guild_state.gd guild/guild_link.gd guild/login.gd guild/guild.json "$1/guild/"
sed -i 's/\r$//' "$1/server/admin.sh"; chmod +x "$1/server/admin.sh"        # Windows may have put its own line ends in
