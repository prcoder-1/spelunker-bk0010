# Рекурсивный обход кода 6502 от точек входа
import sys
sys.path.insert(0, __import__('os').path.dirname(__file__))
from op6502 import OPS, SIZE

def operand(M, pc, md):
    if SIZE[md] == 2: return M[pc+1]
    if SIZE[md] == 3: return M[pc+1] | M[pc+2] << 8
    return None

def target(M, pc, md):
    if md == 'rel':
        o = M[pc+1]; return (pc + 2 + (o - 256 if o > 127 else o)) & 0xFFFF
    return operand(M, pc, md)

class Tracer:
    def __init__(self, M, regions, noreturn=()):
        self.M = M; self.regions = regions
        self.code = {}        # адрес начала инструкции -> размер
        self.owner = {}       # байт -> адрес инструкции
        self.xref = {}        # цель -> set(откуда)
        self.ext = {}         # внешние вызовы
        self.indjmp = []      # jmp (ind)
        self.bad = []         # проблемы: (откуда, что)
        self.noreturn = set(noreturn)
        self.entries = set()
    def inreg(self, a):
        return any(s <= a < e for s, e in self.regions)
    def run(self, entries):
        work = list(entries)
        self.entries |= set(entries)
        while work:
            pc = work.pop()
            path = []
            while True:
                if not self.inreg(pc):
                    self.bad.append((pc, 'вне областей')); break
                if pc in self.code: break
                if pc in self.owner:
                    self.bad.append((pc, f'пересечение с инструкцией ${self.owner[pc]:04X}')); break
                op = self.M[pc]
                if op not in OPS:
                    self.bad.append((pc, f'недопустимый опкод ${op:02X}')); break
                m, md = OPS[op]; n = SIZE[md]
                clash = [b for b in range(pc, pc+n) if b in self.owner]
                if clash:
                    self.bad.append((pc, f'операнд налезает на ${self.owner[clash[0]]:04X}')); break
                self.code[pc] = n
                for b in range(pc, pc+n): self.owner[b] = pc
                nxt = pc + n
                if m == 'jsr' or (m == 'jmp' and md == 'abs') or md == 'rel':
                    t = target(self.M, pc, md)
                    self.xref.setdefault(t, set()).add(pc)
                    if self.inreg(t): work.append(t)
                    else: self.ext.setdefault(t, set()).add(pc)
                    if m == 'jmp': break
                    if m == 'jsr' and t in self.noreturn: break
                elif m == 'jmp':
                    self.indjmp.append((pc, operand(self.M, pc, md))); break
                elif m in ('rts', 'rti', 'brk'):
                    if m == 'brk': self.bad.append((pc, 'BRK'))
                    break
                pc = nxt
