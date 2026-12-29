/ Чтение и запись карты (ядро): $4000-$7FFF — страница PG_MAPA, $8000-$99FF — PG_MAPB,
/ видна в окне 0120000. Страницу включают три MOV в 0177130 (строб, код, 0).
	.include "gen/img.inc"
	.globl	_map_rd, _map_wr, _map_wr3, _fetch, _fshift, _dlkey, _rowtab
	.globl	_cur_code, _rhook, _frow, _map4000, _lms, _want, _wantp, _rflags, _cs_gen
	.globl	_dirty, _drow, _amask, _arow, _avis, _crows, _wgen, _acol_move
	.globl	_vsync, _vcnt, _rpend, _smk_set, smk_end, _tiksp
	.globl	_scr_show, _scr6, _pal_reg, _vflash, _r662
	.globl	_lb_out, _lb, _lbf, _lbn, _lbd
	.globl	_sound_out, _snd_dyn, _pokey, _cur_page, _page, _zp

/ zp Atari — в сегменте 7 страницы PG_GAME (ОЗУ СМК), видна при включённой PG_GAME; TI видит
/ зеркало zk (HI->rprep). В странице PG_PIC тот же адрес — своя копия заставки (сегмент 7 свободен)
_zp = 0176000

/ код 0177130 страницы n в режиме Std10 (как PCODE в smk.h)
PCA = 060 | 02000 | 4			/ PG_MAPA = 3
PCB = 060 | 010				/ PG_MAPB = 4
RF_MOVED = 040

	.text
/ uint8_t map_rd(uint16_t a)
pgs_beg:
_map_rd:
	mov	2(sp), r0
	mov	$06, @$0177130
	cmp	r0, $0100000
	bhis	1f
	mov	$PCA, @$0177130
	mov	$0, @$0177130
	movb	060000(r0), r0
	br	2f
1:	mov	$PCB, @$0177130
	mov	$0, @$0177130
	movb	020000(r0), r0
2:	mov	$06, @$0177130
	mov	_cur_code, @$0177130
	mov	$0, @$0177130
	bic	$0177400, r0
	rts	pc

/ void map_wr(uint16_t a, uint8_t v): запись и видимая клетка (render_mapwr)
_map_wr:
	mov	2(sp), r0
	movb	4(sp), r1
	cmp	r0, $040000
	bne	3f
	movb	r1, _map4000		/ копия флага оверлея
	incb	_cs_gen			/ символы $40-$4A теперь может менять другой код
3:	mov	$06, @$0177130
	cmp	r0, $0100000
	bhis	1f
	mov	$PCA, @$0177130
	mov	$0, @$0177130
	movb	r1, 060000(r0)
	br	2f
1:	mov	$PCB, @$0177130
	mov	$0, @$0177130
	movb	r1, 020000(r0)
2:	mov	$06, @$0177130
	mov	_cur_code, @$0177130
	mov	$0, @$0177130
	jmp	@_rhook			/ render_mapwr (оверлей HI: map_wr зовут только из него)

/ void map_wr3(uint16_t a, uint8_t v0, uint8_t v1, uint8_t v2): три клетки a..a+2 одной строки
/ (не $4000, одна страница) — за одно включение страницы карты. Аргументы — в регистры до
/ включения: стек HI (сегмент 7 страницы PG_GAME) при включённой карте не виден
_map_wr3:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	6(sp), r0
	movb	010(sp), r1
	movb	012(sp), r2
	movb	014(sp), r3
	mov	$06, @$0177130
	cmp	r0, $0100000
	bhis	1f
	mov	$PCA, @$0177130
	mov	$0, @$0177130
	add	$060000, r0
	br	2f
1:	mov	$PCB, @$0177130
	mov	$0, @$0177130
	add	$020000, r0
2:	movb	r1, (r0)+
	movb	r2, (r0)+
	movb	r3, (r0)
	mov	$06, @$0177130
	mov	_cur_code, @$0177130
	mov	$0, @$0177130
	mov	6(sp), r2		/ a
	mov	sp, r3
	add	$010, r3		/ v0
	jsr	pc, 3f
	jsr	pc, 3f
	jsr	pc, 3f
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc
3:	mov	(r3)+, -(sp)		/ render_mapwr(a, v)
	mov	r2, -(sp)
	jsr	pc, @_rhook
	cmp	(sp)+, (sp)+
	inc	r2
	rts	pc

/ void fetch(void): видимые строки карты -> want, их адреса rowtab[SROW + i] + SCOL -> lms
/ (dlkey = SROW | SCOL << 8 ставит dl_update). fshift — сдвиг всех строк на столбцы (та же
/ SROW, |d| < 48), иначе 077777. Строки want идут подряд по 48 байт с wantp: при d = ±1
/ wantp сдвигается на d, а ушедший столбец строки i + 1 — место для нового столбца строки i:
/ читается по байту на строку. Иначе (или при выходе за запас WS по краям буфера) — вся
/ карта словами с want + WS; при нечётном SCOL строка i — с want + WS + 48i + 1, её последний
/ байт ложится на пустой первый байт строки i + 1, поэтому строки — снизу вверх.
/ Карта — в 040000..0117777: знак адреса выбирает страницу (PCA/PCB), адреса строк растут
WS = 060
_fetch:
	incb	_wgen
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	movb	_dlkey, r1
	bic	$0177400, r1
	asl	r1
	add	$_rowtab, r1		/ строка 0
	movb	_dlkey+1, r2
	bic	$0177400, r2		/ SCOL
	cmp	r1, _frow
	bne	19f
	mov	r2, r5
	sub	fcol, r5		/ d
	mov	r5, r0
	add	$057, r0
	cmp	r0, $0136
	bhi	19f
	cmp	_fshift, $077777	/ fshift копится до track_move (ti.c), 077777 — сдвиг неизвестен
	beq	2f
	add	r5, _fshift
2:	mov	r5, r0
	inc	r0
	beq	1f
	cmp	r0, $2
	bne	20f
1:	mov	_wantp, r4
	add	r5, r4
	cmp	r4, $_want
	blo	20f
	cmp	r4, $_want+WS+WS+1
	bhi	20f
	mov	r4, _wantp
	mov	r2, fcol
	mov	$_lms, r0
	mov	$030, r3
2:	add	r5, (r0)+
	sob	r3, 2b
	tst	r5
	bmi	3f
	add	$057, r4		/ d = 1: столбец 47, d = -1: столбец 0
	add	$057, r2
3:	mov	r1, r5
	add	$060, r5
	mov	$PCA, r3
	jsr	pc, fpg
4:	mov	(r1)+, r0
	add	r2, r0
	bmi	5f
	movb	060000(r0), (r4)
	add	$060, r4
	cmp	r1, r5
	blo	4b
	br	30f
5:	mov	$PCB, r3
	jsr	pc, fpg
	br	7f
6:	mov	(r1)+, r0
	add	r2, r0
7:	movb	020000(r0), (r4)
	add	$060, r4
	cmp	r1, r5
	blo	6b
	br	30f
19:	mov	$077777, _fshift
20:	mov	r1, _frow
	mov	r2, fcol
	mov	r1, r0
	mov	$_lms, r3
	mov	$030, r4
21:	mov	(r0)+, r5
	add	r2, r5
	mov	r5, (r3)+
	sob	r4, 21b
	mov	$_want+WS, _wantp
	mov	$_want+WS+02120, r3	/ строка 23
	clrb	fodd
	bit	$1, r2
	beq	22f
	inc	_wantp
	incb	fodd
	dec	r2
22:	mov	r1, r5
	add	$060, r1
	clr	fpgc
23:	mov	-(r1), r0
	add	r2, r0
	bmi	24f
	add	$060000, r0
	mov	$PCA, r4
	br	25f
24:	add	$020000, r0
	mov	$PCB, r4
25:	cmp	r4, fpgc
	beq	26f
	mov	r4, fpgc
	mov	r3, -(sp)
	mov	r4, r3
	jsr	pc, fpg
	mov	(sp)+, r3
26:	mov	r3, r4
	.rept	030
	mov	(r0)+, (r4)+
	.endr
	tstb	fodd
	beq	27f
	movb	(r0), (r4)		/ байт 47 — на место пустого байта строки i + 1
27:	sub	$060, r3
	cmp	r1, r5
	bhi	23b
30:	mov	_cur_code, r3
	jsr	pc, fpg
	bisb	$RF_MOVED, _rflags
	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc
fpg:	mov	$06, @$0177130
	mov	r3, @$0177130
	mov	$0, @$0177130
	rts	pc

pgs_end:				/ map_rd..fetch включают страницы сами — тут прерывание их не трогает

/ void sound_out(void): регистры POKEY -> AY (sound_frame в оверлее PIC, страница 10 и обратно),
/ если они сменились с прошлого перевода или громкость пульсирует (snd_dyn)
PG_PIC = 012
_sound_out:
	cmp	_pokey, slast
	bne	1f
	cmp	_pokey+2, slast+2
	bne	1f
	cmp	_pokey+4, slast+4
	bne	1f
	cmp	_pokey+6, slast+6
	bne	1f
	cmp	_pokey+010, slast+010	/ AUDCTL и стерео-раскладка
	bne	1f
	tstb	_snd_dyn		/ те же: пульсирует один канал — только его громкость
	beq	9f
	mov	$0140006, r1		/ PIC->pulse
	cmpb	_snd_dyn, $1
	beq	2f
	br	3f
9:	rts	pc
1:	mov	_pokey, slast
	mov	_pokey+2, slast+2
	mov	_pokey+4, slast+4
	mov	_pokey+6, slast+6
	mov	_pokey+010, slast+010
