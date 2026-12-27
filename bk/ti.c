/*
 * Оверлей TI. Вывод игрового поля Atari (ANTIC 4, широкое поле 48 символов) на экран БК 256x256:
 * символ ANTIC 4 — ровно байт цветного режима БК (4 точки), строка развёртки s —
 * строка БК s + YOFF, такт цвета cc — точка БК cc (поле — байты 8..55).
 * Перерисовываются только изменившиеся клетки: запись в карту, смена глифа
 * анимированного символа, спрайты; при прокрутке — всё. Вывод клеток — tiasm.s.
 */
#include "plat.h"
#include "tools.h"
#include "ti.h"
#include "coll.h"

#define VRAM ((volatile uint8_t *)040000)

/* цвета БК для пикселей поля: фон, PF0, PF1, PF2, PF3 */
static const uint8_t pfcol[5] = { 0, 2, 1, 3, 1 };
/* цвета спрайтов: P0, P1, P0+P1, P2, P2 вагонетки, P3 */
enum { SP_P0 = 3, SP_P1 = 1, SP_P01 = 2, SP_P2 = 3, SP_CART = 2, SP_P3 = 3 };

static const uint8_t fill[4] = { 0, 0125, 0252, 0377 };

/* сегмент 7 страницы TI (tiasm.s): глифы в формате БК по плоскостям, цвета P0+P1, перевод байтов */
#define CS_BK ((uint16_t *)0170000)
#define PPM ((uint8_t *)0174000)
#define PPC ((uint8_t *)0174400)
#define CONV ((uint8_t (*)[256])0175000)   /* байт глифа -> байт БК (обычный, с PF3) */
#define CK ((uint8_t *)0176000)   /* pf_hit: символ -> байт csd_coll */
#define CB ((uint8_t *)0176200)   /* ... и его разряд */

static uint8_t drawn_v;         /* VFINE нарисованного поля */
uint16_t cs_drawn[512];         /* набор символов, каким он переведён в cs_bk */
/* клетки анимированных символов по символам: acell[a_beg[a] .. a_beg[a + 1]), байт dirty | маска << 8 */
static uint16_t a_beg[NANIM + 1];
static uint16_t acell[24 * 48];
uint8_t avis[16] __attribute__((aligned(2)));   /* (словами в tiasm.s) анимированные символы, у которых есть клетки (бит на символ) */
uint8_t nab[16] __attribute__((aligned(2)));    /* не анимированные символы (бит на символ) */
static uint8_t off2row[144];    /* байт dirty -> строка */
uint8_t exp4[16];               /* 4 точки спрайта (старший — левая) -> маска БК */

/* спрайты: 0 — P0+P1, 1 — P2, 2 — P3, 3..5 — M1..M3 */
constexpr uint8_t NSPR = 6;
struct spr
{
    uint8_t y0, y1;             /* строки развёртки с данными (y0 > y1 — пусто) */
    uint8_t h;                  /* HPOS */
    uint8_t j0, j1;             /* столбцы клеток */
    uint8_t pad;
    uint16_t sum;               /* контроль данных */
};
static struct spr sp[NSPR], sp_old[NSPR];

/* спрайты для tiasm.s в порядке наложения (верхний — последний) */
struct sd
{
    uint8_t y0, y1, h, bit, j0, j1;
    uint8_t nfill;              /* ~заливка цветом */
    uint8_t pair;               /* P0+P1: цвета по PPM/PPC */
    const uint8_t *data;        /* байт строки развёртки s — data[s] */
    uint16_t pad;
};
struct sd sdt[NSPR];
uint8_t rspr[24], rjlo[24], rjhi[24];   /* спрайты, задевающие строку поля, и их столбцы */
static uint8_t mdat[3][12];             /* ракеты M1..M3: (PMM << сдвиг) & $C0 по строкам y0..y1 */

void draw_full(uint8_t v);              /* tiasm.s */
void draw_dirty(uint8_t v);
uint8_t glyph_diff(uint8_t *gd);

/* строка состояния: 3 строки ANTIC 4 с D08E7, строка ANTIC 7 с D0977 */
static uint8_t st_have[144 + 24];

