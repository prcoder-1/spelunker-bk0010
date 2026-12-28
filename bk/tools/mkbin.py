#!/usr/bin/env python3
"""a.out (pdp11) -> .BIN БК: заголовок (адрес, длина) + text + data; bss не пишется.
mkbin.py --check file.out START LIMIT — проверить, что образ с bss кончается не дальше LIMIT;
mkbin.py --above file.out SYMBOL ADDR — что символ не ниже ADDR."""
import os, struct, sys
if sys.argv[1] == '--check':
    # mkbin.py --check file.out START LIMIT: образ с bss от START кончается не дальше LIMIT
    d = open(sys.argv[2], 'rb').read()
    _, t, dd, b = struct.unpack('<4H', d[:8])
    end = int(sys.argv[3], 0) + t + dd + b
    lim = int(sys.argv[4], 0)
    if end > lim:
        sys.exit('ПРЕДЕЛ: %s кончается на %06o > %06o' % (sys.argv[2], end, lim))
    sys.exit(0)
if sys.argv[1] == '--above':
    # mkbin.py --above file.out SYMBOL ADDR: символ не ниже ADDR
    import subprocess
    out = subprocess.run(['pdp11-aout-nm', sys.argv[2]], capture_output=True, text=True, check=True).stdout
    a = [int(l.split()[0], 16) for l in out.splitlines() if l.split()[-1:] == [sys.argv[3]]]
    lim = int(sys.argv[4], 0)
    if not a or a[0] < lim:
        sys.exit('ПРЕДЕЛ: %s в %s с %s < %06o' % (sys.argv[3], sys.argv[2], '%06o' % a[0] if a else '?', lim))
    sys.exit(0)
if sys.argv[1] == '--split':
    # mkbin.py --split file.out PREFIX ADDR LIMIT: PREFIX1, PREFIX2 ... по LIMIT байт;
    # у PREFIX с расширением номер — перед ним: X.OVL -> X1.OVL, X2.OVL
    d = open(sys.argv[2], 'rb').read()
    t, dd = struct.unpack('<2H', d[2:6])
    body = d[16:16 + t + dd]
    addr, lim = int(sys.argv[4], 0), int(sys.argv[5], 0)
    stem, ext = os.path.splitext(sys.argv[3])
    k = 0
    while k * lim < len(body) or k < 2:
        part = body[k * lim:(k + 1) * lim] or bytes(2)
        a = addr + k * lim
        name = '%s%d%s' % (stem, k + 1, ext)
        open(name, 'wb').write(struct.pack('<HH', a, len(part)) + part)
        print('%s: %06o..%06o (%d байт)' % (name, a, a + len(part), len(part)))
        k += 1
    sys.exit(0)
src, dst = sys.argv[1], sys.argv[2]
d = open(src, 'rb').read()
magic, tsize, dsize, bsize, ssize, entry = struct.unpack('<6H', d[:12])
body = d[16:16 + tsize + dsize]
addr = int(sys.argv[3], 0) if len(sys.argv) > 3 else 0o1000
open(dst, 'wb').write(struct.pack('<HH', addr, len(body)) + body)
print('%s: %06o..%06o (%d байт), bss %d, конец %06o' % (dst, addr, addr + len(body), len(body), bsize, addr + len(body) + bsize))
