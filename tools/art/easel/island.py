#!/usr/bin/env python3
"""Paints what the board stands on (`ui/arena/island_frame`) and the strokes
laid over its edges (`island_edge`), in the ground's own colors, so the
board ends the way a painting does. Run it after the grounds are done.

  python3 island.py
"""
import cv2
import numpy as np

import brush
from cut import PACK

WIDE, TALL = 1400, 1700
X0, Y0, X1, Y1 = 150, 120, 1250, 1220  # the board in it (ArenaView.FRAME_INNER)


def strokes(rng, colors, n, at, long, thick, dark=(0.8, 1.15), alpha=1.0):
    rows = []
    for _ in range(n):
        x, y, turn = at(rng)
        c, c2 = colors[rng.integers(len(colors))] * rng.uniform(*dark), colors[rng.integers(len(colors))] * rng.uniform(*dark)
        rows.append([x, y, turn, long * rng.uniform(0.5, 1.3), thick * rng.uniform(0.6, 1.4), *c, alpha, rng.integers(0, 8), *c2, rng.normal(0, 0.15)])
    return np.array(rows, np.float32)


def around(out):
    """A place on the board's edge, `out` pixels past it, along it or off it."""
    def at(rng):
        side, along = rng.integers(4), rng.random()
        off = rng.normal(out, 9)
        turn = rng.normal(0, 0.22) + (np.pi if rng.random() < 0.5 else 0)
        if side < 2:
            return X0 + along * (X1 - X0), (Y0 - off) if side == 0 else (Y1 + off), turn
        return (X0 - off) if side == 2 else (X1 + off), Y0 + along * (Y1 - Y0), turn + np.pi / 2
    return at


def under(rng):
    k = rng.random() ** 1.6
    return X0 + 40 + rng.random() * (X1 - X0 - 80), Y1 + 10 + k * 300, np.pi / 2 + rng.normal(0, 0.1)


def main():
    for act, end in ((1, ""), (2, "_act2"), (3, "_act3")):
        ground = PACK / "ui" / "arena" / ("ground_tile%s.webp" % end)
        if not ground.exists():
            continue
        rng = np.random.default_rng(act)
        picture = cv2.cvtColor(cv2.imread(str(ground)), cv2.COLOR_BGR2RGB).astype(np.float32) / 255
        few = cv2.resize(picture, (24, 24), interpolation=cv2.INTER_AREA).reshape(-1, 3)
        colors = [c for c in few]
        made = [brush._bristles(rng, dry=0.3) for _ in range(8)]
        shapes, ridges = np.stack([m[0] for m in made]), np.stack([cv2.GaussianBlur(m[1], (0, 0), sigmaX=5, sigmaY=1.4) for m in made])
        for name in ("island_frame", "island_edge"):
            canvas = np.empty((TALL, WIDE, 3), np.float32)
            canvas[:] = picture.mean((0, 1)) * 0.4
            height, cover = np.zeros((TALL, WIDE), np.float32), np.zeros((TALL, WIDE), np.float32)
            if name == "island_frame":
                # What hangs below it, darker and thinner the lower it goes.
                hang = strokes(rng, colors, 420, under, 170, 34, (0.18, 0.5))
                hang = hang[np.argsort(-hang[:, 1])]
                hang[:, 4] *= 1.25 - (hang[:, 1] - Y1) / 400
                brush._lay(canvas, height, cover, hang, shapes, ridges)
                brush._lay(canvas, height, cover, strokes(rng, colors, 260, around(16), 190, 34, (0.35, 0.7)), shapes, ridges)
                cover[Y0:Y1, X0:X1] = 1
            brush._lay(canvas, height, cover, strokes(rng, colors, 300, around(2), 170, 24, (0.7, 1.12)), shapes, ridges)
            if name == "island_edge":
                # The light from the upper right catches a few of them.
                lit = strokes(rng, [np.array(c, np.float32) for c in ((0.85, 0.62, 0.47), (0.62, 0.45, 0.35))] if act == 1 else [np.array((0.62, 0.72, 0.60), np.float32)] if act == 2 else [np.array((0.75, 0.55, 0.68), np.float32)], 26, around(6), 120, 7, (0.6, 1.0))
                lit = lit[(lit[:, 1] < Y0 + 30) | (lit[:, 0] > X1 - 30)]
                brush._lay(canvas, height, cover, lit, shapes, ridges)
            relief = cv2.Sobel(cv2.GaussianBlur(height, (0, 0), 1.2), cv2.CV_32F, 0, 1, ksize=3)
            canvas = np.clip(canvas * (1 - relief[..., None] * 0.12), 0, 1)
            out = (np.dstack([canvas[..., ::-1], cover.clip(0, 1)]) * 255).round().astype(np.uint8)
            cv2.imwrite(str(PACK / "ui" / "arena" / (name + end + ".webp")), out, [cv2.IMWRITE_WEBP_QUALITY, 90])
            print(name + end)


if __name__ == "__main__":
    main()
