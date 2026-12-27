/ Сдвиг и перенос строк экрана (оверлей TI): сам код — в сегменте 7 страницы PG_SCR (scr7.s),
/ здесь — адреса строк с учётом рулона и вызов через s7call (kasm.s)
	.globl	_hshift, cp24e, cl24e, _scr_prep, _roll, s7call

VRAM = 040000
YOFF = 2
W2 = 040000
/ код 0177130 для страницы PG_SCR = 11 (smk.h): Std10 / Std11 (в 0100000 — окно 2 БК-0011М)
S7STD10 = 060 | 02005
S7STD11 = 0140 | 02005
S7HSH = 0170000
S7PREP = 0170004

	.text
/ void hshift(int16_t dx, uint8_t to2): строки поля 8..192 сдвинуть на dx байт (dx > 0 — влево;
/ рулон учтён). to2 — в другую экранную страницу (окно 2, режим Std11)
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
	clr	r4
	mov	$S7STD10, r0
	tstb	014(sp)
	beq	1f
	mov	$W2, r4
	mov	$S7STD11, r0
1:	mov	$S7HSH, r5
	br	s7go

/ void scr_prep(void): другая экранная страница перед переходом: строки состояния — копия
/ текущих, прочие строки вне поля — нули
_scr_prep:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	mov	_roll, r3
	add	$YOFF, r3
	bic	$0177400, r3
	swab	r3
	clc
	ror	r3
	asr	r3
	add	$VRAM, r3		/ строка 0
	mov	$S7STD11, r0
	mov	$S7PREP, r5
s7go:	jsr	pc, s7call
	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ строка поля: cp24e - 2n — n слов из (r1)+ в (r0)+
	.rept	030
	mov	(r1)+, (r0)+
	.endr
cp24e:	rts	pc

/ cl24e - 2n: n слов (r0)+ нулями
	.rept	030
	clr	(r0)+
	.endr
cl24e:	rts	pc
