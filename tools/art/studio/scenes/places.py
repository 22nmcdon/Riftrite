"""Every place, as data: the camera, the sun, lamps, and what stands there
(kit.py has the pieces). Each key is the picture's path in the pack's ui/."""
import random
import zlib

from kit import *  # noqa: F403

EMBER = "#ffa24a"
RIFT = "#62f2df"


def place(act, eye, look, things, fov=34, sun=(-6, 9, 5), lamps=(), size=(1920, 1080), seed=1, sky=None, grade=None, **more):
    a = ACTS[act]
    return dict(size=list(size), fov=fov, eye=list(eye), look=list(look), sun=list(sun), lamps=list(lamps), things=things, seed=seed,
                grade={**a["grade"], **(grade or {})}, sky={**a["sky"], **(sky or {})},
                motes=more.pop("motes", a["motes"]), vignette=more.pop("vignette", a["vignette"]), **more)


def lamp(x, y, z, color=EMBER, reach=7.0, power=0.8):
    return dict(at=[x, y, z], color=color, reach=reach, power=power)


def fire(x, z, y=0.0, size=1.2):
    return [prop({"make": "flame", "size_in": 1.5}, x, z, y + 0.15, size), at("resource_lumber", x, z, y - 0.05, size * 1.6, 30)]


# --- light through the day ---------------------------------------------------------

DUSK = dict(
    sky=dict(stops=[(0, "#22305e"), (0.25, "#4a5a92"), (0.45, "#a586a8"), (0.60, "#f3b183"), (0.72, "#ffd99a"), (1, "#4f6f8a")],
             sun=(0.5, 0.62, 0.5, "#ffb266", 0.6), rays=0.08, stars=160,
             clouds=[dict(at=0.50, thick=0.14, cut=0.47, low="#7d6c9c", high="#ffc79a", much=0.7), dict(at=0.2, thick=0.16, cut=0.53, low="#38457a", high="#8f82b0", much=0.6)]),
    grade=dict(tint="#c9b2cc", shade_color="#2a2668", shade_mix=0.50, shade_dark=0.50, sun_color="#ffa27a", haze_color="#b98f9c"),
    motes=[("#ffb35a", 60, 3), ("#8ff7e6", 16, 2)], vignette=("#161238", 0.65))
NIGHT = dict(
    sky=dict(stops=[(0, "#0d1330"), (0.35, "#1c2a5a"), (0.62, "#3b5a86"), (0.78, "#6b9aa8"), (1, "#1a3350")], stars=500, star="#fff6d8",
             sun=(0.72, 0.22, 0.32, "#cfe6ff", 0.5), rays=0.0,
             clouds=[dict(at=0.66, thick=0.16, cut=0.48, low="#24386a", high="#7fa3bc", much=0.7), dict(at=0.2, thick=0.16, cut=0.55, low="#18224c", high="#3c5486", much=0.6)]),
    grade=dict(tint="#a9b6dc", shade_color="#141a4c", shade_mix=0.55, shade_dark=0.42, sun_color="#bcd2ff", haze_color="#3b5a86"),
    motes=[("#8ff7e6", 40, 3), ("#ffd66e", 14, 2)], vignette=("#080c24", 0.7))
STORM = dict(
    sky=dict(stops=[(0, "#1a1436"), (0.30, "#3a2a62"), (0.55, "#7a4f86"), (0.72, "#c98a8a"), (1, "#2a2348")], stars=60,
             sun=(0.5, 0.45, 0.5, "#b7a2ff", 0.5), rays=0.10,
             clouds=[dict(at=0.30, thick=0.24, cut=0.44, low="#2c2050", high="#7d62a8", much=0.85), dict(at=0.72, thick=0.12, cut=0.47, low="#5c3c6c", high="#e0a8a0", much=0.7)]),
    grade=dict(tint="#bfa9d6", shade_color="#1d1450", shade_mix=0.52, shade_dark=0.46, sun_color="#d9b8ff", haze_color="#6a4a86"),
    motes=[("#62f2df", 60, 3), ("#b9a4ea", 40, 3)], vignette=("#0d0826", 0.7))


# --- vistas ------------------------------------------------------------------------

def title():
    rng = random.Random(4)
    near = [
        island(1, 7.5, 7.2, 0, 1.0, seed=12, deep=9, long=[1.25, 0.9], sides=34),
        who("heroes/brannoc/base", 8.0, 2.6, yaw=-150, size=1.25), who("heroes/maren/base", 5.5, 1.6, yaw=-165, size=1.2), who("heroes/vell/base", 10.4, 1.4, yaw=-170, size=1.2),
        at("pillar", 14.0, -3.4, 0, 1.15, 12), at("column", 3.0, -3.6, 0, 1.2, 30), at("rubble_large", 13.6, 1.2, 0, 0.8, 60),
        at("tree_pine_yellow_large", 14.6, -1.0, 0, 1.0, 10), at("tree_pine_yellow_small", 1.4, -1.6, 0, 1.0, 40), at("tree_pine_orange_medium", 11.8, -4.4, 0, 0.8, 80),
        tufts(rng, 520, (0, -5, 15, 7), "#c29a52", clear=[(8.0, 2.6, 0.5), (5.5, 1.6, 0.5), (10.4, 1.4, 0.5)], tall=0.42),
    ]
    far = far_islands(1, [(-10, -3, -34, 7), (-26, 5, -62, 9), (6, 8, -74, 12), (30, 0, -56, 9), (-44, -6, -80, 13), (20, -14, -48, 6), (54, 12, -100, 14), (-6, 18, -120, 12)], seed=5)
    return place(1, (3.4, 3.6, 15.5), (2.6, 2.9, 0), near + far, fov=36, sun=(5, 7, -5), seed=3, shadows=50.0,
                 sky=dict(seam=(0.38, "#8ff7e6"), sun=(0.40, 0.42, 0.62, "#ffd66e", 0.7), rays=0.16), spill=0.35)


