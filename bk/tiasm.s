/ Вывод клеток игрового поля (оверлей TI, страница PG_TITLE). Глифы в формате БК — в cs_bk
/ (сегмент 7 страницы TI) по плоскостям: байт строки l символа c — CSBKC + l*0400 + (int8)c,
/ символ, прочитанный movb со знаком, сразу служит индексом. Таблицы сегмента 7 заполняет ti_init.
	.globl	_draw_full, _draw_dirty, _glyph_diff
	.globl	_wantp, _dirty, _drow, _cs, _rflags, _csd_draw, _avis, _bsh, _exp4, _t2
	.globl	_sdt, _rspr, _rjlo, _rjhi, _nab, _roll, _amask, _arow, _crows
	.globl	_acol
	.globl	_mask_shift, _amask_rect, _anim_dirty, _do_roll, _ti_present, _st_lo, _st_n, cp24e, cl24e
	.globl	_rpost, _sroll, _stage_dirty, _stg, _stgf, _lb, _lbf, _lbn, _lbd, _lb_out

CSBK = 0170000				/ 8 плоскостей по 0400
CSBKC = CSBK + 0200
PPMC = 0174200				/ P0+P1: маска точек по (int8)((d0 << 4) | d1)
PPCC = 0174600				/ ... их цвета
CONV0 = 0175200				/ байт глифа (со знаком) -> байт БК: таблица сдвинута на 128
CONV1 = 0175600				/ ... для инверсного символа (PF3)
CK = 0176000				/ символ & 0177 -> номер байта маски (c >> 3)
CB = 0176200				/ ... и разряд в нём
ISA = 0176400				/ (int8)символ + 0200 -> анимированный ли (не 0)
VRAM = 040000
YOFF = 2
RF_FULL = 2
STGN = 0500				/ байт в _stg (screen.c)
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
	br	rowln
1:	cmp	r5, $027
	bne	rowln
	mov	dv, nl			/ нижняя: 0..v
	inc	nl
rowln:	add	l0, r0			/ вход с готовыми sl0 (в r0), l0, nl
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
	tstb	lbm
	beq	4f
	mov	sa, r0			/ открывшиеся строки при отложенном рулоне — в lb
	sub	lbs, r0
	swab	r0
	clc
	ror	r0
	asr	r0
	add	$_lb+010, r0
	mov	r0, rbase
4:	mov	$cfastp, r0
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
	cmpb	rmask, $1		/ только P0+P1 — сразу последняя запись sdt
	bne	3f
	mov	$_sdt+074, r5		/ 5 * SD_SIZE
	mov	$1, scnt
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
	tstb	stgm
	beq	94f
	jsr	pc, sbuf		/ в список; места нет — как обычно
	bcc	93f
94:	cmp	cfast, $cfast8		/ 8 строк без перехода за конец ОЗУ экрана
	bne	92f
	movb	buf, (r1)
	movb	buf+1, 0100(r1)
	movb	buf+2, 0200(r1)
	movb	buf+3, 0300(r1)
	movb	buf+4, 0400(r1)
	movb	buf+5, 0500(r1)
	movb	buf+6, 0600(r1)
	movb	buf+7, 0700(r1)
	br	93f
92:	mov	$buf, r0
	add	l0, r0
	mov	nl, r2
9:	movb	(r0)+, (r1)
	add	$0100, r1
	bpl	91f
	sub	$040000, r1
91:	sob	r2, 9b
93:	mov	(sp)+, r5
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
	movb	x16(r0), r0		/ d0 << 4 со знаком
	bis	r5, r0
	beq	1f
	bicb	PPMC(r0), (r2)
	bisb	PPCC(r0), (r2)+
	sob	r1, pa
	rts	pc
1:	inc	r2
	sob	r1, pa
	rts	pc

/ void draw_dirty(uint8_t v): клетки по битам dirty (строки — по drow). Средняя строка без
/ спрайтов, целиком в ОЗУ экрана — без rowset, клетки по 8 строк прямо здесь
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
1:	mov	wrow, r1		/ чистые строки — подряд, на регистрах
	mov	r5, r0
	add	$_drow, r0
	mov	$030, r2
	sub	r5, r2
	beq	13f
11:	tstb	(r0)+
	bne	12f
	add	$6, r4
	add	$060, r1
	inc	r5
	sob	r2, 11b
13:	jmp	7f
12:	mov	r1, wrow
	clrb	-(r0)
	mov	r5, r0
	jsr	pc, rowad
	bcs	20f
	mov	r0, r1			/ экран столбца 0
	mov	wrow, r3		/ want столбца 0
	.irp	n, 0, 1, 2, 3, 4, 5
	clr	r2
	bisb	\n(r4), r2
	beq	16f
	clrb	\n(r4)
	mov	$\n*010, r0
	jsr	pc, dfst
16:
	.endr
	add	$6, r4
	br	6f
