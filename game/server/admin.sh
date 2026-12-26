#!/bin/bash
# For the owner of the guild server, while it runs: server/admin.sh <what> ...   Without anything it lists what there is. See server/README.md.
# It writes an order into the data folder and shows the answer. DATA=<folder> if the data is not in /var/lib/guildhold/clans.
DATA=${DATA:-/var/lib/guildhold/clans}
if [ $# = 0 ] || [ "$1" = help ] || [ "$1" = --help ]; then cat <<'H'
admin.sh reports                   the open reports (reports all: the closed ones too)
admin.sh report 12                 report 12 with the last messages of that chat
admin.sh done 12                   close report 12
admin.sh find <text>               players and guilds with this in their name, and their ids
admin.sh silence <player> <days>   can write no messages for so long
admin.sh unsilence <player>
admin.sh ban <player>              cannot use online guilds any more
admin.sh unban <player>
admin.sh rename <player> <name>    gives a player another name, which stays (without a name: their own again)
admin.sh rename-guild <guild> <name>
admin.sh status                    how many are there, and how many reports are open
<player> is a name, an id, or r12 for the one report 12 is about. Names with spaces go in quotes: "Red Fox".
H
	exit 0
fi
[ -d "$DATA/orders" ] || { echo "There is no $DATA/orders. Is DATA right, and has the server run since the update?"; exit 1; }
F="$DATA/orders/$(date +%s)-$$-$RANDOM"
for x in "$@"; do printf '%s\n' "${x//[$'\n\r']/ }"; done > "$F.tmp" 2>/dev/null && chmod 644 "$F.tmp" && mv "$F.tmp" "$F.do" || { echo "Cannot write to $DATA/orders. Try it with sudo."; exit 1; }
for i in $(seq 100); do
	if [ -f "$F.done" ]; then cat "$F.done"; rm -f "$F.done"; exit 0; fi
	sleep 0.1
done
rm -f "$F.do"; echo "No answer. Is the server running?"; exit 1
