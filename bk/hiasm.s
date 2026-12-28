/ Горячие места оверлея HI (страница PG_GAME): копирование спрайтов, звук, подготовка кадра.
/ Си-версии pm_copy и sound_update — в game2.c/game3.c под HOST (стенд).
	.include "gen/img.inc"
	.globl	_img_ptr, _pm_copy, _sound_update, _rprep, _status_update, _bcd_add
	.globl	_lift2_update, _lift2_draw, _checkpoint, _csd_coll, _csd_draw, _cs, _cs_gen, _map4000
	.globl	_probe, _probe_env, _map_rd
	.globl	_render_mapwr, _rowtab, _wantp, _drow, _dirty, _amask, _arow, _avis, _crows, _wgen, _frow
	.globl	_zp, _pm, _pmgen, _pmkey, _pokey, _img_b, _random8, _lms, _rflags, _stat_txt, _stat_part

	ATA	REV, 0x17D9		/ зеркальные байты спрайта
	ATA	SND_ID, 0x1C2D		/ текущий эффект канала
	ATA	SND_FI, 0x1C31		/ позиция в таблице частот
	ATA	SND_CI, 0x1C35		/ ... громкости
	ATA	SND_FT, 0x1C39		/ остаток длительности частоты
	ATA	SND_CT, 0x1C3D		/ ... громкости
	ATA	DLG, 0x2A96		/ DL_Game: LMS строки i — DLG+1+3i
	ATA	STAT0, 0x08E7		/ строка состояния: 3x48 ANTIC 4 и 24 ANTIC 7
	ATA	TDYN, 0x08EA		/ T(...) status_update
	ATA	TFLR, 0x091A
	ATA	TKY1, 0x08EF
	ATA	TKY2, 0x0920
	ATA	TAIR, 0x094F
	ATA	TSCR, 0x0980
	ATA	TLV0, 0x0906
	ATA	TLV1, 0x0936
	ATA	SCORE, 0x34FD		/ очки BCD, старший байт первый
	ATA	L2T0, 0x323B		/ глифы лифта по фазам: 11 строк символов $40-$4A
	ATA	L2T1, 0x3243
	ATA	L2T2, 0x324B
	ATA	L2T3, 0x3253
	ATA	L2T4, 0x325B
	ATA	L2T5, 0x3263
	ATA	L2T6, 0x326B
	ATA	L2T7, 0x3273
	ATA	L2T8, 0x327B
	ATA	L2T9, 0x3283
	ATA	L2T10, 0x328B

RF_FETCH = 1
RF_STATUS = 4
/ хвост сегмента 7 страницы PG_GAME за образом IMG7 (0170000..0176477)
sts = 0176500				/ строка состояния, как отдана в stat_txt (0250 байт)
st_sig = 0176750			/ входы status_update при прошлой записи (012)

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
	beq	31f
	bis	$2, r0
	incb	_pmgen(r1)		/ AND RANDOM — каждый раз заново
	br	3f
31:	mov	r1, r5			/ P0, P1: те же данные на том же месте, плоскость с тех пор не писалась — уже там
	asl	r5
	add	r1, r5
	asl	r5
	add	$_pmkey, r5		/ ключ: конец источника, d, режим, y, поколение
	cmp	r2, (r5)
	bne	32f
	cmpb	r4, 2(r5)
	bne	32f
	cmpb	r0, 3(r5)
	bne	32f
	cmpb	r3, 4(r5)
	bne	32f
	cmpb	_pmgen(r1), 5(r5)
	beq	9f
32:	mov	r2, (r5)+
	movb	r4, (r5)+
	movb	r0, (r5)+
	movb	r3, (r5)+
	incb	_pmgen(r1)
	movb	_pmgen(r1), (r5)
3:	mov	r1, r5
	inc	r5
	swab	r5
	add	$_pm, r5		/ плоскость: pm + (x + 1) * $100
	mov	r4, r1			/ индекс d 8-битный: сначала min(y, d + 1) байт от p + d вниз,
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