20:	jsr	pc, rowset
	mov	cfast, cfn
	movb	_rspr(r5), rmask
	beq	21f
	movb	_rjlo(r5), rjl
	movb	_rjhi(r5), rjh
	mov	$cslow, cfn
21:	tstb	stgm
	beq	25f
	cmp	cfast, $cfast8
	bne	24f
	mov	$cfs8, cfast		/ в список; cslow вне столбцов спрайтов — сюда же
	cmp	cfn, $cslow
	beq	25f
	mov	$cfs8, cfn
	br	25f
24:	clrb	rjl			/ неполная строка: все клетки через cslow (буфер в список)
	movb	$-1, rjh
	mov	$cslow, cfn
25:	clr	r3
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
	jmp	1b
7:	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ строка поля r0 без спрайтов, не крайняя и целиком в ОЗУ экрана (клетки — cfast8): r0 — экран
/ её столбца 0 (8 + 8i - dv + YOFF + рулон), иначе C
rowad:	tstb	_rspr(r0)
	bne	9f
	tst	r0
	beq	9f
	cmp	r0, $027
	beq	9f
	asl	r0
	asl	r0
	asl	r0
	add	$010+YOFF, r0
	sub	dv, r0
	add	_roll, r0
	bic	$0177400, r0
	cmp	r0, $0370
	bhi	9f
	swab	r0
	clc
	ror	r0
	asr	r0
	add	$VRAM+010, r0		/ C = 0
	rts	pc
9:	sec
	rts	pc

/ клетки по разрядам r2 со столбца r0 (r3 — want, r1 — экран столбца 0): 8 строк без спрайтов
dfst:	mov	r1, -(sp)
	mov	r3, -(sp)
	add	r0, r1
	add	r0, r3
1:	asr	r2
	bcc	2f
	movb	(r3), r0
	tstb	stgm
	bne	3f
	movb	CSBKC(r0), (r1)
	movb	CSBKC+0400(r0), 0100(r1)
	movb	CSBKC+01000(r0), 0200(r1)
	movb	CSBKC+01400(r0), 0300(r1)
	movb	CSBKC+02000(r0), 0400(r1)
	movb	CSBKC+02400(r0), 0500(r1)
	movb	CSBKC+03000(r0), 0600(r1)
	movb	CSBKC+03400(r0), 0700(r1)
2:	inc	r3
	inc	r1
	tst	r2
	bne	1b
	mov	(sp)+, r3
	mov	(sp)+, r1
	rts	pc
3:	jsr	pc, cfs8
	br	2b

/ Список клеток для ti_present (рулон в кадровом прерывании: новые места спрайтов становятся
/ видны вместе с регистром смещения, а в прерывании — только запись в ОЗУ экрана). Записи словами:
/ адрес клетки и символ (8 строк из CSBKC); адрес + 0100000, n и n байт (с переходом за 077777,
/ выравнивание); 0 — конец. Места нет — клетка сразу на экран
STGE = _stg + STGN - 2			/ место под 0 в конце

/ void stage_dirty(uint8_t v): draw_dirty в список
_stage_dirty:
	mov	$_stg, stgp
	movb	$1, stgm
	mov	2(sp), -(sp)
	jsr	pc, _draw_dirty
	tst	(sp)+
	clrb	stgm
	clr	@stgp
	movb	$1, _stgf
	rts	pc

/ как cfast8 (r0 — символ, r1 — экран); портит r0, r1
cfs8:	mov	r2, -(sp)
	mov	stgp, r2
	cmp	r2, $STGE-4
	bhi	9f
	mov	r1, (r2)+
	mov	r0, (r2)+
	mov	r2, stgp
	mov	(sp)+, r2
	rts	pc
9:	mov	(sp)+, r2
	jmp	cfast8

/ строки l0..l0+nl-1 буфера cslow — в список (r1 — экран); места нет — C. Портит r0, r2, r3
sbuf:	mov	stgp, r2
	cmp	r2, $STGE-014
	bhi	9f
	add	$0100000, r1
	mov	r1, (r2)+
	mov	nl, r3
	movb	r3, (r2)+
	mov	$buf, r0
	add	l0, r0
1:	movb	(r0)+, (r2)+
	sob	r3, 1b
	inc	r2
	bic	$1, r2
	mov	r2, stgp
	clc
	rts	pc
9:	sec
	rts	pc

/ void draw_full(uint8_t v, uint8_t j0, uint8_t n): столбцы j0..j0+n-1 поля без спрайтов
_draw_full:
	clrb	lbm			/ «СТОП» посреди do_roll / stage_dirty мог оставить
	clrb	stgm
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	movb	012(sp), r0
	bic	$0177400, r0
	mov	r0, dv
	movb	014(sp), fj0
	movb	016(sp), fn
	mov	_wantp, r4
	add	fj0, r4
	clr	r5
1:	jsr	pc, rowset
	mov	rbase, r3
	add	fj0, r3
	mov	fn, r2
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
4:	add	$060, r4		/ к столбцу j0 следующей строки
	sub	fn, r4
	inc	r5
	cmp	r5, $030
	blo	1b
	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ uint8_t glyph_diff(void): глифы, изменённые с прошлого вывода, -> cs_bk.
