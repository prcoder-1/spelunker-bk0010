/ Сдвиг и перенос строк экрана (оверлей TI). Другая экранная страница БК-0011М — только через
/ окно 040000: строка видимой страницы — в буфер, буфер — в ту же строку другой (0177716 по
/ очереди). Режим СМК не меняется (Std10): окно 2 БК-0011М рядом с СМК не используется.
	.globl	_hshift, cp24e, cl24e, _scr_prep, _roll, _scr6, _psw_run

VRAM = 040000
YOFF = 2
MEM5 = 017400			/ 0177716: в окне 040000 страница 5 (plat.h: MEMREG5)
MEM6 = 074400			/ ... страница 6

	.text
/ void hshift(int16_t dx, uint8_t to2): строки поля 8..192 сдвинуть на dx байт (dx > 0 — влево;
/ рулон учтён): чётный — словами, нечётный — байтами; вход в развёрнутый блок пропускает лишние
/ пересылки. to2 — в другую экранную страницу
_hshift:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	mov	_roll, r3
	add	$010+YOFF, r3
	bic	$0177400, r3
	swab	r3
	clc
	ror	r3
	asr	r3
	add	$VRAM+010, r3		/ адрес строки 8
	mov	012(sp), r2		/ dx
	bmi	5f
	mov	r2, hsrc		/ источник: +dx
	mov	r2, r5
	bit	$1, r2
	bne	3f
	add	$blkf-2, r5		/ 24 - dx/2 слов
	br	4f
3:	asl	r5
	add	$blkfb-2, r5		/ 48 - dx байт
4:	clr	r2			/ приёмник: начало строки
	br	1f
5:	neg	r2			/ вправо: с конца строки
	mov	$060, r0
	sub	r2, r0
	mov	r0, hsrc		/ конец источника: +060 - |dx|
	mov	r2, r5
	bit	$1, r2
	bne	6f
	add	$blkb-2, r5
	br	7f
6:	asl	r5
	add	$blkbb-2, r5
7:	mov	$060, r2		/ приёмник: конец строки
1:	mov	$0271, r4		/ 185 строк
	tstb	014(sp)
	bne	hs2
8:	mov	r3, r0
	add	r2, r0
	mov	r3, r1
	add	hsrc, r1
	jsr	pc, (r5)
	add	$0100, r3
	bpl	2f
	sub	$040000, r3
2:	sob	r4, 8b
	br	hsx
hs2:	jsr	pc, mvmh
	mtps	$0340
9:	mov	hmv, @$0177716
	mov	r3, r1
	add	hsrc, r1
	mov	r2, r0
	add	$hbuf, r0
	jsr	pc, (r5)
	mov	hmh, @$0177716
	mov	r2, r1
	add	$hbuf, r1
	mov	r3, r0
	add	r2, r0
	jsr	pc, (r5)
	add	$0100, r3
	bpl	2f
	sub	$040000, r3
2:	sob	r4, 9b
	mov	hmv, @$0177716
	mtps	_psw_run
hsx:	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ коды 0177716: hmv — видимая страница в окне 040000, hmh — другая
mvmh:	mov	$MEM5, hmv
	mov	$MEM6, hmh
	tstb	_scr6
	beq	1f
	mov	$MEM6, hmv
	mov	$MEM5, hmh
1:	rts	pc

/ void scr_prep(void): другая экранная страница перед переходом: строки состояния 195..234 —
/ копия текущих, прочие строки вне поля (0..7, 193, 194, 235..255) — нули
_scr_prep:
	mov	r2, -(sp)
	mov	r3, -(sp)
	jsr	pc, mvmh
	mtps	$0340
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
	mov	hmv, @$0177716		/ строка состояния
	mov	r3, r1
	mov	$hbuf, r0
	jsr	pc, cp32
	mov	hmh, @$0177716
	mov	$hbuf, r1
	mov	r3, r0
	jsr	pc, cp32
	br	5f
3:	mov	hmh, @$0177716
	mov	r3, r0
	jsr	pc, cl24e-060
	jsr	pc, cl24e-020
5:	add	$0100, r3
	bpl	6f
	sub	$040000, r3
6:	inc	r2
	cmp	r2, $0400
	blo	1b
	mov	hmv, @$0177716
	mtps	_psw_run
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

cp32:	jsr	pc, cp24e-060
	jmp	cp24e-020

/ строка поля: cp24e - 2n — n слов из (r1)+ в (r0)+
	mov	(r1)+, (r0)+
blkf:	.rept	027
	mov	(r1)+, (r0)+
	.endr
cp24e:	rts	pc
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
cl24e:	rts	pc

	.bss
hsrc:	.=.+2
hmv:	.=.+2
hmh:	.=.+2
hbuf:	.=.+0100
