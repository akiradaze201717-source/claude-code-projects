// ===== EDIT ME: holes version (small) =====
// 1) Change the number after my_ramp   2) Press F5 (preview)   3) Press F6, then Export as STL
// ===== 回転部(穴方式・小型)を自分で調整する用のファイル =====
// 使い方: このファイルをOpenSCAD(またはAntigravity)で開く → 下の数字を書き換える → F5で見る → F6→「STLを出力」
// ※ 数字だけ変えてください。他の行は触らない。
my_ramp    = 24;   // <== slope angle in degrees (bigger = steeper, taller). 20-28.  ★らせんの傾き(°)。大きいほど急(硬貨は滑りやすいが背が高くなる)。20〜28くらい
my_beta    = 8;    //  レールの横傾き(°)。外壁側へ下がる傾き
my_top_h   = 8;    //  レールの上の外壁の高さ(mm)
// --- 下は基本そのまま ---
my_sorter  = "holes";
my_taper   = true;
my_R_o     = 54;
my_W_start = 31;
include <spiral_min.scad>
