#!/usr/bin/env bash
# 小型の最小構成(らせん+中央円柱+受け皿)を stl_minimal/ に出力。 要 OpenSCAD
#   使い方:  ./export_minimal.sh                         (標準の寸法)
#            RAMP=20 ./export_minimal.sh                 (らせんの傾きを20°にする)
#            RAMP=20 BETA=6 ./export_minimal.sh          (横の傾きも6°にする)
#   調整できる値(環境変数。指定しなければ標準):
#     RAMP  らせんの傾き(°)  標準24 … 大きいほど急で硬貨が滑りやすいが高くなる(20°で約138mm / 28°で約182mm、穴方式)。小さいほど低いが止まりやすい
#     BETA  レールの横傾き(°) 標準8  … 外壁側へ下がる傾き。大きいほど硬貨が壁に寄る
#     TOP_H レール外縁の上の壁の高さ(mm) 穴方式の標準8
#   例: RAMP=20 ./export_minimal.sh   → 出力ファイル名に傾きが付く(stl_minimal/spiral_min_holes_r20.stl)
set -euo pipefail
cd "$(dirname "$0")"; mkdir -p stl_minimal
RAMP=${RAMP:-24}; BETA=${BETA:-8}; TOP_H=${TOP_H:-8}
suf=""; [ "$RAMP" != 24 ] && suf="_r${RAMP}"; [ "$BETA" != 8 ] && suf="${suf}_b${BETA}"
openscad -D ramp_deg=$RAMP -D beta=$BETA -D R_o=56 -D W_start=32 -D W_plat=18 -o stl_minimal/spiral_min_narrow$suf.stl spiral_min.scad
openscad -D ramp_deg=$RAMP -D beta=$BETA -D 'sorter="holes"' -D R_o=54 -D W_start=31 -D top_h=$TOP_H -D hole_taper=true -o stl_minimal/spiral_min_holes$suf.stl spiral_min.scad
echo done
