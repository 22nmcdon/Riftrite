#!/usr/bin/env python3
"""Turns painted pictures into the game's: lifts a figure off its plain
backdrop, goes over it with our own brush so every picture is one hand's, and
puts it in an art pack with its numbers (`figures.json`).

  python3 cut.py figure <picture> <key> [height]   # figures/<key>
  python3 cut.py portrait <picture> <key>          # portraits/<key>, 512 across
  python3 cut.py scene <picture> <path>            # ui/<path>, 1920 by 1080

Add --flip for a figure that faces left: every one of ours faces right.

`key` is the figure's (`heroes/maren/base`). `height` is in canvas units (a
person stands about 390 tall); without one, the figure it replaces gives it.
MATTE is the cutting model: BiRefNet (MIT), as ONNX.
"""
import json
import os
import pathlib
import sys

import cv2
import numpy as np

import brush

ROOT = pathlib.Path(__file__).resolve().parents[3]
PACK = ROOT / "art" / "packs" / "painted"
OLD = ROOT / "art" / "packs" / "riftkit"
MATTE = os.environ.get("MATTE", "/home/claude/models/birefnet/model.onnx")
UNIT = 2.0  # pixels to a canvas unit
_matte = None


def load(path):
    return cv2.cvtColor(cv2.imread(str(path)), cv2.COLOR_BGR2RGB).astype(np.float32) / 255


def matte(picture):
    """How much of each pixel is the figure's, 0 to 1."""
    global _matte
    import onnxruntime
    if _matte is None:
        _matte = onnxruntime.InferenceSession(MATTE, providers=["CPUExecutionProvider"])
    small = cv2.resize(picture, (1024, 1024), interpolation=cv2.INTER_AREA)
    small = (small - (0.485, 0.456, 0.406)) / (0.229, 0.224, 0.225)
    out = _matte.run(None, {_matte.get_inputs()[0].name: small.transpose(2, 0, 1)[None].astype(np.float32)})[-1][0, 0]
    if out.min() < 0 or out.max() > 1:
        out = 1 / (1 + np.exp(-out))
    return cv2.resize(out, (picture.shape[1], picture.shape[0]), interpolation=cv2.INTER_LINEAR)


def lift(picture):
    """The figure alone: its own colors to the edge, none of the backdrop's."""
    a = np.clip((matte(picture) - 0.06) / 0.88, 0, 1)
    out = (a < 0.02).astype(np.float32)
    behind = cv2.GaussianBlur(picture * out[..., None], (0, 0), 24) / np.maximum(cv2.GaussianBlur(out, (0, 0), 24), 1e-3)[..., None]
    own = np.clip((picture - behind * (1 - a[..., None])) / np.maximum(a[..., None], 0.12), 0, 1)
    # Where it's nearly all backdrop, take the color of the paint beside it.
    solid = (a > 0.9).astype(np.float32)
    near = cv2.GaussianBlur(picture * solid[..., None], (0, 0), 3) / np.maximum(cv2.GaussianBlur(solid, (0, 0), 3), 1e-4)[..., None]
    k = np.clip((a - 0.35) / 0.5, 0, 1)[..., None]
    return np.clip(own * k + near * (1 - k), 0, 1), a


def finish(picture, alpha=None, seed=1, much=0.55, sizes=(26, 13, 7)):
    """Our brush over a picture: `much` of what shows is its strokes."""
    if alpha is None:
        over = brush.paint(picture, sizes=sizes, seed=seed)
        return np.clip(picture * (1 - much) + over * much, 0, 1), None
    over, cover = brush.paint(picture, sizes=sizes, seed=seed, alpha=alpha)
    # A few strokes run just past the figure's edge, and no further.
    past = np.clip((cover - 0.5) / 0.35, 0, 1) * cv2.GaussianBlur(cv2.dilate((alpha > 0.5).astype(np.float32), np.ones((9, 9), np.uint8)), (0, 0), 1.5)
    cover = np.maximum(alpha, past * 0.85)
    return np.clip(picture * (1 - much) + over * much, 0, 1), np.clip(cover, 0, 1)


