/ Вывод клеток игрового поля (оверлей TI, страница PG_TITLE). Глифы в формате БК — в cs_bk
/ (сегмент 7 страницы TI) по плоскостям: байт строки l символа c — CSBKC + l*0400 + (int8)c,
/ символ, прочитанный movb со знаком, сразу служит индексом. Таблицы сегмента 7 заполняет ti_init.
	.globl	_draw_full, _draw_dirty, _glyph_diff, _spr_lines, _scn
	.globl	_wantp, _dirty, _drow, _cs, _rflags, _csd_draw, _cs_drawn, _avis, _bsh, _exp4
	.globl	_sdt, _rspr, _rjlo, _rjhi, _nab, _roll, _amask, _arow, _gdb, _crows
	.globl	_hshift, _lcopy, _lclear, _mask_shift, _amask_rect, _anim_dirty

CSBK = 0170000				/ 8 плоскостей по 0400
CSBKC = CSBK + 0200
PPM = 0174000				/ P0+P1: маска точек по (d0 << 4) | d1
PPC = 0174400				/ ... их цвета
CONV0 = 0175000				/ байт глифа -> байт БК
CONV1 = 0175400				/ ... для инверсного символа (PF3)
CK = 0176000				/ символ & 0177 -> номер байта маски (c >> 3)
CB = 0176200				/ ... и разряд в нём
ISA = 0176400				/ (int8)символ + 0200 -> анимированный ли (не 0)
VRAM = 040000
YOFF = 2
RF_FULL = 2
/ запись sdt (struct sd в ti.c)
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
NSPR = 6

	.text
/ строка поля r5: строки глифа l0..l0+nl-1 на строках развёртки sa..sb, адрес экрана rbase;
/ cfast — вывод клетки без спрайтов. Портит r0, r1
rowset:
	mov	r5, r0
	asl	r0
	asl	r0
	asl	r0
	add	$010, r0
	sub	dv, r0
	mov	r0, sl0			/ строка развёртки строки 0 глифа: 8 + 8i - v
	clr	l0
	mov	$010, nl
	tst	r5
	bne	1f
	mov	dv, l0			/ верхняя строка поля: строки глифа v..7
	sub	dv, nl
	br	2f
1:	cmp	r5, $027
	bne	2f
	mov	dv, nl			/ нижняя: 0..v
	inc	nl
2:	add	l0, r0
	mov	r0, sa
	mov	r0, r1
	add	nl, r1
	dec	r1
	mov	r1, sb
	add	$YOFF, r0
	add	_roll, r0
	bic	$0177400, r0		/ строка ОЗУ экрана с учётом рулона
	mov	r0, r1
	add	nl, r1
	swab	r0
	clc
	ror	r0
	asr	r0			/ * 0100
	add	$VRAM+010, r0
	mov	r0, rbase
	mov	$cfastp, r0
	cmp	r1, $0400		/ строки клеток за концом ОЗУ экрана — только cfastp
	bhi	3f
	cmp	nl, $010
	bne	3f
	mov	$cfast8, r0
3:	mov	r0, cfast
	rts	pc

/ клетка без спрайтов: r0 — символ (со знаком), r1 — адрес на экране. Портит r0, r1
cfast8:
	movb	CSBKC(r0), (r1)
	movb	CSBKC+0400(r0), 0100(r1)
	movb	CSBKC+01000(r0), 0200(r1)
	movb	CSBKC+01400(r0), 0300(r1)
	movb	CSBKC+02000(r0), 0400(r1)
	movb	CSBKC+02400(r0), 0500(r1)
	movb	CSBKC+03000(r0), 0600(r1)
	movb	CSBKC+03400(r0), 0700(r1)
	rts	pc

cfastp:
	mov	r2, -(sp)
	mov	l0, r2
	swab	r2
	add	r2, r0
	add	$CSBKC, r0
	mov	nl, r2
