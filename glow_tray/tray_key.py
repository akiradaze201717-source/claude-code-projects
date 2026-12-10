"""案3 玄関の鍵置き(壁掛け型) — パラメトリックSTL生成 (単位 mm)

鉄のドアにくっつける壁掛け。板の裏(z=0, 印刷では底)に壁用磁石(Φ15×3mm)を4個はめ込む。
板から横に張り出す「棚キノコ」3本(半円形のかさ)。かさの下面(取り付けた状態で下を向く面)の
すぐ内側に鍵用磁石(8×3mm)を左右2個ずつ入れる。その下に鍵をぶら下げる。
下には小物棚(皿付き)。かさ=蓄光、板の表の小結晶=蓄光。

座標(印刷向き): 板は平置き(裏=z0)、張り出す向き=+z、取り付けた状態の「上」=+y。
出力: key_body_normal.stl / key_glow_caps.stl / key_glow_crystals.stl
"""
import numpy as np
import trimesh
from trimesh.transformations import rotation_matrix as rot, translation_matrix as T

OUT = "/home/user/claude-code-projects/glow_tray/"
rng = np.random.default_rng(5)
W, D, TH = 150.0, 100.0, 10.0           # 板 150×100 厚さ10 (y=上下)
WALL_MAG_D, WALL_MAG_T = 15.4, 3.2      # 壁用磁石 Φ15×3mm のポケット(裏面に開口)
MAG_X, MAG_Y, MAG_Z = 8.4, 3.4, 8.4     # 鍵用磁石 8×3mm の箱ポケット(x幅,y厚,z高さ)
MAG_FLOOR = 0.6                         # かさ下面から磁石までの壁(薄いほど強い)
MAG_ZC = 14.0                           # 磁石の中心 板の表面からの距離

def boolean(a, b, op):
    return trimesh.boolean.boolean_manifold([a, b], operation=op)

def union_all(ms):
    out = ms[0]
    for m in ms[1:]:
        out = boolean(out, m, "union")
    return out

def rrect(w, d, r, z0, z1):
    h = z1 - z0; zc = (z0 + z1) / 2
    parts = [trimesh.creation.box([w, d - 2 * r, h], transform=T([0, 0, zc])),
             trimesh.creation.box([w - 2 * r, d, h], transform=T([0, 0, zc]))]
    for sx in (-1, 1):
        for sy in (-1, 1):
            c = trimesh.creation.cylinder(radius=r, height=h, sections=48)
            c.apply_translation([sx * (w / 2 - r), sy * (d / 2 - r), zc]); parts.append(c)
    return union_all(parts)

def crystal(x, y, z0, tilt, azim, r, length):
    shaft = trimesh.creation.cylinder(radius=r, height=length, sections=6); shaft.apply_translation([0, 0, length / 2])
    cone = trimesh.creation.cone(radius=r, height=r * 2.2, sections=6); cone.apply_translation([0, 0, length])
    c = boolean(shaft, cone, "union"); c.apply_translation([0, 0, -4])
    c.apply_transform(rot(np.radians(tilt), [0, 1, 0])); c.apply_transform(rot(np.radians(azim), [0, 0, 1]))
    c.apply_translation([x, y, z0]); return c

def bracket(x0, y0, a, b, c):
    """棚キノコ: 板(z=TH)から+z方向へ張り出す半楕円体。下面は y=y0 の平面(取り付け後は下向き)。
    zが増えるほど断面が小さくなるのでサポート不要。"""
    e = trimesh.creation.icosphere(subdivisions=4); e.apply_scale([a, b, c])   # 半楕円体: yは下面(y0)から上へb, zは板からc張り出す
    e.apply_translation([x0, y0, TH])
    cutter = trimesh.creation.box([4 * a, 2 * b + 2, 2 * c], transform=T([x0, y0 + b + 1, TH + c - 1.0]))
    return boolean(e, cutter, "intersection")

# ---- 板 + 裏の壁用磁石ポケット(4個、裏面に開口: 磁石を押し込み接着) ----
body = rrect(W, D, 16, 0, TH)
for (x, y) in [(-48, 26), (48, 26), (-48, -26), (48, -26)]:
    pk = trimesh.creation.cylinder(radius=WALL_MAG_D / 2, height=WALL_MAG_T + 0.01, sections=48)
    pk.apply_translation([x, y, WALL_MAG_T / 2 - 0.005])
    body = boolean(body, pk, "difference")

# ---- 鍵用の棚キノコ3本 ----
fungi = [(-50, 18, 22, 12), (0, 28, 22, 12), (50, 18, 22, 12)]    # x, 下面のy, 幅の半径a, 厚みb
caps = []
for (x0, y0, a, b) in fungi:
    cap = bracket(x0, y0, a, b, 34)
    for dx in (-8.5, 8.5):    # 鍵磁石ポケット: 閉じた箱の空洞(板表面からz=MAG_ZC±4.2)
        pk = trimesh.creation.box([MAG_X, MAG_Y, MAG_Z], transform=T([x0 + dx, y0 + MAG_FLOOR + MAG_Y / 2, TH + MAG_ZC]))
        cap = boolean(cap, pk, "difference")
    caps.append(cap)
glow_caps = union_all(caps)
PAUSE_Z = TH + MAG_ZC + MAG_Z / 2      # 全部同じ高さ: ここで一時停止して磁石を入れる

# ---- 手前下の小物棚(皿付き): 印鑑・ICカード・マスクなど ----
shelf = bracket(15, -38, 40, 14, 40)
dish = trimesh.creation.icosphere(subdivisions=4); dish.apply_scale([30, 9, 22]); dish.apply_translation([15, -38 + 14 + 3, TH + 22])
shelf = boolean(shelf, dish, "difference")
body = union_all([body, shelf])

# ---- 板の表に蓄光小結晶(キノコ・棚・縁を避ける) ----
cr, tries, left = [], 0, 16
while left and tries < 4000:
    tries += 1
    x, y = rng.uniform(-W / 2 + 12, W / 2 - 12), rng.uniform(-D / 2 + 12, D / 2 - 12)
    if any(abs(x - fx) < 30 and fy - 4 <= y <= fy + 20 for fx, fy, *_ in fungi): continue   # キノコの足元
    if abs(x - 15) < 46 and y < -22: continue                                              # 棚
    if any((x - c[0]) ** 2 + (y - c[1]) ** 2 < 9 ** 2 for c in cr): continue
    cr.append((x, y)); left -= 1
glow_crystals = union_all([crystal(x, y, TH - 1.5, rng.uniform(0, 25), rng.uniform(0, 360), rng.uniform(1.5, 3.0), rng.uniform(6, 14)) for x, y in cr])

body = boolean(body, glow_caps, "difference")
body = boolean(body, glow_crystals, "difference")
body.merge_vertices()
for name, m in [("key_body_normal", body), ("key_glow_caps", glow_caps), ("key_glow_crystals", glow_crystals)]:
    m.export(OUT + name + ".stl")
    ex = m.bounds[1] - m.bounds[0]
    print(f"{name}: watertight={m.is_watertight} size={ex.round(1)} vol={m.volume/1000:.1f}cm3")
print(f"鍵用磁石を入れる一時停止の高さ: z={PAUSE_Z:.1f}mm (3本とも同じ) / 壁用磁石Φ15×3 4個(裏面)")
