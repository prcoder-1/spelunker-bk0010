/ Столкновение спрайта с полем (оверлей TI): pf_hit из coll.c. Проверка против Си на самой
/ БК — test/bkpf.c (make -C test bkpf).
	.globl	_pf_hit
	.globl	_bsh, _wantp, _cs, _vscrol, _t2, _t12, _tany, _cflags, _gflag, _csd_coll

CK = 0176000				/ сегмент 7 страницы TI: символ -> байт csd_coll (ti_init)
CB = 0176200				/ ... и его разряд

	.text
/ uint8_t pf_hit(const struct spd *d, const struct win *w, uint8_t kind) — как в coll.c (HOST):
/ есть ли точки спрайта d в строках окна w над точками поля вида kind (0 — PF1, 1 — любые,
/ 2 — PF0..PF2). spd: src 0, sh 2, mask 3, h 4; win: s0, s1 (s0 >= 8).
/ Смещение off клетки в спрайте для j0..j1 всегда -3..7: проверка из Си не нужна.
/ use3 (PF012, символ без разряда 7): t12 | t3 = tany
_pf_hit:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	mov	012(sp), r5		/ d
	clr	r0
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
	movb	016(sp), r0		/ kind
	clrb	k012
	mov	$2, r1
	mov	$_t2, r2
	tstb	r0
	beq	2f
	mov	$7, r1
	mov	$_tany, r2
	cmpb	r0, $1
	beq	2f
	mov	$_t12, r2
	cmpb	r0, $2
	bne	2f
	incb	k012
2:	movb	r1, nf
	mov	r2, tk
	mov	r2, tk3
	mov	(r5), r4		/ src
	cmpb	3(r5), $-1
	bne	3f
	mov	r4, psb			/ игрок: байты как есть, без use3
	br	phband
3:	mov	$_tany, tk3
	mov	s0v, r0			/ ракета (окно до 12 строк): (src[s] << sh) & mask — в rbuf
	add	r0, r4
	mov	$rbuf, r3
	mov	r3, psb
	sub	r0, psb
	mov	s1v, r1
	sub	r0, r1
	inc	r1
	clr	r2
	bisb	3(r5), r2
	com	r2
	movb	2(r5), r5
	cmpb	r5, $2
	beq	4f
	cmpb	r5, $4
	beq	4f
	clr	r5
4:	clr	r0
	bisb	(r4)+, r0
	bit	$4, r5
	beq	5f
	asl	r0
	asl	r0
	asl	r0
	asl	r0
5:	bit	$2, r5
	beq	6f
	asl	r0
	asl	r0
6:	bic	r2, r0
	movb	r0, (r3)+
	sob	r1, 4b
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
	cmpb	r1, $4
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
	bisb	(r2), r5
	add	tt, r5
	bitb	(r5), r0
	bne	phr1
5:	inc	r2
	sob	r3, 4b
	mov	wsv, r3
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
	clrb	_cflags(r0)
	mov	$010, r5
1:	clr	r2
	bisb	(r1)+, r2
	bisb	_gflag(r2), _cflags(r0)
	sob	r5, 1b
	br	phcf

	.bss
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
rbuf:	.=.+040			/ строки ракеты (окно до 32 строк; в collide — 12)
nf:	.=.+1
k012:	.=.+1