def arena(act):
    spots = {
        1: [(-19, 3, -20, 5.5), (-21, -9, -6, 5.0), (20, 4, -24, 6), (21, -8, -8, 5), (-34, 12, -60, 9), (36, 14, -64, 10), (0, 16, -70, 8), (-40, -16, -50, 9), (40, -18, -52, 9)],
        2: [(-19, 2, -20, 5.5), (-20, -10, -6, 5.0), (20, 3, -24, 6), (21, -9, -8, 5), (-36, 9, -56, 10), (38, 10, -60, 10), (0, 14, -74, 8)],
        3: [(-19, 4, -20, 5.0), (-20, -8, -6, 4.6), (20, 5, -24, 5.5), (21, -7, -8, 4.6), (-34, 14, -56, 8), (36, 15, -60, 9), (2, 18, -74, 8), (-42, -14, -50, 8), (40, -16, -50, 8)]}[act]
    things = far_islands(act, spots, seed=20 + act)
    rng = random.Random(act)
    if act == 3:
        things += crown(rng)
    if act == 2:
        for _ in range(16):
            things.append(shard(rng, rng.choice([-1, 1]) * rng.uniform(14, 26), rng.uniform(-10, 4), rng.uniform(-26, -8), rng.uniform(1.0, 2.6), "#bfe9ec", glow=rng.random() < 0.3))
    return place(act, (0, 6, 30), (0, 0, -10), things, fov=40, seed=40 + act, shadows=70.0, line=0.9)


def crown(rng, x=0, y=6, z=-70, wide=46, tall=17, count=26):
    """Act 3's crown: shards of light standing in a ring overhead."""
    out = []
    for i in range(count):
        t = math.pi * (0.04 + 0.92 * i / (count - 1))
        out.append(shard(rng, x - math.cos(t) * wide, y + math.sin(t) * tall, z + rng.uniform(-8, 8), rng.uniform(4, 9), rng.choice(["#b9a4ea", "#62f2df", "#f1ecff", "#9c88d8"]), glow=rng.random() < 0.55, lean=40))
    return out


def route(act):
    """The day's road: a cliff's edge below, the act beyond, room in the
    middle for the day's cards."""
    rng = random.Random(60 + act)
    a = ACTS[act]
    near = [island(act, 13, 0, -1.2, 3.5, seed=70 + act, deep=11, long=[1.6, 0.75], sides=40),
            tufts(rng, 520, (-18, -5, 18, 10), {1: "#c29a52", 2: "#9db489", 3: "#8d7c96"}[act], y=-1.2, tall=0.4)]
    trees = {1: ("tree_pine_yellow_large", "tree_pine_orange_large", "tree_pine_yellow_medium"), 2: ("tree_dead_large", "tree_dead_medium", "tree_dead_small"), 3: ("tree_dead_large", "tree_dead_medium", "tree_dead_small")}[act]
    near += [at(trees[0], -11.8, 0.4, -1.2, 1.15, 20), at(trees[1], 12.4, 0.0, -1.2, 1.1, 70), at(trees[2], -14.2, 2.4, -1.2, 1.0, 120), at("arch", 8.8, -2.4, -1.2, 1.2, -24), at("pillar", -8.6, -2.6, -1.2, 0.95, 15), at("wall_broken", -5.4, -3.4, -1.2, 0.7, 12), at("post_lantern", 6.4, 0.6, -1.2, 1.0, 200)]
    lamps = [lamp(6.1, 1.4, 0.9, "#ffc46a", 6, 0.7)]
    if act == 2:
        near += [pool(rng, -3.5, 3.0, 3.8, 1.5, -1.15), pool(rng, 4.6, 5.2, 3.0, 1.1, -1.15)] + scatter(rng, ["waterplant_A", "waterplant_B", "waterplant_C"], 16, (-8, 1, 8, 7), -1.15, (2.0, 3.2))
        near += [shard(rng, rng.uniform(-12, 12), -1.3, rng.uniform(-3, 0), rng.uniform(1, 2.4), "#bfe9ec", glow=rng.random() < 0.3, lean=16) for _ in range(9)]
    if act == 3:
        near += [shard(rng, rng.uniform(-13, 13), -1.4, rng.uniform(-3, 1), rng.uniform(1, 3.0), rng.choice(["#b9a4ea", "#62f2df"]), glow=rng.random() < 0.5, lean=20) for _ in range(13)] + crown(rng, y=12)
    spots = [(-15, 3, -34, 6), (16, 6, -42, 7), (2, 12, -66, 9), (-34, 12, -70, 10), (38, 0, -62, 9), (-3, -4, -48, 6), (-50, -4, -80, 11)]
    return place(act, (0, 3.6, 17), (0, 2.6, 0), near + far_islands(act, spots, seed=80 + act), fov=38, sun=(-6, 8, 4), seed=50 + act, shadows=50.0, lamps=lamps)


