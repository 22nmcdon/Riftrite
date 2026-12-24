# art/packs/

Art packs (`docs/plans/art/asset-contract.md`, section 11): each folder is a look, laid out like `art/` itself and holding any part of it. The game takes each picture from the first pack in `packs.json` that has it, then from `art/`.

To try another look, add a folder and put its name first in `packs.json`. To replace one picture, a pack with only that picture is enough.

## Files

| File | What it is |
| --- | --- |
| `packs.json` | The packs in use, the top one first. |

## Folders

| Folder | What it holds |
| --- | --- |
| `painted/` | The painted look (`docs/plans/art/painted-look.md`): oil paintings made by `tools/art/easel/`, and the UI's strokes. |
| `riftkit/` | Every figure (animated) and portrait, every screen's scene, the act maps, the arena's grounds, and the UI's frames, rendered by `tools/art/studio/` from free KayKit models and shapes of our own. |
