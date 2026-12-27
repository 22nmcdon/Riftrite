#!/usr/bin/env python3
"""Paints pictures from words with an open image model on this machine's
processor: FLUX.2 [klein] 4B (Black Forest Labs, Apache 2.0).

  python3 model.py <jobs.json> <folder>

A job is {"name", "prompt", "wide", "tall", "seed", "refs"}; `refs` are
pictures to work from. The words are read first, all of them, and the reader
is let go before the painter loads: the two don't fit in 16 GB together.
What's read is kept (`<folder>/.words/`), and a picture that's there isn't
painted again.

MODEL names the folder the model was downloaded to.
"""
import gc
import hashlib
import json
import os
import pathlib
import sys
import time

import torch
from diffusers import Flux2KleinPipeline

MODEL = os.environ.get("MODEL", "/home/claude/models/klein")
STEPS = 4


def key(words):
    return hashlib.sha1(words.encode()).hexdigest()[:16]


@torch.inference_mode()
def read(jobs, kept):
    """Every prompt not read yet, turned into what the painter takes."""
    new = sorted({j["prompt"] for j in jobs if not (kept / (key(j["prompt"]) + ".pt")).exists()})
    if not new:
        return
    kept.mkdir(parents=True, exist_ok=True)
    pipe = Flux2KleinPipeline.from_pretrained(MODEL, transformer=None, vae=None, torch_dtype=torch.bfloat16)
    for words in new:
        t = time.time()
        found = pipe.encode_prompt(prompt=words, device="cpu", num_images_per_prompt=1)[0]
        torch.save(found.clone(), kept / (key(words) + ".pt"))
        print("read %.1fs: %s" % (time.time() - t, words[:60]), flush=True)
    del pipe
    gc.collect()


@torch.inference_mode()
def paint(jobs, to):
    from PIL import Image
    left = [j for j in jobs if not (to / (j["name"] + ".png")).exists()]
    if not left:
        return
    pipe = Flux2KleinPipeline.from_pretrained(MODEL, text_encoder=None, tokenizer=None, torch_dtype=torch.bfloat16)
    pipe.set_progress_bar_config(disable=True)
    for j in left:
        t = time.time()
        refs = [Image.open(r).convert("RGB") for r in j.get("refs", [])]
        # Half size is plenty to take a hand from, and twice as fast; a face needs less.
        small = [672 if r.width > 700 else 400 for r in refs]
        refs = [r.resize((w, round(w * r.height / r.width / 16) * 16), Image.LANCZOS) for w, r in zip(small, refs)]
        words = torch.load(to / ".words" / (key(j["prompt"]) + ".pt"))
        made = pipe(image=refs or None, prompt_embeds=words, width=j.get("wide", 768), height=j.get("tall", 1024), num_inference_steps=j.get("steps", STEPS),
                    generator=torch.Generator("cpu").manual_seed(j.get("seed", 1))).images[0]
        path = to / (j["name"] + ".png")
        path.parent.mkdir(parents=True, exist_ok=True)
        made.save(path)
        print("painted %.1fs: %s" % (time.time() - t, j["name"]), flush=True)


def main():
    jobs = json.loads(pathlib.Path(sys.argv[1]).read_text())
    to = pathlib.Path(sys.argv[2])
    read(jobs, to / ".words")
    paint(jobs, to)


if __name__ == "__main__":
    main()
