"""案1 鉱石の洞窟型アクセサリートレー — パラメトリックSTL生成 (単位 mm)

出力 (同じ原点・同じ座標系。スライサーで3つ読み込み「1つのオブジェクト」として結合して色を割り当てる):
  body_normal.stl   通常PLA : 鉱石の土台 (皿・指輪かけの穴・ピアス穴付き)
  glow_crystals.stl 蓄光PLA : 結晶の群れ + 指輪かけ結晶 2本
  glow_rim.stl      蓄光PLA : 皿のふちのリング
"""
import numpy as np
import trimesh
from trimesh.transformations import rotation_matrix as rot, translation_matrix as trans

rng = np.random.default_rng(7)
H = 22.0                       # 土台の高さ
A, B = 56.0, 42.0              # 土台の外形 半径 (→ 約120×90)
DISH_C = np.array([-8.0, -7.0])  # 皿の中心 (xy)
DISH_A, DISH_B, DISH_D = 38.0, 27.0, 6.0  # 皿の半径x, y と深さ
RIM_W, RIM_D = 2.2, 2.0        # 蓄光リングの幅と埋め込み深さ

def boolean(a, b, op):
    return trimesh.boolean.boolean_manifold([a, b], operation=op)

# --- 土台: 少し歪めた楕円ブロック(岩っぽい外形) ---
ico = trimesh.creation.icosphere(subdivisions=4)
v = ico.vertices.copy()
noise = 1 + 0.07 * np.sin(5 * np.arctan2(v[:, 1], v[:, 0]) + rng.uniform(0, 6)) \
          + 0.04 * np.sin(9 * np.arctan2(v[:, 1], v[:, 0]) + rng.uniform(0, 6)) \
          + 0.03 * rng.standard_normal(len(v))
v[:, 0] *= A * noise
v[:, 1] *= B * noise
v[:, 2] *= H * 1.9 * (1 + 0.03 * rng.standard_normal(len(v)))
ico.vertices = v
blob = ico
# 平らな底(z=0)と平らな上面(z=H)で切る
box = trimesh.creation.box(extents=[400, 400, H], transform=trans([0, 0, H / 2]))
body = boolean(blob, box, "intersection")

# --- 皿 (すり鉢状) ---
dish = trimesh.creation.icosphere(subdivisions=4)
dish.apply_scale([DISH_A, DISH_B, DISH_D * 1.0])
dish.apply_translation([DISH_C[0], DISH_C[1], H])
body = boolean(body, dish, "difference")

# --- 蓄光リング(皿のふち): 溝を彫って別パーツにする ---
def ellipse_prism(a, b, z0, z1):
    s = trimesh.creation.cylinder(radius=1.0, height=z1 - z0, sections=96)
    s.apply_scale([a, b, 1])
    s.apply_translation([DISH_C[0], DISH_C[1], (z0 + z1) / 2])
    return s
# 皿の上端(z=H)での楕円: 球の断面なので半径=DISH_A,DISH_B
outer = ellipse_prism(DISH_A + RIM_W, DISH_B + RIM_W, H - RIM_D, H + 0.01)
inner = ellipse_prism(DISH_A - 0.0, DISH_B - 0.0, H - RIM_D - 1, H + 1)
rim = boolean(outer, inner, "difference")
rim = boolean(rim, dish, "difference")
body = boolean(body, rim, "difference")

# --- 結晶(六角柱+とがった先端) ---
def crystal(base_xy, tilt_deg, azim_deg, r, length, z0=None):
    shaft = trimesh.creation.cylinder(radius=r, height=length, sections=6)
    shaft.apply_translation([0, 0, length / 2])
    cone = trimesh.creation.cone(radius=r, height=r * 2.2, sections=6)
    cone.apply_translation([0, 0, length])
    c = trimesh.util.concatenate([shaft, cone])
    c = boolean(shaft, cone, "union")
    c.apply_translation([0, 0, -6])          # 土台に6mm埋め込む
    c.apply_transform(rot(np.radians(tilt_deg), [0, 1, 0]))
    c.apply_transform(rot(np.radians(azim_deg), [0, 0, 1]))
    c.apply_translation([base_xy[0], base_xy[1], (H - 3) if z0 is None else z0])
    return c

