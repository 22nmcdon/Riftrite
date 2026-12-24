#!/usr/bin/env python3
"""Draws the arena's rocks, five ruins for each act, seen as the figures are
(ArenaView.RockProp: a square canvas, standing at its FEET).

  python3 scenes/ruins.py [folder]
"""
import json
import math
import pathlib
import random
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from kit import *  # noqa: E402,F403
import paint  # noqa: E402

PACK = HERE.parents[3] / "art" / "packs" / "riftkit" / "ui" / "arena" / "props"
SIDE = 600


def things(name, act, rng):
    glow = {1: "#62f2df", 2: "#8ff7e6", 3: "#b9a4ea"}[act]
    out = {
        "broken_column": lambda: [at("pillar", 0, 0, 0, [0.95, 0.62, 0.95], 20), at("rubble_half", 0.9, 0.7, 0, 0.36, 40)],
        "fallen_capital": lambda: [at("column", -0.9, 0, 0.42, 0.95, 0, roll=-84, tip=12), at("rubble_large", 0.75, 0.35, 0, 0.34, 80)],
        "headless_statue": lambda: [at("shrine", 0, 0, 0, 0.98, 14), at("candle_melted", 0.95, 0.7, 0, 0.7, 0)],
        "rift_altar": lambda: [at("wall_half_endcap", 0, 0, 0, [0.5, 0.26, 1.15], 90), shard(rng, 0.1, 1.0, 0, 1.15, glow, True, 6), at("rubble_half", -0.9, 0.6, 0, 0.3, 10)],
        "rift_crystal": lambda: [shard(rng, 0, -0.25, 0, 2.7, glow, True, 6), shard(rng, 0.75, -0.2, 0.2, 1.7, tone(glow, 0.72), False, 22), shard(rng, -0.75, -0.2, 0.15, 1.9, tone(glow, 0.80), False, 22), shard(rng, 0.25, -0.15, 0.7, 1.05, "#f1ecff", False, 26), at("rubble_large", 0, 0.75, -0.1, [0.42, 0.2, 0.3], 10)],
    }[name]()
    if act == 2:
        out += [at(rng.choice(["waterplant_A", "waterplant_B"]), x, 0.75, 0, 1.6, rng.uniform(0, 360)) for x in (-1.05, 1.1)]
    if act == 3 and name != "rift_crystal":
        out += [shard(rng, rng.choice([-1.1, 1.1]), -0.15, 0.6, 0.9, glow, True, 18)]
    return out


def main():
    to = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else PACK
    to.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as raw:
        jobs = {}
        for act in ACTS:
            for name in ("broken_column", "fallen_capital", "headless_statue", "rift_altar", "rift_crystal"):
                rng = random.Random(name + str(act))
                far = 40.0
                wide = 3.8  # the canvas, in the kits' units
                spec = dict(size=[SIDE, SIDE], fov=math.degrees(2 * math.atan(wide / 2 / far)), sun=[-6, 8, 5], lamps=[], things=things(name, act, rng), line=0.72,
                            grade={**ACTS[act]["grade"], "haze_most": 0.0, "stone": {1: "#d9c79c", 2: "#c3d0c6", 3: "#b3a5cf"}[act]}, shadows=80.0)
                # The feet are 246 of 300 down the canvas.
                up = (246 / 300 - 0.5) * wide
                pitch = 0.42
                eye = [far * math.cos(pitch) * math.sin(-0.0), up / math.cos(pitch) + far * math.sin(pitch), far * math.cos(pitch)]
                spec.update(eye=eye, look=[0, up / math.cos(pitch), 0])
                key = name + ("" if act == 1 else f"_act{act}")
                jobs[key] = pathlib.Path(raw, key + ".json")
                jobs[key].write_text(json.dumps(spec))
        out = subprocess.run(["xvfb-run", "-a", "godot", "--path", str(HERE.parent), "-s", "place.gd", "--", *map(str, jobs.values())], capture_output=True, text=True)
        print("\n".join(l for l in (out.stdout + out.stderr).splitlines() if "SCRIPT" in l or "No such" in l))
        for key, file in jobs.items():
            a = np.asarray(Image.open(file.with_suffix(".png")).convert("RGBA"), np.float32) / 255
            g = np.asarray(Image.open(str(file)[:-5] + ".glow.png").convert("RGBA"), np.float32)[..., :3] / 255
            soft = paint.blur(g, 26) * 0.9
            alpha = np.clip(a[..., 3] + soft.max(-1) * 0.8, 0, 1)
            color = np.clip(a[..., :3] + soft, 0, 1) / np.maximum(alpha, 1e-3)[..., None]
            both = (np.dstack([np.clip(color, 0, 1), alpha]) * 255 + 0.5).astype(np.uint8)
            Image.fromarray(both, "RGBA").resize((SIDE // 2 * 3 // 2,) * 2, Image.LANCZOS).save(to / (key + ".webp"), quality=88, method=5)


if __name__ == "__main__":
    main()
