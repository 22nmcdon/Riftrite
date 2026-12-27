#!/usr/bin/env python3
"""Turns painted pictures into the game's: lifts a figure off its plain
backdrop, breaks it into slabs with the palette knife (knife.py) so it's
painted the way the rocks behind it are, and puts it in an art pack with its numbers (`figures.json`).

  python3 cut.py figure <picture> <key> [height]   # figures/<key>
  python3 cut.py portrait <picture> <key>          # portraits/<key>, 512 across
  python3 cut.py bust <key>                        # an enemy's portrait, from its figure
  python3 cut.py scene <picture> <path>            # ui/<path>, 1920 by 1080
  python3 cut.py rub <picture> <x0> <y0> <x1> <y1>  # paint a signature out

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

import knife

ROOT = pathlib.Path(__file__).resolve().parents[3]
PACK = ROOT / "art" / "packs" / "painted"
OLD = ROOT / "art" / "packs" / "riftkit"
MATTE = os.environ.get("MATTE", "/home/claude/models/birefnet/model.onnx")
UNIT = 2.0  # pixels to a canvas unit
_matte = None


def load(path):
    return cv2.cvtColor(cv2.imread(str(path)), cv2.COLOR_BGR2RGB).astype(np.float32) / 255


def full(picture, long):
    """The knife's sizes are for a picture `long` pixels the long way; the model
    paints smaller, since the knife leaves none of the difference."""
    k = long / max(picture.shape[:2])
    return cv2.resize(picture, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC).clip(0, 1) if k > 1.01 else picture


def rub_out(path, box):
    """Paints over what the model shouldn't have written (a signature), in
    the raw picture itself: `box` is its left, top, right, and bottom."""
    picture = cv2.imread(str(path))
    x0, y0, x1, y1 = box
    mask = np.zeros(picture.shape[:2], np.uint8)
    mask[y0:y1, x0:x1] = 255
    cv2.imwrite(str(path), cv2.inpaint(picture, mask, 9, cv2.INPAINT_TELEA))


def matte(picture):
    """How much of each pixel is the figure's, 0 to 1."""
    global _matte
    import onnxruntime
    if _matte is None:
        how = onnxruntime.SessionOptions()
        # Give its memory back after each picture: it takes 5 GB for one.
        how.enable_cpu_mem_arena = False
        how.enable_mem_pattern = False
        _matte = onnxruntime.InferenceSession(MATTE, how, providers=["CPUExecutionProvider"])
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


def grade(picture, contrast=1.06, warm=0.02):
    """The same light for every picture: warm lights, brown darks."""
    y = picture.mean(2, keepdims=True)
    toned = (picture - 0.45) * contrast + 0.45
    # White cloth isn't a lamp: the brightest paint comes down a little.
    toned = toned * (1 - 0.34 * np.clip((y - 0.60) / 0.40, 0, 1) * np.clip(1 - np.ptp(picture, axis=2)[..., None] * 3, 0, 1))
    return np.clip(toned + np.array([warm, 0.0, -warm]) * (0.4 + y), 0, 1)


