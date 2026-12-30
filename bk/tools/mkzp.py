# Поля нулевой страницы Atari и коды клавиш KB_* для ассемблера — из atari.h
# (#define ИМЯ zp[0xNN], #define ИМЯ (zp + 0xNN), KB_ИМЯ = 0xNN)
# python3 -I tools/mkzp.py atari.h gen/zp.inc
import re, sys

src, out = sys.argv[1], sys.argv[2]
rx = re.compile(r'#define\s+(\w+)\s+(?:zp\[0x([0-9A-Fa-f]+)\]|\(zp \+ 0x([0-9A-Fa-f]+)\))')
fields = []
for line in open(src, encoding='utf-8'):
    m = rx.match(line)
    if m: fields.append((m.group(1), int(m.group(2) or m.group(3), 16)))
    fields += [(n, int(v, 16)) for n, v in re.findall(r'\b(KB_\w+) = 0x([0-9A-Fa-f]+)', line)]
assert len(fields) > 50 and len({n for n, _ in fields}) == len(fields)
with open(out, 'w') as f:
    f.write('/ Создано tools/mkzp.py из atari.h: смещения полей zp (HI — _zp+ИМЯ, TI — ZK+ИМЯ), KB_*\n')
    for n, a in fields: f.write('%s = 0%o\t\t/ $%02X\n' % (n, a, a))
