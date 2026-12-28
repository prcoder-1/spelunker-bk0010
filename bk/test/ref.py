# Оригинал на эмуляторе 6502 по журналу стенда host.c; сравнение состояний покадрово.
# python3 -I test/ref.py log.bin <каталог unpacked> <gen/img.h> [--cov cov.txt]
import sys, os, re
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'tools'))
from cpu6502 import CPU

LOG, U, IMGH = sys.argv[1], sys.argv[2], sys.argv[3]
COV = sys.argv[sys.argv.index('--cov') + 1] if '--cov' in sys.argv else None
SENT = 0xFFF0

h = open(IMGH).read()
ats = [int(x, 8) for x in re.findall(r'\b(0[0-7]*)\b', h.split('img_at[224] =')[1].split('};')[0])]
los = [int(x) for x in re.findall(r'\d+', h.split('img_lo[224] =')[1].split('};')[0])]
his = [int(x) for x in re.findall(r'\d+', h.split('img_hi[224] =')[1].split('};')[0])]
IMGMAP = []                        # адреса Atari байтов снимка img (хранимые байты блоков по порядку)
for i, v in enumerate(ats):
    if v:
        IMGMAP.extend(range(((i + 0x10) << 6) + los[i], ((i + 0x10) << 6) + his[i] + 1))
IMG_SIZE = len(IMGMAP)

M = bytearray(open(os.path.join(U, 'spelunker_mem64k.bin'), 'rb').read())
M[0xFF00:0x10000] = bytes(256)    # ПЗУ ОС: порт читает там 0
CS0 = open(os.path.join(U, 'charset_3C00-3FFF.bin'), 'rb').read()
OVL = {n: open(os.path.join(U, 'ovl%d_4000-97FF.bin' % n), 'rb').read() for n in (0, 2)}

class HW:
    pass
hw = HW()
hw.coll = bytes(16); hw.porta = 0xFF; hw.trig = 1
hw.hposp = [0] * 4; hw.hposm = [0] * 4; hw.colpm = [0] * 4; hw.vscrol = 0; hw.pokey = [0] * 9
rnd = [1]

def random8():
    r = rnd[0]
    r ^= (r << 7) & 0xFFFF
    r ^= r >> 9
    r ^= (r << 8) & 0xFFFF
    rnd[0] = r
    return r & 0xFF

def rd(a):
    if 0xD000 <= a < 0xD010: return hw.coll[a - 0xD000]
    if a == 0xD010: return hw.trig
    if a == 0xD300: return hw.porta
    if a == 0xD20A: return random8()
    if a == 0xD40B: return 0
    return 0

def wr(a, v):
    if 0xD000 <= a < 0xD004: hw.hposp[a - 0xD000] = v
    elif 0xD004 <= a < 0xD008: hw.hposm[a - 0xD004] = v
    elif 0xD012 <= a < 0xD016: hw.colpm[a - 0xD012] = v
    elif a == 0xD405: hw.vscrol = v
    elif 0xD200 <= a <= 0xD208: hw.pokey[a - 0xD200] = v

c = CPU(M, rd, wr)
cov = set()
STUB = {}

def load_overlay():
    n = c.x
    M[0x4000:0x9800] = OVL[n]
    M[0x3C00:0x4000] = CS0
    hw.pokey = [0] * 9
    l = c.pop(); hh = c.pop(); c.pc = ((hh << 8 | l) + 1) & 0xFFFF
STUB[0xB977] = load_overlay
def skip(to):
    def f(): c.pc = to
    return f
STUB[0x3399] = skip(0x33B1)      # ожидание 256 кадров на экране уровня
STUB[0x33B8] = skip(0x33DE)      # контрольная сумма
STUB[0x30A0] = skip(0x30BA)      # экран победы, 1280 кадров

class Restart(Exception):
    pass
def warm():
    raise Restart()
STUB[0xE474] = warm

