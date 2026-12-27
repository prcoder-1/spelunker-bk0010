/*
 * Общая часть вывода (ядро): видимая часть карты want[] по строкам DL_Game, отметки
 * клеток к перерисовке. Сам вывод — в оверлее TI (ti.c, страница PG_TITLE).
 */
#include "plat.h"
#include "ti.h"
#include "hi.h"

uint8_t want[24 * 48 + 2 + 2 * 48] __attribute__((aligned(2)));   /* и буфер page_copy (словами) */
uint8_t *wantp = want + 48;     /* строка 0 видимой карты (fetch: запас 48 байт по краям) */
uint8_t scr6;
uint16_t pal_reg = 040000;
uint16_t lms[24];               /* адреса строк карты для want */
uint8_t dirty[24 * 6] __attribute__((aligned(2)));   /* клетки к перерисовке, бит на клетку */
uint8_t amask[24 * 6] __attribute__((aligned(2)));   /* клетки, где может стоять анимированный символ */
uint8_t avis[16] __attribute__((aligned(2)));        /* анимированные символы на экране (бит на символ) */
uint8_t crows[128 * 4] __attribute__((aligned(2)));  /* строки want с анимированным символом (24 разряда на символ, с избытком) */
uint16_t roll;                  /* рулон 0177664 относительно 0330 (вертикальная прокрутка в TI) */
uint8_t drow[24], arow[24];     /* в строке есть биты dirty / amask */
uint8_t stat_part;              /* какая часть stat_txt обновлена: строка 0..3, 4 — вся */
uint8_t rflags;                 /* RF_* */
uint8_t stat_txt[168];          /* строка состояния: D08E7 (3x48) и D0977 (24) */

/* символы с анимацией глифа (бит на символ): их клетки ищет TI */
static const uint8_t anim_bits[16] = {
    0xFE, 0x11, 0x00, 0x3C, 0x00, 0x80, 0x01, 0x00,
    0xFF, 0x0F, 0x00, 0xE0, 0x40, 0x00, 0x20, 0xF8 };

void render_invalidate(void)
{
    rflags |= RF_FETCH | RF_FULL | RF_STATUS | RF_CHARS | RF_ANIM;
}

void render_mapwr(uint16_t a, uint8_t v)
{
    uint8_t *w = wantp, k6 = 0;   /* строка want и dirty: шагом, иначе i * 48 через __mulhi3 */
    for (uint8_t i = 0; i < 24; ++i, w += 48, k6 = (uint8_t)(k6 + 6))
    {
        OPAQUE(w);
        OPAQUE(k6);
        uint16_t d = (uint16_t)(a - lms[i]);
        if (d < 48)
        {
            static const uint8_t bit[8] = { 1, 2, 4, 8, 16, 32, 64, 128 };
            w[d] = v;
            uint8_t k = (uint8_t)(k6 + (d >> 3)), b = bit[d & 7];
            dirty[k] |= b;
            drow[i] = 1;
            uint8_t c = v & 0x7F;
            if (anim_bits[c >> 3] & bit[c & 7])
            {
                amask[k] |= b;
                arow[i] = 1;
                avis[c >> 3] |= bit[c & 7];
                crows[(uint16_t)(c << 2) + (i >> 3)] |= bit[i & 7];
            }
        }
    }
}

void fetch(void);   /* kasm.s: видимые строки карты -> want */

void render_fetch(void)
{
    if (rflags & RF_FETCH)
    {
        rflags &= (uint8_t)~RF_FETCH;
        fetch();
    }
}

void render_frame(uint8_t draw)
{
    HI->rprep(draw);
    render_fetch();
    page(PG_TITLE);
    TI->frame(draw);
    page(PG_GAME);
}
