"""The words every picture shares, so they all come out as one painter's.
`prompt(kind, what)`: what's in the picture first, then where the light is,
then the hand it's painted in. The model reads the first words hardest."""

HAND = ("Loose expressive oil painting, {form} half dissolved into abstraction: huge confident bristle and palette-knife strokes, "
        "thick impasto lights, raw scraped darks, almost no small detail, {edges}. "
        "Like an unfinished gallery study by a figurative expressionist. Muted umber, bone and ash with one strong accent color. Unsigned.")
# Figures come out smoother than scenes, so theirs is said harder, and first;
# then the palette knife (knife.py) takes the last of the detail off them.
KNIFED = ("A {thing} painted the way one paints rocks: broad flat palette-knife slabs, dragged dry bristle marks, hard angular planes, "
          "about thirty strokes in all. {what} No buckles, no seams, no thin lines, nothing smooth. ")
PLAIN = ("on a plain empty flat pale grey ground, the same pale grey all the way round, nothing behind, no shape, no shadow. "
         "Even flat light with one warm ember edge down the right side. Muted umber, bone and ash with one strong accent color. Unsigned semi-abstract oil sketch.")

FIGURE = (KNIFED.format(thing="figure", what="Full body view of {what} The face is one flat shadowed plane with a single lit edge and no eyes, nose or mouth.")
          + "Whole figure visible from {ends}, centered, facing right, " + PLAIN)
CREATURE = (KNIFED.format(thing="creature", what="Full body side view of {what} Its head is one wedge of paint with an ember slash for an eye.")
            + "Whole creature visible from {ends}, centered, facing right, " + PLAIN)
PORTRAIT = (KNIFED.format(thing="head", what="Head and shoulders of {what} The face is a few broad flat planes, half of it lost in shadow, the eye only a dark slash.")
            + "Three-quarter view facing right, close, on a plain empty flat dark umber ground with nothing else in it. "
            "Strong warm coral light from behind on the right, deep shadow toward the viewer. Muted umber, bone and ash with one strong accent color. Unsigned semi-abstract oil sketch.")
SCENE = ("{what} "
         + HAND.format(form="a semi-realistic landscape", edges="rocks and figures only suggested, clouds breaking into streaks and drips of paint"))
# A scene painted after another picture (its act's backdrop) keeps its hand.
AFTER = ("Paint a new picture in exactly the style of the painting in image 1. {what} Built from the same broad flat palette-knife slabs, dragged dry bristle marks "
         "and hard angular planes as image 1, the same colors, the same looseness, almost no small detail. Unsigned oil painting, no text.")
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
