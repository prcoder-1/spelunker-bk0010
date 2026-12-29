/ Горячие места оверлея HI (страница PG_GAME): копирование спрайтов, звук, подготовка кадра.
/ Си-версии pm_copy и sound_update — в game2.c/game3.c под HOST (стенд).
	.include "gen/img.inc"
	.globl	_img_ptr, _pm_copy, _sound_update, _rprep, _status_update, _bcd_add
	.globl	_lift2_update, _lift2_draw, _checkpoint, _csd_coll, _csd_draw, _cs, _cs_gen, _map4000
	.globl	_probe_env, _map_rd, _draw_player, _missile_draw, _hposm
	.globl	_snd_s1, _snd_f0, _snd_c0, _snd_c1
	.globl	_render_mapwr, _rowtab, _wantp, _drow, _dirty, _amask, _arow, _avis, _crows, _wgen, _frow
	.globl	_zp, _zk, _pm, _pmchg, _pmgen, _pmkey, _pokey, _img_w, _random8, _lms, _rflags, _stat_txt, _stat_part

	ATA	REV, 0x17D9		/ зеркальные байты спрайта
	ATA	T0D56, 0x0D56		/ кадры игрока (draw_player)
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
/ хвост сегмента 7 страницы PG_GAME за образом LOGIC1.DAT (до SEG7_END в gen_data.py)
sts = 0175516				/ строка состояния, как отдана в stat_txt (0250 байт)
st_sig = 0175766			/ входы status_update при прошлой записи (012)

/ IMGP a, t: адрес Atari $0400-$3BFF в регистре a -> адрес БК (как M()); t портится
/ шаг random8 над r4: r ^= r << 7; r ^= r >> 9; r ^= r << 8 (портит r0)
.macro RND8
	mov	r4, r0
	swab	r0
	rorb	r0			/ C = бит 8
	bic	$0377, r0
	ror	r0
	xor	r0, r4
	mov	r4, r0
	clrb	r0
	swab	r0
	asr	r0
	xor	r0, r4
	mov	r4, r0
	swab	r0
	clrb	r0
	xor	r0, r4
.endm

.macro IMGP a, t
	mov	\a, \t
	asl	\t
	asl	\t
	clrb	\t
	swab	\t			/ a >> 6
	asl	\t
	bic	$0177700, \a
	add	_img_w-040(\t), \a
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
	movb	014(sp), r3		/ y
	bic	$0177400, r3
	jsr	pc, pmcp
	br	pmret

/ void draw_player(void) — $160F: спрайт игрока ($90) в P0, вторая половина — в P1
_draw_player:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	movb	_zp+0220, _zp+0235	/ ($9D) = ($90)
	movb	_zp+0221, _zp+0236
	clr	r1
	mov	$023, r3
	jsr	pc, pmcp
	movb	_zp+0152, _zp+0153	/ P1Y = PY
	mov	$0367, r0		/ вторая половина: ($9D) + $F7, $39, $4C или $26
	movb	_zp+0251, r1		/ ANIM_F
	asl	r1
	bic	$0177400, r1
	cmpb	T0D56(r1), _zp+0220
	bne	1f
	mov	$071, r0
1:	tstb	_zp+0320		/ BLAST_T
	beq	2f
	mov	$0114, r0
2:	movb	_zp+0321, r1		/ SCRIPT
	beq	3f
	cmpb	r1, $2
	beq	3f
	mov	$046, r0
3:	movb	_zp+0236, r1
	swab	r1
	clrb	r1
	bisb	_zp+0235, r1
	add	r0, r1
	movb	r1, _zp+0235
	swab	r1
	movb	r1, _zp+0236
	mov	$1, r1
	mov	$023, r3
	jsr	pc, pmcp
