// 円柱版 自動仕分け硬貨貯金箱 -- 共通設定 (形状は出さない。cylinder.scad / cyl_attachment.scad が include)
// 仕組み: 硬貨を平らに寝かせて投入 → らせん状レールを滑る → レールの幅(外壁からの幅)が狭くなり、
//   硬貨の重心(直径/2)がレールの縁を越えた所で傾いて落ちる(大きい硬貨ほど先に落ちる)。
//   落ちる位置の真下に、その硬貨の引き出し(放射状)がある。
// ★ 寸法を変えるときは、-D ではなくこのファイルを直接編集してください(include先全てに反映されます)。

// ---------- 硬貨データ [名称, 直径, 厚さ] ----------
coins = [
  ["1",   20.0, 1.5],
  ["5",   22.0, 1.5],
  ["10",  23.5, 1.5],
  ["50",  21.0, 1.7],
  ["100", 22.6, 1.7],
  ["500", 26.5, 1.8],
];

// ---------- 精度とすき間 ----------
print_tol  = 0.1;                  // プリンター寸法精度(±mm)
fit        = 2*print_tol + 0.05;   // 引き出しとソケットの片側すき間
clear      = 4*print_tol;          // 引き出し内の硬貨まわりの隙間(直径)
slip       = 2*print_tol + 0.1;    // かみ合わせ部の片側すき間

// ---------- 本体寸法 ----------
R_o        = is_undef(my_R_o) ? 65 : my_R_o;     // 外壁の内半径(硬貨が壁に沿って滑る)
wall_o     = 6;      // 外壁厚(スナップ用)
pt         = 2.4;    // 仕切り板の厚さ
r_hub      = 24;     // 中央の筒の半径
floor_t    = 2;      // 床の厚さ
drawer_h   = 60;     // 引き出しの深さ
wall       = 1.6;    // 引き出しの壁厚
handle_t   = 4.0;    // 引き出し前板の厚さ
flange     = 1.2;    // 前板の張り出し
tongue_w   = 10; tongue_t = 1.6; tongue_y0 = 1.2;
riser_h    = 20;     // 継ぎ足し段の高さ = 延長リングの高さ
rib_h      = 1.4; groove_d = 1.8;

// ---------- らせんレール(仕分け)の設計値 ----------
ramp_deg   = is_undef(my_ramp) ? 24 : my_ramp;     // 滑らせる角度(摩擦に負けない傾き。実機で調整)
beta       = is_undef(my_beta) ? 8 : my_beta;     // 横傾斜(外壁側へ傾けて、硬貨を壁に押し付ける)
st         = 2.4;    // レール板の厚さ
W_start    = is_undef(my_W_start) ? 34 : my_W_start;     // 入口付近のレール幅
W_plat     = is_undef(my_W_plat) ? 10 : my_W_plat;     // 入口の幅 W_start を保つ角度(°)。この後ろから最初のゲートへ向けて狭まる(小型の最小構成では大きくして円柱と接続)
margin_m   = 0.0;    // 落ちる幅の補正。0=閾値ちょうどでゲート中心(セクターの中央)で落ちる(±print_tolの誤差でも自分の範囲に収まる)
hh         = 16;     // ホッパー(引き出しへ導く斜面)の高さ
gap_h      = 10;     // 最終ゲートからホッパーまでの落下余裕
lid_gap    = 6;      // レール最上部と天井の間
entry_slot_deg = 20;   // 投入口の角度(θ=0の仕切りの壁から硬貨がはみ出さない位置)
entry_deg  = 20;     // 入口ガード(内縁の低い縁)を付ける角度範囲
entry_lip  = 3;      // その縁の高さ
lid_t      = 3;      // 天井の厚さ

// ---------- 仕分け方式 ----------
//   "narrow": レール幅が狭まり、大きい硬貨から落ちる(幅で仕分け)
//   "holes" : レール幅は一定で、小さい硬貨から落ちる穴(スロット)が並ぶ(穴の長さ=硬貨直径+hole_clear)
//   切替: -D 'sorter="holes"' (または ./export_stl.sh を SORTER=holes で実行)
sorter     = is_undef(my_sorter) ? "narrow" : my_sorter;
hole_clear = 0.5;    // 穴の長さ = 硬貨直径 + hole_clear (0.3〜0.8で試作比較)
slot_off   = 8;      // 穴の中心を、引き出しの角度(ゲート)から進行方向へずらす量(°)。投入口との干渉を避ける
slot_extra = 2;      // 穴の奥行き = 硬貨の直径 + slot_extra (硬貨ごと。小さい硬貨の穴は小さく、下に行くほど大きくなる)

// ---------- 硬貨を直径の大きい順に並べる(大きい硬貨ほど先に落ちる) ----------
function sort_d(l) = len(l) <= 1 ? l :
  let(p = l[floor(len(l)/2)][1])
  concat(sort_d([for (x = l) if (x[1] < p) x]),
         [for (x = l) if (x[1] == p) x],
         sort_d([for (x = l) if (x[1] > p) x]));
