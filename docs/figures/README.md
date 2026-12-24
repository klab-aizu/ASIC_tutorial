# The figures

All pictures in the guides come from the scripts in this folder.

| File | What it makes |
|---|---|
| `make.py` | all diagrams, as SVG. The drawings are in `ch*.py`, one file for each chapter, and `draw.py` has the shapes they use. |
| `annotate.py` | the labels on the screenshots. The screenshots without labels are in `raw/`. |

```bash
python3 docs/figures/make.py              # all diagrams
python3 docs/figures/make.py setup_hold   # only those with this in the name
python3 docs/figures/annotate.py          # all screenshots, needs Pillow
```

To correct or translate a figure, change the text in the script and run it again. Don't edit the files in the `images` folders, because the next run overwrites them. For Japanese labels on the screenshots, set `LABEL_FONT` to a font that has the characters.
