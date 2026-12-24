"""Paints a place: the sky behind the studio's render, the bloom of what
glows, motes, and a soft edge. Used by scenes/render.py."""
import numpy as np
from PIL import Image, ImageFilter


def rgb(hex_color: str) -> np.ndarray:
    h = hex_color.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255.0


def noise(shape, cell, rng, wrap=False):
    """Smooth noise, 0 to 1, `cell` (across, down) pixels to a bump."""
    h, w = shape
    gh, gw = int(np.ceil(h / cell[1])) + 3, int(np.ceil(w / cell[0])) + 3
    grid = rng.random((gh, gw)).astype(np.float32)
    big = Image.fromarray((grid * 65535).astype(np.uint16).astype(np.int32), "I").convert("F")
    out = big.resize((int(gw * cell[0]), int(gh * cell[1])), Image.BICUBIC)
    a = np.asarray(out, np.float32) / 65535.0
    return np.clip(a[int(cell[1]):int(cell[1]) + h, int(cell[0]):int(cell[0]) + w], 0, 1)


def fbm(shape, cell, rng, octaves=5):
    total, amount, sum_ = 0.0, 1.0, 0.0
    for i in range(octaves):
        total = total + noise(shape, (max(cell[0] / 2 ** i, 2), max(cell[1] / 2 ** i, 2)), rng) * amount
        sum_ += amount
        amount *= 0.5
    return total / sum_


def step(lo, hi, x):
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return a + (b - a) * t[..., None]


