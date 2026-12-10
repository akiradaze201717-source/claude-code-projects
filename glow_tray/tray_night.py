"""案2 枕元のナイトトレー — パラメトリックSTL生成 (単位 mm)

区画(トレー内, x右・y奥):
  手前左  スマホ横置き 160×78 (左端に充電ポート)   後ろ  メガネ溝 148×30
  右奥    腕時計の結晶まくら(水平の六角柱)        右手前 小物皿(楕円)
仕切りに立つキノコ5本。かさ=蓄光、トレーのふち・四隅の小結晶=蓄光。
出力: night_body_normal.stl / night_glow_caps.stl / night_glow_rim.stl
"""
import numpy as np
import trimesh
from trimesh.transformations import rotation_matrix as rot

OUT = "/home/user/claude-code-projects/glow_tray/"
rng = np.random.default_rng(11)
W, D, H = 220.0, 120.0, 18.0        # トレー外形 と 土台の高さ
CR = 12.0                           # 角の丸み
WALL = 5.0
RIM_W, RIM_D = 2.5, 2.0

def boolean(a, b, op):
    return trimesh.boolean.boolean_manifold([a, b], operation=op)

def union_all(ms):
    out = ms[0]
    for m in ms[1:]:
        out = boolean(out, m, "union")
    return out

def rrect(w, d, r, z0, z1, cx=0.0, cy=0.0):
    """角丸の長方形の柱 (箱+円柱で作る)"""
    h = z1 - z0
    parts = [trimesh.creation.box([w, d - 2 * r, h], transform=trimesh.transformations.translation_matrix([cx, cy, (z0 + z1) / 2])),
             trimesh.creation.box([w - 2 * r, d, h], transform=trimesh.transformations.translation_matrix([cx, cy, (z0 + z1) / 2]))]
    for sx in (-1, 1):
        for sy in (-1, 1):
            c = trimesh.creation.cylinder(radius=r, height=h, sections=48)
            c.apply_translation([cx + sx * (w / 2 - r), cy + sy * (d / 2 - r), (z0 + z1) / 2])
            parts.append(c)
    return union_all(parts)

def crystal(x, y, z0, tilt, azim, r, length):
    shaft = trimesh.creation.cylinder(radius=r, height=length, sections=6)
    shaft.apply_translation([0, 0, length / 2])
    cone = trimesh.creation.cone(radius=r, height=r * 2.2, sections=6)
    cone.apply_translation([0, 0, length])
    c = boolean(shaft, cone, "union")
    c.apply_translation([0, 0, -5])
    c.apply_transform(rot(np.radians(tilt), [0, 1, 0]))
    c.apply_transform(rot(np.radians(azim), [0, 0, 1]))
    c.apply_translation([x, y, z0])
    return c

# ---- 土台 ----
body = rrect(W, D, CR, 0, H)

# ---- 区画(凹み) ----
cuts = []
cuts.append(rrect(160, 78, 8, H - 6, H + 1, cx=-21, cy=-17))            # スマホ(深さ6) x[-101,59] y[-56,22]
cuts.append(rrect(148, 30, 12, H - 10, H + 1, cx=-27, cy=41))           # メガネ溝(深さ10) x[-101,47] y[26,56]
dish = trimesh.creation.icosphere(subdivisions=4)
dish.apply_scale([20, 28, 9]); dish.apply_translation([86, -27, H])    # 小物皿(深さ9のすり鉢)
cuts.append(dish)
# 充電ポート(3か所): コネクタ用ポケット(21×16, 深さ11)と、外壁を抜ける幅10mmの通路(上から落とし込める)
#   ポート1 スマホ(左壁・手前)  ポート2 メガネ溝の左端(左壁・奥: 時計・イヤホンなど)  ポート3 小物皿の右(右壁: 予備)
PORTS = [(-91, -17, -1), (-91, 41, -1), (94, -27, +1)]   # ポケット中心x, y, 出口の向き(-1=左壁,+1=右壁)
for px, py, sx in PORTS:
    cuts.append(rrect(21, 16, 3, H - 11, H + 1, cx=px, cy=py))
    cuts.append(rrect(18, 10, 3, H - 9, H + 1, cx=sx * (W / 2 - 5), cy=py))
    cuts.append(trimesh.creation.box([12, 10, 9.5], transform=trimesh.transformations.translation_matrix([sx * (W / 2), py, H - 9 + 4.75 + 0.01])))
