// 自動仕分け式 硬貨貯金箱 (日本円6種) -- OpenSCAD
// 投入口は1つ。硬貨は傾斜レールを縦(エッジ)で転がり、直径が小さい順に並んだ穴へ落ちます。
//   穴の長さ g = 硬貨直径 + gap_extra。直径 < g の硬貨だけが落ちます(大きい硬貨は橋渡しして通過)。
// 拡張1: coins リストに [名称, 直径, 厚さ] を足すと、直径順に列・穴・引き出しが自動で増えます。
// 拡張2(容量アップ): 継ぎ足し段(riser)を下段(base)と上段(top)の間に挟み、各引き出しに延長リング(ring_*)を載せる。
//   risers の数だけ段を足せます。1段で深さ + riser_h (既定30mm) 分、貯められる量が増えます。
// 使い方: part を切り替え / openscad -o x.stl -D 'part="top"' coin_bank.scad
//   base | top | riser | drawer_<名称> | ring_<名称> | stand | test_strip | assembly | print_all

part = "assembly";
risers = 0;          // assembly 表示用: 継ぎ足し段の数(0=標準)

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
base_sock  = 22;    // 下段のソケット高さ
riser_h    = 30;    // 継ぎ足し段1つの高さ = 延長リングの高さ
rib_h      = 1.4;   // 段同士の位置合わせリブ高さ
groove_d   = 1.8;   // 受け溝の深さ
tongue_w   = 10;    // 前板どうしのかみ合わせ幅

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
top_sock   = sock_h - base_sock;                // 上段のソケット高さ
base_h     = floor_t + base_sock;               // 下段の高さ
top_h      = top_sock + floor_t;                // 上段の高さ(天板=レール床まで)
house_h    = base_h + top_h;                    // 継ぎ足し無しの高さ
head_l     = max_d + 8;                        // 投入口エリア
function colx(i) = i == 0 ? head_l : colx(i-1) + sock_w(i-1) + house_wall;
house_w    = colx(n-1) + sock_w(n-1) + house_wall;
yc         = fit + wall + inner_y/2;           // レール中心Y
w_c        = max_t + 0.8;                      // レール幅(硬貨は縦に立って転がる)
gh         = max_d + 3;                        // ガイド壁の高さ
function hole_l(i) = sc[i][1] + gap_extra;     // 穴の長さ

// ---------- 本体(下段 / 継ぎ足し段 / 上段) ----------
module foot2d() difference() {
  square([house_w, house_d]);
  for (i = [0:n-1]) translate([colx(i), -1]) square([sock_w(i), sock_len + 1]);
}
module rib(h)    translate([0, 0, h]) linear_extrude(rib_h) offset(delta = -0.7) foot2d();
module groove()  translate([0, 0, -1]) linear_extrude(groove_d + 1) offset(delta = -0.45) foot2d();
module sockets(z0, z1) for (i = [0:n-1]) translate([colx(i), -1, z0]) cube([sock_w(i), sock_len + 1, z1 - z0]);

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
  difference() { cube([house_w, house_d, base_h]); sockets(floor_t, base_h + 1); }
  rib(base_h);
}
module riser() {             // 継ぎ足し段(追加アタッチメント)
  difference() {
    union() { cube([house_w, house_d, riser_h]); rib(riser_h); }
    sockets(-1, riser_h + 1);
    groove();
  }
}
module top() {               // 天板+レール+投入口
  difference() {
    cube([house_w, house_d, top_h]);
    sockets(-1, top_sock);
    deck_holes([0:n-1], top_sock);
    groove();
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

// ---------- 引き出し / 延長リング ----------
module plate_groove() // 前板の上面の受け溝(延長リングの凸が入る)
  translate([ -tongue_w/2 - 0.2, 0, 0]) cube([tongue_w + 0.4, 2.0, 2.6]);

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
    translate([dw/2, -handle_t + 1.0, drawer_h - 2.6]) plate_groove();
  }
}

module ring(i) {   // 引き出しの上に載せる延長リング。底なし。前板どうしが凸と凹でかみ合う
  iw = inner_x(i); dw = drawer_w(i);
  difference() {
    union() {
      cube([dw, drawer_len, riser_h]);
      translate([-flange, -handle_t, 0]) cube([dw + 2*flange, handle_t, riser_h]);
      translate([dw/2 - tongue_w/2, -handle_t + 1.2, -2.2]) cube([tongue_w, 1.6, 2.2 + 0.01]);  // 凸
    }
    translate([wall, wall, -1]) cube([iw, inner_y, riser_h + 2]);
    translate([dw/2, -handle_t + 1.0, riser_h - 2.6]) plate_groove();   // さらに積める受け溝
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
module print_all() {   // 標準セット(増設パーツは part=riser / ring_* を個別に出力)
  base();
  translate([house_w + 10, 0, 0]) top();
  translate([0, -(drawer_len + handle_t + 12), 0]) stand();
  for (i = [0:n-1]) translate([sum_w(i), house_d + 12, 0]) drawer(i);
}

if (part == "base") base();
else if (part == "top") top();
else if (part == "riser") riser();
else if (part == "stand") stand();
else if (part == "test_strip") test_strip();
else if (part == "assembly") assembly();
else if (part == "print_all") print_all();
else for (i = [0:n-1]) {
  if (part == str("drawer_", sc[i][0])) drawer(i);
  if (part == str("ring_", sc[i][0])) ring(i);
}

// ---------- 確認用ログ ----------
echo(str("本体サイズ(継ぎ足し", risers, "段): ", house_w, " x ", house_d, " x ", house_h + risers*riser_h + gh + roof_t, " mm"));
echo(str("貯められる深さ: ", drawer_h + risers*riser_h, " mm"));
for (i = [0:n-1]) {
  d = sc[i][1];
  first = [for (j = [0:n-1]) if (hole_l(j) > d) j][0];
  echo(str(sc[i][0], "円(", d, "mm) -> 列", i, "の穴", hole_l(i), "mm / 最初に落ちる列:", first, first == i ? " OK" : " NG"));
}
echo(str("PARTS:", concat(["base", "top", "riser", "stand", "test_strip"], [for (c = sc) str("drawer_", c[0])], [for (c = sc) str("ring_", c[0])])));
