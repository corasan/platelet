"""Shared parts for the Blender models.

Every material is named after a ramp of deepspace.platelet, with an optional ending:
  hull        lit by the sun
  hull-wire   a thin round bar. The game never draws it thinner than one pixel
  fire-glow   shines by itself
One picture is baked for each model. Red is how open a place is to the sky, green makes a
step darker or lighter (plates, seams, worn edges), blue is unused.
"""
import math
import os
import random
import sys
from pathlib import Path

import bpy
import bmesh  # only there once bpy is loaded
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
OUT = HERE.parent / "godot" / "models"
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))


def start(seed):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(seed)


def material(name):
    return bpy.data.materials.get(name) or bpy.data.materials.new(name)


def turn(axis, degrees):
    return Matrix.Rotation(math.radians(degrees), 4, axis)


def at(x=0, y=0, z=0):
    return Matrix.Translation((x, y, z))


PARTS = []


class Part:
    """One mesh that moves as a whole. `place` is where its pivot sits on its parent."""

    def __init__(self, name, parent=None, place=None):
        self.bm = bmesh.new()
        self.tone = self.bm.faces.layers.float.new("tone")
        self.wire = self.bm.loops.layers.uv.new("wire")
        self.mats = []
        self.ob = bpy.data.objects.new(name, bpy.data.meshes.new(name))
        bpy.context.scene.collection.objects.link(self.ob)
        if parent:
            self.ob.parent = parent.ob
        self.ob.matrix_local = place or Matrix()
        PARTS.append(self)

    def slot(self, name):
        if name not in self.mats:
            self.mats.append(name)
            self.ob.data.materials.append(material(name))
        return self.mats.index(name)

    def _take(self, faces, mat, tone=0.0, smooth=False, m=None, jitter=0.0):
        slot = self.slot(mat)
        faces = [f for f in faces if f.is_valid]
        for f in faces:
            f.material_index = slot
            f.smooth = smooth
            f[self.tone] = tone + random.uniform(-jitter, jitter)
        if m is not None:
            bmesh.ops.transform(self.bm, matrix=m, verts=list({v for f in faces for v in f.verts}))
        return faces

    def _new(self, make):
        before = set(self.bm.faces)
        make()
        return [f for f in self.bm.faces if f not in before]

    def bevel(self, faces, width, segments=1, angle=30):
        edges = {e for f in faces for e in f.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(angle)}
        before = set(self.bm.faces)
        keep = {(f[self.tone], f.material_index) for f in faces if f.is_valid}
        tone, slot = next(iter(keep))
        out = bmesh.ops.bevel(self.bm, geom=list(edges), offset=width, segments=segments, affect="EDGES", profile=0.5, clamp_overlap=True)
        new = [f for f in self.bm.faces if f not in before]
        for f in new:
            f[self.tone] = tone
            f.material_index = slot
        return [f for f in faces if f.is_valid] + new

    def box(self, size, m, mat, bevel=0.0, tone=0.0, taper=(1, 1), jitter=0.0):
        """`taper` scales the +Y end in x and z."""
        def make():
            out = bmesh.ops.create_cube(self.bm, size=1)
            for v in out["verts"]:
                v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
                if v.co.y > 0:
                    v.co.x *= taper[0]
                    v.co.z *= taper[1]
        faces = self._take(self._new(make), mat, tone, m=m, jitter=jitter)
        return self.bevel(faces, bevel) if bevel else faces

    def lathe(self, profile, m, mat, sides=16, tone=0.0, smooth=False, jitter=0.0, arc=360, start=0, caps=True):
        """Turns (radius, height) points around Z, and closes the ends. A point can carry the material of the band that follows it."""
        whole = arc == 360
        rings = []
        for p in profile:
            ring = []
            for i in range(sides if whole else sides + 1):
                a = math.radians(start + arc * i / sides)
                ring.append(self.bm.verts.new((p[0] * math.cos(a), p[0] * math.sin(a), p[1])))
            rings.append(ring)
        made = []
        for k in range(len(rings) - 1):
            band = profile[k][2] if len(profile[k]) > 2 else mat
            faces = []
            n = len(rings[k])
            for i in range(n if whole else n - 1):
                j = (i + 1) % n
                faces.append(self.bm.faces.new((rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i])))
            made += self._take(faces, band, tone, smooth, jitter=jitter)
        if whole and caps:
            for ring, r in ((rings[0], profile[0][0]), (rings[-1], profile[-1][0])):
                if r > 1e-4:
                    face = self.bm.faces.new(ring if ring is rings[-1] else ring[::-1])
                    band = mat if ring is rings[0] or len(profile[-1]) < 3 else profile[-1][2]
                    made += self._take([face], band, tone)
        verts = list({v for f in made for v in f.verts})
        merged = [v for ring, p in zip(rings, profile) if p[0] <= 1e-4 for v in ring]
        if merged:
            bmesh.ops.remove_doubles(self.bm, verts=merged, dist=1e-3)
            made = [f for f in made if f.is_valid]
            verts = list({v for f in made for v in f.verts})
        bmesh.ops.transform(self.bm, matrix=m, verts=verts)
        return made

    def loft(self, sections, mat, tone=0.0, jitter=0.0, caps=True):
        """Skin over rings of points, all with the same number of points."""
        rings = [[self.bm.verts.new(p) for p in s] for s in sections]
        faces = []
        for a, b in zip(rings, rings[1:]):
            for i in range(len(a)):
                j = (i + 1) % len(a)
                faces.append(self.bm.faces.new((a[i], a[j], b[j], b[i])))
        if caps:
            faces += [self.bm.faces.new(rings[0][::-1]), self.bm.faces.new(rings[-1])]
        made = self._take(faces, mat, tone, jitter=jitter)
        bmesh.ops.recalc_face_normals(self.bm, faces=made)
        return made

    def bar(self, a, b, radius, mat, sides=6):
        """A thin round bar, or a wire. Its normals point away from its middle, so the game can thicken it."""
        a, b = Vector(a), Vector(b)
        way = (b - a).normalized()
        side = way.orthogonal().normalized()
        up = way.cross(side)
        rings = []
        for p in (a, b):
            rings.append([self.bm.verts.new(p + (side * math.cos(t) + up * math.sin(t)) * radius)
                          for t in (math.tau * i / sides for i in range(sides))])
        faces = [self.bm.faces.new((rings[0][i], rings[0][(i + 1) % sides], rings[1][(i + 1) % sides], rings[1][i])) for i in range(sides)]
        for f in self._take(faces, mat + "-wire", smooth=True):
            for loop in f.loops:
                loop[self.wire].uv = (radius, 0)
        return faces

    def path(self, points, radius, mat, sides=6):
        for a, b in zip(points, points[1:]):
            self.bar(a, b, radius, mat, sides)

    def truss(self, a, b, width, bays, radius, mat, up=Z):
        """A square lattice beam with one diagonal on each side of each bay."""
        a, b = Vector(a), Vector(b)
        way = (b - a).normalized()
        side = way.cross(up).normalized() * width / 2
        top = side.cross(way).normalized() * width / 2
        corner = [side + top, side - top, -side - top, -side + top]
        for c in corner:
            self.bar(a + c, b + c, radius, mat)
        for i in range(bays + 1):
            p = a.lerp(b, i / bays)
            for k in range(4):
                self.bar(p + corner[k], p + corner[(k + 1) % 4], radius * 0.8, mat)
                if i < bays:
                    q = a.lerp(b, (i + 1) / bays)
                    one, two = (k, (k + 1) % 4) if (i + k) % 2 else ((k + 1) % 4, k)
                    self.bar(p + corner[one], q + corner[two], radius * 0.7, mat)

    def plates(self, faces, gap=0.03, deep=0.03, chance=1.0, jitter=0.35, mats=None, least=0.0):
        """Cuts seams around faces, so that a skin becomes plates. Some plates get another material."""
        chosen = [f for f in faces if f.is_valid and f.calc_area() > least and random.random() < chance]
        for f in chosen:
            f[self.tone] += random.uniform(-jitter, jitter)
            if mats and random.random() < mats[1]:
                f.material_index = self.slot(random.choice(mats[0]))
        bmesh.ops.inset_individual(self.bm, faces=chosen, thickness=gap, depth=deep, use_even_offset=True)
        return chosen

    def clutter(self, m, wide, long, count, mat, height=(0.05, 0.2), size=(0.1, 0.5), others=()):
        """Small boxes, pipes and hatches on the XY plane of `m`."""
        for _ in range(count):
            w, l = random.uniform(*size), random.uniform(*size)
            h = random.uniform(*height)
            x = random.uniform(-wide / 2 + w / 2, wide / 2 - w / 2) if wide > w else 0
            y = random.uniform(-long / 2 + l / 2, long / 2 - l / 2) if long > l else 0
            pick = random.choice((mat, *others))
            if random.random() < 0.25:
                r = min(w, l) / 2
                self.lathe([(r, 0), (r, h), (r * 0.7, h * 1.2)], m @ at(x, y, 0), pick, sides=8, tone=random.uniform(-0.3, 0.4))
            else:
                self.box((w, l, h * 2), m @ at(x, y, 0), pick, bevel=min(w, l, h) * 0.2, tone=random.uniform(-0.4, 0.4))

    def done(self):
        self.bm.normal_update()
        self.bm.to_mesh(self.ob.data)
        self.bm.free()
        for f in self.ob.data.polygons:
            if self.mats[f.material_index].endswith("-wire"):
                f.use_smooth = True
        return self.ob


