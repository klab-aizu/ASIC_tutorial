"""Compare a translation with the English guides:  python3 scripts/lib/check_translation.py [vi]
Every translated file starts with <!-- en: COMMIT -->, the commit of the English text it was made from.
Errors: code blocks that differ, broken links, English text that has changed since then."""
from __future__ import print_function
import glob, io, os, re, subprocess, sys
import sys
sys.stdout.reconfigure(encoding="utf8")  # for Windows
os.chdir(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
lang = sys.argv[1] if len(sys.argv) > 1 else 'vi'; bad = done = 0; todo = []
def read(p): return io.open(p, encoding='utf8').read()
def git(*a):
    p = subprocess.Popen(('git',) + a, stdout=subprocess.PIPE, stderr=subprocess.STDOUT); out = p.communicate()[0]
    return p.returncode, out.decode('utf8', 'replace').strip()
def error(p, text):
    global bad; bad += 1; print('%s: %s' % (p, text))
BLOCK = re.compile(r'^```.*?^```', re.S | re.M)
def code(t): return BLOCK.findall(t)
def inline(t): return set(re.findall(r'`([^`\n]+)`', BLOCK.sub('', t)))
def links(t): return re.findall(r'\]\(([^)#\s]+)', re.sub(r'`[^`\n]*`', '', BLOCK.sub('', t)))

root = 'docs/' + lang; pairs = [('README.md', 'README.%s.md' % lang)]
for p in sorted(glob.glob('docs/[0-9]*/*.md') + glob.glob('docs/appendix/*.md')): pairs.append((p.replace('\\', '/'), root + p.replace('\\', '/')[4:]))
for en, tr in pairs:
    if not os.path.exists(tr): todo.append(en); continue
    done += 1; a = read(en); b = read(tr); m = re.match(r'<!-- en: ([0-9a-f]{7,40}) -->\n', b)
    if not m: error(tr, 'the first line must be <!-- en: COMMIT -->')
    else:
        status, out = git('diff', '--stat', m.group(1), '--', en)
        if status: error(tr, 'commit %s is not known here' % m.group(1))
        elif out: error(tr, 'the English text has changed. See: git diff %s -- %s' % (m.group(1), en))
    x, y = code(a), code(b)
    if len(x) != len(y): error(tr, '%d code blocks, the English guide has %d' % (len(y), len(x)))
    else:
        for i, (p, q) in enumerate(zip(x, y)):
            if p != q: error(tr, 'code block %d is different: %s' % (i + 1, q.split('\n')[1][:60]))
    for w in sorted(inline(a) ^ inline(b)): print('%s: note: `%s` is only in the %s text' % (tr, w, 'English' if w in inline(a) else 'translated'))
    if len(links(a)) != len(links(b)) and en != 'README.md': error(tr, '%d links, the English guide has %d' % (len(links(b)), len(links(a))))
    if a.count('\n#') != b.count('\n#') - (1 if m else 0): error(tr, 'the headings do not match')
for p in sorted(glob.glob(root + '/*.md') + [t for _, t in pairs if os.path.exists(t)]):
    p = p.replace('\\', '/')
    for l in links(read(p)):
        if l.startswith('http'): continue
        q = os.path.normpath(os.path.join(os.path.dirname(p), l)).replace('\\', '/')
        if not os.path.exists(q): error(p, 'broken link ' + l)
        elif q.endswith('.md') and q != 'README.md' and not q.startswith(root) and os.path.exists(root + q[4:]): error(p, 'links to the English guide, but a translation exists: ' + l)
print('%d of %d files translated, %d errors' % (done, len(pairs), bad))
if '-v' in sys.argv: print('Missing:\n  ' + '\n  '.join(todo))
sys.exit(bad > 0)
