"""Moves the parts of the models as far as the game moves them, and says which ones run into each other.

    python3 clash.py

A part may touch what it hangs on close to the axis of its hinge. Everything else is a mistake.
"""
import itertools
import math
import sys

import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import closest_point_on_tri

from kit import OUT

# Part: the axis it turns around, from and to in degrees, and how close to that axis touching is fine.
# These are the axes of Blender. They have to follow station.gd and ship.gd.
MOVES = {
    "station": {
        "Ring": ("Z", 0, 90, 3.0), "SolarL": ("X", -22, -3, 1.0), "SolarR": ("X", -22, -3, 1.0),
        "DishYaw": ("Z", -46, 46, 2.2), "Dish": ("Y", -20, 20, 1.0), "Arm": ("Z", -52, 52, 1.9), "Elbow": ("Y", -12, 35, 0.9),
    },
    "ship": {
        "WingL": ("Y", -4, 36, 1.0), "WingR": ("Y", -36, 4, 1.0), "EngineL": ("Z", -17, 17, 0.6), "EngineR": ("Z", -17, 17, 0.6),
        "Turret": ("Z", 0, 360, 0.5), "Guns": ("X", 0, 40, 0.6), "Dish": ("Z", 0, 360, 0.4),
    },
}


def tree(ob):
    me = ob.data
    return BVHTree.FromPolygons([ob.matrix_world @ v.co for v in me.vertices], [p.vertices[:] for p in me.polygons])


def meeting(a, i, b, k):
    """About where two faces cross: the point of one that is closest to the middle of the other, a few times over."""
    one, two = ([o.matrix_world @ o.data.vertices[v].co for v in o.data.polygons[f].vertices] for o, f in ((a, i), (b, k)))
    at = sum(two, Vector()) / len(two)
    for _ in range(12):
        at = closest_point_on_tri(at, *one)
        at = closest_point_on_tri(at, *two)
    return at


def off_axis(part, axis, at):
    p = part.matrix_world.inverted() @ at
    p["XYZ".index(axis)] = 0
    return p.length


bad = 0
for model, moves in MOVES.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(OUT / f"{model}.glb"))
    parts = {o.name: o for o in bpy.data.objects if o.type == "MESH"}
    rest = {n: o.matrix_basis.copy() for n, o in parts.items()}
    found = {}
    for step in range(9):
        # Parts move at their own pace, so each pair has to be tried in many ways: one goes up while another goes down.
        for flip in (0, 1):
            for k, (name, (axis, low, high, _)) in enumerate(moves.items()):
                t = step / 8 if (k + flip) % 2 else 1 - step / 8
                # The file has Y up, and the importer turns it back.
                turn = Matrix.Rotation(math.radians(low + (high - low) * t), 4, axis)
                parts[name].matrix_basis = rest[name] @ turn
            bpy.context.view_layer.update()
            trees = {n: tree(o) for n, o in parts.items()}
            for a, b in itertools.combinations(parts, 2):
                child = b if parts[b].parent == parts[a] else a if parts[a].parent == parts[b] else None
                for i, k in trees[a].overlap(trees[b]):
                    at = meeting(parts[a], i, parts[b], k)
                    if child and off_axis(parts[child], moves[child][0], at) < moves[child][3]:
                        continue
                    found.setdefault((a, b), at)
    for (a, b), at in found.items():
        bad += 1
        print(f"{model}: {a} runs into {b} at {at.x:.1f}, {at.y:.1f}, {at.z:.1f}")
print("nothing runs into anything" if not bad else f"{bad} clashes")
sys.exit(bad > 0)
