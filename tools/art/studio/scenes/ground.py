#!/usr/bin/env python3
"""Paints what the arena's board is made of, for each act: the ground tile,
the water tile, and the island round it (art/packs/riftkit/ui/arena/).

  python3 scenes/ground.py [folder]
"""
import math
import pathlib
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from kit import tone  # noqa: E402
from paint import rgb  # noqa: E402

PACK = pathlib.Path(__file__).resolve().parents[4] / "art" / "packs" / "riftkit" / "ui" / "arena"
INK = "#1a1024"
SIDE = 1024
ACTS = {
    1: dict(name="", ground="#c0a05c", light="#ceb06c", low="#a98a4e", blade="#8f7440", lit="#dcc07c", stone="#d9cba6", fleck="#ffe08a", side="#8c7450", dark="#5e4a3c", grass="#b3914f", cracks=0),
    2: dict(name="_act2", ground="#93a783", light="#a3b694", low="#7b9276", blade="#5f7d66", lit="#c3d3b4", stone="#c9d6cc", fleck="#d9fbf6", side="#5c7460", dark="#3c5148", grass="#8aa07a", cracks=0),
    3: dict(name="_act3", ground="#8d7f92", light="#9b8da0", low="#74677e", blade="#5d5070", lit="#b7a9c4", stone="#a89ab8", fleck="#c9b6ff", side="#665679", dark="#3d3156", grass="#857689", cracks=26),
}


def wrap_noise(cells, rng, size=SIDE):
    """Smooth noise that meets itself at the edges."""
    grid = rng.random((cells, cells)).astype(np.float32)
    grid = np.pad(grid, 2, mode="wrap")
    k = size // cells
    big = Image.fromarray(grid).resize(((cells + 4) * k,) * 2, Image.BICUBIC)
    return np.asarray(big)[2 * k:2 * k + size, 2 * k:2 * k + size]


def ground(act):
    a = ACTS[act]
    rng, r = np.random.default_rng(act), random.Random(act)
    # Broad, soft patches: quiet, so the figures stand out.
    f = wrap_noise(4, rng) * 0.55 + wrap_noise(8, rng) * 0.3 + wrap_noise(16, rng) * 0.15
    step = lambda lo, hi: np.clip((f - lo) / (hi - lo), 0, 1)[..., None]
    base = np.broadcast_to(rgb(a["ground"]), (SIDE, SIDE, 3)).copy()
    base += (rgb(a["light"]) - base) * step(0.50, 0.58) * 0.55
    base += (rgb(a["low"]) - base) * step(0.46, 0.38) * 0.32
    grain = wrap_noise(128, rng) - 0.5
    base *= (1 + grain * 0.05)[..., None]
    big = Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8)).resize((SIDE * 2,) * 2, Image.BICUBIC)
    d = ImageDraw.Draw(big, "RGBA")

    def every(draw, x, y, reach):
        for ox in (-SIDE * 2, 0, SIDE * 2):
            for oy in (-SIDE * 2, 0, SIDE * 2):
                if -reach < x + ox < SIDE * 2 + reach and -reach < y + oy < SIDE * 2 + reach:
                    draw(x + ox, y + oy)

    spot = lambda: (r.uniform(0, SIDE * 2), r.uniform(0, SIDE * 2))
    for _ in range(a["cracks"]):
        x, y = spot()
        path, t = [(0.0, 0.0)], r.uniform(0, math.tau)
        for _ in range(r.randint(3, 6)):
            t += r.uniform(-0.8, 0.8)
            path.append((path[-1][0] + math.cos(t) * r.uniform(24, 60), path[-1][1] + math.sin(t) * r.uniform(24, 60)))
        every(lambda px, py: (d.line([(px + 3, py + 4)] + [(px + u + 3, py + v + 4) for u, v in path[1:]], fill=a["lit"] + "70", width=5), d.line([(px + u, py + v) for u, v in path], fill=a["dark"] + "a0", width=5)), x, y, 400)
    for _ in range(26):
        # Flat stones, half sunk.
        x, y = spot()
        n, s = r.randint(5, 7), r.uniform(16, 40)
        shape = [(math.cos(i * math.tau / n + 0.3) * s * r.uniform(0.75, 1.15), math.sin(i * math.tau / n + 0.3) * s * 0.66 * r.uniform(0.75, 1.15)) for i in range(n)]
        every(lambda px, py: (d.polygon([(px + u + 3, py + v + 6) for u, v in shape], fill=a["blade"] + "90"), d.polygon([(px + u, py + v) for u, v in shape], fill=a["stone"] + "b0"),
                              d.polygon([(px + u * 0.7 - 2, py + v * 0.6 - 3) for u, v in shape], fill=tone(a["stone"], 1.08) + "a0")), x, y, 60)
    for _ in range(150 if act != 3 else 60):
        # Tufts: three or four blades, one lit.
        x, y = spot()
        blades = [(r.uniform(-20, 20), -r.uniform(20, 40), r.uniform(-9, 9)) for _ in range(r.randint(3, 5))]

        def tuft(px, py):
            for i, (lean, tall, off) in enumerate(blades):
                d.polygon([(px + off - 4, py), (px + off + 4, py), (px + off + lean, py + tall)], fill=(a["lit"] if i == 0 else a["blade"]) + "b8")
        every(tuft, x, y, 60)
    for _ in range(60):
        x, y = spot()
        s = r.uniform(2.5, 5)
        every(lambda px, py: d.ellipse([px - s, py - s, px + s, py + s], fill=a["fleck"] + "a0"), x, y, 12)
    return big.resize((SIDE, SIDE), Image.LANCZOS)


