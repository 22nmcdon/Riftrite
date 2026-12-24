"""The palette knife: rebuilds a figure out of flat slabs of paint, the way the
rocks behind it are painted.

A few hundred drags of the knife, each one color with a hard edge down both
sides, wide ones for the big planes and narrower ones only where the form
turns. Buckles, folds, and faces don't survive it: that's the point.
"""
import cv2
import numpy as np

import brush


def _drags(rng, long=256, wide=64):
    """One drag's shape: straight sides, a clean start, an end that skips."""
    tracks = cv2.GaussianBlur(rng.random((wide, 1)).astype(np.float32), (1, 5), 0.8)
    tracks = (tracks - tracks.min()) / (np.ptp(tracks) + 1e-6)
    grain = cv2.GaussianBlur(rng.random((wide, long)).astype(np.float32), (0, 0), sigmaX=22, sigmaY=0.8)
    grain = (grain - grain.min()) / (np.ptp(grain) + 1e-6)
    x = np.linspace(0, 1, long, dtype=np.float32)[None, :]
    y = np.linspace(-1, 1, wide, dtype=np.float32)[:, None]
    slant = 0.05 + 0.05 * y * rng.uniform(-1, 1)
    body = np.clip((x - slant) * 60, 0, 1) * np.clip((0.97 - 0.10 * tracks - x) * 22, 0, 1)
    side = np.clip((1 - np.abs(y)) * 14, 0, 1)
    skip = 1 - np.clip((x - 0.62) * 2.6, 0, 1) * np.clip((grain * 0.6 + tracks * 0.5 - 0.42) * 7, 0, 1)
    # Paint piles up along one side of the blade.
    ridge = 0.35 + tracks * 0.25 + grain * 0.15 + 0.6 * np.clip((np.abs(y) - 0.82) * 6, 0, 1) * (y > 0)
    return (body * side * skip).astype(np.float32), ridge.astype(np.float32)


def angular(alpha, corner=3.0):
    """The silhouette, cut in straight lines."""
    solid = (alpha > 0.5).astype(np.uint8) * 255
    lines, kin = cv2.findContours(solid, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)
    out = np.zeros(alpha.shape, np.uint8)
    biggest = max((cv2.contourArea(c) for c in lines), default=0)
    for c, k in zip(lines, kin[0] if kin is not None else []):
        if cv2.contourArea(c) >= biggest * 0.002:
            cv2.fillPoly(out, [cv2.approxPolyDP(c, corner, True)], 0 if k[3] >= 0 else 255, cv2.LINE_AA)
    return out.astype(np.float32) / 255


def paint(picture, alpha, sizes=(56, 30, 17), fine=None, seed=1, rough=1.0, thick=0.8):
    """`picture` (RGB, 0 to 1) in drags of the knife, and its new edge.
    `fine` (0 to 1): where the narrowest drags may go more freely."""
    rng = np.random.default_rng(seed)
    made = [_drags(rng) for _ in range(12)]
    shapes, ridges = np.stack([m[0] for m in made]), np.stack([m[1] for m in made])
    rows, cols = alpha.shape
    edge = angular(alpha, 2.5 * rough)
    own = (alpha > 0.6).astype(np.float32)
    reach = sizes[0] * 0.5
    far = cv2.GaussianBlur(picture * own[..., None], (0, 0), reach) / np.maximum(cv2.GaussianBlur(own, (0, 0), reach), 1e-4)[..., None]
    base = np.where(own[..., None] > 0, picture, far).astype(np.float32).clip(0, 1)
    canvas = far.astype(np.float32).copy()
    height, cover = np.zeros((rows, cols), np.float32), np.zeros((rows, cols), np.float32)
    deep = cv2.distanceTransform((edge > 0.5).astype(np.uint8), cv2.DIST_L2, 5)
    for level, size in enumerate(sizes):
        size = size * rough
        kernel = max(int(size * 0.55) | 1, 3)
        look = cv2.medianBlur((base * 255).astype(np.uint8), kernel)
        look = cv2.medianBlur(look, kernel).astype(np.float32) / 255
        angles = brush.flow(look, max(size * 0.7, 3.0), rng, stray=0.25)
        step = size * 0.40
        ys, xs = np.mgrid[step / 2:rows:step, step / 2:cols:step]
        ys = np.clip(ys.ravel() + rng.normal(0, step * 0.4, ys.size), 0, rows - 1)
        xs = np.clip(xs.ravel() + rng.normal(0, step * 0.4, xs.size), 0, cols - 1)
        iy, ix = ys.astype(int), xs.astype(int)
        keep = edge[iy, ix] > 0.5
        if level:
            off = cv2.GaussianBlur(np.abs(look - canvas).sum(2), (0, 0), size * 0.3)
            limit = np.full(iy.size, (0.10 + 0.07 * level) * rough)
            if fine is not None:
                limit = limit * (1.25 - 0.8 * fine[iy, ix])
            keep &= off[iy, ix] > limit
        else:
            keep &= deep[iy, ix] > size * 0.12
        ys, xs, iy, ix = ys[keep], xs[keep], iy[keep], ix[keep]
        count = iy.size
        if not count:
            continue
        # The knife comes round in set turns, so planes meet at corners.
        angle = np.round((angles[iy, ix] + rng.normal(0, 0.10, count)) / 0.26) * 0.26 + rng.normal(0, 0.03, count)
        angle += np.pi * (rng.random(count) < 0.35)
        length, width = size * rng.uniform(1.7, 3.6, count), size * rng.uniform(0.75, 1.2, count)
        color = look[iy, ix]
        bright = color.mean(1, keepdims=True)
        color = np.clip(color * (1 + rng.normal(0, 0.10, (count, 1))) + rng.normal(0, 0.016, (count, 3)) * (0.3 + 1.6 * bright), 0, 1)
        other = np.clip(color * rng.uniform(0.86, 1.06, (count, 1)), 0, 1)
        strokes = np.column_stack([xs, ys, angle, length, width, color, rng.uniform(0.94, 1.0, count),
                                   rng.integers(0, len(made), count), other, np.zeros(count)]).astype(np.float32)
        order = np.argsort(color.sum(1) + rng.normal(0, 0.35, count))
        brush._lay(canvas, height, cover, strokes[order], shapes, ridges)
    relief = cv2.GaussianBlur(height, (0, 0), 0.7)
    light = cv2.Sobel(relief, cv2.CV_32F, 1, 0, ksize=3) * -0.7 + cv2.Sobel(relief, cv2.CV_32F, 0, 1, ksize=3) * 0.7
    lit = np.clip(light * 0.13 * thick, -0.12, 0.18)[..., None]
    return np.clip(canvas * (1 + lit * 1.6) + lit * 0.22, 0, 1), edge
