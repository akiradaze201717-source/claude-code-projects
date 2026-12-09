"""LEDキャンドル(φ30 x 高さ30)用 正二十面体ランタン STL生成
- 底: 閉じた床板 + LED位置決めリング(LEDは床に直接置く)
- 上: 頂点側をカットし、円形の穴(φHOLE_D)のある板を付ける(LEDの出し入れ口)
"""
import numpy as np, trimesh
from shapely.geometry import Polygon

R = 40.0          # 外接球半径 [mm]
WALL = 2.4        # 壁厚 [mm]
CUT = 17.7        # 上下の頂点から切り落とす深さ [mm](上下対称)
HOLE_D = 34.0     # 上の円形の出し入れ穴 [mm] (LED φ30 + 余裕)
LED_D = 30.0      # LEDの直径 [mm]
RING_CLR = 0.75   # 位置決めリングとLEDの片側すき間 [mm]
RING_T = 1.8      # 位置決めリングの厚み [mm]
RING_H = 4.0      # 位置決めリングの高さ [mm]
WIN = 0.58        # 窓の大きさ(面に対する比率)

ico = trimesh.creation.icosahedron()
ico.apply_scale(R / np.linalg.norm(ico.vertices[0]))
ico.apply_transform(trimesh.geometry.align_vectors(ico.vertices[0], [0, 0, -1]))
zmin, zmax = ico.vertices[:, 2].min(), ico.vertices[:, 2].max()
zc, zt = zmin + CUT, zmax - CUT          # 下・上のカット面

inr = np.abs(ico.face_normals[0] @ ico.triangles[0][0])      # 内接球半径
inner = ico.copy(); inner.apply_scale((inr - WALL) / inr)

big = 400
def slab(z0, z1):
    b = trimesh.creation.box([big, big, z1 - z0]); b.apply_translation([0, 0, (z0 + z1) / 2]); return b

# 殻: 上下をカットし、内側をくり抜く(上下とも開口)
body = ico.intersection(slab(zc, zt), engine="manifold").difference(inner, engine="manifold")

# 窓(上下の端に近い面は強度のため除く)
for tri, n in zip(ico.triangles, ico.face_normals):
    c = tri.mean(axis=0)
    if c[2] < zc + 8 or c[2] > zt - 6:
        continue
    pts = c + (tri - c) * WIN
    u = tri[1] - tri[0]; u /= np.linalg.norm(u)
    w = np.cross(n, u)
    loc = np.array([[(p - c) @ u, (p - c) @ w] for p in pts])
    prism = trimesh.creation.extrude_polygon(Polygon(loc), 2 * WALL + 6)
    T = np.eye(4); T[:3, 0], T[:3, 1], T[:3, 2], T[:3, 3] = u, w, n, c - n * (WALL + 3)
    prism.apply_transform(T)
    body = body.difference(prism, engine="manifold")

# 床板(閉じる)
body = body.union(ico.intersection(slab(zc, zc + WALL), engine="manifold"), engine="manifold")
# LED位置決めリング(床の上)
r_in = LED_D / 2 + RING_CLR
ring = trimesh.creation.annulus(r_min=r_in, r_max=r_in + RING_T, height=RING_H, sections=96)
ring.apply_translation([0, 0, zc + WALL + RING_H / 2 - 0.01])
body = body.union(ring, engine="manifold")
# 上の板 + 円形の出し入れ穴
top = ico.intersection(slab(zt - WALL, zt), engine="manifold")
hole = trimesh.creation.cylinder(radius=HOLE_D / 2, height=3 * WALL, sections=96)
hole.apply_translation([0, 0, zt - WALL / 2])
body = body.union(top, engine="manifold").difference(hole, engine="manifold")

body.apply_translation([0, 0, -body.bounds[0][2]])
print("watertight:", body.is_watertight, " size[mm]:", np.round(body.extents, 1),
      " volume[cm3]:", round(body.volume / 1000, 2))
body.export("candle_lantern.stl")