pmret:	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ r1 — x, r3 — y; портит r0..r5
pmcp:	cmp	r1, $3
	bhi	9f
	movb	_zp+0236, r2		/ src: ($9D) — адрес Atari
	swab	r2
	clrb	r2
	bisb	_zp+0235, r2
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
	add	$_pmkey, r5		/ ключ: источник (Atari), d, режим, y, поколение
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
3:	bisb	pmbit(r1), _pmchg	/ плоскость записана — разбор спрайта в выводе
	IMGP	r2, r5
	add	r3, r2			/ за концом источника
	mov	r1, r5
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
9:	rts	pc

/ r2 — за концом источника, r5 — приёмник (вниз), r3 — байт; r5 на выходе — под последним
pmc0:	inc	r5
1:	movb	-(r2), -(r5)
	sob	r3, 1b
	dec	r5
	rts	pc
pmc1:	inc	r5			/ зеркально
1:	movb	-(r2), r0
	bic	$0177400, r0
	movb	REV(r0), -(r5)
	sob	r3, 1b
	dec	r5
	rts	pc
pmc2:	mov	r4, -(sp)		/ AND RANDOM (random8 — здесь же, r — в r4)
	mov	rnd, r4
	inc	r5
1:	RND8
	movb	-(r2), r1
	com	r1
	mov	r4, r0
	bic	r1, r0
	movb	r0, -(r5)
	sob	r3, 1b
	br	pmce
pmc3:	mov	r4, -(sp)		/ зеркально и AND RANDOM
	mov	rnd, r4
	inc	r5
1:	RND8
	movb	-(r2), r1
	bic	$0177400, r1
	movb	REV(r1), r1
	com	r1
	mov	r4, r0
	bic	r1, r0
	movb	r0, -(r5)
	sob	r3, 1b
pmce:	dec	r5
	mov	r4, rnd
	mov	(sp)+, r4
	rts	pc
pmc:	.word	pmc0, pmc1, pmc2, pmc3
pmbit:	.byte	2, 4, 010, 020		/ PMC_P0..PMC_P3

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
	mov	$3, r3			/ x; каналы независимы — оба прохода $1C41 в одном
	mov	$6, r5			/ 2x: pokey
1:	movb	_zp+0331(r3), r0	/ SND[x]
	bne	2f
	tstb	SND_ID(r3)		/ тишина (0, FI = CI = 2, FT = CT = 0) без нового эффекта: кадр
	bne	2f			/ ничего не меняет, частота и громкость — 0
	cmpb	SND_FI(r3), $2
	bne	4f
	cmpb	SND_CI(r3), $2
	bne	4f
	tstb	SND_FT(r3)
	bne	4f
	tstb	SND_CT(r3)
	bne	4f
	cmp	r3, $2
	blo	12f
	bne	11f
	tstb	_zp+0212		/ GH_ON
	bne	4f
	br	12f
11:	tstb	_zp+0203		/ BAT_ON
	bne	4f
12:	clr	_pokey(r5)
	jmp	91f
2:	cmp	r3, $2
	blo	21f
	cmpb	SND_ID(r3), r0		/ каналы 2, 3: новый эффект — если старше
	bhis	4f
	br	3f
21:	cmpb	r0, SND_ID(r3)
	beq	4f
3:	movb	r0, SND_ID(r3)		/ $1C59
	clrb	SND_FI(r3)
	clrb	SND_CI(r3)
	clrb	SND_FT(r3)
	clrb	SND_CT(r3)
4:	movb	SND_ID(r3), _zp+0331(r3)
	tstb	SND_FT(r3)
	bne	8f
	movb	SND_ID(r3), r4
	bic	$0177400, r4
	tstb	_snd_s1(r4)		/ F из одного шага длиной 1, шаг уже был: конец и тот же шаг
	beq	6f			/ заново — FI = 2, FT = 0, CI = 0, частота та же
	cmpb	SND_FI(r3), $2
	bne	6f
	cmp	r3, $2
	blo	51f
	tst	r4			/ каналы 2, 3: конец эффекта — 0 или звук призрака, мыши
	bne	6f
	cmp	r3, $2
	bne	52f
	tstb	_zp+0212		/ GH_ON
	bne	6f
	br	51f
