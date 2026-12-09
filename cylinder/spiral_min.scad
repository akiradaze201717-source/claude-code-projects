// 回転(らせん滑り)を成り立たせる最低限だけの部品: 薄い外壁 + らせんレール。
// 仕切り・中央筒・ホッパー・天井・スナップ・引き出し受けは無し。上は開いている(上から硬貨を落とす)。
// 外壁は、らせんレールの上 top_h まで(レールより上の壁は削除)。レールより下の壁は、印刷時にレールを支えるので残す。
//   openscad -o spiral_narrow.stl spiral_min.scad
//   openscad -D 'sorter="holes"' -o spiral_holes.stl spiral_min.scad
include <cyl_common.scad>
use <cylinder.scad>
min_wall = 3;      // 外壁の厚さ(最低限。レールは R_o+1 まで入り込むので 3mm あれば保持できる)
top_h    = 14;     // レール外縁の上面から壁の上端まで(硬貨が外へ飛び出さない高さ)
trim_top = true;   // true: レールより上の壁を削除(壁の上端がらせんに沿う) / false: 一定の高さの円筒
z_bot    = z_o(360) + Wprof(360)*tan(beta) - st - (Wprof(360) + 1) - 0.5;   // 最下端のレール下面(目安)。ここから下の壁は不要
z_top    = z_o(0) + W_start*tan(beta) + top_h;
function wtop(t) = trim_top ? z_o(t) + top_h : z_top;
module wall_seg(t0, t1) hull() for (t = [t0, t1]) rotate([0, 0, t])
  translate([R_o, -0.01, z_bot]) cube([min_wall, 0.02, wtop(t) - z_bot]);
translate([0, 0, -z_bot]) {
  strip();
  for (t = [0 : 2 : 358]) wall_seg(t, t + 2);
}
echo(str("最大高さ ", wtop(0) - z_bot, "mm / 外径 ", 2*(R_o + min_wall), "mm"));
