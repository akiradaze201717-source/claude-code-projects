"""案3 玄関の鍵置き — パラメトリックSTL生成 (単位 mm)

キノコの森のジオラマ。奥に「鍵キノコ」3本(各かさ裏の左右に磁石ポケット2つ=鍵を最大6本)、
手前に小物皿、地面に蓄光の小結晶。かさ=蓄光。磁石(8×3mm)は印刷を途中で止めて入れる。
出力: key_body_normal.stl / key_glow_caps.stl / key_glow_crystals.stl
"""
import numpy as np
import trimesh
from trimesh.transformations import rotation_matrix as rot, translation_matrix as T

OUT = "/home/user/claude-code-projects/glow_tray/"
rng = np.random.default_rng(5)
W, D, H = 150.0, 100.0, 12.0          # 土台 150×100 厚さ12 (広く重く: 前に倒れない)
MAG_D, MAG_T = 8.3, 3.3               # 磁石 8×3mm のポケット(余裕込み)
MAG_FLOOR = 0.6                       # かさ裏から磁石までの床(薄いほど強く付く)

def boolean(a, b, op):
    return trimesh.boolean.boolean_manifold([a, b], operation=op)

def union_all(ms):
    out = ms[0]
    for m in ms[1:]:
        out = boolean(out, m, "union")
    return out

def rrect(w, d, r, z0, z1, cx=0.0, cy=0.0):
    h = z1 - z0; zc = (z0 + z1) / 2
    parts = [trimesh.creation.box([w, d - 2 * r, h], transform=T([cx, cy, zc])),
             trimesh.creation.box([w - 2 * r, d, h], transform=T([cx, cy, zc]))]
    for sx in (-1, 1):
        for sy in (-1, 1):
            c = trimesh.creation.cylinder(radius=r, height=h, sections=48)
            c.apply_translation([cx + sx * (w / 2 - r), cy + sy * (d / 2 - r), zc]); parts.append(c)
    return union_all(parts)

def crystal(x, y, z0, tilt, azim, r, length):
    shaft = trimesh.creation.cylinder(radius=r, height=length, sections=6); shaft.apply_translation([0, 0, length / 2])
    cone = trimesh.creation.cone(radius=r, height=r * 2.2, sections=6); cone.apply_translation([0, 0, length])
    c = boolean(shaft, cone, "union"); c.apply_translation([0, 0, -4])
    c.apply_transform(rot(np.radians(tilt), [0, 1, 0])); c.apply_transform(rot(np.radians(azim), [0, 0, 1]))
    c.apply_translation([x, y, z0]); return c

def cap_mesh(r):
    cap = trimesh.creation.icosphere(subdivisions=4); cap.apply_scale([r, r, r * 0.62])
    return boolean(cap, trimesh.creation.box([4 * r, 4 * r, r], transform=T([0, 0, r / 2 - r * 0.18])), "intersection")

# ---- 土台 + 手前の小物皿 ----
body = rrect(W, D, 16, 0, H)
dish = trimesh.creation.icosphere(subdivisions=4); dish.apply_scale([42, 20, 7]); dish.apply_translation([20, -29, H])
body = boolean(body, dish, "difference")

# ---- 鍵キノコ3本 (かさ裏の左右に磁石ポケット) ----
keys = [(-45, 26, 64, 14), (0, 30, 70, 15), (45, 26, 66, 14)]   # x, y, 茎の高さ(土台上), かさ半径
caps, pause = [], []
for (x, y, h, r) in keys:
    stem = trimesh.creation.cylinder(radius=4.2, height=h + 6, sections=28); stem.apply_translation([0, 0, (h + 6) / 2 - 6])
    stem.apply_translation([x, y, H])
    cap = cap_mesh(r); cap.apply_translation([0, 0, h - 2]); cap.apply_translation([x, y, H])
    # 磁石ポケット: かさの裏から MAG_FLOOR 上に、左右(x±8.5)の閉じた空洞 → 空洞の天井の高さで印刷を一時停止する
    under = H + h - 2 - r * 0.18
    z_floor = under + MAG_FLOOR
    for dx in (-8.5, 8.5):
        cav = trimesh.creation.cylinder(radius=MAG_D / 2, height=MAG_T, sections=32)
        cav.apply_translation([x + dx, y, z_floor + MAG_T / 2])
        cap = boolean(cap, cav, "difference")
    pause.append(round(z_floor + MAG_T, 1))
    body = boolean(body, stem, "union")
    caps.append(cap)
glow_caps = union_all(caps)

# ---- 飾りの小キノコ(通常色) ----
for (x, y, h, r) in [(-62, -8, 14, 7), (-58, 8, 20, 6), (62, -4, 16, 7), (66, 12, 12, 5)]:
    st = trimesh.creation.cylinder(radius=1.8, height=h + 5, sections=20); st.apply_translation([x, y, H + (h + 5) / 2 - 5])
    cp = cap_mesh(r); cp.apply_translation([x, y, H + h])
    body = union_all([body, st, cp])

# ---- 地面の蓄光小結晶(皿・キノコ・縁を避けてばらまく) ----
avoid = [(k[0], k[1]) for k in keys] + [(-62, -8), (-58, 8), (62, -4), (66, 12)]
cr, tries, left = [], 0, 18
while left and tries < 4000:
    tries += 1
    x, y = rng.uniform(-W / 2 + 10, W / 2 - 10), rng.uniform(-D / 2 + 10, D / 2 - 10)
    if (((x - 20) / 48) ** 2 + ((y + 29) / 26) ** 2) < 1: continue          # 皿
    if any((x - a) ** 2 + (y - b) ** 2 < 13 ** 2 for a, b in avoid): continue
    if any((x - c[0]) ** 2 + (y - c[1]) ** 2 < 8 ** 2 for c in cr): continue
    cr.append((x, y)); left -= 1
glow_crystals = union_all([crystal(x, y, H - 1.5, rng.uniform(0, 28), rng.uniform(0, 360), rng.uniform(1.5, 3.2), rng.uniform(7, 18)) for x, y in cr])

body = boolean(body, glow_caps, "difference")
body = boolean(body, glow_crystals, "difference")
body.merge_vertices()
for name, m in [("key_body_normal", body), ("key_glow_caps", glow_caps), ("key_glow_crystals", glow_crystals)]:
    m.export(OUT + name + ".stl")
    ex = m.bounds[1] - m.bounds[0]
    print(f"{name}: watertight={m.is_watertight} size={ex.round(1)} vol={m.volume/1000:.1f}cm3")
print("磁石を入れる一時停止の高さ(z mm, かさごと):", pause)
