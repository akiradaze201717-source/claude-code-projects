#!/usr/bin/env bash
# 全パーツのSTLを出力 (要 OpenSCAD: https://openscad.org / 無料)
#   stl/main/       : 本体(標準セット)  <- coin_bank.scad
#   stl/attachment/ : 増設(継ぎ足し段・延長リング) <- attachment.scad
# 増設だけ出したいとき: ./export_stl.sh attachment   / 本体だけ: ./export_stl.sh main
set -euo pipefail
cd "$(dirname "$0")"
declare -A SRC=([main]=coin_bank.scad [attachment]=attachment.scad)
targets=("${@:-main attachment}")
[ $# -eq 0 ] && targets=(main attachment)
for t in "${targets[@]}"; do
  f=${SRC[$t]}; mkdir -p "stl/$t"
  parts=$( (openscad -o /tmp/_probe.stl -D 'part="none"' "$f" 2>&1 || true) | grep 'PARTS:' | sed 's/.*PARTS://; s/[]["]//g; s/,/ /g')
  for p in $parts; do
    openscad -o "stl/$t/$p.stl" -D "part=\"$p\"" "$f"
  done
done
echo "done: stl/"