52:	tstb	_zp+0203		/ BAT_ON
	bne	6f
51:	clrb	SND_CI(r3)
	movb	_snd_f0(r4), _pokey(r5)
	br	81f
6:	movb	SND_ID(r3), r0
	bic	$0177400, r0
	asl	r0
	mov	SNDP_F(r0), r2		/ адрес последовательности ($1D22) — готовый
	movb	SND_FI(r3), r1
	bic	$0177400, r1
	add	r2, r1
	movb	(r1)+, r0		/ f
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
7:	movb	(r1), SND_FT(r3)	/ FI, CI чётные: байт индекса + 1 не переходит через 0
	sub	r2, r1
	inc	r1
	movb	r1, SND_FI(r3)
	movb	r0, _pokey(r5)
8:	decb	SND_FT(r3)
81:	tstb	SND_CT(r3)
	bne	9f
	movb	SND_ID(r3), r4
	bic	$0177400, r4
	tstb	SND_CI(r3)		/ первый шаг C — из таблицы
	bne	82f
	movb	_snd_c0(r4), _pokey+1(r5)
	movb	_snd_c1(r4), SND_CT(r3)
	movb	$2, SND_CI(r3)
	br	9f
82:	asl	r4
	mov	SNDP_C(r4), r2		/ адрес последовательности ($1D60) — готовый
	movb	SND_CI(r3), r1
	bic	$0177400, r1
	add	r2, r1
	movb	(r1)+, _pokey+1(r5)
	movb	(r1)+, SND_CT(r3)
	sub	r2, r1
	movb	r1, SND_CI(r3)
9:	decb	SND_CT(r3)
91:	sub	$2, r5
	dec	r3
	blt	10f
	jmp	1b
10:	movb	$0377, _zp+0335
	mov	$0400, r0		/ AUDCTL = 0; pokey[9] (picsnd.s): 1 — игра, всё по центру
	tstb	_zp+0212		/ GH_ON
	beq	11f
	cmpb	SND_ID+2, $014		/ мелодия призрака: 2 — он левее игрока, 3 — правее
	bne	11f
	add	$0400, r0
	cmpb	_zp+0150, _zp+0146	/ P2X < PX
	blo	11f
	add	$0400, r0
11:	cmpb	SND_ID, $4		/ стук вагонетки
	bne	12f
	bis	$02000, r0
12:	mov	r0, _pokey+010
	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ void rprep(uint8_t draw): при выводе — изменившаяся часть строки состояния в stat_txt (части,
/ отмеченные status_update, сверяются с копией sts; не больше части за кадр), stat_part — её номер
/ 0..3 или 5 — ничего; вся (4) — при RF_STATUS
_rprep:
	movb	_zp+0152, _zk		/ зеркало zp для TI (atari.h, ZK): PY, P2Y, P3Y, VFINE, HSCR, MYS
	movb	_zp+0154, _zk+2
	movb	_zp+0155, _zk+3
	movb	_zp+0165, _zk+013
	movb	_zp+0166, _zk+014
	movb	_zp+0237, _zk+065
	mov	_zp+0240, _zk+066
	movb	_zp+0242, _zk+070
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

/ void missile_draw(uint8_t x, uint8_t y, uint16_t src) — $173E: ракета x высотой y+1 строк
/ из src (2 бита на строку, сдвиг на 2x); байт P/M пишется, только если меняется
_missile_draw:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	movb	012(sp), r1		/ x
	bic	$0177400, r1
	movb	_zp+0243(r1), _hposm(r1)	/ hposm[x] = MXS[x]
	movb	014(sp), r3		/ y (все вызовы — 6)
	movb	_zp+0237(r1), r2	/ d = y + MYS[x] - 1 (байт)
	add	r3, r2
	decb	r2
	bic	$0177400, r2
	movb	mnm(r1), r4		/ ~маска
	asl	r1
	mov	msj(r1), msh
	mov	016(sp), r0
	IMGP	r0, r1
	mov	r0, mend
	add	r3, r0
	inc	r0			/ строки y..0: src[y]..src[0]
