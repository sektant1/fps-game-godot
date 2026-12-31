"""Rebuild the original AW view mesh with blender -b -t 4 -P tools/arctic_view.py."""

from math import cos, sin, tau
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
materials = []
for name, color, metal, rough in [
    ("Olive", "64694b", 0.12, 0.58),
    ("Blued", "333941", 0.77, 0.31),
    ("Parkerized", "50565c", 0.63, 0.42),
    ("Rubber", "1a1d20", 0.04, 0.64),
    ("Steel", "898e92", 0.84, 0.26),
    ("Ivory", "ddd7b9", 0.15, 0.38),
    ("Index", "ce6236", 0.28, 0.46),
    ("Recess", "090b0e", 0.01, 0.87),
]:
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = [
        ((k / 255 + 0.055) / 1.055) ** 2.4 for k in bytes.fromhex(color)
    ] + [1]
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Roughness"].default_value = rough
    materials.append(m)

groups = {}
group = "Stock"


def coord(v):
    return (v[0], -v[2], v[1])


def loft(rings, mat, bevel=0):
    bm = bmesh.new()
    loops = [[bm.verts.new(coord(v)) for v in ring] for ring in rings]
    bm.faces.new(loops[0])
    for a, b in zip(loops, loops[1:]):
        for i in range(len(a)):
            bm.faces.new([a[i - 1], a[i], b[i], b[i - 1]])
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    if bevel:
        bmesh.ops.bevel(
            bm,
            geom=list(bm.edges),
            offset=bevel,
            segments=3,
            clamp_overlap=True,
            affect="EDGES",
        )
    bm.verts.index_update()
    verts, faces, ids = groups.setdefault(group, ([], [], []))
    base = len(verts)
    verts.extend(tuple(v.co) for v in bm.verts)
    for f in bm.faces:
        faces.append([base + v.index for v in f.verts])
        ids.append(mat)
    bm.free()


def profile(path, w, mat, bevel=0.002):
    loft([[(x, y, z) for z, y in path] for x in [-w, w]], mat, bevel)


def box(x, y, z, w, h, d, mat, bevel=0):
    loft(
        [
            [
                (x + i * w / 2, y + j * h / 2, z + k * d / 2)
                for i, j in [(-1, -1), (1, -1), (1, 1), (-1, 1)]
            ]
            for k in (-1, 1)
        ],
        mat,
        bevel,
    )


def rod(start, end, r, mat, n=28, bevel=0):
    a, b = Vector(start), Vector(end)
    axis = (b - a).normalized()
    u = axis.orthogonal().normalized() * r
    v = axis.cross(u)
    loft(
        [
            [p + u * cos(tau * i / n) + v * sin(tau * i / n) for i in range(n)]
            for p in (a, b)
        ],
        mat,
        bevel,
    )


def lathe(path, mat, y=0, n=56):
    loft(
        [
            [(r * cos(i * tau / n), y + r * sin(i * tau / n), z) for i in range(n)]
            for z, r in path
        ],
        mat,
    )


def dial(y, z, r, h, mat, n=40):
    rod((0, y - h / 2, z), (0, y + h / 2, z), r, mat, n)


def export_model(filename):
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for name, (verts, faces, ids) in groups.items():
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(verts, [], faces)
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        for idx in sorted(set(ids)):
            obj.data.materials.append(materials[idx])
        order = sorted(set(ids))
        for poly, idx in zip(mesh.polygons, ids):
            poly.material_index = order.index(idx)
            poly.use_smooth = True
        mesh.use_auto_smooth = True
        mesh.auto_smooth_angle = 0.77
        obj.modifiers.new("Weighted", "WEIGHTED_NORMAL").keep_sharp = True
    bpy.ops.export_scene.gltf(
        filepath=str(Path(__file__).resolve().parents[1] / "art/highrise" / filename),
        export_apply=True,
        export_format="GLB",
    )
    groups.clear()