1:	movb	(r0), (r1)
	add	$0400, r0
	add	$0100, r1
	bpl	2f
	sub	$040000, r1		/ рулон: за 077777 — снова 040000
2:	sob	r2, 1b
	mov	(sp)+, r2
	rts	pc

/ клетка в строке со спрайтами (r3 — столбец): глиф в буфер, спрайты поверх (порядок sdt —
/ как в overlay: M3, P3, M2, P2, M1, P0+P1), буфер на экран
cslow:
	cmpb	r3, rjl
	blo	1f
	cmpb	r3, rjh
	blos	2f
1:	jmp	@cfast
2:	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	mov	r1, -(sp)
	movb	CSBKC(r0), buf
	movb	CSBKC+0400(r0), buf+1
	movb	CSBKC+01000(r0), buf+2
	movb	CSBKC+01400(r0), buf+3
	movb	CSBKC+02000(r0), buf+4
	movb	CSBKC+02400(r0), buf+5
	movb	CSBKC+03000(r0), buf+6
	movb	CSBKC+03400(r0), buf+7
	mov	$_sdt, r5
	mov	$NSPR, scnt
3:	bitb	SD_BIT(r5), rmask
	beq	8f
	cmpb	r3, SD_J0(r5)
	blo	8f
	cmpb	r3, SD_J1(r5)
	bhi	8f
	mov	r3, r0			/ off = 32 + 4j - h, точки клетки задевают h..h+7
	asl	r0
	asl	r0
	add	$040, r0
	clr	r1
	bisb	SD_H(r5), r1
	sub	r1, r0
	cmp	r0, $-3
	blt	8f
	cmp	r0, $7
	bgt	8f
	add	$3, r0
	swab	r0
	add	$_bsh, r0
	mov	r0, sT			/ bsh[off + 3]
	clr	r0
	bisb	SD_Y0(r5), r0		/ строки развёртки: спрайт и строка поля
	cmp	r0, sa
	bhis	4f
	mov	sa, r0
4:	clr	r1
	bisb	SD_Y1(r5), r1
	cmp	r1, sb
	blos	5f
	mov	sb, r1
5:	sub	r0, r1
	blt	8f
	inc	r1
	mov	r0, r2
	sub	sl0, r2
	add	$buf, r2
	mov	SD_DATA(r5), r4
	add	r0, r4
	mov	r5, -(sp)
	mov	r3, -(sp)
	mov	sT, r3
	tstb	SD_PAIR(r5)
	bne	6f
	movb	SD_NF(r5), r5
	jsr	pc, ga
	br	7f
6:	jsr	pc, pa
7:	mov	(sp)+, r3
	mov	(sp)+, r5
8:	add	$SD_SIZE, r5
	dec	scnt
	bne	3b
	mov	(sp)+, r1
	mov	$buf, r0
	add	l0, r0
	mov	nl, r2
9:	movb	(r0)+, (r1)
	add	$0100, r1
	bpl	91f
	sub	$040000, r1
91:	sob	r2, 9b
	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ спрайт одного цвета: r4 — данные строк, r2 — буфер, r1 — строк, r3 — bsh[off+3], r5 — ~заливка
ga:	clr	r0
	bisb	(r4)+, r0
	add	r3, r0
	movb	(r0), r0
	beq	1f
	movb	_exp4(r0), r0
	bicb	r0, (r2)
	bic	r5, r0
	bisb	r0, (r2)
1:	inc	r2
	sob	r1, ga
	rts	pc

/ P0 и P1 (r4 — PM0, PM1 — на 0400 дальше): перекрытие — свой цвет
pa:	clr	r0
	bisb	0400(r4), r0
	add	r3, r0
	movb	(r0), r5		/ d1
	clr	r0
	bisb	(r4)+, r0
	add	r3, r0
	movb	(r0), r0		/ d0
	asl	r0
	asl	r0
	asl	r0
	asl	r0
	bis	r5, r0
	beq	1f
	bicb	PPM(r0), (r2)
	bisb	PPC(r0), (r2)
