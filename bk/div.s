/ Деление 16 бит (соглашение gcc: аргументы на стеке, результат в r0)
	.globl ___divhi3, ___modhi3, ___udivhi3, ___umodhi3
	.text

/ r0 = делимое, r1 = делитель (без знака) -> r2 частное, r3 остаток
udiv:
	clr	r2
	clr	r3
	mov	$020, -(sp)
1:	asl	r0
	rol	r3
	asl	r2
	cmp	r3, r1
	blo	2f
	sub	r1, r3
	inc	r2
2:	dec	(sp)
	bne	1b
	tst	(sp)+
	rts	pc

/ int __divhi3(int a, int b): частное с округлением к нулю
___divhi3:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	clr	r4
	mov	010(sp), r0
	bge	1f
	neg	r0
	inc	r4
1:	mov	012(sp), r1
	bge	2f
	neg	r1
	inc	r4
2:	jsr	pc, udiv
	mov	r2, r0
	ror	r4
	bcc	3f
	neg	r0
3:	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

/ int __modhi3(int a, int b): остаток со знаком делимого
___modhi3:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	r4, -(sp)
	clr	r4
	mov	010(sp), r0
	bge	1f
	neg	r0
	inc	r4
1:	mov	012(sp), r1
	bge	2f
	neg	r1
2:	jsr	pc, udiv
	mov	r3, r0
	ror	r4
	bcc	3f
	neg	r0
3:	mov	(sp)+, r4
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

___udivhi3:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	06(sp), r0
	mov	010(sp), r1
	jsr	pc, udiv
	mov	r2, r0
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc

___umodhi3:
	mov	r2, -(sp)
	mov	r3, -(sp)
	mov	06(sp), r0
	mov	010(sp), r1
	jsr	pc, udiv
	mov	r3, r0
	mov	(sp)+, r3
	mov	(sp)+, r2
	rts	pc
