/ Столкновение спрайта с полем (оверлей TI): pf_hit из coll.c. Проверка против Си на самой
/ БК — test/bkpf.c (make -C test bkpf).
	.globl	_pf_hit, _pf_hit1, _pf_cchk, _pf_csnap, _c1ok
	.globl	_zk, _hposp, _wgen, _pmgen
ZK = _zk - 0152			/ zp для TI: зеркало $6A..$A2 в ядре (HI->rprep)
	.globl	_bsh, _wantp, _cs, _vscrol, _t2, _t12, _tany, _cflags, _csd_coll, _glyph_fl

CK = 0176000				/ сегмент 7 страницы TI: символ -> байт csd_coll (ti_init)
CB = 0176200				/ ... и его разряд

	.text
/ uint8_t pf_hit(const struct spd *d, const struct win *w, uint8_t kind) — как в coll.c (HOST):
/ есть ли точки спрайта d в строках окна w над точками поля вида kind (0 — PF1, 1 — любые,
/ 2 — PF0..PF2). spd: src 0, sh 2, mask 3, h 4; win: s0, s1 (s0 >= 8).
/ Смещение off клетки в спрайте для j0..j1 всегда -3..7: проверка из Си не нужна.
/ use3 (PF012, символ без разряда 7): t12 | t3 = tany. Маска — $FF (игрок, sh не действует) или
/ часть $C0 (ракета, phm)
_pf_hit:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	mov	012(sp), r5		/ d
	cmpb	3(r5), $-1
	beq	1f
	jmp	phm
1:	clr	r0
	bisb	4(r5), r0		/ h
	mov	r0, r1
	sub	$040, r1		/ c0
	mov	r1, r2
	add	$7, r2			/ c1
	blt	phr0n
	cmp	r1, $0277
	ble	1f
phr0n:	jmp	phr0
1:	tst	r1
	bge	1f
	clr	r1
1:	cmp	r2, $0277
	ble	1f
	mov	$0277, r2
1:	asr	r1
	asr	r1			/ j0
	asr	r2
	asr	r2			/ j1
	sub	r1, r2
	inc	r2
	mov	r2, ncol
	mov	r1, r2
	asl	r2
	asl	r2
	add	$043, r2
	sub	r0, r2			/ off + 3 = 32 + 4 * j0 - h + 3
	swab	r2
	add	$_bsh, r2
	mov	r2, bt0
	mov	014(sp), r4		/ w
	clr	r2
	bisb	(r4), r2
	mov	r2, s0v
	clr	r3
	bisb	1(r4), r3
	mov	r3, s1v
	clr	r0
	bisb	_vscrol, r0
	mov	r0, vv
	sub	$010, r2
	add	r0, r2
	asr	r2
	asr	r2
	asr	r2			/ i0
	sub	$010, r3
	add	r0, r3
	asr	r3
	asr	r3
	asr	r3			/ i1
	sub	r2, r3
	inc	r3
	mov	r3, nrow
	mov	r3, nrow0
	asl	r2
	asl	r2
	asl	r2			/ 8 * i0
	mov	r2, r3
	add	$010, r3
	sub	r0, r3
	mov	r3, rtop		/ 8 + 8 * i0 - v
	asl	r2
	add	r2, r1
	asl	r2
	add	r2, r1
	add	_wantp, r1
	mov	r1, wrow		/ want + 48 * i0 + j0
	mov	r1, wrow0
	movb	016(sp), r0
	jsr	pc, kset
	mov	(r5), psb		/ игрок: байты как есть, без use3
phband:	mov	rtop, r0		/ строки r0..r1 полосы клеток
	mov	r0, r1
	add	$7, r1
	cmp	r0, s0v
	bge	1f
	mov	s0v, r0
1:	cmp	r1, s1v
	ble	1f
	mov	s1v, r1
