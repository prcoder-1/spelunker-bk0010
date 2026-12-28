/ Спрайты кадра (оверлей TI): окна P/M -> sp[] (ti.c struct spr), sdt в порядке наложения,
/ строки поля со спрайтами (rspr, rjlo, rjhi), отметки клеток под спрайтами в dirty.
	.globl	_spr_all, _mark_spr, _mark_span
	.globl	_sp, _sdt, _mdat, _rspr, _rjlo, _rjhi, _dirty, _drow, _zk, _pm, _pmchg, _hposp, _hposm, _colpm
ZK = _zk - 0152			/ zp для TI: зеркало $6A..$A2 в ядре (HI->rprep)

/ struct spr
SP_Y0 = 0
SP_Y1 = 1
SP_H = 2
SP_J0 = 3
SP_J1 = 4
SP_SUM = 6
/ struct sd
SD_Y0 = 0
SD_Y1 = 1
SD_H = 2
SD_BIT = 3
SD_J0 = 4
SD_J1 = 5
SD_NF = 6
SD_PAIR = 7
SD_DATA = 010
SD_SIZE = 014
/ запись sprp: ... плоскости PMC_*, годен ли sp[n], его Y окна и HPOS
SC_BIT = 016
SC_OK = 017
SC_Y = 020
SC_H = 021
SPRPN = 022

	.text
/ void spr_all(uint8_t v): строки y0..y1 с данными, HPOS, столбцы клеток и контроль данных
/ шести спрайтов (окно — строки top-2..top-2+len-1 в пределах 8..192; контроль — сдвиг по кругу
/ и + байт строки, у P0+P1 — (a | b) и ещё a); затем sdt, rspr/rjlo/rjhi по VFINE v и mdat ракет
_spr_all:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	movb	014(sp), snos
	movb	_pmchg, schg		/ плоскости, записанные логикой с прошлого разбора
	clrb	_pmchg
	clr	sany
	mov	$sprp, r5
	mov	$_sp, sps
1:	movb	@(r5)+, r0		/ Y окна
	movb	@2(r5), r1		/ HPOS
	bitb	SC_BIT-2(r5), schg
	bne	12f
	tstb	SC_OK-2(r5)
	beq	12f
	cmpb	r0, SC_Y-2(r5)
	bne	12f
	cmpb	r1, SC_H-2(r5)
	bne	12f
	add	$SPRPN-2, r5		/ данные, окно и HPOS те же — sp[n] годен
	jmp	85f
12:	movb	r0, SC_Y-2(r5)
	movb	r1, SC_H-2(r5)
	clrb	SC_OK-2(r5)
	tstb	snos			/ без контроля данных sp[n] не сравнить с будущим
	bne	13f
	incb	SC_OK-2(r5)
13:	inc	sany
	sub	$2, r0
	bic	$0177400, r0		/ s
	mov	(r5)+, r1		/ len
	cmp	r0, $010
	bhis	2f
	add	r0, r1
	sub	$010, r1		/ len - (8 - s)
	bgt	5f
	clr	r1
5:	mov	$010, r0
2:	cmp	r0, $0301
	blo	3f
	clr	r1
	br	4f
3:	mov	r0, r2
	add	r1, r2
	cmp	r2, $0301
	blos	4f
	mov	$0301, r1
	sub	r0, r1
4:	movb	@(r5)+, r4		/ сумма с HPOS
	bic	$0177400, r4
	mov	r4, sh
	mov	(r5)+, sw
	mov	(r5)+, r2
	add	r0, r2			/ a + s
	mov	(r5)+, r3		/ пара P0+P1?
	mov	(r5)+, snm
	movb	$1, sy0
	clrb	sy1
	tst	r1
	beq	8f
	mov	r5, -(sp)
	mov	r0, r5
	sub	r2, r5			/ строка = r5 + адрес
	tst	r3
	bne	20f
	jsr	pc, sc1
	beq	7f
	jsr	pc, syset
	tstb	snos
	bne	7f
10:	movb	(r2)+, r0		/ контроль: непустые строки y0..y1
	bic	snm, r0
	beq	11f
	asl	r4
	adc	r4
	add	r0, r4
11:	cmp	r2, r3
	blo	10b
	br	7f
20:	jsr	pc, sc2
	beq	7f
	jsr	pc, syset
	tstb	snos
	bne	7f
