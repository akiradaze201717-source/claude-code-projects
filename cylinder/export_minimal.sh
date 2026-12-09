#!/usr/bin/env bash
# 小型の最小構成(らせん+中央円柱+受け皿)を stl_minimal/ に出力。 要 OpenSCAD
#   幅が狭まる方式: 外壁の内半径56 / 入口レール幅32(円柱と接続する長さ18°)    穴方式: 59 / 33 (穴が深いので少し大きい)
set -euo pipefail
cd "$(dirname "$0")"; mkdir -p stl_minimal
openscad -D R_o=56 -D W_start=32 -D W_plat=18 -o stl_minimal/spiral_min_narrow.stl spiral_min.scad
openscad -D 'sorter="holes"' -D R_o=46 -D W_start=31 -D top_h=8 -D hole_taper=true -o stl_minimal/spiral_min_holes.stl spiral_min.scad
echo done
