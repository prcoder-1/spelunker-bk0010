/ Сдвиг и перенос строк экрана (оверлей TI). Файл линкуется последним: код лежит выше 0140000
/ (проверяет Makefile) и работает и в режиме СМК ОЗУ11, где сегменты 2-3 страницы уходят,
/ а в 0100000-0137777 видно окно 2 БК-0011М — вторая экранная страница (W2 от окна 040000).
	.globl	_hshift, cp24e, cl24e, _scr_prep, _roll, _cur_code, _tiscr_beg

VRAM = 040000
YOFF = 2
W2 = 040000

	.text
_tiscr_beg:
/ void hshift(int16_t dx, uint8_t to2): строки поля 8..192 сдвинуть на dx байт (dx > 0 — влево;
/ рулон учтён): чётный — словами, нечётный — байтами; вход в развёрнутый блок пропускает лишние
/ пересылки. to2 — в другую экранную страницу (окно 2, режим ОЗУ11)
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
1:	tstb	012(sp)
	beq	8f
	add	$W2, r2
	jsr	pc, ozu11
8:	mov	r3, r0
	add	r2, r0
	mov	r3, r1
	add	hsrc, r1
	jsr	pc, @hent
	add	$0100, r3
	bpl	2f
	sub	$040000, r3
2:	sob	r4, 8b
	tstb	012(sp)
	beq	9f
	jsr	pc, std10
9:	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ void scr_prep(void): другая экранная страница перед переходом: строки состояния 195..234 —
/ копия текущих, прочие строки вне поля (0..7, 193, 194, 235..255) — нули
_scr_prep:
	mov	r2, -(sp)
	mov	r3, -(sp)
	jsr	pc, ozu11
	mov	_roll, r3
	add	$YOFF, r3
	bic	$0177400, r3
	swab	r3
	clc
	ror	r3
	asr	r3
	add	$VRAM, r3		/ строка 0
	clr	r2
1:	cmp	r2, $010
	blo	3f
	cmp	r2, $0300
	blos	5f			/ поле
	cmp	r2, $0303
	blo	3f
	cmp	r2, $0352
	bhi	3f
	mov	r3, r1			/ строка состояния
	mov	r3, r0
	add	$W2, r0
	.rept	040
	mov	(r1)+, (r0)+
	.endr
	br	5f
3:	mov	r3, r0
	add	$W2, r0
	.rept	040
	clr	(r0)+
	.endr
5:	add	$0100, r3
	bpl	6f
	sub	$040000, r3
6:	inc	r2
	cmp	r2, $0400
	blo	1b
	jsr	pc, std10
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ режим СМК: ОЗУ11 / Std10 той же страницы (cur_code — код Std10)
ozu11:	mov	_cur_code, r0
	bic	$020, r0
	br	1f
std10:	mov	_cur_code, r0
1:	mov	$06, @$0177130
	mov	r0, @$0177130
	mov	$0, @$0177130
	rts	pc

/ строка поля: cp24e - 2n — n слов из (r1)+ в (r0)+
cp24:	mov	(r1)+, (r0)+
blkf:	.rept	027
	mov	(r1)+, (r0)+
	.endr
cp24e:	rts	pc			/ cp24e - 2n: n слов из (r1)+ в (r0)+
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

/ cl24e - 2n: n слов (r0)+ нулями
	.rept	030
	clr	(r0)+
	.endr
cl24e:	rts	pc			/ cl24e - 2n: n слов (r0)+ нулями

	.bss
hsrc:	.=.+2
hent:	.=.+2
