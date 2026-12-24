#!/usr/bin/env python3
"""Makes the status icons (art/ui/statuses/<id>.svg) from game-icons.net's
icons: each one white, with a dark line round it, so the arena can tint it its
status's reserved color.

  git clone --depth 1 https://github.com/game-icons/icons <folder>
  python3 scenes/status_icons.py <folder>

A status without its own file uses its kind's (`boost.svg`, `marked.svg`).
"""
import pathlib
import re
import sys

TO = pathlib.Path(__file__).resolve().parents[4] / "art" / "ui" / "statuses"
ICONS = {
    # Damage over time.
    "burn": "carl-olsen/flame", "poison": "lorc/poison-bottle", "bleed": "skoll/blood", "sunder": "lorc/cracked-shield",
    "briar_torn": "lorc/thorny-vine", "damage_over_time": "lorc/bleeding-wound",
    # Kinds.
    "root": "lorc/manacles", "stun": "skoll/knockout", "slow": "lorc/snail", "taunt": "lorc/shouting",
    "silence": "delapouite/silenced", "marked": "delapouite/crosshair", "undying": "sbed/death-skull",
    "engaged": "lorc/crossed-swords", "stealth": "lorc/domino-mask", "warded": "sbed/shield",
    "grounded": "lorc/feathered-wing", "confused": "lorc/star-swirl", "controlled": "lorc/puppet",
    "boost": "delapouite/upgrade", "weakened": "delapouite/armor-downgrade",
    # Statuses that aren't their kind's usual thing.
    "bounty": "delapouite/coins", "brand": "lorc/small-fire", "viper_bitten": "lorc/droplets", "garroted": "lorc/chained-heart",
}
SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="-26 -26 564 564" width="128" height="128">
<!-- {name}, by {author}, game-icons.net, CC BY 3.0 (changed: recolored and outlined) -->
{line}
{face}
</svg>
"""


def main():
    source = pathlib.Path(sys.argv[1])
    TO.mkdir(parents=True, exist_ok=True)
    for status, icon in ICONS.items():
        text = (source / (icon + ".svg")).read_text()
        paths = [d for d in re.findall(r'<path[^>]* ?d="([^"]+)"', text) if d.replace(" ", "") not in ("M0 0h512v512H0z".replace(" ", ""),)]
        assert paths, icon
        line = "".join('<path fill="#0c0a1a" stroke="#0c0a1a" stroke-width="44" stroke-linejoin="round" d="%s"/>' % d for d in paths)
        face = "".join('<path fill="#ffffff" d="%s"/>' % d for d in paths)
        author, name = icon.split("/")
        (TO / (status + ".svg")).write_text(SVG.format(name=name, author=author.title(), line=line, face=face))
    print(len(ICONS), "icons")


if __name__ == "__main__":
    main()
