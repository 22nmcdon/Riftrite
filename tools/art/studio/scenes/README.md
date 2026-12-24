# tools/art/studio/scenes/

The pictures behind and around the screens, for the art pack `riftkit`: scenes built from free KayKit pieces and shapes of our own over painted skies, the three act maps, the arena's ground and rocks, and the UI's frames. Python with numpy and Pillow; the 3D is drawn by the studio's `place.gd`.

## Files

| File | What it is |
| --- | --- |
| `frames.py` | The UI's nine-patches: panels, cards, buttons, switches, and the darks laid over scenes. |
| `ground.py` | The arena's ground: its tile, the water, and the island's edge, for each act. |
| `icon.py` | The game's icon. |
| `kit.py` | The acts' palettes, and the helpers that set out pieces, islands, shards, and grass. |
| `paint.py` | The painted skies, glow, and drifting motes. |
| `places.py` | Every scene: what stands where, for each screen, camp, event, act map, and arena sky. |
| `render.py` | Renders the scenes in parallel (`--only`, `--to`, `--small`). |
| `ruins.py` | The arena's five rocks, for each act. |
| `status_icons.py` | The status icons, from game-icons.net's (CC BY). |
