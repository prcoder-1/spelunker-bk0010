#include "text.h"

extern uint16_t roll, sroll;    /* screen.c */
extern volatile uint8_t rpend;

void glyph_asm(volatile uint8_t *p, uint16_t c, uint16_t notmask); // glyph.s

void vram_clear()
{
    rpend = 0;      /* отложенный рулон — к старому экрану */
    *(volatile uint16_t *)0177664 = 01330;
    roll = sroll = 0;
    for (volatile uint16_t *q = (volatile uint16_t *)MEM_VIDEO; q < (volatile uint16_t *)0100000; ++q) *q = 0;
}

// ~маска цвета словом (m | m << 8 gcc превращает в умножение)
static const uint16_t notmask[4] = { 0177777, 0125252, 052525, 0 };

void text_at(volatile uint8_t *p, const char *s, uint8_t color)
{
    uint16_t m = notmask[color & 3];
    for (; *s; ++s, p += 2) glyph_asm(p, (uint8_t)*s, m);
}