def water():
    """Shallows: pale nets of light over aquamarine."""
    rng = np.random.default_rng(9)
    f = wrap_noise(8, rng) * 0.6 + wrap_noise(16, rng) * 0.4
    g = wrap_noise(8, rng) * 0.6 + wrap_noise(16, rng) * 0.4
    net = np.exp(-(np.abs(f - g) / 0.022) ** 2)
    a = np.broadcast_to(rgb("#5fb6bd"), (SIDE, SIDE, 3)).copy()
    a += (rgb("#83d3d3") - a) * np.clip((f - 0.45) / 0.1, 0, 1)[..., None] * 0.7
    a += (rgb("#e2fbf7") - a) * (net * 0.55)[..., None]
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS)


def island(act, tile):
    """The island round the board (ArenaView.FRAME_SIZE, FRAME_INNER): its
    ragged top, and the rock under it, in facets."""
    a = ACTS[act]
    r = random.Random(30 + act)
    k = 2
    w, h = 1400 * k, 1700 * k
    big = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(big, "RGBA")
    x0, y0, x1, y1 = 150 * k, 120 * k, 1250 * k, 1220 * k
    out, n = 44 * k, 15
    jag = lambda much=1.0: r.uniform(-15, 17) * k * much
    top = [(x0 - out + (x1 - x0 + 2 * out) * i / n, y0 - out + jag()) for i in range(n + 1)]
    right = [(x1 + out + jag(), y0 - out + (y1 - y0 + 2 * out) * i / n) for i in range(1, n)]
    front = [(x1 + out - (x1 - x0 + 2 * out) * i / n, y1 + out + jag()) for i in range(n + 1)]
    left = [(x0 - out + jag(), y1 + out - (y1 - y0 + 2 * out) * i / n) for i in range(1, n)]
    # The rock: rows of points down from the front edge, narrowing.
    rows = [list(reversed(front))]
    drops = [70, 170, 300, 410]
    for j, drop in enumerate(drops):
        squeeze = [0.985, 0.92, 0.76, 0.52][j]
        rows.append([((x - w / 2) * squeeze + w / 2 + r.uniform(-22, 22) * k, min(y1 + out + (drop * (1 - 0.45 * abs(i / n - 0.46) ** 1.5 * 2.0) + r.uniform(-26, 26)) * k, h - 6 * k)) for i, (x, _) in enumerate(rows[0])])
    if act == 3:
        # Shattered: the rock ends in hanging blades.
        rows[-1] = [(x, min(y + (r.uniform(0, 50) if i % 2 else -r.uniform(60, 130)) * k, h - 6 * k)) for i, (x, y) in enumerate(rows[-1])]
    edge = rows[0] + [row[-1] for row in rows[1:]] + list(reversed(rows[-1])) + [row[0] for row in reversed(rows[1:])]
    d.line(edge + [edge[0]], fill=INK, width=9 * k, joint="curve")
    for j in range(len(rows) - 1):
        for i in range(n):
            p, q, s, t = rows[j][i], rows[j][i + 1], rows[j + 1][i], rows[j + 1][i + 1]
            for m, tri in enumerate(([p, q, s], [q, t, s])):
                # Lit from the top left; darker down and to the right.
                lit = 1.10 - 0.34 * (i / n) - 0.13 * j + r.uniform(-0.09, 0.09) + (0.05 if m == 0 else -0.05)
                d.polygon(tri, fill=tone(a["side"] if j < 2 else a["dark"], lit * (1.0 if j < 2 else 1.25)))
    # The top, its lip, and grass hanging over the front.
    lip = [(x, y + 16 * k) for x, y in top + right + front + left]
    d.polygon(lip, fill=tone(a["grass"], 0.72))
    ring = top + right + front + left
    d.line(ring + [ring[0], ring[1]], fill=INK, width=9 * k, joint="curve")
    # The same ground as the board's, where the board will lie on it (its
    # tile spans ArenaView.GROUND_TILE_HEXES of the board's 7.22 by 7.5 hexes).
    tw, th = round(2.5 / 7.2168 * 1100 * k), round(2.5 / 7.5 * 1100 * k)
    turf, piece = Image.new("RGB", (w, h)), tile.resize((tw, th), Image.LANCZOS)
    for i in range(-1, 5):
        for j in range(-1, 5):
            turf.paste(piece, (x0 + i * tw, y0 + j * th))
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).polygon(ring, fill=255)
    big.paste(turf, (0, 0), mask)
    d.line([(x + 5 * k, y + 5 * k) for x, y in list(reversed(left)) + top[::1]][:n * 2], fill=a["lit"], width=4 * k, joint="curve")
    for i in range(n * 5):
        t = i / (n * 5) * n
        p, q = front[int(t)], front[min(int(t) + 1, n)]
        x, y = p[0] + (q[0] - p[0]) * (t % 1), p[1] + (q[1] - p[1]) * (t % 1)
        s = r.uniform(5, 11) * k
        if act != 3:
            d.polygon([(x - s, y - 3 * k), (x + s, y - 3 * k), (x + r.uniform(-4, 4) * k, y + r.uniform(14, 34) * k)], fill=tone(a["grass"], r.uniform(0.82, 1.06)))
    for _ in range(90):
        # Tufts and stones on the rim, clear of the board.
        side = r.choice("tblr")
        x = r.uniform(x0 - out * 0.7, x1 + out * 0.7) if side in "tb" else (x0 - r.uniform(0.25, 0.8) * out if side == "l" else x1 + r.uniform(0.25, 0.8) * out)
        y = r.uniform(y0 - out * 0.7, y1 + out * 0.7) if side in "lr" else (y0 - r.uniform(0.2, 0.7) * out if side == "t" else y1 + r.uniform(0.3, 0.8) * out)
        if r.random() < 0.25:
            s = r.uniform(7, 15) * k
            d.polygon([(x - s, y), (x - s * 0.5, y - s * 0.8), (x + s * 0.5, y - s * 0.7), (x + s, y)], fill=a["stone"], outline=INK, width=2 * k)
        else:
            for b in range(4):
                lean = r.uniform(-9, 9) * k
                d.polygon([(x + b * 4 * k - 2.4 * k, y), (x + b * 4 * k + 2.4 * k, y), (x + b * 4 * k + lean, y - r.uniform(12, 24) * k)], fill=a["lit"] if b == 0 else a["blade"])
    return big.resize((1400, 1700), Image.LANCZOS)


def main():
    to = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else PACK
    to.mkdir(parents=True, exist_ok=True)
    for act, a in ACTS.items():
        tile = ground(act)
        tile.save(to / f"ground_tile{a['name']}.webp", quality=88, method=5)
        island(act, tile).save(to / f"island_frame{a['name']}.webp", quality=88, method=5)
    water().save(to / "water_tile.webp", quality=88, method=5)


if __name__ == "__main__":
    main()
