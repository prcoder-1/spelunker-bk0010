/ Точка входа ядра: стек под 01000, ловушки — отчёт, обнуление bss
	.include "defs.inc"
	.text
	.globl _main, ___main, _start, ___bss_start, ___bss_end
	.globl _vram_clear, _text_at, _is_bk11, _pal_reg, _cur_page, _stop_entry, _stop_restart
_start:
	mtps	$0340
	mov	$01000, sp
	mov	$01330, @$0177664	/ стандартное смещение экрана
	mov	$trap4, @$04		/ ошибка шины и «СТОП»; после загрузки main ставит _stop_entry
	mov	$0340, @$06
	mov	$trap10, @$010		/ резервная команда
	mov	$0340, @$012
	mov	$___bss_start, r0
1:	cmp	r0, $___bss_end
	bhis	2f
	clr	(r0)+
	br	1b
2:	jsr	pc, _main
	halt

___main:
	rts	pc

/ «СТОП» в игре (вектор 4, PSW = 0340): с заставки
_stop_entry:
	mov	$01000, sp
	jmp	_stop_restart

/ ловушка: B — ошибка шины или «СТОП» (вектор 4, до конца загрузки), I — резервная команда (010); PC, PSW и
/ страница СМК — на экран (страница 5); на БК-0010 по клавише — перезапуск
trap10:	movb	$'I, tmsg
	br	1f
trap4:	movb	$'B, tmsg
1:	mov	(sp), tpc
	mov	2(sp), r0
	mov	$01000, sp
	mov	$tmsg+025, r1
	jsr	pc, oct
	mov	tpc, r0
	mov	$tmsg+013, r1
	jsr	pc, oct
	movb	_cur_page, r0
	mov	$tmsg+037, r1
	jsr	pc, oct
	mov	$01330, @$0177664
	tstb	_is_bk11
	beq	2f
	mov	$MEM5, @$0177716	/ окно 040000 — страница 5
	mov	_pal_reg, r0
	bis	$040000, r0		/ страница 5 видна, кадровое прерывание выключено
	mov	r0, @$0177662
2:	jsr	pc, _vram_clear
	mov	$3, -(sp)
	mov	$tmsg, -(sp)
	mov	$054400, -(sp)		/ строка 100
	jsr	pc, _text_at
	tstb	_is_bk11
4:	bne	4b			/ БК-0011М: страницы ДОС заняты — перезапуска нет
	tst	@$0177662
3:	tstb	@$0177660
	bpl	3b
	tst	@$0177662
	mov	$0, @$0177130		/ закрыть прерванную тройку СМК
	jmp	_start

/ r0 — 6 восьмеричных цифр перед адресом r1
oct:	mov	$6, r2
1:	movb	r0, -(r1)
	bicb	$0370, (r1)
	bisb	$060, (r1)
	clc
	ror	r0
	asr	r0
	asr	r0
	sob	r2, 1b
	rts	pc

	.data
tmsg:	.ascii	"B PC=000000 PS=000000 PG=000000"
	.byte	0
	.bss
tpc:	.=.+2
