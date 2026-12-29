/ Столкновение спрайта с полем (оверлей TI): pf_hit из coll.c. Проверка против Си на самой
/ БК — test/bkpf.c (make -C test bkpf).
	.globl	_pf_hit, _pf_hit1, _pf_cchk, _pf_csnap, _c1ok, _collide, _coll, _hposm, _pm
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


/ void collide(void) — как в coll.c (HOST): биты регистров столкновений, которые читает игра.
/ Структуры спрайтов постоянные (меняются h и sh), окна — wnd, пересечения спрайтов — plh
_collide:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	jsr	pc, _pf_cchk
	clrb	have0
	movb	ZK+0152, r0		/ P0 и P1 — по Y игрока, 25 строк
	mov	$030, r1
	mov	$w0, r5
	jsr	pc, wnd
	bcs	20f
	incb	have0
	movb	_hposp+1, sp1+4
	bitb	$2, _coll+5		/ P1PF
	bne	1f
	mov	$w0, -(sp)
	mov	$sp1, -(sp)
	jsr	pc, _pf_hit1
	cmp	(sp)+, (sp)+
	tstb	r0
	beq	1f
	bisb	$2, _coll+5
1:	bitb	$4, _coll+015		/ P1PL & 4: P2
	bne	2f
	movb	ZK+0154, r0
	mov	$025, r1
	mov	$w2, r5
	jsr	pc, wnd
	bcs	2f
	movb	_hposp+2, r1
	mov	$_pm+01400, r3
	jsr	pc, plp1
	beq	2f
	bisb	$4, _coll+015
2:	bitb	$010, _coll+015		/ P1PL & 8: P3
	bne	20f
	movb	ZK+0155, r0
	mov	$031, r1
	mov	$w3, r5
	jsr	pc, wnd
	bcs	20f
	movb	_hposp+3, r1
	mov	$_pm+02000, r3
	jsr	pc, plp1
	beq	20f
	bisb	$010, _coll+015
20:	tstb	_coll+1			/ M1PF
	bne	30f
	movb	ZK+0240, r0
	mov	$013, r1
	mov	$wm, r5
	jsr	pc, wnd
	bcs	30f
	movb	_hposm+1, spm+4
	movb	$4, spm+2
	mov	$1, -(sp)		/ K_ANY
	mov	$wm, -(sp)
	mov	$spm, -(sp)
	jsr	pc, _pf_hit
	add	$6, sp
	tstb	r0
	beq	30f
	bisb	$1, _coll+1
30:	mov	$2, cn			/ M2, M3
31:	mov	cn, r4
	movb	ZK+0237(r4), r0
	mov	$013, r1
	mov	$wm, r5
	jsr	pc, wnd
	bcs	39f
	movb	_hposm(r4), spm+4
	clrb	spm+2
	mov	$0177477, pmk		/ ~$C0
	cmp	r4, $2
	bne	32f
	movb	$2, spm+2
	mov	$0177717, pmk		/ ~($C0 >> 2)
32:	bitb	$7, _coll(r4)		/ MnPF
	bne	33f
	mov	$2, -(sp)		/ K_PF012
	mov	$wm, -(sp)
	mov	$spm, -(sp)
	jsr	pc, _pf_hit
	add	$6, sp
	tstb	r0
	beq	33f
	mov	cn, r4
	bisb	$1, _coll(r4)
33:	tstb	have0
	beq	39f
	mov	cn, r4
	bitb	$1, _coll+010(r4)	/ MnPL & 1: P0
	bne	34f
	movb	_hposp, r1
	mov	$_pm+0400, r3
	jsr	pc, plm
	beq	34f
	mov	cn, r4
	bisb	$1, _coll+010(r4)
34:	mov	cn, r4
	bitb	$2, _coll+010(r4)	/ MnPL & 2: P1
	bne	39f
	movb	_hposp+1, r1
	mov	$_pm+01000, r3
	jsr	pc, plm
	beq	39f
	mov	cn, r4
	bisb	$2, _coll+010(r4)
39:	inc	cn
	cmp	cn, $3
	blos	31b
	jsr	pc, _pf_csnap
	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ окно строк (r0 — Y спрайта) - 2 .. + r1, обрезанное по полю 8..192, в (r5); пусто — C
wnd:	sub	$2, r0
	bic	$0177400, r0
	add	r0, r1
	cmp	r0, $010
	bhis	1f
	mov	$010, r0
1:	cmp	r1, $0300
	blos	2f
	mov	$0300, r1
2:	cmp	r0, r1
	bhi	3f
	movb	r0, (r5)
	movb	r1, 1(r5)
	clc
	rts	pc
3:	sec
	rts	pc

/ plp1: P1 (окно w0) и игрок b (r1 — h, r3 — данные, r5 — окно); plm: ракета (spm, wm, pmk) и
/ игрок b (окно w0). Z = 0 — пересекаются. Портят r0..r5
plp1:	mov	$0177400, pmk
	clrb	psh
	movb	_hposp+1, r0
	mov	$_pm+01000, r2
	mov	$w0, r4
	br	plh
plm:	movb	spm+2, psh
	movb	spm+4, r0
	mov	$_pm, r2
	mov	$wm, r4
	mov	$w0, r5
/ r0 — h a, r1 — h b, r2 — данные a, r3 — данные b, r4, r5 — их окна
plh:	bic	$0177400, r0
	bic	$0177400, r1
	clrb	psw
	sub	r0, r1			/ hb - ha
	bge	1f
	neg	r1
	incb	psw			/ b левее: сдвигаются данные a
1:	cmp	r1, $010
	bhis	pl0
	mov	r1, pd
	clr	r0			/ s0 = max
	bisb	(r4), r0
	clr	r1
	bisb	(r5), r1
	cmp	r1, r0
	blos	2f
	mov	r1, r0
2:	clr	r1			/ s1 = min
	bisb	1(r4), r1
	clr	r4
	bisb	1(r5), r4
	cmp	r4, r1
	bhis	3f
	mov	r4, r1
3:	sub	r0, r1
	blt	pl0
	inc	r1
	add	r0, r2
	add	r0, r3
	mov	r1, r4
4:	movb	(r3)+, r1		/ b
	beq	5f
	movb	(r2), r0		/ a & (маска >> sh)
	bic	pmk, r0
	bne	6f
5:	inc	r2
	sob	r4, 4b
pl0:	sez
	rts	pc
6:	tstb	psh
	beq	7f
	asl	r0
	asl	r0
7:	bic	$0177400, r0
	bic	$0177400, r1
	tstb	psw
	beq	8f
	mov	r0, r5
	mov	r1, r0
	mov	r5, r1
8:	mov	pd, r5
	br	10f
9:	asr	r1
10:	dec	r5
	bge	9b
	bitb	r0, r1
	beq	5b
	rts	pc

	.data
_c1ok:	.byte	0
c1key:	.byte	0, 0, 0, 0, 0, 0	/ PY, HPOSP1, рулон, wgen, pmgen P1, ответ
	.even
c1cs:	.word	0, 0, 0, 0, 0, 0, 0, 0
sp1:	.word	_pm+01000		/ struct spd P1 и ракеты (src, sh, mask, h)
	.byte	0, 0377, 0, 0
spm:	.word	_pm
	.byte	0, 0300, 0, 0

	.bss
w0:	.=.+2
w2:	.=.+2
w3:	.=.+2
wm:	.=.+2
cn:	.=.+2
pmk:	.=.+2
pd:	.=.+2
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
have0:	.=.+1
psw:	.=.+1
psh:	.=.+1
