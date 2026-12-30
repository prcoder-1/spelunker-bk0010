# Таблицы оверлея TI готовыми данными: столкновения (coll.c, без кода coll_init на БК), exp4, nab
# и файл RENDER.DAT — таблицы сегмента 7 страницы TI с 0174000 (PPM, PPC, CONV, CK, CB, ISA; как в ti.c).
# Рядом с colltab.c — anim.h: список анимированных символов для ядра (screen.c) и стенда (coll.c).
# python3 -I tools/mkcoll.py gen/colltab.c gen/RENDER.DAT
import os, struct, sys

# символы, глифы которых меняет игра (вывод отслеживает их клетки)
ANIM = [1, 2, 3, 4, 5, 6, 7, 8, 0x0C, 0x1A, 0x1B, 0x1C, 0x1D, 0x2F, 0x30,
        0x40, 0x41, 0x42, 0x43, 0x44, 0x45, 0x46, 0x47, 0x48, 0x49, 0x4A, 0x4B,
        0x5D, 0x5E, 0x5F, 0x66, 0x75, 0x7B, 0x7C, 0x7D, 0x7E, 0x7F]
t2 = [0] * 256; t12 = [0] * 256; tany = [0] * 256; gflag = [0] * 256
for g in range(256):
    for q in range(4):
        px = (g >> (6 - 2 * q)) & 3; b = 8 >> q
        if px == 2: t2[g] |= b
        if px in (1, 2): t12[g] |= b
        if px: tany[g] |= b
        gflag[g] |= (0, 0x10, 0x20, 0x40)[px]
        tany[g] |= (0, 0x10, 0x20, 0x40)[px]   # старшая тетрада tany — gflag (pf_hit смотрит только младшую)
isanim = [0] * 128
for i, c in enumerate(ANIM): isanim[c] = i + 1
bsh = []
for k in range(11):
    bsh.append([((d >> (7 - k)) & 15) if k <= 7 else ((d << (k - 7)) & 15) for d in range(256)])

# ti.c: цвета поля pfcol и спрайтов SP_P0, SP_P1, SP_P01
PFCOL = [0, 3, 3, 2, 1]
SP_P0, SP_P1, SP_P01 = 2, 3, 1
ppm = [0] * 256; ppc = [0] * 256
for x in range(256):
    for q in range(4):
        b = 8 >> q; col = 0
        if x & (b << 4): col = SP_P0
        if x & b: col = SP_P01 if col else SP_P1
        if col: ppm[x] |= 3 << (2 * q); ppc[x] |= col << (2 * q)
conv = [[0] * 256, [0] * 256]
for v in range(256):
    for p in range(4):
        px = (v >> (6 - 2 * p)) & 3
        conv[0][v] |= PFCOL[px] << (2 * p)
        conv[1][v] |= PFCOL[4 if px == 3 else px] << (2 * p)
ck = [c >> 3 for c in range(128)]; cb = [1 << (c & 7) for c in range(128)]
isa = [isanim[x & 0x7F] for x in range(256)]
exp4 = [sum(3 << (2 * q) for q in range(4) if m & (8 >> q)) for m in range(16)]
nab = [sum(1 << b for b in range(8) if not isanim[8 * k + b]) for k in range(16)]

def arr(name, v):
    s = ',\n'.join('    ' + ', '.join('%d' % x for x in v[i:i + 16]) for i in range(0, len(v), 16))
    return '%s =\n{\n%s\n};\n' % (name, s)

with open(sys.argv[1], 'w') as f:
    f.write('// Создано tools/mkcoll.py: таблицы coll.c (как coll_init на стенде)\n')
    assert len(ANIM) == 37
    f.write(arr('uint8_t t2[256]', t2) + arr('uint8_t t12[256]', t12) + arr('uint8_t tany[256]', tany))
    # gflag (старшая тетрада tany) и isanim на БК отдельно не нужны (только стенду)
    f.write('uint8_t bsh[11][256] =\n{\n')
    for k in range(11):
        f.write('  {\n%s\n  },\n' % ',\n'.join('    ' + ', '.join('%d' % x for x in bsh[k][i:i + 16]) for i in range(0, 256, 16)))
    f.write('};\n')
    f.write(arr('uint8_t exp4[16]', exp4) + arr('uint8_t nab[16] __attribute__((aligned(2)))', nab))
with open(os.path.join(os.path.dirname(sys.argv[1]), 'anim.h'), 'w') as f:
    f.write('// Создано tools/mkcoll.py: символы, глифы которых меняет игра\n#pragma once\n')
    f.write('constexpr uint8_t NANIM = %d;\n#define ANIM_CHARS %s\n' % (len(ANIM), ', '.join('0x%02X' % c for c in ANIM)))
# PPM, PPC — со сдвигом на 128: pa (tiasm.s) берёт их с середины индексом со знаком
rot = lambda t: t[128:] + t[:128]
ti7 = bytes(rot(ppm) + rot(ppc) + rot(conv[0]) + rot(conv[1]) + ck + cb + isa)
assert len(ti7) == 0o3000
open(sys.argv[2], 'wb').write(struct.pack('<HH', 0o174000, len(ti7)) + ti7)   # заголовок .BIN: адрес, длина