function rev(l) = [for (i = [len(l)-1:-1:0]) l[i]];
sc  = sorter == "holes" ? sort_d(coins) : rev(sort_d(coins));   // narrow: [500,10,100,5,50,1] / holes: [1,50,5,100,10,500]
n   = len(sc);
sector = 360/n;
function ga(k) = (k + 0.5)*sector; // k番目のゲート(=引き出し)の角度

max_d   = max([for (c = sc) c[1]]);
max_t   = max([for (c = sc) c[2]]);
// 引き出しの内側は「硬貨ぴったり」(直径+clear)。硬貨が斜めにならず、平らに積み重なる。
//   斜めになるには、傾けた硬貨の最大幅(約 直径+0.06mm)が内寸を超える必要があるが、内寸は直径+clear(0.4)なので起きない。
//   ホッパーの出口も同じ大きさに絞ってあるので、落ちた硬貨はそのまま引き出しの中へ入る。
function inner_x(k) = sc[k][1] + clear;    // 引き出し内寸(接線方向)
function drawer_w(k) = inner_x(k) + 2*wall;
function sock_w(k)   = drawer_w(k) + 2*fit;
R_f        = R_o + wall_o;                 // 引き出し前面の半径
front_t    = (R_f - R_o) - clear/2;        // 引き出し前側の厚み(内側の穴の外端が、壁面 R_o ちょうどに来る)
function cav_y(k) = sc[k][1] + clear;      // 内寸(半径方向)=直径+clear
function dlen(k)  = front_t + cav_y(k) + wall;   // 引き出しの長さ(硬貨ごと)
function ra(k)    = R_f - dlen(k);               // 引き出しの内端の半径
sock_h     = drawer_h + 2*fit;
base_h     = floor_t + sock_h;

// ---------- レール幅 W(θ) = 外壁からレール内縁までの距離 ----------
function Wth(k) = (sc[k][1]/2)*cos(beta) + (sc[k][2]/2)*sin(beta) - margin_m;  // 硬貨kが落ち始める幅(余裕込み)
hole_taper = is_undef(my_taper) ? false : my_taper;   // 穴方式: true でレール幅を穴の深さに合わせて、入口(小さい硬貨)ほど細くする(最小構成用)
rem_w      = 2.5;     // 穴の奥に残すレール幅(mm)
taper_lead = 26;      // 各穴の手前この角度から、その穴に必要な幅にする
function hole_W(k) = slot_dep(k) + rem_w;
Wpts = sorter == "holes" ? (hole_taper ?
         concat([[0, hole_W(0)]], [for (k = [0:n-1]) [ga(k) + slot_off - taper_lead, hole_W(k)]], [[360, hole_W(n-1)]]) :
         [[0, W_start], [360, W_start]]) :
       concat([[0, W_start], [W_plat, W_start]],
              [for (k = [0:n-1]) [ga(k), Wth(k)]],
              [[360, Wth(n-1) - 3]]);
function slot_len(k) = sc[k][1] + hole_clear;
function slot_dep(k) = sc[k][1] + slot_extra;
function lerp_pts(p, th, i = 0) =
  (i >= len(p) - 1) ? p[len(p)-1][1] :
  (th <= p[i+1][0]) ? p[i][1] + (p[i+1][1] - p[i][1]) * (th - p[i][0]) / (p[i+1][0] - p[i][0]) :
  lerp_pts(p, th, i + 1);
function Wprof(th) = lerp_pts(Wpts, th);

R_p    = R_o - 12;                          // 硬貨中心の経路半径(目安)
pitch  = 2*PI*R_p*tan(ramp_deg);            // 1周での降下量
zmin   = hh + gap_h;                        // θ=360°でのレール外縁の高さ(上面)
function z_o(th) = zmin + (360 - th)/360 * pitch;
H_lid  = z_o(0) + W_start*tan(beta) + lid_gap;   // 天井の下面
H_top  = H_lid + lid_t;                     // 上段の高さ

// ---------- 2D 補助 ----------
module sector2d(r0, r1, a0, a1, m = 14)
  polygon(concat([for (i = [0:m]) let(a = a0 + (a1 - a0)*i/m) [r1*cos(a), r1*sin(a)]],
                 [for (i = [m:-1:0]) let(a = a0 + (a1 - a0)*i/m) [r0*cos(a), r0*sin(a)]]));

module drawer_openings2d()  // 外壁の引き出し開口(2D)
  for (k = [0:n-1]) rotate([0, 0, ga(k)]) translate([ra(k) - 5, -sock_w(k)/2]) square([R_f - ra(k) + 6, sock_w(k)]);

