# Эмуляция загрузки Atari XEX: сегменты в память, INITAD вызывается сразу (как DOS)
import sys
src, outdir = sys.argv[1], sys.argv[2]
d = open(src,'rb').read()
M = bytearray(65536)
class C: pass
c = C(); c.a=c.x=c.y=0; c.s=0xFF; c.p=0x24; c.pc=0
def rd(a): return M[a&0xFFFF]
def wr(a,v): M[a&0xFFFF]=v&0xFF
def rw(a): return rd(a)|rd(a+1)<<8
def push(v): wr(0x100+c.s,v); c.s=(c.s-1)&0xFF
def pop(): c.s=(c.s+1)&0xFF; return rd(0x100+c.s)
def nz(v): c.p=(c.p&~0x82)|(v&0x80)|(0 if v&0xFF else 2); return v&0xFF
def fl(f,b): c.p = (c.p|f) if b else (c.p&~f)
# режимы адресации -> адрес
def imm(): a=c.pc; c.pc+=1; return a
def zp(): a=rd(c.pc); c.pc+=1; return a
def zpx(): a=(rd(c.pc)+c.x)&0xFF; c.pc+=1; return a
def zpy(): a=(rd(c.pc)+c.y)&0xFF; c.pc+=1; return a
def ab(): a=rw(c.pc); c.pc+=2; return a
def abx(): a=(rw(c.pc)+c.x)&0xFFFF; c.pc+=2; return a
def aby(): a=(rw(c.pc)+c.y)&0xFFFF; c.pc+=2; return a
def izx(): z=(rd(c.pc)+c.x)&0xFF; c.pc+=1; return rd(z)|rd((z+1)&0xFF)<<8
def izy(): z=rd(c.pc); c.pc+=1; return ((rd(z)|rd((z+1)&0xFF)<<8)+c.y)&0xFFFF
def adc(v):
    if c.p&8:
        raise Exception('decimal mode')
    r=c.a+v+(c.p&1); fl(0x40, (~(c.a^v)&(c.a^r))&0x80); fl(1,r>0xFF); c.a=nz(r)
def cmp(r,v): t=r-v; fl(1,t>=0); nz(t)
OPS={}
grp={'ora':0x00,'and':0x20,'eor':0x40,'adc':0x60,'sta':0x80,'lda':0xA0,'cmp':0xC0,'sbc':0xE0}
modes1={0x01:izx,0x05:zp,0x09:imm,0x0D:ab,0x11:izy,0x15:zpx,0x19:aby,0x1D:abx}
def mk1(name,m):
    def f():
        a=m()
        if name=='sta': wr(a,c.a); return
        v=rd(a)
        if name=='ora': c.a=nz(c.a|v)
        elif name=='and': c.a=nz(c.a&v)
        elif name=='eor': c.a=nz(c.a^v)
        elif name=='adc': adc(v)
        elif name=='sbc': adc(v^0xFF)
        elif name=='lda': c.a=nz(v)
        elif name=='cmp': cmp(c.a,v)
    return f
for n,b in grp.items():
    for o,m in modes1.items():
        if n=='sta' and o==0x09: continue
        OPS[b+o]=mk1(n,m)
def rmw(op):
    def g(m):
        def f():
            if m is None: c.a=op(c.a)
            else: a=m(); wr(a,op(rd(a)))
        return f
    return g
def asl(v): fl(1,v&0x80); return nz(v<<1)
def lsr(v): fl(1,v&1); return nz(v>>1)
def rol(v): r=(v<<1)|(c.p&1); fl(1,v&0x80); return nz(r)
def ror(v): r=(v>>1)|((c.p&1)<<7); fl(1,v&1); return nz(r)
for base,op in ((0x00,asl),(0x20,rol),(0x40,lsr),(0x60,ror)):
    for o,m in ((0x06,zp),(0x0A,None),(0x0E,ab),(0x16,zpx),(0x1E,abx)):
        OPS[base+o]=rmw(op)(m)
for o,m in ((0xC6,zp),(0xCE,ab),(0xD6,zpx),(0xDE,abx)): OPS[o]=rmw(lambda v:nz(v-1))(m)
for o,m in ((0xE6,zp),(0xEE,ab),(0xF6,zpx),(0xFE,abx)): OPS[o]=rmw(lambda v:nz(v+1))(m)
def ld(reg,m):
    def f(): setattr(c,reg,nz(rd(m())))
    return f
def st(reg,m):
    def f(): wr(m(),getattr(c,reg))
    return f
def cp(reg,m):
    def f(): cmp(getattr(c,reg),rd(m()))
    return f
