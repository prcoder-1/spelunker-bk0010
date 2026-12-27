/ Горячие места оверлея HI (страница PG_GAME): копирование спрайтов, звук, подготовка кадра.
/ Си-версии pm_copy и sound_update — в game2.c/game3.c под HOST (стенд).
	.include "gen/img.inc"
	.globl	_img_ptr, _pm_copy, _sound_update, _sound_frame, _rprep
	.globl	_zp, _pm, _pokey, _img_b, _random8, _lms, _rflags, _stat_txt, _stat_part

	ATA	REV, 0x17D9		/ зеркальные байты спрайта
	ATA	SND_ID, 0x1C2D		/ текущий эффект канала
	ATA	SND_FI, 0x1C31		/ позиция в таблице частот
	ATA	SND_CI, 0x1C35		/ ... громкости
	ATA	SND_FT, 0x1C39		/ остаток длительности частоты
	ATA	SND_CT, 0x1C3D		/ ... громкости
	ATA	DLG, 0x2A96		/ DL_Game: LMS строки i — DLG+1+3i
	ATA	STAT0, 0x08E7		/ строка состояния: 3x48 ANTIC 4 и 24 ANTIC 7

RF_FETCH = 1
RF_STATUS = 4

/ IMGP a, t: адрес Atari $0400-$3BFF в регистре a -> адрес БК (как M()); t портится
.macro IMGP a, t
	mov	\a, \t
	asl	\t
	asl	\t
	clrb	\t
	swab	\t			/ a >> 6
	movb	_img_b-020(\t), \t
	bic	$0177400, \t
	swab	\t
	clc
	ror	\t
	asr	\t			/ * 64
	add	$IMGB_BASE, \t
	bic	$0177700, \a
	add	\t, \a
.endm

	.text
/ const uint8_t *img_ptr(uint16_t a)
_img_ptr:
	mov	2(sp), r0
	IMGP	r0, r1
	rts	pc

/ void pm_copy(uint8_t x, uint8_t y) — $16E0: спрайт x из ($9D) высотой y в P/M.
/ y — 1..128 (все вызовы — константы $0D..$14): цикл — ровно y байт.
_pm_copy:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	movb	012(sp), r1		/ x
	bic	$0177400, r1
	cmp	r1, $3
	bhi	9f
	movb	014(sp), r3		/ y
	bic	$0177400, r3
	movb	_zp+0236, r2		/ src = img_ptr(ZW($9D)) + y
	swab	r2
	clrb	r2
	bisb	_zp+0235, r2
	IMGP	r2, r0
	add	r3, r2
	movb	_zp+0152(r1), r4	/ d = y + PYS[x]
	add	r3, r4
	bic	$0177400, r4
	clr	r0			/ режим: 1 — зеркально, 2 — AND RANDOM
	mov	r1, r5
	inc	r5
	swab	r5
	add	$_pm, r5		/ плоскость: pm + (x + 1) * $100
	cmp	r1, $2
	bhi	3f			/ P3
	bne	1f			/ P0, P1
	tstb	_zp+0310		/ P2: GH_FX
	beq	3f
	mov	$2, r0
	br	3f
1:	tstb	_zp+0234		/ FACE
	beq	2f
	inc	r0
2:	tstb	_zp+0307		/ DEATH_FX
	beq	3f
	bis	$2, r0
3:	mov	r4, r1			/ индекс d 8-битный: сначала min(y, d + 1) байт от p + d вниз,
	inc	r1			/ остаток — от p + $FF
	cmp	r1, r3
	blos	4f
	mov	r3, r1
4:	sub	r1, r3
	add	r4, r5
	mov	r0, r4
	asl	r4
	mov	r3, -(sp)
	mov	r1, r3
	jsr	pc, @pmc(r4)
	mov	(sp)+, r3
	beq	9f
	add	$0400, r5
	jsr	pc, @pmc(r4)
9:	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ r2 — за концом источника, r5 — приёмник (вниз), r3 — байт
pmc0:	movb	-(r2), (r5)
	dec	r5
	sob	r3, pmc0
	rts	pc
pmc1:	movb	-(r2), r0
	bic	$0177400, r0
	movb	REV(r0), (r5)
	dec	r5
	sob	r3, pmc1
	rts	pc
pmc2:	jsr	pc, _random8
	movb	-(r2), r1
	com	r0
	bic	r0, r1
	movb	r1, (r5)
	dec	r5
	sob	r3, pmc2
	rts	pc
pmc3:	jsr	pc, _random8
	movb	-(r2), r1
	bic	$0177400, r1
	movb	REV(r1), r1
	com	r0
	bic	r0, r1
	movb	r1, (r5)
	dec	r5
	sob	r3, pmc3
	rts	pc
pmc:	.word	pmc0, pmc1, pmc2, pmc3

/ uint8_t random8(void): r ^= r << 7; r ^= r >> 9; r ^= r << 8
_random8:
	mov	rnd, r0
	mov	r0, r1
	swab	r1
	rorb	r1			/ C = бит 8
	bic	$0377, r1
	ror	r1			/ r << 7
	xor	r1, r0
	mov	r0, r1
	clrb	r1
	swab	r1
	asr	r1			/ r >> 9
	xor	r1, r0
	mov	r0, r1
	swab	r1
	clrb	r1			/ r << 8
	xor	r1, r0
	mov	r0, rnd
	rts	pc
