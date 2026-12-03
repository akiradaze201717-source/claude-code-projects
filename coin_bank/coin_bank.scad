// 硬貨ごとに取り出せる貯金箱 (日本円6種)
// 構造: 本体(ハウジング) + 6個の引き出し(硬貨ごと)
// 使い方: part を "housing" / "drawer_<coin>" / "assembly" に変更してレンダリング
//   openscad -o housing.stl -D 'part="housing"' coin_bank.scad
// 単位は mm。プリンターに合わせて下のパラメータを調整してください。

part = "assembly";   // housing | drawer_1 | drawer_5 | drawer_10 | drawer_50 | drawer_100 | drawer_500 | assembly | print_all

// ---------- 硬貨データ [名称, 直径, 厚さ] ----------
coins = [
  ["1",   20.0, 1.5],
  ["5",   22.0, 1.5],
  ["10",  23.5, 1.5],
  ["50",  21.0, 1.7],
  ["100", 22.6, 1.7],
  ["500", 26.5, 1.8],
];

// ---------- 調整パラメータ ----------
clear      = 0.5;   // 硬貨まわりの隙間(直径方向)
fit        = 0.3;   // 引き出しとソケットの片側すき間(プリンター精度で調整)
wall       = 1.6;   // 引き出しの壁厚
house_wall = 2.4;   // 本体の壁・仕切り厚
floor_t    = 2.0;   // 床・天板の厚さ
drawer_h   = 70;    // 引き出しの深さ(=貯められる高さ)
slot_extra = 0.8;   // 投入口の隙間(幅=厚さ+これ)
handle_t   = 3.0;   // 引き出し前板の厚さ
flange     = 1.2;   // 前板の張り出し(ストッパー)

$fn = 48;

// ---------- 派生寸法 ----------
max_d      = max([for (c = coins) c[1]]);
inner_d    = max_d + clear;                 // 引き出し内寸(X,Y共通)
drawer_w   = inner_d + 2*wall;              // 引き出し外寸 幅
drawer_len = inner_d + 2*wall;              // 奥行(前板は別)
sock_w     = drawer_w + 2*fit;              // ソケット内寸 幅
sock_h     = drawer_h + 2*fit;  // ソケット高さ
sock_len   = drawer_len + 2*fit;
n          = len(coins);
house_w    = n*sock_w + (n+1)*house_wall;
house_d    = sock_len + house_wall;         // 奥は壁、前は開口
house_h    = floor_t + sock_h + floor_t;    // 底板+ソケット+天板

module housing() {
  difference() {
    cube([house_w, house_d, house_h]);
    for (i = [0:n-1]) {
      x = house_wall + i*(sock_w + house_wall);
      // ソケット(前面に開口)
      translate([x, -1, floor_t]) cube([sock_w, sock_len + 1, sock_h]);
      // 硬貨投入口(天板)
      d = coins[i][1]; t = coins[i][2];
      sl = d + clear;       // 長さ
      sw = t + slot_extra;  // 幅(厚さ方向)
      translate([x + sock_w/2, fit + wall + inner_d/2, house_h - floor_t - 1])
        slot(sl, sw, floor_t + 2);
    }
  }
}

module slot(l, w, h) {
  // 角丸の細長い穴
  hull() {
    for (s = [-1, 1]) translate([s*(l/2 - w/2), 0, 0]) cylinder(d = w, h = h);
  }
}

module drawer(i) {
  d = coins[i][1];
  // 引き出し本体(上面開放、前は前板)
  difference() {
    translate([0, 0, 0]) cube([drawer_w, drawer_len, drawer_h]);
    translate([wall, wall, floor_t]) cube([inner_d, inner_d, drawer_h]);
  }
  // 前板(ストッパー兼つまみ)
  translate([-flange, -handle_t, 0])
    difference() {
      cube([drawer_w + 2*flange, handle_t, drawer_h]);
      // 指掛け穴
      translate([(drawer_w + 2*flange)/2, handle_t + 1, drawer_h*0.75])
        rotate([90, 0, 0]) cylinder(d = 14, h = handle_t + 2);
      // 硬貨名ラベル(凹み文字)
      translate([(drawer_w + 2*flange)/2, 0.6, drawer_h*0.35])
        rotate([90, 0, 0]) linear_extrude(0.8)
          text(coins[i][0], size = 12, halign = "center", valign = "center", font = "Liberation Sans:style=Bold");
    }
}

module assembly() {
  color("lightgray") housing();
  for (i = [0:n-1])
    translate([house_wall + i*(sock_w + house_wall) + fit, fit, floor_t + fit])
      color("orange") drawer(i);
}

module print_all() {
  housing();
  for (i = [0:n-1])
    translate([i*(drawer_w + 2*flange + 3), -(handle_t + 10) - drawer_len, 0]) drawer(i);
}

if (part == "housing") housing();
else if (part == "assembly") assembly();
else if (part == "print_all") print_all();
else for (i = [0:n-1]) if (part == str("drawer_", coins[i][0])) drawer(i);

echo(str("本体サイズ: ", house_w, " x ", house_d, " x ", house_h, " mm"));