crystals = []
# 群生(右側): 太さ・高さ・傾きをばらす
cluster = [  # x, y, tilt, azim, r, len
    (42, -6, 12, 20, 6.5, 20), (49, 4, 18, 70, 5.0, 23), (44, 12, 10, -30, 4.0, 15),
    (51, -13, 25, -60, 4.5, 17), (38, 6, 20, 150, 3.5, 12), (47, -1, 8, 0, 7.5, 25),
    (54, 12, 28, 100, 3.2, 12), (36, -14, 22, -120, 3.0, 10),
]
for x, y, t, az, r, L in cluster:
    crystals.append(crystal((x, y), t, az, r, L))
# 指輪かけ: 細い結晶2本(直径 約6.4mm、高さ約28mm、皿の中に立つ)
ring_pegs = [(-14, -4), (-24, 4)]
for (x, y) in ring_pegs:
    # 皿の底面(球面)の高さから2mm埋め込んで立てる。先端は皿のふちより約10mm高い
    dx, dy = (x - DISH_C[0]) / DISH_A, (y - DISH_C[1]) / DISH_B
    floor_z = H - DISH_D * np.sqrt(1 - dx * dx - dy * dy)
    crystals.append(crystal((x, y), 0, 0, 3.2, H + 10 - floor_z + 10, z0=floor_z + 2))
# 散りばめ結晶: 皿の外側の土台の上に小さな結晶をばらまく(皿・ピアス穴・既存の群生を避ける)
hole_pts = [(-28 + i * 8.0, 27.5) for i in range(5)]
placed = [(x, y) for x, y, *_ in cluster] + ring_pegs + hole_pts
scatter = rng.random  # 乱数は上と同じ系列(固定シード)
n_scatter, tries = 22, 0
while n_scatter > 0 and tries < 4000:
    tries += 1
    x, y = rng.uniform(-A * 0.85, A * 0.85), rng.uniform(-B * 0.85, B * 0.85)
    if ((x / A) ** 2 + (y / B) ** 2) > 0.78:                      # 土台の縁に近すぎる
        continue
    if (((x - DISH_C[0]) / (DISH_A + RIM_W + 3)) ** 2 + ((y - DISH_C[1]) / (DISH_B + RIM_W + 3)) ** 2) < 1:  # 皿+リングの内側
        continue
    if any((x - px) ** 2 + (y - py) ** 2 < 6.0 ** 2 for px, py in placed):
        continue
    r = rng.uniform(1.3, 3.0)
    L = rng.uniform(5, 13) * (1 + r / 6)
    crystals.append(crystal((x, y), rng.uniform(0, 30), rng.uniform(0, 360), r, L))
    placed.append((x, y)); n_scatter -= 1
print("scattered:", 22 - n_scatter)
glow_crystals = crystals[0]
for c in crystals[1:]:
    glow_crystals = boolean(glow_crystals, c, "union")
# 皿の内側に出る部分以外は土台から抜く(蓄光と通常を重ならせない)
body = boolean(body, glow_crystals, "difference")

# --- ピアス穴: 後ろの張り出し部に5個 (直径1.6mm, 深さ9mm, 8mm間隔) ---
for i in range(5):
    x = -28 + i * 8.0
    y = 27.5 + 0.8 * np.sin(i)          # 少しゆらす
    hole = trimesh.creation.cylinder(radius=0.8, height=9, sections=16)
    hole.apply_translation([x, y, H - 4.5 + 0.01])
    body = boolean(body, hole, "difference")

body.merge_vertices()
for name, m in [("body_normal", body), ("glow_crystals", glow_crystals), ("glow_rim", rim)]:
    m.export(f"/home/user/claude-code-projects/glow_tray/{name}.stl")
    ex = m.bounds[1] - m.bounds[0]
    print(f"{name}: watertight={m.is_watertight} size={ex.round(1)} vol={m.volume/1000:.1f}cm3")