/* таблицами: сумму сдвигов gcc сворачивает в __mulhi3 */
static const uint16_t row48[24] = { 0, 48, 96, 144, 192, 240, 288, 336, 384, 432, 480, 528, 576, 624, 672, 720, 768, 816, 864, 912, 960, 1008, 1056, 1104 };
static const uint8_t row6[24] = { 0, 6, 12, 18, 24, 30, 36, 42, 48, 54, 60, 66, 72, 78, 84, 90, 96, 102, 108, 114, 120, 126, 132, 138 };
static inline uint16_t mul48(uint8_t i) { return row48[i]; }

extern uint8_t __hi_bss_start[], __hi_bss_end[];

void ti_init(void)
{
    for (uint8_t *p = __hi_bss_start; p < __hi_bss_end; ++p) *p = 0;
    for (uint16_t v = 0; v < 256; ++v)
    {
        uint8_t a = 0, b = 0;
        for (uint8_t p = 0; p < 4; ++p)
        {
            uint8_t px = (uint8_t)((v >> (6 - 2 * p)) & 3);
            uint8_t px3 = px;
            if (px == 3) px3 = 4;
            a |= (uint8_t)(pfcol[px] << (2 * p));
            b |= (uint8_t)(pfcol[px3] << (2 * p));
        }
        CONV[0][v] = a;
        CONV[1][v] = b;
    }
    for (uint16_t *p = CS_BK; p < CS_BK + 1024; ++p) *p = 0;   /* как cs_drawn: нули */
    for (uint16_t x = 0; x < 256; ++x)   /* (d0 << 4) | d1 */
    {
        uint8_t m = 0, c = 0;
        for (uint8_t q = 0; q < 4; ++q)
        {
            uint8_t b = (uint8_t)(8 >> q), col = 0;
            if (x & (b << 4)) col = SP_P0;
            if (x & b)
            {
                if (col) col = SP_P01;
                else col = SP_P1;
            }
            if (col)
            {
                m |= (uint8_t)(3 << (2 * q));
                c |= (uint8_t)(col << (2 * q));
            }
        }
        PPM[x] = m;
        PPC[x] = c;
    }
    for (uint8_t c = 0; c < 128; ++c)
    {
        CK[c] = (uint8_t)(c >> 3);
        CB[c] = (uint8_t)(1 << (c & 7));
    }
    for (uint8_t m = 0; m < 16; ++m)
    {
        uint8_t e = 0;
        for (uint8_t q = 0; q < 4; ++q)
            if (m & (8 >> q)) e |= (uint8_t)(3 << (2 * q));
        exp4[m] = e;
    }
    for (uint8_t i = 0; i < 24; ++i)
        for (uint8_t k = 0; k < 6; ++k) off2row[row6[i] + k] = i;
    coll_init();
    static const uint8_t bit[8] = { 1, 2, 4, 8, 16, 32, 64, 128 };
    for (uint8_t c = 0; c < 128; ++c)
        if (!isanim[c]) nab[c >> 3] |= bit[c & 7];
}

static inline void mark(uint8_t i, uint8_t j)
{
    static const uint8_t bit[8] = { 1, 2, 4, 8, 16, 32, 64, 128 };
    dirty[(uint8_t)(row6[i] + (j >> 3))] |= bit[j & 7];
    drow[i] = 1;
}

/* amask по всему want (после чтения карты) */
static void find_anim(void)
{
    static const uint8_t bit[8] = { 1, 2, 4, 8, 16, 32, 64, 128 };
    const uint8_t *w = want;
    uint8_t *m = amask;
    for (uint8_t i = 0; i < 24; ++i)
    {
        uint8_t any = 0;
        for (uint8_t k = 6; k; --k)
        {
            uint8_t b = 0;
            for (uint8_t q = 0; q < 8; ++q)
                if (isanim[*w++ & 0x7F]) b |= bit[q];
            *m++ = b;
            any |= b;
        }
        arow[i] = any;
        OPAQUE(w);
        OPAQUE(m);
    }
}

/* ------------------------------------------------------------------ спрайты */
/* окно поиска данных спрайта: строки P/M top..top+len-1 в a (и b, если есть) */
struct scan                     /* параметры и итог spr_lines (tiasm.s) */
{
    const uint8_t *a, *b;       /* строка s; b — P1 к P0 (тогда mask = $FF) */
    uint16_t len, nmask, s, sum;/* nmask = ~mask | $FF00 */
    uint8_t y0, y1;             /* первая и последняя непустая строка (y0 > y1 — нет) */
};
struct scan scn;
void spr_lines(void);

static void spr_scan(uint8_t n, uint8_t top, uint8_t len, uint8_t h, uint8_t w,
                     const uint8_t *a, const uint8_t *b, uint8_t mask)
{
    struct spr *p = &sp[n];
    uint8_t s = top;
    if (s < 8)
    {
        uint8_t k = (uint8_t)(8 - s);
        if (k >= len) len = 0;
        else len = (uint8_t)(len - k);
        s = 8;
    }
    if (s >= 193) len = 0;
    else if ((uint16_t)s + len > 193) len = (uint8_t)(193 - s);
    scn.a = a + s;
    scn.b = 0;
    if (b) scn.b = b + s;
    scn.len = len;
    scn.nmask = (uint16_t)(0xFF00 | (uint8_t)~mask);
    scn.s = s;
    scn.sum = h;
    scn.y0 = 1;
    scn.y1 = 0;
    spr_lines();
    uint8_t y0 = scn.y0, y1 = scn.y1;
    uint16_t sum = scn.sum;
    p->y0 = y0;
    p->y1 = y1;
    p->h = h;
    p->sum = (uint16_t)(sum + y0 + ((uint16_t)y1 << 8));
    int16_t c0 = (int16_t)h - 32, c1 = (int16_t)h + w - 1 - 32;
    if (c0 < 0) c0 = 0;
    if (c1 > 191) c1 = 191;
    p->j0 = (uint8_t)(c0 >> 2);
    p->j1 = (uint8_t)(c1 >> 2);
    if (c1 < 0 || c0 > 191)   /* за краем поля */
    {
        p->y0 = 1;
        p->y1 = 0;
    }
}

/* клетки, покрытые спрайтом (по строкам поля с учётом VFINE) */
static void mark_spr(const struct spr *p, uint8_t v)
{
    if (p->y0 > p->y1) return;
    uint8_t i0 = (uint8_t)((p->y0 - 8 + v) >> 3), i1 = (uint8_t)((p->y1 - 8 + v) >> 3);
    for (uint8_t i = i0; i <= i1; ++i)
        for (uint8_t j = p->j0; j <= p->j1; ++j) mark(i, j);
}

/* sdt и строки поля со спрайтами (как mark_spr) */
static void spr_prep(uint8_t v)
{
    static const uint8_t ord[NSPR] = { 5, 2, 4, 1, 3, 0 };   /* M3, P3, M2, P2, M1, P0+P1 */
    static const uint8_t bit[NSPR] = { 1, 2, 4, 8, 16, 32 };
    for (uint8_t i = 0; i < 24; ++i)
    {
        rspr[i] = 0;
        rjlo[i] = 0xFF;
        rjhi[i] = 0;
    }
    for (uint8_t k = 0; k < NSPR; ++k)
    {
        uint8_t n = ord[k];
        const struct spr *p = &sp[n];
        struct sd *e = &sdt[k];
        e->y0 = p->y0;
        e->y1 = p->y1;
        e->h = p->h;
        e->j0 = p->j0;
        e->j1 = p->j1;
        e->bit = bit[n];
        e->pair = 0;
        e->nfill = 0;               /* цвет 3 */
        switch (n)
        {
        case 0: e->data = pm + 0x100; e->pair = 1; break;
        case 1:
            e->data = pm + 0x300;
            if (colpm[2] == 0x44) e->nfill = (uint8_t)~0252;   /* вагонетка: SP_CART */
            break;
        case 2: e->data = pm + 0x400; break;
        default:
        {
            static uint8_t *const mrow[3] = { mdat[0], mdat[1], mdat[2] };   /* mdat[n - 3] — через __mulhi3 */
            uint8_t *m = mrow[n - 3];
            uint8_t sh = (uint8_t)((5 - n) << 1);   /* M1 — 4, M2 — 2, M3 — 0 */
            if (n == 3) e->nfill = (uint8_t)~0125;  /* SP_P1 */
            e->data = (const uint8_t *)((uint16_t)m - p->y0);
            if (p->y0 <= p->y1)
                for (uint8_t s = p->y0; s <= p->y1; ++s) *m++ = (uint8_t)((PMM(s) << sh) & 0xC0);
        }
        }
        if (p->y0 > p->y1) continue;
        uint8_t i0 = (uint8_t)((p->y0 - 8 + v) >> 3), i1 = (uint8_t)((p->y1 - 8 + v) >> 3);
        for (uint8_t i = i0; i <= i1; ++i)
        {
            rspr[i] |= e->bit;
            if (p->j0 < rjlo[i]) rjlo[i] = p->j0;
            if (p->j1 > rjhi[i]) rjhi[i] = p->j1;
        }
    }
}

