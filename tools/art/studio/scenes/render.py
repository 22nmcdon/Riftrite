#!/usr/bin/env python3
"""Renders places into the art pack's ui/ (README.md).

  python3 scenes/render.py [--only=<glob>] [--to=<folder>] [--small]
"""
import fnmatch
import json
import os
import pathlib
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import paint  # noqa: E402
import places  # noqa: E402

STUDIO = HERE.parent
PACK = STUDIO.parents[2] / "art" / "packs" / "riftkit" / "ui"


def main():
    args = dict((a.lstrip("-").split("=") + ["1"])[:2] for a in sys.argv[1:])
    to = pathlib.Path(args.get("to", PACK))
    keys = [k for k in places.PLACES if fnmatch.fnmatch(k, args.get("only", "*"))]
    with tempfile.TemporaryDirectory() as raw:
        specs = {}
        for key in keys:
            spec = places.PLACES[key]()
            if "small" in args:
                spec["size"] = [spec["size"][0] // 2, spec["size"][1] // 2]
            specs[key] = spec
            pathlib.Path(raw, key.replace("/", "__") + ".json").write_text(json.dumps(spec))
        crews = min(4, os.cpu_count() or 1, len(keys))

        def work(n):
            files = [str(pathlib.Path(raw, k.replace("/", "__") + ".json")) for k in keys[n::crews]]
            out = subprocess.run(["xvfb-run", "-a", "godot", "--path", str(STUDIO), "-s", "place.gd", "--", *files], capture_output=True, text=True)
            for line in (out.stdout + out.stderr).splitlines():
                if "SCRIPT ERROR" in line or "No such thing" in line or "SHADER ERROR" in line or "  at:" in line and "gd" in line:
                    print(line)
            for key in keys[n::crews]:
                stem = pathlib.Path(raw, key.replace("/", "__"))
                picture = paint.finish(f"{stem}.png", f"{stem}.glow.png", specs[key])
                target = to / (key + ".webp")
                target.parent.mkdir(parents=True, exist_ok=True)
                paint.save(picture, target)
                print("drew", key, flush=True)

        with ThreadPoolExecutor(crews) as pool:
            list(pool.map(work, range(crews)))


if __name__ == "__main__":
    main()
