#!/bin/bash
# Makes what a release needs: server/release.sh <Guildmoor.exe> <Guildmoor.x86_64> <version> <out folder>, with UPDATE_KEY=<our private key>.
# The Android app has to be in the out folder already, as Guildmoor-<version>-android-test.apk.
# Out come a zip for each system and guildmoor-windows.json, guildmoor-linux.json and guildmoor-android.json. All have to be on the release, or the games out there will not find it.
# Until 0.19 the game was called Guildhold. Those versions ask for update.json, update-linux.json and update-android.json and take only files with the old name.
# So 0.20 is made with BRIDGE=1, which adds everything a second time under the old name. Its three old lists are kept in server/old_lists and go with every later release:
# an old game first updates to 0.20 from there, and from then on like everybody else.
set -e; V=$3; OUT=$4; HERE=$(cd "$(dirname "$0")" && pwd); [ -f "$1" ] && [ -f "$2" ] && [ -n "$OUT" ] && [ -f "$OUT/Guildmoor-$V-android-test.apk" ] && [ -f "$UPDATE_KEY" ] || { echo "release.sh <windows program> <linux program> <version> <out>, with UPDATE_KEY and the Android app in <out>"; exit 1; }
[[ $V =~ ^[0-9]+(\.[0-9]+)+$ ]] || { echo "a version is numbers and dots"; exit 1; }
list() {        # <file> <sum of the program> <list>
	local S=$(stat -c %s "$OUT/$1") Z=$(sha256sum < "$OUT/$1" | cut -c1-64)
	local SIG=$(printf 'guildhold update\n%s\n%s\n%d\n%s\n%s\n' "$V" "$1" "$S" "$Z" "$2" | openssl dgst -sha256 -sign "$UPDATE_KEY" | base64 -w0)        # the old name stays in the signature
	printf '{"version": "%s", "file": "%s", "size": %d, "zip": "%s", "exe": "%s", "sig": "%s"}\n' "$V" "$1" "$S" "$Z" "$2" "$SIG" > "$OUT/$3"
}
one() {        # <program> <name in the zip> <zip> <list>
	python -I - "$(cygpath -m "$1")" "$(cygpath -m "$OUT")/$3" "$2" "$V" <<'P'
import sys,zipfile,struct,time
exe,out,name,v=sys.argv[1:]; b=open(exe,'rb').read(); k=b'application/config/version'; i=b.rfind(k)
at=i+len(k); size,kind,n=struct.unpack('<III',b[at:at+12]) if i>=0 else (0,0,0); says=b[at+12:at+12+n].decode('utf8','replace') if n<50 else '?'
if says!=v: sys.exit('%s says it is %r, not %s'%(name,says,v))        # otherwise every game would update for ever
z=zipfile.ZipInfo(name,time.localtime()[:6]); z.create_system=3; z.external_attr=0o100755<<16; z.compress_type=zipfile.ZIP_DEFLATED        # the mark that it is a program, for Linux
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as f: f.writestr(z,b)
P
	list "$3" "$(sha256sum < "$1" | cut -c1-64)" "$4"
}
rm -f "$OUT"/Guild*.zip "$OUT"/*.json "$OUT"/Guildhold-*; A=Guildmoor-$V-android-test.apk; X=$(sha256sum < "$OUT/$A" | cut -c1-64)
one "$1" Guildmoor.exe Guildmoor-$V-windows.zip guildmoor-windows.json; one "$2" Guildmoor.x86_64 Guildmoor-$V-linux.zip guildmoor-linux.json; list "$A" "$X" guildmoor-android.json
if [ -n "$BRIDGE" ]; then
	one "$1" Guildhold.exe Guildhold-$V-windows.zip update.json; one "$2" Guildhold.x86_64 Guildhold-$V-linux.zip update-linux.json
	cp "$OUT/$A" "$OUT/Guildhold-$V-android-test.apk"; list Guildhold-$V-android-test.apk "$X" update-android.json
else cp "$HERE"/old_lists/update*.json "$OUT/"; fi
ls -l "$OUT"