def grade(picture, contrast=1.06, warm=0.02):
    """The same light for every picture: warm lights, brown darks."""
    y = picture.mean(2, keepdims=True)
    toned = (picture - 0.45) * contrast + 0.45
    return np.clip(toned + np.array([warm, 0.0, -warm]) * (0.4 + y), 0, 1)


def figure(source, key, height=None, much=0.55, flip=False):
    picture = load(source)
    picture, alpha = lift(picture[:, ::-1].copy() if flip else picture)
    alpha[alpha < 0.03] = 0
    # Bits of paint that aren't joined to it go.
    n, marks, stats, _ = cv2.connectedComponentsWithStats((alpha > 0.2).astype(np.uint8))
    big = stats[1:, 4].max()
    keep = np.isin(marks, [i for i in range(1, n) if stats[i, 4] > big * 0.004])
    alpha = alpha * cv2.dilate(keep.astype(np.uint8), np.ones((5, 5), np.uint8))
    picture, alpha = finish(grade(picture), alpha, much=much)
    ys, xs = np.nonzero(alpha > 0.08)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    was = json.loads((OLD / "figures" / "figures.json").read_text()).get(key, {})
    tall = height or (was["bounds"][3] - 12 if was else 390)
    k = tall * UNIT / (y1 - y0)
    pad = 6
    crop = np.dstack([picture * alpha[..., None], alpha])[y0:y1, x0:x1]
    crop = cv2.resize(crop, None, fx=k, fy=k, interpolation=cv2.INTER_AREA if k < 1 else cv2.INTER_CUBIC)
    crop = cv2.copyMakeBorder(crop, pad, pad, pad, pad, cv2.BORDER_CONSTANT)
    crop = np.clip(crop, 0, 1)
    color = np.where(crop[..., 3:] > 0.004, crop[..., :3] / np.maximum(crop[..., 3:], 0.004), 0)
    H, W = crop.shape[:2]
    solid = crop[..., 3] > 0.5
    low = solid[int(H * 0.9):]  # the feet: what stands in its lowest tenth
    feet_x = float(np.nonzero(low.any(0))[0].mean()) if low.any() else W / 2
    top = solid[: int(H * 0.3)]
    head_x = float(np.nonzero(top.any(0))[0].mean())
    to = PACK / "figures" / (key + ".webp")
    to.parent.mkdir(parents=True, exist_ok=True)
    out = (np.dstack([color[..., ::-1], crop[..., 3]]).clip(0, 1) * 255).round().astype(np.uint8)
    cv2.imwrite(str(to), out, [cv2.IMWRITE_WEBP_QUALITY, 92])
    sheet = PACK / "figures" / "figures.json"
    numbers = json.loads(sheet.read_text()) if sheet.exists() else {}
    r = lambda v: round(v / UNIT, 1)
    entry = {"canvas": [r(W), r(H)], "feet": [r(feet_x), r(H - pad - 4)], "bounds": [r(pad), r(pad), r(W - 2 * pad), r(H - 2 * pad)], "head": [r(head_x), r(pad) - 8]}
    if "muzzle" in was:
        off = [was["muzzle"][i] - was["feet"][i] for i in (0, 1)]
        entry["muzzle"] = [round(entry["feet"][i] + off[i], 1) for i in (0, 1)]
    numbers[key] = entry
    sheet.write_text(json.dumps(dict(sorted(numbers.items())), indent="\t") + "\n")
    print(key, entry, out.shape)


def portrait(source, key, flip=False, much=0.5):
    """Head and shoulders, lifted off its backdrop: the game lays it on a card."""
    picture = load(source)
    picture, alpha = lift(picture[:, ::-1].copy() if flip else picture)
    picture, alpha = finish(grade(picture), alpha, much=much, sizes=(30, 15, 8))
    crop = cv2.resize(np.dstack([picture * alpha[..., None], alpha]), (512, 512), interpolation=cv2.INTER_AREA).clip(0, 1)
    color = np.where(crop[..., 3:] > 0.004, crop[..., :3] / np.maximum(crop[..., 3:], 0.004), 0)
    to = PACK / "portraits" / (key + ".webp")
    to.parent.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(to), (np.dstack([color[..., ::-1], crop[..., 3]]).clip(0, 1) * 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92])
    print("portrait", key)


