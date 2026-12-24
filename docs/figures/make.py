"""Write all SVG diagrams of the guides:  python3 docs/figures/make.py [part of a name]"""
import glob, importlib, os, sys
import draw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
for f in sorted(glob.glob(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'ch*.py'))): importlib.import_module(os.path.basename(f)[:-3])
for path, (fn, w, h) in draw.FIGS.items():
    if len(sys.argv) > 1 and sys.argv[1] not in path: continue
    s = draw.Svg(w, h); fn(s); s.save(path)
print('%d diagrams' % len(draw.FIGS))
