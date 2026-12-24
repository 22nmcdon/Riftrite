"""Pieces the places are put together from (scenes/places.py)."""
import math
import random

# Each act's own colors (docs/plans/art/art-style-guide.md, section 7).
ACT1 = dict(
    grade=dict(grass="#b8924f", tint="#f2ece2", grass_mix=0.92, stone="#f0e2bd", stone_mix=0.85, haze_color="#c9efe4", haze_from=26.0, haze_to=170.0, haze_most=0.86,
               shade_color="#4a3a86", shade_mix=0.30, sun_color="#ffe9bd"),
    top="#b3914f", side="#8c7450", dark="#5e4a3c",
    sky=dict(stops=[(0, "#4fb6ad"), (0.22, "#8fdccd"), (0.46, "#d9f6e4"), (0.62, "#fff3cf"), (0.80, "#a9e2d0"), (1, "#3f9490")],
             sun=(0.62, 0.40, 0.55, "#ffd66e", 0.75), rays=0.16,
             clouds=[dict(at=0.62, thick=0.20, cut=0.50, low="#a7ddd0", high="#fffaf0", much=0.75),
                     dict(at=0.18, thick=0.16, cut=0.55, low="#8fd6ca", high="#e8fbf1", much=0.55),
                     dict(at=0.95, thick=0.14, cut=0.46, low="#5fb3a8", high="#d9f3e2", much=0.7)]),
    motes=[("#ffd66e", 60, 3), ("#8ff7e6", 45, 3)], vignette=("#17434a", 0.45))
ACT2 = dict(
    grade=dict(grass="#8fa77c", grass_mix=0.92, stone="#dfe8dc", stone_mix=0.7, tint="#e2efec", haze_color="#c5dedd", haze_from=18.0, haze_to=120.0, haze_most=0.92,
               shade_color="#24506e", shade_mix=0.36, sun_color="#e9f2dc"),
    top="#94a97d", side="#5c7460", dark="#3c5148",
    sky=dict(stops=[(0, "#7fb0b4"), (0.30, "#b4d3d1"), (0.52, "#eef1e4"), (0.68, "#cfe3de"), (0.86, "#6fa9ad"), (1, "#2f666f")],
             sun=(0.40, 0.52, 0.42, "#f6e3a4", 0.6), rays=0.08,
             clouds=[dict(at=0.52, thick=0.10, cut=0.44, wide=900, tall=60, low="#bcd6d4", high="#f4f6ec", much=0.75, lift=7),
                     dict(at=0.24, thick=0.18, cut=0.50, wide=800, tall=90, low="#93bcbe", high="#d3e6e2", much=0.6, lift=9),
                     dict(at=0.90, thick=0.16, cut=0.44, wide=900, tall=70, low="#4c868d", high="#a9cfce", much=0.7, lift=7)]),
    motes=[("#8ff7e6", 70, 3), ("#f2de9a", 18, 2)], vignette=("#0f3540", 0.55))
ACT3 = dict(
    grade=dict(grass="#8b7b86", grass_mix=0.95, stone="#cfc2e6", stone_mix=0.7, tint="#d9cdee", haze_color="#5a4a9a", haze_from=22.0, haze_to=130.0, haze_most=0.82,
               shade_color="#1c1450", shade_mix=0.46, sun_color="#d9c8ff"),
    top="#978692", side="#665679", dark="#3d3156",
    sky=dict(stops=[(0, "#120d30"), (0.28, "#2a2060"), (0.55, "#5a4a9c"), (0.72, "#9a83d6"), (0.86, "#4d3d88"), (1, "#1a1440")],
             stars=420, star="#e8e0ff", sun=(0.55, 0.16, 0.50, "#b7a2ff", 0.55), rays=0.12,
             clouds=[dict(at=0.70, thick=0.16, cut=0.48, low="#4a3a86", high="#b9a4ea", much=0.7),
                     dict(at=0.34, thick=0.18, cut=0.56, low="#2c2266", high="#6c5ab4", much=0.6),
                     dict(at=0.98, thick=0.14, cut=0.45, low="#1f1850", high="#6e5cb2", much=0.7)]),
    motes=[("#e8e0ff", 60, 3), ("#62f2df", 40, 3)], vignette=("#0a0722", 0.6))
ACTS = {1: ACT1, 2: ACT2, 3: ACT3}


def at(kit, x, z, y=0.0, size=1.0, yaw=0.0, **more):
    return dict(kit=kit, at=[x, y, z], size=size, turn=[more.pop("tip", 0.0), yaw, more.pop("roll", 0.0)], **more)


def who(key, x, z, y=0.0, yaw=0.0, move="idle", share=0.3, size=1.0, **more):
    return dict(who=key, at=[x, y, z], turn=[0, yaw, 0], move=move, share=share, size=size, **more)


def prop(spec, x, z, y=0.0, size=1.0, yaw=0.0, **more):
    return dict(prop=spec, at=[x, y, z], size=size, turn=[more.pop("tip", 0.0), yaw, more.pop("roll", 0.0)], **more)


def island(act, radius, x, y, z, seed=1, **more):
    a = ACTS[act]
    return dict(island=radius, at=[x, y, z], seed=seed, **{**dict(top=a["top"], side=a["side"], dark=a["dark"]), **more})


def solid(points, colors, **more):
    return dict(solid=points, colors=colors, **more)