# Rounded composite thumbhole furniture, cheek rest, adjustable butt and recoil pad.
profile(
    [
        (-0.752, -0.01),
        (-0.71, 0.005),
        (-0.08, 0.005),
        (0.06, -0.02),
        (0.64, -0.02),
        (0.67, -0.092),
        (0.19, -0.094),
        (0.11, -0.13),
        (-0.22, -0.13),
        (-0.34, -0.082),
        (-0.73, -0.082),
    ],
    0.066,
    0,
    0.014,
)
profile(
    [
        (0.1, -0.07),
        (0.2, -0.068),
        (0.208, -0.127),
        (0.233, -0.176),
        (0.29, -0.199),
        (0.36, -0.186),
        (0.38, -0.14),
        (0.32, -0.085),
        (0.662, -0.073),
        (0.665, -0.18),
        (0.437, -0.185),
        (0.36, -0.25),
        (0.175, -0.285),
        (0.15, -0.189),
    ],
    0.064,
    0,
    0.015,
)
profile(
    [(0.26, -0.049), (0.4, 0.003), (0.636, 0.003), (0.651, -0.055)], 0.069, 0, 0.009
)
for i in range(5):
    box(0, -0.142, 0.665 + i * 0.012, 0.133, 0.235, 0.011, 2 if i % 2 else 3, 0.003)
box(0, -0.142, 0.74, 0.145, 0.26, 0.04, 3, 0.011)
for i in range(11):
    box(0, -0.25 + i * 0.021, 0.761, 0.117, 0.007, 0.005, 7)
for side in [-1, 1]:
    for z, y in [
        (-0.67, -0.042),
        (-0.48, -0.042),
        (-0.262, -0.065),
        (-0.012, -0.065),
        (0.21, -0.224),
        (0.54, -0.12),
        (0.6, -0.047),
    ]:
        for x, r, m, n in [
            (0.068, 0.016, 3, 24),
            (0.07, 0.011, 2, 24),
            (0.071, 0.005, 7, 6),
        ]:
            rod((side * (x - 0.004), y, z), (side * x, y, z), r, m, n)
    box(0.066 * side, -0.024, -0.499, 0.004, 0.003, 0.4, 2)
lathe([(-1.46, 0.018), (-1.45, 0.021), (-0.74, 0.027), (-0.37, 0.034)], 1)
lathe([(-1.5, 0.026), (-1.498, 0.031), (-1.416, 0.031), (-1.412, 0.024)], 2)
for i in range(3):
    lathe([(-1.495 + i * 0.023, 0.032), (-1.484 + i * 0.023, 0.032)], 7)
box(0, 0.012, -0.113, 0.112, 0.083, 0.465, 1, 0.011)
box(0, 0.057, -0.155, 0.083, 0.016, 0.46, 2, 0.003)
for i in range(21):
    box(0, 0.071, -0.366 + i * 0.021, 0.08, 0.012, 0.015, 1, 0.002)
for a, b in [
    ((-0.012, -0.1), (0.004, -0.165)),
    ((0.004, -0.165), (0.03, -0.181)),
    ((0.03, -0.181), (0.103, -0.18)),
    ((0.103, -0.18), (0.147, -0.118)),
]:
    rod((0, a[1], a[0]), (0, b[1], b[0]), 0.009, 1)
# Optic and mounting rings.
group = "Scope"
y = 0.145
lathe(
    [
        (-0.48, 0.078),
        (-0.475, 0.082),
        (-0.38, 0.082),
        (-0.345, 0.078),
        (-0.248, 0.046),
        (-0.224, 0.04),
        (0.079, 0.04),
        (0.115, 0.062),
        (0.21, 0.062),
    ],
    1,
    y,
)
for z, r, w, m in [
    (-0.48, 0.084, 0.014, 3),
    (-0.42, 0.083, 0.007, 2),
    (0.096, 0.059, 0.008, 2),
    (0.118, 0.067, 0.035, 2),
    (0.161, 0.063, 0.004, 4),
    (0.17, 0.064, 0.04, 3),
    (0.211, 0.065, 0.019, 1),
    (0.23, 0.062, 0.002, 2),
    (0.232, 0.056, 0.001, 7),
]:
    lathe([(z, r - 0.001), (z + 0.001, r), (z + w, r)], m, y)
