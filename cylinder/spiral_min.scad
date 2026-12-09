// 回転(らせん滑り)を成り立たせる最低限だけの部品: 外壁(薄いリング) + らせんレール。
// 仕切り・中央筒・ホッパー・天井・スナップ・引き出し受けは無し。上は開いている(上から硬貨を落とす)。
//   openscad -o spiral_narrow.stl spiral_min.scad
//   openscad -D 'sorter="holes"' -o spiral_holes.stl spiral_min.scad
include <cyl_common.scad>
use <cylinder.scad>
min_wall = 3;      // 外壁の厚さ(最低限。レールは R_o+1 まで入り込むので 3mm あれば保持できる)
top_h    = 14;     // 最上端のレール上面から壁の上端まで(硬貨が飛び出さない高さ)
z_bot    = z_o(360) + Wprof(360)*tan(beta) - st - (Wprof(360) + 1) - 0.5;   // 最下端のレール下面(目安)。ここから下の壁は不要
z_top    = z_o(0) + W_start*tan(beta) + top_h;
translate([0, 0, -z_bot]) {
  strip();
  difference() {
    translate([0, 0, z_bot]) cylinder(r = R_o + min_wall, h = z_top - z_bot, $fn = 120);
    translate([0, 0, z_bot - 1]) cylinder(r = R_o, h = z_top - z_bot + 2, $fn = 120);
  }
}
echo(str("高さ ", z_top - z_bot, "mm / 外径 ", 2*(R_o + min_wall), "mm"));
