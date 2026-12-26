"""A small gunship, 10 metres long. It flies towards +Y, and +Z is up."""
from kit import *

start(4)


def oval(y, wide, high, z=0.0, chamfer=0.34, belly=0.75):
    """A cross-section with cut corners, seen along the ship."""
    w, h = wide / 2, high / 2
    c = min(w, h) * 2 * chamfer
    return [Vector(p) for p in (
        (w, y, z + h - c), (w - c, y, z + h), (-w + c, y, z + h), (-w, y, z + h - c),
        (-w, y, z - (h - c) * belly), (-w + c, y, z - h * belly), (w - c, y, z - h * belly), (w, y, z - (h - c) * belly))]


hull = Part("Hull")
skin = hull.loft([
    oval(5.0, 0.35, 0.22, -0.18), oval(4.6, 0.7, 0.42, -0.14), oval(3.6, 1.15, 0.75, -0.06), oval(2.7, 1.5, 1.05, 0.0),
    oval(1.7, 1.75, 1.25, 0.05), oval(0.7, 1.95, 1.35, 0.08), oval(-0.4, 2.0, 1.4, 0.1), oval(-1.5, 1.9, 1.35, 0.1),
    oval(-2.6, 1.6, 1.2, 0.1), oval(-3.4, 1.2, 0.95, 0.1)][::-1], "hull")
hull.plates(skin, gap=0.035, deep=0.03, mats=(("plate", "hull"), 0.3), least=0.05)
# A band of colour behind the nose and one over the back.
for y, w, h, z in ((3.15, 1.38, 0.95, -0.03), (-2.05, 1.86, 1.33, 0.1)):
    hull.loft([oval(y - 0.16, w + 0.06, h + 0.06, z), oval(y + 0.16, w - 0.02, h - 0.02, z)][::1], "rust", tone=0.3)

# Canopy: glass between ribs.
glass = hull.loft([oval(3.05, 0.35, 0.2, 0.42, 0.3), oval(2.5, 0.78, 0.62, 0.52, 0.3), oval(1.8, 0.86, 0.8, 0.62, 0.3), oval(1.0, 0.7, 0.62, 0.68, 0.3)], "glass", tone=0.4)
for y, w, h, z in ((2.5, 0.84, 0.7, 0.52), (1.8, 0.92, 0.88, 0.62), (1.02, 0.8, 0.74, 0.68)):
    hull.loft([oval(y - 0.05, w, h, z, 0.3), oval(y + 0.05, w, h, z, 0.3)], "coal")
hull.box((0.09, 2.0, 0.1), at(0, 2.02, 0.93) @ turn(X, -9), "coal")

# Spine with vents and boxes.
hull.box((0.62, 2.9, 0.36), at(0, -0.75, 0.84), "plate", bevel=0.08, taper=(0.8, 0.7))
for i in range(6):
    hull.box((0.42, 0.13, 0.12), at(0, -1.9 + i * 0.26, 1.03), "coal", bevel=0.02)
hull.clutter(at(0, 0.25, 1.0), 0.5, 0.9, 5, "coal", (0.05, 0.14), (0.12, 0.3), ("gold", "hull"))
hull.clutter(at(0, -3.0, 0.62), 0.9, 0.8, 7, "plate", (0.05, 0.16), (0.12, 0.35), ("coal", "gold"))
hull.clutter(at(0, -0.4, -0.42) @ turn(X, 180), 1.0, 4.0, 16, "plate", (0.05, 0.16), (0.12, 0.6), ("coal", "gold"))

