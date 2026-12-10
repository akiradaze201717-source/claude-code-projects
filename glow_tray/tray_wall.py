"""案4 壁掛けの小物トレー(浅型・まわり全部が蓄光) — パラメトリックSTL生成 (単位 mm)

鉄のドアなどにくっつける、浅いくぼみだけの小さなトレー。くぼみの底から上の「まわりの壁」を全部蓄光PLAにする。
底の面を下にして印刷する(印刷向きで出力): 下10mmが通常PLA、10mmから上が蓄光PLA → 色替えは1回だけ。
裏(壁側)の側面に壁用磁石(Φ12×3mm)を3個はめ込む(側面に開口、押し込んで接着)。
出力: wall_body_normal.stl / wall_glow_rim.stl
"""
import numpy as np
import trimesh
from trimesh.transformations import translation_matrix as T, rotation_matrix as rot

OUT = "/home/user/claude-code-projects/glow_tray/"
W, Hh, Dp = 100.0, 16.0, 40.0          # 幅(x) × 高さ(y) × 張り出し(z)  [取り付け状態]
FLOOR_Y = 2.0                          # くぼみの底の高さ(y)。底より上=蓄光のかべ(厚さ 6mm)
MAG_D, MAG_T = 12.4, 3.2               # 壁用磁石 Φ12×3mm のポケット

def boolean(a, b, op):
    return trimesh.boolean.boolean_manifold([a, b], operation=op)

def box(x0, x1, y0, y1, z0, z1):
    return trimesh.creation.box([x1 - x0, y1 - y0, z1 - z0], transform=T([(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2]))

# 本体: 上側は角ばらせ、下側の角だけ丸める
parts = [trimesh.creation.box([W - 12, Hh, Dp], transform=T([0, 0, Dp / 2])),
         box(-W / 2, W / 2, 0, Hh / 2, 0, Dp),
         trimesh.creation.box([W, Hh - 12, Dp], transform=T([0, 0, Dp / 2]))]
for sx in (-1, 1):
    c = trimesh.creation.cylinder(radius=6, height=Dp, sections=48)
    c.apply_translation([sx * (W / 2 - 6), -Hh / 2 + 6, Dp / 2]); parts.append(c)
block = parts[0]
for p in parts[1:]:
    block = boolean(block, p, "union")

# 壁用磁石ポケット (z=0の裏面に開口)
for x in (-30, 0, 30):
    pk = trimesh.creation.cylinder(radius=MAG_D / 2, height=MAG_T + 0.01, sections=48)
    pk.apply_translation([x, 0, MAG_T / 2 - 0.005])
    block = boolean(block, pk, "difference")

# くぼみ(深さ = Hh/2 - FLOOR_Y = 6mm)
block = boolean(block, box(-43, 43, FLOOR_Y, Hh / 2 + 1, 7, 33), "difference")

# 底より下=通常PLA、底より上(まわりの壁)=蓄光PLA
base = boolean(block, box(-60, 60, -Hh, FLOOR_Y, -1, Dp + 1), "intersection")
walls = boolean(block, box(-60, 60, FLOOR_Y, Hh, -1, Dp + 1), "intersection")

# 印刷向きへ: 取り付け時の上(+y)を印刷の上(+z)にする。 (x,y,z) -> (x, -z, y + Hh/2)
M = rot(np.pi / 2, [1, 0, 0]); M[2, 3] = Hh / 2
for m in (base, walls):
    m.apply_transform(M)
    m.apply_translation([0, Dp, 0])       # 手前側が y>=0 になるよう移動
base.merge_vertices()
for name, m in [("wall_body_normal", base), ("wall_glow_rim", walls)]:
    m.export(OUT + name + ".stl")
    ex = m.bounds[1] - m.bounds[0]
    print(f"{name}: watertight={m.is_watertight} size={ex.round(1)} vol={m.volume/1000:.1f}cm3")
print(f"色替え(通常→蓄光)の高さ: z={FLOOR_Y + Hh / 2:.1f}mm / くぼみの深さ {Hh / 2 - FLOOR_Y:.0f}mm")