def blur(a, px):
    """A quick wide blur of an H x W x C float image."""
    h, w = a.shape[:2]
    k = max(1, int(px / 6))
    out = []
    for c in range(a.shape[2]):
        small = Image.fromarray(a[..., c]).resize((max(w // k, 2), max(h // k, 2)), Image.BILINEAR)
        soft = Image.fromarray(np.asarray(small)).convert("F")
        # Pillow blurs 8-bit pictures only: three passes of a box by cumsum.
        s = np.asarray(soft, np.float32)
        r = max(1, int(px / k / 1.7))
        for _ in range(3):
            for axis in (0, 1):
                pad = [(0, 0), (0, 0)]
                pad[axis] = (r + 1, r)
                cum = np.cumsum(np.pad(s, pad, mode="edge"), axis=axis)
                n = s.shape[axis]
                s = (np.take(cum, range(2 * r + 1, 2 * r + 1 + n), axis) - np.take(cum, range(0, n), axis)) / (2 * r + 1)
        out.append(np.asarray(Image.fromarray(s).resize((w, h), Image.BICUBIC), np.float32))
    return np.stack(out, -1)


def sky(size, s, seed):
    w, h = size
    rng = np.random.default_rng(seed)
    y = np.linspace(0, 1, h, dtype=np.float32)
    stops = [(p, rgb(c)) for p, c in s["stops"]]
    col = np.stack([np.interp(y, [p for p, _ in stops], [c[i] for _, c in stops]) for i in range(3)], -1)
    a = np.repeat(col[:, None, :], w, 1).astype(np.float32)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    if "stars" in s:
        for _ in range(s["stars"]):
            x, yv = rng.integers(0, w), int(rng.random() ** 1.6 * h * 0.8)
            b = rng.random() * 0.8 + 0.2
            a[yv:yv + (2 if b > 0.75 else 1), x:x + (2 if b > 0.75 else 1)] += b * rgb(s.get("star", "#ffffff"))
    if "sun" in s:
        sx, sy, reach, color, much = s["sun"]
        d = np.hypot((xx - sx * w), (yy - sy * h)) / (reach * h)
        a = mix(a, np.broadcast_to(rgb(color), a.shape), np.clip(np.exp(-d * d * 2.2) * much, 0, 1))
        if s.get("disc"):
            a = mix(a, np.broadcast_to(rgb("#fffdf0"), a.shape), step(s["disc"] + 0.012, s["disc"], d * reach) * 0.95)
        if s.get("rays"):
            ang = np.arctan2(yy - sy * h, xx - sx * w)
            beams = noise((1, 2048), (34, 1), rng)[0]
            r = beams[((ang + np.pi) / (2 * np.pi) * 2047).astype(int)]
            a += (step(0.5, 0.85, r) * np.exp(-d * 0.8) * s["rays"])[..., None] * rgb(color)
    for c in s.get("clouds", []):
        # A bank of clouds: billows cut in flat steps, lit on top.
        f = fbm((h, w), (c.get("wide", 420), c.get("tall", 120)), rng, 6)
        band = np.exp(-((yy / h - c["at"]) / c["thick"]) ** 2)
        field = f * band + band * 0.12
        body = step(c["cut"], c["cut"] + c.get("soft", 0.035), field)
        under = step(c["cut"] + 0.07, c["cut"] + 0.15, field)
        low = np.broadcast_to(rgb(c["low"]), a.shape)
        high = np.broadcast_to(rgb(c["high"]), a.shape)
        lit = np.roll(field, int(c.get("lift", 14)), axis=0) - field
        color = mix(low, high, np.clip(step(-0.012, 0.012, -lit) * 0.75 + under * 0.25, 0, 1))
        a = mix(a, color, body * c.get("much", 0.8))
    if "seam" in s:
        # The rift: a crack of light down the sky.
        x0, color = s["seam"]
        path = x0 * w + np.cumsum(rng.normal(0, 1.5, h)) * 0.9 + np.sin(np.linspace(0, 7, h)) * 24
        d = np.abs(xx - path[:, None])
        fade = step(0.0, 0.12, yy / h) * step(0.75, 0.5, yy / h)
        a += ((np.exp(-d / 3.0) * 0.9 + np.exp(-d / 42.0) * 0.32) * fade)[..., None] * rgb(color)
    return a


def finish(name_png, glow_png, spec, layered=False):
    """Returns the finished picture; with `layered`, (sky, front) apart."""
    front = np.asarray(Image.open(name_png).convert("RGBA"), np.float32) / 255.0
    glow = np.asarray(Image.open(glow_png).convert("RGBA"), np.float32)[..., :3] / 255.0
    h, w = front.shape[:2]
    behind = sky((w, h), spec["sky"], spec.get("seed", 1))
    alpha = front[..., 3:4]
    a = behind * (1 - alpha) + front[..., :3]  # the render is premultiplied
    k = w / 1920.0
    if spec.get("bloom", 1.0) > 0:
        much = spec.get("bloom", 1.0)
        a = a + blur(glow, 14 * k) * 0.85 * much + blur(glow, 60 * k) * 0.8 * much + blur(glow, 170 * k) * 0.6 * much
    bright = np.clip(behind - 0.86, 0, 1) * 2.0
    a += blur(bright, 70 * k) * (0.35 + 0.65 * alpha) * spec.get("spill", 0.5)
    rng = np.random.default_rng(spec.get("seed", 1) + 7)
    motes = np.zeros((h, w, 3), np.float32)
    for color, count, big in spec.get("motes", []):
        for _ in range(count):
            r = max(1, int((rng.random() ** 2 * big + 1) * k))
            x, y = rng.integers(r, w - r), rng.integers(r, h - r)
            gy, gx = np.mgrid[-r:r, -r:r]
            motes[y - r:y + r, x - r:x + r] += (np.hypot(gx, gy) < r)[..., None] * rgb(color) * (0.35 + rng.random() * 0.65)
    a += motes * 0.8 + blur(motes, 9 * k) * 1.6
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    if "vignette" in spec:
        color, much = spec["vignette"]
        d = np.hypot((xx / w - 0.5) * 1.15, (yy / h - 0.5) * 1.05)
        a = mix(a, a * (rgb(color) * 0.9 + 0.1), step(0.38, 0.85, d) * much)
    # A breath of brush: slow, faint changes in value.
    brush = fbm((h, w), (150 * k, 90 * k), rng, 4) - 0.5
    a *= (1 + brush * spec.get("brush", 0.07))[..., None]
    return np.clip(a, 0, 1)


def save(a, to, quality=88):
    Image.fromarray((a * 255 + 0.5).astype(np.uint8), "RGB").save(to, quality=quality, method=5)
