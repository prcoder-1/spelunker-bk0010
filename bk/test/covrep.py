# Непокрытый стендом код оригинала: диапазоны с ближайшей меткой
# python3 -I covrep.py cov1.txt cov2.txt ...
import sys, os, re
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'tools'))
from trace6502 import Tracer
U = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'unpacked')
M = bytearray(open(os.path.join(U, 'spelunker_mem64k.bin'), 'rb').read())
t = Tracer(M, [(0x0400, 0x3C00)], {0xE474})
t.run([0x2964, 0x2B65, 0x2C22])
code = dict(t.code)
cov = set()
for fn in sys.argv[1:]:
    cov.update(int(x, 16) for x in open(fn).read().split())
lab = {}
asm = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'disasm', 'spelunker.asm')).read().split('\n')
cur = None
for ln in asm:
    m = re.match(r'^([A-Za-z_]\w*):', ln)
    if m: cur = m.group(1); continue
    m = re.search(r';\s*([0-9A-F]{4})\s*$', ln)
    if m and cur:
        lab.setdefault(int(m.group(1), 16), cur); cur = None
labs = sorted(lab.items())
def near(a):
    best = None
    for x, n in labs:
        if x <= a: best = (x, n)
        else: break
    return '%s+%X' % (best[1], a - best[0]) if best else '?'
miss = sorted(a for a in code if a not in cov and a < 0x3500)
runs = []
for a in miss:
    if runs and a - runs[-1][1] <= 3: runs[-1][1] = a
    else: runs.append([a, a])
tot = len([a for a in code if a < 0x3500])
print('команд: %d, не покрыто: %d' % (tot, len(miss)))
for a, b in runs:
    print('$%04X-$%04X  %s' % (a, b, near(a)))
