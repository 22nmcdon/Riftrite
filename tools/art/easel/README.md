# tools/art/easel/

Makes the painted look (`docs/plans/art/painted-look.md`): the prompts, the open image model that runs them on this machine's processor, the cutting out, and our own brush over everything, into `art/packs/painted/`.

Setting up, once: a Python environment with `torch diffusers transformers accelerate onnxruntime opencv-python-headless numba scipy pillow`; [FLUX.2 [klein] 4B](https://huggingface.co/black-forest-labs/FLUX.2-klein-4B) (15 GB, Apache 2.0) in the folder `MODEL` names; and [BiRefNet's ONNX file](https://huggingface.co/onnx-community/BiRefNet-ONNX) (1 GB, MIT) where `MATTE` says. It needs 16 GB of memory and no graphics card.

```
python3 everything.py list                                    # what's painted and what's left
python3 everything.py paint ~/raw figures/heroes/maren        # about two minutes a picture
python3 everything.py finish ~/raw figures/heroes/maren
tools/art/pack_imports.sh
```

## Files

| File | What it is |
| --- | --- |
| `brush.py` | Our brush: repaints any picture stroke by stroke, the strokes following its forms. |
| `cast.py` | Every hero form, companion, and enemy in its own words. |
| `cut.py` | Lifts figures and portraits off their backdrops, puts the palette knife over every picture, grades it, and writes it and its numbers into the pack. |
| `everything.py` | The list of every picture, and the way to paint and finish all of them or a few. |
| `frames.py` | The UI's slabs of rock and strokes: panels, cards, buttons, bars, toggles, and shades. |
| `grounds.py` | Paints Act 2's water with our brush alone, to repeat without a seam. |
| `icon.py` | Cuts the game's icon out of the title's painting. |
| `icons.py` | Paints the signs (items, nodes, camp, statuses): their old shapes in the new colors and strokes. |
| `knife.py` | The palette knife: rebuilds any picture out of flat slabs, the way the rocks are painted. |
| `model.py` | Runs the image model on a list of prompts: reads all the words first, then paints. |
| `recipe.py` | What every prompt shares: the light, the hand, and each act's colors. |
| `settings.py` | Every scene, shopkeeper, and rock in its own words. |
| `stage.py` | The rock shelf each act's fights stand on, from its backdrop, and the act map in Acts 2 and 3's colors. |
