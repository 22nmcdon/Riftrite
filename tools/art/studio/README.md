# tools/art/studio/

The figure studio: a small Godot project of its own (the game never opens it) that draws every hero form, apex, companion, enemy, and boss as animated frames for the art pack `riftkit` (`docs/plans/art/asset-contract.md`, section 11). People are Kay Lousberg's KayKit characters (CC0), mixed part by part and recolored; bows, bells, lanterns, crowns, and every creature are shapes made here. All of it goes through one toon light and one ink line, so it reads as one hand.

To redraw everything (about five minutes on four cores):

```
tools/art/studio/fetch_kits.sh     # once: the free models, into kits/ (not kept in the repo)
tools/art/studio/render_all.sh     # or --only=heroes/maren/*,enemies/rift_hound
```

To look before you render: `xvfb-run godot --path tools/art/studio -s studio.gd -- --preview='heroes/maren/*' --to=/tmp/maren.png --cols=5 --move=attack --at=0.45`.

To change a figure, edit its line in `specs/`. To replace one by hand, or with another look, put it in a pack above `riftkit` instead.

## Files

| File | What it is |
| --- | --- |
| `beasts.gd` | The creatures, made of shapes, and how each moves: hound, moth, snake, mite, totem, glass, and the bosses. |
| `export.gd` | One figure's frames: its moves, the points for its bars and shots, its still, and its portrait. |
| `fetch_kits.sh` | Gets the free models from their author's repositories, at fixed versions. |
| `ink.gd`, `ink.gdshader` | The ink line round everything. |
| `pack.py` | Crops the raw frames and lays them out as the pack: a sheet, a still, and a portrait a figure, and `figures.json`. |
| `person.gd` | A person from the kits: which parts, which colors, what they hold, and the kit's own animations. |
| `project.godot` | The studio's project. |
| `props.gd` | What people hold and wear: bows, lanterns, staffs, bells, banners, crowns, flames, chains. |
| `render_all.sh` | Renders every figure in parallel and packs them. |
| `shapes.gd` | The solids the props and creatures are made of. |
| `studio.gd` | The studio: the camera and light, and the command line. |
| `toon.gdshader` | The light: flat steps, a gold rim, and glow. |

## Folders

| Folder | What it holds |
| --- | --- |
| `specs/` | Who everyone is: `heroes.gd` (13 heroes, 10 forms each) and `enemies.gd` (enemies, bosses, and companions). |
