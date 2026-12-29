/ Оверлей PIC: регистры POKEY (AUDF1..4, AUDC1..4, частота 64 кГц) -> AY-3-8910 на 0177714,
/ раз в кадр. Переменные — в .data: bss оверлея не обнуляется.
	.text
	.globl	_sound_frame, _sound_pulse, _pokey, ___udivhi3, _snd_dyn

/ void sound_frame(void). Слоты: POKEY 1, POKEY 2, громкий из POKEY 3 и 4. Сначала слот
/ переводится в период, громкость и флаги (тон, шум), потом голоса раскладываются по каналам AY
/ (стерео ABC: A слева, B в оба, C справа) по pokey[9]: 0 — A, B, C (заставка); 1 — игра, всё
/ по центру: тоновый голос — на B, второй — на A и C сразу, на 2 ступени тише (шум и огибающая
/ у каналов общие — точный центр; у тона фазы свои); из трёх голосов два шумовых — один канал
/ (громкость большего), иначе B, A, C; 2, 3 — мелодия призрака (слот 2 из POKEY 3) слева /
/ справа, POKEY 1 — на B, POKEY 2 — туда же, если оба шумовые, иначе с другой стороны.
/ Разряд 2 pokey[9] — POKEY 1 играет стук вагонетки.
/ Чистый тон: период AY = 3,352·(AUDF+1); $A0, $E0 — тон без шума; 4-битный полином ($C0) —
/ тон с периодом ×7,5, ×2,5 или ×1,5, если AUDF+1 кратно 3 или 5 (полином идёт с тактом
/ процессора, канал берёт из него каждый 28·(AUDF+1)-й бит), кратно 15 — тишина; $40 — p40;
/ прочие искажения — шум с частотой отсчётов POKEY (период шума AY ≈ 1,7·(AUDF+1) для $80,
/ ≈ 5·(AUDF+1) с 5-битным полиномом, не больше 31). $20, $60 (5-битный полином переключает
/ выход) — шум 1,625n; где он упёрся в 31 (n >= 20), рисунок медленнее шума: ещё тон его
/ второй гармоники (64 кГц / 31n, период 52n) — бас и высота, громче на 1. Стук вагонетки —
/ щелчки в кадр: тон 50 Гц резал бы щелчок пополам, а шум AY светлее рисунка POKEY — при
/ n >= 20 только тон 40n, громче на 2. AUDC разряд 4 (только громкость) — тишина.
/ Громкость POKEY линейна, AY — нет: vtab.
_sound_frame:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	tstb	ay_ok
	bne	1f
	mov	$0, @$0177714		/ первый чип TurboSound
1:	clr	r3			/ noise
	clr	envp
	clrb	_snd_dyn
	clr	r5			/ k — слот
2:	clr	r4			/ флаги слота: 1 — тон, 010 — шум
	mov	r5, r1			/ канал POKEY
	cmp	r5, $2
	bne	3f
	clrb	s2p4
	movb	_pokey+7, r0
	bic	$0177760, r0
	movb	_pokey+5, r2
	bic	$0177760, r2
	cmp	r0, r2
	blos	3f
	inc	r1
	incb	s2p4
3:	asl	r1
	movb	_pokey+1(r1), r2	/ c
	movb	_pokey(r1), r1		/ f
	bic	$0177400, r1
	mov	r2, r0
	bic	$0177760, r0		/ vol
	bit	$020, r2
	beq	4f
	clr	r0
4:	movb	vtab(r0), vol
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
	bit	$040, r2
	bne	16f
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
	jsr	pc, p40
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
5:	bis	$1, r4
	br	7f
16:	tstb	vol			/ $20, $60
	beq	7f
	tst	r5
	bne	18f
	bitb	$4, _pokey+011
	beq	18f
	mov	(sp), r0		/ стук вагонетки: n >= 20 — тон 40n
	inc	r0
	cmp	r0, $024
	blo	18f
	mov	r0, r1
	asl	r1
	asl	r1
	asl	r1
	mov	r1, r0
	asl	r0
	asl	r0
	add	r0, r1
	cmp	r1, $07777
	blos	1f
	mov	$07777, r1
1:	bis	$1, r4
	movb	vol, r0
	add	$2, r0
	cmp	r0, $017
	blos	1f
	mov	$017, r0
1:	movb	r0, vol
	br	7f
18:	bis	$010, r4
	mov	(sp), r3
	inc	r3
	cmp	r3, $024
	blo	12f
	mov	r3, r1			/ тон 52n, не больше 07777
	asl	r1
	asl	r1
	mov	r1, r0
	asl	r0
	asl	r0
	add	r0, r1
	asl	r0
	add	r0, r1
	cmp	r1, $07777
	blos	17f
	mov	$07777, r1
