"""A fuel pod that is shot at. Its shell is made of pieces that fly apart, and what is inside only shows then."""
from kit import *

start(7)
pod = Part("Pod")
pod.truss((0, -1.9, 0), (0, 1.9, 0), 0.5, 6, 0.05, "coal")
pod.lathe([(0.55, -1.5), (0.6, -1.45), (0.6, 1.45), (0.55, 1.5)], turn(X, -90), "coal", sides=10, jitter=0.5)
for e in (-1, 1):
    end = Part("End" + "AB"[e > 0], pod, at(0, e * 1.7, 0))
    end.lathe([(1.0, 0), (1.05, 0.1), (0.95, 0.35, "rust"), (0.6, 0.62, "coal"), (0.3, 0.7), (0.3, 0.95)], turn(X, -90 * e), "plate", sides=12, jitter=0.25)
    end.box((0.16, 0.16, 0.16), at(0, e * 1.0, 0), "alarm-glow")
    for k in (-1, 1):
        end.bar((k * 0.7, e * 0.3, 0.3), (k * 0.7, e * 1.3, 0.5), 0.035, "hull")
for i in range(6):
    for k, (low, high) in enumerate(((-1.62, -0.04), (0.04, 1.62))):
        a = math.radians(i * 60 + 30)
        middle = Vector((math.cos(a) * 0.95, (low + high) / 2, math.sin(a) * 0.95))
        shell = Part(f"Shell{i}{k}", pod, Matrix.Translation(middle))
        m = Matrix.Translation(-middle) @ turn(X, -90)
        mat = "rust" if (i + k) % 3 == 0 else "hull"
        f = shell.lathe([(1.0, low), (1.0, (low + high) / 2), (1.0, high)], m, mat, sides=3, arc=58, start=-(i * 60 + 30) - 29, tone=0.2)
        shell.plates(f, gap=0.04, deep=0.04, mats=(("plate",), 0.2))
        g = shell.lathe([(0.9, low), (0.9, high)], m, "coal", sides=3, arc=58, start=-(i * 60 + 30) - 29)
        for face in g:
            face.normal_flip()
        shell.clutter(at(*(middle * 0.0)) @ turn(Y, -(i * 60 + 30) + 90) @ at(0, 0, 0.0), 0.5, 1.1, 3, "coal", (0.05, 0.14), (0.12, 0.36), ("gold", "plate"))
finish("pod", size=512, scale=0.8)