21:	movb	0400(r2), r0
	bisb	(r2), r0
	bic	$0177400, r0
	beq	22f
	asl	r4
	adc	r4
	add	r0, r4
	movb	(r2), r0
	bic	$0177400, r0
	add	r0, r4
22:	inc	r2
	cmp	r2, r3
	blo	21b
7:	mov	(sp)+, r5
8:	mov	sps, r3			/ sp[n]
	clr	r0
	bisb	sy0, r0
	add	r0, r4
	clr	r0
	bisb	sy1, r0
	swab	r0
	add	r0, r4
	mov	r4, SP_SUM(r3)
	movb	sy0, SP_Y0(r3)
	movb	sy1, SP_Y1(r3)
	mov	sh, r0
	movb	r0, SP_H(r3)
	mov	r0, r1
	add	sw, r1
	sub	$041, r1		/ c1 = h + w - 33
	sub	$040, r0		/ c0 = h - 32
	mov	r0, r2
	bge	81f
	clr	r2
81:	mov	r1, r4
	cmp	r4, $0277
	ble	82f
	mov	$0277, r4
82:	asr	r2
	asr	r2
	movb	r2, SP_J0(r3)
	asr	r4
	asr	r4
	movb	r4, SP_J1(r3)
	tst	r1			/ за краем поля — пусто
	blt	83f
	cmp	r0, $0277
	ble	84f
83:	movb	$1, SP_Y0(r3)
	clrb	SP_Y1(r3)
84:	add	$SPRPN-016, r5
85:	add	$010, sps
	cmp	r5, $sprp+6*SPRPN
	bhis	9f
	jmp	1b
9:	movb	012(sp), r0		/ v
	tst	sany
	bne	92f
	cmpb	r0, sv
	bne	92f
	cmpb	_colpm+2, scol
	bne	92f
	jmp	50f			/ спрайты, VFINE и цвет вагонетки те же: sdt, rspr, mdat годны
92:	movb	r0, sv
	movb	_colpm+2, scol
	mov	$_rspr, r0		/ rspr = 0, rjlo = $FF, rjhi = 0 — словами
	mov	$_rjlo, r1
	mov	$_rjhi, r2
	mov	$014, r3
91:	clr	(r0)+
	mov	$-1, (r1)+
	clr	(r2)+
	sob	r3, 91b
	mov	$sdtab, r5
	mov	$_sdt, r4
30:	clr	r3
	bisb	(r5)+, r3
	add	$_sp, r3		/ sp[n]
	movb	SP_Y0(r3), SD_Y0(r4)
	movb	SP_Y1(r3), SD_Y1(r4)
	movb	SP_H(r3), SD_H(r4)
	movb	SP_J0(r3), SD_J0(r4)
	movb	SP_J1(r3), SD_J1(r4)
	movb	(r5)+, SD_BIT(r4)
	movb	(r5)+, SD_NF(r4)
	clrb	SD_PAIR(r4)
	movb	(r5)+, r0		/ вид: 0 — P0+P1, 1 — P2, 2 — P3, 3 — ракета
	mov	(r5)+, r1		/ данные (у ракеты — mdat[n - 3])
	mov	r1, SD_DATA(r4)
	tstb	r0
	bne	31f
	movb	$1, SD_PAIR(r4)
	br	40f
31:	cmpb	r0, $1
	bne	32f
	cmpb	_colpm+2, $0104		/ вагонетка
	bne	40f
	clrb	SD_NF(r4)
	br	40f
32:	cmpb	r0, $3
	blo	40f
	movb	(r5), r2		/ сдвиг
	clr	r0
	bisb	SP_Y0(r3), r0
	sub	r0, SD_DATA(r4)		/ data = m - y0
	cmpb	SP_Y0(r3), SP_Y1(r3)
	bhi	40f
	mov	r5, -(sp)
	mov	r4, -(sp)
	clr	r4
	bisb	SP_Y1(r3), r4
	sub	r0, r4
	inc	r4			/ строк
	add	$_pm, r0
33:	movb	(r0)+, r5
	mov	r2, -(sp)
	beq	35f
34:	asl	r5
	dec	r2
	bne	34b
35:	mov	(sp)+, r2
	bic	$0177477, r5
	movb	r5, (r1)+
	sob	r4, 33b
	mov	(sp)+, r4
	mov	(sp)+, r5