for z in [-0.206, 0.036]:
    lathe([(z - 0.018, 0.047), (z + 0.018, 0.047)], 2, y)
    box(0, 0.09, z, 0.1, 0.047, 0.044, 1, 0.004)
    for side in (-1, 1):
        box(side * 0.046, y, z, 0.026, 0.014, 0.035, 2, 0.002)
        for dz in [-0.01, 0.01]:
            rod(
                (side * 0.051, y + 0.006, z + dz),
                (side * 0.051, y + 0.011, z + dz),
                0.005,
                4,
                6,
            )
for i in range(64):
    a = tau * i / 64
    x, h = sin(a), cos(a)
    rod(
        (x * 0.066, y + h * 0.066, 0.122),
        (x * 0.066, y + h * 0.066, 0.151),
        0.002,
        1,
        6,
    )
    if i % 2 == 0:
        r = 0.057 if i % 8 else 0.054
        rod(
            (x * r, y + h * r, 0.2325),
            (x * 0.06, y + h * 0.06, 0.2325),
            0.00069,
            5 if i else 6,
            6,
        )
for h, r, d, m in [
    (0.188, 0.043, 0.027, 1),
    (0.204, 0.046, 0.006, 4),
    (0.225, 0.048, 0.035, 1),
    (0.246, 0.047, 0.007, 2),
    (0.25, 0.039, 0.003, 3),
]:
    dial(h, -0.084, r, d, m)
for i in range(60):
    a = tau * i / 60
    x, z = sin(a) * 0.048, cos(a) * 0.048 - 0.084
    rod((x, 0.207, z), (x, 0.221 if i % 5 == 0 else 0.215, z), 0.00085, 5, 6)
    rod((x, 0.226, z), (x, 0.241, z), 0.0015, 2, 6)
for side in (-1, 1):
    rod((0, y, -0.084), (side * 0.084, y, -0.084), 0.039, 1, 48)
    rod((side * 0.063, y, -0.084), (side * 0.078, y, -0.084), 0.042, 2, 48)
    for i in range(38):
        h, d = y + 0.042 * cos(tau * i / 38), -0.084 + 0.042 * sin(tau * i / 38)
        rod((side * 0.063, h, d), (side * 0.078, h, d), 0.0018, 1, 6)

group = "Bolt"
lathe(
    [(-0.31, 0.031), (0.048, 0.031), (0.05, 0.038), (0.085, 0.038), (0.088, 0.031)], 4
)
rod((0, 0, 0.037), (0.153, -0.069, 0.037), 0.017, 1, 24)
rod((0.142, -0.064, 0.037), (0.201, -0.091, 0.037), 0.036, 3, 36, 0.004)
for i in range(5):
    x = 0.15 + i * 0.009
    rod((x, -0.45 * x, 0.037), (x + 0.003, -0.45 * (x + 0.003), 0.037), 0.037, 2, 28)
group = "Magazine"
box(0, 0.013, 0, 0.097, 0.186, 0.153, 2, 0.006)
box(0, -0.084, 0, 0.103, 0.014, 0.163, 1, 0.002)
for side in [-1, 1]:
    for i in range(4):
        box(side * 0.049, 0, -0.045 + i * 0.03, 0.005, 0.127, 0.011, 1, 0.002)
group = "Trigger"
rod((0, 0, 0), (0, -0.041, -0.012), 0.006, 4)
group = "Hinge"
box(0, -0.103, -0.765, 0.142, 0.053, 0.069, 1, 0.006)
rod((-0.091, -0.12, -0.765), (0.091, -0.12, -0.765), 0.029, 2, 32)
for side in [-1, 1]:
    rod((side * 0.09, -0.12, -0.765), (side * 0.098, -0.12, -0.765), 0.018, 1, 6)
group = "Strut"
for start, end, r, m in [
    (0, 0.027, 0.028, 2),
    (0.027, 0.20, 0.021, 1),
    (0.2, 0.225, 0.026, 2),
    (0.225, 0.39, 0.015, 4),
    (0.39, 0.42, 0.029, 3),
]:
    rod((0, -start, 0), (0, -end, 0), r, m, 24)
