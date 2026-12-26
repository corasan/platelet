"""A station, 34 metres wide: a ring that turns around a still core, four wings of solar cells, a dish and a crane."""
from kit import *

start(11)
RING = 10.5

core = Part("Core")
up = at()


def drum(r, low, high, mat, sides=20, trim="coal", tone=0.0, plates=True, jitter=0.3):
    """A pressure hull: plates around it, a collar at both ends."""
    n = max(1, round((high - low) / 0.9))
    profile = [(r, low + (high - low) * i / n) for i in range(n + 1)]
    faces = core.lathe(profile, up, mat, sides=sides, tone=tone)
    side = [f for f in faces if len(f.verts) == 4]
    if plates:
        core.plates(side, gap=0.05, deep=0.05, jitter=jitter, mats=(("plate", "hull"), 0.25))
    for z in (low, high):
        core.lathe([(r + 0.02, z - 0.16), (r + 0.16, z - 0.12), (r + 0.16, z + 0.12), (r + 0.02, z + 0.16)], up, trim, sides=sides)


def windows(part, r, z, count, m=None, high=0.22, wide=0.2, lit=0.7, first=0, arc=360):
    for i in range(count):
        a = first + arc * i / count
        place = (m or Matrix()) @ turn(Z, a) @ at(r, 0, z)
        part.box((0.12, wide, high), place, "lamp-glow" if random.random() < lit else "glass")


# From the bottom to the top: reactor, tanks, hub, homes, docks.
drum(1.15, -9.4, -7.4, "coal", sides=16)
core.lathe([(0.35, -11.2), (0.75, -10.6), (0.9, -9.8, "plate"), (1.15, -9.4)], up, "coal", sides=16)
core.lathe([(0.0, -11.21), (0.34, -11.21)], up @ Matrix(), "plasma-glow", sides=12)
drum(0.8, -7.4, -5.2, "plate", sides=14)
for i in range(6):  # round tanks in gold foil
    a = turn(Z, i * 60 + 30)
    core.lathe([(0.0, -1.0), (0.42, -0.85), (0.72, -0.45), (0.8, 0.0, "gold"), (0.72, 0.45), (0.42, 0.85), (0.0, 1.0)], a @ at(1.62, 0, -6.3), "gold", sides=10, smooth=True, tone=0.1)
    core.bar(a @ Vector((1.62, 0, -7.6)), a @ Vector((1.62, 0, -5.1)), 0.06, "hull")
    core.bar(a @ Vector((0.7, 0, -7.35)), a @ Vector((1.7, 0, -7.0)), 0.06, "plate")
drum(1.7, -5.0, -2.2, "hull")
core.lathe([(1.76, -3.85), (1.8, -3.8), (1.8, -3.35), (1.76, -3.3)], up, "rust", sides=20, tone=0.4)
windows(core, 1.74, -2.75, 20)
core.lathe([(1.7, -2.2), (2.5, -1.5, "coal"), (2.5, -1.2, "coal"), (2.5, 1.2, "coal"), (2.5, 1.5), (1.7, 2.2)], up, "plate", sides=20, jitter=0.2)
for i in range(20):
    core.box((0.1, 0.26, 0.34), turn(Z, i * 18 + 9) @ at(2.48, 0, 1.33), "alarm-glow" if i % 5 == 0 else "hull")
drum(1.45, 2.2, 6.2, "hull")
windows(core, 1.5, 3.3, 18, lit=0.75)
windows(core, 1.5, 5.1, 18, lit=0.6, first=10)
core.lathe([(1.5, 4.0), (1.56, 4.05), (1.56, 4.4), (1.5, 4.45)], up, "rust", sides=20, tone=0.4)
for i in range(14):
    a = turn(Z, random.uniform(0, 360)) @ at(1.45, 0, random.choice((2.75, 3.75, 4.7, 5.7))) @ turn(Y, 90)
    core.clutter(a, 0.5, 0.7, 3, "coal", (0.08, 0.25), (0.14, 0.45), ("plate", "gold"))
drum(0.95, 6.2, 7.4, "plate", sides=14)

# Dock: a cross of tubes with ring-shaped ports and guide lights.
drum(1.35, 7.4, 9.0, "hull", sides=16)
windows(core, 1.4, 8.6, 16, high=0.16)
for i in range(4):
    a = turn(Z, i * 90 + 45) @ at(1.2, 0, 8.0) @ turn(Y, 90)
    core.lathe([(0.55, 0), (0.55, 1.5, "coal"), (0.72, 1.55), (0.72, 1.85), (0.5, 1.85), (0.45, 1.6, "ink")], a, "plate", sides=12, jitter=0.2)
    core.lathe([(0.0, 1.62), (0.45, 1.62)], a, "coal", sides=12)
    core.lathe([(0.57, 0.6), (0.6, 0.65), (0.6, 0.95), (0.57, 1.0)], a, "rust", sides=12, tone=0.4)
    for k in range(4):
        core.box((0.12, 0.12, 0.1), a @ turn(Z, k * 90 + 45) @ at(0.66, 0, 1.86), "lamp-glow" if k % 2 else "alarm-glow")

