/ void *memset(void *dst, int c, size_t n): аргументы на стеке, как у любой функции gcc; вызовы
/ появляются и неявно — gcc сворачивает в memset циклы заполнения массива

	.even
	.globl _memset
_memset:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)

	mov	010(sp), r1			/ dst
	mov	012(sp), r0			/ c — значим только младший байт
	mov	014(sp), r2			/ n
	bic	$0177400, r0			/ старший байт байтового аргумента компилятором не гарантирован
	mov	r1, r4				/ сохранить dst: memset возвращает его в r0

	tst	r2
	beq	ms_done

	bit	$1, r1				/ нечётный адрес — дописать байт и выровняться на слово
	beq	ms_words
	movb	r0, (r1)+
	dec	r2
	beq	ms_done

ms_words:
	mov	r2, r3
	asr	r3				/ r3 = число целых слов
	beq	ms_tail
	mov	r0, -(sp)			/ слово из двух одинаковых байт
	swab	r0
	bis	(sp)+, r0			/ r0 = c | (c << 8), младший байт по-прежнему c
ms_word_loop:
	mov	r0, (r1)+
	sob	r3, ms_word_loop

ms_tail:
	bit	$1, r2				/ нечётный остаток — один байт
	beq	ms_done
	movb	r0, (r1)+

ms_done:
	mov	r4, r0				/ возвращаемое значение — исходный dst
	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc
