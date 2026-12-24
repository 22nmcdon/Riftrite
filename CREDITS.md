# Credits

Every asset in the game that wasn't made for it: its author, where it came from, and its license (`docs/plans/art/asset-contract.md`, section 9). Everything else in `art/` was made for the game: the placeholder figures and backdrops (`tools/art/`) and the playtester's uploaded UI art.

## Fonts

All are under the SIL Open Font License 1.1; each license is beside its font in `art/fonts/`.

| Font | Used for | Author | Source | License |
| --- | --- | --- | --- | --- |
| Grenze (SemiBold, Bold) | headings and names | The Grenze Project Authors | https://github.com/Omnibus-Type/Grenze | OFL 1.1 (`Grenze-OFL.txt`) |
| Cinzel (Bold, Black) | unused at present | The Cinzel Project Authors | https://github.com/NDISCOVER/Cinzel | OFL 1.1 (`Cinzel-OFL.txt`) |
| Alegreya (Regular, Bold) | body text | The Alegreya Project Authors | https://github.com/huertatipografica/Alegreya | OFL 1.1 (`Alegreya-OFL.txt`) |
| Work Sans (Regular, Bold) | the fallback font | The Work Sans Project Authors | https://github.com/weiweihuanghuang/Work-Sans | OFL 1.1 (`WorkSans-OFL.txt`) |
| Young Serif (Regular) | none at present | The Young Serif Project Authors | https://github.com/noirblancrouge/YoungSerif | OFL 1.1 (`YoungSerif-OFL.txt`) |

## Figures

| Asset | Used for | Author | Source | License |
| --- | --- | --- | --- | --- |
| KayKit Character Pack: Adventurers 1.0 | the heroes and the human enemies (`art/packs/riftkit/`): models and animations, recolored, mixed, and redrawn as sprites by `tools/art/studio/` | Kay Lousberg (kaylousberg.com) | https://github.com/KayKit-Game-Assets | CC0 1.0 |
| KayKit Character Pack: Skeletons 1.0 | the hollow and the drowned (`art/packs/riftkit/`), the same way | Kay Lousberg (kaylousberg.com) | https://github.com/KayKit-Game-Assets | CC0 1.0 |
| KayKit Dungeon Remastered 1.0 | the scenes (`art/packs/riftkit/ui/`): walls, furniture, pillars, and banners, relit and redrawn by `tools/art/studio/scenes/` | Kay Lousberg (kaylousberg.com) | https://github.com/KayKit-Game-Assets | CC0 1.0 |
| KayKit Medieval Hexagon Pack 1.0 | the scenes' far trees and rocks, the same way | Kay Lousberg (kaylousberg.com) | https://github.com/KayKit-Game-Assets | CC0 1.0 |
| KayKit Halloween Bits 1.0 | the scenes' graves, fences, and dead trees, the same way | Kay Lousberg (kaylousberg.com) | https://github.com/KayKit-Game-Assets | CC0 1.0 |

## Paintings

The figures, portraits, and scenes in `art/packs/painted/` are made for the game by an image model from our own prompts, then cut out and gone over with our own brush (`docs/plans/art/painted-look.md`, section 5). No other picture went into them.

| Model | Used for | Author | Source | License |
| --- | --- | --- | --- | --- |
| FLUX.2 [klein] 4B | paints the pictures | Black Forest Labs | https://huggingface.co/black-forest-labs/FLUX.2-klein-4B | Apache 2.0 |
| BiRefNet | cuts the figures out | Peng Zheng and others | https://huggingface.co/onnx-community/BiRefNet-ONNX | MIT |

## Icons

| Asset | Used for | Author | Source | License |
| --- | --- | --- | --- | --- |
| Status icons (`art/ui/statuses/`), recolored and outlined by `tools/art/studio/scenes/status_icons.py` | the statuses over a unit in a fight | Lorc, Delapouite, Skoll, Sbed, and Carl Olsen, of game-icons.net | https://github.com/game-icons/icons | CC BY 3.0 (https://creativecommons.org/licenses/by/3.0/) |

## Engine

| Asset | Used for | Author | Source | License |
| --- | --- | --- | --- | --- |
| Godot Engine 4.7 | the game runs on it | Juan Linietsky, Ariel Manzur, and the Godot Engine contributors | https://godotengine.org | MIT (its text is on the game's Credits page) |

## Tools (not in the builds)

- GUT, the test framework in `addons/gut/`: MIT License.
