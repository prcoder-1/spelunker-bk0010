# Грубая эмуляция Atari (NMI VBI/DLI, VCOUNT, ввод) для сбора покрытия кода
import sys, random, os
sys.path.insert(0, os.path.dirname(__file__))
from cpu6502 import CPU

IPF = 10000              # инструкций на кадр (≈35000 тактов PAL)
LINES = 312

class Atari:
    def __init__(self, image, seed=1):
        self.M = bytearray(image)
        M = self.M
        M[0x222:0x226] = bytes([0x5F, 0xE4, 0x62, 0xE4])   # VVBLKI/VVBLKD как после загрузки ОС
        self.portb = 0xFF; self.nmien = 0x40; self.dl = 0; self.frame = 0
        self.porta = 0xFF; self.trig = 1; self.consol = 7; self.kb = 0
        self.rnd = random.Random(seed)
        self.vlog = []; self.cov = set(); self.ind = {}
        self.cpu = CPU(M, self.rd, self.wr); self.cpu.wh_all = True
    def line(self): return (self.cpu.n % IPF) * LINES // IPF
    def rd(self, a):
        if a == 0xD40B: return self.line() // 2
        if a == 0xD300: return self.porta
        if a == 0xD010: return self.trig
        if 0xD011 <= a <= 0xD013: return 1
        if a == 0xD01F: return self.consol
        if a == 0xD20A: return self.rnd.randrange(256)
        if a == 0xD209: return self.kb
        if a == 0xD20F: return 0xFF
        if a == 0xD40F: return 0x40
        if a == 0xD014: return 1
        return 0
    def wr(self, a, v):
        if a < 0xD000:
            if 0x200 <= a < 0x210: self.vlog.append((self.cpu.pc, a, v))
            return
        if a == 0xD40A:   # WSYNC: до начала следующей строки
            c = self.cpu; base = c.n - c.n % IPF; ln = (c.n % IPF) * LINES // IPF
            c.n = base + ((ln+1) * IPF + LINES - 1) // LINES
            return
        if a == 0xD301: self.portb = v
        elif a == 0xD40E: self.nmien = v
        elif a == 0xD402: self.dl = (self.dl & 0xFF00) | v
        elif a == 0xD403: self.dl = (self.dl & 0xFF) | v << 8
    def dli_lines(self):
        M = self.M; a = self.dl; ln = 8; out = []
        for _ in range(240):
            b = M[a]; md = b & 15
            if md == 0: h = ((b >> 4) & 7)+1; a += 1
            elif md == 1:
                if b & 0x80: out.append(ln)
                if b & 0x40: break
                a = M[a+1] | M[a+2] << 8; ln += 1; continue
            else:
                h = {2:8,3:10,4:8,5:16,6:8,7:16,8:8,9:4,10:4,11:2,12:1,13:2,14:1,15:1}[md]
                a += 3 if b & 0x40 else 1
            if b & 0x80: out.append(ln+h-1)
            ln += h
            if ln >= 248: break
        return out
    def os_stub(self, pc):
        c = self.cpu
        if pc == 0xE45F:   # SYSVBV
            M = self.M; M[0x14] = (M[0x14]+1) & 0xFF
            if M[0x14] == 0:
                M[0x13] = (M[0x13]+1) & 0xFF
            pc = 0xE462
        if pc == 0xE462:   # XITVBV
            c.y = c.pop(); c.x = c.pop(); c.a = c.pop()
            c.p = c.pop() | 0x20; l = c.pop(); h = c.pop(); c.pc = h << 8 | l; return True
        if pc == 0xE45C:   # SETVBV
            v = 0x222 if c.a == 6 else 0x224
            self.M[v] = c.y; self.M[v+1] = c.x
            l = c.pop(); h = c.pop(); c.pc = ((h << 8 | l)+1) & 0xFFFF; return True
        return False
    def nmi_vbi(self):
        c = self.cpu
        c.irq(target=0); c.push(c.a); c.push(c.x); c.push(c.y)
        c.pc = self.M[0x222] | self.M[0x223] << 8
        self.ind.setdefault(('VBI', c.pc), 0)
    def nmi_dli(self):
        c = self.cpu; t = self.M[0x200] | self.M[0x201] << 8
        self.ind.setdefault(('DLI', t), 0)
        c.irq(target=t)
    def key_irq(self, code):
        c = self.cpu; t = self.M[0x208] | self.M[0x209] << 8
        if t == 0 or c.p & 4: return
        self.kb = code; c.irq(target=t); c.push(c.a)
        self.ind.setdefault(('KBD', t), 0)
    def run(self, entry, frames, script):
        c = self.cpu; c.pc = entry; c.s = 0xFF; c.p &= ~4
        cov = self.cov
        dl_cache = None; pending = []
        while self.frame < frames:
            script(self)
            if getattr(self, 'press', None) is not None:
                self.key_irq(self.press); self.press = None
            dls = self.dli_lines() if self.nmien & 0x80 else []
            base = self.frame * IPF
            events = [(l * IPF // LINES, 'dli') for l in dls] + [(248 * IPF // LINES, 'vbi')]
            events.sort()
            for at, ev in events:
                while c.n - base < at:
                    pc = c.pc
                    if pc >= 0xC000 and self.portb & 1 and not (0xD000 <= pc < 0xD800):
                        if self.os_stub(pc): continue
                        raise RuntimeError(f'вызов ПЗУ ${pc:04X}, кадр {self.frame}')
                    cov.add(pc)
                    c.step()
                if ev == 'vbi' and self.nmien & 0x40: self.nmi_vbi()
                if ev == 'dli' and self.nmien & 0x80: self.nmi_dli()
            # остаток кадра
            while c.n - base < IPF:
                pc = c.pc
                if pc >= 0xC000 and self.portb & 1 and not (0xD000 <= pc < 0xD800):
                    if self.os_stub(pc): continue
                    raise RuntimeError(f'вызов ПЗУ ${pc:04X}, кадр {self.frame}')
                cov.add(pc); c.step()
            self.frame += 1