for c in cuts:
    body = boolean(body, c, "difference")

# ---- 腕時計の結晶まくら (水平の六角柱+両端が尖る) ----
L, PR = 26.0, 14.0
shaft = trimesh.creation.cylinder(radius=PR, height=L, sections=6)
tipA = trimesh.creation.cone(radius=PR, height=9, sections=6); tipA.apply_translation([0, 0, L / 2])
tipB = tipA.copy(); tipB.apply_transform(rot(np.pi, [1, 0, 0]))
pillow = union_all([shaft, tipA, tipB])
pillow.apply_transform(rot(np.pi / 2, [1, 0, 0]))     # 軸をy方向へ
pillow.apply_transform(rot(np.pi / 6, [0, 1, 0]))     # 底に平らな面が来るよう回す
pillow.apply_translation([86, 31, H + PR * 0.866 - 1.5])
body = boolean(body, pillow, "union") if False else union_all([body, pillow])

# ---- キノコ ----
mush = [  # x, y, 茎の高さ(土台上), かさの半径
    (-78, 24, 34, 12), (-12, 24, 42, 13), (36, 24, 30, 10), (62, -34, 40, 12), (62, 8, 33, 10)]
caps = []
for (x, y, h, r) in mush:
    tilt = rng.uniform(-5, 5)
    stem = trimesh.creation.cylinder(radius=3.4, height=h + 6, sections=24)
    stem.apply_translation([0, 0, (h + 6) / 2 - 6])
    stem.apply_transform(rot(np.radians(tilt), [0, 1, 0]))
    stem.apply_translation([x, y, H])
    cap = trimesh.creation.icosphere(subdivisions=4)
    cap.apply_scale([r, r, r * 0.62])
    cap = boolean(cap, trimesh.creation.box([4 * r, 4 * r, r], transform=trimesh.transformations.translation_matrix([0, 0, r / 2 - r * 0.18])), "intersection")
    cap.apply_translation([0, 0, h - 2])
    cap.apply_transform(rot(np.radians(tilt), [0, 1, 0]))
    cap.apply_translation([x, y, H])
    body = boolean(body, stem, "union")
    caps.append(cap)
glow_caps = union_all(caps)

# ---- 蓄光ふち + 四隅の小結晶 ----
rim = boolean(rrect(W - 2 * 1.25, D - 2 * 1.25, CR - 1.25, H - RIM_D, H + 0.01),
              rrect(W - 2 * 3.75, D - 2 * 3.75, CR - 3.75, H - RIM_D - 1, H + 1), "difference")
corner = []
for sx in (-1, 1):
    for sy in (-1, 1):
        cx, cy = sx * (W / 2 - 9), sy * (D / 2 - 9)
        for k in range(4):
            ang = np.degrees(np.arctan2(sy, sx)) + rng.uniform(-35, 35)
            ox, oy = rng.uniform(-3, 3), rng.uniform(-3, 3)
            corner.append(crystal(cx + ox, cy + oy, H - 1.5, rng.uniform(5, 30), ang, rng.uniform(1.6, 3.2), rng.uniform(8, 20)))
glow_rim = union_all([rim] + corner)

# 蓄光と通常が重ならないよう土台から抜く
body = boolean(body, glow_caps, "difference")
body = boolean(body, glow_rim, "difference")
body.merge_vertices()

for name, m in [("night_body_normal", body), ("night_glow_caps", glow_caps), ("night_glow_rim", glow_rim)]:
    m.export(OUT + name + ".stl")
    ex = m.bounds[1] - m.bounds[0]
    print(f"{name}: watertight={m.is_watertight} size={ex.round(1)} vol={m.volume/1000:.1f}cm3 pieces={len(m.split(only_watertight=False))}")
