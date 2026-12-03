// 穴方式(小さい硬貨から落ちる)の比較用テストレール。直線レール1本。
// 使い方: 平らに印刷 → 滑り台の角度 ramp_deg(24°)に傾けて置き、硬貨を壁沿いに滑らせる。
// 隙間 hole_clear を変えて3本(例 0.3 / 0.5 / 0.8)印刷して比べる:
//   openscad -D hole_clear=0.5 -o th_0.5.stl test_holes.scad
include <cyl_common.scad>
hole_clear = 0.5;     // 穴の長さ = 硬貨直径 + hole_clear
spacer     = 14;      // 穴と穴の間の床の長さ
lead       = 24;      // 最初の穴までの助走
rail_W     = W_start; // レール幅
slot_depth = max_d + 2;   // 穴の奥行き(壁から内側へ)。硬貨がすっぽり落ちる大きさ
wall_h     = 14;
asc = sort_d(coins);   // 小さい順(1,50,5,100,10,500)
function Ls(i) = asc[i][1] + hole_clear;
function xs(i) = i == 0 ? lead : xs(i-1) + Ls(i-1) + spacer;
total = xs(len(asc)-1) + Ls(len(asc)-1) + 20;
echo(str("テストレール全長 ", total, "mm / 穴の長さ: ", [for (i = [0:len(asc)-1]) Ls(i)]));
difference() {
  union() {
    // 床: 壁から内側へ beta だけ上がる断面
    rotate([90, 0, 90]) linear_extrude(total) polygon([[0, 0], [rail_W, 0], [rail_W, st + rail_W*tan(beta)], [0, st]]);
    // 壁
    translate([0, -wall_o, 0]) cube([total, wall_o, st + wall_h]);
  }
  for (i = [0:len(asc)-1]) translate([xs(i), -1, -1]) cube([Ls(i), slot_depth + 1, st + wall_h + 40]);
}
