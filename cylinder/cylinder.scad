// 円柱版 自動仕分け硬貨貯金箱 -- 本体  OpenSCAD  【試作1: 仕分けは未検証。test_sector で先に確認】
// 硬貨を平らに寝かせて天井の穴に入れる → らせんレール(外壁に沿って滑る) → レール幅が狭くなり、
// 重心が縁を越えた所で傾いて落下 → ホッパー(斜面)で放射状の引き出しへ。
// 使い方: part を切り替え / openscad -o x.stl -D 'part="top"' cylinder.scad
//   base | hopper_layer | viewer(透明に印刷できる) | top(一体型) | drawer_<名称> | test_sector | assembly | print_all
part   = "assembly";
risers = 0;         // assembly 表示用: 継ぎ足し段の数
test_deg = 150;
view_alpha = 0.35;   // assembly 表示用: ビューア(透明部分)の透明度。1=不透明     // test_sector の角度範囲(0〜この角度。最初のゲートを含む)

include <cyl_common.scad>
use <cyl_attachment.scad>

// ---------- らせんレール(外壁→内縁。下面は45°で支え不要) ----------
N = 180;
module strip() {
  dth = 360/N;
  pts = [for (j = [0:N]) let(th = j*dth, W = Wprof(th), ri = R_o - W, zo = z_o(th), zi = zo + W*tan(beta),
                             c = cos(th), s = sin(th))
    each [[ri*c, ri*s, zi], [(R_o + 1)*c, (R_o + 1)*s, zo], [(R_o + 1)*c, (R_o + 1)*s, zi - st - (W + 1)], [ri*c, ri*s, zi - st]]];
  faces = concat(
    [for (j = [0:N-1]) each [[4*j, 4*j+4, 4*j+5, 4*j+1],       // 上面
                              [4*j+1, 4*j+5, 4*j+6, 4*j+2],     // 外側
                              [4*j+2, 4*j+6, 4*j+7, 4*j+3],     // 下面
                              [4*j+3, 4*j+7, 4*j+4, 4*j]]],     // 内側
    [[0, 1, 2, 3]], [[4*N+3, 4*N+2, 4*N+1, 4*N]]);
  difference() {
    polyhedron(pts, faces, convexity = 10);
    if (sorter == "holes") for (k = [0:n-1]) let(a = ga(k) + slot_off)   // 穴: 外壁側から奥行き slot_dep(k)(硬貨ごと)、進行方向の長さ slot_len(k)
      rotate([0, 0, a]) translate([R_o - slot_dep(k), -slot_len(k)/2, z_o(a) - 60]) cube([slot_dep(k), slot_len(k), 80]);
  }
}

// ---------- 下段 base: 床 + 外壁(引き出し開口) + 仕切り + 案内壁 ----------
module base() {
  difference() {
    union() {
      cylinder(r = R_f, h = floor_t, $fn = 120);
      difference() { cylinder(r = R_f, h = base_h, $fn = 120); translate([0, 0, -1]) cylinder(r = R_o, h = base_h + 2, $fn = 120); }
      for (k = [0:n-1]) rotate([0, 0, k*sector]) translate([r_hub - 1, -pt/2, 0]) cube([R_o - r_hub + 2, pt, base_h]);
      difference() { cylinder(r = r_hub, h = base_h, $fn = 60); translate([0, 0, -1]) cylinder(r = r_hub - pt, h = base_h + 2, $fn = 60); }
      // 引き出しの案内壁(両側)
      for (k = [0:n-1]) rotate([0, 0, ga(k)]) for (s = [-1, 1])
        translate([ra(k) - fit - 2, s > 0 ? sock_w(k)/2 : -sock_w(k)/2 - 2, 0]) cube([R_o - ra(k) + fit + 3, 2, base_h]);
      rib(base_h);
    }
    translate([0, 0, floor_t]) linear_extrude(base_h) drawer_openings2d();
    snap_cut_lower(base_h);
  }
  snap_add_lower(base_h);
}

