"""The free way to synthesize. Called by scripts/synth.sh when Genus is missing, or with SYN=yosys.
SYN_RUNS holds "number|top|ns|parameter|files;" for every run."""
import os, re, shutil, subprocess, sys
LIB = os.environ['SC'] + '/lib/sky130_fd_sc_hd__ss_100C_1v60.lib'
YOSYS = shutil.which('yosys') or shutil.which('yowasp-yosys') or sys.exit('Error: neither genus nor yosys found. See docs/appendix/free_tools.md')

for run in os.environ['SYN_RUNS'].strip(';').split(';'):
    num, top, ns, par, files = run.split('|')
    if os.name == 'nt': files = re.sub(r'(^| )/([a-z])/', r'\1\2:/', files)       # Git Bash on Windows
    name = ('%s_%s_%s' % (top, par.replace('=', ''), ns)).replace('_-_', '_')
    os.makedirs(name, exist_ok=True)
    with open(name + '/abc.constr', 'w') as f: f.write('set_driving_cell sky130_fd_sc_hd__inv_2\nset_load 10.0\n')      # fF
    ps = float(ns) * 1000
    # ABC maps the logic for speed first, then saves area where the time limit allows it, then prints the slowest path
    with open(name + '/abc.script', 'w') as f:
        f.write('strash\nifraig\nscorr\ndc2\ndch -f\nmap -B 0.9 -D %g\ntopo\nbuffer -c\nupsize -D %g\ndnsize -D %g\nstime -p\n' % (ps, ps, ps))
    chparam = '' if par == '-' else '-chparam ' + par.replace('=', ' ')
    script = ['read_verilog -sv ' + files, 'hierarchy -check -top %s %s' % (top, chparam), 'synth -flatten -top ' + top, 'rename -top ' + top,
              'dfflibmap -liberty ' + LIB, 'abc -liberty %s -constr %s/abc.constr -script %s/abc.script' % (LIB, name, name),
              'opt_clean -purge', 'tee -o %s/gates.rpt stat -liberty %s' % (name, LIB), 'write_verilog -noattr %s/netlist.v' % name]
    r = subprocess.run([YOSYS, '-p', '; '.join(script)], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, universal_newlines=True)
    with open(name + '/yosys.log', 'w') as f: f.write(r.stdout)
    if r.returncode: print(r.stdout[-1500:]); continue
    gates = open(name + '/gates.rpt').read()
    area = float(re.findall(r'Chip area for .*: *([\d.]+)', gates)[-1])
    cells = {}
    for a, b in re.findall(r'^ +(sky130_\S+) +(\d+)|^ +\d+ +[\d.E+]+ +(?=sky130)', gates, flags=re.M):
        if a: cells[a] = int(b)
    for n, c in re.findall(r'^ +(\d+) +[\d.eE+]+ +(sky130_\S+)', gates, flags=re.M): cells[c] = int(n)
    delay = re.findall(r'Delay = *([\d.]+) ps', r.stdout)
    ff = sum(n for c, n in cells.items() if re.search('__(df|edf|sdf|dl[xcr])', c))
    row = '%-18s %-8s %8s %10.0f %10s %7d %6d\n' % (top, par, ns, area, '%.2f' % (float(delay[-1]) / 1000) if delay else '-', sum(cells.values()), ff)
    with open('row_%s.txt' % num, 'w') as f: f.write(row)