# The act map (ActMap.ISLANDS has the same points, in the picture's pixels).
ISLES = [(170, 610), (370, 370), (575, 620), (780, 380), (985, 630), (1190, 390), (1300, 650)]


def act_map(act):
    """A day an island, the boss's last and biggest; drawn from far off, so
    a point of the picture is a point of the world."""
    rng = random.Random(110 + act)
    a = ACTS[act]
    per, far, pitch = 40.0, 200.0, 0.34
    spot = lambda x, y: ((x - 960) / per, (540 - y) / per / math.cos(pitch))
    things = []
    for i, (px, py) in enumerate(ISLES):
        x, y = spot(px, py)
        boss = i == len(ISLES) - 1
        r = 4.0 if boss else 2.75
        things.append(island(act, r, x, y, 0, seed=200 + act * 10 + i, deep=r * 1.35, sides=22, ragged=0.12, long=[1.0, 0.86]))
        back = -r * 0.5
        if boss:
            things += [at("arch", x, back - 0.7, y, 0.62, 0), at("pillar", x - 2.6, back + 0.2, y, 0.5, 10), at("pillar", x + 2.6, back + 0.2, y, 0.5, 30), at("banner_thin_red", x - 1.55, back - 0.2, y, 0.42, 0), at("banner_thin_red", x + 1.55, back - 0.2, y, 0.42, 0)]
            if act == 3:
                things += crown(rng, x, y + 2.2, back - 0.6, 3.2, 2.2, 9) if False else [shard(rng, x + dx, y + 2.9 + abs(1.5 - abs(dx)) * 0.2, back - 0.4, 1.3, "#b9a4ea", True, 14) for dx in (-1.4, 0, 1.4)]
        else:
            kind = ["pillar", "column", "wall_broken", "arch", "shrine", "column"][i]
            things.append(at(kind, x + rng.choice([-1, 1]) * 1.5, back - 0.3, y, {"arch": 0.34, "wall_broken": 0.34}.get(kind, 0.42), rng.uniform(-30, 30)))
            for _ in range(2):
                things.append(at(rng.choice(TREES[act]), x + rng.uniform(-1.9, 1.9), back + rng.uniform(-0.7, 0.1), y, rng.uniform(0.34, 0.5), rng.uniform(0, 360)))
        if act == 2:
            things.append(pool(rng, x + rng.uniform(-0.9, 0.9), 0.9, 1.0, 0.55, y + 0.03))
        for _ in range(3):
            things.append(island(act, rng.uniform(0.18, 0.4), x + rng.uniform(-1.4, 1.4) * r, y - rng.uniform(1.4, 3.6), rng.uniform(-4, 2), seed=rng.randint(1, 999), sides=9))
    for px, py, z, r in [(120, 190, -34, 2.4), (640, 150, -40, 2.2), (1010, 170, -36, 2.0), (1600, 210, -30, 3.0), (1800, 480, -26, 3.2), (1660, 760, -34, 2.6), (420, 830, -36, 2.4), (820, 860, -40, 2.0)]:
        x, y = spot(px, py)
        things += far_islands(act, [(x, y + z * math.tan(pitch) * -0.0, z, r)], seed=px)
    return place(act, (0, far * math.sin(pitch), far * math.cos(pitch)), (0, 0, 0), things, fov=math.degrees(2 * math.atan(540 / per / far)), sun=(-6, 9, 5), seed=120 + act, shadows=260.0, line=0.42,
                 grade=dict(haze_from=196.0, haze_to=252.0, haze_most=0.8), sky=dict(rays=0.05))


# --- camp --------------------------------------------------------------------------

def clearing(rng, clear, act=1, seed=9, trees=("tree_pine_orange_large", "tree_pine_yellow_large", "tree_pine_yellow_medium", "tree_pine_orange_medium"), blades="#a98a52", thick=700):
    out = [island(act, 13, 0, 0, -2, seed=31, deep=12, long=[1.35, 1.0], sides=40), tufts(rng, thick, (-16, -12, 16, 9), blades, clear=clear, tall=0.42)]
    if trees:
        out += [at(trees[0], -11.6, -6.5, 0, 1.2, 30), at(trees[1], 11.2, -6.8, 0, 1.2, 90), at(trees[2], 13.6, -3.0, 0, 1.1, 0), at(trees[3], -14.0, -2.4, 0, 1.1, 0), at("tree_dead_large", 8.8, -9.6, 0, 1.0, 0)]
    return out + far_islands(act, [(-24, 6, -52, 8), (20, 10, -70, 10), (2, 14, -100, 12), (40, 2, -60, 8)], seed=seed)


