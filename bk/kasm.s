/ Чтение и запись карты (ядро): $4000-$7FFF — страница PG_MAPA, $8000-$99FF — PG_MAPB,
/ видна в окне 0120000. Страницу включают три MOV в 0177130 (строб, код, 0).
	.include "gen/img.inc"
	.globl	_map_rd, _map_wr, _fetch, _fshift, _dlkey, _rowtab
	.globl	_cur_code, _render_mapwr, _map4000, _lms, _want, _wantp, _rflags

/ код 0177130 страницы n в режиме Std10 (как PCODE в smk.h)
PCA = 060 | 02000 | 4			/ PG_MAPA = 3
PCB = 060 | 010				/ PG_MAPB = 4
RF_MOVED = 040

	.text
/ uint8_t map_rd(uint16_t a)
_map_rd:
	mov	2(sp), r0
	mov	$06, @$0177130
	cmp	r0, $0100000
	bhis	1f
	mov	$PCA, @$0177130
	mov	$0, @$0177130
	movb	060000(r0), r0
	br	2f
1:	mov	$PCB, @$0177130
	mov	$0, @$0177130
	movb	020000(r0), r0
2:	mov	$06, @$0177130
	mov	_cur_code, @$0177130
	mov	$0, @$0177130
	bic	$0177400, r0
	rts	pc

/ void map_wr(uint16_t a, uint8_t v): запись и видимая клетка (render_mapwr)
_map_wr:
	mov	2(sp), r0
	movb	4(sp), r1
	cmp	r0, $040000
	bne	3f
	movb	r1, _map4000		/ копия флага оверлея
3:	mov	$06, @$0177130
	cmp	r0, $0100000
	bhis	1f
	mov	$PCA, @$0177130
	mov	$0, @$0177130
	movb	r1, 060000(r0)
	br	2f
1:	mov	$PCB, @$0177130
	mov	$0, @$0177130
	movb	r1, 020000(r0)
2:	mov	$06, @$0177130
	mov	_cur_code, @$0177130
	mov	$0, @$0177130
	jmp	_render_mapwr

/ void fetch(void): видимые строки карты -> want, их адреса rowtab[SROW + i] + SCOL -> lms
/ (dlkey = SROW | SCOL << 8 ставит dl_update). fshift — сдвиг всех строк на столбцы (та же
/ SROW, |d| < 48), иначе 077777. Строки want идут подряд по 48 байт с wantp: при d = ±1
/ wantp сдвигается на d, а ушедший столбец строки i + 1 — место для нового столбца строки i:
/ читается по байту на строку. Иначе (или при выходе за запас WS по краям буфера) — вся
/ карта словами с want + WS; при нечётном SCOL строка i — с want + WS + 48i + 1, её последний
/ байт ложится на пустой первый байт строки i + 1, поэтому строки — снизу вверх.
/ Карта — в 040000..0117777: знак адреса выбирает страницу (PCA/PCB), адреса строк растут
WS = 060
_fetch:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	mov	$077777, _fshift
	movb	_dlkey, r1
	bic	$0177400, r1
	asl	r1
	add	$_rowtab, r1		/ строка 0
	movb	_dlkey+1, r2
	bic	$0177400, r2		/ SCOL
	cmp	r1, frow
	bne	20f
	mov	r2, r5
	sub	fcol, r5		/ d
	mov	r5, r0
	add	$057, r0
	cmp	r0, $0136
	bhi	20f
	mov	r5, _fshift
	mov	r5, r0
	inc	r0
	beq	1f
	cmp	r0, $2
	bne	20f
1:	mov	_wantp, r4
	add	r5, r4
	cmp	r4, $_want
	blo	20f
	cmp	r4, $_want+WS+WS+1
	bhi	20f
	mov	r4, _wantp
	mov	r2, fcol
	mov	$_lms, r0
	mov	$030, r3
2:	add	r5, (r0)+
	sob	r3, 2b
	tst	r5
	bmi	3f
	add	$057, r4		/ d = 1: столбец 47, d = -1: столбец 0
	add	$057, r2
3:	mov	r1, r5
	add	$060, r5
	mov	$PCA, r3
	jsr	pc, fpg
4:	mov	(r1)+, r0
	add	r2, r0
	bmi	5f
	movb	060000(r0), (r4)
	add	$060, r4
	cmp	r1, r5
	blo	4b
	br	30f
5:	mov	$PCB, r3
	jsr	pc, fpg
	br	7f
6:	mov	(r1)+, r0
	add	r2, r0
7:	movb	020000(r0), (r4)
	add	$060, r4
	cmp	r1, r5
	blo	6b
	br	30f
20:	mov	r1, frow
	mov	r2, fcol
	mov	r1, r0
	mov	$_lms, r3
	mov	$030, r4
21:	mov	(r0)+, r5
	add	r2, r5
	mov	r5, (r3)+
	sob	r4, 21b
	mov	$_want+WS, _wantp
	mov	$_want+WS+02120, r3	/ строка 23
	clrb	fodd
	bit	$1, r2
	beq	22f
	inc	_wantp
	incb	fodd
	dec	r2
22:	mov	r1, r5
	add	$060, r1
	clr	fpgc
23:	mov	-(r1), r0
	add	r2, r0
	bmi	24f
	add	$060000, r0
	mov	$PCA, r4
	br	25f
24:	add	$020000, r0
	mov	$PCB, r4
25:	cmp	r4, fpgc
	beq	26f
	mov	r4, fpgc
	mov	r3, -(sp)
	mov	r4, r3
	jsr	pc, fpg
	mov	(sp)+, r3
26:	mov	r3, r4
	.rept	030
	mov	(r0)+, (r4)+
	.endr
	tstb	fodd
	beq	27f
	movb	(r0), (r4)		/ байт 47 — на место пустого байта строки i + 1
27:	sub	$060, r3
	cmp	r1, r5
	bhi	23b
30:	mov	_cur_code, r3
	jsr	pc, fpg
	bisb	$RF_MOVED, _rflags
	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc
fpg:	mov	$06, @$0177130
	mov	r3, @$0177130
	mov	$0, @$0177130
	rts	pc

	.bss
_fshift:	.=.+2
_dlkey:	.=.+2
frow:	.=.+2
fcol:	.=.+2
fpgc:	.=.+2
fodd:	.=.+2