/ При RF_FULL сверяются все; иначе — отмеченные csd_draw, но анимированные символы без клеток
/ на экране (не в avis) ждут в pend, пока клетки не появятся. Изменённые анимированные символы
/ с клетками — в chg и их строки (crows) — в rset для anim_dirty; результат — есть ли такие
_glyph_diff:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	bitb	$RF_FULL, _rflags
	beq	5f
	mov	$_cs, r4
	clr	r5
1:	jsr	pc, gcmp
	add	$010, r4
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
5:	clr	anyg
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
	mov	r1, r2			/ символы слова к сверке
	asl	r5
	asl	r5
	asl	r5			/ первый символ слова
	mov	r5, r4
	asl	r4
	asl	r4
	asl	r4
	add	$_cs, r4		/ его глиф
	mov	$1, r3			/ разряд символа в gres
	clr	gres
7:	clc
	ror	r2
	bcc	71f
	jsr	pc, gcmp
	bit	r3, gres
	beq	71f
	movb	ISA+0200(r5), r0
	beq	71f
	movb	$1, chg(r0)
	mov	r5, r0
	asl	r0
	asl	r0
	bis	_crows(r0), rset
	bis	_crows+2(r0), rset+2
71:	inc	r5
	add	$010, r4
	asl	r3
	tst	r2
	bne	7b
	mov	(sp)+, r5
	mov	_avis(r5), r1
	com	r1
	bic	r1, gres
	bis	gres, anyg
65:	add	$2, r5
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

/ r4 — глиф в cs, r5 — символ 0..127: строки, у которых на БК другой вид, — в cs_bk (оба варианта
/ цвета; CONV1 совпадает, когда совпал CONV0: в обоих точки 1 и 2 одного цвета). Есть такие —
/ gres |= r3. Портит r0, r1
gcmp:	cmp	r5, $055
	beq	gpit
	cmp	r5, $056
	beq	gpit
	mov	r4, r1
	.irp	k, 0, 1, 2, 3, 4, 5, 6, 7
	movb	(r1)+, r0
	cmpb	CONV0(r0), CSBKC+\k*0400(r5)
	beq	1f
	movb	CONV0(r0), CSBKC+\k*0400(r5)
	movb	CONV1(r0), CSBKC+\k*0400-0200(r5)
	bis	r3, gres
1:
	.endr
	rts	pc

/ ямы $2D, $2E: точки PF1 (обод, смертельный) не цвета земли, а синие (2) — как розовые у Atari
gpit:	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	mov	r4, r1
	add	$010, r4
	add	$CSBKC, r5
1:	movb	(r1)+, r0
	mov	r0, r2
	bic	$0177400, r2
	movb	_t2(r2), r2
	movb	_exp4(r2), r2
	bic	$0177652, r2		/ младшие разряды точек PF1: 3 -> 2
	movb	CONV0(r0), r3
	bic	r2, r3
	cmpb	r3, (r5)
	beq	2f
	movb	r3, (r5)
	movb	CONV1(r0), r3
	bic	r2, r3
	movb	r3, -0200(r5)
	bis	4(sp), gres
2:	add	$0400, r5
	cmp	r1, r4
	blo	1b
	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ void do_roll(int16_t dy, uint8_t v, uint8_t async): рулон — поле на dy строк вверх (dy < 0 — вниз,
/ |dy| <= 16). Открывшиеся строки поля — заново (rowpart, без dirty); регистр смещения и строку
/ состояния — ti_present: сразу или (async, |dy| <= 2: открывшиеся строки до него — за краем поля
/ на месте разделителя и пустых строк) в кадровом прерывании (rpost -> rpend)
_do_roll:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	movb	014(sp), r0
	bic	$0177400, r0
	mov	r0, dv
	mov	012(sp), rdy
	movb	_roll, r0
	bic	$0177400, r0
	mov	r0, rr0
	add	rdy, r0
	bic	$0177400, r0
	mov	r0, _roll
	mov	r0, rr1
	tstb	016(sp)
	beq	1f
	movb	$1, _rpost
	movb	$1, lbm
	br	2f
1:	clrb	_stgf
	clrb	_lbf
	jsr	pc, _ti_present
2:
	tst	rdy			/ открывшиеся строки поля r4..rsb
	bmi	8f
	mov	$0301, r4
	sub	rdy, r4
	cmp	r4, $010
	bge	81f
	mov	$010, r4
81:	mov	$0300, rsb
	br	90f
8:	mov	$010, r4
	mov	$7, r0
	sub	rdy, r0
	cmp	r0, $0300
	ble	82f
	mov	$0300, r0
82:	mov	r0, rsb
90:	mov	r4, lbs			/ для lb: первая строка, их число и место на экране после рулона
	mov	rsb, r0
	sub	r4, r0
	inc	r0
	mov	r0, _lbn
	mov	r4, r0
	add	$YOFF, r0
	add	rr1, r0
	jsr	pc, lad
	mov	r0, _lbd
