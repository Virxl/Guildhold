#!/bin/bash
# Makes what a release needs: server/release.sh <Guildhold.exe> <Guildhold.x86_64> <version> <out folder>, with UPDATE_KEY=<our private key>.
# The Android app has to be in the out folder already, as Guildhold-<version>-android-test.apk.
# Out come a zip for each system, update.json (Windows), update-linux.json and update-android.json. All have to be on the release, or the games out there will not find it.
# The app of version 0.18 still reads update.json and opens the .apk by its name, so that name must stay (see apk() in updater.gd).
set -e; V=$3; OUT=$4; [ -f "$1" ] && [ -f "$2" ] && [ -n "$OUT" ] && [ -f "$OUT/Guildhold-$V-android-test.apk" ] && [ -f "$UPDATE_KEY" ] || { echo "release.sh <windows program> <linux program> <version> <out>, with UPDATE_KEY"; exit 1; }
[[ $V =~ ^[0-9]+(\.[0-9]+)+$ ]] || { echo "a version is numbers and dots"; exit 1; }
one() {        # <program> <name in the zip> <system> <list>
	local F=Guildhold-$V-$3.zip
	python -I - "$(cygpath -m "$1")" "$(cygpath -m "$OUT")/$F" "$2" "$V" <<'P'
import sys,zipfile,struct,time
exe,out,name,v=sys.argv[1:]; b=open(exe,'rb').read(); k=b'application/config/version'; i=b.rfind(k)
at=i+len(k); size,kind,n=struct.unpack('<III',b[at:at+12]) if i>=0 else (0,0,0); says=b[at+12:at+12+n].decode('utf8','replace') if n<50 else '?'
if says!=v: sys.exit('%s says it is %r, not %s'%(name,says,v))        # otherwise every game would update for ever
z=zipfile.ZipInfo(name,time.localtime()[:6]); z.create_system=3; z.external_attr=0o100755<<16; z.compress_type=zipfile.ZIP_DEFLATED        # the mark that it is a program, for Linux
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as f: f.writestr(z,b)
P
	local Z=$(sha256sum < "$OUT/$F" | cut -c1-64) X=$(sha256sum < "$1" | cut -c1-64) S=$(stat -c %s "$OUT/$F")
	local SIG=$(printf 'guildhold update\n%s\n%s\n%d\n%s\n%s\n' "$V" "$F" "$S" "$Z" "$X" | openssl dgst -sha256 -sign "$UPDATE_KEY" | base64 -w0)
	printf '{"version": "%s", "file": "%s", "size": %d, "zip": "%s", "exe": "%s", "sig": "%s"}\n' "$V" "$F" "$S" "$Z" "$X" "$SIG" > "$OUT/$4"
}
mkdir -p "$OUT"; rm -f "$OUT"/Guildhold-*.zip "$OUT"/update*.json; one "$1" Guildhold.exe windows update.json; one "$2" Guildhold.x86_64 linux update-linux.json
A=Guildhold-$V-android-test.apk; S=$(stat -c %s "$OUT/$A"); X=$(sha256sum < "$OUT/$A" | cut -c1-64); SIG=$(printf 'guildhold update\n%s\n%s\n%d\n%s\n%s\n' "$V" "$A" "$S" "$X" "$X" | openssl dgst -sha256 -sign "$UPDATE_KEY" | base64 -w0)
printf '{"version": "%s", "file": "%s", "size": %d, "zip": "%s", "exe": "%s", "sig": "%s"}\n' "$V" "$A" "$S" "$X" "$X" "$SIG" > "$OUT/update-android.json"; ls -l "$OUT"
