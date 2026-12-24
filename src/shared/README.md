# src/shared/

Helpers the run and the UI both use, so neither reaches into the other.

## Files

| File | What it is |
| --- | --- |
| `art_path.gd` | Which file the game loads for an art path: the first art pack that has it, then `art/` itself; in each, a PNG before a WebP before an SVG. |
