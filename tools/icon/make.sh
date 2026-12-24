# make.sh <godot> <work folder>: icon.svg and icon_small.svg into game/icon.png and game/icon.ico
cd "$(dirname "$0")"; W=$(cygpath -m "$2"); "$1" --headless --path "$W" --script "$(cygpath -m "$PWD")/render.gd" -- "$(cygpath -m "$PWD")" "$W" 2>&1 | grep -E "ERROR|^[0-9]"
python - "$W" ../../game <<'P'
import sys,struct
w,g=sys.argv[1:]; Z=[16,20,24,32,40,48,64,96,128,256]; D=[open(f'{w}/{z}.png','rb').read() for z in Z]; o=6+16*len(Z); h=struct.pack('<3H',0,1,len(Z)); b=b''
for z,d in zip(Z,D): h+=struct.pack('<4B2H2I',z%256,z%256,0,0,1,32,len(d),o+len(b)); b+=d
open(g+'/icon.ico','wb').write(h+b); open(g+'/icon.png','wb').write(open(f'{w}/256.png','rb').read())
P