/* ---------------------------------------------------------- строка состояния */
static void draw_status(void)
{
    const uint8_t *t = stat_txt;
    uint8_t part = stat_part, full = 0;
    if (part == 4) full = 1;
    for (uint8_t row = 0; row < 3; ++row)
    {
        if (!full && part != row)
        {
            t += 48;
            continue;
        }
        volatile uint8_t *base = VRAM + ((uint16_t)(195 + 8 * row + YOFF) << 6) + 8;
        uint8_t *h = st_have + mul48(row);
        for (uint8_t col = 0; col < 48; ++col)
        {
            uint8_t c = *t++;
            if (!full && h[col] == c) continue;
            h[col] = c;
            const uint8_t *g = statfont + ((c & 0x3F) << 3);
            const uint8_t *cv = CONV[c >> 7];
            volatile uint8_t *p = base + col;
            for (uint8_t l = 0; l < 8; ++l, p += 64) *p = cv[g[l]];
        }
        OPAQUE(t);
    }
    if (!full && part != 3)
    {
        rflags &= (uint8_t)~RF_STATUS;
        return;
    }
    for (uint8_t k = 0; k < 24; ++k)
    {
        uint8_t c = *t++;
        if (!full && st_have[144 + k] == c) continue;
        st_have[144 + k] = c;
        const uint8_t *g = statfont + ((c & 0x3F) << 3);
        uint8_t f = fill[pfcol[1 + (c >> 6)]];
        volatile uint8_t *p = VRAM + ((uint16_t)(219 + YOFF) << 6) + 8 + 2 * k;
        for (uint8_t l = 0; l < 8; ++l)
        {
            uint8_t gl = g[l];
            uint8_t lo = (uint8_t)(exp4[gl >> 4] & f), hi = (uint8_t)(exp4[gl & 15] & f);
            p[0] = lo; p[1] = hi; p[64] = lo; p[65] = hi;
            p += 128;
        }
    }
    rflags &= (uint8_t)~RF_STATUS;
}

/* ------------------------------------------------------------------- кадр */
/* клетки изменившихся анимированных символов — в dirty */
__attribute__((noinline)) static void anim_dirty(const uint8_t *gd)
{
    for (uint8_t k = 0; k < 16; ++k)
    {
        uint8_t m = gd[k];
        for (uint8_t c = (uint8_t)(k << 3); m; m >>= 1, ++c)
        {
            if (!(m & 1)) continue;
            uint8_t a = (uint8_t)(isanim[c] - 1);
            const uint16_t *p = acell + a_beg[a], *e = acell + a_beg[a + 1];
            for (; p < e; ++p)
            {
                uint16_t x = *p;
                uint8_t off = (uint8_t)x;
                dirty[off] |= (uint8_t)(x >> 8);
                drow[off2row[off]] = 1;
            }
        }
    }
}