/ void rprep(uint8_t draw): при выводе — изменившаяся часть строки состояния в stat_txt (части,
/ отмеченные status_update, сверяются с копией sts; не больше части за кадр), stat_part — её номер
/ 0..3 или 5 — ничего; вся (4) — при RF_STATUS
_rprep:
	tstb	2(sp)
	beq	9f
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	bitb	$RF_STATUS, _rflags
	beq	1f
	mov	$STAT0, r0
	mov	$_stat_txt, r1
	mov	$sts, r2
	mov	$0250, r3
2:	movb	(r0), (r1)+
	movb	(r0)+, (r2)+
	sob	r3, 2b
	clrb	st_dirty
	movb	$4, _stat_part
	br	8f
1:	movb	$5, _stat_part
	mov	$4, r4
3:	clr	r0
	bisb	spart, r0
	mov	r0, r1
	inc	r1
	bic	$0177774, r1
	movb	r1, spart
	bitb	sbit(r0), st_dirty
	beq	7f
	bicb	sbit(r0), st_dirty
	mov	r0, r2
	asl	r2
	mov	sofs(r2), r1
	mov	slen(r2), r3
	mov	r1, r2
	add	$STAT0, r1
	add	$sts, r2
5:	cmpb	(r1)+, (r2)+
	bne	6f
	sob	r3, 5b
7:	sob	r4, 3b
	br	8f
6:	movb	r0, _stat_part		/ часть сменилась: вся — в stat_txt и sts
	asl	r0
	mov	sofs(r0), r1
	mov	slen(r0), r3
	mov	r1, r2
	mov	r1, r0
	add	$STAT0, r1
	add	$sts, r2
	add	$_stat_txt, r0
62:	movb	(r1), (r0)+
	movb	(r1)+, (r2)+
	sob	r3, 62b
8:	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
9:	rts	pc

/ void status_update(void) — $098F: счётчики, воздух, очки и жизни в строку состояния. Если
/ входы те же, что при прошлой записи, строка та же — только $E6, как оставил бы цикл жизней
_status_update:
	tstb	_zp+0325		/ SCORE_ADD
	bne	10f
	tstb	st_ok
	beq	10f
	cmp	_zp+0314, st_sig	/ DYNAMITE, FLARES
	bne	10f
	cmp	_zp+0316, st_sig+2	/ KEYS1, KEYS2
	bne	10f
	cmpb	_zp+0141, st_sig+4	/ AIR
	bne	10f
	cmpb	_zp+0313, st_sig+5	/ LIVES
	bne	10f
	cmpb	SCORE, st_sig+6
	bne	10f
	cmpb	SCORE+1, st_sig+7
	bne	10f
	cmpb	SCORE+2, st_sig+010
	bne	10f
	movb	_zp+0313, r1
	bmi	1f
	sub	$5, r1
	bgt	2f
	clr	r1
2:	movb	r1, _zp+0346
1:	rts	pc
10:	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	clr	r4
	mov	$TDYN+5, r0
	movb	_zp+0314, r1
	incb	r1
	mov	$1, r2
	mov	$5, r3
	jsr	pc, sfill
	mov	$TFLR+5, r0
	movb	_zp+0315, r1
	incb	r1
	mov	$3, r2
	mov	$5, r3
	jsr	pc, sfill
	mov	$TKY1+3, r0
	movb	_zp+0316, r1
	incb	r1
	mov	$2, r2
	mov	$3, r3
	jsr	pc, sfill
	mov	$TKY2+2, r0
	movb	_zp+0317, r1
	incb	r1
	mov	$0202, r2
	mov	$2, r3
	jsr	pc, sfill
	movb	_zp+0141, r0
	mov	$037, r1
	sub	r0, r1			/ младший байт: $1F - AIR
	mov	$TAIR+036, r0
	mov	$011, r2
	mov	$036, r3
	mov	$010, r4
	jsr	pc, sfill
	tstb	_zp+0325
	beq	20f
	decb	_zp+0325
	clr	-(sp)			/ c
	mov	sp, r0
	mov	r0, -(sp)
	movb	SCORE+2, -(sp)
	mov	$025, -(sp)
	jsr	pc, _bcd_add
	add	$6, sp
	movb	r0, SCORE+2
	tstb	(sp)
	beq	19f
	mov	sp, r0
	mov	r0, -(sp)
	clr	-(sp)
	movb	SCORE+1, -(sp)
	jsr	pc, _bcd_add
	add	$6, sp
	movb	r0, SCORE+1
	tstb	(sp)
	beq	19f
	mov	sp, r0
	mov	r0, -(sp)
	clr	-(sp)
	movb	SCORE, -(sp)
	jsr	pc, _bcd_add
	add	$6, sp
	movb	r0, SCORE
19:	tst	(sp)+
20:	mov	$SCORE+3, r0		/ очки: цифры $2B + тетрада, с младшего байта
	mov	$TSCR+6, r1
	mov	$3, r3
21:	movb	-(r0), r2
	mov	r2, r4
	bic	$0177760, r4
	add	$053, r4
	movb	r4, -(r1)
	asr	r2
	asr	r2
	asr	r2
	asr	r2
	bic	$0177760, r2
	add	$053, r2
	movb	r2, -(r1)
	sob	r3, 21b
	movb	_zp+0313, r1		/ жизни: $E6 = LIVES + 1, значки с x = $0B через 2
	bmi	29f
	inc	r1
	mov	$013, r2
22:	decb	r1
	beq	24f
	movb	$4, TLV0(r2)
	movb	$5, TLV0+1(r2)
	movb	$6, TLV1(r2)
	movb	$7, TLV1+1(r2)
	sub	$2, r2
	bpl	22b
	br	28f
24:	clrb	TLV0+1(r2)
	clrb	TLV1+1(r2)
	dec	r2
	bpl	24b
28:	movb	r1, _zp+0346
29:	mov	_zp+0314, st_sig
	mov	_zp+0316, st_sig+2
	movb	_zp+0141, st_sig+4
	movb	_zp+0313, st_sig+5
	movb	SCORE, st_sig+6
	movb	SCORE+1, st_sig+7
	movb	SCORE+2, st_sig+010
	movb	$1, st_ok
	movb	$017, st_dirty
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ void lift2_update(void) — $3152: лифт уровня 1 (оверлей 0), вверх/вниз, стоя на символах
/ $43/$44. Глифы $40-$4A пишутся, только если сменилась фаза или cs (cs_gen)
98:	rts	pc
_lift2_update:
	tstb	_map4000		/ map_rd($4000)
	bne	98b
	tstb	_zp+0324		/ TELE_T
	bne	98b
	movb	_zp+0160, r0		/ x = LIFT2_PH
	bitb	$1, _zp+0140		/ FRAME
	beq	5f
	clrb	_zp+0336
	cmpb	_zp+0255, $0104		/ PROBE_C
	beq	1f
	cmpb	_zp+0255, $0103
	bne	98b
1:	movb	_zp+0173, r1		/ JOY
	bic	$0177763, r1
	cmp	r1, $014
	bne	98b
	tstb	_zp+0227		/ JUMP
	bne	98b
	movb	_zp+0173, r1
	bic	$0177774, r1
	cmp	r1, $3
	beq	98b
	jsr	pc, _checkpoint
	movb	$1, _zp+0336
	movb	_zp+0160, r0
	bitb	$1, _zp+0173
	beq	3f
	bitb	$2, _zp+0173
	bne	98b
	decb	r0
	bpl	5f
	movb	_zp+0157, r1		/ LIFT2_ROW
	cmpb	r1, $0216
	bhis	98b
	incb	r1
	mov	r1, -(sp)
	jsr	pc, _lift2_draw
	tst	(sp)+
	mov	$7, r0
	br	5f
