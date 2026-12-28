# Данные порта Spelunker из образа памяти Atari.
# python3 -I tools/gen_data.py ../unpacked gen
#   gen/img.c, gen/img.h — таблицы $0400-$3BFF (блоками по 64 байта: данные
#                          и байты кода, которые игра читает как данные);
#   gen/*.BIN            — страницы карт и заставки для загрузчика (files.h).
import sys, os, struct
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'tools'))
from trace6502 import Tracer

U, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)
M = bytearray(open(os.path.join(U, 'spelunker_mem64k.bin'), 'rb').read())
CS = open(os.path.join(U, 'charset_3C00-3FFF.bin'), 'rb').read()
M[0x3C00:0x4000] = CS

# ------------------------------------------------------------------ образ
t = Tracer(M, [(0x0400, 0x3C00)], {0xE474})
t.run([0x3503, 0x2B65, 0x2C22, 0x2C84, 0x045E])
code = set()
for a, n in t.code.items():
    code.update(range(a, a + n))
need = set(a for a in range(0x0400, 0x3C00) if a not in code)
need.update(range(0x05DA, 0x06DA))   # L0601: LDA L05DA,X
need.update(range(0x1199, 0x11A1))   # L106F: кадр анимации из байтов кода
need.update(range(0x2F31, 0x2F32))   # L2F1D: LDA L2F31,X
need -= set(range(0x3B85, 0x3C00))   # остатки загрузчика XEX
need -= set(range(0x3500, 0x3C00))   # заставка — в своём оверлее
need -= set(range(0x0740, 0x08C0))   # StatusFont: копия в $9800 (MAP?B) и в ядре
blocks = sorted(set(a >> 6 for a in need))
# Размещение в странице PG_GAME: первые блоки — в сегменте 7 (0170000, 3,5 КБ),
# остальные — в конце окна (до 0160000); адреса известны при сборке, M(a) —
# абсолютный адрес БК.
SEG7, SEG7_N = 0o170000, 0o7000 // 64
while blocks[SEG7_N] == blocks[SEG7_N - 1] + 1:   # граница — только на разрыве данных
    SEG7_N -= 1
at = {}
part7 = bytearray(); partw = bytearray()
nw = len(blocks) - SEG7_N
WBASE = 0o160000 - nw * 64
for k, b in enumerate(blocks):
    if k < SEG7_N:
        at[b] = SEG7 + len(part7); part7 += M[b << 6:(b + 1) << 6]
    else:
        at[b] = WBASE + len(partw); partw += M[b << 6:(b + 1) << 6]
# указатели эффектов $1D22/$1D60 (31 + 31 слово) адресами БК — в хвост сегмента 7:
# hiasm.s берёт адрес таблицы без пересчёта IMGP (таблицы игра не меняет)
def bk(a):
    return at[a >> 6] + (a & 63)
SNDP = SEG7 + len(part7)
for t in (0x1D22, 0x1D60):
    for i in range(31):
        part7 += struct.pack('<H', bk(M[t + 2 * i] | M[t + 2 * i + 1] << 8))
assert len(part7) <= 0o7000
NB = 0x3C00 >> 6
with open(os.path.join(OUT, 'img.h'), 'w') as f:
    f.write('// Создано tools/gen_data.py: таблицы образа $0400-$3BFF блоками по 64 байта\n'
            '#pragma once\n#include <stdint.h>\n\n')
    f.write('constexpr uint16_t IMGW_BASE = 0%o; /**< часть в окне страницы PG_GAME: до 0160000 */\n' % WBASE)
    f.write('/** адрес БК блока $0400-$3BFF (0 — блока нет) */\n')
    f.write('static const uint16_t img_at[%d] =\n{\n' % (NB - 0x10))
    vals = ['0%06o' % at[b] if b in at else '0' for b in range(0x10, NB)]
    for i in range(0, len(vals), 8):
        f.write('    ' + ', '.join(vals[i:i + 8]) + ',\n')
    f.write('};\n')
    f.write('#ifdef HOST\nextern uint8_t bkmem[65536];\n'
            '#define M(a) (bkmem[img_at[((uint16_t)((a) << 2) >> 8) - 0x10] + ((a) & 63)])\n#else\n'
            '/** байт образа по адресу Atari (адрес — константа: свёртывается в абсолютный) */\n'
            '/* индекс — (a << 2) >> 8, а не a >> 6: сдвиг на 6 gcc делает циклом */\n#define M(a) (*(uint8_t *)(img_at[((uint16_t)((a) << 2) >> 8) - 0x10] + ((a) & 63)))\n#endif\n'
            '/** таблица по адресу Atari: T(0x113B)[x] (таблица не пересекает границу частей) */\n'
            '#define T(a) (&M(a))\n')
IMG_PARTS = ((part7, SEG7), (partw, WBASE))
# для ассемблера: адреса блоков и макрос ATA имя, адрес_Atari (адрес БК байта образа);
# img_ptr — по байту на блок: адрес = IMGB_BASE + байт * 64 (0 — блока нет)
IMGB_BASE = WBASE - 64
with open(os.path.join(OUT, 'img.inc'), 'w') as f:
    f.write('/ Создано tools/gen_data.py: адреса БК таблиц образа $0400-$3BFF для ассемблера\n')
    f.write('IMGB_BASE = 0%o\n' % IMGB_BASE)
    f.write('SNDP_F = 0%o\nSNDP_C = 0%o\n' % (SNDP, SNDP + 62))
    for b in sorted(at):
        f.write('img_%d = 0%o\n' % (b, at[b]))
    f.write('.macro ATA2 sym, b, o\n\t\\sym = img_\\b + \\o\n.endm\n'
            '.macro ATA sym, a\n\t.altmacro\n\tATA2 \\sym, %((\\a) >> 6), %((\\a) & 63)\n\t.noaltmacro\n.endm\n')