rnd:	.word	1

/ void sound_update(void) — $1C41: четыре канала POKEY по таблицам $1D22 (частоты) и $1D60 (громкость)
_sound_update:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	clrb	_pokey+010		/ AUDCTL
	mov	$3, r3			/ x
1:	movb	_zp+0331(r3), r0	/ SND[x]
	cmp	r3, $2
	blo	2f
	cmpb	SND_ID(r3), r0		/ каналы 2, 3: новый эффект — если старше
	bhis	4f
	br	3f
2:	cmpb	r0, SND_ID(r3)
	beq	4f
3:	movb	r0, SND_ID(r3)		/ $1C59
	clrb	SND_FI(r3)
	clrb	SND_CI(r3)
	clrb	SND_FT(r3)
	clrb	SND_CT(r3)
4:	movb	SND_ID(r3), _zp+0331(r3)
	dec	r3
	bge	1b
	mov	$3, r3
5:	movb	r3, _zp+0335
6:	tstb	SND_FT(r3)
	bne	8f
	movb	SND_ID(r3), r0
	bic	$0177400, r0
	asl	r0
	mov	SNDP_F(r0), r2	/ адрес последовательности ($1D22) — готовый
	movb	SND_FI(r3), r4		/ y
	bic	$0177400, r4
	mov	r2, r0
	add	r4, r0
	movb	(r0), r0		/ f
	cmpb	r0, $0377
	bne	7f
	clr	r0			/ $1CF4: конец последовательности
	cmp	r3, $2
	blo	71f
	beq	72f
	tstb	_zp+0203		/ BAT_ON
	beq	73f
	mov	$023, r0
	br	73f
72:	tstb	_zp+0212		/ GH_ON
	beq	73f
	mov	$014, r0
73:	movb	r0, SND_ID(r3)
	movb	r0, _zp+0331(r3)
71:	clrb	SND_FI(r3)
	clrb	SND_CI(r3)
	clrb	SND_FT(r3)
	br	6b
7:	inc	r4
	bic	$0177400, r4
	mov	r2, r1
	add	r4, r1
	movb	(r1), SND_FT(r3)
	inc	r4
	movb	r4, SND_FI(r3)
	mov	r3, r1
	asl	r1
	movb	r0, _pokey(r1)
8:	decb	SND_FT(r3)
	tstb	SND_CT(r3)
	bne	9f
	movb	SND_ID(r3), r0
	bic	$0177400, r0
	asl	r0
	mov	SNDP_C(r0), r2	/ адрес последовательности ($1D60) — готовый
	movb	SND_CI(r3), r4
	bic	$0177400, r4
	mov	r2, r0
	add	r4, r0
	movb	(r0), r5		/ c
	inc	r4
	bic	$0177400, r4
	mov	r2, r0
	add	r4, r0
	movb	(r0), SND_CT(r3)
	inc	r4
	movb	r4, SND_CI(r3)
	mov	r3, r1
	asl	r1
	movb	r5, _pokey+1(r1)
9:	decb	SND_CT(r3)
	dec	r3
	blt	10f
	jmp	5b
10:	movb	$0377, _zp+0335
	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ void sound_frame(void): регистры POKEY (AUDF1..4, AUDC1..4) -> AY-3-8910 на 0177714.
/ Канал A — POKEY 1, B — POKEY 2, C — громкий из POKEY 3 и 4. Чистый тон: период AY =
/ 3,352·(AUDF+1); $A0, $E0 — тон без шума; 4-битный полином ($C0) — тон с периодом ×7,5,
/ ×2,5 или ×1,5, если AUDF+1 кратно 3 или 5 (полином идёт с тактом процессора, канал берёт
/ из него каждый 28·(AUDF+1)-й бит), кратно 15 — тишина; $40 (5-битный полином открывает
/ 4-битный) — тот же тон, громкость пульсирует с периодом рисунка (31·15 отсчётов, pmod);
/ прочие искажения — шум с частотой отсчётов POKEY (период шума AY ≈ 1,7·(AUDF+1) для $80,
/ ≈ 5·(AUDF+1) с 5-битным полиномом, не больше 31). AUDC разряд 4 (только громкость) — тишина.
_sound_frame:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	tstb	ay_ok
	bne	1f
	mov	$0, @$0177714		/ первый чип TurboSound
1:	mov	$077, r4		/ mix
	clr	r3			/ noise
	clr	r5			/ k
2:	mov	r5, r1			/ канал POKEY
	cmp	r5, $2
	bne	3f
	movb	_pokey+7, r0
	bic	$0177760, r0
	movb	_pokey+5, r2
	bic	$0177760, r2
	cmp	r0, r2
	blos	3f
	inc	r1
