#!/usr/bin/env bash
# 円柱版の全パーツをSTL出力 (要 OpenSCAD / 無料)。stl/main/ (本体) と stl/attachment/ (増設) に分けて出力
#   ./export_stl.sh            両方 / ./export_stl.sh main / ./export_stl.sh attachment
set -euo pipefail
cd "$(dirname "$0")"
declare -A SRC=([main]=cylinder.scad [attachment]=cyl_attachment.scad)
targets=("$@"); [ $# -eq 0 ] && targets=(main attachment)
for t in "${targets[@]}"; do
  f=${SRC[$t]}; mkdir -p "stl/$t"
  parts=$( (openscad -o /tmp/_probe_cyl.stl -D 'part="none"' "$f" 2>&1 || true) | grep 'PARTS:' | sed 's/.*PARTS://; s/[]["]//g; s/,/ /g')
  for p in $parts; do openscad -o "stl/$t/$p.stl" -D "part=\"$p\"" "$f"; done
done
echo "done: stl/"