1:	sub	r0, r1
	inc	r1
	mov	r1, nb
	mov	psb, r1
	add	r0, r1
	mov	r1, pb
	sub	$010, r0
	add	vv, r0
	bic	$0177770, r0
	add	$_cs, r0
	mov	r0, gb
	mov	wrow, r3
	mov	r3, r0
	add	ncol, r0
	mov	r0, wend
	mov	bt0, r4
phcell:	clr	r0
	bisb	(r3)+, r0
	bic	$0177600, r0		/ c7
	movb	CK(r0), r1
	bitb	CB(r0), _csd_coll(r1)
	bne	phrc
phcf:	movb	_cflags(r0), r1
	bitb	nf, r1
	beq	phnx
	mov	tk, tt
	tstb	k012
	beq	3f
	tstb	-1(r3)
	bpl	2f
	cmpb	r1, $0100
	beq	phnx			/ одни точки PF3
	br	3f
2:	mov	tk3, tt
3:	asl	r0
	asl	r0
	asl	r0
	add	gb, r0
	mov	r0, r2			/ строки глифа
	mov	r3, wsv
	mov	pb, r1			/ строки спрайта
	mov	nb, r3
4:	clr	r0
	bisb	(r1)+, r0
	add	r4, r0
	movb	(r0), r0		/ 4 точки спрайта в клетке
	beq	5f
	clr	r5
	bisb	(r2)+, r5
	add	tt, r5
	bitb	(r5), r0
	bne	phr1
	sob	r3, 4b
	br	6f
5:	inc	r2
	sob	r3, 4b
6:	mov	wsv, r3
phnx:	add	$02000, r4		/ off + 4
	cmp	r3, wend
	blo	phcell
	add	$010, rtop
	add	$060, wrow
	dec	nrow
	beq	phr0
	jmp	phband
phr0:	clr	r0
	br	9f
phr1:	mov	$1, r0
9:	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc
phrc:	bicb	CB(r0), _csd_coll(r1)	/ глиф изменён игрой: флаги заново (cflag)
	mov	r0, r1
	asl	r1
	asl	r1
	asl	r1
	add	$_cs, r1
	jsr	pc, gfl
	movb	r2, _cflags(r0)
	br	phcf

/ r0 — kind -> nf (нужные флаги cflags), tk, tk3 (= tk), k012
kset:	clrb	k012
	movb	$040, nf
	mov	$_t2, tk
	tstb	r0
	beq	2f
	movb	$0160, nf
	mov	$_tany, tk
	cmpb	r0, $1
	beq	2f
	mov	$_t12, tk
	cmpb	r0, $2
	bne	2f
	incb	k012
2:	mov	tk, tk3
	rts	pc

/ ракета (r5 = d): 2 точки с такта h — 1..2 столбца клеток; (src << sh) & mask = src & (mask >> sh)
/ со спрайтом с такта h - sh. Клетки — в том же порядке, что у игрока (cflags тем же путём)
phmz:	jmp	phr0
phm:	clr	r0
	bisb	4(r5), r0		/ h
	mov	r0, r1
	sub	$040, r1		/ c0
	cmp	r1, $-1
	blt	phmz
	cmp	r1, $0277
	bgt	phmz
	mov	r1, r2
	inc	r2			/ c1
	tst	r1
	bge	1f
	clr	r1
1:	cmp	r2, $0277
	ble	1f
	dec	r2
1:	asr	r1
	asr	r1			/ j0
	asr	r2
	asr	r2
	sub	r1, r2
	mov	r2, ncol		/ 0 — один столбец, 1 — два
	movb	2(r5), r3		/ sh: 2, 4, иначе 0
	cmpb	r3, $2
	beq	2f
	cmpb	r3, $4
	beq	2f
	clr	r3
2:	sub	r3, r0			/ h - sh
	clr	r2
	bisb	3(r5), r2
	tst	r3
	beq	3f
4:	asr	r2
	sob	r3, 4b