for s in (-1, 1):
    # Intakes on the shoulders.
    hull.box((0.62, 2.1, 0.78), at(s * 1.12, 0.45, 0.14), "plate", bevel=0.1, taper=(0.86, 0.86))
    hull.box((0.44, 0.1, 0.52), at(s * 1.10, 1.5, 0.14), "ink")
    hull.box((0.56, 0.12, 0.08), at(s * 1.12, 1.5, 0.14), "hull")
    hull.box((0.05, 1.1, 0.16), at(s * 1.43, 0.3, 0.26), "rust", tone=0.5)
    hull.clutter(at(s * 1.13, -0.1, 0.5), 0.45, 1.3, 5, "coal", (0.04, 0.1), (0.1, 0.32), ("hull", "gold"))
    # Rails under the nose, pipes along the body.
    hull.bar((s * 0.42, 3.4, -0.33), (s * 0.42, 5.7, -0.33), 0.055, "coal")
    hull.bar((s * 0.42, 5.45, -0.33), (s * 0.42, 5.85, -0.33), 0.085, "plate")
    hull.path([(s * 0.86, -0.7, 0.66), (s * 0.86, -2.2, 0.64), (s * 0.66, -3.1, 0.52)], 0.045, "gold")
    hull.path([(s * 0.98, 1.9, -0.28), (s * 1.02, -1.6, -0.3), (s * 0.8, -2.9, -0.24)], 0.05, "plate")
    # Sensor teeth on the nose.
    hull.box((0.1, 0.5, 0.06), at(s * 0.24, 4.5, 0.02), "coal", bevel=0.02)
    # Tail fins, leaning out.
    lean = at(s * 0.62, -2.75, 0.55) @ turn(Y, s * 24)
    fin = hull.loft([[lean @ Vector(p) for p in ((-0.05, 0.75, 0), (0.05, 0.75, 0), (0.05, -0.75, 0), (-0.05, -0.75, 0))],
                     [lean @ Vector(p) for p in ((-0.03, -0.25, 1.35), (0.03, -0.25, 1.35), (0.03, -0.95, 1.35), (-0.03, -0.95, 1.35))]], "hull")
    hull.box((0.12, 0.74, 0.22), lean @ at(0, -0.6, 1.36), "rust", bevel=0.03, tone=0.4)
    hull.box((0.08, 0.16, 0.12), lean @ at(0, -1.02, 1.36), "alarm-glow")

# A mast, a whip aerial and its small sisters. They are the hardest test for a picture with few pixels.
hull.bar((0.47, -2.2, 0.6), (0.47, -2.75, 2.5), 0.03, "hull")
hull.bar((-0.47, -2.2, 0.6), (-0.47, -2.45, 1.7), 0.025, "hull")
hull.bar((0, 4.9, -0.2), (0, 6.3, -0.2), 0.025, "hull")
hull.box((0.26, 0.5, 0.7), at(0, -3.55, 0.12), "coal", bevel=0.08)

# Wings that fold on their roots.
for s, side in ((-1, "L"), (1, "R")):
    wing = Part(f"Wing{side}", hull, at(s * 0.95, -0.9, -0.12))
    f = lambda x, y, z: Vector((s * x, y, z))
    lines = [(0.0, 1.35, -1.45, 0.17), (0.95, 0.85, -1.5, 0.14), (1.9, 0.3, -1.6, 0.11), (2.1, 0.18, -1.61, 0.104), (2.42, -0.01, -1.63, 0.092), (2.75, -0.2, -1.65, 0.08), (3.25, -0.55, -1.6, 0.05)]
    rings = []
    for x, front, back, thick in lines:
        mid = front * 0.62 + back * 0.38
        rear = front * 0.2 + back * 0.8
        rings.append([f(x, front, 0), f(x, mid, thick), f(x, rear, thick * 0.9), f(x, back, 0.02), f(x, rear, -thick * 0.7), f(x, mid, -thick * 0.8)])
    skin = wing.loft(rings, "hull")
    # A bright stripe across the wing, and flaps behind.
    stripe = [f_ for f_ in skin if 2.1 < abs(f_.calc_center_median().x) < 2.42]
    wing.plates([f_ for f_ in skin if f_ not in stripe], gap=0.035, deep=0.025, mats=(("plate", "plate", "hull"), 0.35), least=0.05)
    for f_ in stripe:
        f_.material_index = wing.slot("rust")
        f_[wing.tone] = 0.4
    for x in (0.55, 1.45):
        wing.box((0.78, 0.34, 0.09), at(s * x, -1.62, 0.02), "plate", bevel=0.02, tone=0.3)
    wing.clutter(at(s * 0.95, -0.55, 0.12), 1.0, 0.9, 7, "coal", (0.03, 0.09), (0.12, 0.34), ("plate", "gold"))
    wing.clutter(at(s * 1.2, -0.5, -0.1) @ turn(X, 180), 1.7, 1.0, 6, "coal", (0.04, 0.12), (0.12, 0.4), ("plate",))
    # The gun at the tip.
    tip = at(s * 3.3, -0.6, 0)
    wing.lathe([(0.0, -1.0), (0.13, -0.95), (0.17, -0.7), (0.17, 0.5, "rust"), (0.17, 0.72, "coal"), (0.1, 0.9), (0.07, 1.0)], tip @ turn(X, -90), "plate", sides=8)
    wing.bar((s * 3.3, 0.3, 0), (s * 3.3, 1.75, 0), 0.045, "coal")
    wing.bar((s * 3.3, 1.45, 0), (s * 3.3, 1.75, 0), 0.075, "plate")
    wing.box((0.12, 0.2, 0.12), at(s * 3.3, -1.62, 0), "lamp-glow" if s > 0 else "alarm-glow")
    # Hinge.
    wing.lathe([(0.2, -0.75), (0.2, 0.75)], at(0, -0.1, 0) @ turn(X, -90), "coal", sides=8)

