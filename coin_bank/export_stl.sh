#!/usr/bin/env bash
# 全パーツのSTLを ./stl に出力 (要 OpenSCAD: https://openscad.org / 無料)
# coins リストを増減しても、引き出し・リングのファイルは自動で追従します。
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p stl
parts=$( (openscad -o /tmp/_probe.stl -D 'part="none"' coin_bank.scad 2>&1 || true) | grep 'PARTS:' | sed 's/.*PARTS://; s/[]["]//g; s/,/ /g')
for p in $parts; do
  openscad -o "stl/$p.stl" -D "part=\"$p\"" coin_bank.scad
done
echo "done: stl/"
