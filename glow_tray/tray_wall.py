"""案4 壁掛けの小物トレー(シンプル) — パラメトリックSTL生成 (単位 mm)

鉄のドアなどにくっつける、くぼみだけの小さなトレー。くぼみの開口(上面)のまわりを蓄光のふちで囲む。
裏面(印刷では底, z=0)に壁用磁石(Φ15×3mm)を2個はめ込む。
座標(印刷向き): 裏=z0, 壁から張り出す向き=+z, 取り付け後の「上」=+y。
出力: wall_body_normal.stl / wall_glow_rim.stl
"""
import numpy as np
import trimesh
from trimesh.transformations import translation_matrix as T

OUT = "/home/user/claude-code-projects/glow_tray/"
W, Hh, Dp = 100.0, 18.0, 40.0          # 幅(x) × 高さ(y, 浅いくぼみ: 深さ12mm) × 張り出し(z)
MAG_D, MAG_T = 15.4, 3.2               # 壁用磁石 Φ15×3mm

def boolean(a, b, op):
    return trimesh.boolean.boolean_manifold([a, b], operation=op)

def box(x0, x1, y0, y1, z0, z1):
    return trimesh.creation.box([x1 - x0, y1 - y0, z1 - z0], transform=T([(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2]))

# 本体: 上側は角ばらせ(ふちを付けるため)、下側の角だけ丸める
low = trimesh.creation.box([W - 16, Hh, Dp], transform=T([0, 0, Dp / 2]))
parts = [low, box(-W / 2, W / 2, 0, Hh / 2, 0, Dp), trimesh.creation.box([W, Hh - 16, Dp], transform=T([0, 0, Dp / 2]))]
for sx in (-1, 1):
    c = trimesh.creation.cylinder(radius=8, height=Dp, sections=48)
    c.apply_translation([sx * (W / 2 - 8), -Hh / 2 + 8, Dp / 2]); parts.append(c)
body = parts[0]
for p in parts[1:]:
    body = boolean(body, p, "union")

# くぼみ: 上が開いた箱 (x±43, z7〜33, 底の厚み6mm, 上面まで開く)
body = boolean(body, box(-43, 43, -Hh / 2 + 6, Hh / 2 + 1, 7, 33), "difference")

# 蓄光のふち: 上面に深さ2mm・幅3mmの溝を四角に彫って、同じ形の蓄光パーツで埋める
top = Hh / 2
outer = box(-49, 49, top - 2, top + 0.01, 1, Dp - 1)
inner = box(-46, 46, top - 3, top + 1, 4, Dp - 4)
rim = boolean(outer, inner, "difference")
body = boolean(body, rim, "difference")

# 裏の壁用磁石ポケット(裏面に開口、押し込んで接着)
for x in (-32, 32):
    for y in (0,):
        pk = trimesh.creation.cylinder(radius=MAG_D / 2, height=MAG_T + 0.01, sections=48)
        pk.apply_translation([x, y, MAG_T / 2 - 0.005])
        body = boolean(body, pk, "difference")

body.merge_vertices()
for name, m in [("wall_body_normal", body), ("wall_glow_rim", rim)]:
    m.export(OUT + name + ".stl")
    ex = m.bounds[1] - m.bounds[0]
    print(f"{name}: watertight={m.is_watertight} size={ex.round(1)} vol={m.volume/1000:.1f}cm3")