3:	com	r2
	mov	r2, mk			/ ~(mask >> sh)
	mov	r1, r2
	asl	r2
	asl	r2
	add	$043, r2
	sub	r0, r2			/ off + 3 столбца j0
	swab	r2
	add	$_bsh, r2
	mov	r2, bt0
	movb	016(sp), r0
	jsr	pc, kset
	mov	(r5), srcs
	mov	014(sp), r4		/ w
	clr	r3
	bisb	1(r4), r3
	mov	r3, s1v
	clr	r3
	bisb	(r4), r3
	mov	r3, r4			/ s = s0
	add	r3, srcs		/ src + s
	sub	$010, r3
	clr	r2
	bisb	_vscrol, r2
	add	r2, r3
	mov	r3, r2
	bic	$0177770, r2		/ строка глифа
	asr	r3
	asr	r3
	asr	r3			/ i0
	asl	r3
	asl	r3
	asl	r3
	asl	r3
	mov	r3, r0
	asl	r3
	add	r0, r3
	add	r1, r3
	add	_wantp, r3		/ want + 48 * i0 + j0
mband:	mov	r2, gofs
	mov	r4, r0
	sub	r2, r0
	add	$7, r0			/ последняя строка полосы
	cmp	r0, s1v
	ble	1f
	mov	s1v, r0
1:	sub	r4, r0
	inc	r0
	mov	r0, nb
	mov	r3, r2
	mov	bt0, r5
	jsr	pc, mcell
	bne	phm1
	tst	ncol
	beq	2f
	inc	r2
	add	$02000, r5		/ off + 4
	jsr	pc, mcell
	bne	phm1
2:	add	nb, r4
	add	nb, srcs
	cmp	r4, s1v
	bhi	phm0
	add	$060, r3
	clr	r2
	br	mband
phm0:	jmp	phr0
phm1:	jmp	phr1

/ клетка ракеты (r2) в строках полосы; r5 — bsh столбца. Z = 0 — попадание. Портит r0, r1
mcell:	clr	r0
	bisb	(r2), r0
	bic	$0177600, r0		/ c7
	movb	CK(r0), r1
	bitb	CB(r0), _csd_coll(r1)
	bne	mrc
mcf:	movb	_cflags(r0), r1
	bitb	nf, r1
	beq	m0
	mov	tk, tt
	tstb	k012
	beq	3f
	tstb	(r2)
	bpl	2f
	cmpb	r1, $0100
	beq	m0			/ одни точки PF3
	br	3f
2:	mov	$_tany, tt		/ use3
3:	asl	r0
	asl	r0
	asl	r0
	add	gofs, r0
	add	$_cs, r0		/ строки глифа
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	srcs, r1		/ строки ракеты
	mov	nb, r3
4:	movb	(r1)+, r2
	bic	mk, r2
	beq	5f
	add	r5, r2
	movb	(r2), r2		/ 4 точки ракеты в клетке
	beq	5f
	clr	r4
	bisb	(r0), r4
	add	tt, r4
	bitb	(r4), r2
	bne	6f
5:	inc	r0
	sob	r3, 4b
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
m0:	clr	r1
	rts	pc
6:	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	mov	$1, r1
	rts	pc
mrc:	bicb	CB(r0), _csd_coll(r1)	/ глиф изменён игрой: флаги заново (cflag)
	mov	r0, r1
	asl	r1
	asl	r1
	asl	r1
	add	$_cs, r1
	mov	r2, -(sp)
	mov	r5, -(sp)
	jsr	pc, gfl
	movb	r2, _cflags(r0)
	mov	(sp)+, r5
	mov	(sp)+, r2
	br	mcf

/ uint8_t glyph_fl(const uint8_t *g) — флаги символа для cflags (coll_chars)
_glyph_fl:
	mov	2(sp), r1
	mov	r2, -(sp)
	mov	r5, -(sp)
	jsr	pc, gfl
	mov	r2, r0
	mov	(sp)+, r5
	mov	(sp)+, r2
	rts	pc

/ r1 — глиф (8 байт) -> r2: разряд 4 — есть точки 1, 5 — точки 2, 6 — точки 3 (старшая
/ тетрада tany). Портит r1, r5
gfl:	clr	r2
	.rept	010
	clr	r5
	bisb	(r1)+, r5
	bisb	_tany(r5), r2
	.endr
	bic	$0177617, r2
	rts	pc

