/ Начало оверлея HI (0120000): таблица входов для ядра — порядок как в struct hi_ops (hi.h)
	.text
	.globl _hi_init, _game_start, _game_vbi, _game_main, _game_dli, _rprep, _tiksp
	.word	_hi_init, hstart, hvbi, hmain, hdli, hrprep

/ Входы — на своём стеке в сегменте 7 (ОЗУ СМК; стек ядра в ОЗУ БК медленнее), как tframe в
/ TI: sp ядра — в tiksp (под ним кадровое прерывание делает TI->present). Сегмент 7 страниц
/ карты свободен: прерывание внутри map_rd/map_wr кладёт PC/PSW туда же, откуда их снимет RTI
HSTK = 0177000				/ стек 0176400..0176777, под ним zp (kasm.s)
hstart:	mov	$_game_start, r0
	br	hcall
hvbi:	mov	$_game_vbi, r0
	br	hcall
hmain:	mov	$_game_main, r0
	br	hcall
hdli:	mov	$_game_dli, r0
	br	hcall
hrprep:	mov	$_rprep, r0
hcall:	mov	2(sp), r1		/ аргумент (rprep)
	mov	sp, _tiksp
	mov	$HSTK, sp
	mov	r1, -(sp)
	jsr	pc, (r0)
	mov	_tiksp, sp
	rts	pc

/ Функции ядра, включающие страницы (не из защищённого кода kasm.s), — со стека ядра;
/ TI->frame внутри них может сменить tiksp
	.globl	_k_load_overlay, _k_level_screen, _k_victory_screen
	.globl	_load_overlay, _level_screen, _victory_screen
_k_load_overlay:
	mov	$_load_overlay, r0
	br	kcall
_k_level_screen:
	mov	$_level_screen, r0
	br	kcall
_k_victory_screen:
	mov	$_victory_screen, r0
kcall:	mov	2(sp), r1
	mov	sp, ksav
	mov	_tiksp, sp
	mov	_tiksp, -(sp)
	mov	r1, -(sp)
	jsr	pc, (r0)
	tst	(sp)+
	mov	(sp)+, _tiksp
	mov	ksav, sp
	rts	pc

/ void hi_init(void): обнулить bss оверлея
	.globl ___hi_bss_start, ___hi_bss_end, _rhook, _render_mapwr, _imgw, _img_w
_hi_init:
	mov	$_render_mapwr, _rhook	/ map_wr ядра дописывает клетку в want, dirty, amask оверлеем
	mov	$_img_w, _imgw		/ rd, wr ядра — по таблице оверлея
	mov	$___hi_bss_start, r0
1:	cmp	r0, $___hi_bss_end
	bhis	2f
	clr	(r0)+
	br	1b
2:	rts	pc

	.bss
ksav:	.=.+2
