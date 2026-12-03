#!/usr/bin/env bash
# 全パーツのSTLを ./stl に出力 (要 OpenSCAD: https://openscad.org / 無料)
# coins リストを増減しても、引き出しのファイルは自動で追従します。
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p stl
drawers=$(openscad -o /dev/null -D 'part="none"' coin_bank.scad 2>&1 | grep -o 'DRAWERS:[^"]*' | sed 's/DRAWERS:\[//; s/\]//; s/[",]/ /g')
for p in housing stand test_strip $drawers; do
  openscad -o "stl/$p.stl" -D "part=\"$p\"" coin_bank.scad
done
echo "done: stl/"