/ uint8_t pf_hit1(const struct spd *d, const struct win *w) — pf_hit(d, w, 0) игрока (P1PF): ответ
/ прошлого вызова, если с тех пор не менялись PY, HPOSP1, рулон, want (wgen), данные P1 (pmgen)
/ и глифы (c1ok сбрасывает pf_cchk)
_pf_hit1:
	tstb	_c1ok
	beq	1f
	cmpb	ZK+0152, c1key
	bne	1f
	cmpb	_hposp+1, c1key+1
	bne	1f
	cmpb	_vscrol, c1key+2
	bne	1f
	cmpb	_wgen, c1key+3
	bne	1f
	cmpb	_pmgen+1, c1key+4
	bne	1f
	movb	c1key+5, r0
	rts	pc
1:	movb	ZK+0152, c1key
	movb	_hposp+1, c1key+1
	movb	_vscrol, c1key+2
	movb	_wgen, c1key+3
	movb	_pmgen+1, c1key+4
	movb	$1, _c1ok
	clr	nrow0
	clr	-(sp)
	mov	6(sp), -(sp)
	mov	6(sp), -(sp)
	jsr	pc, _pf_hit
	add	$6, sp
	movb	r0, c1key+5
	mov	wrow0, c1w		/ окно для pf_cchk
	mov	nrow0, c1n
	mov	ncol, c1c
	rts	pc

/ void pf_cchk(void): csd_coll не та, что в конце прошлого collide, — глифы менялись; ответ pf_hit1
/ не годен, если среди них символ клетки его окна (символы, что pf_hit1 видел, сбросил в csd_coll;
/ ответ 1 не зависит от клеток после попадания)
_pf_cchk:
	mov	$_csd_coll, r0
	mov	$c1cs, r1
1:	cmp	(r0)+, (r1)+
	bne	2f
	cmp	r1, $c1cs+020
	blo	1b
	rts	pc
2:	tstb	_c1ok
	beq	9f
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	mov	c1w, r2
	mov	c1n, r3
	beq	8f
3:	mov	c1c, r4
4:	clr	r0
	bisb	(r2)+, r0
	bic	$0177600, r0
	movb	CK(r0), r1
	movb	_csd_coll(r1), r5
	bicb	c1cs(r1), r5		/ отмеченные после снимка
	bitb	CB(r0), r5
	bne	7f
	sob	r4, 4b
	sub	c1c, r2
	add	$060, r2
	sob	r3, 3b
	br	8f
7:	clrb	_c1ok
8:	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
9:	rts	pc

/ void pf_csnap(void): снимок csd_coll в конце collide
_pf_csnap:
	mov	$_csd_coll, r0
	mov	$c1cs, r1
1:	mov	(r0)+, (r1)+
	cmp	r1, $c1cs+020
	blo	1b
	rts	pc

	.data
_c1ok:	.byte	0
c1key:	.byte	0, 0, 0, 0, 0, 0	/ PY, HPOSP1, рулон, wgen, pmgen P1, ответ
	.even
c1cs:	.word	0, 0, 0, 0, 0, 0, 0, 0

	.bss
c1w:	.=.+2
c1n:	.=.+2
c1c:	.=.+2
wrow0:	.=.+2
nrow0:	.=.+2
ncol:	.=.+2
nrow:	.=.+2
bt0:	.=.+2
s0v:	.=.+2
s1v:	.=.+2
vv:	.=.+2
rtop:	.=.+2
wrow:	.=.+2
psb:	.=.+2
nb:	.=.+2
pb:	.=.+2
gb:	.=.+2
wend:	.=.+2
wsv:	.=.+2
tk:	.=.+2
tk3:	.=.+2
tt:	.=.+2
mk:	.=.+2
srcs:	.=.+2
gofs:	.=.+2
nf:	.=.+1
k012:	.=.+1
