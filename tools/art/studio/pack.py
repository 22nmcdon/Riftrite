#!/usr/bin/env python3
"""Lays out the studio's raw renders as an art pack (README.md).

  python3 pack.py <raw folder> <pack folder>

For each figure: crops every frame to the room the figure uses, takes the
black out of its soft edges, and writes
  figures/<key>.webp          the still
  figures/<key>.sheet.webp    every move's frames, a row a move
  portraits/<key>.webp        the portrait
and the pack's figures/figures.json: each figure's canvas, feet, points,
drawn box, and sheet, in the game's canvas units (UNITS to a studio unit).
"""
import json
import multiprocessing
import pathlib
import sys

import numpy as np
from PIL import Image

UNITS = 165.0
PAD = 3
QUALITY = 82
Image.MAX_IMAGE_PIXELS = None


def straight(picture: Image.Image) -> np.ndarray:
    """RGBA with its color no longer mixed with the black behind it."""
    a = np.asarray(picture.convert("RGBA")).astype(np.float32)
    alpha = a[..., 3:4]
    rgb = np.where(alpha > 0, a[..., :3] * 255.0 / np.maximum(alpha, 1.0), 0.0)
    return np.concatenate([np.clip(rgb, 0, 255), alpha], axis=-1).round().astype(np.uint8)


def drawn(alpha: np.ndarray) -> tuple[int, int, int, int]:
    ys, xs = np.where(alpha > 24)
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


def save(a: np.ndarray, to: pathlib.Path) -> None:
    to.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(a, "RGBA").save(to, quality=QUALITY, alpha_quality=95, method=5)


def one(job: tuple[str, str]) -> tuple[str, dict]:
    info_file, pack = job[0], pathlib.Path(job[1])
    info = json.loads(pathlib.Path(info_file).read_text())
    key, stem = info["key"], info_file[: -len(".json")]
    w, h = info["frame"]
    strip = straight(Image.open(stem + ".strip.png"))
    frames = strip.reshape(-1, h, w, 4)
    u = UNITS / info["px"]
    fx, fy = info["feet"]
    # A row a move, each cropped to its own room: [frames, seconds, loops,
    # the row's top, a frame's width and height (pixels), and its left and
    # top from the feet (canvas units)].
    rows, moves, y, at, touches = [], {}, 0, 0, False
    for name, count, seconds, loops in info["moves"]:
        own = frames[at:at + count]
        at += count
        x0, y0, x1, y1 = drawn(own[..., 3].max(axis=0))
        touches |= x0 <= 0 or y0 <= 0 or x1 >= w or y1 >= h
        x0, y0, x1, y1 = max(x0 - PAD, 0), max(y0 - PAD, 0), min(x1 + PAD, w), min(y1 + PAD, h)
        rows.append(np.concatenate([f[y0:y1, x0:x1] for f in own], axis=1))
        moves[name] = [count, seconds, int(loops), y, x1 - x0, y1 - y0, round((x0 - fx) * u, 1), round((y0 - fy) * u, 1)]
        y += y1 - y0
    sheet = np.zeros((y, max(r.shape[1] for r in rows), 4), np.uint8)
    for row, move in zip(rows, moves.values()):
        sheet[move[3]:move[3] + row.shape[0], :row.shape[1]] = row
    save(sheet, pack / "figures" / (key + ".sheet.webp"))
    # The still is the idle's first frame, sharper, on its own canvas.
    k = info["still_px"] / UNITS
    still = straight(Image.open(stem + ".still.png"))
    sx0, sy0, sx1, sy1 = drawn(still[..., 3])
    sx0, sy0, sx1, sy1 = sx0 - 2 * PAD, sy0 - 2 * PAD, sx1 + 2 * PAD, sy1 + 2 * PAD
    ratio = info["still_px"] / info["px"]
    feet = [(fx * ratio - sx0) / k, (fy * ratio - sy0) / k]
    still = still[sy0:sy1, sx0:sx1]
    save(still, pack / "figures" / (key + ".webp"))
    save(straight(Image.open(stem + ".portrait.png")), pack / "portraits" / (key + ".webp"))
    bx0, by0, bx1, by1 = (v / k for v in drawn(still[..., 3]))
    entry = {
        "canvas": [round(still.shape[1] / k, 1), round(still.shape[0] / k, 1)],
        "feet": [round(v, 1) for v in feet],
        "bounds": [round(bx0, 1), round(by0, 1), round(bx1 - bx0, 1), round(by1 - by0, 1)],
        "sheet": {"unit": round(u, 4), "moves": moves},
    }
    for point in ("head", "muzzle"):
        if point in info:
            entry[point] = [round(feet[0] + info[point][0] * UNITS, 1), round(feet[1] + info[point][1] * UNITS, 1)]
    print(key, "sheet %dx%d" % (sheet.shape[1], sheet.shape[0]), "TOUCHES THE EDGE" if touches else "", flush=True)
    return key, entry


def main() -> None:
    raw, pack = pathlib.Path(sys.argv[1]), sys.argv[2]
    manifest_file = pathlib.Path(pack) / "figures" / "figures.json"
    manifest = json.loads(manifest_file.read_text()) if manifest_file.exists() else {}
    with multiprocessing.Pool() as pool:
        manifest.update(pool.map(one, [(str(f), pack) for f in sorted(raw.glob("*.json"))], chunksize=1))
    manifest_file.parent.mkdir(parents=True, exist_ok=True)
    lines = [json.dumps(k) + ": " + json.dumps(manifest[k], separators=(",", ":")) for k in sorted(manifest)]
    manifest_file.write_text("{\n" + ",\n".join(lines) + "\n}\n")


if __name__ == "__main__":
    main()