// ---------- 上段 top: ホッパー + 外壁 + 仕切り(レール窓つき) + らせんレール + 天井 ----------
module hoppers() {
  for (k = [0:n-1]) {
    a0 = ga(k) - sector/2 + 1.5; a1 = ga(k) + sector/2 - 1.5;
    difference() {
      linear_extrude(hh) sector2d(r_hub - 1, R_o + 0.5, a0, a1);
      hull() {
        rotate([0, 0, ga(k)]) translate([R_o + clear/2 - cav_y(k), -inner_x(k)/2, -0.01]) cube([cav_y(k), inner_x(k), 0.02]);   // 出口=引き出しの内側と同じ大きさ
        translate([0, 0, hh]) linear_extrude(0.01) sector2d(r_hub + 0.5, R_o - 0.5, a0 + 0.5, a1 - 0.5);
      }
    }
  }
}
module top_body(lid = true, hopper = true) {
  difference() {
    union() {
      // 外壁
      difference() { cylinder(r = R_f, h = H_lid, $fn = 120); translate([0, 0, -1]) cylinder(r = R_o, h = H_lid + 2, $fn = 120); }
      // 仕切り(レールが通る窓つき)
      for (k = [0:n-1]) rotate([0, 0, k*sector]) difference() {
        translate([r_hub - 1, -pt/2, 0]) cube([R_o - r_hub + 2, pt, H_lid]);
        if (k > 0) {
          th = k*sector; W = Wprof(th);
          translate([R_o - W - 1, -pt, z_o(th)]) cube([W + 1.5, 2*pt, W*tan(beta) + 4]);
        }
      }
      // 中央筒
      difference() { cylinder(r = r_hub, h = H_lid, $fn = 60); translate([0, 0, -1]) cylinder(r = r_hub - pt, h = H_lid + 2, $fn = 60); }
      strip();
      if (hopper) hoppers();
      if (lid) difference() {
        translate([0, 0, H_lid]) cylinder(r = R_f, h = lid_t, $fn = 120);
        // 投入口: 外壁に接する位置(どこに入れても外壁側に着地する)。直径は最大硬貨+3mm
        rotate([0, 0, entry_slot_deg]) translate([R_o - (max_d + 3)/2, 0, H_lid - 1]) cylinder(d = max_d + 3, h = lid_t + 2, $fn = 48);
      }
      // 入口ガード: 投入付近(0〜entry_deg)のレール内縁に低い縁を付け、跳ねても中央へ落ちない
      for (j = [0:entry_deg/5 - 1]) hull() for (a = [j*5, j*5 + 5.5]) rotate([0, 0, a])
        translate([R_o - Wprof(a) - 1.6, -0.01, z_o(a) + Wprof(a)*tan(beta) - 1])
          cube([1.6, 0.02, entry_lip + 1]);
    }
    if (hopper) { groove(); snap_cut_upper(); }
  }
}
module top() top_body(true, true);   // 一体型(不透明で1個にまとめたい場合)

// ---------- 分割版: ホッパー層(不透明) + ビューア(透明に印刷できる、硬貨が滑る部分) ----------
module hopper_layer() {
  difference() {
    union() {
      difference() { cylinder(r = R_f, h = hh, $fn = 120); translate([0, 0, -1]) cylinder(r = R_o, h = hh + 2, $fn = 120); }
      for (k = [0:n-1]) rotate([0, 0, k*sector]) translate([r_hub - 1, -pt/2, 0]) cube([R_o - r_hub + 2, pt, hh]);
      difference() { cylinder(r = r_hub, h = hh, $fn = 60); translate([0, 0, -1]) cylinder(r = r_hub - pt, h = hh + 2, $fn = 60); }
      hoppers();
      rib(hh);
    }
    groove();
    snap_cut_upper();
    snap_cut_lower(hh);
  }
  snap_add_lower(hh);
}
module viewer() {   // 外壁 + らせんレール + 仕切り + 天井。ここを透明な素材で印刷すると、中の硬貨が見える
  difference() {
    translate([0, 0, -hh]) intersection() {
      top_body(true, false);
      translate([0, 0, hh]) cylinder(r = R_f + 1, h = H_top + 1, $fn = 120);
    }
    groove();
    snap_cut_upper();
  }
}
viewer_h = H_top - hh;

