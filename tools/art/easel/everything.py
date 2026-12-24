#!/usr/bin/env python3
"""Every picture of the game, in the painted look: which to make, in what
words, at what size, and where each goes in the pack.

  python3 everything.py list [start of a name...]          # what's made, what's left
  python3 everything.py paint <raw folder> [start of a name...]
  python3 everything.py finish <raw folder> [start of a name...]

`paint` leaves the model's own pictures in the raw folder, and skips what's
there; `finish` cuts, brushes, and puts them in `art/packs/painted/`. To do
one again, delete its raw picture and give it a new seed in SEEDS.
"""
import pathlib
import sys

import cast
import recipe
import settings

PACK = pathlib.Path(__file__).resolve().parents[3] / "art" / "packs" / "painted"
SIZES = {"FIGURE": (640, 896), "CREATURE": (896, 704), "PORTRAIT": (576, 576), "SCENE": (1344, 768), "ICON": (512, 512), "PROP": (576, 576)}
WIDE = {"enemies/heart_of_the_rift", "enemies/mournwater"}
# A picture that came out wrong gets another try with its own number.
SEEDS = {"ui/arena/backdrop": 5, "ui/backgrounds/title": 11}
# Came out facing left.
TURNED = set()


def jobs():
    out = []

    def add(name, kind, words):
        wide, tall = SIZES[kind]
        out.append({"name": name, "kind": kind, "wide": wide, "tall": tall, "seed": SEEDS.get(name, 3), "prompt": words})

    for key, (kind, look, act) in cast.figures().items():
        light = (" " + recipe.ACTS[act]) if act else ""
        add("figures/" + key, kind, recipe.prompt(kind, look + light))
        if key.startswith("heroes/") and key not in cast.BEASTS:
            hero, form = key.split("/")[1:]
            face = cast.WHO[hero][1]
            look = face + "." if form == "base" else "%s, as they are now: %s" % (face, cast.FORMS[hero][form])
        add("portraits/" + key, "PORTRAIT", recipe.prompt("PORTRAIT", look + light))
    for path, (act, words) in settings.SCENES.items():
        add("ui/" + path, "SCENE", recipe.prompt("SCENE", words + " " + recipe.ACTS[act]))
    for path, words in settings.KEEPERS.items():
        add("ui/" + path, "FIGURE", recipe.prompt("FIGURE", words))
    for id_, words in settings.PROPS.items():
        for act, stone in settings.STONES.items():
            name = "ui/arena/props/%s%s" % (id_, "" if act == 1 else "_act%d" % act)
            add(name, "PROP", recipe.prompt("ICON", words + ". " + stone).replace("near-black umber backdrop", "pale grey backdrop"))
    return out


def chosen(starts):
    """The pictures whose names start so, in the order the starts are given; a
    start that ends in $ is a whole name."""
    every = jobs()
    if not starts:
        return every
    out = []
    for s in starts:
        out += [j for j in every if (j["name"] == s[:-1] if s.endswith("$") else j["name"].startswith(s)) and j not in out]
    return out


def finished(job):
    return (PACK / (job["name"] + ".webp")).exists()


def finish(job, raw):
    import cut
    kind, name = job["kind"], job["name"]
    source, turned = raw / (name + ".png"), name in TURNED
    if name.startswith("figures/"):
        cut.figure(source, name.removeprefix("figures/"), flip=turned)
    elif kind == "PORTRAIT":
        cut.portrait(source, name.removeprefix("portraits/"), flip=turned)
    elif kind in ("PROP", "FIGURE"):
        cut.thing(source, name.removeprefix("ui/"), flip=turned)
    else:
        cut.scene(source, name.removeprefix("ui/"))


def main():
    what, rest = sys.argv[1], sys.argv[2:]
    if what == "list":
        mine = chosen(rest)
        print("%d of %d in the pack" % (sum(map(finished, mine)), len(mine)))
        print("\n".join(j["name"] for j in mine if not finished(j)))
        return
    raw = pathlib.Path(rest[0])
    mine = chosen(rest[1:])
    if what == "paint":
        import model
        model.read([j for j in mine if not (raw / (j["name"] + ".png")).exists()], raw / ".words")
        model.paint(mine, raw)
    else:
        for job in mine:
            if (raw / (job["name"] + ".png")).exists() and not finished(job):
                finish(job, raw)


if __name__ == "__main__":
    main()
