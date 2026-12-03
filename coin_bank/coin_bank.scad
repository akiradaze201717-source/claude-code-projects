// 自動仕分け式 硬貨貯金箱 (日本円6種) -- OpenSCAD
// 投入口は1つ。硬貨は傾斜レールを縦(エッジ)で転がり、直径が小さい順に並んだ穴へ落ちます。
//   穴の長さ g = 硬貨直径 + gap_extra。直径 < g の硬貨だけが落ちます(大きい硬貨は橋渡しして通過)。
// 拡張: coins リストに [名称, 直径, 厚さ] を足すと、直径順に列・穴・引き出しが自動で増えます。
// 使い方: part を切り替え / openscad -o x.stl -D 'part="housing"' coin_bank.scad
//   housing | drawer_<名称> | stand | test_strip | assembly | print_all

part = "assembly";

// ---------- 硬貨データ [名称, 直径, 厚さ] (順不同でOK。自動で直径順に並びます) ----------
coins = [
  ["1",   20.0, 1.5],
  ["5",   22.0, 1.5],
  ["10",  23.5, 1.5],
  ["50",  21.0, 1.7],
  ["100", 22.6, 1.7],
  ["500", 26.5, 1.8],
];

// ---------- 調整パラメータ ----------
gap_extra  = 0.3;   // 穴の長さ = 直径 + これ。大きいほど落ちやすいが近い径の硬貨も落ちる(要実機調整)
clear      = 0.5;   // 引き出し内の硬貨まわりの隙間
fit        = 0.3;   // 引き出しとソケットの片側すき間
wall       = 1.6;   // 引き出しの壁厚
house_wall = 2.4;   // 本体の仕切り厚
floor_t    = 2.0;   // 床・天板の厚さ
drawer_h   = 60;    // 引き出しの深さ
handle_t   = 4.0;   // 引き出し前板の厚さ(つまみの凹み深さ3mm)
flange     = 1.2;   // 前板の張り出し(ストッパー)
tilt       = 12;    // 設置の傾き(度)。転がりが遅い/速すぎる時に調整
track_wall = 1.6;   // レールのガイド壁厚
roof_t     = 2.0;   // レール天井厚
stand_base = 3.0;   // スタンドの底の厚み

$fn = 48;

// ---------- 硬貨を直径順に並べる ----------
function sort_d(l) = len(l) <= 1 ? l :
  let(p = l[floor(len(l)/2)][1])
  concat(sort_d([for (x = l) if (x[1] < p) x]),
         [for (x = l) if (x[1] == p) x],
         sort_d([for (x = l) if (x[1] > p) x]));
sc = sort_d(coins);
n  = len(sc);

// ---------- 派生寸法 ----------
max_d   = max([for (c = sc) c[1]]);
max_t   = max([for (c = sc) c[2]]);
inner_y = max_d + clear;                       // 引き出し内寸 奥行(共通)
function inner_x(i) = sc[i][1] + clear;       // 引き出し内寸 幅(硬貨ごと)
function drawer_w(i) = inner_x(i) + 2*wall;
function sock_w(i)   = drawer_w(i) + 2*fit;
drawer_len = inner_y + 2*wall;
sock_len   = drawer_len + 2*fit;
sock_h     = drawer_h + 2*fit;
house_d    = sock_len + house_wall;
house_h    = floor_t + sock_h + floor_t;       // 底+ソケット+天板(レール床)
head_l     = max_d + 8;                        // 投入口エリア
function colx(i) = i == 0 ? head_l : colx(i-1) + sock_w(i-1) + house_wall;
house_w    = colx(n-1) + sock_w(n-1) + house_wall;
yc         = fit + wall + inner_y/2;           // レール中心Y
w_c        = max_t + 0.8;                      // レール幅(硬貨は縦に立って転がる)
gh         = max_d + 3;                        // ガイド壁の高さ
function hole_l(i) = sc[i][1] + gap_extra;     // 穴の長さ

// ---------- 本体 ----------
module slot2d(l, w) hull() for (s = [-1, 1]) translate([s*(l/2 - w/2), 0]) circle(d = w);