def unwrap(objects, size):
    """One set of places in one picture for all parts. Bars get none, they are too thin for a picture."""
    for ob in bpy.data.objects:
        ob.select_set(False)
    for ob in objects:
        ob.data.uv_layers.new(name="skin")
        ob.data.uv_layers.active = ob.data.uv_layers["skin"]
        for f in ob.data.polygons:
            f.select = not ob.material_slots[f.material_index].name.endswith("-wire")
        ob.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.context.scene.tool_settings.use_uv_select_sync = False
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0015, area_weight=0.2, scale_to_bounds=False)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(margin_method="FRACTION", margin=2.0 / size, rotate=True)
    bpy.ops.object.mode_set(mode="OBJECT")


def paint_nodes(mat, image, scale):
    """The picture that is baked: open sky, seams, worn edges, streaks of dirt."""
    mat.use_nodes = True
    t = mat.node_tree
    t.nodes.clear()
    n = lambda kind, **k: _node(t, kind, **k)
    link = t.links.new
    out = n("ShaderNodeOutputMaterial")
    emit = n("ShaderNodeEmission")
    both = n("ShaderNodeCombineColor")
    link(both.outputs[0], emit.inputs["Color"])
    link(emit.outputs[0], out.inputs["Surface"])

    sky = n("ShaderNodeAmbientOcclusion", samples=16)
    sky.inputs["Distance"].default_value = 1.6 * scale
    link(sky.outputs["AO"], both.inputs[0])

    def maths(op, a, b, c=None, clamp=False):
        m = n("ShaderNodeMath", operation=op, use_clamp=clamp)
        for i, v in enumerate((a, b, c)):
            if v is None:
                continue
            if isinstance(v, (int, float)):
                m.inputs[i].default_value = v
            else:
                link(v, m.inputs[i])
        return m.outputs[0]

    tone = n("ShaderNodeAttribute", attribute_name="tone").outputs["Fac"]
    place = n("ShaderNodeTexCoord").outputs["Object"]
    # An edge that sticks out is worn to a lighter tone. A round normal differs from the flat one there.
    geo = n("ShaderNodeNewGeometry")
    round_ = n("ShaderNodeBevel", samples=8)
    round_.inputs["Radius"].default_value = 0.05 * scale
    dot = n("ShaderNodeVectorMath", operation="DOT_PRODUCT")
    link(geo.outputs["Normal"], dot.inputs[0])
    link(round_.outputs[0], dot.inputs[1])
    edge = maths("MULTIPLY", maths("SUBTRACT", 1.0, dot.outputs["Value"]), 5.0, clamp=True)
    grain = n("ShaderNodeTexNoise")
    grain.inputs["Scale"].default_value = 1.7 / scale
    grain.inputs["Detail"].default_value = 3
    link(place, grain.inputs["Vector"])
    worn = maths("MULTIPLY", edge, maths("MULTIPLY", grain.outputs["Fac"], 1.4))
    dirt = maths("MULTIPLY", maths("SUBTRACT", grain.outputs["Fac"], 0.5), 1.3)
    level = maths("ADD", maths("ADD", tone, worn), dirt)
    # One step of a ramp is a quarter of the range of the green channel, and a half means no change.
    link(maths("ADD", maths("MULTIPLY", level, 0.25), 0.5, clamp=True), both.inputs[1])

    pic = n("ShaderNodeTexImage", image=image)
    uv = n("ShaderNodeUVMap", uv_map="skin")
    link(uv.outputs[0], pic.inputs[0])
    t.nodes.active = pic