3:	incb	r0
	cmpb	r0, $010
	bne	5f
	movb	_zp+0157, r1
	cmpb	r1, $012
	beq	98b
	decb	r1
	mov	r1, -(sp)
	jsr	pc, _lift2_draw
	tst	(sp)+
	clr	r0
5:	movb	r0, _zp+0160
	cmpb	r0, l2ph
	bne	6f
	cmpb	_cs_gen, l2gen
	beq	9f
6:	movb	r0, l2ph
	movb	_cs_gen, l2gen
	bis	$03777, _csd_coll+010	/ cs_touch($40, 11)
	bis	$03777, _csd_draw+010
	bic	$0177400, r0
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	$_cs+01000, r1		/ CSP($3E00)
	mov	$l2t, r2
	mov	$013, r3
7:	mov	(r2)+, r4
	add	r0, r4
	.rept	010
	movb	(r4)+, (r1)+
	.endr
	sob	r3, 7b
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
9:	rts	pc

/ uint8_t probe(uint8_t a, uint8_t y) — $1BA3: цвет точки экрана (a — строка P/M - 16, y — HPOS + 4)
/ по DL_Game и набору символов, 2 (PF1) — пустота; $AA — строка поля, $AB — адрес клетки, $AD — символ
_probe:
	mov	r2, -(sp)
	movb	4(sp), r0
	movb	_zp+0165, r1		/ VFINE
	add	r1, r0
	add	$010, r0
	mov	r0, r2
	bic	$0177770, r2		/ строка глифа
	bic	$0177400, r0
	asr	r0
	asr	r0
	asr	r0
	movb	r0, _zp+0252
	mov	r0, r1
	asl	r1
	add	r0, r1
	add	$DLG+1, r1		/ LMS строки: DLG(3 * $AA + 1)
	movb	1(r1), r0
	swab	r0
	clrb	r0
	bisb	(r1), r0
	movb	6(sp), r1
	movb	_zp+0171, -(sp)		/ HFINE
	sub	(sp)+, r1
	sub	$034, r1
	bic	$0177400, r1
	mov	r1, -(sp)
	bic	$0177774, (sp)		/ точка в байте
	asr	r1
	asr	r1
	add	r1, r0
	movb	r0, _zp+0253
	swab	r0
	movb	r0, _zp+0254
	swab	r0
	cmp	r1, $060		/ клетка видна и want свежий — из want, без страниц карты
	bhis	7f
	cmpb	_zp+0252, $030
	bhis	7f
	bitb	$RF_FETCH, _rflags
	bne	7f
	movb	_zp+0252, r0
	bic	$0177400, r0
	asl	r0
	asl	r0
	asl	r0
	asl	r0
	add	r0, r1
	asl	r0
	add	r0, r1
	add	_wantp, r1		/ want + 48 * $AA + столбец
	movb	(r1), r0
	br	8f
7:	mov	r0, -(sp)
	jsr	pc, _map_rd
	tst	(sp)+
8:	movb	r0, _zp+0255		/ PROBE_C
	bic	$0177600, r0
	asl	r0
	asl	r0
	asl	r0
	add	r2, r0
	movb	_cs(r0), r0
	mov	(sp)+, r1
	beq	2f
1:	asl	r0
	asl	r0
	sob	r1, 1b
2:	bic	$0177477, r0
	cmp	r0, $0200
	bne	3f
	clr	r0
3:	asl	r0
	asl	r0
	swab	r0
	mov	(sp)+, r2
	rts	pc

