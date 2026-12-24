"""Test the solutions in the guides:  python3 scripts/lib/test_solutions.py [part of a file name] [--synth]
Takes every code block that starts with "// labs/..." from docs/, puts it into a copy of the labs in
work/solutions, and runs its testbench there. --synth also checks the budgets."""
import glob, io, os, re, shutil, subprocess, sys
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); os.chdir(ROOT)
args = [a for a in sys.argv[1:] if a != '--synth']; bad = 0; budget = {}
W = 'work/solutions'; shutil.rmtree(W, ignore_errors=True); os.makedirs(W); shutil.copytree('labs', W + '/labs'); shutil.copytree('scripts', W + '/scripts')
env = dict(os.environ, TUT_ROOT=(ROOT + '/' + W).replace('\\', '/'))
for guide in sorted(glob.glob('docs/*/*.md')):
    text = io.open(guide, encoding='utf8').read()
    for path, code in re.findall(r'```systemverilog\n// (labs/\S+\.sv)\n(.*?)```', text, flags=re.S):
        if args and args[0] not in path: continue
        old = io.open(path, encoding='utf8').read() if os.path.exists(path) else ''; first = False
        limit = re.search(r'// budget:.*? ([\d.]+) um2, .* limit ([\d.]+) ns', old)
        if limit: budget.setdefault(limit.group(2), []).append(path); code = limit.group(0) + '\n' + code
        needs = re.search(r'^// needs:.*', old, flags=re.M)
        if needs and needs.group(0) not in code: code = needs.group(0) + '\n' + code
        with io.open(W + '/' + path, 'w', encoding='utf8', newline='\n') as f: f.write(code)
        script = 'grade_tb.sh' if os.path.basename(path).startswith('tb_') else 'sim.sh'      # a testbench has to find all bugs
        for when, cwd, e in (('before', ROOT, dict(env, TUT_ROOT=ROOT.replace('\\', '/'))), ('after', W, env)):
            if when == 'before' and not old: continue
            p = subprocess.Popen(['bash', 'scripts/' + script, path], cwd=cwd, env=e, stdout=subprocess.PIPE, stderr=subprocess.STDOUT); out = p.communicate()[0].decode('utf8', 'replace')
            ok = p.returncode == 0 if script == 'grade_tb.sh' else 'RESULT: PASS' in out
            if when == 'before': first = ok
        bad += not ok
        print('%-50s with TODO: %-5s solution: %s' % (path, 'PASS' if first else 'fail', 'PASS' if ok else 'FAIL\n' + out)); sys.stdout.flush()
if '--synth' in sys.argv:
    for limit, files in budget.items(): bad += subprocess.call(['bash', 'scripts/synth.sh'] + files + [limit], cwd=W, env=env) != 0
sys.exit(bad > 0)
