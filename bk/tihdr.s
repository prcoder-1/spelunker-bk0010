/ Начало оверлея TI (0120000): таблица входов — порядок как в struct ti_ops (ti.h)
	.text
	.globl _ti_init, _ti_frame, _ti_present, _tiksp
.ifdef DIAG				/ профиль эмулятора следит за стеком — без своего стека
	.word	_ti_init, _ti_frame, _ti_present
.else
	.word	_ti_init, tframe, _ti_present
.endif

/ ti_frame — на своём стеке в ОЗУ страницы (стек ядра в ОЗУ БК медленнее): из TI не зовётся
/ ничего, что переключает страницу СМК, кроме s7call (kasm.s: свой стек, прерывания закрыты)
tframe:	mov	sp, _tiksp		/ ниже — свободный стек ядра (и для TI->present из прерывания)
	mov	2(sp), r0
	mov	$tstk+0200, sp
	mov	r0, -(sp)
	jsr	pc, _ti_frame
	mov	_tiksp, sp
	rts	pc

	.bss
tstk:	.=.+0200