# Mast on top, with aerials and stays.
core.lathe([(1.2, 9.0), (0.7, 9.5), (0.45, 9.6), (0.45, 10.2), (0.2, 10.4)], up, "plate", sides=12)
core.truss((0, 0, 10.2), (0, 0, 13.4), 0.8, 3, 0.05, "hull", up=X)
core.bar((0, 0, 13.4), (0, 0, 16.0), 0.05, "hull")
core.box((0.24, 0.24, 0.24), at(0, 0, 16.05), "alarm-glow")
for i, z in enumerate((11.0, 12.2, 13.3)):
    for k in (-1, 1):
        w = 1.5 - i * 0.35
        core.bar((0, 0, z), turn(Z, i * 60) @ Vector((k * w, 0, z + 0.1)), 0.04, "hull")
        core.bar(turn(Z, i * 60) @ Vector((k * w, 0, z - 0.4)), turn(Z, i * 60) @ Vector((k * w, 0, z + 0.6)), 0.04, "hull")
for i in range(3):
    core.bar((0, 0, 13.4), turn(Z, i * 120 + 20) @ Vector((1.15, 0, 9.05)), 0.02, "plate")

# Radiators, hot on the inside.
for s in (-1, 1):
    core.bar((0, s * 0.9, -8.4), (0, s * 4.6, -8.4), 0.12, "coal")
    for i in range(3):
        y = s * (1.9 + i * 1.15)
        core.box((3.0, 0.98, 0.08), at(0, y, -8.4), "coal", bevel=0.02, tone=0.5)
        for x in range(7):
            core.box((0.12, 0.9, 0.14), at(-1.2 + x * 0.4, y, -8.4), "rust", tone=0.2 - i * 0.5)

# The booms of the solar wings.
for s in (-1, 1):
    core.truss((s * 1.6, 0, -4.1), (s * 15.6, 0, -4.1), 1.1, 9, 0.055, "hull")
    core.lathe([(0.72, 0), (0.8, 0.1), (0.8, 0.7), (0.72, 0.8)], at(s * 6.6, 0, -4.1) @ turn(Y, s * 90), "gold", sides=12)
    core.lathe([(0.72, 0), (0.8, 0.1), (0.8, 0.7), (0.72, 0.8)], at(s * 11.6, 0, -4.1) @ turn(Y, s * 90), "gold", sides=12)
    core.box((0.2, 0.2, 0.2), at(s * 15.75, 0, -4.1), "lamp-glow" if s > 0 else "alarm-glow")

for s, side in ((-1, "L"), (1, "R")):
    wing = Part(f"Solar{side}", core, at(s * 11.0, 0, -4.1))
    for x in (-2.2, 2.0):
        for y in (-1, 1):
            wing.bar((x, 0, 0), (x, y * 6.4, 0), 0.07, "hull")
            wing.box((3.5, 5.3, 0.08), at(x, y * 3.6, 0), "plate", tone=-0.2)
            for i in range(4):
                for k in range(6):
                    for face in (-1, 1):
                        wing.box((0.78, 0.78, 0.05), at(x - 1.29 + i * 0.86, y * (1.42 + k * 0.872), face * 0.06), "solar", tone=random.uniform(-0.45, 0.45))
            wing.box((3.7, 0.12, 0.18), at(x, y * 6.3, 0), "hull")
            wing.box((3.7, 0.12, 0.18), at(x, y * 0.92, 0), "hull")

# The ring where people live. It turns, so that they can walk.
ring = Part("Ring", core, at(0, 0, 0))
SIDES = 32
outline = [(-0.95, -0.75), (-0.95, 0.75), (-0.6, 1.1), (0.6, 1.1), (0.95, 0.75), (0.95, -0.75), (0.6, -1.1), (-0.6, -1.1)]
for i in range(SIDES):
    a, b = turn(Z, 360 * i / SIDES), turn(Z, 360 * (i + 1) / SIDES)
    kind = "rust" if i % 8 == 4 else "hull"
    faces = []
    for k in range(8):
        p, q = outline[k], outline[(k + 1) % 8]
        four = [a @ Vector((RING + p[0], 0, p[1])), a @ Vector((RING + q[0], 0, q[1])), b @ Vector((RING + q[0], 0, q[1])), b @ Vector((RING + p[0], 0, p[1]))]
        faces.append(ring.bm.faces.new([ring.bm.verts.new(v) for v in four][::-1]))
    ring._take(faces, kind, tone=0.3 if kind == "rust" else 0.0)
    middle = turn(Z, 360 * (i + 0.5) / SIDES)
    for f in faces:  # a skin has an outside
        f.normal_update()
        if f.normal.dot(f.calc_center_median() - middle @ Vector((RING, 0, 0))) < 0:
            f.normal_flip()
    ring.plates(faces, gap=0.06, deep=0.05, mats=(("plate", "hull"), 0.3) if kind == "hull" else None)
    # Windows on the outside and on top.
    for k in (-0.28, 0.0, 0.28):
        for z in (-0.32, 0.3):
            if random.random() < 0.85:
                ring.box((0.1, 0.24, 0.26), middle @ at(RING + 1.0, k * 1.9, z), "lamp-glow" if random.random() < 0.65 else "glass")
    if i % 4 != 0:
        ring.clutter(middle @ at(RING, 0, 1.12), 1.0, 1.6, 4, "coal", (0.06, 0.24), (0.2, 0.6), ("plate", "hull", "gold"))
    ring.clutter(middle @ at(RING, 0, -1.12) @ turn(X, 180), 1.0, 1.6, 2, "coal", (0.06, 0.24), (0.2, 0.6), ("plate",))
    ring.box((2.1, 0.14, 2.4), a @ at(RING, 0, 0), "plate", bevel=0.05)
