// 増設アタッチメント(縦の継ぎ足し): 継ぎ足し段 riser + 延長リング ring_*   OpenSCAD
// 本体(coin_bank.scad)の base と top の間に riser を、各引き出しの上に ring_* を載せます。
// 何段でも重ねられます(riser と ring_* を同じ段数ずつ印刷)。高さは common.scad の riser_h。
// 使い方: openscad -o x.stl -D 'part="riser"' attachment.scad
//   riser | ring_<名称> | assembly_ext(増設パーツだけの確認表示。stacks で段数指定)

part   = "assembly_ext";
stacks = 2;          // assembly_ext 表示用の段数

include <common.scad>

module riser() {             // 継ぎ足し段(追加アタッチメント)
  difference() {
    union() { cube([house_w, house_d, riser_h]); rib(riser_h); }
    sockets(-1, riser_h + 1);
    groove();
    snap_cut_upper();         // 下の段のバネ爪を受ける
    snap_cut_lower(riser_h);  // 上の段用のバネ用ポケット
  }
  snap_add_lower(riser_h);    // 上の段へのバネ爪
}
module ring(i) {   // 引き出しの上に載せる延長リング。底なし。前板どうしが凸と凹でかみ合う
  iw = inner_x(i); dw = drawer_w(i);
  difference() {
    union() {
      cube([dw, drawer_len, riser_h]);
      translate([-flange, -handle_t, 0]) cube([dw + 2*flange, handle_t, riser_h]);
      translate([dw/2 - tongue_w/2, -handle_t + tongue_y0, -2.2]) cube([tongue_w, tongue_t, 2.2 + 0.01]);  // 凸
      for (y = [tongue_y0, tongue_y0 + tongue_t]) translate([dw/2, -handle_t + y, -1.1]) sphere(r = detent_r, $fn = 24);  // カチッ用の突起
    }
    translate([wall, wall, -1]) cube([iw, inner_y, riser_h + 2]);
    translate([dw/2, -handle_t + tongue_y0 - slip, riser_h - 2.6]) plate_groove();   // さらに積める受け溝
  }
}

module assembly_ext() {
  for (k = [0:stacks-1]) translate([0, 0, k*riser_h]) color("silver") riser();
  for (i = [0:n-1]) translate([colx(i) + fit, fit, -riser_h*0 - 0]) for (k = [0:stacks-1])
    translate([0, -house_d - 20, k*riser_h]) color("gold") ring(i);
}

if (part == "riser") riser();
else if (part == "assembly_ext") assembly_ext();
else for (i = [0:n-1]) if (part == str("ring_", sc[i][0])) ring(i);

echo(str("PARTS:", concat(["riser"], [for (c = sc) str("ring_", c[0])])));
