/ Оверлей PIC: регистры POKEY (AUDF1..4, AUDC1..4, частота 64 кГц) -> AY-3-8910 на 0177714,
/ раз в кадр. Переменные — в .data: bss оверлея не обнуляется.
	.text
	.globl	_sound_frame, _sound_pulse, _pokey, ___udivhi3, _snd_dyn

/ void sound_frame(void). Слоты: POKEY 1, POKEY 2, громкий из POKEY 3 и 4; канал AY слота — по
/ pokey[9] (стерео ABC: A слева, B в оба, C справа): 0 — A, B, C (заставка); 1 — B, A, C (игра:
/ игрок по центру); 2 — B, C, A (призрак левее игрока: эффекты и его мелодия слева).
/ Чистый тон: период AY = 3,352·(AUDF+1); $A0, $E0 — тон без шума; 4-битный полином ($C0) —
/ тон с периодом ×7,5, ×2,5 или ×1,5, если AUDF+1 кратно 3 или 5 (полином идёт с тактом
/ процессора, канал берёт из него каждый 28·(AUDF+1)-й бит), кратно 15 — тишина; $40 — p40;
/ прочие искажения — шум с частотой отсчётов POKEY (период шума AY ≈ 1,7·(AUDF+1) для $80,
/ ≈ 5·(AUDF+1) с 5-битным полиномом, не больше 31). $20, $60 (5-битный полином переключает
/ выход: стук вагонетки) — шум 1,625n; где он упёрся в 31 (n >= 20), рисунок медленнее шума:
/ ещё тон его второй гармоники (64 кГц / 31n, период 52n) — бас и высота стука, громче на 1.
/ AUDC разряд 4 (только громкость) — тишина. Громкость POKEY линейна, AY — нет: vtab.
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
	clr	envp
	clrb	_snd_dyn
	movb	_pokey+011, r0		/ 3·pan: строка amap
	mov	r0, r1
	asl	r0
	add	r1, r0
	mov	r0, apan
	clr	r5			/ k — слот
2:	mov	apan, r0
	add	r5, r0
	movb	amap(r0), cha		/ канал AY слота
	mov	r5, r1			/ канал POKEY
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
5:	movb	cha, r0
	bicb	bitt(r0), r4
	br	7f
16:	tstb	vol			/ $20, $60
	beq	7f
	movb	cha, r0
	bicb	bitn(r0), r4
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
17:	movb	cha, r0
	bicb	bitt(r0), r4
	cmpb	vol, $017
	bhis	12f
	incb	vol
	br	12f
6:	tstb	vol
	beq	7f
	movb	cha, r0
	bicb	bitn(r0), r4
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
	movb	cha, r2
	asl	r2
	mov	r1, r0
	jsr	pc, ayw
	inc	r2
	mov	r1, r0
	swab	r0
	bic	$0177760, r0
	jsr	pc, ayw
	movb	cha, r2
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
15:	movb	$1, ay_ok
	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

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
	movb	cha, r2
	asl	r2
	mov	r2, pch			/ для sound_pulse: канал, шаг фазы, громкость до пульсации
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
8:	movb	cha, r0
	bicb	bitn(r0), r4		/ шум с частотой отсчётов POKEY: период 1,625·n, не больше 31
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

/ фаза канала pch += pinc -> r2: громкость pvol, приглушённая по atab (0..017)
pvl:	mov	pch, r2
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

/ void sound_pulse(void): регистры POKEY с прошлого перевода те же, пульсирует один канал —
/ только его громкость
_sound_pulse:
	tstb	plast
	beq	2f
	mov	r2, -(sp)
	jsr	pc, pvl
	tst	r2
	beq	1f			/ смолк: шум и микшер — полным переводом
	movb	r2, plast
	mov	r2, r0
	mov	pch, r2
	asr	r2
	add	$010, r2
	jsr	pc, ayw
	mov	(sp)+, r2
	rts	pc
1:	mov	pch, r2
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
bitt:	.byte	1, 2, 4
bitn:	.byte	010, 020, 040
amap:	.byte	0, 1, 2, 1, 0, 2, 1, 2, 0	/ канал AY слота по pokey[9]
vtab:	.byte	0, 5, 7, 010, 011, 012, 013, 013, 014, 014, 015, 015, 016, 016, 017, 017	/ громкость POKEY -> AY по амплитуде
pmul:	.byte	0, 017, 017, 5, 017, 3, 5, 017, 017, 5, 3, 017, 5, 017, 017	/ по (AUDF+1) mod 15
atab:	.byte	0,0,1,1,1,1,1,1,2,2,2,2,1,1,1,1,1,2,1,2,1,1,1,1,2,2,1,1,1,0,0,0	/ половина огибающей тона POKEY: $40, AUDF 18
ay_cur:	.byte	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
ay_ok:	.byte	0
vol:	.byte	0
cha:	.byte	0			/ канал AY текущего слота
	.even
mph:	.word	0, 0, 0			/ фаза пульсации $40 по каналам
apan:	.word	0			/ 3·pokey[9]
envp:	.word	0			/ период огибающей в этом кадре (0 — не нужна)
qn:	.word	0			/ p40: делитель, делимое и частное прошлого деления
qc:	.word	0
qr:	.word	0
pch:	.word	0			/ sound_pulse: 2 * канал, шаг фазы, громкость до пульсации
pinc:	.word	0
pvol:	.byte	0
plast:	.byte	0			/ громкость канала в прошлом кадре (0 — молчал)
	.even
