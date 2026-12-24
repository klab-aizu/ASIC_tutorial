# The figures

All pictures in the guides come from the scripts in this folder.

| File | What it makes |
|---|---|
| `make.py` | all diagrams, as SVG. The drawings are TikZ code in `tikz/`, one file for each chapter, and `tikz/style.tex` has the common style. |
| `annotate.py` | the labels on the screenshots. The screenshots without labels are in `raw/`. |

The diagrams are black and white, so they can be printed or used in a paper. Greys and hatching take the place of colours. `make.py` needs TeX Live (pdflatex with TikZ, circuitikz, pgfplots and newtx) and `pdftocairo`.

```bash
python3 docs/figures/make.py              # all diagrams
python3 docs/figures/make.py setup_hold   # only those with this in the name
python3 docs/figures/annotate.py          # all screenshots, needs Pillow
```

To correct or translate a figure, change the text in the `.tex` file or in `annotate.py` and run the script again. The captions are in the guides. Don't edit the files in the `images` folders, because the next run overwrites them. For Japanese labels on the screenshots, set `LABEL_FONT` to a font that has the characters.