def camp(kind):
    """A camp's clearing at dusk, a fire in the middle, by its place."""
    rng = random.Random(zlib.crc32(kind.encode()))
    clear = [(0, 0, 1.6), (0, -6, 2.0)]
    things = clearing(rng, clear) + fire(0, 0)
    things += [at("bench", -3.0, 0.9, 0, 1.0, 70), at("bench", 3.0, 0.9, 0, 1.0, -70), who("heroes/kestra/base", -3.0, 0.6, 0.0, yaw=80), who("heroes/hob/base", 3.3, 0.3, 0.0, yaw=-60),
               at("crates_stacked", -6.2, -4.6, 0, 0.85, 20), at("barrel_large", 6.2, -4.0, 0, 0.75, 0), at("barrel_small", 5.0, -4.6, 0, 0.8, 0), at("sack", 4.9, -3.2, 0, 3.0, 10), at("bucket_arrows", -5.2, -3.0, 0, 3.0, 0)]
    lamps = [lamp(0, 1.6, 0, EMBER, 8.0, 0.75)]
    if kind == "waystone":
        things += [shard(rng, 0, -0.3, -6.2, 4.2, "#8d86a8", False, 3), shard(rng, 0, 4.4, -6.2, 1.3, RIFT, True, 6), at("rubble_half", 1.3, -6.6, 0, 0.7, 20), at("post_lantern", 4.6, -6.4, 0, 1.0, 200)]
        lamps += [lamp(0, 3.4, -5.0, RIFT, 6.5, 0.7)]
    elif kind == "chapel":
        things += [at("wall_archedwindow_open", 0, -7.8, 0, 1.1, 0), at("wall_broken", 4.5, -7.4, 0, 1.1, -12), at("wall_cracked", -4.5, -7.4, 0, 1.1, 14), at("shrine_candles", 0, -5.8, 0, 1.1, 0)]
        lamps += [lamp(0, 2.0, -5.0, "#ffd27a", 5.0, 0.7)]
    elif kind == "hunters_blind":
        things += [at("weaponrack", -2.6, -5.6, 0, 3.4, 20), at("target", 2.6, -5.8, 0, 3.6, -14), at("fence_broken", 0.2, -7.0, 0, 1.0, 0), at("fence", -3.8, -7.0, 0, 1.0, 6), at("fence", 4.2, -7.0, 0, 1.0, -6), at("ribcage", 5.6, -6.0, 0, 1.4, 40)]
    else:  # rift_scar
        for _ in range(12):
            things.append(shard(rng, rng.uniform(-4.5, 4.5), -0.3, rng.uniform(-8.6, -5.4), rng.uniform(1.0, 3.6), rng.choice([RIFT, "#b9a4ea"]), rng.random() < 0.55, 24))
        lamps += [lamp(0, 1.4, -6, RIFT, 7.0, 0.8)]
    return place(1, (0, 4.4, 13.5), (0, 2.1, -2.5), things, fov=38, sun=(-5, 5, -7), seed=11, shadows=45.0, lamps=lamps, **DUSK)


# --- events (data/run/events.json) ---------------------------------------------------