9:	mov	r4, r0
	sub	$010, r0
	add	dv, r0
	mov	r0, r5
	asr	r5
	asr	r5
	asr	r5			/ строка поля
	bic	$0177770, r0
	mov	r0, r2			/ первая строка глифа
	mov	$010, r3
	sub	r0, r3
	mov	rsb, r0
	sub	r4, r0
	inc	r0
	cmp	r3, r0
	blos	91f
	mov	r0, r3
91:	add	r3, r4
	jsr	pc, rowpart
	cmp	r4, rsb
	ble	9b
	tstb	lbm
	beq	3f
	clrb	lbm
	movb	$1, _lbf
3:	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc


/ void ti_present(void): рулон rr0 -> rr1 (rdy) — регистр смещения (защёлкнется в строке 280),
/ ушедший верх поля, клетки кадра из списка stage_dirty (до прихода луча на поле), строка состояния
/ на место (развёртка 195..234: копируются только непустые слова её строк — st_lo, st_n по строкам
/ текста, их считает draw_status; повтор строки ANTIC 7 не копируется), разделитель 193, 194 и
/ ушедший низ строки состояния — нулями. r2-r5 не сохраняет: их сохраняют do_roll и кадровое
/ прерывание
_ti_present:
	mov	rr1, r0
	add	$0330, r0
	bic	$0177400, r0
	bis	$01000, r0
	mov	r0, @$0177664
	tst	rdy			/ dy > 0: верх поля 8-dy..7 — до начала следующего кадра
	bmi	3f
	mov	$010, r5
	sub	rdy, r5
2:	mov	r5, r0
	jsr	pc, vac
	inc	r5
	cmp	r5, $010
	blt	2b
3:	jsr	pc, _lb_out		/ открывшиеся строки (ядро)
	tstb	_stgf			/ клетки из списка stage_dirty
	beq	30f
	clrb	_stgf
	mov	$_stg, r5
21:	mov	(r5)+, r1
	beq	30f
	bmi	23f
	mov	(r5)+, r0		/ символ
	movb	CSBKC(r0), (r1)
	movb	CSBKC+0400(r0), 0100(r1)
	movb	CSBKC+01000(r0), 0200(r1)
	movb	CSBKC+01400(r0), 0300(r1)
	movb	CSBKC+02000(r0), 0400(r1)
	movb	CSBKC+02400(r0), 0500(r1)
	movb	CSBKC+03000(r0), 0600(r1)
	movb	CSBKC+03400(r0), 0700(r1)
	br	21b
23:	add	$0100000, r1		/ n байт
	movb	(r5)+, r2
	cmp	r2, $010
	bne	26f
	cmp	r1, $077077		/ 8 строк без перехода за 077777 — без проверок
	bhi	26f
	movb	(r5)+, (r1)
	movb	(r5)+, 0100(r1)
	movb	(r5)+, 0200(r1)
	movb	(r5)+, 0300(r1)
	movb	(r5)+, 0400(r1)
	movb	(r5)+, 0500(r1)
	movb	(r5)+, 0600(r1)
	movb	(r5)+, 0700(r1)
	inc	r5
	br	21b
26:	movb	(r5)+, (r1)
	add	$0100, r1
	bpl	27f
	sub	$040000, r1
27:	sob	r2, 26b
	inc	r5
	bic	$1, r5
	br	21b
30:
	tst	rdy			/ dy < 0: разделитель был полем — сразу (до прихода луча)
	bpl	31f
	jsr	pc, sep
31:	mov	$047, r0		/ строки состояния: dy > 0 — снизу вверх, dy < 0 — сверху вниз
	mov	$-0100, rstep
	tst	rdy
	bpl	1f
	clr	r0
	mov	$0100, rstep
1:	add	$0303+YOFF, r0
	mov	r0, r1
	add	rr0, r0
	jsr	pc, lad
	mov	r0, r4			/ источник
	mov	r1, r0
	add	rr1, r0
	jsr	pc, lad
	mov	r0, r3			/ приёмник
	tst	rdy
	bmi	5f
	mov	$3, srw			/ dy > 0: строки текста 3..0; у каждой сначала dy нижних строк
2:	mov	srw, r0			/ (на их месте была следующая строка текста)
	inc	r0
	cmp	r0, $3
	blos	3f
	mov	$-1, r0			/ под строкой 3 — пустые строки
3:	mov	rdy, r1
	cmp	r1, $010
	blos	4f
	mov	$-2, r0
4:	jsr	pc, srows
	dec	srw
	bge	2b
	br	10f
5:	clr	srw			/ dy < 0: строки текста 0..3; сначала -dy верхних
6:	mov	srw, r0
	dec	r0			/ над строкой 0 — разделитель: пустой при |dy| <= 2, иначе поле
	bge	7f
	cmp	rdy, $-2
	bge	7f
	dec	r0