/ void probe_env(void) — $1A63: пробы карты вокруг игрока (DLI)
_probe_env:
	tstb	_zp+0324		/ TELE_T
	bne	9f
	mov	r2, -(sp)
	movb	_zp+0146, -(sp)		/ PX
	movb	_zp+0152, r0		/ PY
	inc	r0
	mov	r0, -(sp)
	jsr	pc, _probe
	cmp	(sp)+, (sp)+
	movb	_zp+0255, r1
	bic	$0177600, r1
	mov	$nfb, r2
	jsr	pc, inset
	beq	1f
	clr	r0
1:	movb	r1, _zp+0256		/ FOOT_C
	movb	r0, _zp+0260		/ FLOOR
	movb	_zp+0146, r1
	tstb	_zp+0234		/ FACE
	bne	2f
	add	$3, r1
	tstb	r1
	bne	3f
2:	sub	$3, r1
3:	mov	r1, -(sp)
	movb	_zp+0152, r0
	sub	$5, r0
	mov	r0, -(sp)
	jsr	pc, _probe
	cmp	(sp)+, (sp)+
	movb	_zp+0255, r1
	bic	$0177600, r1
	mov	$psb, r2
	jsr	pc, inset
	bne	5f
	cmpb	_zp+0255, $0152
	bne	4f
	tstb	_zp+0316		/ KEYS1
	bne	5f
4:	cmpb	_zp+0255, $0352
	bne	6f
	tstb	_zp+0317		/ KEYS2
	beq	6f
5:	clr	r0
6:	tstb	_zp+0272		/ GOD
	beq	7f
	clr	r0
7:	movb	r0, _zp+0261		/ WALL
	movb	_zp+0253, _zp+0262
	movb	_zp+0254, _zp+0263
	movb	_zp+0255, _zp+0264	/ HEAD_C
	movb	_zp+0146, -(sp)
	movb	_zp+0152, r0
	sub	$013, r0
	mov	r0, -(sp)
	jsr	pc, _probe
	cmp	(sp)+, (sp)+
	movb	r0, _zp+0265		/ ABOVE
	movb	_zp+0255, _zp+0266	/ ABOVE_C
	movb	_zp+0146, -(sp)
	movb	_zp+0152, -(sp)
	jsr	pc, _probe
	cmp	(sp)+, (sp)+
	movb	_zp+0255, r1
	bic	$0177600, r1
	mov	$nfb, r2
	jsr	pc, inset
	beq	8f
	clr	r0
8:	movb	r0, _zp+0257		/ FOOT2
	mov	(sp)+, r2
9:	rts	pc

/ r1 — символ 0..0177, r2 — битовая таблица: r2 = (символ в ней) ? не 0 : 0 (и флаг Z), r1 цел
inset:	mov	r1, -(sp)
	asr	r1
	asr	r1
	asr	r1
	add	r1, r2
	movb	(r2), r2
	mov	(sp), r1
	bic	$0177770, r1
	movb	sbit(r1), r1
	com	r1
	bic	r1, r2
	mov	(sp)+, r1
	tst	r2
	rts	pc

/ r0 — T + n, r1 — x, r2 — a, r3 — n, r4 — a при x = 0: for (y = n; y; --y) { if (--x == 0) a = …; T[y] = a; }
sfill:	decb	r1
	bne	1f
	mov	r4, r2
1:	movb	r2, (r0)
	dec	r0
	sob	r3, sfill
	rts	pc


/ void render_mapwr(uint16_t a, uint8_t v) (из map_wr, стек тот же): видимая клетка a — в want,
/ dirty, drow; анимированный символ — ещё amask, arow, avis, crows. Строки want — строки карты
/ с frow (rowtab: по 39 строк в блоке 4 КБ, через 0150 байт): строка адреса a — qb[кусок 64 байта]
/ или следующая, а окно строки (lms, 48 байт) может начаться ещё в предыдущей
_render_mapwr:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	mov	012(sp), r0		/ a
	mov	r0, r1
	asl	r1
	asl	r1
	swab	r1
	bic	$0177700, r1
	movb	qb(r1), r1
	mov	r0, r2
	clrb	r2
	swab	r2
	asr	r2
	asr	r2
	asr	r2
	bic	$1, r2			/ (a >> 12) * 2
	add	b39-010(r2), r1		/ строка карты
	asl	r1
	sub	_frow, r1
	add	$_rowtab-2, r1		/ 2 * (строка - SROW - 1)
	mov	$3, r3
