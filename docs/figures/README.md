# The figures

All pictures in the guides come from the scripts in this folder.

| File | What it makes |
|---|---|
| `make.py` | all diagrams, as SVG. The drawings are TikZ code in `tikz/`, one file for each folder in `docs/`, and `tikz/style.tex` has the common style. |
| `digit_layers.py` | the digit in all layers of the network (session 24), from the model. Needs Pillow. |
| `annotate.py` | the labels on the screenshots. The screenshots without labels are in `raw/`. |

The diagrams are black and white, so they can be printed. `make.py` needs TeX Live (pdflatex with TikZ, circuitikz, pgfplots and newtx) and `pdftocairo`.

```bash
python3 docs/figures/make.py              # all diagrams
python3 docs/figures/make.py ripple       # only those with this in the name
python3 docs/figures/annotate.py          # all screenshots, needs Pillow
```

To correct or translate a figure, change the text in the `.tex` file or in `annotate.py` and run the script again. The captions are in the guides. Don't edit the files in the `images` folders, because the next run overwrites them.