def _head(alpha):
    """Where the head is, more or less: the narrowest drags go there, or a
    figure is only its clothes."""
    h, w = alpha.shape
    ys, xs = np.nonzero((alpha > 0.5).any(1))[0], np.nonzero((alpha > 0.5).any(0))[0]
    top, tall = ys.min(), np.ptp(ys) + 1
    long = np.ptp(xs) + 1
    if long > tall:  # on four legs, facing right
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        return np.exp(-(((xx - xs.max() + long * 0.13) / (long * 0.16)) ** 2 + ((yy - top - tall * 0.35) / (tall * 0.35)) ** 2))
    across = np.nonzero((alpha[top:top + max(tall // 5, 1)] > 0.5).any(0))[0].mean()
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    return np.exp(-(((xx - across) / (tall * 0.15)) ** 2 + ((yy - top - tall * 0.12) / (tall * 0.13)) ** 2))


def figure(source, key, height=None, flip=False, glow=0.0):
    whole = full(load(source), 896)
    whole = whole[:, ::-1].copy() if flip else whole
    picture, alpha = lift(whole)
    alpha[alpha < 0.03] = 0
    # Bits of paint that aren't joined to it go.
    # So do threads of it: a bowstring, a drip, a stray scratch.
    solid = cv2.morphologyEx((alpha > 0.35).astype(np.uint8), cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7)))
    alpha = alpha * cv2.GaussianBlur(cv2.dilate(solid, np.ones((5, 5), np.uint8)).astype(np.float32), (0, 0), 1)
    n, marks, stats, _ = cv2.connectedComponentsWithStats((alpha > 0.2).astype(np.uint8))
    big = stats[1:, 4].max()
    keep = np.isin(marks, [i for i in range(1, n) if stats[i, 4] > big * 0.004])
    alpha = alpha * cv2.dilate(keep.astype(np.uint8), np.ones((5, 5), np.uint8))
    if glow:
        # The light behind it is part of it: whatever isn't the grey it stands on.
        color = cv2.GaussianBlur(np.ptp(whole, axis=2), (0, 0), 2)
        strong = color > 0.16
        # A pale light only counts above the ground, where its shadow is as pale.
        strong[:int(strong.shape[0] * 0.7)] |= color[:int(strong.shape[0] * 0.7)] > glow
        light = cv2.morphologyEx(strong.astype(np.uint8), cv2.MORPH_OPEN, np.ones((9, 9), np.uint8))
        light = cv2.erode(light, np.ones((5, 5), np.uint8))  # not the grey at its rim
        light = cv2.GaussianBlur(light.astype(np.float32), (0, 0), 1.5)
        picture = np.where((light > alpha)[..., None], whole, picture)
        alpha = np.maximum(alpha, light)
    tall_one = (height or 0) >= 600
    picture, alpha = knife.paint(grade(picture), alpha, sizes=(36, 20, 11, 7) if tall_one else (44, 24, 13, 9), fine=_head(alpha))
    ys, xs = np.nonzero(alpha > 0.2)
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
    entry = {"canvas": [r(W), r(H)], "feet": [r(feet_x), r(H - pad - 4)], "bounds": [r(pad), r(pad), r(W - 2 * pad), r(H - 2 * pad)], "head": [r(head_x), r(pad) - 3]}
    if "muzzle" in was:
        off = [was["muzzle"][i] - was["feet"][i] for i in (0, 1)]
        entry["muzzle"] = [round(entry["feet"][i] + off[i], 1) for i in (0, 1)]
    numbers[key] = entry
    sheet.write_text(json.dumps(dict(sorted(numbers.items())), indent="\t") + "\n")
    print(key, entry, out.shape)


def portrait(source, key, flip=False):
    """Head and shoulders, lifted off its backdrop: the game lays it on a card."""
    picture = full(load(source), 576)
    picture, alpha = lift(picture[:, ::-1].copy() if flip else picture)
    # Narrower drags where the face is, or there's nobody there.
    h, w = alpha.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    face = np.exp(-(((xx / w - 0.55) / 0.20) ** 2 + ((yy / h - 0.38) / 0.22) ** 2))
    picture, alpha = knife.paint(grade(picture), alpha, sizes=(62, 33, 18, 13), fine=face)
    crop = cv2.resize(np.dstack([picture * alpha[..., None], alpha]), (512, 512), interpolation=cv2.INTER_AREA).clip(0, 1)
    color = np.where(crop[..., 3:] > 0.004, crop[..., :3] / np.maximum(crop[..., 3:], 0.004), 0)
    to = PACK / "portraits" / (key + ".webp")
    to.parent.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(to), (np.dstack([color[..., ::-1], crop[..., 3]]).clip(0, 1) * 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92])
    print("portrait", key)


def bust(key):
    """An enemy's portrait: its own figure's head and shoulders, cut from the
    pack. It faces right, so its head is at the top, or the right of a beast."""
    whole = cv2.imread(str(PACK / "figures" / (key + ".webp")), cv2.IMREAD_UNCHANGED)
    h, w = whole.shape[:2]
    side = int(max(h * 0.62, min(h, w * 0.46)))
    solid = whole[..., 3] > 128
    if w > h * 1.15:
        x0, y0 = w - side + int(side * 0.06), 0
    else:
        # Round the middle of what's in its top quarter.
        middle = np.nonzero(solid[: h // 4].any(0))[0].mean()
        x0, y0 = int(middle - side / 2), 0
    y0 -= int(side * 0.05)
    sheet = np.zeros((h + 2 * side, w + 2 * side, 4), np.uint8)
    sheet[side:side + h, side:side + w] = whole
    crop = sheet[side + y0:2 * side + y0, side + x0:2 * side + x0]
    to = PACK / "portraits" / (key + ".webp")
    to.parent.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(to), cv2.resize(crop, (512, 512), interpolation=cv2.INTER_CUBIC), [cv2.IMWRITE_WEBP_QUALITY, 92])
    print("bust", key)


def thing(source, path, flip=False):
    """Something that stands in a scene (a keeper, a rock), at the size of the
    picture it replaces."""
    picture = load(source)
    picture, alpha = lift(picture[:, ::-1].copy() if flip else picture)
    picture, alpha = knife.paint(grade(picture), alpha, sizes=(40, 22, 12, 8), fine=_head(alpha))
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


def scene(source, path, size=(1920, 1080), much=0.55):
    picture = load(source)
    h, w = picture.shape[:2]
    k = max(size[0] / w, size[1] / h)
    picture = cv2.resize(picture, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC)
    y, x = (picture.shape[0] - size[1]) // 2, (picture.shape[1] - size[0]) // 2
    picture = np.clip(picture[y:y + size[1], x:x + size[0]], 0, 1)
    picture = grade(picture, 1.16)
    over, _ = knife.paint(picture, np.ones(picture.shape[:2], np.float32), sizes=(64, 34, 18, 10))
    picture = np.clip(picture * (1 - much) + over * much, 0, 1)
    to = PACK / "ui" / (path + ".webp")
    to.parent.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(to), (picture[..., ::-1] * 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 90])
    print(path)


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if a != "--flip"]
    turned = "--flip" in sys.argv
    if args[0] == "figure":
        figure(args[1], args[2], float(args[3]) if len(args) > 3 else None, flip=turned)
    elif args[0] == "rub":
        rub_out(args[1], [int(a) for a in args[2:6]])
    elif args[0] == "portrait":
        portrait(args[1], args[2], flip=turned)
    elif args[0] == "bust":
        bust(args[1])
    else:
        scene(args[1], args[2])