7:	mov	rdy, r1
	neg	r1
	cmp	r1, $010
	blos	8f
	mov	$-2, r0			/ |dy| > 8: граничные — всей ширины
8:	jsr	pc, srows
	inc	srw
	cmp	srw, $3
	blos	6b
10:	tst	rdy			/ dy < 0: низ строки состояния 235..234-dy
	bpl	12f
	mov	$0353, r5
	mov	r5, r4
	sub	rdy, r4
11:	mov	r5, r0
	jsr	pc, vac
	inc	r5
	cmp	r5, r4
	blt	11b
12:	tst	rdy			/ dy > 0: разделитель был строкой состояния — после её переноса
	bmi	13f
	jsr	pc, sep
13:	mov	rr1, _sroll
	rts	pc

/ разделитель 193, 194
sep:	mov	$0301, r0
	jsr	pc, vac
	mov	$0302, r0
	jmp	vac

/ r0 — строка развёртки + YOFF + рулон -> адрес её байта 8
lad:	bic	$0177400, r0
	swab	r0
	clc
	ror	r0
	asr	r0
	add	$VRAM+010, r0
	rts	pc

/ строки строки текста srw (r1 = |dy| первых по ходу — граничные, на их месте была строка
/ текста r0: -1 — пустая, -2 — строка поля, т. е. вся ширина); r4, r3 — источник и приёмник
srows:	mov	srw, r2
	movb	srlen(r2), r5		/ строк
	cmp	r1, r5
	blos	1f
	mov	r5, r1
1:	sub	r1, r5			/ не граничных
	mov	r5, -(sp)
	mov	r1, r5
	mov	r0, r1			/ граничные: объединение со строкой r0
	mov	srw, r0
	jsr	pc, sun
	clr	salt
	jsr	pc, srun
	mov	(sp)+, r5
	mov	srw, r0
	mov	$-1, r1
	jsr	pc, sun
	clr	salt			/ ANTIC 7 при |dy| = 1: через строку — та же
	cmp	srw, $3
	bne	2f
	cmp	rdy, $1
	beq	3f
	cmp	rdy, $-1
	bne	2f
3:	inc	salt
2:	jmp	srun

/ r0, r1 — строки текста (r1: -1 — нет, -2 — вся ширина) -> son, sen: смещение первого
/ непустого слова их объединения и вход в cp24 (0 — пусто). r3 цел
sun:	cmp	r1, $-2
	bne	1f
	clr	r0
	mov	$030, r2
	br	6f
1:	clr	r2
	bisb	_st_n(r0), r2
	movb	_st_lo(r0), r0
	bic	$0177400, r0
	tst	r1
	bmi	6f
	mov	r3, -(sp)
	clr	r3
	bisb	_st_n(r1), r3
	beq	5f
	movb	_st_lo(r1), r1
	bic	$0177400, r1
	tst	r2
	bne	2f
	mov	r1, r0			/ первая пуста — вторая
	mov	r3, r2
	br	5f
2:	add	r0, r2			/ концы
	add	r1, r3
	cmp	r3, r2
	blos	3f
	mov	r3, r2
3:	cmp	r1, r0
	bhis	4f
	mov	r1, r0
4:	sub	r0, r2
5:	mov	(sp)+, r3
6:	asl	r0
	mov	r0, son
	clr	sen
	tst	r2
	beq	7f
	asl	r2
	neg	r2
	add	$cp24e, r2
	mov	r2, sen
7:	rts	pc

/ r5 строк (r4, r3 — источник и приёмник, шаг rstep): слова son.. (вход sen); salt — через
/ строку, начиная с пропуска
srun:	tst	r5
	beq	9f
	tst	salt
	bne	10f
	mov	r5, r0			/ без перехода за край ОЗУ экрана — без проверок в каждой строке
	swab	r0
	asr	r0
	asr	r0			/ r5 * 0100
	tst	rstep
	bmi	12f
	mov	r4, r1
	add	r0, r1
	cmp	r1, $0100000
	bhi	10f
	mov	r3, r1
	add	r0, r1
	cmp	r1, $0100000
	bhi	10f
	br	13f
12:	neg	r0
	mov	r4, r1
	add	r0, r1
	cmp	r1, $037700
	blo	10f
	mov	r3, r1
	add	r0, r1
	cmp	r1, $037700
	blo	10f
13:	mov	sen, r2
	bne	14f
	add	r0, r4
	add	r0, r3
	br	16f
14:	mov	son, r0
	mov	r4, r1
	add	r0, r1
	add	r3, r0
	jsr	pc, (r2)
	add	rstep, r4
	add	rstep, r3
	sob	r5, 14b
16:	tst	rstep
	bmi	18f
	tst	r4
	bpl	17f
	sub	$040000, r4
17:	tst	r3
	bpl	9f
	sub	$040000, r3
	rts	pc
18:	cmp	r4, $040000
	bhis	19f
	add	$040000, r4
