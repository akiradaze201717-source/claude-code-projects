// 回転(らせん滑り)を成り立たせる最低限だけの小型の部品: 薄い外壁 + らせんレール + 中央の円柱 + 受け皿の床。
//   硬貨が落ちる角度とレール幅(ゲート)は本体と同じ。外径と高さだけを小さくした試験用。
//   小型版の出力: ./export_minimal.sh   (内部では -D R_o=... -D W_start=... を指定)
//     幅が狭まる方式: -D R_o=56 -D W_start=32 -D W_plat=18   / 穴方式: -D sorter=\"holes\" -D R_o=59 -D W_start=33
//   -D なしで実行すると、本体と同じ寸法(R_o=65, W_start=34)になる。
// ★ 本体(cyl_common.scad)の寸法は変えない。
include <cylinder.scad>
part      = "none";
r_in      = sorter=="holes" ? R_o - max([for (k=[0:n-1]) slot_dep(k)]) + 0.4   // 穴方式: 円柱を一番深い穴(500円)の奥面まで広げて密着
                          : R_o - W_start + 2;                                        // 狭まる方式: 帯の内縁が壁へ2mm食い込む
in_wall   = 2.4;     // 中央の円柱の壁厚
floor_t2  = 2;       // 受け皿の床の厚さ
min_wall  = 3;       // 外壁の厚さ
top_h     = 14;      // レール外縁の上面から壁の上端まで(硬貨が外へ飛び出さない高さ)
z_bot    = z_o(360) + Wprof(360)*tan(beta) - st - (Wprof(360) + 1) - 0.5;   // 最下端のレール下面(目安)
z_top    = z_o(0) + W_start*tan(beta) + top_h;
function wtop(t) = z_o(t) + top_h;     // 壁の上端はらせんに沿う(レールより上の壁は無し)
module wall_seg(t0, t1) hull() for (t = [t0, t1]) rotate([0, 0, t])
  translate([R_o, -0.01, z_bot]) cube([min_wall, 0.02, wtop(t) - z_bot]);
translate([0, 0, -z_bot]) {
  strip();
  for (t = [0 : 2 : 358]) wall_seg(t, t + 2);
  // 受け皿の床(落ちた硬貨を受ける。外壁と中央の円柱をつなぐ)
  translate([0, 0, z_bot]) difference() {
    cylinder(r = R_o + min_wall, h = floor_t2, $fn = 120);
    translate([0, 0, -1]) cylinder(r = r_in - in_wall, h = floor_t2 + 2, $fn = 60);
  }
  // 中央の円柱(硬貨が内側の中央へ入り込まないようにする。壁に沿って落ちる)
  translate([0, 0, z_bot]) difference() {
    cylinder(r = r_in, h = z_top - z_bot, $fn = 60);
    translate([0, 0, -1]) cylinder(r = r_in - in_wall, h = z_top - z_bot + 2, $fn = 60);
  }
}
echo(str("最大高さ ", z_top - z_bot, "mm / 外径 ", 2*(R_o + min_wall), "mm / 入口のレール内縁と円柱のすき間 ", R_o - W_start - r_in, "mm"));
for (k = [0:n-1]) echo(str(sc[k][0], "円: ゲート ", ga(k), "° レール幅 ", Wth(k), "mm  (レール内縁と円柱のすき間 ", R_o - Wth(k) - r_in, "mm)"));
