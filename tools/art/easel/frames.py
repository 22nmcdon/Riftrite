#!/usr/bin/env python3
"""Paints the UI's pieces: slabs and strokes of dark paint with ragged ends,
laid straight over the pictures. No rims, no corners.

  python3 frames.py [folder]

Each is a nine-patch (`UiStyle` has their margins). They're painted wide, so
their bristle marks stretch the way a stroke does.
"""
import pathlib
import sys

import cv2
import numpy as np

import brush

TO = pathlib.Path(__file__).resolve().parents[3] / "art" / "packs" / "painted" / "ui" / "frames"


def rgb(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)


def slab(w, h, colors, seed, edge=9, alpha=0.95, strokes=None, streak=0.10, lit=None):
    """A slab of paint `w` by `h`: long strokes side by side, their ends
    running out raggedly at the left and right, `edge` pixels of it."""
    rng = np.random.default_rng(seed)
    k = 2
    W, H = w * k, h * k
    made = [brush._bristles(rng, dry=0.12) for _ in range(8)]
    # Broad brushes: their tracks are wide and soft.
    made = [(m[0], cv2.GaussianBlur(m[1], (0, 0), sigmaX=6, sigmaY=1.6)) for m in made]
    shapes, ridges = np.stack([m[0] for m in made]), np.stack([m[1] for m in made])
    canvas = np.empty((H, W, 3), np.float32)
    canvas[:] = rgb(colors[0])
    height, cover = np.zeros((H, W), np.float32), np.zeros((H, W), np.float32)
    n = strokes or max(3, int(h / 34))
    rows = []
    for turn_ in range(3):
        for i in range(n):
            c = rgb(colors[rng.integers(0, len(colors))]) * rng.uniform(1 - streak, 1 + streak)
            c2 = rgb(colors[rng.integers(0, len(colors))]) * rng.uniform(1 - streak, 1 + streak)
            thick = H / n * rng.uniform(1.25, 2.0)
            y = np.clip((i + 0.5) / n * H + rng.normal(0, 3 * k), edge * k * 0.3 + thick * 0.44, H - edge * k * 0.3 - thick * 0.44) if n > 1 else H / 2
            long = (W - edge * k * rng.uniform(0.0, 4.6)) * 1.05
            x = W / 2 + rng.normal(0, edge * k * 0.8)
            rows.append([x, y, rng.normal(0, 0.011 if h > 100 else 0.016) + np.pi * (rng.random() < 0.5), long, thick, *c, rng.uniform(0.75, 1.0), rng.integers(0, 8), *c2, rng.normal(0, 0.012)])
    brush._lay(canvas, height, cover, np.array(rows, np.float32), shapes, ridges)
    inside = np.zeros((H, W), np.float32)
    m = edge * k
    inside[int(m * 1.1):H - int(m * 1.1), int(m * 2.8):W - int(m * 2.8)] = 1
    cover = np.maximum(cover, cv2.GaussianBlur(inside, (0, 0), 3 * k))
    relief = cv2.Sobel(cv2.GaussianBlur(height, (0, 0), 1.2), cv2.CV_32F, 0, 1, ksize=3)
    canvas = np.clip(canvas * (1 - relief[..., None] * 0.16), 0, 1)
    if lit is not None:
        # A dry pass of light along the top and one end.
        band = np.zeros((H, W), np.float32)
        glow = np.array([[W * 0.5, m * 0.95, 0.0, W * 0.98, 5 * k, *rgb(lit), 0.95, 1, *rgb(lit), 0], [m * 1.1, H * 0.5, np.pi / 2, H * 0.92, 5 * k, *rgb(lit), 0.9, 3, *rgb(lit), 0],
                         [W * 0.5, H - m * 0.95, np.pi, W * 0.97, 4 * k, *rgb(lit), 0.8, 5, *rgb(lit), 0], [W - m * 1.1, H * 0.5, -np.pi / 2, H * 0.9, 4 * k, *rgb(lit), 0.7, 6, *rgb(lit), 0]], np.float32)
        brush._lay(canvas, height, band, glow, shapes, ridges)
        cover = np.maximum(cover, band)
    picture = np.dstack([canvas, np.clip(cover, 0, 1) * alpha])
    return cv2.resize(picture, (w, h), interpolation=cv2.INTER_AREA)


def write(name, picture):
    TO.mkdir(parents=True, exist_ok=True)
    brush.save(TO / (name + ".png"), picture[..., :3], picture[..., 3])


UMBER = ("191512", "1d1815", "15110f", "211b17")
WASH = ("241d19", "2a221d", "1f1916", "2d2420")
CARD = ("27201b", "2d241f", "231c18", "312721")
MADDER = ("8e2f25", "a03a2c", "822a21", "ab4433")
BONE = ("d8cbb4", "e3d8c3", "cbbda4", "e9dfcc")


def lighter(colors, k):
    return tuple("%02x%02x%02x" % tuple(int(min(1, v) * 255) for v in rgb(c) * k) for c in colors)


def main():
    write("panel", slab(420, 360, UMBER, 1, 11, 0.955))
    write("panel_plain", slab(360, 220, UMBER, 2, 8, 0.93))
    write("tip", slab(360, 200, UMBER, 3, 8, 0.985))
    write("well", slab(320, 120, ("100d0b", "130f0d", "0e0b0a"), 4, 6, 0.75))
    write("bar", slab(512, 96, UMBER, 5, 0.01, 1.0))
    for name, rim, seed in (("line", None, 6), ("gold", "b5694a", 7), ("teal", "7f9f86", 8), ("rift", "a987ad", 9), ("ember", "c5502f", 10)):
        write("card_" + name, slab(380, 300, CARD, seed, 10, 0.965, lit=None if rim is None else None))
        write("card_%s_lit" % name, slab(380, 300, lighter(CARD, 1.32), seed, 10, 0.98, lit=rim or "a8957e"))
    write("button", slab(320, 72, WASH, 11, 8, 0.93, strokes=3))
    write("button_hover", slab(320, 72, lighter(WASH, 1.55), 11, 7, 0.97, strokes=3))
    write("button_pressed", slab(320, 72, lighter(WASH, 0.8), 11, 8, 0.97, strokes=3))
    write("button_disabled", slab(320, 72, WASH, 11, 9, 0.42, strokes=3))
    write("gold", slab(320, 72, MADDER, 12, 7, 0.99, strokes=3, streak=0.08))
    write("gold_hover", slab(320, 72, lighter(MADDER, 1.22), 12, 6, 1.0, strokes=3, streak=0.08))
    write("gold_pressed", slab(320, 72, lighter(MADDER, 0.8), 12, 7, 1.0, strokes=3, streak=0.08))
    write("gold_disabled", slab(320, 72, ("4a302a", "54362f", "452c26"), 12, 8, 0.62, strokes=3))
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
