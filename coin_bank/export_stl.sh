#!/usr/bin/env bash
# 全パーツのSTLを ./stl に出力 (要 OpenSCAD: https://openscad.org / 無料)
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p stl
for p in housing drawer_1 drawer_5 drawer_10 drawer_50 drawer_100 drawer_500; do
  openscad -o "stl/$p.stl" -D "part=\"$p\"" coin_bank.scad
done
echo "done: stl/"
