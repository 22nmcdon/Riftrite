#!/usr/bin/env python3
"""Paints the UI's pieces the way the rocks are painted: a few drags of the
palette knife side by side, their ends cut at a slant, laid straight over the
pictures. No rims, no corners.

  python3 frames.py [folder]

Each is a nine-patch (`UiStyle` has their margins). They're painted wide, so
their bristle marks stretch the way a stroke does.
"""
import pathlib
import sys

import cv2
import numpy as np

import brush
import knife

TO = pathlib.Path(__file__).resolve().parents[3] / "art" / "packs" / "painted" / "ui" / "frames"


def rgb(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)


def slab(w, h, colors, seed, edge=9, alpha=0.95, strokes=None, streak=0.10, lit=None):
    """A slab of paint `w` by `h`: long drags of the knife side by side, each
    a plane of its own color, ending where it ends at the left and right,
    within `edge` pixels or so. `lit`: a thin edge of light on top."""
    rng = np.random.default_rng(seed)
    k = 2
    W, H, m = w * k, h * k, edge * k
    made = [knife._drags(rng) for _ in range(8)]
    # Wide blades: their tracks are soft.
    shapes = np.stack([cv2.GaussianBlur(a, (0, 0), sigmaX=2, sigmaY=0.6) for a, _ in made])
    ridges = np.stack([cv2.GaussianBlur(b, (0, 0), sigmaX=8, sigmaY=1.4) for _, b in made])
    canvas = np.empty((H, W, 3), np.float32)
    canvas[:] = rgb(colors[0])
    height, cover = np.zeros((H, W), np.float32), np.zeros((H, W), np.float32)
    n = strokes or max(3, round(h / 52))
    rows = []
    for turn in range(2):
        for i in range(n):
            c = rgb(colors[rng.integers(0, len(colors))]) * rng.uniform(1 - streak * 1.6, 1 + streak * 1.6)
            thick = H / n * rng.uniform(1.15, 1.6)
            y = np.clip((i + 0.5) / n * H + rng.normal(0, 3 * k), m * 0.2 + thick * 0.5, H - m * 0.2 - thick * 0.5) if n > 1 else H / 2
            long = (W - m * rng.uniform(0.0, 3.6)) * 1.12
            rows.append([W / 2 + rng.normal(0, m * 0.8), y, rng.normal(0, 0.010) + np.pi * (rng.random() < 0.5), long, thick, *c, rng.uniform(0.85, 1.0), rng.integers(0, 8), *(c * rng.uniform(0.86, 1.05)), 0])
    # Short planes of it across the long ones, so it's a rock and not a plank.
    for i in range(int(W * H / (170 * k) ** 2 * 5) if h > 100 else 0):
        c = rgb(colors[rng.integers(0, len(colors))]) * rng.uniform(1 - streak * 1.8, 1 + streak * 1.8)
        long, thick = rng.uniform(120, 260) * k, rng.uniform(34, 70) * k
        rows.append([rng.uniform(m * 3 + long / 2, W - m * 3 - long / 2) if W > long + m * 6 else W / 2, rng.uniform(0.2, 0.8) * H, rng.choice([-0.5, -0.28, 0.22, 0.42]) + np.pi * (rng.random() < 0.5),
                     long, thick, *c, rng.uniform(0.5, 0.85), rng.integers(0, 8), *(c * 0.92), 0])
    brush._lay(canvas, height, cover, np.array(rows, np.float32), shapes, ridges)
    inside = np.zeros((H, W), np.float32)
    inside[int(m * 0.9):H - int(m * 0.9), int(m * 2.2):W - int(m * 2.2)] = 1
    cover = np.maximum(cover, cv2.GaussianBlur(inside, (0, 0), 1.5 * k))
    if h > 100:
        # The long planes ran past the slab: cut it to its own ragged shape.
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
        steps = np.repeat(rng.uniform(0, 2.4 * m, (2, n * 2)), H // (n * 2) + 1, axis=1)[:, :H]
        lean = rng.uniform(-0.35, 0.35, 2)
        cover *= np.clip((xx - steps[0][:, None] - lean[0] * (yy % (H / n / 2))) / k + 0.5, 0, 1) * np.clip((W - xx - steps[1][:, None] - lean[1] * (yy % (H / n / 2))) / k + 0.5, 0, 1)
    soft = cv2.GaussianBlur(height, (0, 0), 1.1)
    relief = cv2.Sobel(soft, cv2.CV_32F, 0, 1, ksize=3) * 0.8 - cv2.Sobel(soft, cv2.CV_32F, 1, 0, ksize=3) * 0.5
    canvas = np.clip(canvas * (1 + np.clip(relief, -0.6, 0.9)[..., None] * 0.30), 0, 1)
    if lit is not None:
        # Light catches the top edge and runs down one end.
        band = np.zeros((H, W), np.float32)
        glow = np.array([[W * 0.5, m * 0.75, 0.004, W * 0.98, 6 * k, *rgb(lit), 1.0, 1, *rgb(lit), 0],
                         [W - m * 1.0, H * 0.32, np.pi / 2, H * 0.6, 7 * k, *rgb(lit), 0.95, 3, *rgb(lit), 0]], np.float32)
        brush._lay(canvas, height, band, glow, shapes, ridges)
        cover = np.maximum(cover, band)
    picture = np.dstack([canvas, np.clip(cover, 0, 1) * alpha])
    return cv2.resize(picture, (w, h), interpolation=cv2.INTER_AREA)


def rock(w, h, colors, seed, chip=20, alpha=0.97, lit=None, under=0.55, vary=0.16, size=None):
    """A slab of rock `w` by `h`: flat fronted, its corners broken off at a
    slant (`chip` pixels of it), its face a few planes near one color, a
    darker underside, and `lit`, the light along its top edge. Painted by the
    knife that paints the figures."""
    rng = np.random.default_rng(seed)
    k = 2
    W, H, c = w * k, h * k, chip * k
    pad = 2 * k
    chips = rng.uniform(0.35, 1.0, (4, 2)) * [c, min(c * 0.8, H * 0.42)]
    def side(a, b, bend):
        # A long edge, nicked here and there.
        at = np.sort(rng.uniform(0.12, 0.88, max(2, int(np.hypot(*(np.subtract(b, a))) / (150 * k)))))
        return [np.add(a, np.multiply(np.subtract(b, a), t)) + np.array(bend) * rng.uniform(0, 1.0) for t in at]
    corners = [(pad + chips[0][0], pad), (W - pad - chips[1][0], pad), (W - pad, pad + chips[1][1]), (W - pad, H - pad - chips[2][1]),
               (W - pad - chips[2][0], H - pad), (pad + chips[3][0], H - pad), (pad, H - pad - chips[3][1]), (pad, pad + chips[0][1])]
    points = []
    for i, bend in enumerate(((0, 3 * k), None, (-3 * k, 0), None, (0, -3 * k), None, (3 * k, 0), None)):
        points.append(corners[i])
        if bend is not None:
            points += side(corners[i], corners[(i + 1) % 8], bend)
    shape = np.zeros((H, W), np.uint8)
    cv2.fillPoly(shape, [np.round(points).astype(np.int32)], 255, cv2.LINE_AA)
    # Its face: planes round a few points, leaning one way.
    n = max(5, int(W * H / (110 * k) ** 2))
    seeds = np.column_stack([rng.uniform(0, W, n), rng.uniform(0, H, n)])
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    lean = rng.uniform(-0.5, 0.5)
    near = np.argmin([((xx - x + (yy - y) * lean) * 0.55) ** 2 + (yy - y) ** 2 for x, y in seeds], axis=0)
    tones = np.stack([rgb(colors[rng.integers(0, len(colors))]) * rng.uniform(1 - vary, 1 + vary) for _ in range(n)])
    face = tones[near] * (1.10 - 0.20 * (yy / H))[..., None]
    if under:
        low = H - pad - (min(0.13 * H, 9 * k) + 3 * k * np.sin(xx / (60 * k) + seed))
        face = np.where((yy > low)[..., None], face * under, face)
    if lit is not None:
        top = pad + 3.5 * k + 1.5 * k * np.sin(xx / (45 * k) + seed * 2)
        face = np.where((yy < top)[..., None], rgb(lit), face)
        face = np.where(((xx > W - pad - 5 * k) & (yy < H * 0.55))[..., None], rgb(lit) * 0.9, face)
    size = size or min(34 * k, H * 0.36)
    out, edge = knife.paint(face.astype(np.float32), shape.astype(np.float32) / 255, sizes=(size, size * 0.55), seed=seed, rough=1.0, thick=1.15)
    if lit is not None:
        # The knife takes thin things off, so the light goes on last.
        band = np.zeros((H, W), np.float32)
        height = np.zeros((H, W), np.float32)
        made = [knife._drags(rng) for _ in range(6)]
        edge_strokes, x = [], pad + chips[0][0]
        while x < W - pad - chips[1][0]:
            long = rng.uniform(50, 130) * k
            edge_strokes.append([x + long / 2, pad + rng.uniform(1.0, 2.6) * k, rng.normal(0, 0.012), long, rng.uniform(3.5, 6.0) * k, *(rgb(lit) * rng.uniform(0.8, 1.15)), 1, rng.integers(0, 6), *rgb(lit), 0])
            x += long * rng.uniform(0.75, 1.15)
        edge_strokes.append([W - pad - chips[1][0] / 2, pad + chips[1][1] / 2, np.arctan2(chips[1][1], chips[1][0]), np.hypot(*chips[1]) * 1.1, 5 * k, *rgb(lit), 1, 2, *rgb(lit), 0])
        brush._lay(out, height, band, np.array(edge_strokes, np.float32), np.stack([m[0] for m in made]), np.stack([m[1] for m in made]))
    return cv2.resize(np.dstack([out.clip(0, 1), edge * alpha]), (w, h), interpolation=cv2.INTER_AREA)


def write(name, picture):
    TO.mkdir(parents=True, exist_ok=True)
    brush.save(TO / (name + ".png"), picture[..., :3], picture[..., 3])


UMBER = ("191512", "1d1815", "15110f", "211b17")
WASH = ("241d19", "2a221d", "1f1916", "2d2420")
STONE = ("332a24", "3b302a", "2c2521", "40332b")
CARD = ("27201b", "2d241f", "231c18", "312721")
MADDER = ("8a3222", "9c3e29", "7c2b1f", "a84a30")
BONE = ("d8cbb4", "e3d8c3", "cbbda4", "e9dfcc")


def dab(w, h, seed):
    """A dab of the knife, lying flat: a few short turns of light paint."""
    rng = np.random.default_rng(seed)
    k = 3
    made = [knife._drags(rng) for _ in range(6)]
    canvas, height, cover = np.ones((h * k, w * k, 3), np.float32) * 0.9, np.zeros((h * k, w * k), np.float32), np.zeros((h * k, w * k), np.float32)
    rows = []
    for angle, x, y, long, wide, tone in ((-0.30, 0.50, 0.56, 0.66, 0.40, 0.74), (0.18, 0.44, 0.44, 0.62, 0.34, 0.90), (-0.12, 0.58, 0.50, 0.58, 0.36, 1.0), (0.42, 0.62, 0.62, 0.30, 0.26, 0.82)):
        rows.append([x * w * k, y * h * k, angle, long * w * k, wide * h * k, tone, tone * 0.985, tone * 0.96, 1.0, rng.integers(0, 6), tone * 0.9, tone * 0.885, tone * 0.86, 0])
    brush._lay(canvas, height, cover, np.array(rows, np.float32), np.stack([m[0] for m in made]), np.stack([m[1] for m in made]))
    return cv2.resize(np.dstack([canvas, cover]), (w, h), interpolation=cv2.INTER_AREA)


def lighter(colors, k):
    return tuple("%02x%02x%02x" % tuple(int(min(1, v) * 255) for v in rgb(c) * k) for c in colors)


def main():
    write("panel", rock(420, 360, UMBER, 1, 26, 0.97, lit="7d3f2b"))
    write("panel_plain", rock(360, 220, UMBER, 2, 22, 0.95))
    write("tip", rock(360, 200, UMBER, 3, 16, 0.99, lit="7d3f2b"))
    write("well", rock(320, 120, ("100d0b", "130f0d", "0e0b0a"), 4, 12, 0.75, under=0))
    write("bar", slab(512, 96, UMBER, 5, 0.01, 1.0))
    for name, rim, seed in (("line", None, 6), ("gold", "b5694a", 7), ("teal", "7f9f86", 8), ("rift", "a987ad", 9), ("ember", "c5502f", 10)):
        write("card_" + name, rock(380, 300, CARD, seed, 24, 0.97))
        write("card_%s_lit" % name, rock(380, 300, lighter(CARD, 1.32), seed, 24, 0.98, lit=rim or "a8957e"))
    write("button", rock(320, 72, STONE, 11, 22, 0.96, vary=0.2))
    write("button_hover", rock(320, 72, lighter(STONE, 1.45), 11, 22, 0.98, vary=0.2, lit="b5694a"))
    write("button_pressed", rock(320, 72, lighter(STONE, 0.75), 11, 22, 0.98, vary=0.2))
    write("button_disabled", rock(320, 72, STONE, 11, 22, 0.42, vary=0.1))
    write("gold", rock(320, 72, MADDER, 12, 22, 1.0, vary=0.17, lit="dd6a3f"))
    write("gold_hover", rock(320, 72, lighter(MADDER, 1.2), 12, 22, 1.0, vary=0.17, lit="f09a62"))
    write("gold_pressed", rock(320, 72, lighter(MADDER, 0.75), 12, 22, 1.0, vary=0.17))
    write("gold_disabled", rock(320, 72, ("4a302a", "54362f", "452c26"), 12, 22, 0.62, vary=0.1))
    # What a hero's name and bars lie on, over the picture: next to nothing,
    # and a drag of clay when it's picked out.
    write("stroke", slab(372, 164, UMBER, 21, 8, 0.0))
    held = rock(372, 164, CARD, 21, 24, 0.9, lit="c5502f")
    held[..., 3] *= np.clip(np.linspace(3.4, 0.6, 372), 0, 1)[None]
    write("stroke_lit", held)
    # The same under the pointer, and a drafted hero's.
    under = rock(372, 164, CARD, 21, 24, 0.55, under=0)
    under[..., 3] *= np.clip(np.linspace(2.6, 0.2, 372), 0, 1)[None]
    write("stroke_under", under)
    yy = np.linspace(0, 1, 164)[:, None]
    bust = rock(372, 164, ("5a2a1f", "6b3224", "4c241b"), 22, 24, 0.95)
    bust[..., 3] *= np.clip(yy * 2.2 - 0.55, 0, 1)
    write("bust_lit", bust)
    # A dab of light paint, for the game to color: a stop on the act map.
    write("dab", dab(128, 64, 31))
    # The same, long: HP, mana, and every other bar.
    write("drag", slab(320, 32, ("eeeae4", "ffffff", "e2dcd4"), 32, 2.4, 1.0, strokes=2, streak=0.05))
    # Under a heading: one dry stroke.
    line = np.zeros((40, 760, 4), np.float32)
    stroke = slab(760, 16, ("b04a34", "9c3f2d", "bd5a40"), 13, 1, 0.95, strokes=1, streak=0.1)
    rng = np.random.default_rng(3)
    fade = np.clip(np.linspace(0, 6, 760), 0, 1) * np.clip(np.linspace(3.2, 0, 760) + rng.normal(0, 0.05, 760), 0, 1)
    line[12:28] = stroke
    grain = cv2.GaussianBlur(rng.random((40, 760)).astype(np.float32), (0, 0), sigmaX=26, sigmaY=0.8)
    grain = (grain - grain.min()) / np.ptp(grain)
    line[..., 3] *= np.clip(fade[None] * 1.7 - grain * 0.9, 0, 1)
    write("ornament", line)
    yy, xx = np.mgrid[0:200, 0:200].astype(np.float32) / 199 * 2 - 1
    soft = np.clip(1.25 - np.maximum(np.abs(xx), np.abs(yy)) * 1.25, 0, 1) ** 1.4 * 0.86
    write("veil", np.dstack([np.broadcast_to(rgb("0f0c0b"), (200, 200, 3)), soft]))
    yy, xx = np.mgrid[0:270, 0:480].astype(np.float32)
    yy, xx = yy / 269, xx / 479
    dark = np.broadcast_to(rgb("0e0b0a"), (270, 480, 3))
    write("shade_all", np.dstack([dark, 0.60 + 0.22 * np.abs(yy * 2 - 1) ** 2]))
    # The near and far edges of a painting, dark enough to write on.
    write("shade_dusk", np.dstack([dark, np.clip(np.maximum((yy - 0.70) * 2.6, (0.17 - yy) * 3.2) + 0.10 * np.abs(xx * 2 - 1) ** 3, 0, 0.80)]))
    # The draft's right side, where the paths are read.
    write("shade_draft", np.dstack([dark, np.clip(np.maximum(np.clip((xx - 0.34) * 3.2, 0, 0.60), np.maximum((yy - 0.72) * 2.8, 0.05)), 0, 0.80)]))
    # A day's words down the left; the loadout's ledge; and a shop's right.
    edge = np.maximum((yy - 0.76) * 2.4, (0.13 - yy) * 2.6)
    write("shade_words", np.dstack([dark, np.clip(np.maximum(np.clip((0.74 - xx) * 2.0, 0, 0.58), edge), 0.04, 0.78)]))
    # A page of words the width of the screen: the scene is only a glow behind it.
    write("shade_page", np.dstack([dark, np.clip(np.maximum(0.80 - np.clip((xx - 0.80) * 3.0, 0, 0.62), edge), 0.04, 0.84)]))
    # The dawn a won run ends in is bright, so its words need more dark.
    write("shade_dawn", np.dstack([dark, np.clip(np.maximum(np.clip((0.78 - xx) * 2.4, 0, 0.78), edge), 0.04, 0.84)]))
    write("shade_loadout", np.dstack([dark, np.clip(np.maximum(edge, 0.30 * (1 - yy)), 0.10, 0.74)]))
    write("shade_shop", np.dstack([dark, np.clip(np.maximum(np.clip((xx - 0.36) * 2.2, 0, 0.60), edge), 0.04, 0.78)]))
    # The act map's left side, where the day's fight is told.
    write("shade_route", np.dstack([dark, np.clip(np.maximum((0.42 - xx) * 2.4, np.maximum((yy - 0.74) * 2.4, (0.14 - yy) * 3.0)), 0, 0.72)]))
    write("shade_soft", np.dstack([dark, np.clip(0.10 + 0.55 * yy ** 2, 0, 1)]))
    write("shade_left", np.dstack([dark, np.clip(0.62 - xx * 1.3, 0, 1)]))
    for name, on in (("toggle_on", True), ("toggle_off", False)):
        t = slab(72, 36, MADDER if on else WASH, 14, 4, 1.0, strokes=2)
        x = 50 if on else 22
        knob = np.zeros((36, 72), np.float32)
        cv2.ellipse(knob, (x, 18), (12, 11), 14, 0, 360, 1.0, -1, cv2.LINE_AA)
        t[..., :3] = t[..., :3] * (1 - knob[..., None]) + rgb("e9dfcc" if on else "8a7a68") * knob[..., None]
        t[..., 3] = np.maximum(t[..., 3], knob)
        write(name, t)


if __name__ == "__main__":
    if len(sys.argv) > 1:
        TO = pathlib.Path(sys.argv[1])
    main()
