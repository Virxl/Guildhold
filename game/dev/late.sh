#!/bin/bash
# All six players of late.gd: bash dev/late.sh <helper> <folder for the answers> [days]
# Three months take about a minute for each on a free PC and up to four when it is busy. It takes a free place among the four Godots of the helpers and keeps it until it is done.
O=$2; Y=${3:-90}; mkdir -p "$O"
source <(sed -n '1,/^run()/p' /e/twelve-fires-tools/w8.sh | sed 's/^N=.*/N='$1'; D=\/e\/outlaws-w8\/$N\/game; T=\/e\/twelve-fires-tools; G=$T\/godot\/Godot_v4.8-stable_win64_console.exe; cd $D/')
for w in active normal light; do for m in 1 5; do (
	A=$T/appdata-w8-$N-l$w$m; mkdir -p $A; slot; ( while [ -d $S ]; do touch $S; sleep 30; done ) & P=$!
	APPDATA=E:/${A#/e/} timeout 420 nice -n 15 $G --path . --headless --script res://dev/late.gd -- $w $m $Y > "$O/$w$m.txt" 2>&1; kill $P; rmdir $S 2>/dev/null ) & done; done; wait; cat "$O"/*.txt | grep -v "^Godot\|^$"
