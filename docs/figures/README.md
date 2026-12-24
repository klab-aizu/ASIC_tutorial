# Figures

| Folder or file | What it is |
|---|---|
| `tikz/` | the diagrams as TikZ code, one file per chapter |
| `make.py` | makes the SVG files from it |
| `raw/` | the screenshots without labels |
| `annotate.py` | draws the labels on them |

Build all diagrams, or only those with a certain name:

```bash
python3 docs/figures/make.py
python3 docs/figures/make.py antenna
```

You need TeX Live with TikZ, circuitikz and pgfplots, and `pdftocairo`.

Draw the labels again:

```bash
python3 docs/figures/annotate.py
```

This needs the Python package Pillow. To translate the pictures, change the texts in `annotate.py` and in the TikZ files, and build them again.
