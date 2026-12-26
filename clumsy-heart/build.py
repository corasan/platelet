#!/usr/bin/env python3
"""Draws marks.platelet and writes the files to use into export/. Needs platelet and Pillow."""
import shutil, subprocess, tempfile
from collections import Counter
from pathlib import Path
from PIL import Image

HERE = Path(__file__).parent
OUT = HERE / "export"
TILE, ZOOM = 80, 20
NAMES = ["1-trip", "2-dive", "3-lunge", "4-big-lantern", "5-one-toe", "6-topple"]


def svg(img, background):
    """The same pixels as vector shapes, one path for each color. Without a background the eyes are holes."""
    px, runs = img.load(), {}
    for y in range(img.height):
        x = 0
        while x < img.width:
            start, color = x, px[x, y]
            while x < img.width and px[x, y] == color:
                x += 1
            runs.setdefault(color, []).append(f"M{start} {y}h{x - start}v1h-{x - start}z")
    body = f'<rect width="{img.width}" height="{img.height}" fill="#%02x%02x%02x"/>' % background if background else ""
    void = img.getpixel((0, 0))
    for color, path in runs.items():
        if color != void:
            body += '<path fill="#%02x%02x%02x" d="' % color + "".join(path) + '"/>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {img.width} {img.height}" shape-rendering="crispEdges">{body}</svg>\n'


def icon(img):
    """32 by 32 pixels, still in three colors: the most common color of every four pixels."""
    small = Image.new("RGB", (32, 32))
    for x in range(32):
        for y in range(32):
            four = Counter(img.getpixel((8 + 2 * x + i, 8 + 2 * y + j)) for i in range(2) for j in range(2))
            small.putpixel((x, y), four.most_common(1)[0][0])
    return small


shutil.rmtree(OUT, ignore_errors=True)
OUT.mkdir()
with tempfile.TemporaryDirectory() as tmp:
    subprocess.run(["platelet", "export", str(HERE / "marks.platelet"), "--to", "png", "--out", tmp], check=True, stdout=subprocess.DEVNULL)
    grid = Image.open(Path(tmp) / "marks.png").convert("RGB").crop((0, 0, 3 * TILE, 2 * TILE))
assert len(grid.getcolors()) == 3, "more than three colors"
void = grid.getpixel((0, 0))
grid.resize((grid.width * 10, grid.height * 10), Image.NEAREST).save(OUT / "grid.png")
(OUT / "grid.svg").write_text(svg(grid, void))
for n, name in enumerate(NAMES):
    x, y = n % 3 * TILE, n // 3 * TILE
    mark = grid.crop((x, y, x + TILE, y + TILE))
    mark.resize((TILE * ZOOM, TILE * ZOOM), Image.NEAREST).save(OUT / f"{name}.png")
    (OUT / f"{name}.svg").write_text(svg(mark, void))
    (OUT / f"{name}-transparent.svg").write_text(svg(mark, None))
    icon(mark).save(OUT / f"{name}-32px.png")
