"""Original Pinefall meshes. Rebuild with blender -b -P tools/pinefall.py."""

from math import cos, sin, tau
from pathlib import Path
from random import Random

import bmesh
import bpy
from mathutils import Euler, Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
out = Path(__file__).resolve().parents[1] / "art" / "pinefall"
palette = {}
for name, color in {
    "Canvas": "97694c",
    "Wax": "393934",
    "Wool": "484b48",
    "Boots": "241e1a",
    "Webbing": "625444",
    "Rubber": "16191a",
    "Brass": "b2996d",
    "Glass": "294656",
    "Leather": "613f2b",
    "Tape": "dda657",
    "Lining": "292a29",
    "Pine": "19302b",
    "Moss": "304636",
    "Needles": "233c31",
    "Bark": "342a23",
    "Enamel": "868477",
}.items():
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = tuple(
        (int(color[i : i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)
    ) + (1,)
    mat.roughness = {"Glass": 0.12, "Brass": 0.28, "Leather": 0.49}.get(name, 0.83)
    mat.metallic = {"Glass": 0.64, "Brass": 0.77}.get(name, 0)
    palette[name] = mat


def begin(name):
    global part, vertices, faces, ids, smooth
    part = name
    vertices, faces, ids, smooth = [], [], [], []


def append(vs, fs, m, soft=True):
    k = len(vertices)
    vertices.extend((x, -z, y) for x, y, z in vs)
    faces.extend(tuple(k + j for j in f) for f in fs)
    ids.extend([m] * len(fs))
    smooth.extend([soft] * len(fs))


def finish():
    mesh = bpy.data.meshes.new(part)
    mesh.from_pydata(vertices, [], faces)
    used = list(dict.fromkeys(ids))
    for key in used:
        mesh.materials.append(palette[key])
        if part == "Spruce":
            palette[key].use_backface_culling = False
    for p, key, soft in zip(mesh.polygons, ids, smooth):
        p.material_index = used.index(key)
        p.use_smooth = soft
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(part, mesh)
    bpy.context.collection.objects.link(obj)


def save(name):
    bpy.ops.export_scene.gltf(filepath=str(out / (name + ".glb")), export_format="GLB")
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)


def shell(m, profile, x=0, z=0, n=20, power=1, wrinkle=0):
    v, f = [], []
    for r, row in enumerate(profile):
        y, w, d, *offset = row
        for i in range(n):
            a = tau * i / n
            k = 1 + wrinkle * (sin(5 * a + r * 0.6) + 0.42 * cos(9 * a - r))

            def curve(t, k=k):
                return (1 if t > 0 else -1) * abs(t) ** power * k

            v.append(
                (
                    x + w * curve(cos(a)),
                    y + wrinkle * 0.13 * sin(3 * a + r),
                    z + d * curve(sin(a)) + (offset or [0])[0],
                )
            )
            if r:
                j = (i + 1) % n
                b = n * r
                f.append((b + i, b + j, b + j - n, b + i - n))
    append(v, f + [tuple(range(n)), tuple(range(len(v) - n, len(v)))], m)


def box(m, center, size, bevel=0.006, angle=0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co = Vector([a * b for a, b in zip(v.co, size)])
    if bevel:
        bmesh.ops.bevel(
            bm,
            geom=bm.edges[:],
            offset=min(bevel, min(size) * 0.38),
            segments=2,
            affect="EDGES",
        )
    bm.verts.index_update()
    mat = Euler((0, 0, angle)).to_matrix()
    append(
        [mat @ v.co + Vector(center) for v in bm.verts],
        [tuple(v.index for v in f.verts) for f in bm.faces],
        m,
        False,
    )
    bm.free()


def belt(m, y, w, d, h, x=0, z=0):
    shell(
        m,
        [
            (y - h / 2, w * 0.98, d * 0.98),
            (y - h * 0.41, w, d),
            (y + h * 0.41, w, d),
            (y + h / 2, w * 0.98, d * 0.98),
        ],
        x,
        z,
        power=0.81,
    )


begin("Coat")
shell(
    "Canvas",
    [
        (-0.31, 0.183, 0.122),
        (-0.28, 0.2, 0.141),
        (-0.24, 0.19, 0.136),
        (-0.16, 0.181, 0.125),
        (-0.11, 0.182, 0.131),
        (-0.085, 0.195, 0.14),
        (-0.058, 0.189, 0.132),
        (0, 0.186, 0.142),
        (0.11, 0.21, 0.149),
        (0.19, 0.224, 0.145),
        (0.236, 0.229, 0.122),
        (0.265, 0.196, 0.098),
        (0.302, 0.092, 0.078),
    ],
    power=0.83,
    wrinkle=0.023,
)
belt("Wax", -0.29, 0.206, 0.148, 0.032)
belt("Leather", -0.153, 0.195, 0.145, 0.066)
box("Brass", (0, -0.15, 0.15), (0.074, 0.047, 0.016))
box("Rubber", (0, -0.15, 0.16), (0.048, 0.026, 0.008))
box("Lining", (0, 0.073, 0.144), (0.022, 0.348, 0.013))
for i in range(17):
    box("Webbing", (0, 0.23 - i * 0.018, 0.152), (0.011, 0.006, 0.004), 0.001)
for s in (-1, 1):
    box("Wax", (s * 0.108, 0.216, 0.104), (0.064, 0.138, 0.043), 0.012, -s * 0.12)
    box("Leather", (s * 0.122, 0.044, 0.134), (0.044, 0.284, 0.02), 0.005, -s * 0.12)
    box("Brass", (s * 0.116, 0.163, 0.15), (0.052, 0.039, 0.015))
    box("Rubber", (s * 0.116, 0.163, 0.159), (0.03, 0.018, 0.006))
    box("Wax", (s * 0.084, 0.064, 0.157), (0.112, 0.122, 0.049), 0.014)
    box("Webbing", (s * 0.084, 0.098, 0.182), (0.116, 0.049, 0.014))
    box("Brass", (s * 0.084, 0.087, 0.192), (0.012, 0.012, 0.006))
    box("Leather", (s * 0.153, -0.157, 0.118), (0.084, 0.108, 0.083), 0.011)
    box("Webbing", (s * 0.153, -0.134, 0.163), (0.085, 0.038, 0.018))
for i in range(4):
    belt(
        "Wool" if i % 2 else "Lining",
        0.249 + 0.022 * i,
        0.164 - i * 0.012,
        0.147 - i * 0.011,
        0.042,
    )
shell(
    "Wax",
    [
        (0.14, 0.116, 0.056),
        (0.21, 0.186, 0.101),
        (0.29, 0.153, 0.096),
        (0.336, 0.105, 0.059),
    ],
    z=-0.109,
    wrinkle=0.05,
)
finish()
for s, side in [(-1, "Left"), (1, "Right")]:
    begin(side + "Arm")
    shell(
        "Canvas",
        [
            (-0.527, 0.054, 0.059, 0.095),
            (-0.475, 0.066, 0.076, 0.076),
            (-0.38, 0.074, 0.08, 0.034),
            (-0.34, 0.068, 0.076, 0.023),
            (-0.311, 0.081, 0.081),
            (-0.293, 0.072, 0.075),
            (-0.25, 0.077, 0.08),
            (-0.17, 0.086, 0.088),
            (-0.065, 0.094, 0.102),
            (0, 0.088, 0.095),
            (0.046, 0.055, 0.066),
            (0.059, 0.019, 0.03),
        ],
        wrinkle=0.036,
    )
    belt("Wax", -0.518, 0.063, 0.066, 0.072, z=0.093)
    belt("Tape", -0.139, 0.092, 0.096, 0.019)
    box("Wax", (s * 0.075, -0.219, 0.01), (0.047, 0.117, 0.12), 0.017)
    shell(
        "Boots",
        [
            (-0.668, 0.028, 0.047, 0.134),
            (-0.61, 0.042, 0.059, 0.118),
            (-0.535, 0.041, 0.046, 0.1),
        ],
    )
    for j in range(4):
        box(
            "Rubber",
            (0, -0.654 + 0.006 * abs(j - 1), 0.089 + 0.026 * j),
            (0.056, 0.084, 0.024),
            0.01,
        )
    box("Leather", (-s * 0.032, -0.602, 0.16), (0.036, 0.078, 0.036), 0.014, 0.33 * s)
    finish()
    # Reuse the sleeve pattern in a two-handed carry pose relative to each shoulder.
    src = bpy.data.objects[side + "Arm"]
    obj = src.copy()
    obj.data = src.data.copy()
    obj.name = side + "Guard"
    bpy.context.collection.objects.link(obj)
    elbow = Vector((s * 0.026, -0.424, -0.184) if s < 0 else (0.049, -0.263, -0.487))
    grip = Vector((0.284, -0.349, -0.585) if s < 0 else (-0.392, -0.302, -1.062))
    for vertex in obj.data.vertices:
        x, depth, y = vertex.co
        t = -y
        blend = max(0, min(1, (t - 0.223) / 0.168))
        blend = blend * blend * (3 - 2 * blend)
        direction = (
            elbow.normalized().lerp((grip - elbow).normalized(), blend).normalized()
        )
        right = direction.cross(Vector((0, 1, 0))).normalized()
        up = right.cross(direction).normalized()
        center = (elbow * (t / 0.307)).lerp(
            elbow + (grip - elbow) * ((t - 0.307) / 0.313), blend
        )
        offset = -depth - max(0, t - 0.307) * 0.364
        q = center + right * x * 1.43 + up * offset * 1.37
        vertex.co = (q.x, -q.z, q.y)
    begin(side)
    shell(
        "Wool",
        [
            (-0.45, 0.075, 0.082, 0.024),
            (-0.41, 0.084, 0.09, 0.02),
            (-0.38, 0.086, 0.097),
            (-0.29, 0.088, 0.095),
            (-0.18, 0.101, 0.108),
            (-0.08, 0.106, 0.119),
            (0, 0.103, 0.112),
            (0.05, 0.093, 0.09),
        ],
        wrinkle=0.036,
    )
    box("Wax", (s * 0.08, -0.217, 0), (0.063, 0.174, 0.147), 0.021)
    box("Webbing", (s * 0.109, -0.164, 0), (0.02, 0.055, 0.15))
    finish()
    begin(side + "Shin")
    shell(
        "Wool",
        [
            (-0.345, 0.061, 0.076),
            (-0.277, 0.076, 0.087),
            (-0.23, 0.073, 0.083),
            (-0.17, 0.083, 0.095),
            (-0.09, 0.081, 0.086),
            (-0.05, 0.072, 0.085),
            (0.012, 0.08, 0.089),
            (0.04, 0.068, 0.067),
        ],
        wrinkle=0.045,
    )
    box("Wax", (0, -0.009, 0.075), (0.118, 0.14, 0.056), 0.022)
    for row in range(3):
        box("Webbing", (0, -0.052 + row * 0.039, 0.105), (0.087, 0.009, 0.006))
    belt("Boots", -0.136, 0.084, 0.094, 0.021)
    finish()
    begin(side + "Boot")
    shell(
        "Leather",
        [
            (-0.428, 0.077, 0.143, 0.049),
            (-0.387, 0.076, 0.144, 0.049),
            (-0.351, 0.071, 0.124, 0.04),
            (-0.323, 0.068, 0.086),
            (-0.248, 0.071, 0.077),
        ],
        power=0.7,
    )
    belt("Rubber", -0.431, 0.081, 0.15, 0.042, z=0.05)
    for j in range(4):
        box(
            "Webbing", (0, -0.278 - j * 0.022, 0.077 + j * 0.009), (0.083, 0.011, 0.012)
        )
    for i in range(7):
        box("Rubber", (0, -0.454, -0.063 + i * 0.038), (0.147, 0.014, 0.028), 0.004)
    for side_sign in [-1, 1]:
        for j in range(4):
            box(
                "Brass",
                (side_sign * 0.042, -0.278 - j * 0.022, 0.076 + j * 0.009),
                (0.011, 0.012, 0.012),
            )
    finish()
begin("Pack")
box("Wax", (0, 0.02, -0.223), (0.34, 0.462, 0.198), 0.069)
box("Webbing", (0, 0.093, -0.321), (0.266, 0.23, 0.079), 0.027)
box("Leather", (0, -0.122, -0.316), (0.323, 0.157, 0.084), 0.023)
for s in (-1, 1):
    box("Lining", (s * 0.088, 0.01, -0.361), (0.031, 0.409, 0.02))
    box("Canvas", (s * 0.181, 0.006, -0.219), (0.066, 0.265, 0.139), 0.023)
    for j in range(3):
        box("Lining", (s * 0.187, -0.063 + 0.072 * j, -0.219), (0.071, 0.022, 0.148))
    box("Brass", (s * 0.088, -0.024, -0.376), (0.043, 0.05, 0.014))
for i in range(4):
    box("Leather", (0, 0.035 + i * 0.04, -0.365), (0.223, 0.019, 0.008))
box("Rubber", (0.129, 0.214, -0.257), (0.08, 0.174, 0.056))
box("Wax", (0.152, 0.377, -0.25), (0.009, 0.184, 0.009))
box("Tape", (0.152, 0.458, -0.25), (0.011, 0.019, 0.011))
finish()
begin("Head")
shell(
    "Lining",
    [
        (-0.144, 0.082, 0.076),
        (-0.078, 0.095, 0.112),
        (-0.02, 0.092, 0.114),
        (0.041, 0.098, 0.115),
        (0.098, 0.08, 0.09),
        (0.119, 0.044, 0.056),
    ],
)
shell(
    "Rubber",
    [
        (-0.117, 0.048, 0.051, 0.09),
        (-0.074, 0.076, 0.069, 0.091),
        (-0.041, 0.084, 0.044, 0.086),
        (0.002, 0.026, 0.029, 0.108),
    ],
    power=0.73,
)
for s in (-1, 1):
    box("Rubber", (s * 0.051, 0.012, 0.099), (0.101, 0.068, 0.057), 0.021, -s * 0.09)
    box("Glass", (s * 0.05, 0.014, 0.129), (0.083, 0.048, 0.018), 0.008, -s * 0.09)
    box("Brass", (s * 0.05, 0.032, 0.139), (0.057, 0.002, 0.002), 0.001)
    for j in range(3):
        box(
            "Webbing",
            (s * 0.094, 0.025 - j * 0.026, -0.017),
            (0.024, 0.017, 0.174),
            0.004,
        )
    box("Wax", (s * 0.103, -0.005, 0), (0.031, 0.102, 0.081), 0.014)
    box("Enamel", (s * 0.073, -0.072, 0.126), (0.039, 0.068, 0.045), 0.012)
    for j in range(4):
        box("Rubber", (s * 0.073, -0.049 - j * 0.014, 0.149), (0.028, 0.006, 0.003))
for j in range(5):
    box("Wool", (0, -0.056 - j * 0.011, 0.158), (0.059, 0.004, 0.005))
finish()
begin("Beanie")
shell(
    "Canvas",
    [
        (0.047, 0.112, 0.132),
        (0.101, 0.108, 0.124),
        (0.147, 0.091, 0.098),
        (0.17, 0.047, 0.051),
        (0.175, 0.01, 0.01),
    ],
    wrinkle=0.019,
)
belt("Wax", 0.066, 0.118, 0.139, 0.045)
box("Leather", (0, 0.068, 0.14), (0.056, 0.032, 0.006))
finish()
begin("Hood")
shell(
    "Canvas",
    [
        (-0.135, 0.127, 0.099),
        (-0.063, 0.135, 0.113),
        (0.02, 0.129, 0.134),
        (0.094, 0.117, 0.141),
        (0.146, 0.096, 0.115),
        (0.166, 0.044, 0.072),
        (0.17, 0.016, 0.017),
    ],
    z=-0.035,
    wrinkle=0.028,
)
box("Wax", (0, 0.068, 0.085), (0.217, 0.034, 0.143), 0.015)
finish()
begin("Helmet")
shell(
    "Wax",
    [
        (0.034, 0.119, 0.135),
        (0.109, 0.113, 0.128),
        (0.147, 0.079, 0.092),
        (0.164, 0.03, 0.047),
    ],
    power=0.79,
)
belt("Rubber", 0.047, 0.126, 0.146, 0.023)
box("Rubber", (0, 0.09, 0.131), (0.067, 0.066, 0.034))
box("Brass", (0, 0.088, 0.15), (0.043, 0.036, 0.011))
for s in [-1, 1]:
    box("Lining", (s * 0.112, 0.073, 0), (0.022, 0.058, 0.141))
    box("Rubber", (s * 0.113, 0.003, -0.018), (0.042, 0.108, 0.089), 0.016)
    for j in range(5):
        box(
            "Webbing",
            (s * 0.125, 0.073, -0.051 + j * 0.025),
            (0.012, 0.036, 0.013),
            0.002,
        )
    box("Tape", (s * 0.069, 0.094, 0.108), (0.035, 0.012, 0.015))
finish()
save("resident")

# Radial sprays of irregular overlapping boughs with drooping tips.
rng = Random(811)
begin("Spruce")
shell("Bark", [(0, 0.22, 0.21), (7, 0.108, 0.1), (12, 0.01, 0.01)], n=9)
for layer in range(23):
    y = 1.9 + layer * 0.45
    for k in range(8):
        a = layer * 2.4 + k * tau / 8 + rng.uniform(-0.25, 0.25)
        length = (0.21 + (12 - y) * 0.24) * rng.uniform(0.69, 1.13)

        def point(t, w, h, a=a, length=length, y=y):
            return (
                cos(a) * length * t - sin(a) * w,
                y + h,
                sin(a) * length * t + cos(a) * w,
            )

        v = []
        f = []
        for s in (-1, 1):
            for j in range(5):
                t = 0.1 + j * 0.166
                b = len(v)
                v.extend(
                    [
                        point(t, 0, 0.32 - 0.72 * t),
                        point(t + 0.25, 0, 0.18 - 0.67 * t),
                        point(
                            t + 0.22,
                            s * length * (1 - t) * 0.42,
                            -0.27 - 0.44 * t + rng.uniform(-0.15, 0.15),
                        ),
                    ]
                )
                f.append((b, b + 1, b + 2))
        append(v, f, rng.choice(["Moss", "Pine", "Needles"]), False)
finish()
save("spruce")