3:	mov	$0140004, r1		/ PIC->sound
2:	mov	r1, -(sp)
	clr	-(sp)
	movb	_cur_page, (sp)
	mov	$PG_PIC, -(sp)
	jsr	pc, _page
	tst	(sp)+
	mov	2(sp), r1		/ вход из таблицы PIC
	jsr	pc, @0(r1)
	jsr	pc, _page
	cmp	(sp)+, (sp)+
	rts	pc

/ кадровое прерывание БК-0011М (вектор 0100, строка развёртки 256): счёт кадров и отложенный рулон
/ TI->present — в гашении, до защёлки смещения (строка 280). Не в коде, включающем страницы
/ (cur_code ещё не тот); со стека TI или HI (выше 0100000) — на стеке ядра под tiksp: TI при
/ rpend ещё не дошёл до rp_wait, HI видео и состояние TI не трогает
TICODE = 060 | 02001			/ PG_TITLE = 9
_vsync:	incb	_vcnt
	tstb	_vflash			/ вспышка ($32AF): COLBK из VBI — палитра по ftab в каждом кадре
	beq	1f
	decb	_vflash
	mov	r0, -(sp)
	movb	_vflash, r0
	bic	$0177770, r0
	movb	ftab(r0), r0
	swab	r0
	mov	r0, _pal_reg
	bic	$077777, _r662		/ страница — та, что видна сейчас
	bis	r0, _r662
	mov	_r662, @$0177662
	mov	(sp)+, r0
1:	tstb	_rpend
	beq	9f
	cmp	(sp), $pgs_beg		/ страницу включает сам прерванный код — рулон в другой раз
	blo	2f
	cmp	(sp), $pgs_end
	blo	9f
2:	cmp	(sp), $_smk_set
	blo	3f
	cmp	(sp), $smk_end
	blos	9f
3:	cmp	sp, $0100000
	blo	4f
	mov	sp, hsp
	mov	_tiksp, sp
	jsr	pc, 5f
	mov	hsp, sp
9:	rti
4:	jsr	pc, 5f
	rti
5:	mov	r0, -(sp)
	mov	r1, -(sp)
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	r5, -(sp)
	mov	$06, @$0177130
	mov	$TICODE, @$0177130
	mov	$0, @$0177130
	mov	@$0120004, r0
	jsr	pc, (r0)
	mov	$06, @$0177130
	mov	_cur_code, @$0177130
	mov	$0, @$0177130
	clrb	_rpend
	mov	(sp)+, r5
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	mov	(sp)+, r1
	mov	(sp)+, r0
	rts	pc

/ $32CA: $00 — палитра поля 9, $08 — 3 (земля жёлтая), $0F — 5 (всё нарисованное белое):
/ код 00 во всех палитрах чёрный, поэтому вспыхивает не фон, а нарисованное
ftab:	.byte	011, 5, 5, 011, 3, 5, 3, 011

/ void scr_show(void): 0177662 — палитра pal_reg, видна страница scr6
_scr_show:
	mov	_pal_reg, r0
	tstb	_scr6
	beq	1f
	bis	$0100000, r0
1:	mov	r0, _r662
	mov	r0, @$0177662
	rts	pc

/ void lb_out(void) (TI->present): строки lb (tiasm.s) — на экран. Портит r0, r1, r3, r4
_lb_out:
	tstb	_lbf
	beq	3f
	clrb	_lbf
	mov	_lbd, r0
	mov	$_lb+010, r4
	mov	_lbn, r3
1:	mov	r4, r1
	.rept	030
	mov	(r1)+, (r0)+
	.endr
	add	$020, r0
	bpl	4f
	sub	$040000, r0
4:	add	$0100, r4
	sob	r3, 1b
3:	rts	pc

/ void acol_move(uint16_t *a, int8_t k): a — 24 строки по 8 слов (acol TI): новая строка i —
/ старая i + k (k != 0); новые не нужны (arow = 1)
_acol_move:
	mov	r2, -(sp)
	mov	4(sp), r0
	movb	6(sp), r1
	mov	r1, r2
	asl	r2
	asl	r2
	asl	r2
	asl	r2			/ 16k
	tst	r1
	bmi	2f
	add	r0, r2
	neg	r1
	add	$030, r1
	asl	r1
	asl	r1
	asl	r1			/ (24 - k) строк по 8 слов
1:	mov	(r2)+, (r0)+
	sob	r1, 1b
	mov	(sp)+, r2
	rts	pc
2:	add	$0600, r0		/ с конца
	add	r0, r2
	add	$030, r1
	asl	r1
	asl	r1
	asl	r1
3:	mov	-(r2), -(r0)
	sob	r1, 3b
	mov	(sp)+, r2
	rts	pc

	.data
slast:	.word	-1, -1, -1, -1, -1	/ pokey прошлого перевода (sound_out)
_rhook:	.word	0			/ render_mapwr: ставит hi_init

	.bss
hsp:	.=.+2
_fshift:	.=.+2
_dlkey:	.=.+2
_frow:	.=.+2
fcol:	.=.+2
fpgc:	.=.+2
fodd:	.=.+2
