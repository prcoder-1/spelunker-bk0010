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
uint16_t r662;                  /* что записано в 0177662 (kasm.s: scr_show, vsync) */
volatile uint8_t vflash;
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
uint16_t tiksp;                 /* стек ядра при входе в TI */
uint16_t acol[120];             /* TI anim_dirty: столбцы анимированных клеток строк */
uint8_t asnap[144] __attribute__((aligned(2)));   /* TI anim_dirty: amask, по которому построены строки acol */
uint16_t stg[0500 / 2];         /* TI stage_dirty: клетки для TI->present (STGN в tiasm.s; больше — не успеть до строки состояния) */
uint8_t stgf;                   /* список stg ждёт TI->present */
uint8_t lb[0200] __attribute__((aligned(2)));   /* TI do_roll: открывшиеся строки поля (до 2) при отложенном рулоне */
uint8_t lbf;                    /* lb ждёт TI->present */
uint16_t lbn, lbd;              /* строк в lb; адрес байта 8 первой на экране */
uint8_t drow[24], arow[24];     /* в строке есть биты dirty / amask */
uint8_t stat_part;              /* какая часть stat_txt обновлена: строка 0..3, 4 — вся */
uint8_t rflags;                 /* RF_* */
uint8_t stat_txt[168];          /* строка состояния: D08E7 (3x48) и D0977 (24) */
uint8_t st_have[168];           /* TI draw_status: что уже нарисовано в строке состояния */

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

/* --------------------------------------- для TI (ti.c track_move): в окне TI нет места */
/* сдвиг окна карты от o к lms: строки на k (новая строка i — старая i + k), столбцы на
   результат (|dx| < 48); 0x7FFF (NOSHIFT в ti.c) — не сдвиг */
int16_t lms_shift(const uint16_t *o, int8_t *pk)
{
    static const int8_t ks[7] = { 0, 1, -1, 2, -2, 3, -3 };
    for (uint8_t t = 0; t < 7; ++t)
    {
        int16_t k = ks[t];
        uint8_t i0 = 0, i1 = 24;
        if (k < 0) i0 = (uint8_t)-k;
        else i1 = (uint8_t)(24 - k);
        const uint16_t *q = o + k;
        int16_t d = (int16_t)(lms[i0] - q[i0]);
        if (d <= -48 || d >= 48) continue;
        uint8_t i = (uint8_t)(i0 + 1);
        for (; i < i1; ++i)
            if ((int16_t)(lms[i] - q[i]) != d) break;
        if (i < i1) continue;
        *pk = (int8_t)k;
        return d;
    }
    return 0x7FFF;
}

static const uint8_t row6[24] = { 0, 6, 12, 18, 24, 30, 36, 42, 48, 54, 60, 66, 72, 78, 84, 90, 96, 102, 108, 114, 120, 126, 132, 138 };

/* m, r — маска (24 строки по 6 байт) и флаги её строк: новая строка i — старая i + k */
void rows_move(uint8_t *m, uint8_t *r, int8_t k)
{
    uint16_t *d = (uint16_t *)m;
    const uint16_t *s;
    const uint8_t *rs;
    uint8_t n;
    if (k > 0)
    {
        s = (const uint16_t *)(m + row6[(uint8_t)k]);
        rs = r + k;
        for (n = (uint8_t)(24 - k); n; --n)
        {
            d[0] = s[0];
            d[1] = s[1];
            d[2] = s[2];
            d += 3;
            s += 3;
            *r++ = *rs++;
            __asm__("" : "+r"(d));      /* без __mulhi3 */
        }
        for (n = (uint8_t)k; n; --n)
        {
            d[0] = 0;
            d[1] = 0;
            d[2] = 0;
            d += 3;
            *r++ = 0;
        }
    }
    else
    {
        d += 72;
        s = d;
        r += 24;
        rs = r;
        for (n = (uint8_t)-k; n; --n)
        {
            s -= 3;
            --rs;
            __asm__("" : "+r"(s));
        }
        for (n = (uint8_t)(24 + k); n; --n)
        {
            d -= 3;
            s -= 3;
            d[0] = s[0];
            d[1] = s[1];
            d[2] = s[2];
            *--r = *--rs;
            __asm__("" : "+r"(d));
        }
        for (n = (uint8_t)-k; n; --n)
        {
            d -= 3;
            d[0] = 0;
            d[1] = 0;
            d[2] = 0;
            *--r = 0;
        }
    }
}

/* a — 24 строки по 5 слов (acol TI): новая строка i — старая i + k; новые не нужны (acnt = 0) */
void acol_move(uint16_t *a, int8_t k)
{
    const uint16_t *s = a;
    if (k > 0)
    {
        for (int8_t i = k; i; --i)
        {
            s += 5;
            __asm__("" : "+r"(s));     /* без __mulhi3 */
        }
        for (uint8_t n = (uint8_t)(24 - k); n; --n, a += 5, s += 5)
        {
            __asm__("" : "+r"(n));
            a[0] = s[0];
            a[1] = s[1];
            a[2] = s[2];
            a[3] = s[3];
            a[4] = s[4];
        }
    }
    else
    {
        a += 120;
        s = a;
        for (int8_t i = k; i; ++i)
        {
            s -= 5;
            __asm__("" : "+r"(s));
        }
        for (uint8_t n = (uint8_t)(24 + k); n; --n)
        {
            __asm__("" : "+r"(n));
            a -= 5;
            s -= 5;
            a[0] = s[0];
            a[1] = s[1];
            a[2] = s[2];
            a[3] = s[3];
            a[4] = s[4];
        }
    }
}

/* анимированные символы (ANIM в tools/mkcoll.py): crows есть только у них */
static const uint8_t anim_ch[37] = { 1, 2, 3, 4, 5, 6, 7, 8, 0x0C, 0x1A, 0x1B, 0x1C, 0x1D, 0x2F, 0x30,
    0x40, 0x41, 0x42, 0x43, 0x44, 0x45, 0x46, 0x47, 0x48, 0x49, 0x4A, 0x4B,
    0x5D, 0x5E, 0x5F, 0x66, 0x75, 0x7B, 0x7C, 0x7D, 0x7E, 0x7F };

/* crows: новая строка i — старая i + k */
void crows_move(int8_t k)
{
    for (uint8_t c = 0; c < sizeof anim_ch; ++c)
    {
        uint16_t *p = (uint16_t *)crows + (anim_ch[c] << 1);
        uint16_t lo = p[0], hi = p[1];      /* строки 0..15, 16..23 */
        if (!(lo | hi)) continue;
        if (k > 0)
            for (int8_t n = k; n; --n)
            {
                lo >>= 1;
                if (hi & 1) lo |= 0x8000;
                hi >>= 1;
            }
        else
            for (int8_t n = k; n; ++n)
            {
                hi <<= 1;
                if (lo & 0x8000) hi |= 1;
                hi &= 0xFF;
                lo <<= 1;
            }
        p[0] = lo;
        p[1] = hi;
    }
}