// ---------- 覗き窓つきビューア(透明フィラメントを使わず、不透明でも中の硬貨が見える) ----------
// 外壁に、らせんレールに沿った窓を並べる。窓の長さ win_len(角度)と高さ win_h は、硬貨(直径26.5mm)が窓から抜け出せない大きさ
//   (窓の幅 約13.6mm x 高さ 10mm では、全硬貨(直径20〜26.5mm)がどの向きにしても通れないことを計算で確認)。窓のあいだの柱 win_rib(角度)が壁を支える。
win_len = 12;   // 窓1つの角度(°)  外壁の内半径65mmで約13.6mm
win_rib = 6;    // 窓と窓のあいだの柱(°)
win_h   = 10;   // 窓の高さ(mm)
win_z0  = 0.5;  // レール外縁の上面から窓の下端まで(mm)
win_start = 30; // 最初の窓の角度(投入口と天井の手前は避ける)
module win_cuts() {
  for (a = [win_start : win_len + win_rib : 360 - win_len - 2])
    for (b = [a : 4 : a + win_len - 4]) hull() for (t = [b, min(b + 4, a + win_len)])
      rotate([0, 0, t]) translate([R_o - 0.6, -0.01, z_o(t) - hh + win_z0]) cube([wall_o + 1.2, 0.02, win_h]);
}
module viewer_win() difference() { viewer(); win_cuts(); }

// ---------- 試作用: 先頭の角度範囲だけ(ホッパー・天井なし)+ 床板 ----------
module test_sector() {
  intersection() {
    top_body(false, false);
    linear_extrude(H_lid + 5) sector2d(0.1, R_f + 5, 0, test_deg, 40);
  }
  linear_extrude(3) sector2d(r_hub - pt, R_f, 0, test_deg, 40);
}

// ---------- 組み立て/印刷配置 ----------
module assembly() {
  color("gray") base();
  for (r = [0:risers-1]) translate([0, 0, base_h + r*riser_h]) color("silver") riser();
  translate([0, 0, base_h + risers*riser_h]) color("lightgray") hopper_layer();
  translate([0, 0, base_h + risers*riser_h + hh]) color("lightskyblue", view_alpha) viewer();
  for (k = [0:n-1]) {
    place_drawer(k, floor_t + fit) color("orange") cdrawer(k);
    for (r = [0:risers-1]) place_drawer(k, floor_t + fit + drawer_h + r*riser_h) color("gold") cring(k);
  }
}
module print_all() {   // base と引き出し6個を1枚のベッド(256x256)に配置。top(高さ約204mm)は別に印刷
  base();
  for (k = [0:n-1]) translate([R_f + 14 + floor(k/3)*(max_d + 14), -R_f + (k%3)*50, 0]) cdrawer(k);
}

if (part == "base") base();
else if (part == "top") top();
else if (part == "hopper_layer") hopper_layer();
else if (part == "viewer") viewer();
else if (part == "viewer_win") viewer_win();
else if (part == "test_sector") test_sector();
else if (part == "assembly") assembly();
else if (part == "print_all") print_all();
else for (k = [0:n-1]) if (part == str("drawer_", sc[k][0])) cdrawer(k);

echo(str("ビューア(透明部分)の高さ ", viewer_h, "mm / ホッパー層 ", hh, "mm"));
echo(str("外径 ", 2*R_f, "mm / 前板込み ", 2*(R_f + handle_t), "mm"));
echo(str("高さ: base ", base_h, " + 継ぎ足し ", risers, "段x", riser_h, " + top ", H_top, " = ", base_h + risers*riser_h + H_top, " mm  (top単体 ", H_top, "mm)"));
echo(str("レール降下 ", pitch, "mm/周 / 貯められる深さ ", drawer_h + risers*riser_h, "mm"));
for (k = [0:n-1])
  echo(str(sc[k][0], "円 d=", sc[k][1], ": ゲート ", ga(k), "° / レール幅 ", Wth(k), "mm / 次ゲートまでの経路 約", 2*PI*R_p*sector/360, "mm"));
echo(str("PARTS:", concat(["base", "hopper_layer", "viewer", "viewer_win", "top", "test_sector"], [for (c = sc) str("drawer_", c[0])])));