def event(kind):
    rng = random.Random(zlib.crc32(kind.encode()))
    eye, look, fov = (0, 3.2, 12.0), (0, 2.0, -1.5), 38
    lamps, light = [], DUSK
    sun = (-5, 6, -5)
    if kind == "kneeling_knight":
        things = clearing(rng, [(0, 0, 1.4)], seed=rng.randint(1, 60)) + [who("heroes/brannoc/hearthwall", 0, 0, 0, yaw=30, move="fall", share=0.32, size=1.15), 
                                                at("gravestone", -4.2, -3.4, 0, 1.2, 14), at("gravemarker_A", 4.6, -3.0, 0, 1.2, -18), at("gravemarker_B", 6.2, -4.6, 0, 1.0, 10), at("banner_thin_red", -2.4, -4.2, 0, 1.1, 8), at("skull", 2.9, 1.0, 0, 0.6, 30)]
    elif kind == "rift_merchant":
        light = NIGHT
        things = clearing(rng, [(0, -1, 2.6)], seed=rng.randint(1, 60)) + [at("building_market_yellow", 0, -2.6, -0.1, 5.0, 0), at("table_long_decorated_C", 0, 0.4, 0, 0.9, 0), at("chest_gold", -3.4, 0.0, 0, 0.9, 30), at("coin_stack_large", 3.0, 0.4, 0, 1.0, 0), at("coin_stack_medium", 3.8, 0.9, 0, 1.0, 0), at("lantern_standing", -2.2, 1.0, 0, 1.2, 0), at("lantern_standing", 2.2, 1.4, 0, 1.2, 0), at("banner_patternB_yellow", 4.6, -2.6, 0, 1, -14)]
        lamps = [lamp(0, 2.4, 0.6, "#ffcf7a", 7, 0.9), lamp(-2.2, 1.2, 1.4, "#ffcf7a", 4, 0.6)]
    elif kind == "whispering_stones":
        light = NIGHT
        things = clearing(rng, [(0, 0, 3.4)], seed=rng.randint(1, 60), thick=900)
        for i in range(9):
            t = math.pi * (0.5 + (i + 1) / 10 * 2)
            tall = rng.uniform(2.6, 4.2)
            things += [shard(rng, math.cos(t) * 5.2, -0.5, math.sin(t) * 3.8 - 1.4, tall, "#8c87a6", False, 7), shard(rng, math.cos(t) * 5.0, 0.7, math.sin(t) * 3.6 - 1.1, 0.7, RIFT, True, 8)]
        things += [who("heroes/tamsin/base", 0, 0.8, yaw=170, size=1.2)]
        lamps = [lamp(0, 1.8, -1.4, RIFT, 9, 0.7)]
    elif kind == "bleeding_tear":
        light = dict(STORM, bloom=0.32)
        things = clearing(rng, [(0, -2, 2.2)], seed=rng.randint(1, 60)) + tear(rng, 0, 0.6, -3.2, 6.4) + [who("heroes/edric/base", -2.4, 1.6, yaw=150), who("heroes/ilse/base", 2.5, 1.7, yaw=-150)]
        lamps = [lamp(0, 3.4, -2.2, RIFT, 11, 0.7)]
    elif kind == "old_well":
        light = NIGHT
        things = clearing(rng, [(0, 0, 2.2)], seed=rng.randint(1, 60)) + [at("building_well_blue", 0, -0.8, 0, 6.0, 20), at("bucket_water", 2.7, 1.0, 0, 3.4, 0), at("coin", 1.6, 1.8, 0.02, 1.2, 0), at("coin", -1.9, 1.6, 0.02, 1.2, 0), at("coin", -2.6, 0.9, 0.02, 1.2, 0), at("fence_broken", -5.4, -3.0, 0, 1.1, 20), at("fence", 5.4, -3.2, 0, 1.1, -20), at("post_lantern", 4.4, -1.6, 0, 1.0, 200)]
        lamps = [lamp(4.0, 2.4, -1.2, "#ffcf7a", 6, 0.8), lamp(0, 1.5, -0.4, RIFT, 4, 0.6)]
    elif kind == "carrion_birds":
        things = clearing(rng, [(0, 0, 1.6)], seed=rng.randint(1, 60), trees=("tree_dead_large", "tree_dead_large", "tree_dead_medium", "tree_dead_medium"), blades="#8d7a5c") + [at("ribcage", 0, 0.4, 0, 2.6, 60), at("skull", -2.0, 1.2, 0, 0.9, 30), at("bone_A", 1.8, 1.6, 0.05, 1.5, 0), at("bone_B", 2.7, 0.8, 0.05, 1.5, 70), at("bone_C", -2.8, 0.2, 0.05, 1.5, 120), at("fence_broken", 4.4, -3.4, 0, 1.2, 0)]
        for x, y, z in [(-3.4, 5.4, -4), (-0.6, 6.6, -6), (2.4, 5.8, -5), (4.8, 7.0, -8), (-6.0, 7.2, -9), (1.0, 4.6, -3)]:
            things.append(bird(x, y, z, rng))
    elif kind == "mirror_pool":
        light = NIGHT
        things = clearing(rng, [(0, 0.4, 3.0)], seed=rng.randint(1, 60), thick=800) + [pool(rng, 0, 0.6, 3.8, 1.9, 0.04, ("#d7f7ff", "#8fd6e6", "#4f8fb0")), who("heroes/lucan/base", 0, -1.9, yaw=0), at("arch", 0, -4.8, 0, 1.4, 0)] + scatter(rng, ["waterplant_A", "waterplant_B"], 9, (-5, -1, 5, 2.8), 0, (2.4, 3.6), clear=[(0, 0.6, 3.2)])
        things += [at("waterlily_A", 2.2, 0.8, 0.06, 3.0, 0), at("waterlily_B", -2.0, 1.3, 0.06, 3.0, 0)]
        lamps = [lamp(0, 1.0, 0.8, "#a9ecff", 6, 0.9)]
    else:  # ashes_of_a_band
        things = clearing(rng, [(0, 0, 2.4)], seed=rng.randint(1, 60), blades="#6d5f5a", trees=("tree_dead_large", "tree_pine_orange_large", "tree_dead_medium", "tree_dead_medium")) + [at("resource_lumber", 0, 0, -0.1, 2.2, 30, tint="#4a4048"), at("table_medium_broken", -3.6, -1.6, 0, 1, 20), at("trunk_large_A", 3.4, -1.2, 0, 1, -30), at("crate_open", 5.0, 0.4, 0, 3.6, 20), at("sack", 2.2, 1.6, 0, 3.0, 40), at("banner_brown", -5.2, -3.4, 0, 1.0, 14), at("bone_A", 1.2, 2.0, 0.04, 1.2, 40), at("barrel_small", -4.8, 0.6, 0.3, 0.8, 20, tip=90)]
        things += [prop({"make": "flame", "size_in": 0.6}, 0.2, 0, 0.35, 1.0)]
        lamps = [lamp(0, 0.8, 0, "#ff7a3c", 5, 0.6)]
    return place(1, eye, look, things, fov=fov, sun=sun, seed=zlib.crc32(kind.encode()) % 1000, shadows=45.0, lamps=lamps, **light)


