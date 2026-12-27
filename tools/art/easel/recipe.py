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
PLAIN = ("on a plain empty flat pale grey ground, the same pale grey all the way round, nothing behind, no shape, no cast shadow. "
         "Even flat light with one warm ember edge down the right side. Muted umber, bone and ash with one strong accent color. Unsigned semi-abstract oil sketch.")

FIGURE = (KNIFED.format(thing="figure", what="Full body view of {what} The face is two flat planes, one of lit skin and one in shadow, with no eyes, nose or mouth.")
          + "Whole figure visible from {ends}, centered, facing right, " + PLAIN)
# A form's figure is painted after its portrait, so both wear the same things.
WHOLE = ("The person in image 1, now seen whole from head to boots, one single figure standing alone, a grown adult with a small head on a long body: {what} "
         "Exactly the same skin color, hair, clothes, armor and cloth colors as in image 1. "
         + KNIFED.format(thing="figure", what="The face is a few flat planes of their own skin color, darker on the side away from the light, with no eyes, nose or mouth.")
         + "Full body, the whole figure visible from {ends} with room round it, centered, facing right, "
         + PLAIN.replace("Muted umber, bone and ash with one strong accent color.", "The colors of image 1, kept as strong as they are there."))
# What stands upright but was never a person: the word "figure" makes people of them.
MONSTER = (KNIFED.format(thing="monster", what="Full view of {what} It is a monster and not a person: no human body, no human skin, no human face.")
           + "The whole of it visible from {ends}, centered, facing right, " + PLAIN)
CRAWLER = MONSTER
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
# A form's portrait is painted after the hero's own, so the face stays theirs.
CHANGED = ("A new portrait of the person in image 1, much later, transformed: {what} "
           "Show that change plainly: new headgear, new clothes, new light on them, a different tilt of the head from image 1. Keep only their face, age and hair from image 1, "
           "and its paint: broad flat palette-knife slabs, hard angular planes, half the face lost in shadow. "
           "As close as image 1: the head and shoulders fill the picture and the belt is out of it, on a plain empty flat dark umber ground. No whole body, no legs, no text, no signature.")
ICON = ("A single {what} Centered, large, filling the picture, on a plain empty flat near-black umber backdrop with nothing else in it. "
        "Lit by warm ivory light from the upper right. "
        + HAND.format(form="a semi-realistic still life", edges="its edges breaking apart into a few strokes"))

# Each act's own light and earth, said in its scenes and on its creatures.
ACTS = {
    1: "Colors: umber and black earth, a sky of rust and ash, the tear molten ivory and coral.",
    2: "Colors: drowned moss and verdigris, wet black stone, a pale bone fog, the tear a cold milky green.",
    3: "Colors: bruise violet and charcoal, burnt wine, the tear white hot with a rim of magenta.",
}
# The same for a creature alone: a sky in its words puts a square of sky behind it.
EARTH = {
    1: "Colors: umber, black and ash with one molten coral.",
    2: "Colors: drowned moss, verdigris, wet black and pale bone with one cold milky green.",
    3: "Colors: bruise violet, charcoal and burnt wine with one white-hot magenta.",
}


def prompt(kind, what, ends=None):
    ends = ends or {"FIGURE": "head to boots", "WHOLE": "head to boots", "CREATURE": "nose to tail", "MONSTER": "top to bottom", "CRAWLER": "end to end"}.get(kind, "")
    return globals()[kind].format(what=what, ends=ends)