17:	bis	$1, r4
	cmpb	vol, $017
	bhis	12f
	incb	vol
	br	12f
6:	tstb	vol
	beq	7f
	bis	$010, r4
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
	mov	r5, r0			/ слот: период, громкость, флаги
	movb	vol, svol(r0)
	movb	r4, sflg(r0)
	asl	r0
	mov	r1, sper(r0)
	inc	r5
	cmp	r5, $3
	bhis	14f
	jmp	2b

/ раскладка: sdst слота — 0..2 канал, 3 — A и C, 4 — никуда
14:	mov	r3, nzp
	mov	sdst, ldst		/ раскладка прошлого перевода
	movb	sdst+2, ldst+2
	mov	$02004, sdst
	mov	$01403, mrg		/ слияния нет: sdst+3 в sdst+3
	movb	_pokey+011, r0
	bic	$0177774, r0
	bne	20f
	mov	$0400, sdst		/ заставка: A, B, C
	movb	$2, sdst+2
	jmp	30f
20:	movb	$4, sdst+2
	cmp	r0, $2
	blo	21f
	tstb	svol+2
	beq	21f
	tstb	s2p4
	bne	21f
	clr	r1			/ мелодия призрака: A (2) или C (3)
	cmp	r0, $2
	beq	1f
	mov	$2, r1
1:	movb	r1, sdst+2
	tstb	svol
	beq	2f
	movb	$1, sdst		/ POKEY 1 — B
	tstb	svol+1
	beq	39f
	cmpb	sflg, $010		/ оба шумовые — POKEY 2 тоже на B
	bne	3f
	cmpb	sflg+1, $010
	beq	4f
3:	neg	r1			/ иначе POKEY 2 — с другой стороны
	add	$2, r1
	movb	r1, sdst+1
	br	39f
2:	tstb	svol+1
	beq	39f
4:	movb	$1, sdst+1
39:	jmp	30f
21:	mov	$lst, r1		/ звучащие слоты по старшинству: 0, 2, 1
	tstb	svol
	beq	1f
	clrb	(r1)+
1:	tstb	svol+2
	beq	1f
	movb	$2, (r1)+
1:	tstb	svol+1
	beq	1f
	movb	$1, (r1)+
1:	sub	$lst, r1
	beq	30f
	cmp	r1, $3
	blo	24f
	movb	lst+2, r2		/ три голоса: шумовой — к шумовому
	cmpb	sflg(r2), $010
	bne	22f
	movb	lst+1, r0
	cmpb	sflg(r0), $010
	beq	23f
	movb	lst, r0
	cmpb	sflg(r0), $010
	bne	25f
23:	movb	r2, mrg			/ третий — к первому или второму
	movb	r0, mto
	br	26f
22:	movb	lst+1, r2
	cmpb	sflg(r2), $010
	bne	25f
	movb	lst, r0
	cmpb	sflg(r0), $010
	bne	25f
	movb	r2, mrg			/ второй — к первому
	movb	r0, mto
	movb	lst+2, lst+1
	br	26f
25:	mov	$1, sdst		/ два тоновых: B, A, C
	movb	$2, sdst+2
	br	30f
24:	movb	lst, r0
	cmp	r1, $1
	bne	26f
	movb	$1, sdst(r0)		/ один — на B
	br	30f
26:	movb	lst, r0
	movb	lst+1, r2
	cmpb	ldst(r0), $1		/ кто был на B или на A и C, там и остаётся
	beq	27f
	cmpb	ldst(r2), $1
	beq	28f
	cmpb	ldst(r0), $3
	beq	28f
	cmpb	ldst(r2), $3
	beq	27f
	bitb	$1, sflg(r0)		/ новые: тоновый — на B, другой — на A и C
	bne	27f
	bitb	$1, sflg(r2)
	beq	27f
28:	mov	r0, r1
	mov	r2, r0
	mov	r1, r2
27:	movb	$1, sdst(r0)
	movb	$3, sdst(r2)
	movb	mto, r0
	movb	mrg, r1
	movb	sdst(r0), sdst(r1)

30:	clr	cvol
	clr	cvol+2
	clr	cset
	clr	cset+2
	mov	$077, r4		/ mix
	clr	r5
31:	movb	svol(r5), r3
	movb	sdst(r5), r0
	cmp	r0, $3
	blo	32f
	bne	33f
	jsr	pc, pvr			/ A и C: на 2 ступени тише
	clr	r0
	jsr	pc, put
	mov	$2, r0
32:	jsr	pc, put
33:	inc	r5
	cmp	r5, $3
	blo	31b
	clr	r5