module foot2d() difference() {   // 外壁リング + 仕切り + 中央筒 (リブ/溝の形)
  union() {
    difference() { circle(r = R_f, $fn = 120); circle(r = R_o, $fn = 120); }
    for (k = [0:n-1]) rotate([0, 0, k*sector]) translate([r_hub - 1, -pt/2]) square([R_o - r_hub + 2, pt]);
    difference() { circle(r = r_hub, $fn = 60); circle(r = r_hub - pt, $fn = 60); }
  }
  drawer_openings2d();
}
module rib(h)   translate([0, 0, h]) linear_extrude(rib_h) offset(delta = -0.7) foot2d();
module groove() translate([0, 0, -1]) linear_extrude(groove_d + 1) offset(delta = -(0.7 - slip)) foot2d();

// ---------- スナップフィット(外壁に3か所。爪は外向き。解除穴は外壁の外面へ抜ける) ----------
snap_angs  = [for (k = [0:2]) 60 + 120*k];     // 仕切りの角度(外壁の実部分の中央)
snap_L = 16; snap_arm_t = 1.2; snap_arm_h = 3.0; snap_pin_w = 6; snap_barb = 0.8;
snap_under = 4.6; snap_tip = 6.4; snap_lip = snap_under - 0.1 - print_tol*2;
snap_rel_w = 3.0; snap_rel_h = 2.2;
module snap_place(H) for (a = snap_angs)
  rotate([0, 0, a]) translate([R_o + wall_o/2, 0, H]) rotate([0, 0, 90]) mirror([0, 1, 0]) translate([-snap_L/2, 0, 0]) children();
module snap_cut_lower(H) snap_place(H) translate([0, -2.0, -snap_arm_h - 1]) cube([snap_L, 3.6, snap_arm_h + 1 + rib_h + 0.5]);
module snap_add_lower(H) snap_place(H) {
  translate([-1, -snap_arm_t/2, -snap_arm_h]) cube([14, snap_arm_t, snap_arm_h]);
  translate([7, 0, 0]) rotate([90, 0, 90]) linear_extrude(snap_pin_w)
    polygon([[-0.6, -0.01], [0.6, -0.01], [0.6, snap_under], [0.6 + snap_barb, snap_under], [0.6, snap_tip], [-0.6, snap_tip]]);
}
module snap_cut_upper() snap_place(0) {
  translate([6.7, -1.6, -1]) cube([snap_pin_w + 0.6, 2.5, snap_lip + 1]);
  translate([6.7, -1.6, snap_lip - 0.1]) cube([snap_pin_w + 0.6, 3.3, 3.1]);
  translate([10 - snap_rel_w/2, 1.0, snap_under - 0.1]) cube([snap_rel_w, 30, snap_rel_h]);   // 解除穴(外へ)
}

// ---------- 引き出し(前=外向き)/ 延長リング ----------
detent_r = 0.5;
module plate_groove() {
  w = tongue_t + 2*slip;
  translate([-tongue_w/2 - slip, 0, 0]) cube([tongue_w + 2*slip, w, 2.6]);
  for (y = [0, w]) translate([0, y, 1.5]) sphere(r = detent_r, $fn = 24);
}
module cdrawer(k) {
  iw = inner_x(k); dw = drawer_w(k);
  difference() {
    union() {
      cube([dw, dlen(k), drawer_h]);
      translate([-flange, -handle_t, 0]) cube([dw + 2*flange, handle_t, drawer_h]);
    }
    translate([wall, front_t, floor_t]) cube([iw, cav_y(k), drawer_h]);
    translate([dw/2, -handle_t + 3, drawer_h*0.78]) rotate([90, 0, 0]) cylinder(d = 14, h = 4);
    translate([dw/2, -handle_t + 0.8, drawer_h*0.38]) rotate([90, 0, 0]) linear_extrude(1)
      text(sc[k][0], size = 11, halign = "center", valign = "center", font = "Liberation Sans:style=Bold");
    translate([dw/2, -handle_t + tongue_y0 - slip, drawer_h - 2.6]) plate_groove();
  }
}
module cring(k) {
  iw = inner_x(k); dw = drawer_w(k);
  difference() {
    union() {
      cube([dw, dlen(k), riser_h]);
      translate([-flange, -handle_t, 0]) cube([dw + 2*flange, handle_t, riser_h]);
      translate([dw/2 - tongue_w/2, -handle_t + tongue_y0, -2.2]) cube([tongue_w, tongue_t, 2.2 + 0.01]);
      for (y = [tongue_y0, tongue_y0 + tongue_t]) translate([dw/2, -handle_t + y, -1.1]) sphere(r = detent_r, $fn = 24);
    }
    translate([wall, front_t, -1]) cube([iw, cav_y(k), riser_h + 2]);
    translate([dw/2, -handle_t + tongue_y0 - slip, riser_h - 2.6]) plate_groove();
  }
}
// 引き出しを放射状に置く: 前面が外向き。z0=底の高さ
module place_drawer(k, z0 = 0) rotate([0, 0, ga(k)]) translate([R_f, 0, z0]) rotate([0, 0, 90]) translate([-drawer_w(k)/2, 0, 0]) children();