def shard(rng, x, y, z, tall, color, glow=False, lean=25):
    """A long crystal, pointed at both ends."""
    n, r = 5, tall * 0.16
    ring = [(math.cos(i * math.tau / n) * r, tall * 0.62, math.sin(i * math.tau / n) * r) for i in range(n)]
    pts, cols = [], []
    for i in range(n):
        a, b = ring[i], ring[(i + 1) % n]
        pts += [(0, tall, 0), b, a, (0, 0, 0), a, b]
        cols += [tone(color, 1.12 - 0.12 * (i % 3)), tone(color, 0.92 - 0.1 * (i % 2))]
    return solid(pts, cols, at=[x, y, z], turn=[rng.uniform(-lean, lean), rng.uniform(0, 360), rng.uniform(-lean, lean)], glow=glow)


def tone(color, k):
    h = color.lstrip("#")
    return "#%02x%02x%02x" % tuple(min(255, max(0, int(int(h[i:i + 2], 16) * k))) for i in (0, 2, 4))


def water(points, y, colors):
    """A flat pool, a fan of `points` (x, z)."""
    cx = sum(p[0] for p in points) / len(points)
    cz = sum(p[1] for p in points) / len(points)
    pts, cols = [], []
    for i in range(len(points)):
        a, b = points[i], points[(i + 1) % len(points)]
        for (lo, hi, c) in ((0.0, 0.55, colors[0]), (0.55, 0.93, colors[1]), (0.93, 1.0, colors[2])):
            q = lambda p, t: (cx + (p[0] - cx) * t, y, cz + (p[1] - cz) * t)
            pts += [q(a, lo), q(b, hi), q(a, hi), q(a, lo), q(b, lo), q(b, hi)]
            cols += [c, c]
    return solid(pts, cols, no_line=True)


def pool(rng, x, z, rx, rz, y=0.03, colors=("#7fd3d6", "#8fdde0", "#e4fbf8"), n=18):
    return water([(x + math.cos(i * math.tau / n) * rx * rng.uniform(0.82, 1.1), z + math.sin(i * math.tau / n) * rz * rng.uniform(0.82, 1.1)) for i in range(n)], y, colors)


def scatter(rng, kits, count, box, y=0.0, size=(1, 1), clear=(), **more):
    """`count` things in a box (x0, z0, x1, z1), out of the `clear` circles
    (x, z, r)."""
    out = []
    for _ in range(count * 6):
        if len(out) >= count:
            break
        x, z = rng.uniform(box[0], box[2]), rng.uniform(box[1], box[3])
        if any(math.hypot(x - c[0], z - c[1]) < c[2] for c in clear):
            continue
        out.append(at(rng.choice(kits), x, z, y, rng.uniform(*size), rng.uniform(0, 360), **more))
    return out


def tufts(rng, count, box, color, y=0.0, clear=(), tall=0.5):
    """Little blades of grass, merged into one."""
    pts, cols = [], []
    for _ in range(count):
        x, z = rng.uniform(box[0], box[2]), rng.uniform(box[1], box[3])
        if any(math.hypot(x - c[0], z - c[1]) < c[2] for c in clear):
            continue
        for _ in range(rng.randint(3, 5)):
            t = rng.uniform(0, math.tau)
            w, h, lean = 0.05, tall * rng.uniform(0.5, 1.0), tall * 0.35
            dx, dz = math.cos(t), math.sin(t)
            ox, oz = x + rng.uniform(-0.14, 0.14), z + rng.uniform(-0.14, 0.14)
            pts += [(ox - dz * w, y, oz + dx * w), (ox + dz * w, y, oz - dx * w), (ox + dx * lean, y + h, oz + dz * lean)]
            cols.append(tone(color, rng.uniform(0.82, 1.2)))
    return solid(pts, cols, no_line=True)


def ruin(rng, act, x, y, z, size, kinds=("pillar", "column", "arch", "wall_broken")):
    """A few ruins on an island's top."""
    out = []
    for _ in range(rng.randint(2, 4)):
        out.append(at(rng.choice(kinds), x + rng.uniform(-1, 1) * size * 0.45, z + rng.uniform(-1, 1) * size * 0.3, y, size * rng.uniform(0.16, 0.26), rng.uniform(0, 360)))
    return out


TREES = {1: ["tree_pine_yellow_medium", "tree_pine_yellow_small", "tree_pine_orange_small"], 2: ["tree_dead_medium", "tree_dead_small"], 3: ["tree_dead_medium"]}


def far_islands(act, spots, seed=1, trees=True):
    """Floating islands with ruins, `spots` (x, y, z, radius)."""
    rng = random.Random(seed)
    out = []
    for i, (x, y, z, r) in enumerate(spots):
        out.append(island(act, r, x, y, z, seed=seed * 31 + i, deep=r * rng.uniform(0.9, 1.4), sides=18, rise=r * 0.03))
        out += ruin(rng, act, x, y, z, r)
        if trees:
            for _ in range(rng.randint(1, 3)):
                out.append(at(rng.choice(TREES[act]), x + rng.uniform(-0.5, 0.5) * r, z + rng.uniform(-0.45, 0.45) * r, y, r * rng.uniform(0.10, 0.17), rng.uniform(0, 360)))
        for _ in range(2):
            out.append(island(act, r * rng.uniform(0.08, 0.16), x + rng.uniform(-1.5, 1.5) * r, y - r * rng.uniform(0.3, 1.1), z + rng.uniform(-1, 1) * r, seed=rng.randint(1, 999), sides=9))
    return out
