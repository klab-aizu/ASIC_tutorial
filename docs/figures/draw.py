"""A few helpers to write the SVG diagrams of the guides. No packages needed."""
import os
from html import escape
DOCS = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INK, GREY, LIGHT, LINE = '#1f2937', '#64748b', '#f1f5f9', '#94a3b8'
BLUE, LBLUE, ORANGE, LORANGE = '#2563eb', '#dbeafe', '#ea580c', '#ffedd5'
GREEN, LGREEN, RED, LRED = '#15803d', '#dcfce7', '#dc2626', '#fee2e2'
PURPLE, LPURPLE, YELLOW = '#7c3aed', '#ede9fe', '#fef3c7'
PAIR = {'b': (LBLUE, BLUE), 'o': (LORANGE, ORANGE), 'g': (LGREEN, GREEN), 'r': (LRED, RED),
        'p': (LPURPLE, PURPLE), 'n': (LIGHT, LINE), 'y': (YELLOW, '#b45309'), 'w': ('#ffffff', LINE)}
MARK = {c: 'a%d' % i for i, c in enumerate([INK, GREY, LINE, BLUE, ORANGE, GREEN, RED, PURPLE])}
FIGS = {}

def fig(path, w, h):
    """Register a drawing function. path is 'chapter/name', w and h are the size."""
    def reg(fn):
        FIGS[path] = (fn, w, h); return fn
    return reg

