// 共通設定(寸法・硬貨データ・共通モジュール)。coin_bank.scad と attachment.scad が include します。
// ★ 寸法を変えるときは、-D ではなくこのファイルを直接編集してください(両ファイルに反映されます)。
// このファイルは形状を出力しません(変数・関数・モジュールだけ)。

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
print_tol  = 0.1;   // プリンターの寸法精度(±mm)。すき間はこの値から自動計算されます
fit        = 2*print_tol + 0.05;  // 引き出しとソケットの片側すき間(0.25)。両部品が逆方向に±tolずれても動く最小値
clear      = 4*print_tol;         // 引き出し内の硬貨まわりの隙間(直径で0.4)
slip       = 2*print_tol + 0.1;   // かみ合わせ部(溝・リブ・凸)の片側すき間(0.3)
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
tongue_t   = 1.6;   // 凸の厚さ
tongue_y0  = 1.2;   // 凸の前板内での位置(前面からの距離)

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
module groove()  translate([0, 0, -1]) linear_extrude(groove_d + 1) offset(delta = -(0.7 - slip)) foot2d();
module sockets(z0, z1) for (i = [0:n-1]) translate([colx(i), -1, z0]) cube([sock_w(i), sock_len + 1, z1 - z0]);

module plate_groove() { // 前板の上面の受け溝(延長リングの凸が入る) + カチッ用のくぼみ。原点=溝の前面側・X中心
  w = tongue_t + 2*slip;
  translate([ -tongue_w/2 - slip, 0, 0]) cube([tongue_w + 2*slip, w, 2.6]);
  for (y = [0, w]) translate([0, y, 1.5]) sphere(r = detent_r, $fn = 24);
}

// ---------- スナップフィット(段同士をカチャッと固定 / 道具で解除できる) ----------
// 下の段の上面に「水平の片持ちバネ+爪」、上の段の底に受け穴。バネは印刷面内で曲がるので折れにくい。
// 解体: 上の段の側面にある「解除穴」から細い棒(2mm、クリップなど)を差し込み、爪を押し戻して持ち上げる。
snap_L    = 16;     // バネ用ポケットの長さ(X)
snap_x0   = (head_l - snap_L)/2;
snap_ys   = [8, house_d - 8];   // 2か所(Y位置)
snap_dirs = [-1, 1];            // 爪の向き。反対向きにして、前面側/背面側から解除できる
snap_arm_t = 1.2;   // バネの厚さ(Yたわみ方向)
snap_arm_h = 3.0;   // バネの高さ(Z)
snap_pin_w = 6;     // 爪の幅(X)
snap_barb  = 0.8;   // 爪の出っ張り
snap_under = 4.6;   // 爪の下面(引っ掛かり面)の高さ
snap_tip   = 6.4;   // 爪の先端の高さ
snap_lip   = snap_under - 0.1 - print_tol*2; // 上の段の受け(つば)の上面高さ(爪の下面との余裕=精度+0.1)
snap_rel_w = 3.0;   // 解除穴の幅(X)
snap_rel_h = 2.2;   // 解除穴の高さ(Z)
detent_r   = 0.5;   // 延長リングのくぼみ半径

module snap_place(H) // 各スナップの位置に子要素を置く。dir<0 は Y 方向に反転
  for (k = [0:len(snap_ys)-1]) translate([snap_x0, snap_ys[k], H])
    mirror([0, snap_dirs[k] < 0 ? 1 : 0, 0]) children();

module snap_cut_lower(H) // 下の段: 上面にバネ用ポケットを掘る(リブも貫通)
  snap_place(H) translate([0, -2.0, -snap_arm_h - 1]) cube([snap_L, 3.6, snap_arm_h + 1 + rib_h + 0.5]);

module snap_add_lower(H) // 下の段: バネと爪(上面H)
  snap_place(H) {
    translate([-1, -snap_arm_t/2, -snap_arm_h]) cube([14, snap_arm_t, snap_arm_h]);
    translate([7, 0, 0]) rotate([90, 0, 90]) linear_extrude(snap_pin_w)
      polygon([[-0.6, -0.01], [0.6, -0.01], [0.6, snap_under], [0.6 + snap_barb, snap_under], [0.6, snap_tip], [-0.6, snap_tip]]);
  }

module snap_cut_upper() // 上の段: 底面に受け穴(入口は細く、奥が広い=つば) + 側面へ抜ける解除穴
  snap_place(0) {
    translate([6.7, -1.6, -1]) cube([snap_pin_w + 0.6, 2.5, snap_lip + 1]);
    translate([6.7, -1.6, snap_lip - 0.1]) cube([snap_pin_w + 0.6, 3.3, 3.1]);
    translate([10 - snap_rel_w/2, 1.0, snap_under - 0.1]) cube([snap_rel_w, 30, snap_rel_h]);  // 解除穴(爪の外側へ抜ける)
  }


