"""The words every picture shares, so they all come out as one painter's.
`prompt(kind, what)`: what's in the picture first, then where the light is,
then the hand it's painted in. The model reads the first words hardest."""

HAND = ("Loose expressive oil painting, {form} half dissolved into abstraction: huge confident bristle and palette-knife strokes, "
        "thick impasto lights, raw scraped darks, almost no small detail, {edges}. "
        "Like an unfinished gallery study by a figurative expressionist. Muted umber, bone and ash with one strong accent color. Unsigned.")
# Figures come out smoother than scenes, so theirs is said harder, and first.
ROUGH = ("An abstract expressionist oil painting, very rough: {what} Built from a few dozen enormous flat palette-knife slabs and dragged bristle strokes, "
         "{edges} Blocky planes of thick paint, bare canvas showing through, nothing smooth, no fine detail, no outlines, no thin lines. ")

FIGURE = (ROUGH.format(what="full body view of {what}", edges="the face two or three flat planes with no features, the clothing smeared off into ragged strokes at the hem and edges.")
          + "Whole figure visible from {ends}, centered, facing right, on a plain empty flat pale grey backdrop with nothing else in it, no cast shadow. "
          "Strong warm coral and ivory light from behind on the right, deep shadow toward the viewer. Muted umber, bone and ash with one strong accent color. Unsigned.")
CREATURE = (ROUGH.format(what="full body side view of {what}", edges="the hide a few flat planes, its outline smeared off into ragged strokes.")
            + "Whole creature visible from {ends}, centered, facing right, on a plain empty flat pale grey backdrop with nothing else in it, no cast shadow. "
            "Strong warm coral and ivory light from behind on the right, deep shadow toward the viewer. Muted umber, bone and ash with one strong accent color. Unsigned.")
PORTRAIT = (ROUGH.format(what="head and shoulders portrait of {what}", edges="the face modeled in a few broad flat planes, the shoulders smeared off into ragged strokes.")
            + "Three-quarter view facing right, close, on a plain empty flat dark umber backdrop. "
            "Strong warm coral and ivory light from behind on the right, the near side of the face in deep shadow. Muted umber, bone and ash with one strong accent color. Unsigned.")
SCENE = ("{what} "
         + HAND.format(form="a semi-realistic landscape", edges="rocks and figures only suggested, clouds breaking into streaks and drips of paint"))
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
