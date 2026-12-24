#!/usr/bin/env python3
"""Paints what the fights stand on, with our brush alone: each act's ground
and Act 2's water, in broad quiet strokes that repeat without a seam. They
stay in the middle of the light, so dark beasts and pale robes both show.

  python3 grounds.py
"""
import cv2
import numpy as np

import brush
from cut import PACK

SIDE = 1024
GROUNDS = {
    "ground_tile": ("5f4e40", "6d5a49", "7b6652", "51433a", "857059", "6a5346"),
    "ground_tile_act2": ("48544a", "566253", "3d4841", "667060", "59604f"),
    "ground_tile_act3": ("544d5c", "625869", "474150", "6f6474", "5b4c5a"),
    "water_tile": ("2b3b38", "34463f", "24322f", "3f544b"),
}


def noise(rng, size):
    """Soft noise that repeats."""
    grid = rng.random((SIDE, SIDE)).astype(np.float32)
    big = np.tile(grid, (3, 3))
    soft = cv2.GaussianBlur(big, (0, 0), sigmaX=size * 1.5, sigmaY=size)[SIDE:2 * SIDE, SIDE:2 * SIDE]
    return (soft - soft.min()) / np.ptp(soft)


def paint(name, colors, seed):
    rng = np.random.default_rng(seed)
    few = np.array([[int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)] for c in colors], np.float32)
    level = np.clip(0.55 * noise(rng, 70) + 0.35 * noise(rng, 26) + 0.10 * noise(rng, 9), 0, 0.999)
    order = few[np.argsort(few.mean(1))]
    at = (level - level.min()) / np.ptp(level) * (len(order) - 1)
    low = np.floor(at).astype(int).clip(0, len(order) - 2)
    picture = order[low] * (1 - (at - low))[..., None] + order[low + 1] * (at - low)[..., None]
    half = SIDE // 2
    wide = np.tile(picture, (2, 2, 1))
    over = brush.paint(np.roll(wide, (half, half), (0, 1)), sizes=(70, 34, 17), seed=seed, loose=1.2)
    made = over[half:half + SIDE, half:half + SIDE]
    # The strokes that cross its edges are the same on both sides.
    for axis in (0, 1):
        turned = np.roll(made, half, axis)
        far = np.abs(np.linspace(-1, 1, SIDE))
        k = np.clip((far - 0.72) / 0.26, 0, 1)
        k = (k * k * (3 - 2 * k)).reshape((-1, 1, 1) if axis == 0 else (1, -1, 1))
        made = made * (1 - k) + turned * k
    made = np.clip(made + picture.mean((0, 1)) - made.mean((0, 1)), 0, 1)
    to = PACK / "ui" / "arena" / (name + ".webp")
    to.parent.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(to), (made[..., ::-1] * 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 90])
    print(name)


if __name__ == "__main__":
    for i, (name, colors) in enumerate(GROUNDS.items()):
        paint(name, colors, i + 3)
