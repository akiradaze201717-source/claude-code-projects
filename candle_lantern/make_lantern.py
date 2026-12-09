"""LEDキャンドル(φ30 x 高さ30)用 正二十面体ランタン + 受け皿(バヨネット式) STL生成
出力: candle_lantern.stl (本体) / candle_tray.stl (LEDを乗せる受け皿)
受け皿は下から差し込み60°回して固定。LEDは皿に乗るので浮かず、持ち上げても一緒に運べる。
"""
import numpy as np, trimesh
from shapely.geometry import Polygon

# --- 本体 ---
R = 40.0          # 外接球半径 [mm]
WALL = 2.4        # 壁厚 [mm]
CUT = 17.7        # 下の頂点から切り落とす深さ [mm]
WIN = 0.58        # 窓の大きさ(面に対する比率)
PT = 5.0          # 床板の厚み [mm]
CB = 2.6          # 床板下面の皿はめ込み(座ぐり)の深さ [mm]
# --- 受け皿 ---
LED_D = 30.0
HOLE_D = 34.0     # 床板の円形の穴(皿のプラグが通る)
PLUG_D = 33.6     # プラグ直径(穴との隙間 片側0.2mm)
FLANGE_D = 41.6   # 皿のつば直径
CB_D = 42.2       # 座ぐり直径(つばとの隙間 片側0.3mm)
SLOT_W, SLOT_R = 8.6, 20.0   # 差し込み用スロットの幅・半径
TAB_W, TAB_R, TAB_T = 8.0, 19.6, 1.2   # 引っかけ爪の幅・外半径・厚み
FL_T = 2.5        # つばの厚み
POCKET_D, POCKET_H = 31.5, 1.0         # LED位置決めの凹み
ANG = (0, 120, 240)

def cyl(r, z0, z1, sec=96):
    c = trimesh.creation.cylinder(radius=r, height=z1 - z0, sections=sec); c.apply_translation([0, 0, (z0 + z1) / 2]); return c
def rbox(length, width, z0, z1, ang_deg, r_start=0.0):
    b = trimesh.creation.box([length, width, z1 - z0])
    b.apply_translation([r_start + length / 2, 0, (z0 + z1) / 2])
    b.apply_transform(trimesh.transformations.rotation_matrix(np.radians(ang_deg), [0, 0, 1])); return b
def union(*ms):
    out = ms[0]
    for m in ms[1:]: out = out.union(m, engine="manifold")
    return out
def diff(a, *bs):
    for b in bs: a = a.difference(b, engine="manifold")
    return a

ico = trimesh.creation.icosahedron()
ico.apply_scale(R / np.linalg.norm(ico.vertices[0]))
ico.apply_transform(trimesh.geometry.align_vectors(ico.vertices[0], [0, 0, -1]))
zmin = ico.vertices[:, 2].min(); zc = zmin + CUT
inr = np.abs(ico.face_normals[0] @ ico.triangles[0][0])
inner = ico.copy(); inner.apply_scale((inr - WALL) / inr)

big = 400
def slab(z0, z1):
    b = trimesh.creation.box([big, big, z1 - z0]); b.apply_translation([0, 0, (z0 + z1) / 2]); return b

body = ico.intersection(slab(zc, 100), engine="manifold").difference(inner, engine="manifold")
for tri, n in zip(ico.triangles, ico.face_normals):          # 窓
    c = tri.mean(axis=0)
    if c[2] < zc + 8: continue
    pts = c + (tri - c) * WIN
    u = tri[1] - tri[0]; u /= np.linalg.norm(u); w = np.cross(n, u)
    loc = np.array([[(p - c) @ u, (p - c) @ w] for p in pts])
    prism = trimesh.creation.extrude_polygon(Polygon(loc), 2 * WALL + 6)
    T = np.eye(4); T[:3, 0], T[:3, 1], T[:3, 2], T[:3, 3] = u, w, n, c - n * (WALL + 3)
    prism.apply_transform(T); body = diff(body, prism)

floor = ico.intersection(slab(zc, zc + PT), engine="manifold")        # 床板
body = union(body, floor)
cuts = [cyl(HOLE_D / 2, zc - 1, zc + PT + 1), cyl(CB_D / 2, zc - 1, zc + CB)]   # 穴 + 座ぐり
cuts += [rbox(SLOT_R, SLOT_W, zc - 1, zc + PT + 1, a) for a in ANG]              # スロット
body = diff(body, *cuts)
body.apply_translation([0, 0, -body.bounds[0][2]])

# --- 受け皿 (底面 z=0 = 本体底面と同じ高さ) ---
tab_z0, tab_z1 = PT + 0.1, PT + 0.1 + TAB_T
tray = union(cyl(FLANGE_D / 2, 0, FL_T), cyl(PLUG_D / 2, 0, tab_z1),
             *[rbox(TAB_R - 15, TAB_W, tab_z0, tab_z1, a, 15) for a in ANG])
tray = diff(tray, cyl(POCKET_D / 2, tab_z1 - POCKET_H, tab_z1 + 1))

for name, m in (("candle_lantern", body), ("candle_tray", tray)):
    print(f"{name}: watertight={m.is_watertight} size[mm]={np.round(m.extents,1)} vol[cm3]={m.volume/1000:.2f}")
    m.export(f"{name}.stl")