3:	asl	r1
	movb	_pokey+1(r1), r2	/ c
	movb	_pokey(r1), r1		/ f
	bic	$0177400, r1
	mov	r2, r0
	bic	$0177760, r0		/ vol
	bit	$020, r2
	beq	4f
	clr	r0
4:	movb	r0, vol
	mov	r2, -(sp)
	mov	r1, -(sp)
	inc	r1			/ n = f + 1; период = 3n + (90n >> 8)
	mov	r1, r0
	asl	r0
	add	r0, r1
	mov	r0, r2
	asl	r0
	asl	r0
	add	r0, r2
	asl	r0
	add	r0, r2
	asl	r0
	asl	r0
	add	r0, r2
	clrb	r2
	swab	r2
	add	r2, r1			/ p
	mov	2(sp), r2
	bic	$0177437, r2		/ искажение
	cmp	r2, $0240
	beq	5f
	cmp	r2, $0340
	beq	5f
	cmp	r2, $0300
	beq	10f
	cmp	r2, $0100
	bne	6f
10:	mov	(sp), r0		/ (f + 1) mod 15 - 15
	inc	r0
8:	sub	$017, r0
	bge	8b
	movb	pmul+017(r0), r0
	beq	9f
	mov	r0, -(sp)		/ k
	cmp	r2, $0100
	bne	11f
	movb	vol, r2
	jsr	pc, _pmod
	movb	r2, vol
11:	mov	(sp)+, r2
	clr	r0			/ p * k / 2, не больше 07777
8:	add	r1, r0
	sob	r2, 8b
	asr	r0
	mov	r0, r1
	cmp	r1, $07777
	blos	5f
	mov	$07777, r1
	br	5f
9:	clrb	vol
5:	bicb	bitt(r5), r4
	br	7f
6:	tstb	vol
	beq	7f
	bicb	bitn(r5), r4
	mov	(sp), r3		/ период шума от n = f + 1
	inc	r3
	tstb	r2
	bmi	12f
	mov	r3, r0			/ 5n
	asl	r3
	asl	r3
	add	r0, r3
	br	13f
12:	mov	r3, r0			/ $80: 1,625n
	asr	r0
	add	r0, r3
	asr	r0
	asr	r0
	add	r0, r3
13:	cmp	r3, $037
	blos	7f
	mov	$037, r3
7:	cmp	(sp)+, (sp)+
	mov	r5, r2
	asl	r2
	mov	r1, r0
	jsr	pc, ayw
	inc	r2
	mov	r1, r0
	swab	r0
	bic	$0177760, r0
	jsr	pc, ayw
	mov	r5, r2
	add	$010, r2
	movb	vol, r0
	jsr	pc, ayw
	inc	r5
	cmp	r5, $3
	bhis	14f
	jmp	2b
14:	mov	r3, r0
	bic	$0177740, r0
	mov	$6, r2
	jsr	pc, ayw
	mov	r4, r0
	mov	$7, r2
	jsr	pc, ayw
	movb	$1, ay_ok
	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ регистр r2 AY := младший байт r0, если изменился (портит r0)
ayw:	tstb	ay_ok
	beq	1f
	cmpb	r0, ay_cur(r2)
	beq	2f
1:	movb	r0, ay_cur(r2)
	mov	r0, -(sp)
	mov	$0377, r0		/ номер регистра инвертирован (старший байт 0)
	sub	r2, r0
	mov	r0, @$0177714
	mov	(sp)+, r0
	comb	r0
	movb	r0, @$0177714
2:	rts	pc

bitt:	.byte	1, 2, 4
bitn:	.byte	010, 020, 040
pmul:	.byte	0, 017, 017, 5, 017, 3, 5, 017, 017, 5, 3, 017, 5, 017, 017	/ по (AUDF+1) mod 15
	.even

/ void rprep(uint8_t draw): при выводе — часть строки состояния в stat_txt: по строке за кадр,
/ вся — при RF_STATUS (смену адресов строк DL_Game отмечает dl_update: RF_FETCH)
_rprep:
	mov	r2, -(sp)
	mov	r3, -(sp)
	tstb	6(sp)
	beq	9f
	clr	r0
	bisb	spart, r0		/ часть: 0..2 — строки ANTIC 4, 3 — ANTIC 7
	mov	r0, r1
	inc	r1
	bic	$0177774, r1
	movb	r1, spart
	mov	$STAT0, r1
	mov	$_stat_txt, r2
	mov	$0250, r3		/ 168
	bitb	$RF_STATUS, _rflags
	beq	4f
	mov	$4, r0
	br	6f
4:	mov	$060, r3
	cmp	r0, $3
	blo	5f
	mov	$030, r3
5:	mov	r0, -(sp)		/ смещение 48 * часть
	asl	(sp)
	asl	(sp)
	asl	(sp)
	asl	(sp)
	add	(sp), r1
	add	(sp), r2
	asl	(sp)
	add	(sp), r1
	add	(sp)+, r2
6:	movb	r0, _stat_part
7:	movb	(r1)+, (r2)+
	sob	r3, 7b
9:	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

	.bss
ay_cur:	.=.+016
ay_ok:	.=.+1
vol:	.=.+1
spart:	.=.+1
	.even
