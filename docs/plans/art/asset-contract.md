# The asset contract

Status: **agreed in discussion (2026-09-30); its loading built in phase 7a (`rebuild-phase7a-asset-loading.md`, 2026-10-27); hero figures and portraits moved into a folder per hero by the clean-up (`cleanup-and-layout.md`, Decision 2).** What every art file must look like so the game can load it, whoever makes it. The look is in `art-style-guide.md`; this file is the technical side. The game is **asset-driven**: the Python kits in `tools/art/` are placeholder producers, and commissioned art replaces their files one at a time.

## 1. The goal, and what it means for files

- **The end state is commissioned, highly detailed painted art** (in the spirit of The Bazaar's detail), not code-generated shapes.
- **Detail shows where art is big.** An arena figure is about 100–160 px tall on a 1080p screen, so it must read at that size first; the fine detail pays off in portraits, the hero sheet, the vow screen, shop cards, and key art. Every unit gets both an **arena figure** and a **portrait** (sections 3 and 4).
- **Masters are delivered large** (4× the game's canvas) so they stay sharp on 4K screens and when shown big in the UI.
- **Layered sources are always delivered,** with the body parts separated, even while the game uses flat images. Asking for parts up front is cheap; asking later means repainting.

## 2. General rules

| Rule | Value |
| --- | --- |
| **Game format** | PNG, RGBA, straight (not premultiplied) alpha, sRGB |
| **Placeholder format** | SVG (what the kits make now) |
| **Source format** | Layered PSD or KRA, named layers, kept in `art-src/` (Git LFS) or outside the repo |
| **Background** | Transparent. No baked backdrop, shadow, ground ring, glow, status, or bar: the game draws those |
| **Lighting** | Gold light from the top left, flat painted shadow on the lower right (`art-style-guide.md`, section 2) |
| **Colors** | The style guide's palette; **reserved status colors are never used as decoration** |
| **Loading** | The game loads `<name>.png` if it exists, otherwise `<name>.svg`. Swapping art is dropping in a PNG with the same name |

## 3. Arena figures (heroes and enemies)

| Item | Value |
| --- | --- |
| **Canvas (game units)** | 300 × 520, feet at (150, 500), facing right. Unchanged from the kits (`src/ui/arena/figures.gd`) |
| **Master size** | 4×: **1200 × 2080 px**, feet at **(600, 2000)** |
| **Bosses** | Twice the canvas: 2400 × 4160 px master, feet at (1200, 4000), marked `"scale": 2` in the manifest |
| **Facing** | Right. The game flips for units facing left, so nothing may depend on reading direction (no text, no one-sided crest that must stay on one side) |
| **Fill** | The figure stands on its feet point; small creatures and fliers use only part of the canvas (the game measures the drawn part) |
| **Readability test** | Shrunk to 100 px tall and filled flat black, every form must still be recognisable, and no two forms of one hero may match |

**File names** (in `art/figures/`):

| What | File |
| --- | --- |
| A hero's form | `heroes/<hero>/<form>.png`: `maren/base`, `maren/deadeye`, later `maren/hailstorm` (apexes) |
| An enemy | `enemies/<enemy>.png`: `rift_hound` |
| An enemy's specialization (optional) | `enemies/<enemy>_<spec>.png`: `rift_hound_ashback`. Without one, the base figure shows with the specialization badge |

**The manifest** (`art/figures/figures.json`), one entry per figure, all points in canvas units (300 × 520):

| Field | What it's for |
| --- | --- |
| `head` | Where the HP bar and status icons sit above the unit |
| `hand` | Where a held weapon pivots, for swings |
| `muzzle` | Where shots and spells leave from (bow tip, lantern, staff) |
| `scale` | 1, or 2 for bosses |
| `parts` | Optional, for animation (section 5) |

Missing fields fall back to sensible defaults (`head` at the drawn top, `muzzle` at the drawn center).

## 4. Portraits

| Item | Value |
| --- | --- |
| **Size** | **1024 × 1024 px**, head and shoulders, transparent background |
| **Where** | Hero sheet, vow screen, fight card, shop and pick cards, the Codex |
| **Files** | `art/portraits/heroes/<hero>/<form>.png`, `art/portraits/enemies/<enemy>.png` (mirroring the figures) |
| **Detail** | This is where the full painted detail goes |

## 5. Animation

- **Now:** one image per figure, moved by the game's tweens (lunge, recoil, squash, flash; phase 3b).
- **Later:** cut-out animation in Godot (`Skeleton2D` or `AnimationPlayer` on separate parts). Each figure's layered source has these parts on their own layers, painted whole behind any overlap:
  - `body`, `head`, `arm_front`, `arm_back`, `leg_front`, `leg_back`, `weapon`, `offhand`, plus extras (`cape`, `lantern`, `tail`, `wings`).
- **When parts are used,** they're exported as `art/figures/<kind>/<name>/<part>.png` at the master scale, with each part's pivot in the manifest's `parts` field.
- **Frame-by-frame animation** is out of scope: for detailed painted art it costs many times more.

## 6. Icons

| Kind | Master | Files | Notes |
| --- | --- | --- | --- |
| **Items and relics** | 512 × 512 px | `art/ui/items/glyphs/<id>.png` | Glyph only, centered in a 400 × 400 safe area; the game draws the kind's frame, the rank pips, and the rarity |
| **Statuses** | 256 × 256 px | `art/ui/statuses/<status>.png` | Shape first, reserved color second (statuses must read without color) |
| **UI icons** | 256 × 256 px | `art/ui/icons/<name>.png` | Stats, nodes, camp options |

## 7. Backdrops and effects

- **Backdrops:** 3840 × 2160 px, in separate layers (sky, far, middle, ground) for light parallax: `art/backdrops/<name>/<layer>.png`.
- **The arena ground** stays separate from the hex overlay, the zones, and Rift Collapse, which the game draws.
- **Effects** (hits, Burn, Shields, area warnings) are drawn or tinted by the game, from greyscale sprites, so status colors stay exact. Free CC0 sprites (Kenney's Particle Pack) are fine placeholders.

## 8. Commissioning

**Order:**
1. **A style key:** one hero (Maren's base form) as a figure and a portrait. It sets the look everything else matches.
2. **The three base heroes.**
3. **The nine path forms.**
4. **The nine Act 1 enemies.**
5. **Old Mother Ash.**
6. Then icons, backdrops, and the apex forms as they're built.

**Every delivery includes:** the PNG master at the sizes above, the layered source with named parts (section 5), and the manifest points (or a marked-up image showing them).

**The brief** for an artist is this file plus `art-style-guide.md` and the current placeholder for the same unit.

## 9. Credits

- **`CREDITS.md` at the repo root** lists every asset not made for the game: author, source, and license (CC BY icons need it; CC0 doesn't, but list it anyway).
- **Licenses allowed:** CC0, CC BY, MIT, and paid licenses that allow commercial use. **Not allowed:** GPL code or shaders, "non-commercial" licenses, and anything without a clear license.

## 10. Code changes this needs (for the build plan)

Built in phase 7a (`rebuild-phase7a-asset-loading.md`): every item below, with an empty manifest until commissioned figures bring their points.

- `Figures` loads `.png` before `.svg`, and reads `figures.json` for `head`, `hand`, `muzzle`, and `scale`.
- Bars, status icons, and shots use the manifest's points instead of the drawn box.
- A portrait loader, and portraits shown where section 4 says.
- `ItemIcon` and `UiStyle` icons load `.png` before `.svg`.
- A test that every hero form and enemy has a figure (PNG or SVG), every manifest point is inside the canvas, and every PNG is the size this file says.
- The import settings for figures and portraits: mipmaps on, linear filtering.

## 11. Art packs

Added for the finished game (`finish-plan.md`, F-1), so the look can be changed without code, a file at a time or all at once.

- **A pack is a folder,** `art/packs/<pack>/`, that mirrors `art/`: `figures/`, `portraits/`, `ui/`, and so on. It may hold any part of them.
- **`art/packs/packs.json` lists the packs, the top one first.** For any art path the game takes the first pack that has it, then `art/` itself. To try a new look, add a folder and put its name at the front; to replace one hero, put only that hero in it.
- **In a layer, `<name>.png` wins over `<name>.webp`, and that over `<name>.svg`.**
- **A pack's figures bring their own numbers** in the pack's `figures/figures.json`: section 3's points, and any of these.

| Field | What it's for |
| --- | --- |
| `canvas`, `feet` | The figure's own canvas and where its feet are on it, in canvas units (a person stands about 400 tall); without them, section 3's |
| `bounds` | What's drawn, `[x, y, width, height]` |
| `sheet` | Moving frames: `unit` (canvas units to a pixel) and `moves`. Each move is a row of the picture `<key>.sheet`: `[frames, seconds, loops, the row's top, a frame's width, its height, its left and top from the feet]`, the first three plain numbers, sizes in pixels, the last two in canvas units |

- **The moves** are `idle`, `walk`, `attack` (its hit lands 45% of the way in), `cast` (the signature leaves 55% of the way in), `hit`, and `fall`. A figure without a sheet is a still, and still works.
- **What an act changes takes its act's name at the end:** `ui/arena/backdrop_act2`, `ui/map/act_map_act3`. Without one, Act 1's is used.
- **The screens' pictures** (`ui/`, all 1920 by 1080 unless said):

| Folder | What's in it |
| --- | --- |
| `backgrounds/` | A scene behind each screen: `title`, `draft`, `loadout`, `practice`, `codex`, `route_act1` to `route_act3`, `camp_<place>`, `event_<scene>`, `rift_tear`, `oath`, `won`, `lost`. The title's left third and the lower half of the rest stay quiet, for words |
| `map/` | `act_map`: a road of seven shelves winding away to the tear, a day each, where `ActMap.ISLANDS` has them; the left third stays quiet, for words |
| `arena/` | `stage`: the ground the fight stands on, filling the screen, with the hexes where `ArenaView.SEATS` has them; `backdrop`, the act's view, which the stage is made from and which stands in where there's no stage; `water_tile`, which repeats; `props/`, the five rocks |
| `shops/` | `pedlar_scene` and `magpie_scene`, empty of their keepers, who are `pedlar` and `magpie` |
| `frames/` | Nine-patches: `panel`, `panel_plain`, `tip`, `well`, `bar`, `card_<color>` and its `_lit`, `button` and `gold` with their states, `toggle_on` and `toggle_off`, `stroke` (and `_lit`, `_under`) under words laid on a picture, `bust_lit`, `drag` (every bar) and `dab` (a stop on the map), which the game colors, `ornament`, `veil`, and the darks `shade_<how>` |

- **A figure's numbers and frames always come from the pack its picture comes from.**

The packs:

| Pack | What it is |
| --- | --- |
| `painted` | The painted look (`painted-look.md`), above `riftkit`: oil paintings by `tools/art/easel/`, as stills the game moves (`StillMotion`) |
| `riftkit` | Every figure and portrait, rendered by `tools/art/studio/` from Kay Lousberg's KayKit characters (CC0) and creatures made in code, in the style guide's ink line and light; and every scene, act map, ground, and frame, from his Dungeon, Hexagon, and Halloween kits (CC0) under painted skies |

## Open questions

- **Arena figure size:** about 100 px tall now. Painted detail would benefit from bigger figures (or a closer camera); that's for the overall UI redesign.
- **Where layered sources live:** Git LFS in the repo, or outside it.
- **Specialization art:** full figures for every specialization, or base figures plus badges for most.