def bird(x, y, z, rng):
    s, up = rng.uniform(0.7, 1.0), rng.uniform(0.1, 0.55)
    pts = [(0, 0, -0.5), (-0.16, 0, 0.2), (0.16, 0, 0.2), (0, 0, -0.1), (-1.3, up, 0.25), (-0.1, 0, 0.35), (0, 0, -0.1), (0.1, 0, 0.35), (1.3, up, 0.25), (0, 0, 0.1), (-0.2, 0, 0.7), (0.2, 0, 0.7)]
    return solid([(a * s, b * s, c * s) for a, b, c in pts], ["#2a2036", "#1f182b", "#1f182b", "#2a2036"], at=[x, y, z], turn=[0, rng.uniform(40, 140), rng.uniform(-15, 15)])


def tear(rng, x, y, z, tall):
    """A tear in the air: a jagged eye of light, splinters round it."""
    left, right = [], []
    n = 9
    for i in range(n + 1):
        t = i / n
        w = math.sin(t * math.pi) ** 0.8 * tall * 0.17
        left.append((-w * rng.uniform(0.6, 1.25), t * tall, 0))
        right.append((w * rng.uniform(0.6, 1.25), t * tall, 0))
    pts, cols, pts2, cols2 = [], [], [], []
    for i in range(n):
        q = lambda p: (p[0] * 1.5, p[1] * 1.05 - tall * 0.025, -0.12)
        pts += [left[i], right[i], right[i + 1], left[i], right[i + 1], left[i + 1]]
        cols += ["#c9fff4", "#8ff3e4"]
        pts2 += [q(left[i]), q(right[i]), q(right[i + 1]), q(left[i]), q(right[i + 1]), q(left[i + 1])]
        cols2 += ["#3fc9c0", "#2a9fae"]
    out = [solid(pts2, cols2, at=[x, y, z], glow=True), solid(pts, cols, at=[x, y, z], glow=True)]
    for _ in range(14):
        t = rng.uniform(0, math.tau)
        out.append(shard(rng, x + math.cos(t) * rng.uniform(1.6, 3.4), y + tall * 0.5 + math.sin(t) * rng.uniform(1.8, 3.6), z + rng.uniform(-0.6, 0.6), rng.uniform(0.3, 1.0), rng.choice([RIFT, "#b9a4ea", "#f1ecff"]), rng.random() < 0.5, 90))
    return out


def rift_tear():
    rng = random.Random(77)
    things = clearing(rng, [(0, -2, 3.0)], seed=rng.randint(1, 60)) + tear(rng, 0, 0.3, -4.0, 9.0)
    things += [shard(rng, rng.choice([-1, 1]) * rng.uniform(2.5, 7), -0.3, rng.uniform(-6, 1), rng.uniform(0.8, 2.6), rng.choice([RIFT, "#b9a4ea"]), rng.random() < 0.5, 24) for _ in range(16)]
    things += [at("pillar", -7.4, -4.6, 0, 1.0, 10), at("column", 7.6, -4.8, 0, 1.2, 0), at("rubble_large", 6.0, -3.0, 0, 0.8, 0)]
    return place(1, (0, 4.0, 13.5), (0, 3.0, -2.5), things, fov=40, sun=(-5, 6, -6), seed=17, shadows=45.0, lamps=[lamp(0, 4.4, -2.4, RIFT, 14, 0.7)], bloom=0.3, **STORM)


def oath():
    rng = random.Random(88)
    things = clearing(rng, [(0, -1, 2.6)], seed=rng.randint(1, 60), trees=("tree_dead_large", "tree_dead_large", "tree_dead_medium", "tree_dead_medium"), blades="#7a5f5a")
    things += [at("shrine", 0, -3.2, 0, 1.6, 0), at("banner_thin_red", -3.4, -3.8, 0, 1.2, 10), at("banner_thin_red", 3.4, -3.8, 0, 1.2, -10), at("candle_triple", -1.5, -1.8, 0, 1.2, 0), at("candle_triple", 1.5, -1.8, 0, 1.2, 40), at("candle_melted", 2.4, -1.2, 0, 1.2, 0), at("candle_melted", -2.4, -1.2, 0, 1.2, 0), at("sword_shield", 0, -1.5, 1.4, 0.8, 0), at("pillar", -7.0, -4.4, 0, 1.0, 10), at("pillar", 7.0, -4.4, 0, 1.0, -10)]
    return place(1, (0, 3.4, 12.0), (0, 2.2, -2.0), things, fov=38, sun=(-5, 6, -6), seed=19, shadows=45.0, lamps=[lamp(0, 1.4, -0.8, "#ff6a4a", 7, 1.0)], **STORM)


# --- rooms ---------------------------------------------------------------------------

ROOM = dict(
    sky=dict(stops=[(0, "#0c1019"), (1, "#0c1019")], clouds=[], sun=(0.5, 0.5, 0.1, "#0c1019", 0.0), rays=0),
    grade=dict(tint="#6f6a94", shade_color="#141842", shade_mix=0.60, shade_dark=0.45, sun_color="#8fa2e0", stone="#b9a88c", stone_mix=0.6, haze_color="#1a2140", haze_from=14.0, haze_to=60.0, haze_most=0.8),
    motes=[("#ffd66e", 50, 2)], vignette=("#070a16", 0.75), spill=0.0)


