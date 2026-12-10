"""案4 壁掛けの小物トレー(浅型・楕円のお椀・まわりが蓄光) — パラメトリックSTL生成 (単位 mm)

鉄のドアなどにくっつける、楕円形の浅いお椀だけのトレー。くぼみは楕円体の曲面(深さ6mm)。
蓄光PLAは外周の縁だけ(外形に沿って幅3mm・深さ2mm)。ほかは全部通常PLA。
底面を下にして印刷する(印刷向きで出力)。色替えは最後の2mmだけ(z=14mm)。
裏(壁側)の側面に壁用磁石(Φ12×3mm)を3個はめ込む(側面に開口、押し込んで接着)。
出力: wall_body_normal.stl / wall_glow_rim.stl
"""
import numpy as np
import trimesh
from trimesh.transformations import translation_matrix as T, rotation_matrix as rot

OUT = "/home/user/claude-code-projects/glow_tray/"
A, C, Hh = 50.0, 24.0, 16.0            # 外形の楕円 半径x, 半径z と高さ(y)  [取り付け状態]
CZ = 19.0                              # 楕円の中心z (z<0は切って、壁に当たる平らな裏を作る)
BA, BC, BD = 43.0, 15.0, 6.0           # お椀(楕円体)の半径x, 半径z, 深さ
BZ = 22.0                              # お椀の中心z
RIM_W, RIM_D = 3.0, 2.0                # 蓄光の縁: 外周に沿った幅と深さ
MAG_D, MAG_T = 12.4, 3.2               # 壁用磁石 Φ12×3mm のポケット

def boolean(a, b, op):
    return trimesh.boolean.boolean_manifold([a, b], operation=op)

def box(x0, x1, y0, y1, z0, z1):
    return trimesh.creation.box([x1 - x0, y1 - y0, z1 - z0], transform=T([(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2]))

# 外形: 楕円柱(高さ方向=y)を、z=0で切って平らな裏にする
cyl = trimesh.creation.cylinder(radius=1.0, height=1.0, sections=160)
cyl.apply_scale([A, C, Hh])
cyl.apply_transform(rot(-np.pi / 2, [1, 0, 0]))        # 柱の軸 z -> y
cyl.apply_translation([0, 0, CZ])
block = boolean(cyl, box(-60, 60, -Hh, Hh, 0, 80), "intersection")

# 壁用磁石ポケット (z=0の裏面に開口)
for x in (-20, 0, 20):
    pk = trimesh.creation.cylinder(radius=MAG_D / 2, height=MAG_T + 0.01, sections=48)
    pk.apply_translation([x, 0, MAG_T / 2 - 0.005])
    block = boolean(block, pk, "difference")

# お椀: 楕円体を上面(y=Hh/2)に中心を置いて下半分で掘る → 深さ BD の曲面
bowl = trimesh.creation.icosphere(subdivisions=5)
bowl.apply_scale([BA, BD, BC])
bowl.apply_translation([0, Hh / 2, BZ])
block = boolean(block, bowl, "difference")

# 蓄光PLA = トレーの外周の縁だけ(外形のふちに沿った幅 RIM_W・深さ RIM_D)、それ以外は通常PLA
def prism(ra, rc, y0, y1, cz):
    p = trimesh.creation.cylinder(radius=1.0, height=1.0, sections=160)
    p.apply_scale([ra, rc, y1 - y0])
    p.apply_transform(rot(-np.pi / 2, [1, 0, 0]))
    p.apply_translation([0, (y0 + y1) / 2, cz])
    return p
y_top = Hh / 2
band = boolean(prism(A + 2, C + 2, y_top - RIM_D, y_top + 1, CZ), prism(A - RIM_W, C - RIM_W, y_top - RIM_D - 1, y_top + 2, CZ), "difference")
walls = boolean(block, band, "intersection")
base = boolean(block, band, "difference")

# 印刷向きへ: 取り付け時の上(+y)を印刷の上(+z)にする。 (x,y,z) -> (x, -z, y + Hh/2)
M = rot(np.pi / 2, [1, 0, 0]); M[2, 3] = Hh / 2
for m in (base, walls):
    m.apply_transform(M)
    m.apply_translation([0, C * 2 - CZ + 4, 0])
base.merge_vertices()
for name, m in [("wall_body_normal", base), ("wall_glow_rim", walls)]:
    m.export(OUT + name + ".stl")
    ex = m.bounds[1] - m.bounds[0]
    print(f"{name}: watertight={m.is_watertight} size={ex.round(1)} vol={m.volume/1000:.1f}cm3")
print(f"色替え(通常→蓄光)の高さ: z={Hh - RIM_D:.1f}mm / お椀の深さ {BD:.0f}mm")