# Engines. The pods are fixed, and only the nozzles swivel.
for s, side in ((-1, "L"), (1, "R")):
    back = turn(X, 90)  # the lathe's +Z now looks out of the back
    pod = at(s * 0.92, -2.75, 0.18) @ back
    hull.lathe([(0.3, -1.5), (0.47, -1.25), (0.52, -0.6), (0.52, -0.25, "rust"), (0.53, 0.0, "hull"), (0.5, 0.55, "coal"), (0.4, 0.62), (0.4, 0.75)],
               pod, "hull", sides=12, jitter=0.25)
    for i in range(1, 6, 2):
        hull.box((0.16, 0.12, 0.8), pod @ turn(Z, i * 60 + 30) @ at(0, 0.52, -0.55), "plate", bevel=0.03, tone=0.2)
    nozzle = Part(f"Engine{side}", hull, at(s * 0.92, -3.45, 0.18))
    nozzle.lathe([(0.36, -0.05), (0.54, 0.16, "plate"), (0.47, 0.75, "coal"), (0.41, 0.75, "coal"), (0.3, 0.3, "ink")], back, "coal", sides=12, tone=0.2)
    nozzle.lathe([(0.0, 0.33), (0.31, 0.33)], back, "plasma-glow", sides=12)
    for i in range(6):
        nozzle.box((0.13, 0.1, 0.56), back @ turn(Z, i * 60 + 30) @ at(0, 0.52, 0.45), "coal", bevel=0.02)

# The turret on the back.
turret = Part("Turret", hull, at(0, -1.05, 1.02))
turret.lathe([(0.4, 0), (0.42, 0.1), (0.34, 0.16)], at(), "coal", sides=10)
turret.box((0.52, 0.62, 0.3), at(0, -0.02, 0.28), "hull", bevel=0.09, taper=(0.7, 0.7))
turret.box((0.2, 0.05, 0.08), at(0, 0.27, 0.36), "alarm-glow")
guns = Part("Guns", turret, at(0, 0.16, 0.34))
for s in (-1, 1):
    guns.bar((s * 0.32, -0.1, 0), (s * 0.32, 1.25, 0), 0.045, "coal")
    guns.bar((s * 0.32, 1.02, 0), (s * 0.32, 1.25, 0), 0.075, "plate")
    guns.box((0.16, 0.5, 0.2), at(s * 0.32, -0.08, 0), "plate", bevel=0.04)

# A small dish that keeps turning.
dish = Part("Dish", hull, at(0.0, -2.75, 1.0))
dish.bar((0, 0, -0.35), (0, 0, 0.1), 0.04, "plate")
dish.lathe([(0.0, 0.0), (0.2, 0.05), (0.34, 0.17), (0.31, 0.17), (0.18, 0.09), (0.0, 0.05)], at(0, 0, 0.12) @ turn(X, -55), "hull", sides=10)
dish.bar((0, 0.02, 0.14), (0, 0.32, 0.36), 0.02, "gold")

finish("ship")
