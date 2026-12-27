/ Вывод знака шрифтом font2 (font.s) прямо в видеопамять, без EMT
	.globl _glyph_asm, _font2
	.text
/ void glyph_asm(volatile uint8_t *p, uint16_t c, uint16_t notmask)
_glyph_asm:
	mov	r2, -(sp)
	mov	4(sp), r1		/ p
	mov	6(sp), r0		/ код
	bic	$0177400, r0
	cmp	r0, $0300		/ кириллица (оба регистра КОИ-8 — одни глифы)
	blo	2f
	bic	$0177740, r0
	add	$0140, r0		/ 96 + (c & 037)
	br	1f
2:	sub	$040, r0
	blt	3f
	cmp	r0, $0140
	blo	1f
3:	mov	$037, r0		/ '?'
1:	asl	r0			/ *20: (c*4 + c) * 4
	mov	r0, r2
	asl	r0
	asl	r0
	add	r2, r0
	asl	r0
	add	$_font2, r0
	mov	010(sp), r2		/ ~маска цвета
	.rept	012
	mov	(r0)+, (r1)
	bic	r2, (r1)
	add	$0100, r1
	.endr
	mov	(sp)+, r2
	rts	pc