module deck_holes(cols) {
  for (i = cols) {
    cx = colx(i) + sock_w(i)/2;
    translate([cx - hole_l(i)/2, yc - w_c/2, house_h - floor_t - 1])
      cube([hole_l(i), w_c, floor_t + 2]);
  }
}

module track(len_x) {
  // ガイド壁2枚 + 天井(投入口付き) + 両端の壁
  yo = w_c/2 + track_wall;
  translate([0, yc - yo, house_h]) cube([len_x, track_wall, gh + roof_t]);
  translate([0, yc + w_c/2, house_h]) cube([len_x, track_wall, gh + roof_t]);
  difference() {
    translate([0, yc - yo, house_h + gh]) cube([len_x, 2*yo, roof_t]);
    // 投入口(1つだけ)
    translate([head_l/2 - (max_d+3)/2, yc - w_c/2, house_h + gh - 1])
      cube([max_d + 3, w_c, roof_t + 2]);
  }
  translate([0, yc - w_c/2, house_h]) cube([track_wall, w_c, gh]);
  translate([len_x - track_wall, yc - w_c/2, house_h]) cube([track_wall, w_c, gh]);
}

module housing() {
  difference() {
    cube([house_w, house_d, house_h]);
    for (i = [0:n-1])
      translate([colx(i), -1, floor_t]) cube([sock_w(i), sock_len + 1, sock_h]);
    deck_holes([0:n-1]);
  }
  track(house_w);
}

// 調整用: レール+穴だけの小さなテスト片(傾けて手で硬貨を転がして確認)
test_cols = [0:n-1];
module test_strip() {
  difference() {
    translate([0, 0, 0]) cube([house_w, house_d, floor_t]);
    translate([0, 0, -house_h + floor_t]) deck_holes(test_cols);
  }
  translate([0, 0, -house_h + floor_t]) track(house_w);
}

// ---------- 引き出し ----------
module drawer(i) {
  iw = inner_x(i);
  dw = drawer_w(i);
  difference() {
    union() {
      cube([dw, drawer_len, drawer_h]);
      translate([-flange, -handle_t, 0]) cube([dw + 2*flange, handle_t, drawer_h]);
    }
    translate([wall, wall, floor_t]) cube([iw, inner_y, drawer_h]);
    // つまみの凹み(前板に深さ3mm)
    translate([dw/2, -handle_t + 3, drawer_h*0.78]) rotate([90, 0, 0]) cylinder(d = 14, h = 4);
    // 硬貨名ラベル(凹み文字)
    translate([dw/2, -handle_t + 0.8, drawer_h*0.38]) rotate([90, 0, 0]) linear_extrude(1)
      text(sc[i][0], size = 11, halign = "center", valign = "center", font = "Liberation Sans:style=Bold");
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
    color("lightgray") housing();
    for (i = [0:n-1]) translate([colx(i) + fit, fit, floor_t + fit]) color("orange") drawer(i);
  }
}

module print_all() {
  housing();
  translate([0, house_d + 15, 0]) stand();
  x = 0;
  for (i = [0:n-1]) {
    off = i == 0 ? 0 : sum_w(i);
    translate([off, -(drawer_len + handle_t + 12), 0]) drawer(i);
  }
}
function sum_w(i) = i == 0 ? 0 : sum_w(i-1) + drawer_w(i-1) + 2*flange + 3;

if (part == "housing") housing();
else if (part == "stand") stand();
else if (part == "test_strip") test_strip();
else if (part == "assembly") assembly();
else if (part == "print_all") print_all();
else for (i = [0:n-1]) if (part == str("drawer_", sc[i][0])) drawer(i);

// ---------- 確認用ログ ----------
echo(str("本体サイズ: ", house_w, " x ", house_d, " x ", house_h + gh + roof_t, " mm"));
for (i = [0:n-1]) {
  d = sc[i][1];
  first = [for (j = [0:n-1]) if (hole_l(j) > d) j][0];
  echo(str(sc[i][0], "円(", d, "mm) -> 列", i, "の穴", hole_l(i), "mm / 最初に落ちる列:", first, first == i ? " OK" : " NG"));
}
echo(str("DRAWERS:", [for (c = sc) str("drawer_", c[0])]));