def run_until(stop, limit=2000000):
    n = 0
    while c.pc != stop:
        f = STUB.get(c.pc)
        if f:
            f(); continue
        cov.add(c.pc)
        c.step()
        n += 1
        if n > limit:
            raise RuntimeError('зацикливание в $%04X' % c.pc)

def interrupt(target, os_regs):
    c.pc = SENT
    c.irq(target=target)
    if os_regs:
        c.push(c.a); c.push(c.x); c.push(c.y)
    run_until(SENT)

# GameStart до главного цикла
c.pc = 0x2964
run_until(0x2AFF)
main_frame = M[0x60]

log = open(LOG, 'rb')
FRAME_SZ = 41 + 256 + 0x500 + 0x400 + 0x5A00 + IMG_SIZE
zp0 = log.read(256)
SKIPZP = set(range(0xE2, 0xE9))

def cmp_zp(z, what):
    bad = [i for i in range(0x60, 0x100) if i not in SKIPZP and z[i] != M[i]]
    return ['%s $%02X: порт %02X ориг %02X' % (what, i, z[i], M[i]) for i in bad]

errs = cmp_zp(zp0, 'старт')
if errs:
    print('\n'.join(errs)); sys.exit(1)

frame = 0
try:
    while True:
        np = log.read(1)
        if not np:
            break
        for k in range(np[0]):
            a0, a1, v = log.read(3)
            a = a0 | a1 << 8
            if a == 0xD405: hw.vscrol = v
            elif a == 0xFFFF:   # стереть P/M ($9B00-$9FFF) — телепорт стенда
                for x in range(0x9B00, 0xA000): M[x] = 0
            else: M[a] = v
        hdr = log.read(41)
        if len(hdr) < 41:
            break
        hw.porta, hw.trig, key = hdr[0], hdr[1], hdr[2]
        hw.coll = hdr[3:19]
        if key:
            M[0xB8] = key; M[0xB9] = 0xFF
        interrupt(0x2B65, True)            # VBI
        if M[0x60] != main_frame:
            main_frame = M[0x60]
            c.pc = 0x2B05
            run_until(0x2AFF)
        errs = []
        exp = (list(hdr[19:23]), list(hdr[23:27]), list(hdr[27:31]), hdr[31], list(hdr[32:41]))
        got = (hw.hposp, hw.hposm, hw.colpm, hw.vscrol, hw.pokey)
        for nm, e, g in zip(('HPOSP', 'HPOSM', 'COLPM', 'VSCROL', 'POKEY'), exp, got):
            if e != g:
                errs.append('%s: порт %s ориг %s' % (nm, e, g))
        interrupt(0x2C22, False)           # DLI (регистры сохраняет сам)
        z = log.read(256); p = log.read(0x500); s = log.read(0x400); mp = log.read(0x5A00); im = log.read(IMG_SIZE)
        errs += cmp_zp(z, 'zp')
        for nm, data, base in (('pm', p, 0x9B00), ('cs', s, 0x3C00), ('map', mp, 0x4000)):
            if data != bytes(M[base:base + len(data)]):
                bad = [i for i in range(len(data)) if data[i] != M[base + i]]
                errs += ['%s $%04X: порт %02X ориг %02X' % (nm, base + i, data[i], M[base + i]) for i in bad[:8]]
        for i, a in enumerate(IMGMAP):
            if im[i] != M[a] and not (0x0100 <= a < 0x0200):
                errs.append('img $%04X: порт %02X ориг %02X' % (a, im[i], M[a]))
                if len(errs) > 30:
                    break
        if errs:
            print('кадр %d (FRAME=$%02X):' % (frame, M[0x60]))
            print('\n'.join(errs[:30]))
            sys.exit(1)
        frame += 1
except Restart:
    print('WARMSV на кадре', frame)
print('совпало кадров:', frame)
if COV:
    open(COV, 'w').write('\n'.join('%04X' % a for a in sorted(cov)) + '\n')
