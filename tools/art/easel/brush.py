"""The brush: turns any picture into a painted one, stroke by stroke.

Broad strokes of the picture's big shapes first, then smaller ones where it
still differs, each laid along the form it covers and carrying a little of its
neighbors' color. The paint has thickness, so the light catches its ridges.
Every picture the game shows goes through this, whoever made it, so they all
look painted by one hand.
"""
import cv2
import numpy as np
from numba import njit


def _bristles(rng, long=256, wide=64, dry=0.35):
    """One stroke's shape: bristle tracks that thin out and break off."""
    tracks = cv2.GaussianBlur(rng.random((wide, 1)).astype(np.float32), (1, 5), 0.9)
    tracks = (tracks - tracks.min()) / (np.ptp(tracks) + 1e-6)
    grain = cv2.GaussianBlur(rng.random((wide, long)).astype(np.float32), (0, 0), sigmaX=14, sigmaY=0.7)
    grain = (grain - grain.min()) / (np.ptp(grain) + 1e-6)
    x = np.linspace(0, 1, long, dtype=np.float32)[None, :]
    y = np.linspace(-1, 1, wide, dtype=np.float32)[:, None]
    ragged = cv2.GaussianBlur(rng.random((wide, 2)).astype(np.float32), (1, 3), 0.7)
    start = 0.02 + 0.07 * ragged[:, :1]
    stop = 0.98 - 0.30 * ragged[:, 1:]
    body = np.clip((x - start) * 30, 0, 1) * np.clip((stop - x) * 9, 0, 1)
    side = np.clip((1 - np.abs(y)) * 5 + (tracks - 0.6) * 1.2, 0, 1)
    load = 1 - np.clip(x - 0.35, 0, 1) * dry * 1.6
    alpha = body * side * np.clip((tracks * 0.55 + grain * 0.75 + load - 0.75) * 3.2, 0, 1)
    ridge = tracks * 0.7 + grain * 0.5
    return alpha.astype(np.float32), ridge.astype(np.float32)


@njit(cache=True, fastmath=True)
def _lay(canvas, height, cover, strokes, shapes, ridges):
    rows, cols, _ = canvas.shape
    count, wide, long = shapes.shape
    for s in range(strokes.shape[0]):
        cx, cy, angle, length, width, r, g, b, opacity, kind, r2, g2, b2, bend = strokes[s]
        k = int(kind)
        ca, sa = np.cos(angle), np.sin(angle)
        reach = 0.5 * np.sqrt(length * length + width * width) + abs(bend) * length * 0.3 + 1
        y0, y1 = max(0, int(cy - reach)), min(rows, int(cy + reach) + 1)
        x0, x1 = max(0, int(cx - reach)), min(cols, int(cx + reach) + 1)
        for y in range(y0, y1):
            for x in range(x0, x1):
                dx, dy = x - cx, y - cy
                u = (dx * ca + dy * sa) / length + 0.5
                if u <= 0.0 or u >= 1.0:
                    continue
                arc = bend * length * (0.25 - (u - 0.5) * (u - 0.5))
                v = (-dx * sa + dy * ca - arc) / width + 0.5
                if v <= 0.0 or v >= 1.0:
                    continue
                fu, fv = u * (long - 1), v * (wide - 1)
                iu, iv = int(fu), int(fv)
                if iu >= long - 1 or iv >= wide - 1:
                    continue
                tu, tv = fu - iu, fv - iv
                a = ((shapes[k, iv, iu] * (1 - tu) + shapes[k, iv, iu + 1] * tu) * (1 - tv)
                     + (shapes[k, iv + 1, iu] * (1 - tu) + shapes[k, iv + 1, iu + 1] * tu) * tv) * opacity
                if a <= 0.004:
                    continue
                ridge = ridges[k, iv, iu]
                shade = 0.93 + 0.14 * ridge
                mix = v
                canvas[y, x, 0] += (min(1.0, (r * (1 - mix) + r2 * mix) * shade) - canvas[y, x, 0]) * a
                canvas[y, x, 1] += (min(1.0, (g * (1 - mix) + g2 * mix) * shade) - canvas[y, x, 1]) * a
                canvas[y, x, 2] += (min(1.0, (b * (1 - mix) + b2 * mix) * shade) - canvas[y, x, 2]) * a
                height[y, x] += (ridge * min(1.0, width / 26.0) - height[y, x]) * a
                cover[y, x] += (1.0 - cover[y, x]) * a


def flow(picture, spread, rng, stray=0.5):
    """Which way strokes run: along the picture's forms, and wandering softly
    where it has none."""
    grey = cv2.GaussianBlur(cv2.cvtColor(picture, cv2.COLOR_RGB2GRAY), (0, 0), max(spread * 0.35, 1.0))
    gx, gy = cv2.Sobel(grey, cv2.CV_32F, 1, 0, ksize=3), cv2.Sobel(grey, cv2.CV_32F, 0, 1, ksize=3)
    a, b = cv2.GaussianBlur(gx * gx - gy * gy, (0, 0), spread), cv2.GaussianBlur(2 * gx * gy, (0, 0), spread)
    rows, cols = grey.shape
    drift = cv2.resize(rng.random((5, 8)).astype(np.float32), (cols, rows), interpolation=cv2.INTER_CUBIC) - 0.5
    weight = np.percentile(np.hypot(a, b), 60) * stray + 1e-9
    lean = drift * 1.6
    return 0.5 * np.arctan2(b - np.sin(2 * lean) * weight, a - np.cos(2 * lean) * weight) + np.pi / 2