19:	cmp	r3, $040000
	bhis	9f
	add	$040000, r3
	rts	pc
10:	clr	sph
1:	tst	salt
	beq	2f
	com	sph
	bmi	3f
2:	mov	sen, r2
	beq	3f
	mov	son, r0
	mov	r4, r1
	add	r0, r1
	add	r3, r0
	jsr	pc, (r2)
3:	add	rstep, r4
	add	rstep, r3
	tst	rstep
	bmi	5f
	tst	r4
	bpl	4f
	sub	$040000, r4
4:	tst	r3
	bpl	6f
	sub	$040000, r3
	br	6f
5:	cmp	r4, $040000
	bhis	51f
	add	$040000, r4
51:	cmp	r3, $040000
	bhis	6f
	add	$040000, r3
6:	sob	r5, 1b
9:	rts	pc

/ r0 — строка состояния 0..39 -> r0 — первое непустое слово, r1 — их число (0 — пустая)
spn:	cmp	r0, $030
	blo	1f
	mov	$3, r0
	br	2f
1:	asr	r0
	asr	r0
	asr	r0
2:	clr	r1
	bisb	_st_n(r0), r1
	movb	_st_lo(r0), r0
	bic	$0177400, r0
	rts	pc

/ r0 — строка развёртки после рулона, ушедшая из поля или строки состояния: была строкой
/ r0 + dy — строка поля (вся нулями), строки состояния (её непустые слова) или пустая. Портит r0..r3
vac:	mov	r0, r3
	add	rdy, r0
	cmp	r0, $0300
	ble	2f
	sub	$0303, r0
	cmp	r0, $047
	bhi	9f
	jsr	pc, spn
	tst	r1
	beq	9f
	br	3f
2:	clr	r0
	mov	$030, r1
3:	mov	r0, r2
	mov	r3, r0
	add	$YOFF, r0
	add	rr1, r0
	jsr	pc, lad
	asl	r2
	add	r2, r0
	asl	r1
	neg	r1
	add	$cl24e, r1
	jsr	pc, (r1)
9:	rts	pc

/ строки глифа r2..r2+r3-1 (видимые) строки поля r5 заново: глифы, клетки со спрайтами — cslow
rowpart:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	mov	r2, l0
	mov	r3, nl
	mov	r5, r0
	asl	r0
	asl	r0
	asl	r0
	add	$010, r0
	sub	dv, r0
	mov	r0, sl0
	jsr	pc, rowln
	mov	r5, r4			/ want + 48i
	asl	r4
	asl	r4
	asl	r4
	asl	r4
	mov	r4, r0
	asl	r4
	add	r0, r4
	add	_wantp, r4
	mov	r4, wrow
	mov	l0, r2
	swab	r2
	add	$CSBKC, r2		/ плоскость строки глифа
	mov	rbase, r1
	mov	nl, r5
1:	mov	wrow, r4
	mov	$030, r3
2:	.rept	2
	movb	(r4)+, r0
	add	r2, r0
	movb	(r0), (r1)+
	.endr
	sob	r3, 2b
	add	$0400, r2
	add	$020, r1
	bpl	3f
	sub	$040000, r1
3:	sob	r5, 1b
	mov	(sp), r5
	movb	_rspr(r5), rmask
	beq	9f
	movb	_rjlo(r5), rjl
	movb	_rjhi(r5), rjh
	clr	r3
	bisb	rjl, r3
4:	mov	wrow, r0
	add	r3, r0
	movb	(r0), r0
	mov	rbase, r1
	add	r3, r1
	jsr	pc, cslow
	inc	r3
	cmpb	r3, rjh
	blos	4b
9:	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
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
/ символов в строках i0..i1, столбцах j0..j1 -> разряды amask, avis, crows (только установка); arow
/ всех строк i0..i1 = 1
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
1:	movb	$1, _arow(r5)		/ список строки в anim_dirty — заново
	movb	CK(r5), ari8		/ байт и разряд строки в crows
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
	mov	r2, r1
	add	r4, r1
	inc	r1
	br	3b

/ void anim_dirty(uint8_t v): клетки want, у символов которых сменился глиф (chg): в строках 1..22,
/ целиком лежащих в ОЗУ экрана, вне столбцов спрайтов (rjlo..rjhi) — сразу на экран (cfast8, как
/ их вывел бы draw_dirty), прочие -> dirty, drow (v < 0 — рулон ещё не показан: только отметки).
/ Просматриваются только строки, где есть эти символы (crows); в строке — столбцы её анимированных
/ клеток из acol: ACAP байт — до ACAP-1 столбцов и $FF, $80 — клеток больше (в dirty — вся строка
/ amask). Список строки строится заново, если её amask менялся (arow). chg (по номерам анимированных
/ символов, ISA) и rset заполняет glyph_diff; после вызова — нули (без вызова, при переходе, лишние
/ отметки остаются до следующего: клетки выведутся заново такими же)
ACAP = 020
NCHGW = 023				/ слов chg: 0 и 37 анимированных символов