1:	inc	r2
	sob	r1, pa
	rts	pc

/ void draw_dirty(uint8_t v): клетки по битам dirty (строки — по drow)
_draw_dirty:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	movb	012(sp), r0
	bic	$0177400, r0
	mov	r0, dv
	mov	_wantp, wrow
	mov	$_dirty, r4
	clr	r5
1:	tstb	_drow(r5)
	bne	2f
	add	$6, r4
	br	6f
2:	clrb	_drow(r5)
	jsr	pc, rowset
	mov	cfast, cfn
	movb	_rspr(r5), rmask
	beq	21f
	movb	_rjlo(r5), rjl
	movb	_rjhi(r5), rjh
	mov	$cslow, cfn
21:	clr	r3
	mov	$6, dcnt
3:	clr	r2
	bisb	(r4), r2
	beq	5f
	clrb	(r4)
	mov	r3, -(sp)
4:	asr	r2
	bcc	41f
	mov	wrow, r0
	add	r3, r0
	movb	(r0), r0
	mov	rbase, r1
	add	r3, r1
	jsr	pc, @cfn
41:	inc	r3
	tst	r2
	bne	4b
	mov	(sp)+, r3
5:	inc	r4
	add	$010, r3
	dec	dcnt
	bne	3b
6:	add	$060, wrow
	inc	r5
	cmp	r5, $030
	blo	1b
	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ void draw_full(uint8_t v): всё поле без спрайтов
_draw_full:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	movb	012(sp), r0
	bic	$0177400, r0
	mov	r0, dv
	mov	_wantp, r4
	clr	r5
1:	jsr	pc, rowset
	mov	rbase, r3
	mov	$060, r2
	cmp	cfast, $cfast8
	bne	3f
2:	movb	(r4)+, r0
	movb	CSBKC(r0), (r3)
	movb	CSBKC+0400(r0), 0100(r3)
	movb	CSBKC+01000(r0), 0200(r3)
	movb	CSBKC+01400(r0), 0300(r3)
	movb	CSBKC+02000(r0), 0400(r3)
	movb	CSBKC+02400(r0), 0500(r3)
	movb	CSBKC+03000(r0), 0600(r3)
	movb	CSBKC+03400(r0), 0700(r3)
	inc	r3
	sob	r2, 2b
	br	4f
3:	movb	(r4)+, r0
	mov	r3, r1
	jsr	pc, cfastp
	inc	r3
	sob	r2, 3b
4:	inc	r5
	cmp	r5, $030
	blo	1b
	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ uint8_t glyph_diff(uint8_t *gd): глифы, изменённые с прошлого вывода, -> cs_drawn и cs_bk.
/ При RF_FULL сверяются все; иначе — отмеченные csd_draw, но анимированные символы без клеток
/ на экране (не в avis) ждут в pend, пока клетки не появятся. gd[k] — изменённые символы
/ с клетками (avis); результат — есть ли такие
_glyph_diff:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	bitb	$RF_FULL, _rflags
	beq	5f
	mov	$_cs, r4
	mov	$_cs_drawn, r3
	clr	r5
1:	jsr	pc, gcmp
	add	$010, r4
	add	$010, r3
	inc	r5
	cmp	r5, $0200
	blo	1b
	mov	$_csd_draw, r0
	mov	$pend, r2
	mov	$020, r1
2:	clrb	(r0)+
	clrb	(r2)+
	sob	r1, 2b
	clr	r0
	br	9f
5:	mov	012(sp), r4		/ gd — словами, как и маски (по 16 символов)
	clr	anyg
	clr	r5
6:	mov	_csd_draw(r5), r1
	bis	pend(r5), r1
	beq	65f
	clr	_csd_draw(r5)
	mov	_avis(r5), r2
	bis	_nab(r5), r2		/ с клетками или не анимированные — сверить сейчас
	mov	r1, r3
	bic	r2, r3
	mov	r3, pend(r5)
	com	r2
	bic	r2, r1
	beq	65f
	mov	r5, -(sp)
	mov	r4, -(sp)
	mov	r1, gm
	asl	r5
	asl	r5
	asl	r5
	mov	r5, gc			/ первый символ слова
	mov	$1, gbit
	clr	gres