def paint(picture, sizes=(110, 60, 32, 17, 9), focus=None, seed=7, loose=1.0, ground=None, thick=0.55, alpha=None):
    """`picture`: RGB, 0 to 1. `focus` (0 to 1): where the smallest strokes go.
    `alpha`: only paint here; returns the paint's own ragged edge with it."""
    rng = np.random.default_rng(seed)
    made = [_bristles(rng) for _ in range(12)]
    shapes, ridges = np.stack([m[0] for m in made]), np.stack([m[1] for m in made])
    rows, cols, _ = picture.shape
    picture = picture.astype(np.float32)
    canvas = np.empty_like(picture)
    canvas[:] = np.array(ground if ground is not None else (0.20, 0.13, 0.11), np.float32)
    height, cover = np.zeros((rows, cols), np.float32), np.zeros((rows, cols), np.float32)
    scale = rows / 1080.0
    inside = cv2.distanceTransform((alpha > 0.5).astype(np.uint8), cv2.DIST_L2, 5) if alpha is not None else None
    for level, size in enumerate(sizes):
        size = size * scale if alpha is None else size
        look = cv2.GaussianBlur(picture, (0, 0), max(size * 0.22, 0.6))
        angles = flow(picture, max(size * 0.8, 2.0), rng)
        step = max(size * 0.42, 2.0)
        ys, xs = np.mgrid[step / 2:rows:step, step / 2:cols:step]
        ys = np.clip(ys.ravel() + rng.normal(0, step * 0.4, ys.size), 0, rows - 1)
        xs = np.clip(xs.ravel() + rng.normal(0, step * 0.4, xs.size), 0, cols - 1)
        iy, ix = ys.astype(int), xs.astype(int)
        keep = np.ones(iy.size, bool)
        if level:
            off = cv2.GaussianBlur(np.abs(look - canvas).sum(2), (0, 0), max(size * 0.3, 1))
            limit = (0.05 + 0.045 * level) * loose
            if focus is not None:
                limit = limit * (1.9 - 1.75 * focus[iy, ix])
            keep = off[iy, ix] > limit
            if alpha is not None:
                keep |= cover[iy, ix] < 0.6
        if alpha is not None:
            # Broad strokes stay inside the form; a few stray past its edge.
            keep &= inside[iy, ix] > size * np.where(rng.random(iy.size) < 0.07, 0.08, 0.30)
        ys, xs, iy, ix = ys[keep], xs[keep], iy[keep], ix[keep]
        count = iy.size
        if not count:
            continue
        angle = angles[iy, ix] + rng.normal(0, 0.16, count)
        angle += np.pi * (rng.random(count) < 0.5)
        length = size * rng.uniform(2.6, 5.0, count) * (1.0 if level < 3 else 0.8)
        width = size * rng.uniform(0.7, 1.25, count)
        # Each stroke's two edges carry the colors either side of it.
        side = width * 0.3
        def at(sign):
            y = np.clip(iy + sign * np.cos(angle) * side, 0, rows - 1).astype(int)
            x = np.clip(ix - sign * np.sin(angle) * side, 0, cols - 1).astype(int)
            return look[y, x]
        jitter = rng.normal(0, 0.022 if level else 0.035, (count, 1)) + rng.normal(0, 0.012, (count, 3))
        # The darks stay quiet: color wanders with the light in it.
        jitter = jitter * (0.35 + 1.1 * look[iy, ix].mean(1, keepdims=True))
        one, two = np.clip(at(-1) + jitter, 0, 1), np.clip(at(1) + jitter, 0, 1)
        opacity = rng.uniform(0.78, 1.0, count)
        strokes = np.column_stack([xs, ys, angle, length, width, one, opacity, rng.integers(0, len(made), count), two, rng.normal(0, 0.16, count)]).astype(np.float32)
        order = np.argsort(look[iy, ix].sum(1) + rng.normal(0, 0.5, count))
        _lay(canvas, height, cover, strokes[order], shapes, ridges)
    relief = cv2.GaussianBlur(height, (0, 0), 0.8)
    light = cv2.Sobel(relief, cv2.CV_32F, 1, 0, ksize=3) * -0.6 + cv2.Sobel(relief, cv2.CV_32F, 0, 1, ksize=3) * -0.8
    weave = rng.normal(0, 1, (rows, cols)).astype(np.float32)
    weave = cv2.GaussianBlur(weave, (0, 0), sigmaX=2.2, sigmaY=0.6) + cv2.GaussianBlur(weave, (0, 0), sigmaX=0.6, sigmaY=2.2)
    lit = np.clip(light * 0.09 * thick, -0.09, 0.12)[..., None] + weave[..., None] * 0.006
    out = np.clip(canvas * (1 + lit * 1.6) + lit * 0.35, 0, 1)
    return out if alpha is None else (out, cover)


def load(path):
    return cv2.cvtColor(cv2.imread(str(path)), cv2.COLOR_BGR2RGB).astype(np.float32) / 255.0


def save(path, picture, alpha=None):
    bgr = cv2.cvtColor((np.clip(picture, 0, 1) * 255).astype(np.uint8), cv2.COLOR_RGB2BGR)
    if alpha is not None:
        bgr = np.dstack([bgr, (np.clip(alpha, 0, 1) * 255).astype(np.uint8)])
    cv2.imwrite(str(path), bgr)
