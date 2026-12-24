#!/usr/bin/env python3
"""Draws the UI's frames as nine-patches (art/packs/riftkit/ui/frames/):
navy enamel in gold and colored rims with notched corners, the gold button,
and the ornaments. Sizes and margins are UiStyle.FRAMES'.

  python3 scenes/frames.py [folder]
"""
import math
import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paint import rgb  # noqa: E402

PACK = pathlib.Path(__file__).resolve().parents[4] / "art" / "packs" / "riftkit" / "ui" / "frames"
K = 4
INK = (12, 10, 26)


def hexa(c, a=255):
    return tuple(int(v * 255) for v in rgb(c)) + (a,)


def notched(x0, y0, x1, y1, n):
    """A box with its corners cut, `n` in."""
    return [(x0 + n, y0), (x1 - n, y0), (x1, y0 + n), (x1, y1 - n), (x1 - n, y1), (x0 + n, y1), (x0, y1 - n), (x0, y0 + n)]


def gradient(size, top, bottom, alpha):
    w, h = size
    t = np.linspace(0, 1, h)[:, None, None]
    a = rgb(top) * (1 - t) + rgb(bottom) * t
    a = np.broadcast_to(a, (h, w, 3))
    return Image.fromarray((np.dstack([a, np.full((h, w), alpha / 255.0)]) * 255).astype(np.uint8), "RGBA")