def hall(rng, wide=5, wood=True):
    out = []
    for i in range(-wide, wide + 1):
        for j in range(-3, 4):
            out.append(at("floor_wood_large_dark" if wood else "floor_tile_large", i * 4, j * 4 - 2, 0, 1.0, 0, no_line=True))
    for i in range(-wide, wide + 1):
        out.append(at("wall_archedwindow_open" if i in (-2, 2) else "wall", i * 4, -14, 0, 1.0, 0))
        out += [at("wall", i * 4, -14, 4.0, 1.0, 0), at("wall", i * 4, -14, 8.0, 1.0, 0)]
        if i % 2:
            out += [at("pillar_decorated" if abs(i) == 1 else "pillar", i * 4, -12.6, 0, 1.05, 0), at("torch_mounted", i * 4 - 2.0, -13.4, 2.4, 1.1, 0), prop({"make": "flame", "size_in": 1.0}, i * 4 - 2.0, -12.95, 3.1, 0.8)]
    return out


def torches(reach=6.5, power=0.55):
    return [lamp(i * 4 - 2.0, 3.4, -11.6, EMBER, reach, power) for i in (-3, -1, 1, 3)]


def draft():
    """The guild's hall: where a band is gathered."""
    rng = random.Random(5)
    things = hall(rng) + [at("banner_shield_red", 0, -13.2, 3.4, 1.5, 0), at("banner_patternA_blue", -8, -13.2, 3.4, 1.3, 0), at("banner_patternA_yellow", 8, -13.2, 3.4, 1.3, 0),
                          at("table_long_decorated_A", -10.6, -7.2, 0, 1.1, 80), at("table_long_decorated_C", 10.6, -7.2, 0, 1.1, -80), at("shelves", -16.5, -10.5, 0, 1.2, 60), at("keg_decorated", 15.5, -9.4, 0, 1.1, -50), at("barrel_large_decorated", 13.0, -11.0, 0, 1.0, 0), at("chest_gold", -13.6, -11.2, 0, 1.0, 30), at("sword_shield_gold", 0, -13.2, 2.2, 1.0, 0)]
    return place(1, (0, 5.0, 10.0), (0, 3.6, -8), things, fov=42, sun=(-3, 9, 6), seed=23, shadows=50.0, lamps=torches(), **ROOM)


def loadout():
    """The band's stores: chests, racks, a table under a lamp."""
    rng = random.Random(6)
    things = hall(rng, 5, False) + [at("table_long_tablecloth_decorated_A", 0, -8.6, 0, 1.3, 0), at("shelf_large", -8, -13.0, 2.4, 1.2, 0), at("shelves", -13.5, -10.8, 0, 1.3, 40), at("weaponrack", 7.4, -12.0, 0, 4.0, 0), at("weaponrack", 11.6, -11.4, 0, 4.0, -24), at("trunk_large_B", -5.6, -10.0, 0, 1.2, 30), at("chest", 5.0, -9.4, 0, 1.1, -30), at("crates_stacked", 14.6, -9.0, 0, 1.0, -30), at("barrel_small_stack", -15.4, -7.2, 0, 1.0, 40), at("banner_triple_blue", 0, -13.2, 3.6, 1.3, 0), at("sword_shield", 4.0, -13.3, 2.6, 1.0, 0), at("bucket_arrows", 9.4, -9.8, 0, 3.6, 0)]
    return place(1, (0, 4.8, 8.0), (0, 3.4, -9), things, fov=42, sun=(-3, 9, 6), seed=29, shadows=50.0, lamps=torches() + [lamp(0, 3.6, -7.4, "#ffd27a", 7, 0.7)], **ROOM)


def codex():
    """The guild's archive."""
    rng = random.Random(7)
    things = hall(rng, 5, True)
    for x, yaw in ((-15, 30), (-11, 10), (11, -10), (15, -30)):
        things += [at("shelves", x, -11.4 + abs(x) * 0.06, 0, 1.5, yaw), at("shelf_small_candles", x * 0.55, -13.2, 2.6, 1.2, 0)]
    things += [at("table_medium_decorated_A", 0, -8.4, 0, 1.4, 0), at("candle_triple", -3.0, -8.0, 0, 1.6, 0), at("candle_triple", 3.0, -8.0, 0, 1.6, 50), at("banner_patternC_green", 0, -13.2, 3.6, 1.4, 0), at("chair", 0, -10.4, 0, 1.4, 0)]
    return place(1, (0, 4.8, 8.0), (0, 3.4, -9), things, fov=42, sun=(-3, 9, 6), seed=31, shadows=50.0, lamps=torches() + [lamp(0, 3.0, -7.2, "#ffd27a", 6, 0.7)], **ROOM)


