/ Чтение и запись карты (ядро): $4000-$7FFF — страница PG_MAPA, $8000-$99FF — PG_MAPB,
/ видна в окне 0120000. Страницу включают три MOV в 0177130 (строб, код, 0).
	.include "gen/img.inc"
	.globl	_map_rd, _map_wr, _fetch
	.globl	_cur_code, _render_mapwr, _map4000, _lms, _want, _rflags

	ATA	DLG, 0x2A96		/ DL_Game: LMS строки i — DLG+1+3i

/ код 0177130 страницы n в режиме Std10 (как PCODE в smk.h)
PCA = 060 | 02000 | 4			/ PG_MAPA = 3
PCB = 060 | 010				/ PG_MAPB = 4
RF_FULL = 2
RF_ANIM = 010

	.text
/ uint8_t map_rd(uint16_t a)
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
	jmp	_render_mapwr

/ void fetch(void): адреса строк DL_Game -> lms (до переключений: DL_Game в PG_GAME),
/ видимые строки карты -> want
_fetch:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	mov	$DLG+1, r0
	mov	$_lms, r1
	mov	$030, r2
1:	movb	(r0)+, (r1)+
	movb	(r0)+, (r1)+
	inc	r0
	sob	r2, 1b
	mov	$_lms, r1
	mov	$_want, r3
	mov	$030, r4
2:	mov	(r1)+, r0
	mov	$06, @$0177130
	cmp	r0, $0100000
	bhis	3f
	mov	$PCA, @$0177130
	add	$060000, r0
	br	4f
3:	mov	$PCB, @$0177130
	add	$020000, r0
4:	mov	$0, @$0177130
	mov	$6, r2
5:	.rept	010
	movb	(r0)+, (r3)+
	.endr
	sob	r2, 5b
	sob	r4, 2b
	mov	$06, @$0177130
	mov	_cur_code, @$0177130
	mov	$0, @$0177130
	bisb	$RF_FULL|RF_ANIM, _rflags
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc
