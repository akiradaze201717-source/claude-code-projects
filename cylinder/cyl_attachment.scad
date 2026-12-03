// 円柱版 増設アタッチメント(縦の継ぎ足し): 継ぎ足し段 riser + 延長リング ring_*
// base と top の間に riser を、各引き出しの上に ring_* を載せる。何段でも可。
//   openscad -o x.stl -D 'part="riser"' cyl_attachment.scad    riser | ring_<名称>
part = "riser";
include <cyl_common.scad>

module riser() {
  difference() {
    union() {
      difference() { cylinder(r = R_f, h = riser_h, $fn = 120); translate([0, 0, -1]) cylinder(r = R_o, h = riser_h + 2, $fn = 120); }
      for (k = [0:n-1]) rotate([0, 0, k*sector]) translate([r_hub - 1, -pt/2, 0]) cube([R_o - r_hub + 2, pt, riser_h]);
      difference() { cylinder(r = r_hub, h = riser_h, $fn = 60); translate([0, 0, -1]) cylinder(r = r_hub - pt, h = riser_h + 2, $fn = 60); }
      rib(riser_h);
    }
    translate([0, 0, -1]) linear_extrude(riser_h + 2) drawer_openings2d();   // 引き出しの通り道(外壁の開口)
    groove();
    snap_cut_upper();
    snap_cut_lower(riser_h);
  }
  snap_add_lower(riser_h);
}
if (part == "riser") riser();
else for (k = [0:n-1]) if (part == str("ring_", sc[k][0])) cring(k);
echo(str("PARTS:", concat(["riser"], [for (c = sc) str("ring_", c[0])])));