for i in range(15):
    dial(-0.046 - i * 0.009, 0, 0.022, 0.003, 2, 18)
for i in range(8):
    dial(-0.24 - i * 0.019, 0, 0.0155, 0.005, 1, 18)
export_model("arctic.glb")

# Original compact view meshes, with separate animated slides and magazines.
for compact in (False, True):
    group = "Frame"
    front = -0.265 if compact else -0.584
    box(0, -0.059, (front + 0.20) / 2, 0.098, 0.074, 0.20 - front, 2, 0.011)
    profile(
        [(0.024, -0.055), (0.149, -0.055), (0.234, -0.302), (0.102, -0.307)],
        0.049,
        3,
        0.011,
    )
    for i in range(9):
        box(0, -0.129 - i * 0.017, 0.116 + i * 0.005, 0.102, 0.008, 0.105, 1, 0.002)
    for side in [-1, 1]:
        for z in [-0.15, 0.046, 0.142]:
            rod((side * 0.048, -0.055, z), (side * 0.052, -0.055, z), 0.009, 1, 8)
    for a, b in [
        ((-0.085, -0.082), (-0.065, -0.164)),
        ((-0.065, -0.164), (0.066, -0.164)),
        ((0.012, -0.071), (0.022, -0.139)),
    ]:
        rod((0, a[1], a[0]), (0, b[1], b[0]), 0.009, 1, 12)
    if not compact:
        box(0, -0.018, -0.43, 0.127, 0.169, 0.30, 0, 0.018)
        for j in range(7):
            box(0, -0.025, -0.54 + j * 0.036, 0.13, 0.088, 0.019, 7, 0.004)
        for j in range(18):
            box(0, 0.087, -0.528 + j * 0.033, 0.077, 0.015, 0.022, 1, 0.002)
        lathe(
            [
                (-0.83, 0.035),
                (-0.817, 0.043),
                (-0.70, 0.043),
                (-0.69, 0.028),
                (-0.55, 0.029),
            ],
            1,
        )
        for j in range(4):
            lathe([(-0.81 + j * 0.025, 0.044), (-0.796 + j * 0.025, 0.044)], 2)
        box(0, 0.003, 0.342, 0.069, 0.072, 0.33, 1, 0.008)
        box(0, -0.086, 0.517, 0.095, 0.26, 0.056, 3, 0.011)
        for side in [-1, 1]:
            box(side * 0.065, 0.154, -0.124, 0.014, 0.116, 0.053, 1, 0.004)
        box(0, 0.206, -0.124, 0.14, 0.014, 0.053, 1, 0.004)
        box(0, 0.097, -0.124, 0.14, 0.025, 0.063, 1, 0.004)
    group = "Slide"
    start = front if compact else -0.248
    box(0, 0.021, (start + 0.214) / 2, 0.107, 0.095, 0.214 - start, 1, 0.012)
    for j in range(9):
        box(0, 0.022, 0.088 + j * 0.013, 0.109, 0.071, 0.005, 2, 0.001)
    if compact:
        lathe([(-0.286, 0.031), (-0.25, 0.031)], 2)
        for side in [-1, 1]:
            box(0.026 * side, 0.079, 0.183, 0.027, 0.021, 0.033, 1, 0.003)
            box(0.026 * side, 0.08, 0.201, 0.008, 0.009, 0.003, 5)
        box(0, 0.079, -0.222, 0.012, 0.021, 0.025, 1)
        box(0, 0.081, -0.208, 0.008, 0.013, 0.003, 6)
    group = "Mag"
    box(0, 0, 0, 0.084, 0.236, 0.115, 2, 0.007)
    box(0, -0.115, 0, 0.099, 0.025, 0.124, 3, 0.003)
    for i in range(4):
        box(0, 0.073 - i * 0.043, 0, 0.086, 0.007, 0.102, 1)
    export_model("pistol.glb" if compact else "smg.glb")
