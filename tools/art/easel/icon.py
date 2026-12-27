"""The game's icon: the title's tear and the three under it, on a rough slab.

    python3 icon.py
"""
import pathlib

import cv2
import numpy as np

HERE = pathlib.Path(__file__).resolve().parent
ART = HERE.parents[2] / "art"
SIZE = 512
# Where the tear meets the rock on the title's painting: left, top, side.
CROP = (1098, 384, 470)


def slab_mask(size, seed):
    """A square of rock with chipped sides, soft by a pixel."""
    rng = np.random.default_rng(seed)
    big = size * 4
    lo, hi = big * 0.055, big * 0.945
    points = []
    for side in range(4):
        along = np.sort(rng.uniform(0.10, 0.90, 7))
        for t in (0.045, *along, 0.955):
            depth = rng.uniform(-0.012, 0.014) * big
            a, b = lo + (hi - lo) * t, lo + depth
            points.append([(a, b), (big - b, a), (big - a, big - b), (b, big - a)][side])
    mask = np.zeros((big, big), np.uint8)
    cv2.fillPoly(mask, [np.array(points, np.int32)], 255)
    return cv2.resize(mask, (size, size), interpolation=cv2.INTER_AREA).astype(np.float32) / 255


def main():
    title = cv2.imread(str(ART / "packs/painted/ui/backgrounds/title.webp"))
    left, top, side = CROP
    face = cv2.resize(title[top:top + side, left:left + side], (SIZE, SIZE), interpolation=cv2.INTER_CUBIC).astype(np.float32) / 255
    # A small picture needs its light and dark further apart.
    face = np.clip((face - 0.42) * 1.18 + 0.44, 0, 1)
    mask = slab_mask(SIZE, 5)
    # The slab's own edge: lit above, dark below.
    inner = cv2.erode(mask, np.ones((9, 9), np.float32))
    rim = np.clip(mask - inner, 0, 1)[..., None]
    yy = np.linspace(1, 0, SIZE)[:, None, None]
    lit = np.array([0x4a, 0x69, 0xb5], np.float32) / 255 * yy + np.array([0x12, 0x10, 0x16], np.float32) / 255 * (1 - yy)
    face = face * (1 - rim) + lit * rim
    out = np.dstack([face, mask])
    cv2.imwrite(str(ART / "icon.png"), (out * 255).round().clip(0, 255).astype(np.uint8))


if __name__ == "__main__":
    main()