class Svg:
    def __init__(s, w, h): s.w, s.h, s.o = w, h, []
    def t(s, x, y, text, size=15, c=INK, a='middle', b=False, mono=False, rot=0):
        fam = 'Consolas,Menlo,monospace' if mono else 'Segoe UI,Helvetica,Arial,sans-serif'
        for i, ln in enumerate(str(text).split('\n')):
            yy = y + i * size * 1.3
            s.o.append('<text x="%g" y="%g" font-family="%s" font-size="%g" fill="%s" text-anchor="%s"%s%s xml:space="preserve">%s</text>' % (
                x, yy, fam, size, c, a, ' font-weight="600"' if b else '',
                ' transform="rotate(%g %g %g)"' % (rot, x, yy) if rot else '', escape(ln)))
    def r(s, x, y, w, h, k='n', label=None, size=15, rx=6, sub=None, b=True, mono=False, lw=1.6, dash=None, fill=None, stroke=None):
        f, st = PAIR[k]
        s.o.append('<rect x="%g" y="%g" width="%g" height="%g" rx="%g" fill="%s" stroke="%s" stroke-width="%g"%s/>' % (
            x, y, w, h, rx, fill or f, stroke or st, lw, ' stroke-dasharray="%s"' % dash if dash else ''))
        if label is not None:
            n = len(label.split('\n')); m = len(sub.split('\n')) if sub else 0
            tot = n * size * 1.3 + m * 13 * 1.3
            y0 = y + h / 2 - tot / 2 + size
            s.t(x + w / 2, y0, label, size, b=b, mono=mono)
            if sub: s.t(x + w / 2, y0 + n * size * 1.3 - 1, sub, 13, GREY)
    def l(s, pts, c=INK, w=2, arrow=False, dash=None, both=False):
        m = MARK[c] if (arrow or both) else ''
        s.o.append('<polyline points="%s" fill="none" stroke="%s" stroke-width="%g" stroke-linejoin="round"%s%s%s/>' % (
            ' '.join('%g,%g' % p for p in pts), c, w, ' stroke-dasharray="%s"' % dash if dash else '',
            ' marker-end="url(#%s)"' % m if arrow or both else '', ' marker-start="url(#%s)"' % m if both else ''))
    def path(s, d, c=INK, w=2, fill='none', arrow=False, dash=None):
        s.o.append('<path d="%s" fill="%s" stroke="%s" stroke-width="%g"%s%s/>' % (d, fill, c, w,
            ' marker-end="url(#%s)"' % MARK[c] if arrow else '', ' stroke-dasharray="%s"' % dash if dash else ''))
    def c(s, x, y, r, k='n', fill=None, stroke=None, lw=1.6):
        f, st = PAIR[k]
        s.o.append('<circle cx="%g" cy="%g" r="%g" fill="%s" stroke="%s" stroke-width="%g"/>' % (x, y, r, fill or f, stroke or st, lw))
    def dot(s, x, y, c=INK, r=4): s.c(x, y, r, fill=c, stroke=c)
    def num(s, x, y, n, c=ORANGE):
        s.c(x, y, 12, fill=c, stroke=c); s.t(x, y + 5, n, 14, '#ffffff', b=True)
    def dim(s, x1, x2, y, text, c=GREY, up=True):
        """horizontal dimension line"""
        s.l([(x1, y), (x2, y)], c, 1.5, both=True); s.t((x1 + x2) / 2, y - 7 if up else y + 18, text, 13, c)
    def vdim(s, x, y1, y2, text, c=GREY, a='start'):
        s.l([(x, y1), (x, y2)], c, 1.5, both=True); s.t(x + (8 if a == 'start' else -8), (y1 + y2) / 2 + 5, text, 13, c, a)
    def wave(s, x, y, bits, step, h=26, c=BLUE, w=2.2, slope=3):
        """bits: string of 0 and 1, y is the top. '.' repeats the last value."""
        pts, last = [], None
        for i, b in enumerate(bits):
            b = last if b == '.' else b
            yy = y if b == '1' else y + h
            if last is not None and b != last: pts += [(x + i * step - slope / 2, y if last == '1' else y + h), (x + i * step + slope / 2, yy)]
            elif last is None: pts.append((x, yy))
            last = b
        pts.append((x + len(bits) * step, y if last == '1' else y + h)); s.l(pts, c, w)
    def bus(s, x1, x2, y, text, h=26, k='b', size=13):
        f, st = PAIR[k]; m = y + h / 2
        s.path('M%g,%g L%g,%g L%g,%g L%g,%g L%g,%g L%g,%g Z' % (x1, m, x1 + 5, y, x2 - 5, y, x2, m, x2 - 5, y + h, x1 + 5, y + h), st, 1.6, f)
        s.t((x1 + x2) / 2, m + 5, text, size)
    # symbols, x and y are the top left corner
    def ff(s, x, y, name='', k='b', w=64, h=76, d='D', q='Q'):
        s.r(x, y, w, h, k, rx=3); s.t(x + 7, y + 25, d, 13, a='start'); s.t(x + w - 7, y + 25, q, 13, a='end')
        s.path('M%g,%g l10,7 l-10,7' % (x, y + h - 25), PAIR[k][1], 1.6)
        if name: s.t(x + w / 2, y - 8, name, 14, b=True)
    def buf(s, x, y, w=34, h=34, k='o', inv=False):
        f, st = PAIR[k]; s.path('M%g,%g l0,%g l%g,%g Z' % (x, y, h, w, -h / 2.0), st, 1.6, f)
        if inv: s.c(x + w + 5, y + h / 2.0, 5, k, fill='#ffffff')
    def and2(s, x, y, w=46, h=40, k='g', inv=False):
        f, st = PAIR[k]; s.path('M%g,%g h%g a%g,%g 0 0 1 0,%g h%g Z' % (x, y, w - h / 2.0, h / 2.0, h / 2.0, h, -(w - h / 2.0)), st, 1.6, f)
        if inv: s.c(x + w + 5, y + h / 2.0, 5, k, fill='#ffffff')
    def or2(s, x, y, w=48, h=40, k='g', inv=False):
        f, st = PAIR[k]
        s.path('M%g,%g q%g,%g 0,%g q%g,0 %g,%g q%g,%g %g,%g Z' % (x, y, w * .28, h / 2.0, h, w * .7, w, -h / 2.0, -w * .3, -h / 2.0, -w, -h / 2.0), st, 1.6, f)
        if inv: s.c(x + w + 5, y + h / 2.0, 5, k, fill='#ffffff')
    def mux(s, x, y, w=30, h=70, k='g'):
        f, st = PAIR[k]; s.path('M%g,%g l%g,14 v%g l%g,14 Z' % (x, y, w, h - 28, -w), st, 1.6, f)
    def cloud(s, x, y, w, h, label='logic', k='g'):
        s.r(x, y, w, h, k, label, rx=h / 2.0)
    def gnd(s, x, y, c=INK):
        for i, d in enumerate((14, 9, 4)): s.l([(x - d, y + i * 5), (x + d, y + i * 5)], c, 2)
    def fet(s, x, y, p=False, c=INK):
        """transistor with the channel at x, from y to y+60, gate to the left"""
        s.l([(x, y), (x, y + 16), (x - 12, y + 16), (x - 12, y + 44), (x, y + 44), (x, y + 60)], c, 2.2)
        s.l([(x - 19, y + 16), (x - 19, y + 44)], c, 2.6)
        if p: s.c(x - 25, y + 30, 5, fill='#ffffff', stroke=c, lw=2); s.l([(x - 30, y + 30), (x - 44, y + 30)], c, 2)
        else: s.l([(x - 19, y + 30), (x - 44, y + 30)], c, 2)
    def save(s, path):
        defs = ''.join('<marker id="%s" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10 Z" fill="%s"/></marker>' % (i, c) for c, i in MARK.items())
        body = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %g %g" width="%g" height="%g"><defs>%s</defs><rect x="0.5" y="0.5" width="%g" height="%g" rx="10" fill="#ffffff" stroke="#e2e8f0"/>\n%s\n</svg>\n' % (
            s.w, s.h, s.w, s.h, defs, s.w - 1, s.h - 1, '\n'.join(s.o))
        ch, name = path.split('/'); d = os.path.join(DOCS, ch, 'images'); os.path.isdir(d) or os.makedirs(d)
        with open(os.path.join(d, name + '.svg'), 'w', encoding='utf8', newline='\n') as f: f.write(body)