1:	cmp	r1, $056
	bhi	2f
	mov	r0, r2
	sub	_lms(r1), r2
	cmp	r2, $060
	blo	3f
2:	add	$2, r1
	sob	r3, 1b
	br	9f
3:	incb	_wgen
	mov	r1, r3			/ r1 = 2i, r2 = d
	asl	r3
	asl	r3
	asl	r3
	mov	r3, r0
	asl	r3
	add	r0, r3
	add	_wantp, r3
	add	r2, r3
	movb	014(sp), (r3)		/ want[48i + d] = v
	mov	r1, r3
	asr	r3
	movb	$1, _drow(r3)
	add	r1, r3
	asl	r3
	mov	r2, r0
	asr	r0
	asr	r0
	asr	r0
	add	r0, r3			/ k = 6i + (d >> 3)
	bic	$0177770, r2
	movb	bit8(r2), r2
	bisb	r2, _dirty(r3)
	movb	014(sp), r0
	bic	$0177600, r0		/ c
	mov	r0, r4
	asr	r4
	asr	r4
	asr	r4
	mov	r0, r5
	bic	$0177770, r5
	movb	bit8(r5), r5
	bitb	r5, anim_bits(r4)
	beq	9f
	bisb	r2, _amask(r3)
	asr	r1
	movb	$1, _arow(r1)
	bisb	r5, _avis(r4)
	asl	r0
	asl	r0
	mov	r1, r4
	asr	r4
	asr	r4
	asr	r4
	add	r4, r0
	bic	$0177770, r1
	bisb	bit8(r1), _crows(r0)
9:	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

	.data
qb:	.byte	0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 6, 6, 7, 8, 8, 9, 9, 10, 11, 11, 12, 12, 13, 14, 14, 15, 16, 16, 17, 17, 18, 19
	.byte	19, 20, 20, 21, 22, 22, 23, 24, 24, 25, 25, 26, 27, 27, 28, 28, 29, 30, 30, 31, 32, 32, 33, 33, 34, 35, 35, 36, 36, 37, 38, 38
b39:	.word	0, 39, 78, 117, 156, 195
bit8:	.byte	1, 2, 4, 010, 020, 040, 0100, 0200
anim_bits:	.byte	0xFE, 0x11, 0x00, 0x3C, 0x00, 0x80, 0x01, 0x00, 0xFF, 0x0F, 0x00, 0xE0, 0x40, 0x00, 0x20, 0xF8	/ символы с анимацией глифа
l2t:	.word	L2T0, L2T1, L2T2, L2T3, L2T4, L2T5, L2T6, L2T7, L2T8, L2T9, L2T10
l2ph:	.byte	0377			/ фаза и cs_gen последней записи глифов лифта
l2gen:	.byte	0
sofs:	.word	0, 060, 0140, 0220
slen:	.word	060, 060, 060, 030
sbit:	.byte	1, 2, 4, 010, 020, 040, 0100, 0200
nfb:	.byte	0, 06, 0, 0, 0, 0, 0, 0, 0, 0, 027, 0, 0100, 0, 020, 0200	/ без опоры (L1A72)
psb:	.byte	0, 020, 0, 0, 0100, 0200, 01, 0, 0, 0, 0367, 0210, 0341, 013, 060, 0370	/ проходимые ($1B16)

	.bss
spart:	.=.+1
st_dirty:	.=.+1		/ части строки, которые мог сменить status_update
st_ok:	.=.+1
	.even
