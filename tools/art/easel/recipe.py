"""The words every picture shares, so they all come out as one painter's.
`prompt(kind, what)`: what's in the picture first, then where the light is,
then the hand it's painted in. The model reads the first words hardest."""

HAND = ("Loose expressive oil painting, {form} half dissolved into abstraction: huge confident bristle and palette-knife strokes, "
        "thick impasto lights, raw scraped darks, almost no small detail, {edges}. "
        "Like an unfinished gallery study by a figurative expressionist. Muted umber, bone and ash with one strong accent color.")

FIGURE = ("Full body view of {what} Whole figure visible from {ends}, centered, facing right, on a plain empty flat pale grey backdrop with nothing else in it, "
          "no cast shadow. Strong warm coral and ivory rim light from behind on the right, deep shadow toward the viewer. "
          + HAND.format(form="a semi-realistic figure", edges="face only suggested by a few planes of light, clothing breaking apart into streaks and drips of paint at the hem and edges"))
CREATURE = ("Full body side view of {what} Whole creature visible from {ends}, centered, facing right, on a plain empty flat pale grey backdrop with nothing else in it, "
            "no cast shadow. Strong warm coral and ivory rim light from behind on the right, deep shadow toward the viewer. "
            + HAND.format(form="a semi-realistic creature", edges="hide and limbs only suggested by a few planes of light, its outline breaking apart into streaks and drips of paint"))
PORTRAIT = ("Head and shoulders portrait of {what} Three-quarter view facing right, close, on a plain empty flat dark umber backdrop. "
            "Strong warm coral and ivory rim light from behind on the right, the near side of the face in deep shadow. "
            + HAND.format(form="a semi-realistic portrait", edges="the shoulders breaking apart into streaks of paint"))
SCENE = ("{what} "
         + HAND.format(form="a semi-realistic landscape", edges="rocks and figures only suggested, clouds breaking into streaks and drips of paint"))
GROUND = ("{what} Seen straight from above, flat even light, the same all over, no objects, no border, low contrast. "
          "Loose abstract oil painting, broad quiet palette-knife and bristle strokes in close dark tones.")
ICON = ("A single {what} Centered, large, filling the picture, on a plain empty flat near-black umber backdrop with nothing else in it. "
        "Lit by warm ivory light from the upper right. "
        + HAND.format(form="a semi-realistic still life", edges="its edges breaking apart into a few strokes"))

# Each act's own light and earth, said in its scenes and on its creatures.
ACTS = {
    1: "Colors: umber and black earth, a sky of rust and ash, the tear molten ivory and coral.",
    2: "Colors: drowned moss and verdigris, wet black stone, a pale bone fog, the tear a cold milky green.",
    3: "Colors: bruise violet and charcoal, burnt wine, the tear white hot with a rim of magenta.",
}


def prompt(kind, what, ends=None):
    ends = ends or {"FIGURE": "head to boots", "CREATURE": "nose to tail"}.get(kind, "")
    return globals()[kind].format(what=what, ends=ends)