1:	movb	-(r0), r5
	jmp	@msh
ms3:	asl	r5
	asl	r5
ms2:	asl	r5
	asl	r5
ms1:	asl	r5
	asl	r5
ms0:	movb	_pm(r2), r1
	mov	r1, r3
	bic	r4, r3
	bis	r5, r3
	cmpb	r3, r1
	beq	2f
	movb	r3, _pm(r2)
	bisb	$1, _pmchg		/ PMC_M
2:	decb	r2
	cmp	r0, mend
	bne	1b
	mov	(sp)+, r5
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

/ void probe_env(void) — $1A63: пробы карты вокруг игрока (DLI): четыре probe ($1BA3) с общей
/ подготовкой. $AA, $AB, $AD — как после последней пробы; промежуточные значения не нужны никому
_probe_env:
	tstb	_zp+0324		/ TELE_T
	bne	99f
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	movb	_zp+0165, r5		/ VFINE + 8
	add	$010, r5
	movb	_zp+0146, r0		/ PX
	jsr	pc, pcol
	mov	r3, -(sp)		/ для проб 3, 4
	mov	r4, -(sp)
	movb	_zp+0152, r0		/ 1: PY + 1 — FLOOR, FOOT_C
	inc	r0
	jsr	pc, prb
	bic	$0177600, r1
	movb	r1, _zp+0256		/ FOOT_C
	bitb	$1, pfl(r1)		/ без опоры
	beq	1f
	clr	r0
1:	movb	r0, _zp+0260		/ FLOOR
	movb	_zp+0146, r0		/ 2: PY - 5, PX + 3 (лицом вправо, без перехода через 0) или PX - 3
	tstb	_zp+0234		/ FACE
	bne	2f
	add	$3, r0
	tstb	r0
	bne	3f
2:	sub	$3, r0
3:	jsr	pc, pcol
	movb	_zp+0152, r0
	sub	$5, r0
	jsr	pc, prb
	movb	r2, _zp+0262		/ $B2: адрес клетки
	swab	r2
	movb	r2, _zp+0263
	movb	r1, _zp+0264		/ HEAD_C
	tstb	_zp+0272		/ GOD
	bne	5f
	mov	r1, r2
	bic	$0177600, r2
	bitb	$2, pfl(r2)		/ проходимые ($1B16)
	bne	5f
	cmpb	r1, $0152
	bne	4f
	tstb	_zp+0316		/ KEYS1
	bne	5f
4:	cmpb	r1, $0352
	bne	6f
	tstb	_zp+0317		/ KEYS2
	beq	6f
5:	clr	r0
6:	movb	r0, _zp+0261		/ WALL
	mov	(sp)+, r4
	mov	(sp)+, r3
	movb	_zp+0152, r0		/ 3: PY - 11 — ABOVE
	sub	$013, r0
	jsr	pc, prb
	movb	r0, _zp+0265		/ ABOVE
	movb	r1, _zp+0266		/ ABOVE_C
	movb	_zp+0152, r0		/ 4: PY — FOOT2
	jsr	pc, prb
	movb	r2, _zp+0253		/ $AB
	swab	r2
	movb	r2, _zp+0254
	movb	r1, _zp+0255		/ PROBE_C
	bic	$0177600, r1
	bitb	$1, pfl(r1)
	beq	7f
	clr	r0
7:	movb	r0, _zp+0257		/ FOOT2
	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
99:	rts	pc

