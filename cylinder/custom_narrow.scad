// ===== EDIT ME: narrowing version (small) =====
// 1) Change the number after my_ramp   2) Press F5 (preview)   3) Press F6, then Export as STL
// ===== 回転部(幅が狭まる方式・小型)を自分で調整する用のファイル =====
// 使い方: このファイルをOpenSCAD(またはAntigravity)で開く → 下の数字を書き換える → F5で見る → F6→「STLを出力」
my_ramp    = 24;   // <== slope angle in degrees (bigger = steeper, taller). 20-28.  ★らせんの傾き(°)。大きいほど急(硬貨は滑りやすいが背が高くなる)
my_beta    = 8;    //  レールの横傾き(°)
my_top_h   = 14;   //  レールの上の外壁の高さ(mm)
// --- 下は基本そのまま ---
my_R_o     = 56;
my_W_start = 32;
my_W_plat  = 18;
include <spiral_min.scad>
