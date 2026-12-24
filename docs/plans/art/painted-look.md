# The painted look

The game's look from here on (December 2026). It replaces `art-style-guide.md`'s ink line, gold, and aquamarine, and its bright skies. The rules on readability there still hold: silhouettes, one shape per kind of enemy, a quiet ground.

**Noah's words:** "a semi realistic art style look, where it's still semi abstract and paintbrushy", not "blue and gold for everything", and "you have creative liberty with the new look, you decide. It shouldn't be what it is now." Then, on the first sample: "it looks to realistic on the characters, I want it to still be artwork", "I don't like how the scene is laid out, or the other Ui screens", and "I love the rocky background look though, let's translate that style over to everything else".

## 1. In short

- **Everything is painted the way the rocks are.** Flat slabs of paint laid with a palette knife, hard edges, planes that meet at corners. People, beasts, ground, and buttons alike. A face is a few planes, or one in shadow; a buckle isn't there.
- **The world is dark, and the rift is the lamp.** Every scene and figure is lit from behind on the right by the tear, warm ivory with a coral edge, with deep shadow toward the player.
- **One strong color at a time.** Umber, bone, and ash everywhere, and each hero, enemy, and act brings one color of its own.
- **The picture is the screen.** One painting fills it, words lie straight on its quiet side, and what has to be a surface is a slab of the same rock. No frames, no gold.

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
| Words | Straight on the painting, on the side it keeps quiet. A soft dark (`shade_<how>`) under them where it isn't quiet enough |
| Panels and cards | A slab of umber rock, its corners broken off, its face a few planes |
| A card that's chosen or under the pointer | The same slab, lighter, with light along its top edge |
| Buttons | Words alone where they're only there to use (`UiStyle.quiet`); else a small slab, lighter and lit under the pointer |
| The one thing to press next | One slab of rust-red rock, bone words on it. At most one a screen, or one a card |
| Bars | One drag of the knife over a darker one |
| Under a heading | One dry red stroke |
| Words | Bone. Clay for what's current or a number that matters, moss for what's settled, rust for a cost |
| Headings and names | Grenze (half blackletter, half roman). Text stays Alegreya |

The colors are `UiStyle`'s: UMBER (surfaces), BONE and ASH (words), CLAY, MOSS, RUST, and MADDER. No blue and no gold in the UI; the fight's own colors (Shield, mana, statuses, the chart) are muted to sit with them, and the chart's five were checked for color-blind players against the panel.

## 5. The layouts

Each screen is its own picture, with its own place for the eye to land. Only what matters now is on it; the rest opens when it's asked for.

- **The fight** stands on a great shelf of rock out over the chasm (`ui/arena/stage`), and fills the screen. No board, no frame: the hexes show faintly while you place and are gone in the fight. The fight's name is in the top left corner, the heroes' heads and bars in the painting's dark near edge, and Fight (or the fight's few controls) in the bottom right. An enemy's details open while it's under the pointer, the damage chart with D, the log with L. Two layouts are built, and Noah chooses (`ArenaView.layout`):
  - **Across:** the heroes on the left, the enemies on the right, the heads in a row along the bottom.
  - **Away:** the heroes near, the enemies far, the heads down the left side.
- **The draft** is one hero at a time, painted large on a ledge with the rift behind them. Beside them, on the dark wall, their name and their three paths, words only; the one you vow to gets a slab. Everyone else is a row of heads along the bottom.
- **The act map** is the view from up high: a broken road of rock shelves winding away to the tear. Today's fights stand on today's shelf, painted; the days to come are dabs of color. What the picked fight is, is told on the dark left side.
- **Every day's screens** have the day in the top left corner and shards in the top right, on the picture, and the heroes' heads along the bottom, as in the fight.

Still to lay out this way: camp and the other nodes, the shops, the loadout, the picks, the result, the codex, and Practice's list.

## 6. How the pictures are made

Three hands, in `tools/art/easel/`, all free and on our own machine:

1. **The words.** `recipe.py` holds what every prompt shares: what's in the picture, then the light, then the hand it's painted in. `cast.py` has every figure in its own words and `settings.py` every place and thing. The shared half is what makes 350 pictures one painter's, so change the look there and not in one prompt.
2. **The model.** `model.py` runs FLUX.2 [klein] 4B (Black Forest Labs, Apache 2.0) on the processor, no graphics card needed: about two minutes a picture.
3. **Our palette knife.** `cut.py` lifts a figure off its backdrop (BiRefNet, MIT), then rebuilds every picture out of flat slabs (`knife.py`): a few hundred drags, each one color with hard sides, wide ones for the big planes and narrower ones only where the form turns. The model never gets as loose as we want on its own; the knife is what makes a figure artwork and not a photo of one, and puts every picture in one hand. It measures the figure and writes its numbers in the pack's `figures.json`.

`everything.py` runs the three for all of them or a few, and skips what's done:

```
python3 everything.py list
python3 everything.py paint <raw folder> figures/heroes/maren
python3 everything.py finish <raw folder> figures/heroes/maren
tools/art/pack_imports.sh
```

The UI's slabs (`frames.py`), its signs (`icons.py`), and the shelves the fights stand on (`stage.py`, under the act's own sky) come from the knife and the brush alone. An enemy's portrait is cut from its figure.

What's painted goes in the pack `art/packs/painted/`, above `riftkit`: anything not painted yet still shows its old picture, and a picture painted by hand can replace any one of them (`asset-contract.md`, section 11).

## 7. The prompts

Every one is the thing's own words in this frame (`recipe.py`):

> **A figure:** A figure painted the way one paints rocks: broad flat palette-knife slabs, dragged dry bristle marks, hard angular planes, about thirty strokes in all. Full body view of *a broad heavy old knight in dented iron plate and an open-faced iron helm, a short white beard, a torn wine-red surcoat and cloak, a big round iron-bound shield on the near arm, a short sword held low.* The face is one flat shadowed plane with a single lit edge and no eyes, nose or mouth. No buckles, no seams, no thin lines, nothing smooth. Whole figure visible from head to boots, centered, facing right, on a plain empty flat pale grey ground, the same pale grey all the way round, nothing behind, no shape, no shadow. Even flat light with one warm ember edge down the right side. Muted umber, bone and ash with one strong accent color. Unsigned semi-abstract oil sketch.

Every scene but the title and the backdrops is painted after its act's backdrop, which the model gets as a picture beside the words, so it keeps that hand.

What we learned:

- What's in the picture goes first, the light next, the paint last: the model reads the first words hardest.
- Say what a scene keeps empty ("the left third is empty dark sky"), because words go there.
- Figures go on pale grey, never on black or white: both ends of the paint then cut out cleanly. No light behind them, or it gets cut out with them.
- Never name a living artist, a studio, or another game.

## 8. The name

The title says **Three Vows Deep** in place of Riftrite: three heroes, a vow each, and the way down. A web search found no other game called that. The repository, the builds' file names, and the saves keep the old name until Noah's settled on it. Ruled out: Vowlight, by Noah in September.
