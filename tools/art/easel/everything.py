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
SIZES = {"FIGURE": (640, 896), "MONSTER": (640, 896), "CREATURE": (896, 704), "CRAWLER": (896, 704), "PORTRAIT": (448, 448), "SCENE": (1344, 768), "ICON": (512, 512), "PROP": (576, 576)}
WIDE = {"enemies/heart_of_the_rift", "enemies/mournwater"}
# A picture that came out wrong gets another try with its own number.
SEEDS = {"portraits/heroes/hob/base": 4, "ui/arena/backdrop": 5, "ui/backgrounds/title": 11}
# The light behind them is theirs: it's cut out with them.
GLOWS = {"figures/enemies/old_mother_ash"}
# Forms painted from their own words, before the rest were painted after their portraits.
OWN = {"heroes/%s" % f for f in ("brannoc/hearthwall", "brannoc/ironbrand", "brannoc/last_watch", "maren/deadeye", "maren/trapper", "maren/volley",
                                  "vell/lanternbearer", "vell/wardweaver", "vell/vigil_keeper")}
# Came out facing left.
TURNED = set()
# The scenes the others are painted after, and the title.
FIRST = {"backgrounds/title", "arena/backdrop", "arena/backdrop_act2", "arena/backdrop_act3"}


def jobs():
    out = []

    def add(name, kind, words):
        wide, tall = SIZES[kind]
        out.append({"name": name, "kind": kind, "wide": wide, "tall": tall, "seed": SEEDS.get(name, 3), "prompt": words})

    for key, (kind, look, act) in cast.figures().items():
        light = (" " + recipe.EARTH[act]) if act else ""
        _, hero, form = (key + "/").split("/")[:3] if key.startswith("heroes/") else ("", "", "base")
        if form != "base" and key not in OWN:
            which = list(cast.FORMS[hero]).index(form)
            words = "%s, %s%s" % (cast.WHO[hero][0], "larger than life, " if which > 3 else "", cast.FORMS[hero][form])
            add("figures/" + key, "FIGURE", recipe.prompt("WHOLE", words))
            if hero == "hob":
                out[-1]["prompt"] = out[-1]["prompt"].replace("a grown adult with a small head on a long body", "short, with a big head")
            out[-1]["seed"] = SEEDS.get(out[-1]["name"], 3 + which)  # or they all stand alike
            out[-1]["refs"] = ["portraits/%s.png" % key]
        else:
            add("figures/" + key, kind, recipe.prompt(kind, look + light))
        if key.startswith("enemies/"):
            continue  # its portrait is cut from its figure
        if key.startswith("heroes/") and key not in cast.BEASTS:
            hero, form = key.split("/")[1:]
            face = cast.WHO[hero][1]
            if form != "base":
                add("portraits/" + key, "PORTRAIT", recipe.prompt("CHANGED", "%s, now %s" % (face, cast.FORMS[hero][form])))
                out[-1]["refs"] = ["portraits/heroes/%s/base.png" % hero]
                continue
            look = face + "."
        add("portraits/" + key, "PORTRAIT", recipe.prompt("PORTRAIT", look + light))
    for path, (act, words) in settings.SCENES.items():
        if path in FIRST:
            add("ui/" + path, "SCENE", recipe.prompt("SCENE", words + " " + recipe.ACTS[act]))
        else:
            # Everywhere else is painted after its act's backdrop.
            add("ui/" + path, "SCENE", recipe.prompt("AFTER", words))
            out[-1]["refs"] = ["ui/arena/backdrop%s.png" % ("" if act == 1 else "_act%d" % act)]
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
        cut.figure(source, name.removeprefix("figures/"), height=cast.HEIGHTS.get(name.removeprefix("figures/")), flip=turned, glow=name in GLOWS)
        if name.startswith("figures/enemies/"):
            cut.bust(name.removeprefix("figures/"))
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
        for job in mine:
            job["refs"] = [str(raw / r) for r in job.get("refs", [])]
        model.read([j for j in mine if not (raw / (j["name"] + ".png")).exists()], raw / ".words")
        model.paint(mine, raw)
    else:
        for job in mine:
            if (raw / (job["name"] + ".png")).exists() and not finished(job):
                finish(job, raw)


if __name__ == "__main__":
    main()