40:	add	$2, r5			/ сдвиг и пусто
	cmpb	SP_Y0(r3), SP_Y1(r3)
	bhi	49f
	movb	SP_Y0(r3), r0		/ i0 = (y0 - 8 + v) >> 3
	bic	$0177400, r0
	sub	$010, r0
	movb	012(sp), r2
	bic	$0177400, r2
	add	r2, r0
	asr	r0
	asr	r0
	asr	r0
	movb	SP_Y1(r3), r1		/ i1
	bic	$0177400, r1
	sub	$010, r1
	add	r2, r1
	asr	r1
	asr	r1
	asr	r1
	sub	r0, r1
	inc	r1			/ строк поля
	movb	SD_BIT(r4), r2
41:	bisb	r2, _rspr(r0)
	cmpb	SD_J0(r4), _rjlo(r0)
	bhis	42f
	movb	SD_J0(r4), _rjlo(r0)
42:	cmpb	SD_J1(r4), _rjhi(r0)
	blos	43f
	movb	SD_J1(r4), _rjhi(r0)
43:	inc	r0
	sob	r1, 41b
49:	add	$SD_SIZE, r4
	cmp	r5, $sdtab+060
	bhis	50f
	jmp	30b
50:	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ строки окна спрайта: r2 — первая, r1 — их число (> 0). Пустые — по две за шаг, последняя
/ непустая — с конца. Выход: Z — пусто, иначе r2 — первая непустая, r3 — за последней. sc1 — байт
/ & маска (snm), sc2 — P0 | P1 (P1 на 0400 дальше). Портят r0, r1
sc1:	mov	r2, r3
	add	r1, r3
	asr	r1
	bcc	2f
	movb	(r2)+, r0
	bic	snm, r0
	bne	5f
2:	tst	r1
	beq	9f
3:	movb	(r2)+, r0
	bisb	(r2)+, r0
	bic	snm, r0
	bne	4f
	sob	r1, 3b
9:	sez
	rts	pc
4:	sub	$2, r2
	movb	(r2)+, r0
	bic	snm, r0
	bne	5f
	inc	r2
5:	dec	r2
6:	movb	-(r3), r0
	bic	snm, r0
	beq	6b
	inc	r3
	clz
	rts	pc

sc2:	mov	r2, r3
	add	r1, r3
	asr	r1
	bcc	2f
	movb	0400(r2), r0
	bisb	(r2)+, r0
	bic	$0177400, r0
	bne	5f
2:	tst	r1
	beq	9f
3:	movb	0400(r2), r0
	bisb	(r2)+, r0
	bisb	0400(r2), r0
	bisb	(r2)+, r0
	bic	$0177400, r0
	bne	4f
	sob	r1, 3b
9:	sez
	rts	pc
4:	sub	$2, r2
	movb	0400(r2), r0
	bisb	(r2)+, r0
	bic	$0177400, r0
	bne	5f
	inc	r2
5:	dec	r2
6:	movb	-(r3), r0
	bisb	0400(r3), r0
	bic	$0177400, r0
	beq	6b
	inc	r3
	clz
	rts	pc

/ sy0, sy1 по r2, r3 (r5 — строка минус адрес)
syset:	mov	r5, r0
	add	r2, r0
	movb	r0, sy0
	mov	r5, r0
	add	r3, r0
	dec	r0
	movb	r0, sy1
	rts	pc

/ void mark_spr(const struct spr *p, uint8_t v, int16_t dy, int16_t dx): клетки под спрайтом
/ (dy, dx — его изображение уехало с полем на dy строк вверх, dx столбцов влево) -> dirty
_mark_spr:
	mov	2(sp), r0
	cmpb	SP_Y0(r0), SP_Y1(r0)
	bhi	9f
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	clr	r3
	bisb	SP_Y0(r0), r3
	sub	014(sp), r3		/ a = y0 - dy
	clr	r4
	bisb	SP_Y1(r0), r4
	sub	014(sp), r4		/ b
	clr	r1
	bisb	SP_J0(r0), r1
	sub	016(sp), r1		/ j0
	clr	r2
	bisb	SP_J1(r0), r2
	sub	016(sp), r2		/ j1
	cmp	r3, $010
	bge	1f
	mov	$010, r3
1:	cmp	r4, $0300
	ble	2f
	mov	$0300, r4
2:	tst	r1
	bge	3f
	clr	r1
3:	cmp	r2, $057
	ble	4f
	mov	$057, r2
