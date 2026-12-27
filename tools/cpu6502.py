# Простое ядро 6502 (официальные опкоды) с обработчиками чтения/записи
class CPU:
    def __init__(self, mem, rd_hook=None, wr_hook=None):
        self.M = mem; self.a = self.x = self.y = 0; self.s = 0xFF; self.p = 0x24; self.pc = 0
        self.rh = rd_hook; self.wh = wr_hook; self.n = 0
        self._build()
    def rd(self, a):
        a &= 0xFFFF
        if self.rh and (self.rh_all or 0xD000 <= a < 0xD800): return self.rh(a)
        return self.M[a]
    def wr(self, a, v):
        a &= 0xFFFF
        if self.wh and (0xD000 <= a < 0xD800 or self.wh_all): self.wh(a, v & 0xFF)
        if not (0xD000 <= a < 0xD800): self.M[a] = v & 0xFF
    wh_all = False
    rh_all = False
    def rw(self, a): return self.rd(a) | self.rd(a+1) << 8
    def push(self, v): self.M[0x100+self.s] = v & 0xFF; self.s = (self.s-1) & 0xFF
    def pop(self): self.s = (self.s+1) & 0xFF; return self.M[0x100+self.s]
    def nz(self, v):
        v &= 0xFF; self.p = (self.p & ~0x82) | (v & 0x80) | (0 if v else 2); return v
    def fl(self, f, b): self.p = (self.p | f) if b else (self.p & ~f)
    def irq(self, vec_addr=None, target=None):
        self.push(self.pc >> 8); self.push(self.pc & 0xFF); self.push(self.p & ~0x10)
        self.p |= 4; self.pc = target
    def _build(self):
        c = self; M = self.M
        def imm(): a = c.pc; c.pc += 1; return a
        def zp(): a = M[c.pc]; c.pc += 1; return a
        def zpx(): a = (M[c.pc]+c.x) & 0xFF; c.pc += 1; return a
        def zpy(): a = (M[c.pc]+c.y) & 0xFF; c.pc += 1; return a
        def ab(): a = M[c.pc] | M[c.pc+1] << 8; c.pc += 2; return a
        def abx(): a = ((M[c.pc] | M[c.pc+1] << 8)+c.x) & 0xFFFF; c.pc += 2; return a
        def aby(): a = ((M[c.pc] | M[c.pc+1] << 8)+c.y) & 0xFFFF; c.pc += 2; return a
        def izx(): z = (M[c.pc]+c.x) & 0xFF; c.pc += 1; return M[z] | M[(z+1) & 0xFF] << 8
        def izy(): z = M[c.pc]; c.pc += 1; return ((M[z] | M[(z+1) & 0xFF] << 8)+c.y) & 0xFFFF
        def adc(v):
            if c.p & 8:
                lo = (c.a & 15)+(v & 15)+(c.p & 1)
                if lo > 9: lo += 6
                hi = (c.a >> 4)+(v >> 4)+(lo > 15)
                r = c.a+v+(c.p & 1); c.nz(r)
                c.fl(0x40, (~(c.a ^ v) & (c.a ^ (hi << 4))) & 0x80)
                if hi > 9: hi += 6
                c.fl(1, hi > 15); c.a = ((hi << 4) | (lo & 15)) & 0xFF
                return
            r = c.a+v+(c.p & 1); c.fl(0x40, (~(c.a ^ v) & (c.a ^ r)) & 0x80); c.fl(1, r > 0xFF); c.a = c.nz(r)
        def sbc(v):
            if c.p & 8:
                b = 1-(c.p & 1)
                lo = (c.a & 15)-(v & 15)-b
                hi = (c.a >> 4)-(v >> 4)
                if lo < 0: lo -= 6; hi -= 1
                if hi < 0: hi -= 6
                r = c.a-v-b; c.fl(1, r >= 0); c.fl(0x40, ((c.a ^ v) & (c.a ^ r)) & 0x80); c.nz(r)
                c.a = ((hi << 4) | (lo & 15)) & 0xFF
                return
            adc(v ^ 0xFF)
        def cmp(r, v): t = r-v; c.fl(1, t >= 0); c.nz(t)
        O = {}
        modes1 = {0x01: izx, 0x05: zp, 0x09: imm, 0x0D: ab, 0x11: izy, 0x15: zpx, 0x19: aby, 0x1D: abx}
        def mk1(name, m):
            if name == 'sta': return lambda: c.wr(m(), c.a)
            def f():
                v = c.rd(m())
                if name == 'ora': c.a = c.nz(c.a | v)
                elif name == 'and': c.a = c.nz(c.a & v)
                elif name == 'eor': c.a = c.nz(c.a ^ v)
                elif name == 'adc': adc(v)
                elif name == 'sbc': sbc(v)
                elif name == 'lda': c.a = c.nz(v)
                elif name == 'cmp': cmp(c.a, v)
            return f
        for n, b in {'ora': 0, 'and': 0x20, 'eor': 0x40, 'adc': 0x60, 'sta': 0x80, 'lda': 0xA0, 'cmp': 0xC0, 'sbc': 0xE0}.items():
            for o, m in modes1.items():
                if n == 'sta' and o == 9: continue
                O[b+o] = mk1(n, m)
        def rmw(op, m):
            if m is None:
                def f(): c.a = op(c.a)
            else:
                def f(): a = m(); c.wr(a, op(c.rd(a)))
            return f
        def asl(v): c.fl(1, v & 0x80); return c.nz(v << 1)
        def lsr(v): c.fl(1, v & 1); return c.nz(v >> 1)
        def rol(v): r = (v << 1) | (c.p & 1); c.fl(1, v & 0x80); return c.nz(r)
        def ror(v): r = (v >> 1) | ((c.p & 1) << 7); c.fl(1, v & 1); return c.nz(r)
        for base, op in ((0, asl), (0x20, rol), (0x40, lsr), (0x60, ror)):
            for o, m in ((6, zp), (0xA, None), (0xE, ab), (0x16, zpx), (0x1E, abx)): O[base+o] = rmw(op, m)
        for o, m in ((0xC6, zp), (0xCE, ab), (0xD6, zpx), (0xDE, abx)): O[o] = rmw(lambda v: c.nz(v-1), m)
        for o, m in ((0xE6, zp), (0xEE, ab), (0xF6, zpx), (0xFE, abx)): O[o] = rmw(lambda v: c.nz(v+1), m)
        def ld(r, m):
            def f(): setattr(c, r, c.nz(c.rd(m())))
            return f
        def st(r, m): return lambda: c.wr(m(), getattr(c, r))
        def cp(r, m): return lambda: cmp(getattr(c, r), c.rd(m()))
        for o, m in ((0xA2, imm), (0xA6, zp), (0xAE, ab), (0xB6, zpy), (0xBE, aby)): O[o] = ld('x', m)
        for o, m in ((0xA0, imm), (0xA4, zp), (0xAC, ab), (0xB4, zpx), (0xBC, abx)): O[o] = ld('y', m)
        for o, m in ((0x86, zp), (0x8E, ab), (0x96, zpy)): O[o] = st('x', m)
        for o, m in ((0x84, zp), (0x8C, ab), (0x94, zpx)): O[o] = st('y', m)
        for o, m in ((0xE0, imm), (0xE4, zp), (0xEC, ab)): O[o] = cp('x', m)
        for o, m in ((0xC0, imm), (0xC4, zp), (0xCC, ab)): O[o] = cp('y', m)
        def bit(m):
            def f(): v = c.rd(m()); c.fl(0x80, v & 0x80); c.fl(0x40, v & 0x40); c.fl(2, (v & c.a) == 0)
            return f
        O[0x24] = bit(zp); O[0x2C] = bit(ab)
        def br(flag, val):
            def f():
                o = M[c.pc]; c.pc += 1
                if bool(c.p & flag) == val: c.pc = (c.pc+(o-256 if o > 127 else o)) & 0xFFFF
            return f
        O.update({0x10: br(0x80, 0), 0x30: br(0x80, 1), 0x50: br(0x40, 0), 0x70: br(0x40, 1),
                  0x90: br(1, 0), 0xB0: br(1, 1), 0xD0: br(2, 0), 0xF0: br(2, 1)})
        def jsr(): a = M[c.pc] | M[c.pc+1] << 8; r = c.pc+1; c.push(r >> 8); c.push(r & 0xFF); c.pc = a
        def rts(): l = c.pop(); h = c.pop(); c.pc = ((h << 8 | l)+1) & 0xFFFF
        def rti(): c.p = c.pop() | 0x20; l = c.pop(); h = c.pop(); c.pc = h << 8 | l
        def jmpi(): a = M[c.pc] | M[c.pc+1] << 8; c.pc = M[a] | M[(a & 0xFF00) | ((a+1) & 0xFF)] << 8
        def S(n, v): setattr(c, n, v)
        O.update({0x20: jsr, 0x60: rts, 0x40: rti, 0x4C: lambda: S('pc', M[c.pc] | M[c.pc+1] << 8), 0x6C: jmpi,
                  0x48: lambda: c.push(c.a), 0x68: lambda: S('a', c.nz(c.pop())),
                  0x08: lambda: c.push(c.p | 0x30), 0x28: lambda: S('p', c.pop() | 0x20),
                  0xAA: lambda: S('x', c.nz(c.a)), 0xA8: lambda: S('y', c.nz(c.a)),
                  0x8A: lambda: S('a', c.nz(c.x)), 0x98: lambda: S('a', c.nz(c.y)),
                  0xBA: lambda: S('x', c.nz(c.s)), 0x9A: lambda: S('s', c.x),
                  0xE8: lambda: S('x', c.nz(c.x+1)), 0xC8: lambda: S('y', c.nz(c.y+1)),
                  0xCA: lambda: S('x', c.nz(c.x-1)), 0x88: lambda: S('y', c.nz(c.y-1)),
                  0x18: lambda: c.fl(1, 0), 0x38: lambda: c.fl(1, 1), 0x58: lambda: c.fl(4, 0), 0x78: lambda: c.fl(4, 1),
                  0xB8: lambda: c.fl(0x40, 0), 0xD8: lambda: c.fl(8, 0), 0xF8: lambda: c.fl(8, 1), 0xEA: lambda: None})
        self.O = O
    def step(self):
        f = self.O.get(self.M[self.pc])
        if f is None: raise RuntimeError(f'недопустимый опкод ${self.M[self.pc]:02X} в ${self.pc:04X}')
        self.pc += 1; f(); self.n += 1