def ground(source, path, size=1024, much=0.6):
    """Ground that repeats: its edges are blended into its far sides, and its
    big lights and darks evened out, so the repeat doesn't show."""
    picture = cv2.resize(load(source), (size, size), interpolation=cv2.INTER_CUBIC).clip(0, 1)
    mean = picture.mean((0, 1))
    picture = np.clip(picture - cv2.GaussianBlur(picture, (0, 0), size / 7) + mean, 0, 1)
    picture = np.clip(mean + (picture - mean) * 0.75, 0, 1)
    for axis in (0, 1):
        other = np.roll(picture, size // 2, axis)
        at = np.abs(np.linspace(-1, 1, size))
        k = np.clip((at - 0.55) / 0.35, 0, 1)
        k = (k * k * (3 - 2 * k)).reshape((-1, 1, 1) if axis == 0 else (1, -1, 1))
        picture = picture * (1 - k) + other * k
    over = np.tile(picture, (3, 3, 1))[size // 2: size // 2 + 2 * size, size // 2: size // 2 + 2 * size]
    over, _ = finish(over, much=much, sizes=(60, 28, 14))
    picture = over[size // 2: size // 2 + size, size // 2: size // 2 + size]
    to = PACK / "ui" / (path + ".webp")
    to.parent.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(to), (np.clip(picture, 0, 1)[..., ::-1] * 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 90])
    print("ground", path)


def thing(source, path, flip=False, much=0.5):
    """Something that stands in a scene (a keeper, a rock), at the size of the
    picture it replaces."""
    picture = load(source)
    picture, alpha = lift(picture[:, ::-1].copy() if flip else picture)
    picture, alpha = finish(grade(picture), alpha, much=much)
    ys, xs = np.nonzero(alpha > 0.08)
    crop = np.dstack([picture * alpha[..., None], alpha])[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    was = OLD / "ui" / (path + ".webp")
    old = cv2.imread(str(was), cv2.IMREAD_UNCHANGED) if was.exists() else None
    if old is not None:
        # The same width and the same foot, on the same canvas.
        solid = np.nonzero(old[..., 3] > 20)
        left, right, low = solid[1].min(), solid[1].max(), solid[0].max()
        k = min((right - left) / crop.shape[1], (low - 2) / crop.shape[0])
        crop = cv2.resize(crop, None, fx=k, fy=k, interpolation=cv2.INTER_AREA)
        sheet = np.zeros(old.shape[:2] + (4,), np.float32)
        x = int((left + right - crop.shape[1]) / 2)
        y = low - crop.shape[0]
        sheet[y:y + crop.shape[0], x:x + crop.shape[1]] = crop
        crop = sheet
    crop = np.clip(crop, 0, 1)
    color = np.where(crop[..., 3:] > 0.004, crop[..., :3] / np.maximum(crop[..., 3:], 0.004), 0)
    to = PACK / "ui" / (path + ".webp")
    to.parent.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(to), (np.dstack([color[..., ::-1], crop[..., 3]]).clip(0, 1) * 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92])
    print("thing", path)


def scene(source, path, size=(1920, 1080), much=0.6):
    picture = load(source)
    h, w = picture.shape[:2]
    k = max(size[0] / w, size[1] / h)
    picture = cv2.resize(picture, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC)
    y, x = (picture.shape[0] - size[1]) // 2, (picture.shape[1] - size[0]) // 2
    picture = np.clip(picture[y:y + size[1], x:x + size[0]], 0, 1)
    picture, _ = finish(grade(picture), much=much, sizes=(44, 20, 10))
    to = PACK / "ui" / (path + ".webp")
    to.parent.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(to), (picture[..., ::-1] * 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 90])
    print(path)


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if a != "--flip"]
    turned = "--flip" in sys.argv
    if args[0] == "figure":
        figure(args[1], args[2], float(args[3]) if len(args) > 3 else None, flip=turned)
    elif args[0] == "portrait":
        portrait(args[1], args[2], flip=turned)
    else:
        scene(args[1], args[2])