4:	cmp	r3, r4
	bgt	8f
	cmp	r1, r2
	bgt	8f
	movb	012(sp), r0		/ v
	bic	$0177400, r0
	sub	$010, r0
	add	r0, r3
	add	r0, r4
	asr	r3
	asr	r3
	asr	r3			/ i0
	asr	r4
	asr	r4
	asr	r4			/ i1
	sub	r3, r4
	inc	r4
5:	mov	r3, r0
	jsr	pc, mspan
	inc	r3
	sob	r4, 5b
8:	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
9:	rts	pc

/ void mark_span(uint8_t i, uint8_t j0, uint8_t j1)
_mark_span:
	mov	r2, -(sp)
	movb	4(sp), r0
	bic	$0177400, r0
	movb	6(sp), r1
	bic	$0177400, r1
	movb	010(sp), r2
	bic	$0177400, r2
	jsr	pc, mspan
	mov	(sp)+, r2
	rts	pc

/ клетки r1..r2 строки r0 -> dirty, drow[r0] = 1. Портит r0, сохраняет r1, r2
mspan:	movb	$1, _drow(r0)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r0, r3
	asl	r0
	add	r3, r0
	asl	r0
	add	$_dirty, r0		/ dirty + 6i
	mov	r1, r3
	asr	r3
	asr	r3
	asr	r3
	add	r3, r0			/ байт j0
	mov	r2, r4
	asr	r4
	asr	r4
	asr	r4
	sub	r3, r4			/ байтов до j1
	mov	r1, r3
	bic	$0177770, r3
	movb	lom(r3), r3
	tst	r4
	bne	2f
	mov	r2, r4			/ один байт: m0 & m1
	bic	$0177770, r4
	movb	him(r4), r4
	com	r4
	bic	r4, r3
	bisb	r3, (r0)
	br	5f
2:	bisb	r3, (r0)+
3:	dec	r4
	beq	4f
	movb	$-1, (r0)+
	br	3b
4:	mov	r2, r3
	bic	$0177770, r3
	bisb	him(r3), (r0)
5:	mov	(sp)+, r4
	mov	(sp)+, r3
	rts	pc

	.data
/ окна спрайтов: адрес top, len, адрес HPOS, ширина, данные a, пара (b = a + 0400), ~маска | $FF00
/ ... плоскости, годен, Y, HPOS
sprp:	.word	ZK+0152, 031, _hposp, 010, _pm+0400, 1, 0177400
	.byte	6, 0, 0, 0
	.word	ZK+0154, 026, _hposp+2, 010, _pm+01400, 0, 0177400
	.byte	010, 0, 0, 0
	.word	ZK+0155, 032, _hposp+3, 010, _pm+02000, 0, 0177400
	.byte	020, 0, 0, 0
	.word	ZK+0240, 014, _hposm+1, 2, _pm, 0, 0177763
	.byte	1, 0, 0, 0
	.word	ZK+0241, 014, _hposm+2, 2, _pm, 0, 0177717
	.byte	1, 0, 0, 0
	.word	ZK+0242, 014, _hposm+3, 2, _pm, 0, 0177477
	.byte	1, 0, 0, 0
sv:	.byte	0377			/ v и colpm[2] прошлого sdt (0377 — sdt ещё нет)
scol:	.byte	0
/ sdt по порядку наложения (M3, P3, M2, P2, M1, P0+P1): смещение sp[n], разряд, ~заливка, вид,
/ данные (слово), сдвиг байта ракеты к разрядам 7..6
sdtab:	.byte	050, 040, 0252, 3
	.word	_mdat+030
	.byte	0, 0
	.byte	020, 4, 0252, 2
	.word	_pm+02000
	.byte	0, 0
	.byte	040, 020, 0252, 3
	.word	_mdat+014
	.byte	2, 0
	.byte	010, 2, 0252, 1
	.word	_pm+01400
	.byte	0, 0
	.byte	030, 010, 0, 3
	.word	_mdat
	.byte	4, 0
	.byte	0, 1, 0377, 0
	.word	_pm+0400
	.byte	0, 0
lom:	.byte	0377, 0376, 0374, 0370, 0360, 0340, 0300, 0200
him:	.byte	1, 3, 7, 017, 037, 077, 0177, 0377

	.bss
sps:	.=.+2
sh:	.=.+2
sw:	.=.+2
snm:	.=.+2
sy0:	.=.+1
sy1:	.=.+1
snos:	.=.+2
sany:	.=.+2
schg:	.=.+2
