"""LEDキャンドル(φ30 x 高さ30)用 正二十面体ランタン STL生成"""
import numpy as np, trimesh
from shapely.geometry import Polygon

R = 40.0        # 外接球半径 [mm]
WALL = 2.4      # 壁厚 [mm]
CUT = 17.7      # 下の頂点から切り落とす深さ [mm]
HOLE_D = 34.0   # 円形の差し込み穴径 [mm] (LED φ30 + 余裕)
LED_D, LED_H = 30.0, 30.0   # LEDキャンドルの直径・高さ [mm]
CLAW_N = 3        # 爪の本数
CLAW_W = 7.0      # 爪の幅 [mm]
CLAW_T = 1.2      # 爪の厚み [mm]
CLAW_SEAT = 16.0  # LED底面の高さ [mm]。空洞が上で狭くなるため上限は約18
CLAW_HOOK = 0.6   # LED上面の縁にかかる量 [mm]
NOTCH_R = 3.5     # LED取り外し用の指かけ切り欠き半径 [mm]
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
# 爪と爪の間(60°,180°,300°)に指かけ切り欠きを開ける: LEDの底の縁に指が届く
for k in range(3):
    ang = np.radians(60 + 120 * k)
    notch = trimesh.creation.cylinder(radius=NOTCH_R, height=3 * WALL, sections=48)
    notch.apply_translation([(HOLE_D / 2 + 1.0) * np.cos(ang), (HOLE_D / 2 + 1.0) * np.sin(ang), zc + WALL / 2])
    body = body.difference(notch, engine="manifold")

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

# スナップ爪: 穴の縁から立ち上げ、先端の段差でLEDの底を下から支える(下から押し込むとパチッと入る)
r0 = HOLE_D / 2
z_base = WALL
zs = CLAW_SEAT                         # LED底面の高さ(爪の段差上面)
rin = LED_D / 2 - CLAW_HOOK            # 段差の内側半径(LED底の縁に重なる)
prof = Polygon([(r0, z_base), (r0 + CLAW_T, z_base), (r0 + CLAW_T, zs + 8), (r0, zs + 8),
                (r0, zs - 0.7), (rin, zs),            # 上面: 内側がわずかに高い(強く引けば外せる)
                (rin, zs - 1.0), (r0, zs - 3.8)])      # 下面: ゆるい傾斜(押し込みやすい)
for k in range(CLAW_N):
    claw = trimesh.creation.extrude_polygon(prof, CLAW_W)
    claw.apply_transform(trimesh.transformations.rotation_matrix(np.pi / 2, [1, 0, 0]))
    claw.apply_translation([0, CLAW_W / 2, 0])
    claw.apply_transform(trimesh.transformations.rotation_matrix(2 * np.pi * k / CLAW_N, [0, 0, 1]))
    body = body.union(claw, engine="manifold")
print("watertight:", body.is_watertight, " size[mm]:", np.round(body.extents, 1),
      " volume[cm3]:", round(body.volume / 1000, 2))
body.export("candle_lantern.stl")
