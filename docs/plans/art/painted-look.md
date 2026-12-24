# The painted look

The game's look from here on (December 2026). It replaces `art-style-guide.md`'s ink line, gold, and aquamarine, and its bright skies. The rules on readability there still hold: silhouettes, one shape per kind of enemy, a quiet ground.

**Noah's words:** "a semi realistic art style look, where it's still semi abstract and paintbrushy", not "blue and gold for everything", and "you have creative liberty with the new look, you decide. It shouldn't be what it is now."

## 1. In short

- **Everything is oil paint.** Real proportions and real light, but built from broad strokes: a face is a few planes, a hem breaks into streaks and drips.
- **The world is dark, and the rift is the lamp.** Every scene and figure is lit from behind on the right by the tear, warm ivory with a coral edge, with deep shadow toward the player.
- **One strong color at a time.** Umber, bone, and ash everywhere, and each hero, enemy, and act brings one color of its own.
- **The UI is paint laid over the picture.** Strokes of dark umber, no frames, no rims, no gold.

## 2. The rift's light, by act

| Act | Earth and sky | The tear |
| --- | --- | --- |
| 1 | umber and black earth, a sky of rust and ash | molten ivory and coral |
| 2, the Glassmere | drowned moss and verdigris, wet black stone, bone-pale fog | cold milky green |
| 3, the Shattered Crown | bruise violet and charcoal, burnt wine | white hot, edged with magenta |

Enemies carry their act's tear in the cracks of them. Heroes keep the Act 1 light everywhere: it's what they brought with them.

## 3. Figures

- **A hero is one person and one color:** Brannoc wine, Maren moss, Vell bone and plum, Garrow rust, Tamsin dusk violet, Aldous slate, Severine blood, Edric cream and dusty blue, Ilse flame, Ottilie plum, Kestra fur, Lucan dusk grey and silver, Hob patchwork.
- **Forms:** a path changes what they hold and how they stand; an apex is that, larger, with the rift's light in it.
- **They face right.** The game turns the ones that face left.
- **They're stills, and they move** (`StillMotion`): the whole painting bends from its feet. It breathes, rocks as it walks, leans back and then through a blow, draws up to cast, snaps back when hit, and folds down when it falls.

## 4. The UI

| Piece | What it is |
| --- | --- |
| Panels and cards | A slab of umber paint, its strokes running out raggedly at the left and right |
| A card that's chosen or under the pointer | The same slab, lighter, with a dry line of color along its edge |
| Buttons | One dark stroke; lighter under the pointer |
| The one thing to press next | One stroke of madder red, bone words on it. At most one a screen, or one a card |
| Under a heading | One dry red stroke |
| Words | Bone. Clay for what's current or a number that matters, moss for what's settled, rust for a cost |
| Headings and names | Grenze (half blackletter, half roman). Text stays Alegreya |

The colors are `UiStyle`'s: UMBER (surfaces), BONE and ASH (words), CLAY, MOSS, RUST, and MADDER. No blue and no gold in the UI; the fight's own colors (Shield, mana, statuses, the chart) are muted to sit with them, and the chart's five were checked for color-blind players against the panel.

## 5. How the pictures are made

Three hands, in `tools/art/easel/`, all free and on our own machine:

1. **The words.** `recipe.py` holds what every prompt shares: what's in the picture, then the light, then the hand it's painted in. `cast.py` has every figure in its own words and `settings.py` every place and thing. The shared half is what makes 392 pictures one painter's, so change the look there and not in one prompt.
2. **The model.** `model.py` runs FLUX.2 [klein] 4B (Black Forest Labs, Apache 2.0) on the processor, no graphics card needed: about two minutes a picture.
3. **Our brush.** `cut.py` lifts a figure off its backdrop (BiRefNet, MIT), then goes over every picture with the same strokes (`brush.py`) and the same warm grade, so the model's smoother pictures and its rougher ones end up in one hand. It measures the figure and writes its numbers in the pack's `figures.json`.

`everything.py` runs the three for all of them or a few, and skips what's done:

```
python3 everything.py list
python3 everything.py paint <raw folder> figures/heroes/maren
python3 everything.py finish <raw folder> figures/heroes/maren
tools/art/pack_imports.sh
```

The UI's strokes (`frames.py`), its signs (`icons.py`), and the grounds the fights stand on (`grounds.py`, `island.py`) come from the brush alone.

What's painted goes in the pack `art/packs/painted/`, above `riftkit`: anything not painted yet still shows its old picture, and a picture painted by hand can replace any one of them (`asset-contract.md`, section 11).

## 6. The prompts

Every one is the thing's own words in this frame (`recipe.py`):

> **A figure:** Full body view of *a broad heavy old knight in dented iron plate and an open-faced iron helm, a short white beard, a torn wine-red surcoat and cloak, a big round iron-bound shield on the near arm, a short sword held low.* Whole figure visible from head to boots, centered, facing right, on a plain empty flat pale grey backdrop with nothing else in it, no cast shadow. Strong warm coral and ivory rim light from behind on the right, deep shadow toward the viewer. Loose expressive oil painting, a semi-realistic figure half dissolved into abstraction: huge confident bristle and palette-knife strokes, thick impasto lights, raw scraped darks, almost no small detail, face only suggested by a few planes of light, clothing breaking apart into streaks and drips of paint at the hem and edges. Like an unfinished gallery study by a figurative expressionist. Muted umber, bone and ash with one strong accent color.

What we learned:

- What's in the picture goes first, the light next, the paint last: the model reads the first words hardest.
- Say what a scene keeps empty ("the left third is empty dark sky"), because words go there.
- Figures go on pale grey, never on black or white: both ends of the paint then cut out cleanly.
- Never name a living artist, a studio, or another game.

## 7. The name

The title says **Three Vows Deep** in place of Riftrite: three heroes, a vow each, and the way down. A web search found no other game called that. The repository, the builds' file names, and the saves keep the old name until Noah's settled on it. Ruled out: Vowlight, by Noah in September.
