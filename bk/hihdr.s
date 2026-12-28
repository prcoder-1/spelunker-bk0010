/ Начало оверлея HI (0120000): таблица входов для ядра — порядок как в struct hi_ops (hi.h)
	.text
	.globl _hi_init, _game_start, _game_vbi, _game_main, _game_dli, _rprep
	.word	_hi_init, _game_start, _game_vbi, _game_main, _game_dli, _rprep

/ void hi_init(void): обнулить bss оверлея
	.globl ___hi_bss_start, ___hi_bss_end, _rhook, _render_mapwr
_hi_init:
	mov	$_render_mapwr, _rhook	/ map_wr ядра дописывает клетку в want, dirty, amask оверлеем
	mov	$___hi_bss_start, r0
1:	cmp	r0, $___hi_bss_end
	bhis	2f
	clr	(r0)+
	br	1b
2:	rts	pc
