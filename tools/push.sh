#!/bin/bash
# push.sh — deploy the port to a ROCKNIX device (Flip 2 reference: root@192.168.1.145).
# Run from the source workspace (/mnt/4tb1/recomp/Asura): payload + extracted game
# data come from deploy/ and the working tree; the PortMaster-shape launcher and
# the idempotent ES gamelist merge come from pkg/.
# Usage: ./push.sh [user@host]
set -e
WS=$(cd "$(dirname "$0")/../.." && pwd)     # .../Asura
cd "$WS"
HOST="${1:-root@192.168.1.145}"
DST=/storage/roms/ports/asura

echo "== rsync payload (binary + libs + stub + assets + cover)"
rsync -a deploy/asura_wrath deploy/librexruntime.so deploy/librexgpu-mantra.so \
      deploy/libdxcompiler.so deploy/librenderdoc.so deploy/mantra_shadergen \
      deploy/assets deploy/README.txt deploy/cover.png "$HOST:$DST/"
scp -q pkg/gameinfo.xml "$HOST:$DST/gameinfo.xml"

echo "== rsync big files (game data + shader cache)"
rsync -a extracted/ "$HOST:$DST/extracted/"
rsync -a releases/mantra_shaders.mshc "$HOST:$DST/mantra_shaders.mshc"

echo "== launchers (ES top-level + in-port copy) + gamelist merge (idempotent)"
scp -q pkg/AsuraWrath.sh "$HOST:$DST/AsuraWrath.sh"
scp -q pkg/AsuraWrath.sh "$HOST:/storage/roms/ports/AsuraWrath.sh"
ssh "$HOST" "
  chmod +x $DST/asura_wrath $DST/AsuraWrath.sh /storage/roms/ports/AsuraWrath.sh
  mkdir -p $DST/data
  if ! grep -q AsuraWrath.sh /storage/roms/ports/gamelist.xml; then
    cp /storage/roms/ports/gamelist.xml /storage/roms/ports/gamelist.xml.bak-asura
    python3 - <<'EOF'
import re
gl = open('/storage/roms/ports/gamelist.xml').read()
gi = open('$DST/gameinfo.xml').read()
m = re.search(r'<game>.*?</game>', gi, re.S)
gl = gl.replace('</gameList>', '\n\t' + m.group(0) + '\n</gameList>')
open('/storage/roms/ports/gamelist.xml','w').write(gl)
print('gamelist: merged Asura entry')
EOF
  else
    echo 'gamelist: Asura entry already present'
  fi
"

echo "== verify"
ssh "$HOST" "ls -la $DST | head -18; ls -la /storage/roms/ports/AsuraWrath.sh; grep -c '<game>' /storage/roms/ports/gamelist.xml; df -h /storage | tail -1"
echo PUSH_DONE