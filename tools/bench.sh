#!/bin/sh
# How long an agent waits. Every row is the middle one of nine runs, with all cores and with one core.
# The sheet compares with the last look, so the edit really changes pixels: the hair color takes turns.
cd "$(dirname "$0")/.."
python3 - <<'P'
import os, re, subprocess, time
PLATELET = os.path.abspath("build/platelet")
PERSON = "/tmp/bench_person.platelet"
text = "style forest\nuse folk\nfolk_poses\nfolk hair=blond cut=long shirt=moss trousers=leather\n"
open(PERSON, "w").write(text)
rows = [
    ("look at a prop (chest)", ["look", "examples/chest.platelet"]),
    ("look at a house (cottage)", ["look", "examples/cottage.platelet"]),
    ("change the hair, see 8 sides and 4 poses", None),
    ("change the hair, export all 272 sprites", "export"),
    ("GIF of a walk from 8 sides", ["gif", PERSON, "--pose", "walk", "--dir", "all"]),
    ("check the examples in the style forest", ["check"] + ["examples/" + f for f in sorted(os.listdir("examples")) if "style forest" in open("examples/" + f).read()]),
]
def run(args, one):
    start = time.perf_counter()
    subprocess.run((["taskset", "-c", "0"] if one else []) + [PLATELET] + args, capture_output=True)
    return (time.perf_counter() - start) * 1000
print(f"{'':44}{'all cores':>12}{'one core':>12}")
for name, args in rows:
    found = []
    for one in (False, True):
        times = []
        for i in range(9):
            if isinstance(args, list):
                times.append(run(args, one)); continue
            open(PERSON, "w").write(text.replace("hair=blond", "hair=" + ("brown", "red")[i % 2]))
            times.append(run(["look", PERSON] if args is None else ["export", PERSON, "--to", "atlas", "--out", "/tmp/bench_atlas"], one))
        found.append(sorted(times)[4])
    print(f"{name:44}{found[0]:9.0f} ms{found[1]:9.0f} ms")
P