_anim_dirty:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	mov	$1, eoff		/ на экран — строки eoff..eoff+21
	clr	pk			/ кэш пар — пуст (ключ 0 не встретится: a анимированный)
	clr	pk+2
	movb	012(sp), r0
	bpl	4f
	mov	$0100, eoff		/ v < 0: ни одной
4:	neg	r0
	add	$020+YOFF, r0		/ строка ОЗУ экрана строки 1: 16 - v + YOFF + рулон
	add	_roll, r0
	bic	$0177400, r0
	swab	r0
	clc
	ror	r0
	asr	r0
	mov	r0, yb			/ * 0100
	mov	_wantp, r2		/ строка want
	mov	$_acol, r5
	clr	r4			/ номер строки
	mov	rset, r3
	br	10f

20:	tstb	_arow(r4)
	beq	22f
	jsr	pc, abld
22:	movb	(r5), r0
	bpl	23f
	cmpb	r0, $0200
	bne	29f			/ пусто
	mov	r4, r0			/ клеток много
	asl	r0
	add	r4, r0
	asl	r0
	bis	_amask(r0), _dirty(r0)
	bis	_amask+2(r0), _dirty+2(r0)
	bis	_amask+4(r0), _dirty+4(r0)
	movb	$1, _drow(r4)
	br	29f
23:	mov	r4, r0
	sub	eoff, r0
	cmp	r0, $025
	bhi	26f			/ строка 0, 23 или v < 0
	swab	r0
	asl	r0			/ * 01000
	add	yb, r0
	bic	$0140000, r0
	cmp	r0, $037000
	bhi	26f			/ строка за концом ОЗУ экрана
	add	$VRAM+010, r0
	sub	r2, r0
	mov	r0, adb			/ экран клетки — адрес её символа в want + adb
	mov	$-1, plo
	tstb	_rspr(r4)
	beq	40f
	movb	_rjlo(r4), r0		/ спрайты: want строки + rjlo..rjhi — отметками
	add	r2, r0
	mov	r0, plo
	movb	_rjhi(r4), r0
	add	r2, r0
	mov	r0, phi
	br	25f
26:	clr	plo			/ всё — отметками
	mov	$-1, phi
25:	mov	r4, r0
	asl	r0
	add	r4, r0
	asl	r0
	mov	r0, ad6
27:	mov	r5, aptr
12:	movb	(r5)+, r1		/ столбец
	bmi	19f
	add	r2, r1
	movb	(r1), r0
	movb	ISA+0200(r0), r0
	tstb	chg(r0)
	beq	12b
	movb	(r1), r0		/ символ со знаком
	cmp	r1, plo
	blo	13f
	cmp	r1, phi
	blos	14f
13:	add	adb, r1
	jsr	pc, cfast8
	br	12b
14:	sub	r2, r1
	movb	CK(r1), r0
	add	ad6, r0
	bisb	CB(r1), _dirty(r0)
	movb	$1, _drow(r4)
	br	12b
19:	mov	aptr, r5
29:	tst	r3
	beq	15f
11:	inc	r4
	add	$060, r2
	add	$ACAP, r5
10:	clc
	ror	r3
	bcs	20b
	bne	11b
15:	cmp	r4, $020
	bhis	90f
	mov	rset+2, r3		/ строки 16..23
	bic	$0177400, r3
	beq	90f
	mov	$020, r4
	mov	$_acol+020*ACAP, r5
	mov	_wantp, r2
	add	$01400, r2
	br	10b

90:	mov	$chg, r0		/ chg, rset — снова нули
	mov	$NCHGW+2, r1
91:	clr	(r0)+
	sob	r1, 91b
	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

40:	mov	r5, aptr		/ строка без спрайтов: клетки сразу на экран (cfast8 на месте)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	adb, r3
41:	movb	(r5)+, r1
	bmi	49f
	add	r2, r1
	movb	(r1), r0
	movb	ISA+0200(r0), r4
	tstb	chg(r4)
	beq	41b
	movb	(r5), r4		/ следующая клетка списка — соседняя справа?
	add	r2, r4
	dec	r4
	cmp	r4, r1
	bne	42f
	add	r3, r1
	bit	$1, r1
	bne	43f
	inc	r5			/ пара с чётного адреса — словами (соседа заново тем же глифом)
	movb	1(r4), r4
	swab	r4
	clrb	r4
	bisb	r0, r4			/ ключ a | b << 8
	cmp	r4, pk
	beq	45f
	cmp	r4, pk+2
	beq	46f
	jsr	pc, pbld
	br	47f
45:	mov	$pw, r4
	br	47f
46:	mov	$pw+020, r4
47:	mov	(r4)+, (r1)
	mov	(r4)+, 0100(r1)
	mov	(r4)+, 0200(r1)
	mov	(r4)+, 0300(r1)
	mov	(r4)+, 0400(r1)
	mov	(r4)+, 0500(r1)
	mov	(r4)+, 0600(r1)
	mov	(r4)+, 0700(r1)
	br	41b
