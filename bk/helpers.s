/ Вспомогательные подпрограммы ядра (соглашение gcc: аргументы на стеке, r0/r1 — свободны)

/ void smk_set(uint16_t code): режим и страница СМК-512 (строб, код, снятие строба — только MOV)
	.globl _smk_set, smk_end
	.text
_smk_set:
	mov	2(sp), r0
	mov	$6, @$0177130
	mov	r0, @$0177130
	mov	$0, @$0177130
smk_end:	rts	pc			/ до smk_end кадровое прерывание не трогает страницы (kasm.s)

/ int __mulhi3(int a, int b): младшее слово произведения сдвигами-сложениями
	.globl ___mulhi3
___mulhi3:
	mov	2(sp), r0
	mov	4(sp), r1
	cmp	r1, r0
	blos	1f
	mov	r0, r1
	mov	4(sp), r0
1:	mov	r2, -(sp)
	clr	r2
2:	tst	r1
	beq	4f
	clc
	ror	r1
	bcc	3f
	add	r0, r2
3:	asl	r0
	br	2b
4:	mov	r2, r0
	mov	(sp)+, r2
	rts	pc

/ void *memcpy(void *d, const void *s, size_t n)
	.globl _memcpy
_memcpy:
	mov	2(sp), r0
	mov	4(sp), r1
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r0, r3
	mov	012(sp), r2
	beq	2f
1:	movb	(r1)+, (r3)+
	sob	r2, 1b
2:	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ int __xorhi3(int a, int b)
	.globl ___xorhi3
___xorhi3:
	mov	2(sp), r0
	mov	4(sp), r1
	xor	r1, r0
	rts	pc

/ uint16_t smk_probe(void): код раскладки, в которой запущена программа (060 —
/ Std10, 0160 — SYS, 0140 — Std11, страница 0), или 0, если СМК-512 нет. На
/ живой плате ПЗУ контроллера при включении ставит Std10 на БК-0010 и Std11 на
/ БК-0011М; в SYS оно накрывает и регистры 0177xxx, так что там работать нельзя. Раскладка узнаётся по метке в 0120000:
/ после переключения она видна только в той же раскладке. Страницы 0 и 1 —
/ системные (RAM-BIOS, резидент ДОС): пробные записи — в страницы 2 и 3.
	.globl _smk_probe
	.text
_smk_probe:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mfps	-(sp)
	mtps	$0340
	mov	@$4, -(sp)
	mov	@$6, -(sp)
	mov	sp, r1			/ стек на случай прерывания
	mov	$7f, @$4
	mov	$0340, @$6
	clr	r0
	mov	@$0120000, r2		/ слово в раскладке запуска
	mov	r2, r3
	com	r3			/ метка
	mov	r3, @$0120000
	mov	$6, @$0177130		/ Std10, страница 2
	mov	$064, @$0177130
	mov	$0, @$0177130
	mov	$0125252, @$0120000
	mov	$6, @$0177130		/ Std10, страница 3
	mov	$02064, @$0177130
	mov	$0, @$0177130
	mov	$052525, @$0120000
	mov	$6, @$0177130		/ снова страница 2
	mov	$064, @$0177130
	mov	$0, @$0177130
	cmp	@$0120000, $0125252
	bne	8f			/ страницы не различаются — платы нет
	mov	$6, @$0177130		/ Std10, страница 0?
	mov	$060, @$0177130
	mov	$0, @$0177130
	mov	$060, r0
	cmp	@$0120000, r3
	beq	2f
	mov	$6, @$0177130		/ SYS, страница 0?
	mov	$0160, @$0177130
	mov	$0, @$0177130
	mov	$0160, r0
	cmp	@$0120000, r3
	beq	2f
	mov	$6, @$0177130		/ Std11 (БК-0011М: в 0120000 её собственное ОЗУ)?
	mov	$0140, @$0177130
	mov	$0, @$0177130
	mov	$0140, r0
	cmp	@$0120000, r3
	beq	2f
	mov	$6, @$0177130		/ не нашлась: Std10, страница 0
	mov	$060, @$0177130
	mov	$0, @$0177130
	mov	$060, r0
	br	9f
2:	mov	r2, @$0120000		/ вернуть слово
	br	9f
8:	mov	r2, @$0120000		/ платы нет: слово — на место
	clr	r0
9:	mov	(sp)+, @$6
	mov	(sp)+, @$4
	mtps	(sp)+
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc
7:	mov	r1, sp			/ платы нет: снять кадр прерывания
	clr	r0
	br	9b