7:	clc
	ror	gm
	bcc	71f
	mov	gc, r5
	mov	r5, r4
	asl	r4
	asl	r4
	asl	r4
	mov	r4, r3
	add	$_cs, r4
	add	$_cs_drawn, r3
	jsr	pc, gcmp
	beq	71f
	bis	gbit, gres
71:	inc	gc
	asl	gbit
	tst	gm
	bne	7b
	mov	(sp)+, r4
	mov	(sp)+, r5
	mov	_avis(r5), r1
	com	r1
	bic	r1, gres
	mov	gres, (r4)+
	bis	gres, anyg
	br	66f
65:	clr	(r4)+
66:	add	$2, r5
	cmp	r5, $020
	blo	6b
	clr	r0
	tst	anyg
	beq	9f
	inc	r0
9:	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ r4 — глиф в cs, r3 — в cs_drawn, r5 — символ 0..127: сменился — запомнить и перевести в cs_bk
/ (оба варианта цвета), r0 = 1; иначе r0 = 0. Портит r0..r2
gcmp:	cmp	(r4), (r3)
	bne	1f
	cmp	2(r4), 2(r3)
	bne	1f
	cmp	4(r4), 4(r3)
	bne	1f
	cmp	6(r4), 6(r3)
	bne	1f
	clr	r0
	rts	pc
1:	mov	(r4), (r3)
	mov	2(r4), 2(r3)
	mov	4(r4), 4(r3)
	mov	6(r4), 6(r3)
	mov	r4, r1
	mov	r5, r2
	add	$CSBKC, r2
	.rept	010
	clr	r0
	bisb	(r1)+, r0
	movb	CONV0(r0), (r2)
	movb	CONV1(r0), -0200(r2)
	add	$0400, r2
	.endr
	mov	$1, r0
	rts	pc

/ void spr_lines(void): строки спрайта по scn (ti.c struct scan) — первая и последняя
/ непустая, контрольная сумма: сдвиг по кругу и + байт (у P0+P1 — a | b, затем ещё a)
SC_A = _scn
SC_B = _scn+2
SC_LEN = _scn+4
SC_NM = _scn+6
SC_S = _scn+010
SC_SUM = _scn+012
SC_Y0 = _scn+014
SC_Y1 = _scn+015
_spr_lines:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	mov	SC_LEN, r3
	beq	9f
	mov	SC_A, r1
	mov	SC_B, r2
	mov	SC_S, r4
	mov	SC_SUM, r5
	tst	r2
	bne	20f
	mov	SC_NM, r2
1:	movb	(r1)+, r0
	bic	r2, r0
	bne	3f
	inc	r4
	sob	r3, 1b
	br	8f
3:	movb	r4, SC_Y0
	br	5f
4:	movb	(r1)+, r0
	bic	r2, r0
	beq	6f
5:	movb	r4, SC_Y1
	asl	r5
	adc	r5
	add	r0, r5
6:	inc	r4
	sob	r3, 4b
	br	8f
20:	movb	(r1)+, r0
	bisb	(r2)+, r0
	bic	$0177400, r0
	bne	23f
	inc	r4
	sob	r3, 20b
	br	8f
23:	movb	r4, SC_Y0
	br	25f
24:	movb	(r1)+, r0
	bisb	(r2)+, r0
	bic	$0177400, r0
	beq	26f
25:	movb	r4, SC_Y1
	asl	r5
	adc	r5
	add	r0, r5
	movb	-1(r1), r0
	bic	$0177400, r0
	add	r0, r5
26:	inc	r4
	sob	r3, 24b
8:	mov	r5, SC_SUM
9:	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc


/ void hshift(int16_t dx): строки поля 8..192 сдвинуть на dx байт (dx > 0 — влево; рулон учтён):
/ чётный — словами, нечётный — байтами; вход в развёрнутый блок пропускает лишние пересылки
_hshift:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	010(sp), r2		/ dx
	mov	_roll, r3
	add	$010+YOFF, r3
	bic	$0177400, r3
	swab	r3
	clc
	ror	r3
	asr	r3
	add	$VRAM+010, r3		/ адрес строки 8
	mov	$0271, r4		/ 185 строк
	tst	r2
	bmi	5f
	mov	r2, hsrc		/ источник: +dx
	mov	r2, r0
	bit	$1, r2
	bne	3f
	add	$blkf-2, r0		/ 24 - dx/2 слов
	br	4f
3:	asl	r0
	add	$blkfb-2, r0		/ 48 - dx байт
4:	mov	r0, hent
	clr	r2			/ приёмник: начало строки
	br	1f
5:	neg	r2			/ вправо: с конца строки
	mov	$060, r0
	sub	r2, r0
	mov	r0, hsrc		/ конец источника: +060 - |dx|
	mov	r2, r0
	bit	$1, r2
	bne	6f
	add	$blkb-2, r0
	br	7f
6:	asl	r0
	add	$blkbb-2, r0
7:	mov	r0, hent
	mov	$060, r2		/ приёмник: конец строки
1:	mov	r3, r0
	add	r2, r0
	mov	r3, r1
	add	hsrc, r1
	jsr	pc, @hent
	add	$0100, r3
	bpl	2f
	sub	$040000, r3
2:	sob	r4, 1b
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ void lcopy(uint16_t dst, uint16_t src): 24 слова (ширина поля)
_lcopy:
	mov	2(sp), r0
	mov	4(sp), r1
	mov	(r1)+, (r0)+
blkf:	.rept	027
	mov	(r1)+, (r0)+
	.endr
	rts	pc
blkb:	.rept	027
	mov	-(r1), -(r0)
	.endr
	rts	pc
blkfb:	.rept	057
	movb	(r1)+, (r0)+
	.endr
	rts	pc
blkbb:	.rept	057
	movb	-(r1), -(r0)
	.endr
	rts	pc

/ void lclear(uint16_t a): 24 слова нулями
_lclear:
	mov	2(sp), r0
	.rept	030
	clr	(r0)+
	.endr
	rts	pc

/ void mask_shift(uint8_t *m, int16_t dx): 24 строки по 48 разрядов (6 байт) сдвинуть на dx
/ клеток: dx > 0 — к меньшим номерам; освободившиеся — нули
_mask_shift:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	6(sp), r0
	mov	010(sp), r1
	beq	9f
	bmi	5f
1:	mov	r0, r2
	mov	$030, r3
2:	clc
	ror	4(r2)
	ror	2(r2)
	ror	(r2)
	add	$6, r2
	sob	r3, 2b
	sob	r1, 1b
	br	9f
5:	neg	r1
6:	mov	r0, r2
	mov	$030, r3
7:	clc
	rol	(r2)
	rol	2(r2)
	rol	4(r2)
	add	$6, r2
	sob	r3, 7b
	sob	r1, 6b
9:	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ void amask_rect(uint8_t i0, uint8_t i1, uint8_t j0, uint8_t j1): клетки want анимированных
/ символов в строках i0..i1, столбцах j0..j1 -> разряды amask, arow, avis (только установка)
_amask_rect:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	mov	012(sp), r5		/ i0
	bic	$0177400, r5
	mov	014(sp), r0
	bic	$0177400, r0
	mov	r0, ai1
	mov	016(sp), r0
	bic	$0177400, r0
	mov	r0, aj0
	mov	020(sp), r0
	bic	$0177400, r0
	mov	r0, aj1
	mov	r5, r3			/ 6i
	asl	r3
	add	r5, r3
	asl	r3
	mov	r5, r2			/ want + 48i
	asl	r2
	asl	r2
	asl	r2
	asl	r2
	mov	r2, r0
	asl	r2
	add	r0, r2
	add	_wantp, r2
1:	movb	CK(r5), ari8		/ байт и разряд строки в crows
	movb	CB(r5), arib
	mov	aj0, r4			/ столбец
	mov	r2, r1
	add	r4, r1
2:	movb	(r1)+, r0
	tstb	ISA+0200(r0)
	bne	4f
3:	inc	r4
	cmp	r4, aj1
	blos	2b
	add	$060, r2
	add	$6, r3
	inc	r5
	cmp	r5, ai1
	blos	1b
	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc
4:	bic	$0177600, r0
	movb	CK(r0), r1
	bisb	CB(r0), _avis(r1)
	asl	r0
	asl	r0
	add	ari8, r0
	bisb	arib, _crows(r0)
	movb	CK(r4), r1		/ байт маски: 6i + (j >> 3)
	add	r3, r1
	bisb	CB(r4), _amask(r1)
	movb	$1, _arow(r5)
	mov	r2, r1
	add	r4, r1
	inc	r1
	br	3b

/ void anim_dirty(void): клетки amask, у символов которых сменился глиф (gdb), -> dirty, drow.
/ Просматриваются только строки, где есть эти символы (crows)
_anim_dirty:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	clr	rset			/ строки 0..15
	clr	rset+2			/ строки 16..23
	clr	r2			/ 4 * символ
	clr	r4
1:	movb	_gdb(r4), r1
	beq	3f
	bic	$0177400, r1
	mov	r2, r0
2:	asr	r1
	bcc	21f
	bis	_crows(r0), rset
	bis	_crows+2(r0), rset+2
21:	add	$4, r0
	tst	r1
	bne	2b
3:	add	$040, r2
	inc	r4
	cmp	r4, $020
	blo	1b
	mov	$_dirty, r0
	sub	$_amask, r0
	mov	r0, doff
	clr	ai
	mov	_wantp, awr
	mov	$_amask, r3
10:	mov	rset, r0
	bis	rset+2, r0
	beq	9f
	clc
	ror	rset+2
	ror	rset
	bcc	15f
	mov	awr, r2
	mov	$6, kcnt
11:	clr	r1
	bisb	(r3)+, r1
	beq	17f
	mov	r2, -(sp)
	mov	$1, r4
12:	asr	r1
	bcc	13f
	movb	(r2), r0
	bic	$0177600, r0
	movb	CK(r0), r5
	bitb	CB(r0), _gdb(r5)
	beq	13f
	mov	r3, r5
	add	doff, r5
	bisb	r4, -1(r5)
	mov	ai, r5
	movb	$1, _drow(r5)
13:	inc	r2
	asl	r4
	tst	r1
	bne	12b
	mov	(sp)+, r2
17:	add	$010, r2
	dec	kcnt
	bne	11b
	br	16f
15:	add	$6, r3
16:	add	$060, awr
	inc	ai
	br	10b
9:	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

	.bss
hsrc:	.=.+2
hent:	.=.+2
ai1:	.=.+2
aj0:	.=.+2
aj1:	.=.+2
doff:	.=.+2
ai:	.=.+2
awr:	.=.+2
kcnt:	.=.+2
ari8:	.=.+2
arib:	.=.+2
rset:	.=.+4
dv:	.=.+2
sl0:	.=.+2
l0:	.=.+2
nl:	.=.+2
sa:	.=.+2
sb:	.=.+2
rbase:	.=.+2
wrow:	.=.+2
cfn:	.=.+2
cfast:	.=.+2
sT:	.=.+2
scnt:	.=.+2
dcnt:	.=.+2
gm:	.=.+2
gc:	.=.+2
gbit:	.=.+2
gres:	.=.+2
anyg:	.=.+2
pend:	.=.+020			/ словами
buf:	.=.+010
rmask:	.=.+1
rjl:	.=.+1
rjh:	.=.+1
