// 自動仕分け式 硬貨貯金箱 (日本円6種) -- 本体(標準セット)  OpenSCAD
// 投入口は1つ。硬貨は傾斜レールを縦(エッジ)で転がり、直径が小さい順に並んだ穴へ落ちます。
//   穴の長さ g = 硬貨直径 + gap_extra。直径 < g の硬貨だけが落ちます(大きい硬貨は橋渡しして通過)。
// 増設(継ぎ足し段・延長リング)は別ファイル attachment.scad。共通寸法は common.scad。
// 使い方: part を切り替え / openscad -o x.stl -D 'part="top"' coin_bank.scad
//   base | top | drawer_<名称> | stand | test_strip | assembly | print_all

part   = "assembly";
risers = 0;          // assembly 表示用: 増設の継ぎ足し段の数(0=標準)。増設の形は attachment.scad

include <common.scad>
use <attachment.scad>

module deck_holes(cols, z) {
  for (i = cols) {
    cx = colx(i) + sock_w(i)/2;
    translate([cx - hole_l(i)/2, yc - w_c/2, z - 1]) cube([hole_l(i), w_c, floor_t + 2]);
  }
}

module track(len_x, z0) {
  yo = w_c/2 + track_wall;
  translate([0, yc - yo, z0]) cube([len_x, track_wall, gh + roof_t]);
  translate([0, yc + w_c/2, z0]) cube([len_x, track_wall, gh + roof_t]);
  difference() {
    translate([0, yc - yo, z0 + gh]) cube([len_x, 2*yo, roof_t]);
    translate([head_l/2 - (max_d+3)/2, yc - w_c/2, z0 + gh - 1]) cube([max_d + 3, w_c, roof_t + 2]);  // 投入口(1つだけ)
  }
  translate([0, yc - w_c/2, z0]) cube([track_wall, w_c, gh]);
  translate([len_x - track_wall, yc - w_c/2, z0]) cube([track_wall, w_c, gh]);
}

module base() {              // 床つき。上面にリブ
  difference() {
    union() { cube([house_w, house_d, base_h]); rib(base_h); }
    sockets(floor_t, base_h + 1);
    snap_cut_lower(base_h);
  }
  snap_add_lower(base_h);
}
module top() {               // 天板+レール+投入口
  difference() {
    cube([house_w, house_d, top_h]);
    sockets(-1, top_sock);
    deck_holes([0:n-1], top_sock);
    groove();
    snap_cut_upper();
  }
  track(house_w, top_h);
}

// 調整用: レール+穴だけの小さなテスト片(傾けて手で硬貨を転がして確認)
test_cols = [0:n-1];
module test_strip() {
  difference() {
    cube([house_w, house_d, floor_t]);
    deck_holes(test_cols, 0);
  }
  track(house_w, floor_t);
}

module drawer(i) {
  iw = inner_x(i); dw = drawer_w(i);
  difference() {
    union() {
      cube([dw, drawer_len, drawer_h]);
      translate([-flange, -handle_t, 0]) cube([dw + 2*flange, handle_t, drawer_h]);
    }
    translate([wall, wall, floor_t]) cube([iw, inner_y, drawer_h]);
    translate([dw/2, -handle_t + 3, drawer_h*0.78]) rotate([90, 0, 0]) cylinder(d = 14, h = 4);   // つまみ凹み
    translate([dw/2, -handle_t + 0.8, drawer_h*0.38]) rotate([90, 0, 0]) linear_extrude(1)
      text(sc[i][0], size = 11, halign = "center", valign = "center", font = "Liberation Sans:style=Bold");
    translate([dw/2, -handle_t + tongue_y0 - slip, drawer_h - 2.6]) plate_groove();
  }
}

// ---------- 傾斜スタンド ----------
function xl() = house_w * cos(tilt);
function h0() = house_w * sin(tilt);
module stand() {
  rotate([90, 0, 0]) translate([0, 0, -house_d]) linear_extrude(house_d)
    polygon([[0, 0], [xl() + 4.6, 0], [xl() + 4.6, stand_base + 7], [xl() + 1.6, stand_base + 7],
             [xl() + 1.6, stand_base], [xl(), stand_base], [0, h0() + stand_base]]);
}

// ---------- 組み立て/印刷配置 ----------
module assembly() {
  color("gray") stand();
  translate([0, 0, h0() + stand_base]) rotate([0, tilt, 0]) {
    color("lightgray") base();
    for (k = [0:risers-1]) translate([0, 0, base_h + k*riser_h]) color("silver") riser();
    translate([0, 0, base_h + risers*riser_h]) color("lightgray") top();
    for (i = [0:n-1]) translate([colx(i) + fit, fit, floor_t + fit]) {
      color("orange") drawer(i);
      for (k = [0:risers-1]) translate([0, 0, drawer_h + k*riser_h]) color("gold") ring(i);
    }
  }
}

function sum_w(i) = i == 0 ? 0 : sum_w(i-1) + drawer_w(i-1) + 2*flange + 3;
module print_all() {   // 標準セット(増設は attachment.scad)
  base();
  translate([house_w + 10, 0, 0]) top();
  translate([0, -(drawer_len + handle_t + 12), 0]) stand();
  for (i = [0:n-1]) translate([sum_w(i), house_d + 12, 0]) drawer(i);
}

if (part == "base") base();
else if (part == "top") top();
else if (part == "stand") stand();
else if (part == "test_strip") test_strip();
else if (part == "assembly") assembly();
else if (part == "print_all") print_all();
else for (i = [0:n-1]) if (part == str("drawer_", sc[i][0])) drawer(i);

// ---------- 確認用ログ ----------
echo(str("本体サイズ(継ぎ足し", risers, "段): ", house_w, " x ", house_d, " x ", house_h + risers*riser_h + gh + roof_t, " mm"));
echo(str("貯められる深さ: ", drawer_h + risers*riser_h, " mm"));
for (i = [0:n-1]) {
  d = sc[i][1];
  first = [for (j = [0:n-1]) if (hole_l(j) > d) j][0];
  echo(str(sc[i][0], "円(", d, "mm) -> 列", i, "の穴", hole_l(i), "mm / 最初に落ちる列:", first, first == i ? " OK" : " NG"));
}
echo(str("PARTS:", concat(["base", "top", "stand", "test_strip"], [for (c = sc) str("drawer_", c[0])])));
