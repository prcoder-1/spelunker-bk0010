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
uint16_t pal_reg;
uint16_t lms[24];               /* адреса строк карты для want */
uint8_t dirty[24 * 6] __attribute__((aligned(2)));   /* клетки к перерисовке, бит на клетку */
uint8_t amask[24 * 6] __attribute__((aligned(2)));   /* клетки, где может стоять анимированный символ */
uint8_t avis[16] __attribute__((aligned(2)));        /* анимированные символы на экране (бит на символ) */
uint8_t crows[128 * 4] __attribute__((aligned(2)));  /* строки want с анимированным символом (24 разряда на символ, с избытком) */
uint16_t roll;                  /* рулон 0177664 относительно 0330 (вертикальная прокрутка в TI) */
uint16_t sroll;                 /* рулон, при котором нарисована строка состояния (TI->present) */
volatile uint8_t vcnt;          /* кадровые прерывания (БК-0011М, kasm.s) */
volatile uint8_t rpend;         /* рулон ждёт кадрового прерывания (TI->present) */
uint8_t rpost;                  /* TI: рулон отложен — rpend после вывода */
volatile uint8_t tisafe;        /* TI сейчас не мешает TI->present из прерывания */
uint16_t tiksp;                 /* стек ядра при входе в TI */
uint8_t drow[24], arow[24];     /* в строке есть биты dirty / amask */
uint8_t stat_part;              /* какая часть stat_txt обновлена: строка 0..3, 4 — вся */
uint8_t rflags;                 /* RF_* */
uint8_t stat_txt[168];          /* строка состояния: D08E7 (3x48) и D0977 (24) */

void render_invalidate(void)
{
    rflags |= RF_FETCH | RF_FULL | RF_STATUS | RF_CHARS | RF_ANIM;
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
    if (rpost)
    {
        rpost = 0;
        rpend = 1;
    }
}