with open(os.path.join(OUT, 'imgb.s'), 'w') as f:
    f.write('/ Создано tools/gen_data.py: блок $0400-$3BFF -> (адрес БК - IMGB_BASE) / 64\n\t.data\n\t.globl _img_b\n_img_b:\n')
    vals = []
    for b in range(0x10, NB):
        v = 0
        if b in at:
            d = at[b] - IMGB_BASE
            assert d % 64 == 0 and 0 < d // 64 < 256
            v = d // 64
        vals.append(v)
    for i in range(0, len(vals), 16):
        f.write('\t.byte ' + ', '.join('0%o' % v for v in vals[i:i + 16]) + '\n')
open(os.path.join(OUT, 'img.mk'), 'w').write('IMGW_BASE=0o%o\n' % WBASE)

# ------------------------------------------------------- MakeRowTab, шрифт
from cpu6502 import CPU
R = bytearray(M)
c = CPU(R)
c.pc = 0x0403
c.push(0xFF); c.push(0xFE)              # возврат на $FFFF
while c.pc != 0xFFFF:
    c.step()
rows = [R[0xBC00 + 2 * i] | R[0xBC01 + 2 * i] << 8 for i in range(216)]
def ctab(f, decl, data, w=16):
    f.write(decl + ' =\n{\n')
    for i in range(0, len(data), w):
        f.write('    ' + ','.join('0x%02X' % x for x in data[i:i + w]) + ',\n')
    f.write('};\n')
with open(os.path.join(OUT, 'tabs.c'), 'w') as f:
    f.write('// Создано tools/gen_data.py\n#include <stdint.h>\n\n')
    f.write('/** $BC00: адреса строк карты (MakeRowTab) */\nconst uint16_t rowtab[216] =\n{\n')
    for i in range(0, 216, 8):
        f.write('    ' + ', '.join('0x%04X' % r for r in rows[i:i + 8]) + ',\n')
    f.write('};\n\n/** StatusFont $073F: шрифт строки состояния (ANTIC 4 и 7) */\n')
    ctab(f, 'const uint8_t statfont[512]', M[0x073F:0x093F])
with open(os.path.join(OUT, 'ttab.c'), 'w') as f:   # оверлей PIC (музыка заставки)
    f.write('// Создано tools/gen_data.py\n#include <stdint.h>\n\n/** $3701-$392E: таблицы и мелодия заставки */\n')
    ctab(f, 'const uint8_t title_tab[%d]' % (0x392F - 0x3701), M[0x3701:0x392F])
with open(os.path.join(OUT, 'charset0.c'), 'w') as f:
    f.write('// Создано tools/gen_data.py (только для стенда: на БК — в странице MAP?B)\n#include <stdint.h>\n\n')
    ctab(f, '/** исходный набор символов $3C00-$3FFF */\nconst uint8_t charset0[1024]', CS)

# ------------------------------------------------------------------ карты
# Окно СМК 0120000: страница A — $4000-$7FFF, страница B — $8000-$99FF
# ($9800-$99FF — копия StatusFont, как после GameStart: строки 214-215 карты).
import struct
def write(name, b, addr=0o120000):
    # с заголовком .BIN (адрес, длина): mkandos.py переносит его в каталог ANDOS
    open(os.path.join(OUT, name), 'wb').write(struct.pack('<HH', addr, len(b)) + bytes(b))
sf = M[0x073F:0x093F]
for n in (0, 2):
    ov = open(os.path.join(U, 'ovl%d_4000-97FF.bin' % n), 'rb').read()
    a = ov[:0x4000]
    b = ov[0x4000:0x5800] + sf + CS      # + исходный набор символов (окно +015000)
    write('MAP%dA1' % n, a[:0x3000])
    write('MAP%dA2' % n, a[0x3000:], 0o150000)
    write('MAP%dB' % n, b)

write('IMG7', IMG_PARTS[0][0], IMG_PARTS[0][1])
write('IMGW', IMG_PARTS[1][0], IMG_PARTS[1][1])

# ------------------------------------------------------------------ заставка
# Режим E Atari (2 бита на точку, левая точка — старшие разряды) -> байт
# цветного режима БК (левая точка — младшие разряды), цвета по таблице.
TPAL = (0, 1, 2, 3)    # COLBK, PF0, PF1, PF2 -> коды точек БК
def bkbyte(v):
    r = 0
    for i in range(4):
        r |= TPAL[(v >> (6 - 2 * i)) & 3] << (2 * i)
    return r
title = M[0xA000:0xAFF0] + M[0xB000:0xB938]
write('TITLE', bytes(bkbyte(v) for v in title))

# сводка
print('образ: сегмент 7 — %d байт, окно — %d байт с 0%o' % (len(part7), len(partw), WBASE))
