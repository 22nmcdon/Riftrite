#!/usr/bin/env python3
"""Draws the game's icon (art/icon.png): a gold-rimmed hex of night with the
rift torn through it, lit from inside.

  python3 scenes/icon.py [file]
"""
import math
import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paint import rgb  # noqa: E402

TO = pathlib.Path(__file__).resolve().parents[4] / "art" / "icon.png"
S = 1024


def hexa(c, a=255):
    return tuple(int(v * 255) for v in rgb(c)) + (a,)


def hexagon(r, cx=S / 2, cy=S / 2):
    return [(cx + r * math.cos(math.radians(60 * i - 90)), cy + r * math.sin(math.radians(60 * i - 90))) for i in range(6)]


def layer():
    return Image.new("RGBA", (S, S), (0, 0, 0, 0))


def tear(width):
    """The rift: a jagged blade of light from top to bottom."""
    spine = [(556, 150), (478, 330), (548, 420), (452, 560), (540, 660), (470, 880)]
    widths = [0, 34, 52, 62, 40, 0]
    left = [(x - w * width, y - 8) for (x, y), w in zip(spine, widths)]
    right = [(x + w * width, y + 10) for (x, y), w in zip(spine, widths)]
    return left + right[::-1]


def main():
    out = layer()
    ImageDraw.Draw(out).polygon(hexagon(500), fill=(12, 10, 26, 255))
    ImageDraw.Draw(out).polygon(hexagon(484), fill=hexa("#ffe39a"))
    ImageDraw.Draw(out).polygon(hexagon(462), fill=hexa("#c08a34"))
    ImageDraw.Draw(out).polygon(hexagon(440), fill=(12, 10, 26, 255))
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).polygon(hexagon(428), fill=255)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S
    t = yy[..., None]
    night = rgb("#1b2c4e") * (1 - t) + rgb("#3b2560") * t
    glow = np.exp(-(((xx - 0.5) / 0.16) ** 2 + ((yy - 0.5) / 0.42) ** 2))[..., None]
    night = np.clip(night + glow * rgb("#2fb7ad") * 0.75, 0, 1)
    body = Image.fromarray((np.dstack([night, np.ones((S, S))]) * 255).astype(np.uint8), "RGBA")
    out.paste(body, (0, 0), mask)
    # Two shards of ground either side, the light between them.
    d = ImageDraw.Draw(out)
    for side in (-1, 1):
        x = S / 2
        rock = [(x + side * 330, 560), (x + side * 120, 590), (x + side * 160, 700), (x + side * 230, 800), (x + side * 320, 660)]
        d.polygon(rock, fill=(12, 10, 26, 255))
        inner = [(px + (x + side * 235 - px) * 0.1, py + (670 - py) * 0.1) for px, py in rock]
        d.polygon(inner, fill=hexa("#7a4d2c" if side < 0 else "#5b3a48"))
        d.polygon([inner[0], inner[1], (x + side * 150, 630), (x + side * 315, 605)], fill=hexa("#f0c25a" if side < 0 else "#c9963f"))
    for width, color, blur in ((3.4, "#39d6c4", 46), (2.0, "#7ff0dd", 18), (1.32, "#0c0a1a", 0), (1.0, "#bffbea", 0), (0.5, "#ffffff", 0)):
        light = layer()
        ImageDraw.Draw(light).polygon(tear(width), fill=hexa(color))
        if blur:
            light = light.filter(ImageFilter.GaussianBlur(blur))
        light.putalpha(Image.composite(light.getchannel("A"), Image.new("L", (S, S), 0), mask))
        out = Image.alpha_composite(out, light)
    out.resize((256, 256), Image.LANCZOS).save(sys.argv[1] if len(sys.argv) > 1 else TO)


if __name__ == "__main__":
    main()