42:	add	r3, r1
43:	movb	CSBKC(r0), (r1)
	movb	CSBKC+0400(r0), 0100(r1)
	movb	CSBKC+01000(r0), 0200(r1)
	movb	CSBKC+01400(r0), 0300(r1)
	movb	CSBKC+02000(r0), 0400(r1)
	movb	CSBKC+02400(r0), 0500(r1)
	movb	CSBKC+03000(r0), 0600(r1)
	movb	CSBKC+03400(r0), 0700(r1)
	br	41b
49:	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	aptr, r5
	jmp	29b

/ r4 — ключ a | b << 8, r0 — a: 8 слов пары (строки глифов a и b) в очередную из двух ячеек кэша;
/ r4 — их адрес
pbld:	mov	r2, -(sp)
	mov	r5, -(sp)
	mov	r4, r5
	swab	r5
	movb	r5, r5
	com	pnx
	beq	1f
	mov	r4, pk
	mov	$pw, r4
	br	2f
1:	mov	r4, pk+2
	mov	$pw+020, r4
2:	mov	r4, -(sp)
	.irp	k, 0, 1, 2, 3, 4, 5, 6, 7
	movb	CSBKC+\k*0400(r5), r2
	swab	r2
	clrb	r2
	bisb	CSBKC+\k*0400(r0), r2
	mov	r2, (r4)+
	.endr
	mov	(sp)+, r4
	mov	(sp)+, r5
	mov	(sp)+, r2
	rts	pc

/ список acol строки r4 (r5) по её amask заново. Портит r0, r1
abld:	clrb	_arow(r4)
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, r0
	asl	r0
	add	r4, r0
	asl	r0
	add	$_amask, r0
	mov	r5, r1
	mov	r5, alim
	add	$ACAP-1, alim
	clr	r3			/ столбец
1:	clr	r2
	bisb	(r0)+, r2
	bne	2f
	add	$010, r3
	br	4f
2:	asr	r2
	bcc	3f
	cmp	r1, alim
	bhis	5f
	movb	r3, (r1)+
3:	inc	r3
	bit	$7, r3
	bne	2b
4:	cmp	r3, $060
	blo	1b
	movb	$-1, (r1)
	br	6f
5:	movb	$0200, (r5)		/ клеток больше ACAP-1
6:	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

	.data
x16:	.byte	0, 020, 040, 060, 0100, 0120, 0140, 0160, 0200, 0220, 0240, 0260, 0300, 0320, 0340, 0360
srlen:	.byte	010, 010, 010, 020	/ строк в строках текста состояния
cinf:				/ столбец -> байт строки dirty, разряд
	.byte	0, 1, 0, 2, 0, 4, 0, 010, 0, 020, 0, 040, 0, 0100, 0, 0200
	.byte	1, 1, 1, 2, 1, 4, 1, 010, 1, 020, 1, 040, 1, 0100, 1, 0200
	.byte	2, 1, 2, 2, 2, 4, 2, 010, 2, 020, 2, 040, 2, 0100, 2, 0200
	.byte	3, 1, 3, 2, 3, 4, 3, 010, 3, 020, 3, 040, 3, 0100, 3, 0200
	.byte	4, 1, 4, 2, 4, 4, 4, 010, 4, 020, 4, 040, 4, 0100, 4, 0200
	.byte	5, 1, 5, 2, 5, 4, 5, 010, 5, 020, 5, 040, 5, 0100, 5, 0200

	.bss
chg:	.=.+NCHGW+NCHGW
rset:	.=.+4			/ строки 0..15, 16..23 (за chg)
alim:	.=.+2
eoff:	.=.+2
yb:	.=.+2
plo:	.=.+2
phi:	.=.+2
ad6:	.=.+2
ai1:	.=.+2
aj0:	.=.+2
aj1:	.=.+2
aptr:	.=.+2
pk:	.=.+4			/ anim_dirty: ключи двух пар и их слова
pw:	.=.+040
pnx:	.=.+2
ari8:	.=.+2
arib:	.=.+2
rdy:	.=.+2
rr0:	.=.+2
rr1:	.=.+2
rstep:	.=.+2
srw:	.=.+2
salt:	.=.+2
sph:	.=.+2
son:	.=.+2
sen:	.=.+2
rsb:	.=.+2
dv:	.=.+2
fj0:	.=.+2
fn:	.=.+2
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
gres:	.=.+2
anyg:	.=.+2
adb:	.=.+2			/ anim_dirty: экран столбца 0 строки или 0 — отметки
pend:	.=.+020			/ словами
buf:	.=.+010
stgp:	.=.+2
lbs:	.=.+2
stgm:	.=.+1			/ stage_dirty: клетки — в список
lbm:	.=.+1			/ do_roll: открывшиеся строки — в lb
rmask:	.=.+1
rjl:	.=.+1
rjh:	.=.+1