static void alist_pass(uint16_t *pos, uint8_t fill)
{
    for (uint8_t i = 0; i < 24; ++i)
    {
        if (!arow[i]) continue;
        uint8_t off = row6[i];
        const uint8_t *w = want + row48[i];
        for (uint8_t k = 6; k; --k, ++off, w += 8)
        {
            uint8_t bits = amask[off];
            const uint8_t *c = w;
            for (uint8_t b = 1; bits; b = (uint8_t)(b << 1), bits >>= 1, ++c)
            {
                if (!(bits & 1)) continue;
                uint8_t a = isanim[*c & 0x7F];
                if (!a) continue;
                --a;
                if (fill) acell[pos[a]] = (uint16_t)(off | ((uint16_t)b << 8));
                ++pos[a];
            }
        }
    }
}

/* списки клеток по amask (подсчёт, затем раскладка) */
__attribute__((noinline)) static void build_alist(void)
{
    static const uint8_t bit[8] = { 1, 2, 4, 8, 16, 32, 64, 128 };
    uint16_t pos[NANIM];
    for (uint8_t a = 0; a < NANIM; ++a) pos[a] = 0;
    alist_pass(pos, 0);
    uint16_t s = 0;
    for (uint8_t a = 0; a < NANIM; ++a)
    {
        uint16_t n = pos[a];
        a_beg[a] = s;
        pos[a] = s;
        s = (uint16_t)(s + n);
    }
    a_beg[NANIM] = s;
    alist_pass(pos, 1);
    for (uint8_t k = 0; k < 16; ++k) avis[k] = 0;
    for (uint8_t a = 0; a < NANIM; ++a)
        if (a_beg[a + 1] != a_beg[a])
        {
            uint8_t c = anim_chars[a];
            avis[c >> 3] |= bit[c & 7];
        }
}

void ti_frame(uint8_t draw)
{
    uint8_t v = VFINE & 7;

    if (rflags & RF_CHARS)
    {
        rflags &= (uint8_t)~RF_CHARS;
        coll_chars();
    }
    collide();
    if (!draw) return;

    spr_scan(0, (uint8_t)(PY - 2), 25, hposp[0], 8, pm + 0x100, pm + 0x200, 0xFF);
    spr_scan(1, (uint8_t)(P2Y - 2), 22, hposp[2], 8, pm + 0x300, 0, 0xFF);
    spr_scan(2, (uint8_t)(P3Y - 2), 26, hposp[3], 8, pm + 0x400, 0, 0xFF);
    spr_scan(3, (uint8_t)(MYS[1] - 2), 12, hposm[1], 2, pm, 0, 0x0C);
    spr_scan(4, (uint8_t)(MYS[2] - 2), 12, hposm[2], 2, pm, 0, 0x30);
    spr_scan(5, (uint8_t)(MYS[3] - 2), 12, hposm[3], 2, pm, 0, 0xC0);
    spr_prep(v);

    if (rflags & RF_ANIM)
    {
        rflags &= (uint8_t)~RF_ANIM;
        find_anim();
        rflags |= RF_ALIST;
    }
    if (rflags & RF_ALIST)
    {
        rflags &= (uint8_t)~RF_ALIST;
        build_alist();
    }
    if (v != drawn_v) rflags |= RF_FULL;

    uint16_t gdw[8];   /* словами: так пишет glyph_diff */
    uint8_t *gd = (uint8_t *)gdw, anyg = glyph_diff(gd);

    if (rflags & RF_FULL)
    {
        draw_full(v);
        for (uint8_t k = 0; k < 144; ++k) dirty[k] = 0;
        for (uint8_t i = 0; i < 24; ++i) drow[i] = 0;
        for (uint8_t n = 0; n < NSPR; ++n) mark_spr(&sp[n], v);
        drawn_v = v;
        rflags &= (uint8_t)~RF_FULL;
    }
    else
    {
        if (anyg) anim_dirty(gd);
        for (uint8_t n = 0; n < NSPR; ++n)
        {
            struct spr *p = &sp[n], *o = &sp_old[n];
            if (p->sum == o->sum && p->y0 == o->y0 && p->y1 == o->y1 && p->h == o->h) continue;
            mark_spr(o, v);
            mark_spr(p, v);
        }
    }
    draw_dirty(v);
    for (uint8_t n = 0; n < NSPR; ++n) sp_old[n] = sp[n];
    draw_status();
}
