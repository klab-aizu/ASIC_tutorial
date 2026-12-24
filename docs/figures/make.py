"""Build the diagrams:  python3 docs/figures/make.py [chapter or figure name]
Needs TeX Live (pdflatex, TikZ, circuitikz, pgfplots, newtx) and pdftocairo.
Each tikz/<chapter>.tex holds the figures of one chapter. A line "%%% name" starts a figure. The captions are in the guides."""
import glob, os, re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
HERE = os.path.dirname(os.path.abspath(__file__)); TIKZ = os.path.join(HERE, 'tikz'); SCALE = 1.6
want = sys.argv[1] if len(sys.argv) > 1 else ''

def figures(path):
    parts = re.split(r'^%%% *(\w+) *$', open(path, encoding='utf8').read(), flags=re.M)
    return [(parts[i], parts[i + 1]) for i in range(1, len(parts), 2)]

def svg(pdf, page, out):
    subprocess.check_call(['pdftocairo', '-svg', '-f', str(page), '-l', str(page), pdf, out])
    s = open(out, encoding='utf8').read()
    m = re.search(r'<svg[^>]*?width="([\d.]+)[a-z]*" height="([\d.]+)[a-z]*" viewBox="([^"]+)"[^>]*>', s)
    w, h = float(m.group(1)), float(m.group(2))
    head = '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="%.0f" height="%.0f" viewBox="%s">\n<rect width="100%%" height="100%%" fill="#fff"/>' % (w * SCALE, h * SCALE, m.group(3))
    open(out, 'w', encoding='utf8', newline='\n').write(head + s[m.end():])

def chapter(path):
    ch = os.path.basename(path)[:-4]; figs = [f for f in figures(path) if want in ch or want in f[0]]
    if not figs: return 0
    with tempfile.TemporaryDirectory() as d:
        body = ''.join('\\begin{fig}%% %s\n\\begin{tikzpicture}%s\\end{tikzpicture}\\end{fig}\n' % (n, b) for n, b in figs)
        open(os.path.join(d, 'f.tex'), 'w', encoding='utf8').write(open(os.path.join(TIKZ, 'style.tex'), encoding='utf8').read() + '\\begin{document}\n' + body + '\\end{document}\n')
        r = subprocess.run(['pdflatex', '-interaction=nonstopmode', '-file-line-error', 'f.tex'], cwd=d, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        log = r.stdout.decode('latin1'); src = open(os.path.join(d, 'f.tex'), encoding='utf8').read().split('\n')
        for e in re.findall(r'^\S*f\.tex:(\d+): (.*)', log, flags=re.M)[:6]: print(ch, e[1], '\n    ', src[int(e[0]) - 1][:160])
        os.makedirs(os.path.join(HERE, '..', ch, 'images'), exist_ok=True)
        if os.environ.get('PREVIEW'): subprocess.check_call(['pdftocairo', '-png', '-r', '110', os.path.join(d, 'f.pdf'), os.path.join(os.environ['PREVIEW'], ch)])
        for i, (n, _) in enumerate(figs): svg(os.path.join(d, 'f.pdf'), i + 1, os.path.join(HERE, '..', ch, 'images', n + '.svg'))
        if r.returncode: raise SystemExit('%s: LaTeX reported errors' % ch)
    return len(figs)

if __name__ == '__main__':
    with ThreadPoolExecutor(4) as ex: print('%d figures' % sum(ex.map(chapter, sorted(glob.glob(os.path.join(TIKZ, '0*.tex'))))))