for o,m in ((0xA2,imm),(0xA6,zp),(0xAE,ab),(0xB6,zpy),(0xBE,aby)): OPS[o]=ld('x',m)
for o,m in ((0xA0,imm),(0xA4,zp),(0xAC,ab),(0xB4,zpx),(0xBC,abx)): OPS[o]=ld('y',m)
for o,m in ((0x86,zp),(0x8E,ab),(0x96,zpy)): OPS[o]=st('x',m)
for o,m in ((0x84,zp),(0x8C,ab),(0x94,zpx)): OPS[o]=st('y',m)
for o,m in ((0xE0,imm),(0xE4,zp),(0xEC,ab)): OPS[o]=cp('x',m)
for o,m in ((0xC0,imm),(0xC4,zp),(0xCC,ab)): OPS[o]=cp('y',m)
def bit(m):
    def f():
        v=rd(m()); fl(0x80,v&0x80); fl(0x40,v&0x40); fl(2,(v&c.a)==0)
    return f
OPS[0x24]=bit(zp); OPS[0x2C]=bit(ab)
def br(flag,val):
    def f():
        o=rd(c.pc); c.pc+=1
        if bool(c.p&flag)==val: c.pc=(c.pc+(o-256 if o>127 else o))&0xFFFF
    return f
OPS.update({0x10:br(0x80,0),0x30:br(0x80,1),0x50:br(0x40,0),0x70:br(0x40,1),
            0x90:br(1,0),0xB0:br(1,1),0xD0:br(2,0),0xF0:br(2,1)})
def jsr(): a=rw(c.pc); r=c.pc+1; push(r>>8); push(r&0xFF); c.pc=a
def rts(): l=pop(); h=pop(); c.pc=((h<<8|l)+1)&0xFFFF
def rti(): c.p=pop()|0x20; l=pop(); h=pop(); c.pc=h<<8|l
def jmpi(): a=rw(c.pc); c.pc=rd(a)|rd((a&0xFF00)|((a+1)&0xFF))<<8
def setr(n,v): setattr(c,n,v)
OPS.update({
 0x20:jsr,0x60:rts,0x40:rti,0x4C:lambda: setr('pc',rw(c.pc)),0x6C:jmpi,
 0x48:lambda: push(c.a),0x68:lambda: setr('a',nz(pop())),
 0x08:lambda: push(c.p|0x30),0x28:lambda: setr('p',pop()|0x20),
 0xAA:lambda: setr('x',nz(c.a)),0xA8:lambda: setr('y',nz(c.a)),
 0x8A:lambda: setr('a',nz(c.x)),0x98:lambda: setr('a',nz(c.y)),
 0xBA:lambda: setr('x',nz(c.s)),0x9A:lambda: setr('s',c.x),
 0xE8:lambda: setr('x',nz(c.x+1)),0xC8:lambda: setr('y',nz(c.y+1)),
 0xCA:lambda: setr('x',nz(c.x-1)),0x88:lambda: setr('y',nz(c.y-1)),
 0x18:lambda: fl(1,0),0x38:lambda: fl(1,1),0x58:lambda: fl(4,0),0x78:lambda: fl(4,1),
 0xB8:lambda: fl(0x40,0),0xD8:lambda: fl(8,0),0xF8:lambda: fl(8,1),0xEA:lambda: None})
def call(addr, limit=5_000_000):
    c.s=0xFF; push(0xFF); push(0xFE)  # возврат на $FFFF -> стоп
    c.pc=addr; n=0
    while c.pc!=0xFFFF and c.pc!=STOP:
        op=rd(c.pc); f=OPS.get(op)
        if f is None: raise Exception(f'bad opcode {op:02X} at {c.pc:04X}')
        c.pc+=1; f(); n+=1
        if n%2000==0: M[0x14]=(M[0x14]+1)&0xFF
        if n>limit: raise Exception('too long')
    return n
STOP=0x3503
p=0; runad=None; log=[]
while p+4<=len(d):
    if d[p:p+2]==b'\xff\xff': p+=2
    s=d[p]|d[p+1]<<8; e=d[p+2]|d[p+3]<<8; p+=4
    M[s:e+1]=d[p:p+e-s+1]; p+=e-s+1
    if s<=0x2E0<=e or s<=0x2E1<=e: runad=rw(0x2E0)
    if s<=0x2E2<=e:
        ia=rw(0x2E2)
        lo_before=bytes(M)
        n=call(ia)
        open(f'{outdir}/mem_after_init{len(log)}_{ia:04X}.bin','wb').write(M)
        if c.pc==STOP: print('Достигнут вход в игру', hex(STOP))
        ch=[i for i in range(65536) if M[i]!=lo_before[i]]
        rng=(min(ch),max(ch)) if ch else None
        print(f'INIT ${ia:04X}: {n} инструкций, изменено {len(ch)} байт' + (f' ${rng[0]:04X}-${rng[1]:04X}' if rng else ''))
        log.append((ia,rng))
open(f'{outdir}/memory.bin','wb').write(M)
print('RUNAD', f'${runad:04X}' if runad is not None else None)