34:	tstb	cset(r5)
	beq	35f
	mov	r5, r2
	asl	r2
	mov	cper(r2), r1
	mov	r1, r0
	jsr	pc, ayw
	inc	r2
	mov	r1, r0
	swab	r0
	bic	$0177760, r0
	jsr	pc, ayw
35:	mov	r5, r2
	add	$010, r2
	movb	cvol(r5), r0
	jsr	pc, ayw
	inc	r5
	cmp	r5, $3
	blo	34b
	mov	nzp, r0
	bic	$0177740, r0
	mov	$6, r2
	jsr	pc, ayw
	mov	r4, r0
	mov	$7, r2
	jsr	pc, ayw
	mov	envp, r0		/ огибающая: период, форма 8 (\\\\) — пишется один раз
	beq	15f
	mov	$013, r2
	jsr	pc, ayw
	mov	envp, r0
	swab	r0
	inc	r2
	jsr	pc, ayw
	mov	$010, r0
	inc	r2
	jsr	pc, ayw
15:	tstb	_snd_dyn		/ пульсирующий слот: его канал
	beq	16f
	mov	psl, r0
	asr	r0
	movb	sdst(r0), r0
	clrb	ppair
	cmp	r0, $3
	bne	1f
	incb	ppair
	clr	r0
1:	movb	r0, pchan
16:	movb	$1, ay_ok
	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ голос слота r5 с громкостью r3 -> канал r0: громкость — большая из слитых
put:	cmpb	r3, cvol(r0)
	blos	1f
	movb	r3, cvol(r0)
1:	movb	$1, cset(r0)
	mov	r5, r1
	asl	r1
	mov	r0, r2
	asl	r2
	mov	sper(r1), cper(r2)
	movb	sflg(r5), r1
	mov	r0, r2
	beq	3f
2:	asl	r1
	sob	r2, 2b
3:	bicb	r1, r4
	rts	pc

/ громкость r3 для пары A и C (на 2 ступени AY ниже; огибающая — как есть)
pvr:	cmp	r3, $017
	bhi	2f
	cmp	r3, $2
	blos	1f
	sub	$2, r3
	rts	pc
1:	bne	2f
	dec	r3
2:	rts	pc

/ $40: 5-битный полином открывает 4-битный; рисунок повторяется через 31·k отсчётов POKEY
/ (k = 15, 5, 3 — период 4-битного в отсчётах), отсчёт — 28·n тактов (n = f + 1).
/ Чаще 33 Гц (n·k <= 62, у AUDF 0 — 137 Гц) рисунок слышен жужжанием своей частоты: пила
/ огибающей с периодом рисунка (первому такому каналу); тон с периодом 1 открывает её
/ наполовину — громкость как у POKEY. Реже — шероховатый гул: тон 4-битного полинома с шумом,
/ громче на 1, медленнее 16 Гц громкость пульсирует по atab (лифт уровня 1: AUDF 18, 7,2 Гц).
/ n кратно 31 — 5-битный полином стоит: тон, как $C0.
/ Стек: k, f; r1 — период тона, r3 — шум, r4 — микшер, r5 — канал. Меняет k, r1, r3, r4, vol
p40:	movb	vol, r2
	bne	0f
	rts	pc
0:	mov	4(sp), r2		/ n
	inc	r2
	mov	r2, r0
1:	sub	$037, r0
	bgt	1b
	beq	9f
	mov	r1, -(sp)
	mov	4(sp), r0		/ k
	mov	$025774, r1		/ 65536·31·15·28/1789773/0,02 / 15 · 16: фаза рисунка за кадр, ·16/n
	cmp	r0, $017
	beq	2f
	mov	$0101766, r1
	cmp	r0, $5
	beq	2f
	mov	$0155757, r1
2:	cmp	r2, qn		/ частное прошлого кадра
	bne	21f
	cmp	r1, qc
	beq	22f
21:	mov	r2, qn
	mov	r1, qc
	mov	r2, -(sp)
	mov	r1, -(sp)
	jsr	pc, ___udivhi3
	cmp	(sp)+, (sp)+
	mov	r0, qr
22:	mov	qr, r0
	mov	(sp)+, r1
	cmp	r0, $05244		/ n·k <= 62
	blo	3f
	tst	envp
	bne	3f
	mov	4(sp), r1		/ огибающая: период 3,25·n·k (256 тактов AY на ступень пилы)
	inc	r1
	mov	2(sp), r0
	clr	r2
4:	add	r1, r2
	sob	r0, 4b
	mov	r2, r0
	asl	r0
	add	r2, r0
	asr	r2
	asr	r2
	add	r2, r0
	mov	r0, envp
	movb	$020, vol
	mov	$1, 2(sp)		/ k = 1, p = 2: период тона 1
	mov	$2, r1
	rts	pc
