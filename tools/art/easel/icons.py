#!/usr/bin/env python3
"""Paints the small signs (items, nodes, camp, statuses) with our brush: each
drawing under `art/ui/` in the look's own colors, then gone over in strokes.
Their shapes stay, so what players know still reads.

  python3 icons.py [start of a path...]
"""
import io
import pathlib
import re
import sys

import cairosvg
import cv2
import numpy as np
from PIL import Image

import brush
from cut import PACK, ROOT

FOLDERS = ("items", "nodes", "camp", "statuses")
SIDE = 256
# The old look's colors, in this one's.
COLORS = {
    "ffd66e": "e0a27c", "e0b54a": "c07a54", "ffd27f": "e0a27c", "6a4c1c": "5c2f20", "2b2414": "2a1b14",  # gold: clay
    "62f2df": "e9b79a", "8ff5e8": "b4cbb3", "3fc8b8": "7f9f86", "10302e": "1f2a22", "162a2c": "1f2a22", "135247": "2f4034",  # aqua: ivory and moss
    "9b82d0": "9a6a8c", "c9b3f5": "c8a0bb", "e3d6ff": "ead8e2", "2e2140": "2b1a24", "46355e": "4a2c3e", "1f1a30": "20151b",  # violet: mauve
    "1a1024": "15100e", "0c0a1a": "120e0c", "1b2433": "1d1815", "27262a": "26201c",  # ink and navy: umber
    "f1e6c8": "ece2d0", "e9e1cc": "d9cdb6", "b9ae93": "a3937c", "cdb98e": "bfa98a",
    "e0564a": "c04a36", "8f2c2a": "7c261d", "ff9a7a": "e58a62", "ff9a3c": "e07f46", "b9d67a": "a3b56c", "d9ef9a": "c5d199", "22301c": "232a18",
    "ff8fa3": "b8788a", "e0708a": "a85f70", "2e1420": "291419",
}


def recolored(text):
    return re.sub(r"#([0-9a-fA-F]{6})\b", lambda m: "#" + COLORS.get(m[1].lower(), m[1]), text)


def paint(path, seed):
    drawn = cairosvg.svg2png(bytestring=recolored(path.read_text()).encode(), output_width=SIDE * 2, output_height=SIDE * 2)
    picture = np.asarray(Image.open(io.BytesIO(drawn)).convert("RGBA")).astype(np.float32) / 255
    color, alpha = picture[..., :3], picture[..., 3]
    plain = color[alpha > 0.5]
    tinted = len(plain) and plain.min() > 0.97  # a white glyph the game colors
    filled = color * alpha[..., None] + cv2.GaussianBlur(color * alpha[..., None], (0, 0), 6) * (1 - alpha[..., None])
    over, _ = brush.paint(np.clip(filled, 0, 1), sizes=(34, 18, 9), seed=seed, alpha=alpha)
    rng = np.random.default_rng(seed)
    if tinted:
        # Dry marks in its strokes, light enough to take the game's color.
        grain = cv2.GaussianBlur(rng.random(alpha.shape).astype(np.float32), (0, 0), sigmaX=14, sigmaY=1.6)
        grain = (grain - grain.min()) / np.ptp(grain)
        over = np.ones_like(color) * (0.80 + 0.20 * grain[..., None])
    else:
        over = color * 0.35 + over * 0.65
    # An edge that isn't ruled.
    wave = [cv2.GaussianBlur(rng.random(alpha.shape).astype(np.float32) - 0.5, (0, 0), 7) for _ in range(2)]
    yy, xx = np.mgrid[0:SIDE * 2, 0:SIDE * 2].astype(np.float32)
    push = [w / (np.abs(w).max() + 1e-6) * 5.0 for w in wave]
    out = cv2.remap(np.dstack([over * alpha[..., None], alpha]), xx + push[0], yy + push[1], cv2.INTER_LINEAR)
    out = cv2.resize(out, (SIDE, SIDE), interpolation=cv2.INTER_AREA).clip(0, 1)
    shown = np.where(out[..., 3:] > 0.004, out[..., :3] / np.maximum(out[..., 3:], 0.004), 0)
    to = PACK / "ui" / path.relative_to(ROOT / "art" / "ui").with_suffix(".webp")
    to.parent.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(to), (np.dstack([shown[..., ::-1], out[..., 3]]).clip(0, 1) * 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92])


def main():
    n = 0
    for folder in FOLDERS:
        for path in sorted((ROOT / "art" / "ui" / folder).rglob("*.svg")):
            name = str(path.relative_to(ROOT / "art" / "ui"))
            if len(sys.argv) > 1 and not any(name.startswith(s) for s in sys.argv[1:]):
                continue
            n += 1
            paint(path, n)
    print(n, "painted")


if __name__ == "__main__":
    main()
