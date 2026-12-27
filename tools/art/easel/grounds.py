#!/usr/bin/env python3
"""Paints Act 2's water with our brush alone, in broad quiet strokes that
repeat without a seam, and the ground Rift Collapse has broken: black slabs
with ember in the cracks. (What the fights stand on is stage.py's.)

  python3 grounds.py
"""
import cv2
import numpy as np

import brush
from cut import PACK

SIDE = 1024
GROUNDS = {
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


def cracked(seed, count):
    """Slabs of rock that repeat: how far each point is from the nearest crack,
    and which slab it's on."""
    rng = np.random.default_rng(seed)
    side = int(round(count ** 0.5))
    at = (np.stack(np.meshgrid(np.arange(side), np.arange(side)), -1).reshape(-1, 2) + rng.uniform(0.12, 0.88, (side * side, 2))) / side * SIDE
    yy, xx = np.mgrid[0:SIDE, 0:SIDE].astype(np.float32)
    # The cracks aren't ruled.
    xx = xx + (noise(rng, 22) - 0.5) * 46
    yy = yy + (noise(rng, 22) - 0.5) * 46
    one, two, slab = np.full_like(xx, 1e9), np.full_like(xx, 1e9), np.zeros(xx.shape, int)
    for i, (x, y) in enumerate(at):
        dx = np.abs(xx - x) % SIDE
        dy = np.abs(yy - y) % SIDE
        far = np.hypot(np.minimum(dx, SIDE - dx), np.minimum(dy, SIDE - dy))
        nearer = far < one
        two = np.where(nearer, one, np.minimum(two, far))
        slab = np.where(nearer, i, slab)
        one = np.minimum(one, far)
    return (two - one) / 2, slab, rng


def broken():
    """What's left where the rift has eaten the ground, and the cracks that open
    on the ring it eats next (see through between them)."""
    ember, hot = np.array([0.88, 0.32, 0.15], np.float32), np.array([1.0, 0.72, 0.42], np.float32)
    away, slab, rng = cracked(4, 25)
    shade = rng.uniform(0.6, 1.35, slab.max() + 1).astype(np.float32)[slab][..., None]
    rock = np.array([0.085, 0.066, 0.058], np.float32) * shade * (0.8 + 0.4 * noise(rng, 20)[..., None])
    # Each slab's far edge takes a little of the light under it.
    rock = rock + ember * 0.16 * np.exp(-away / 15)[..., None]
    crack = np.clip(1 - away / 6.5, 0, 1)[..., None]
    heat = np.clip(noise(rng, 90) * 1.5 - 0.1, 0.3, 1)[..., None]
    made = rock * (1 - crack) + (ember * (1 - crack ** 3) + hot * crack ** 3) * heat * crack
    save("collapse_tile", over(made, 9))
    away, slab, rng = cracked(11, 25)
    crack = np.clip(1 - away / 5.0, 0, 1)
    glow = np.exp(-away / 16) * 0.5
    alpha = np.clip(np.maximum(crack, glow), 0, 1)[..., None]
    made = ember * (1 - crack[..., None] ** 2) + hot * crack[..., None] ** 2
    save("collapse_warn_tile", np.dstack([made, alpha]))


def over(picture, seed):
    """Our brush over it, in short strokes, still without a seam."""
    made = brush.paint(np.tile(picture, (2, 2, 1)).astype(np.float32), sizes=(26, 13, 7), seed=seed, loose=0.8)
    half = SIDE // 2
    return np.roll(made[half:half + SIDE, half:half + SIDE], (half, half), (0, 1)).clip(0, 1)


def save(name, made):
    to = PACK / "ui" / "arena" / (name + ".webp")
    turned = np.dstack([made[..., 2::-1], made[..., 3:]])
    cv2.imwrite(str(to), (turned.clip(0, 1) * 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 90])
    print(name)


if __name__ == "__main__":
    broken()
    for i, (name, colors) in enumerate(GROUNDS.items()):
        paint(name, colors, i + 6)