def frame(size, top, bottom, rim, notch=10, alpha=244, inner=None, wide=2.0, glow=None, corners=False, shadow=True, sheen=0, flush=False):
    w, h = size[0] * K, size[1] * K
    pad = (6 if flush is False else 1) * K
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    box = (pad, pad, w - pad, h - pad)
    shape = notched(*box, notch * K)
    if shadow or glow:
        soft = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        ImageDraw.Draw(soft).polygon([(x, y + (1.5 * K if not glow else 0)) for x, y in shape], fill=hexa(glow, 210) if glow else (4, 6, 14, 150))
        out = Image.alpha_composite(out, soft.filter(ImageFilter.GaussianBlur(2.6 * K if glow else 2.2 * K)))
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).polygon(shape, fill=255)
    body = gradient((w, h), top, bottom, 255)
    solid = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    solid.paste(body, (0, 0), mask)
    if alpha < 255:
        r, g, b, a = solid.split()
        solid = Image.merge("RGBA", (r, g, b, a.point(lambda v: v * alpha // 255)))
    hole = Image.composite(Image.new("RGBA", (w, h), (0, 0, 0, 0)), out, mask)
    out = Image.alpha_composite(hole, solid)

    def line(points, color, thick):
        # On its own layer, so a see-through line blends with what's under it.
        layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        ImageDraw.Draw(layer).line(points, fill=color, width=max(1, int(thick)), joint="curve")
        return Image.alpha_composite(out, layer)

    loop = lambda pts: pts + [pts[0], pts[1]]
    if sheen:
        # Light along the top edge, inside the rim.
        y = box[1] + 3.2 * K
        out = line([(box[0] + (notch + 1) * K, y), (box[2] - (notch + 1) * K, y)], (255, 255, 255, sheen * 4), 1.6 * K)
    out = line(loop(shape), INK + (255,), (wide + 1.6) * K)
    out = line(loop(shape), hexa(rim), wide * K)
    if inner:
        gap = 5 * K
        out = line(loop(notched(box[0] + gap, box[1] + gap, box[2] - gap, box[3] - gap, notch * K * 0.82)), hexa(inner, 70), 0.9 * K)
    if corners:
        d = ImageDraw.Draw(out)
        for x, y in ((box[0] + notch * K * 0.5, box[1] + notch * K * 0.5), (box[2] - notch * K * 0.5, box[1] + notch * K * 0.5), (box[0] + notch * K * 0.5, box[3] - notch * K * 0.5), (box[2] - notch * K * 0.5, box[3] - notch * K * 0.5)):
            s = 4.6 * K
            d.polygon([(x, y - s), (x + s, y), (x, y + s), (x - s, y)], fill=INK + (255,))
            s = 3.0 * K
            d.polygon([(x, y - s), (x + s, y), (x, y + s), (x - s, y)], fill=hexa(rim))
    return out.resize(size, Image.LANCZOS)


def ornament(color, w=420, h=22):
    """A line under a heading: a diamond, and hairlines fading out."""
    out = Image.new("RGBA", (w * K, h * K), (0, 0, 0, 0))
    d = ImageDraw.Draw(out, "RGBA")
    cx, cy = w * K / 2, h * K / 2
    for x in range(int(cx + 16 * K), w * K, 2):
        t = (x - cx) / cx
        a = int(255 * max(0.0, 1 - t) ** 0.8)
        for sx in (x, 2 * cx - x):
            d.line([(sx, cy - 0.8 * K), (sx, cy + 0.8 * K)], fill=hexa(color, a), width=2)
    for s, c in ((8, INK + (255,)), (6, hexa(color)), (2.6, hexa("#fff6d8"))):
        d.polygon([(cx, cy - s * K), (cx + s * K * 1.15, cy), (cx, cy + s * K), (cx - s * K * 1.15, cy)], fill=c)
    for sx in (-1, 1):
        x = cx + sx * 19 * K
        s = 3 * K
        d.polygon([(x, cy - s), (x + s, cy), (x, cy + s), (x - s, cy)], fill=hexa(color))
    return out.resize((w, h), Image.LANCZOS)


def shade(w, h, how):
    """Soft darks laid over a scene so words read on it."""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = xx / (w - 1), yy / (h - 1)
    if how == "left":
        a = np.clip(1 - u / 0.66, 0, 1) ** 0.8 * 0.92
    elif how == "all":
        d = np.hypot((u - 0.5) * 1.3, (v - 0.5) * 1.1)
        a = 0.46 + 0.34 * np.clip(d / 0.8, 0, 1)
    else:  # soft: top and bottom only
        a = np.clip(1 - v / 0.30, 0, 1) ** 1.4 * 0.62 + np.clip((v - 0.62) / 0.38, 0, 1) ** 1.4 * 0.72
    rgbv = np.broadcast_to(np.array([9, 12, 28], np.uint8), (h, w, 3))
    return Image.fromarray(np.dstack([rgbv, (np.clip(a, 0, 1) * 255).astype(np.uint8)]), "RGBA")


def veil(size=128, soft=40):
    """A soft dark behind words over a scene, fading out at every side."""
    a = Image.new("L", (size, size), 0)
    ImageDraw.Draw(a).rectangle([soft, soft, size - soft - 1, size - soft - 1], fill=190)
    a = a.filter(ImageFilter.GaussianBlur(soft * 0.42))
    out = Image.new("RGBA", (size, size), (9, 12, 28, 255))
    out.putalpha(a)
    return out


def toggle(on, off_alpha=255):
    """A switch: a notched track, and its knob at the left (off) or right."""
    w, h = 68, 36
    out = frame((w, h), "#3f8f88" if on else "#141d2e", "#2b6b68" if on else "#0f1624", "#8fe6da" if on else "#6f8aa6", 9, 255, shadow=False, wide=1.8, flush=True).resize((w * K, h * K), Image.LANCZOS)
    d = ImageDraw.Draw(out)
    x, y, r = (w - 19 if on else 19) * K, h * K / 2, 10.5 * K
    diamond = lambda s: [(x, y - s), (x + s, y), (x, y + s), (x - s, y)]
    d.polygon(diamond(r + 1.6 * K), fill=INK + (255,))
    d.polygon(diamond(r), fill=hexa("#ffe39a" if on else "#8a9cb2"))
    return out.resize((w, h), Image.LANCZOS)


def main():
    to = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else PACK
    to.mkdir(parents=True, exist_ok=True)
    gold, line, teal, rift, ember = "#d9b25a", "#4d6b80", "#3fc8b8", "#a58be6", "#e07a48"
    s = (96, 96)
    pictures = {
        "panel": frame(s, "#1d2a42", "#121a2c", gold, 12, 246, inner=gold, corners=True),
        "panel_plain": frame(s, "#1a2438", "#111827", line, 10, 236),
        "well": frame(s, "#0e1524", "#121b2d", "#2c3d55", 8, 225, shadow=False, wide=1.4, flush=True),
        "tip": frame(s, "#1b263c", "#141c2e", gold, 8, 252, wide=1.6),
        "button": frame((96, 64), "#2b3b58", "#1a253a", "#6f8aa6", 9, 255, sheen=9),
        "button_hover": frame((96, 64), "#38507a", "#22324f", "#ffe39a", 9, 255, sheen=12),
        "button_pressed": frame((96, 64), "#1a2438", "#22304a", gold, 9, 255),
        "button_disabled": frame((96, 64), "#1c2536", "#161d2c", "#364860", 9, 190, shadow=False),
        "gold": frame((96, 64), "#ffe08a", "#dc9f3e", "#fff0bd", 9, 255, sheen=26),
        "gold_hover": frame((96, 64), "#ffeca8", "#f0b850", "#ffffff", 9, 255, glow="#ffd66e", sheen=34),
        "gold_pressed": frame((96, 64), "#d39a3c", "#e9b854", "#fff0bd", 9, 255),
        "gold_disabled": frame((96, 64), "#6d6350", "#524a3e", "#857a62", 9, 200, shadow=False),
        "bar": frame((96, 96), "#1a2438", "#0e1422", "#2c3d55", 0, 248, shadow=False, wide=1, flush=True),
        "ornament": ornament(gold),
        "veil": veil(),
        "toggle_on": toggle(True),
        "toggle_off": toggle(False),
        "shade_left": shade(480, 270, "left"),
        "shade_all": shade(480, 270, "all"),
        "shade_soft": shade(480, 270, "soft"),
    }
    for name, rim in dict(line="#5a7690", gold=gold, teal=teal, rift=rift, ember=ember).items():
        pictures["card_" + name] = frame(s, "#24334e", "#172136", rim, 10, 250, inner=rim)
        pictures["card_" + name + "_lit"] = frame(s, "#2e4266", "#1c2a45", "#ffe39a" if name == "line" else rim, 10, 255, inner=rim, glow=rim if name != "line" else gold, wide=2.6)
    for name, picture in pictures.items():
        picture.save(to / (name + ".png"))


if __name__ == "__main__":
    main()
