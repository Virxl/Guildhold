#!/bin/bash
# Makes what a release needs: server/release.sh <Guildhold.exe> <version> <out folder>, with UPDATE_KEY=<our private key>.
# Out come Guildhold-<version>-windows.zip and update.json. Both have to be on the release, or the games out there will not find it.
set -e; EXE=$1; V=$2; OUT=$3; [ -f "$EXE" ] && [ -n "$OUT" ] && [ -f "$UPDATE_KEY" ] || { echo "release.sh <exe> <version> <out>, with UPDATE_KEY"; exit 1; }
[[ $V =~ ^[0-9]+(\.[0-9]+)+$ ]] || { echo "a version is numbers and dots"; exit 1; }
IN=$(powershell.exe -NoProfile -Command "(Get-Item '$(cygpath -w "$EXE")').VersionInfo.ProductVersion" | tr -d '\r\n '); [[ $IN == "$V" || $IN == "$V".0* ]] || { echo "the program says it is $IN, not $V"; exit 1; }        # otherwise every game would update for ever
mkdir -p "$OUT"; F=Guildhold-$V-windows.zip; rm -f "$OUT/$F" "$OUT/update.json"
python -I - "$(cygpath -m "$EXE")" "$(cygpath -m "$OUT")/$F" <<'P'
import sys,zipfile
with zipfile.ZipFile(sys.argv[2],'w',zipfile.ZIP_DEFLATED,compresslevel=9) as z: z.write(sys.argv[1],'Guildhold.exe')
P
Z=$(sha256sum < "$OUT/$F" | cut -c1-64); X=$(sha256sum < "$EXE" | cut -c1-64); S=$(stat -c %s "$OUT/$F")
SIG=$(printf 'guildhold update\n%s\n%s\n%d\n%s\n%s\n' "$V" "$F" "$S" "$Z" "$X" | openssl dgst -sha256 -sign "$UPDATE_KEY" | base64 -w0)
printf '{"version": "%s", "file": "%s", "size": %d, "zip": "%s", "exe": "%s", "sig": "%s"}\n' "$V" "$F" "$S" "$Z" "$X" "$SIG" > "$OUT/update.json"; ls -l "$OUT"