def practice():
    """The yard: targets, racks, and a painted ring, in the morning."""
    rng = random.Random(8)
    things = [island(1, 14, 0, 0, -3, seed=33, deep=12, long=[1.5, 1.0], sides=40), tufts(rng, 600, (-19, -13, 19, 9), "#c29a52", clear=[(0, -2, 5.0)], tall=0.4),
              at("target", -6.4, -6.4, 0, 4.2, 14), at("target", -9.6, -5.2, 0, 4.2, 26), at("target", 6.6, -6.4, 0, 4.2, -14), at("weaponrack", 9.8, -5.0, 0, 4.0, -30), at("bucket_arrows", 8.0, -4.0, 0, 3.4, 0),
              at("banner_shield_yellow", 0, -9.0, 0, 1.3, 0), at("banner_thin_blue", -3.6, -8.6, 0, 1.2, 6), at("banner_thin_red", 3.6, -8.6, 0, 1.2, -6), at("wall_half", -13.0, -7.4, 0, 1.0, 20), at("wall_broken", 13.2, -7.6, 0, 1.0, -20), at("tree_pine_yellow_large", -15.6, -5.2, 0, 1.2, 0), at("tree_pine_orange_large", 16.0, -5.6, 0, 1.2, 40)]
    for i in range(-3, 4):
        things.append(at("fence_wood_straight", i * 2.6, -10.4, 0, 2.6, 0))
    things += far_islands(1, [(-24, 6, -52, 8), (22, 10, -70, 10), (2, 15, -100, 12), (42, 2, -60, 8)], seed=13)
    return place(1, (0, 4.8, 14.5), (0, 2.4, -3), things, fov=38, sun=(-6, 8, 4), seed=37, shadows=50.0)


# --- the end ---------------------------------------------------------------------------

def won():
    """The rift closing over a golden morning."""
    rng = random.Random(9)
    things = [island(1, 9, 0, 0, 0, seed=12, deep=9, long=[1.5, 0.9], sides=34), tufts(rng, 420, (-13, -7, 13, 7), "#c29a52", clear=[(0, 0.6, 0.7), (-2.8, 0, 0.7), (2.8, 0, 0.7)], tall=0.4),
              at("banner_shield_yellow", 0, -2.2, 0, 1.4, 0), at("pillar", -7.6, -3.0, 0, 1.0, 0), at("column", 7.6, -3.0, 0, 1.3, 0), at("tree_pine_yellow_large", -10.4, -1.6, 0, 1.0, 0), at("tree_pine_orange_large", 10.6, -1.8, 0, 1.0, 0)]
    things += far_islands(1, [(-20, 2, -44, 8), (22, 4, -52, 9), (-36, 10, -80, 11), (38, 12, -90, 12), (0, 16, -110, 10)], seed=15)
    return place(1, (0, 3.2, 14.5), (0, 3.0, 0), things, fov=38, sun=(-4, 8, 6), seed=41, shadows=50.0, spill=0.4,
                 sky=dict(stops=[(0, "#5fb8c6"), (0.35, "#c9ecdc"), (0.58, "#fff0bf"), (0.74, "#ffd98a"), (1, "#7fb6a0")], sun=(0.5, 0.48, 0.7, "#ffcf5e", 0.8), rays=0.26, disc=0.05))


def lost():
    """What's left where a band fell."""
    rng = random.Random(10)
    things = clearing(rng, [(0, 0, 1.8)], seed=rng.randint(1, 60), trees=("tree_dead_large", "tree_dead_large", "tree_dead_medium", "tree_dead_medium"), blades="#6d5f7a")
    things += [at("gravemarker_A", -2.6, -0.6, 0, 1.3, 10), at("gravestone", 0, -1.0, 0, 1.3, 0), at("gravemarker_B", 2.6, -0.6, 0, 1.3, -10), at("candle_melted", 0.9, 0.2, 0, 1.2, 0), at("candle_melted", -1.0, 0.3, 0, 1.0, 0), at("lantern_standing", 3.9, 0.4, 0, 1.2, 0), at("fence_broken", -5.6, -3.4, 0, 1.1, 14), at("fence", 5.8, -3.6, 0, 1.1, -10)] + tear(rng, 13, 9, -40, 14)
    return place(1, (0, 3.0, 11.5), (0, 2.2, -2), things, fov=38, sun=(-5, 6, -6), seed=43, shadows=45.0, bloom=0.45, lamps=[lamp(3.9, 1.0, 0.8, "#ffcf7a", 5, 0.8), lamp(0, 0.8, 0.6, "#ffb35a", 4, 0.6)], **NIGHT)


PLACES = {"backgrounds/title": title, "backgrounds/draft": draft, "backgrounds/loadout": loadout, "backgrounds/codex": codex, "backgrounds/practice": practice,
          "backgrounds/won": won, "backgrounds/lost": lost, "backgrounds/rift_tear": rift_tear, "backgrounds/oath": oath,
          "arena/backdrop": lambda: arena(1), "arena/backdrop_act2": lambda: arena(2), "arena/backdrop_act3": lambda: arena(3)}
for _act in (1, 2, 3):
    PLACES["backgrounds/route_act%d" % _act] = lambda a=_act: route(a)
    PLACES["map/act_map" + ("" if _act == 1 else "_act%d" % _act)] = lambda a=_act: act_map(a)
for _kind in ("waystone", "chapel", "hunters_blind", "rift_scar"):
    PLACES["backgrounds/camp_" + _kind] = lambda k=_kind: camp(k)
for _kind in ("kneeling_knight", "rift_merchant", "whispering_stones", "bleeding_tear", "old_well", "carrion_birds", "mirror_pool", "ashes_of_a_band"):
    PLACES["backgrounds/event_" + _kind] = lambda k=_kind: event(k)
