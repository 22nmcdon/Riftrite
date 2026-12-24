#!/usr/bin/env python3
"""Paints the ground a fight stands on: a great flat shelf of rock out over
the chasm of the act's backdrop, its own rocks either side of it, under its
own sky. All of it by the knife that paints the figures.

  python3 stage.py <raw folder> [act...]   # ui/arena/stage[_act2|_act3]

For acts 2 and 3 it also turns Act 1's map (ui/map/act_map) to their colors,
so the road has one shape (`ActMap.ISLANDS`) and each act its own light.

It reads the act's backdrop as the model painted it (ui/arena/backdrop) and
its colors, so a new backdrop gives a new stage. `ArenaView.SEATS` says where
on it the hexes lie: the shelf runs from FAR to NEAR.
"""
import pathlib
import sys

import cv2
import numpy as np

import cut
import knife

W, H = 1920, 1080
SKY = (60, 560)   # the backdrop's rows that become the sky
FAR = 318         # where the shelf's far edge is
NEAR = 936        # and its near one, where its face drops away
# The rock's colors, act by act: its planes, and the light that rakes it.
ROCK = {
    1: (("4b3a30", "5a4537", "3d312a", "6a4b38", "54473d", "46362d"), "d8754a"),
    2: (("3b443c", "49544a", "2f3833", "56604f", "434a40", "38433d"), "a9c9a4"),
    3: (("42343f", "52404c", "352b36", "5f4450", "493c48", "3b303c"), "d77a9c"),
}


def rgb(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)


def floor(act, rng):
    """The shelf's planes, seen from a little above: wide ones near, narrow
    ones far, and cracks between some."""
    colors, light = ROCK[act]
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    deep = np.clip((yy - FAR) / (H - FAR), 0.0, 1.0)
    # Across the ground itself, so planes lie down.
    away = 1.0 / (0.42 + deep * 1.1)
    gx, gy = (xx - W / 2) * away / 1000, away * 2.6
    n = 46
    seeds = np.column_stack([rng.uniform(-2.2, 2.2, n), rng.uniform(1.6, 6.4, n), rng.uniform(-0.5, 0.5, n)])
    far = np.stack([np.hypot(gx - x + (gy - y) * lean, (gy - y) * 0.75) for x, y, lean in seeds])
    near = far.argmin(0)
    two = np.partition(far, 1, axis=0)
    gap = two[1] - two[0]
    tones = np.stack([rgb(colors[rng.integers(0, len(colors))]) * rng.uniform(0.84, 1.16) for _ in range(n)])
    out = tones[near]
    cracked = rng.random(n) < 0.5
    out = np.where(((gap < 0.016) & cracked[near])[..., None], out * 0.42, out)
    # The tear's light lies along it, and it goes dark toward the viewer.
    glow = np.exp(-(((xx - 1400) / 620) ** 2 + ((yy - FAR - 40) / 260) ** 2))
    lit = rng.uniform(0.35, 1.0, n)[near]
    out = out * (1.16 - 0.62 * deep ** 1.4)[..., None] * (1 - 0.30 * np.abs(xx / W * 2 - 1) ** 2.5)[..., None]
    return out + rgb(light) * (glow * lit * 0.46)[..., None]


def broken(rng, y, rough, runs=15):
    """A long edge near `y`, broken off in straight runs: its height at every x."""
    xs = np.sort(np.append(rng.uniform(0, W, runs), [0, W]))
    return np.interp(np.arange(W), xs, y + rng.uniform(-rough, rough, len(xs)))


def step(ground, rng, act, y, start, end, drop):
    """A low ledge across the shelf: light on its lip, dark under it."""
    line = broken(rng, y, 13, 11) + (np.arange(W) - (start + end) / 2) * rng.uniform(-0.035, 0.035)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    here = np.clip(np.minimum(xx - start, end - xx) / 90, 0, 1)
    under = (np.clip(yy - line, 0, 1) * np.clip((line + drop * here - yy) / 3, 0, 1) * (here > 0))[..., None]
    lip = (np.clip(1 - np.abs(yy - line + 3) / 4, 0, 1) * here)[..., None]
    ground = ground * (1 - under * 0.68)
    return ground * (1 - lip * 0.5) + rgb(ROCK[act][1]) * lip * 0.42