3:	cmp	r0, $02525		/ чаще трёх кадров — без пульсации
	bhi	5f
	asl	r0
	asl	r0
	asl	r0
	asl	r0
	incb	_snd_dyn		/ фаза идёт: переводить и без смены регистров POKEY
	mov	r5, r2
	asl	r2
	mov	r2, psl			/ для sound_pulse: слот, шаг фазы, громкость до пульсации
	mov	r0, pinc
	movb	vol, pvol
	jsr	pc, pvl
	movb	r2, plast
	movb	r2, vol
	bne	8f
	rts	pc
5:	movb	vol, r2
	inc	r2
	cmp	r2, $017
	blos	7f
	mov	$017, r2
7:	movb	r2, vol
8:	bis	$010, r4		/ шум с частотой отсчётов POKEY: период 1,625·n, не больше 31
	mov	4(sp), r3
	inc	r3
	mov	r3, r0
	asr	r0
	add	r0, r3
	asr	r0
	asr	r0
	add	r0, r3
	cmp	r3, $037
	blos	9f
	mov	$037, r3
9:	rts	pc

/ фаза слота psl += pinc -> r2: громкость pvol, приглушённая по atab (0..017)
pvl:	mov	psl, r2
	add	pinc, mph(r2)
	mov	mph(r2), r0
	swab	r0
	bic	$0177400, r0
	asr	r0
	asr	r0
	asr	r0
	movb	atab(r0), r0
	movb	pvol, r2
	sub	r0, r2
	bgt	1f
	clr	r2
	rts	pc
1:	inc	r2
	cmp	r2, $017
	blos	2f
	mov	$017, r2
2:	rts	pc

/ void sound_pulse(void): регистры POKEY с прошлого перевода те же, пульсирует один слот —
/ только громкость его канала (или A и C)
_sound_pulse:
	tstb	plast
	beq	2f
	mov	r2, -(sp)
	jsr	pc, pvl
	tst	r2
	beq	1f			/ смолк: шум и микшер — полным переводом
	movb	r2, plast
	mov	r3, -(sp)
	mov	r2, r3
	movb	pchan, r2
	add	$010, r2
	tstb	ppair
	beq	3f
	jsr	pc, pvr
	mov	r3, r0
	jsr	pc, ayw
	add	$2, r2
3:	mov	r3, r0
	jsr	pc, ayw
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc
1:	mov	psl, r2
	sub	pinc, mph(r2)		/ фазу продвинет sound_frame
	mov	(sp)+, r2
2:	jmp	_sound_frame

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

	.data
vtab:	.byte	0, 5, 7, 010, 011, 012, 013, 013, 014, 014, 015, 015, 016, 016, 017, 017	/ громкость POKEY -> AY по амплитуде
pmul:	.byte	0, 017, 017, 5, 017, 3, 5, 017, 017, 5, 3, 017, 5, 017, 017	/ по (AUDF+1) mod 15
atab:	.byte	0,0,1,1,1,1,1,1,2,2,2,2,1,1,1,1,1,2,1,2,1,1,1,1,2,2,1,1,1,0,0,0	/ половина огибающей тона POKEY: $40, AUDF 18
ay_cur:	.byte	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
ay_ok:	.byte	0
vol:	.byte	0
s2p4:	.byte	0			/ слот 2 — из POKEY 4
svol:	.byte	0, 0, 0			/ слоты: громкость AY, флаги (1 — тон, 010 — шум)
sflg:	.byte	0, 0, 0
lst:	.byte	0, 0, 0			/ звучащие слоты по старшинству
pchan:	.byte	0			/ sound_pulse: канал пульсирующего слота, он на A и C
ppair:	.byte	0
	.even
sper:	.word	0, 0, 0			/ период тона слота
sdst:	.byte	0, 0, 0, 0		/ канал слота: 0..2, 3 — A и C, 4 — никуда; [3] — для mrg
ldst:	.byte	4, 4, 4, 4		/ sdst прошлого перевода
mrg:	.byte	0			/ слот, слитый с mto (шумовые в один канал)
mto:	.byte	0
cvol:	.byte	0, 0, 0, 0		/ каналы AY: громкость, есть ли голос, период
cset:	.byte	0, 0, 0, 0
cper:	.word	0, 0, 0
nzp:	.word	0			/ период шума
mph:	.word	0, 0, 0			/ фаза пульсации $40 по слотам
envp:	.word	0			/ период огибающей в этом кадре (0 — не нужна)
qn:	.word	0			/ p40: делитель, делимое и частное прошлого деления
qc:	.word	0
qr:	.word	0
psl:	.word	0			/ sound_pulse: 2 * слот, шаг фазы, громкость до пульсации
pinc:	.word	0
pvol:	.byte	0
plast:	.byte	0			/ громкость канала в прошлом кадре (0 — молчал)
	.even