for i in range(4):
    a = turn(Z, i * 90 + 360 / SIDES / 2)
    ring.lathe([(0.55, 2.4), (0.55, 3.3, "coal"), (0.42, 3.4, "hull"), (0.42, 6.0, "rust"), (0.42, 6.5, "hull"), (0.42, 9.0, "coal"), (0.7, 9.2), (0.7, 9.7)],
               a @ turn(Y, 90), "plate", sides=10, jitter=0.2)
    for z in (-1, 1):  # stays beside each spoke
        ring.bar(a @ Vector((2.5, 0, z * 1.2)), a @ Vector((9.6, 0, z * 0.6)), 0.045, "plate")
    for k in range(6):
        ring.box((0.1, 0.16, 0.16), a @ at(3.8 + k * 0.9, 0, 0.42), "lamp-glow")
ring.lathe([(2.52, -1.0), (2.75, -0.9), (2.75, 0.9), (2.52, 1.0)], up, "hull", sides=24, jitter=0.3)

# The big dish.
yaw = Part("DishYaw", core, at(0, 0, 4.7) @ turn(Z, 200))
yaw.lathe([(1.5, -0.2), (1.75, -0.15), (1.75, 0.15), (1.5, 0.2)], up, "gold", sides=16)
yaw.truss((1.6, 0, 0), (3.9, 0, 0.6), 0.7, 3, 0.05, "hull")
dish = Part("Dish", yaw, at(4.1, 0, 0.7))
dish.box((0.5, 0.5, 0.5), at(), "coal", bevel=0.1)
tilt = turn(Y, 50)
bowl = [(2.1 * math.sin(math.radians(t)), 2.1 * (1 - math.cos(math.radians(t))) + 0.3) for t in (0, 14, 28, 42, 55)]
dish.lathe(bowl, tilt, "hull", sides=20, tone=0.3, caps=False)
inside = dish.lathe([(r * 0.97, z + 0.07) for r, z in bowl], tilt, "hull", sides=20, tone=0.5, caps=False)
for f in inside:
    f.normal_flip()
dish.lathe([(bowl[-1][0] * 0.97, bowl[-1][1] + 0.06), (bowl[-1][0] + 0.06, bowl[-1][1] + 0.1), (bowl[-1][0] + 0.06, bowl[-1][1] - 0.06), (bowl[-1][0], bowl[-1][1])], tilt, "rust", sides=20, tone=0.4, caps=False)
for i in range(3):
    dish.bar(tilt @ turn(Z, i * 120) @ Vector((1.6, 0, 1.15)), tilt @ Vector((0, 0, 2.3)), 0.04, "hull")
dish.box((0.24, 0.24, 0.3), tilt @ at(0, 0, 2.3), "alarm-glow")

# A crane that swings cargo around.
arm = Part("Arm", core, at(0, 0, 5.75) @ turn(Z, 20))
arm.box((0.7, 0.7, 0.5), at(1.6, 0, 0), "rust", bevel=0.1, tone=0.4)
arm.truss((1.9, 0, 0), (5.0, 0, 1.6), 0.8, 4, 0.05, "gold", up=Z)
elbow = Part("Elbow", arm, at(5.0, 0, 1.6))
elbow.lathe([(0.34, -0.36), (0.34, 0.36)], turn(X, 90), "coal", sides=10)
elbow.truss((0.1, 0, 0), (3.2, 0, -0.5), 0.7, 3, 0.045, "gold", up=Z)
elbow.box((0.4, 0.5, 0.4), at(3.3, 0, -0.5), "coal", bevel=0.08)
elbow.bar((3.3, 0, -0.6), (3.3, 0, -1.5), 0.04, "hull")
elbow.box((0.9, 1.7, 0.9), at(3.3, 0, -1.95), "rust", bevel=0.05, tone=0.3)
for y in (-0.6, 0, 0.6):
    elbow.box((0.98, 0.1, 0.98), at(3.3, y, -1.95), "coal", bevel=0.02)

finish("station", scale=1.8, samples=12)