def paint(raw, act):
    rng = np.random.default_rng(40 + act)
    back = cut.load(raw / "ui" / "arena" / ("backdrop%s.png" % ("" if act == 1 else "_act%d" % act)))
    back = cv2.resize(back, (W, round(W * back.shape[0] / back.shape[1])), interpolation=cv2.INTER_CUBIC).clip(0, 1)
    top = max(0, (back.shape[0] - H) // 2)
    back = back[top:top + H]
    picture = np.zeros((H, W, 3), np.float32)
    sky = cv2.resize(back[SKY[0]:SKY[1]], (W, FAR - 6), interpolation=cv2.INTER_AREA)
    picture[:FAR - 6] = sky
    # Below the horizon the chasm drops, black.
    picture[FAR - 26:] = rgb("0d0b0b")
    ground = floor(act, rng)
    ground = step(ground, rng, act, 470, -200, 760, 17)
    ground = step(ground, rng, act, 640, 1180, 2100, 22)
    ground = step(ground, rng, act, 770, 260, 1050, 20)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    # The near edge, and the rock's face under it, in upright planes.
    near = broken(rng, NEAR, 15, 17)[None]
    runs = np.sort(rng.uniform(0, W, 24))
    tones = np.stack([rgb(ROCK[act][0][rng.integers(0, 6)]) * rng.uniform(0.22, 0.62) for _ in range(24)])
    face = tones[np.searchsorted(runs, (xx + (yy - NEAR) * 0.35).ravel()).reshape(H, W) % 24]
    face = face * np.clip(1.15 - (yy - near) / 190, 0.25, 1)[..., None]
    over = np.clip(yy - near, 0, 1)[..., None]
    ground = ground * (1 - over) + face * over
    lip = np.clip(1 - np.abs(yy - near + 2) / 4.5, 0, 1)[..., None]
    ground = ground * (1 - lip * 0.6) + rgb(ROCK[act][1]) * lip * 0.44
    # The far edge.
    edge = broken(rng, FAR + 8, 12) + 46 * np.abs(np.arange(W) / W * 2 - 1) ** 3
    on = np.clip(yy - edge[None] + 0.5, 0, 1).astype(np.float32)[..., None]
    picture = picture * (1 - on) + ground * on
    rim = np.clip(1 - np.abs(yy - edge[None] - 4) / 4, 0, 1)[..., None] * (0.35 + 0.65 * np.exp(-((np.arange(W) - 1380) / 560) ** 2))[None, :, None]
    picture = picture * (1 - rim * 0.8) + rgb(ROCK[act][1]) * rim * 0.8
    picture = picture.astype(np.float32).clip(0, 1)
    over, _ = knife.paint(picture, np.ones((H, W), np.float32), sizes=(96, 50, 27, 15), seed=act)
    # The sky keeps more of its own brushwork.
    keep = np.interp(np.arange(H), [0, FAR - 30, FAR + 10, H], [0.62, 0.62, 0.92, 0.92])[:, None, None]
    picture = picture * (1 - keep) + over * keep
    to = cut.PACK / "ui" / "arena" / ("stage%s.webp" % ("" if act == 1 else "_act%d" % act))
    cv2.imwrite(str(to), (cut.grade(picture)[..., ::-1] * 255).clip(0, 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 90])
    print(to.name)


def tint(raw, act):
    """Act 1's map in `act`'s colors: as light and as strong as its backdrop."""
    one = cv2.cvtColor(cut.load(raw / "ui" / "map" / "act_map.png"), cv2.COLOR_RGB2LAB)
    like = cv2.cvtColor(cut.load(raw / "ui" / "arena" / ("backdrop_act%d.png" % act)), cv2.COLOR_RGB2LAB)
    out = one.copy()
    # Band by band of light, so the tear, the road, and the dark each take
    # their own color.
    cuts = np.percentile(one[..., 0], [0, 25, 50, 75, 90, 97, 100])
    there = np.percentile(like[..., 0], [0, 25, 50, 75, 90, 97, 100])
    at = [one[..., 0].min() - 1, *cuts[1:-1], one[..., 0].max() + 1]
    to = [like[..., 0].min() - 1, *there[1:-1], like[..., 0].max() + 1]
    mids = [(at[i] + at[i + 1]) / 2 for i in range(6)]
    for c in (1, 2):
        shades = [float(np.median(like[..., c][(like[..., 0] >= to[i]) & (like[..., 0] <= to[i + 1])])) for i in range(6)]
        own = np.interp(one[..., 0], mids, [float(np.median(one[..., c][(one[..., 0] >= at[i]) & (one[..., 0] <= at[i + 1])])) for i in range(6)])
        out[..., c] = np.interp(one[..., 0], mids, shades) + (one[..., c] - own) * 0.25
    made = pathlib.Path(raw) / "ui" / "map" / ("act_map_act%d.png" % act)
    cv2.imwrite(str(made), (cv2.cvtColor(out.astype(np.float32), cv2.COLOR_LAB2RGB).clip(0, 1)[..., ::-1] * 255).round().astype(np.uint8))
    cut.scene(made, "map/act_map_act%d" % act)


if __name__ == "__main__":
    for which in map(int, sys.argv[2:] or (1, 2, 3)):
        paint(pathlib.Path(sys.argv[1]), which)
        if which > 1:
            tint(pathlib.Path(sys.argv[1]), which)