/ r0 — HPOS + 4 → r3 — столбец (0..077), r4 — ~маска точки в байте глифа
pcol:	movb	_zp+0171, r1		/ HFINE
	sub	r1, r0
	sub	$034, r0
	bic	$0177400, r0
	mov	r0, r4
	bic	$0177774, r4
	asl	r4
	mov	pmsk(r4), r4
	asr	r0
	asr	r0
	mov	r0, r3
	rts	pc

/ r0 — строка P/M - 16, r3, r4 — от pcol, r5 — VFINE + 8 → r0 — цвет точки (2 — PF1 — пустота: 0),
/ r1 — символ, r2 — адрес клетки; $AA
prb:	add	r5, r0
	mov	r0, r1
	bic	$0177770, r1		/ строка глифа
	mov	r1, -(sp)
	bic	$0177407, r0
	asr	r0
	asr	r0			/ 2 * $AA
	mov	r0, r1
	asr	r1
	movb	r1, _zp+0252
	add	r0, r1
	movb	DLG+2(r1), r2		/ LMS строки: DLG(3 * $AA + 1)
	swab	r2
	clrb	r2
	bisb	DLG+1(r1), r2
	add	r3, r2
	cmp	r3, $060		/ клетка видна и want свежий — из want, без страниц карты
	bhis	7f
	cmp	r0, $060
	bhis	7f
	bitb	$RF_FETCH, _rflags
	bne	7f
	mov	m48(r0), r1
	add	_wantp, r1
	add	r3, r1
	movb	(r1), r0
	br	8f
7:	mov	r2, -(sp)
	jsr	pc, _map_rd
	tst	(sp)+
8:	mov	r0, r1
	bic	$0177600, r0
	asl	r0
	asl	r0
	asl	r0
	add	(sp)+, r0
	movb	_cs(r0), r0
	bic	r4, r0
	movb	pixc(r0), r0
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
	beq	8f
	asr	r1
	bitb	r2, _amask(r3)
	bne	7f			/ клетка уже в amask — список строки прежний
	bisb	r2, _amask(r3)
	movb	$1, _arow(r1)
7:	bisb	r5, _avis(r4)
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
8:	bitb	r2, _amask(r3)		/ неанимированный поверх анимированного: разряд снять, список заново
	beq	9b
	bicb	r2, _amask(r3)
	asr	r1
	movb	$1, _arow(r1)
	br	9b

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
/ символ & 0177: бит 0 — без опоры (L1A72), бит 1 — проходимый ($1B16)
pfl:	.byte	0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 2, 0, 0, 0
	.byte	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	.byte	0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 2
	.byte	2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	.byte	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	.byte	3, 3, 3, 0, 3, 2, 2, 2, 0, 0, 0, 2, 0, 0, 0, 2
	.byte	2, 0, 0, 0, 0, 2, 3, 2, 2, 2, 0, 2, 0, 0, 0, 0
	.byte	0, 0, 0, 0, 3, 2, 0, 0, 0, 0, 0, 2, 2, 2, 2, 3
/ байт глифа под маской точки → её цвет, 2 → 0
pixc:	.byte	0, 1, 0, 3, 1, 0, 0, 0, 0, 0, 0, 0, 3, 0, 0, 0
	.byte	1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	.byte	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	.byte	3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	.byte	1
	.=pixc+0200
	.byte	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	.byte	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	.byte	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	.byte	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	.byte	3
	.even
pmsk:	.word	0177477, 0177717, 0177763, 0177774
msj:	.word	ms0, ms1, ms2, ms3
mnm:	.byte	3, 014, 060, 0300
m48:	.word	0, 060, 0140, 0220, 0300, 0360, 0440, 0520, 0600, 0660, 0740, 01020
	.word	01100, 01160, 01240, 01320, 01400, 01460, 01540, 01620, 01700, 01760, 02040, 02120

	.bss
msh:	.=.+2
mend:	.=.+2
spart:	.=.+1
st_dirty:	.=.+1		/ части строки, которые мог сменить status_update
st_ok:	.=.+1
	.even
