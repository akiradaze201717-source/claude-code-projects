"""LEDキャンドル(φ30 x 高さ30)用 正二十面体ランタン STL生成"""
import numpy as np, trimesh
from shapely.geometry import Polygon

R = 40.0        # 外接球半径 [mm]
WALL = 2.4      # 壁厚 [mm]
CUT = 17.7      # 下の頂点から切り落とす深さ [mm]
HOLE_D = 34.0   # 円形の差し込み穴径 [mm] (LED φ30 + 余裕)
WIN = 0.58      # 窓の大きさ(面に対する比率)

ico = trimesh.creation.icosahedron()
ico.apply_scale(R / np.linalg.norm(ico.vertices[0]))
# 頂点を真下(-Z)に向ける
v = ico.vertices[0]
ico.apply_transform(trimesh.geometry.align_vectors(v, [0, 0, -1]))
zmin = ico.vertices[:, 2].min()

inr = np.abs(ico.face_normals[0] @ ico.triangles[0][0])      # 内接球半径
inner = ico.copy(); inner.apply_scale((inr - WALL) / inr)

big = 400
cutbox = trimesh.creation.box([big, big, big])
cutbox.apply_translation([0, 0, zmin + CUT + big / 2])
body = ico.intersection(cutbox, engine="manifold").difference(inner, engine="manifold")

# 底板(厚さWALL)を足して、中央に円形の差し込み穴を開ける
zc = zmin + CUT
slab = trimesh.creation.box([big, big, WALL]); slab.apply_translation([0, 0, zc + WALL / 2])
plate = ico.intersection(slab, engine="manifold")
hole = trimesh.creation.cylinder(radius=HOLE_D / 2, height=3 * WALL, sections=96)
hole.apply_translation([0, 0, zc + WALL / 2])
body = body.union(plate, engine="manifold").difference(hole, engine="manifold")

# 窓: 底に近い面(下側5面)以外に三角形の穴を開ける
for tri, n in zip(ico.triangles, ico.face_normals):
    c = tri.mean(axis=0)
    if c[2] < zc + 8:      # 底付近は強度のため窓なし
        continue
    pts = c + (tri - c) * WIN
    # 面内2軸で局所座標を作って三角柱を押し出す
    u = (tri[1] - tri[0]); u /= np.linalg.norm(u)
    w = np.cross(n, u)
    loc = np.array([[(p - c) @ u, (p - c) @ w] for p in pts])
    prism = trimesh.creation.extrude_polygon(
        Polygon(loc), 2 * WALL + 6)
    T = np.eye(4); T[:3, 0], T[:3, 1], T[:3, 2], T[:3, 3] = u, w, n, c - n * (WALL + 3)
    prism.apply_transform(T)
    body = body.difference(prism, engine="manifold")

# 底面が Z=0 になるよう移動
body.apply_translation([0, 0, -body.bounds[0][2]])
print("watertight:", body.is_watertight, " size[mm]:", np.round(body.extents, 1),
      " volume[cm3]:", round(body.volume / 1000, 2))
body.export("candle_lantern.stl")