def _node(tree, kind, **settings):
    node = tree.nodes.new(kind)
    for k, v in settings.items():
        setattr(node, k, v)
    return node


def finish(name, size=1024, scale=1.0, samples=24):
    if os.environ.get("DRAFT"):  # a tenth of the time, to look at shapes
        size, samples = size // 2, 4
    objects = [p.done() for p in PARTS]
    OUT.mkdir(parents=True, exist_ok=True)
    unwrap(objects, size)
    image = bpy.data.images.new(name, size, size, alpha=False)
    image.colorspace_settings.name = "Non-Color"
    image.generated_color = (1, 0.5, 0, 1)
    for m in bpy.data.materials:
        paint_nodes(m, image, scale)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.samples = samples
    s.cycles.use_denoising = False
    s.view_settings.view_transform = "Raw"
    s.render.bake.margin = 4
    bpy.ops.object.bake(type="EMIT", use_clear=False)
    image.filepath_raw = str(OUT / f"{name}.png")
    image.file_format = "PNG"
    image.save()
    # The game brings its own materials, so only the names travel.
    for m in bpy.data.materials:
        m.node_tree.nodes.clear()
    for o in objects:
        # The first set of places is the picture, the second is the thickness of bars.
        layers = o.data.uv_layers
        if "wire" in layers and "skin" in layers:
            radius = [0.0] * (2 * len(layers["wire"].data))
            layers["wire"].data.foreach_get("uv", radius)
            layers.remove(layers["wire"])
            layers.new(name="wire").data.foreach_set("uv", radius)
            layers["skin"].active_render = True
    bpy.ops.export_scene.gltf(filepath=str(OUT / f"{name}.glb"), export_format="GLB", export_yup=True, export_apply=True,
                              export_materials="EXPORT", export_image_format="NONE", export_animations=False)
    tris = sum(len(p.vertices) - 2 for o in objects for p in o.data.polygons)
    print(f"{name}: {tris} triangles in {len(objects)} parts, {len(bpy.data.materials)} materials")
