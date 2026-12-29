/*
 * Программная модель столкновений GTIA — только то, что читает игра ($1147):
 * P1PF&2, P1PL&4 (P2), P1PL&8 (P3), M1PF (любой), M2PF&7, M3PF&7, M2PL&3, M3PL&3.
 * Регистры копятся до HITCLR, поэтому уже взведённый бит не пересчитывается.
 * Строки 8..192 (игровое поле), такт цвета cc: точка поля p = cc - 32 (HSCROL = 0).
 * Спрайты ищутся в окнах вокруг их Y (как в выводе). Поле: сначала по клеткам —
 * есть ли в глифе точки нужного цвета (cflags), и только тогда построчно.
 */
#include "atari.h"
#include "coll.h"
#ifndef HOST
#include "plat.h"
#include "ti.h"
#endif

#if defined(HOST) || defined(PFTEST)
/* символы, глифы которых меняет игра (вывод отслеживает их клетки); тот же список — в tools/mkcoll.py */
const uint8_t anim_chars[NANIM] = {
    1, 2, 3, 4, 5, 6, 7, 8, 0x0C, 0x1A, 0x1B, 0x1C, 0x1D, 0x2F, 0x30,
    0x40, 0x41, 0x42, 0x43, 0x44, 0x45, 0x46, 0x47, 0x48, 0x49, 0x4A, 0x4B,
    0x5D, 0x5E, 0x5F, 0x66, 0x75, 0x7B, 0x7C, 0x7D, 0x7E, 0x7F };
uint8_t isanim[128];

/* точки байта глифа (4 бита, бит 3 — левая): значения 2; 1|2; любые (и 3 — для стенда;
   на БК pf_hit в tiasm.s проверяет t12 | t3 как tany). Старшая тетрада tany — gflag */
uint8_t t2[256], t12[256], tany[256];
static uint8_t t3[256];
/* байт глифа: бит 4 — есть точки 1, бит 5 — 2, бит 6 — 3 */
uint8_t gflag[256];
/* 4 точки байта спрайта в клетке со смещением off = -3..7: bsh[off + 3][байт] */
uint8_t bsh[11][256];

void coll_init(void)
{
    for (uint16_t g = 0; g < 256; ++g)
        for (uint8_t q = 0; q < 4; ++q)
        {
            uint8_t px = (uint8_t)((g >> (6 - 2 * q)) & 3), b = (uint8_t)(8 >> q);
            if (px == 2) t2[g] |= b;
            if (px == 1 || px == 2) t12[g] |= b;
            if (px == 3) t3[g] |= b;
            if (px) tany[g] |= b;
            static const uint8_t pf[4] = { 0, 0x10, 0x20, 0x40 };
            gflag[g] |= pf[px];
            tany[g] |= pf[px];
        }
    for (uint8_t i = 0; i < NANIM; ++i) isanim[anim_chars[i]] = (uint8_t)(i + 1);
    for (uint8_t k = 0; k < 11; ++k)
        for (uint16_t d = 0; d < 256; ++d)
        {
            uint8_t r;
            if (k <= 7) r = (uint8_t)((d >> (7 - k)) & 15);   /* off = k - 3 <= 4: d >> (4 - off) */
            else r = (uint8_t)((d << (k - 7)) & 15);
            bsh[k][d] = r;
        }
}
#else   /* на БК — готовые данные (tools/mkcoll.py, те же формулы) */
#include "gen/colltab.c"
void coll_init(void) {}
#endif
/* символ: бит 4 — есть точки 1, бит 5 — 2, бит 6 — 3 */
uint8_t cflags[128];

#if defined(HOST) || defined(PFTEST)
static uint8_t glyph_flags(const uint8_t *g)
{
    return (uint8_t)(gflag[g[0]] | gflag[g[1]] | gflag[g[2]] | gflag[g[3]] |
                     gflag[g[4]] | gflag[g[5]] | gflag[g[6]] | gflag[g[7]]);
}
#else
uint8_t glyph_fl(const uint8_t *g);   /* pfhit.s: gflag — старшая тетрада tany */
#define glyph_flags glyph_fl
#endif

#if defined(HOST) || defined(PFTEST)
/* флаги символа; изменённый игрой (cs_touch) пересчитывается при первом обращении */
static uint8_t cflag(uint8_t c7)
{
    static const uint8_t bit[8] = { 1, 2, 4, 8, 16, 32, 64, 128 };
    uint8_t k = (uint8_t)(c7 >> 3), b = bit[c7 & 7];
    if (csd_coll[k] & b)
    {
        csd_coll[k] &= (uint8_t)~b;
        cflags[c7] = glyph_flags(cs + (c7 << 3));
    }
    return cflags[c7];
}

#endif

#ifndef HOST
/* pfhit.s: P1PF с памятью прошлого ответа (не менялись место, рулон, want, данные P1, глифы) */
void pf_cchk(void);     /* в начале collide: глифы сменились с прошлого — память не годна */
void pf_csnap(void);    /* в конце: снимок csd_coll */
extern uint8_t c1ok;
#endif

void coll_chars(void)
{
#ifndef HOST
    c1ok = 0;
#endif
    const uint8_t *g = cs;
    for (uint8_t c = 0; c < 128; ++c, g += 8) cflags[c] = glyph_flags(g);
    for (uint8_t k = 0; k < 16; ++k) csd_coll[k] = 0;
}

#if defined(HOST) || defined(PFTEST)
/* символ клетки (i, j) видимого поля */
static uint8_t cell_c(uint8_t i, uint8_t j)
{
#ifdef HOST
    uint8_t k = (uint8_t)(3 * i + 1);
    return map_rd((uint16_t)((DLG(k) | (DLG(k + 1) << 8)) + j));
#else
    static const uint16_t row48[24] = { 0, 48, 96, 144, 192, 240, 288, 336, 384, 432, 480, 528, 576, 624, 672, 720, 768, 816, 864, 912, 960, 1008, 1056, 1104 };   /* не сдвигами: __mulhi3 */
    return want[row48[i] + j];
#endif
}
#endif

/* окно строк спрайта top..top+len-1, обрезанное по полю 8..192; 0 — пусто */
struct win
{
    uint8_t s0, s1;
};
#if defined(HOST) || defined(PFTEST)   /* на БК — pfhit.s (collide, wnd, plh) */
static uint8_t win(struct win *w, uint8_t top, uint8_t len)
{
    int16_t a = (int16_t)top, b = (int16_t)(top + len - 1);
    if (a < 8) a = 8;
    if (b > 192) b = 192;
    if (a > b) return 0;
    w->s0 = (uint8_t)a;
    w->s1 = (uint8_t)b;
    return 1;
}
#endif

enum : uint8_t { K_PF1, K_ANY, K_PF012 };

/* данные спрайта: байт src[s] << sh (ракеты) & mask, точки в разрядах 7.. с такта h
   (раскладку читает tiasm.s: src 0, sh 2, mask 3, h 4) */
struct spd
{
    const uint8_t *src;
    uint8_t sh, mask;
    uint8_t h;
};

/* есть ли точки спрайта в окне w над точками поля вида kind */
#ifdef HOST
#define PF_HIT_C pf_hit
#else
uint8_t pf_hit(const struct spd *d, const struct win *w, uint8_t kind);   /* pfhit.s */
uint8_t pf_hit1(const struct spd *d, const struct win *w);
#define PF_HIT_C pf_hit_c   /* образец для test/bkpf.c */
#endif
#if defined(HOST) || defined(PFTEST)
static uint8_t PF_HIT_C(const struct spd *d, const struct win *w, uint8_t kind)
{
    static const uint8_t need[3] = { 0x20, 0x70, 0x70 };
    uint8_t v = vscrol, h = d->h;
    int16_t c0 = (int16_t)h - 32, c1 = (int16_t)(c0 + 7);
    if ((d->mask & 0x3F) == 0) c1 = (int16_t)(c0 + 1);   /* ракета: 2 точки — столбцы только под ними */
    if (c1 < 0 || c0 > 191) return 0;
    if (c0 < 0) c0 = 0;
    if (c1 > 191) c1 = 191;
    uint8_t j0 = (uint8_t)(c0 >> 2), j1 = (uint8_t)(c1 >> 2);
    uint8_t i0 = (uint8_t)((w->s0 - 8 + v) >> 3), i1 = (uint8_t)((w->s1 - 8 + v) >> 3);
    uint8_t nf = need[kind];
    const uint8_t *tk = t12;
    if (kind == K_PF1) tk = t2;
    if (kind == K_ANY) tk = tany;
    uint8_t sh = d->sh, mask = d->mask;
    for (uint8_t i = i0; i <= i1; ++i)
    {
        uint8_t r0 = (uint8_t)(8 + 8 * i - v), r1 = (uint8_t)(r0 + 7);
        if (i == 0) r0 = 8;   /* строка 0: видны строки глифа v..7 */
        if (r0 < w->s0) r0 = w->s0;
        if (r1 > w->s1) r1 = w->s1;
        for (uint8_t j = j0; j <= j1; ++j)
        {
            uint8_t c = cell_c(i, j), c7 = c & 0x7F;
            uint8_t f = cflag(c7);
            if ((f & nf) == 0) continue;
            uint8_t use3 = 0;
            if (kind == K_PF012 && (c & 0x80) == 0) use3 = 1;
            if (kind == K_PF012 && f == 0x40 && !use3) continue;   /* одни точки PF3 */
            int8_t off = (int8_t)((int16_t)(32 + 4 * j) - h);
            if (off < -3 || off > 7) continue;
            const uint8_t *bt = bsh[off + 3];
            const uint8_t *g = cs + (c7 << 3) + ((uint8_t)(r0 - 8 + v) & 7);
            const uint8_t *ps = d->src + r0;
            uint8_t n = (uint8_t)(r1 - r0 + 1);
            if (mask == 0xFF)   /* игрок (P1PF): байт как есть, только tk */
            {
                for (; n; --n)
                {
                    uint8_t b4 = bt[*ps++], gb = *g++;
                    if (b4 && (tk[gb] & b4)) return 1;
                }
                continue;
            }
            for (; n; --n)
            {
                uint8_t x = *ps++, gb = *g++;
                if (sh == 2) x = (uint8_t)(x << 2);
                else if (sh == 4) x = (uint8_t)(x << 4);
                uint8_t b4 = bt[(uint8_t)(x & mask)];
                if (!b4) continue;
                if (tk[gb] & b4) return 1;
                if (use3 && (t3[gb] & b4)) return 1;
            }
        }
    }
    return 0;
}
#endif

#ifdef HOST
/* пересечение спрайтов a и b в общих строках окон; b — игрок (байт как есть), a — игрок или ракета */
static uint8_t pl_hit(const struct spd *a, const struct win *wa, const struct spd *b, const struct win *wb)
{
    uint8_t ha = a->h, hb = b->h, d, sw = 0;
    if (ha <= hb) d = (uint8_t)(hb - ha);
    else
    {
        d = (uint8_t)(ha - hb);
        sw = 1;     /* b левее: сдвигаются данные a */
    }
    if (d >= 8) return 0;
    uint8_t s0 = wa->s0, s1 = wa->s1;
    if (wb->s0 > s0) s0 = wb->s0;
    if (wb->s1 < s1) s1 = wb->s1;
    if (s0 > s1) return 0;
    const uint8_t *pa = a->src + s0, *pb = b->src + s0;
    uint8_t n = (uint8_t)(s1 - s0 + 1), m = a->mask, sh = a->sh;
    do
    {
        uint8_t x = *pa++, y = *pb++;
        if (y == 0) continue;
        if (sh == 2) x = (uint8_t)(x << 2);
        else if (sh == 4) x = (uint8_t)(x << 4);
        x &= m;
        if (x == 0) continue;
        if (sw)
        {
            uint8_t t = x;
            x = y;
            y = t;
        }
        for (uint8_t k = d; k; --k) y = (uint8_t)(y >> 1);
        if (x & y) return 1;
    } while (--n);
    return 0;
}

void collide(void)
{
    struct win w0, w2, w3, wm;
    struct spd p0 = { pm + 0x100, 0, 0xFF, hposp[0] };
    struct spd p1 = { pm + 0x200, 0, 0xFF, hposp[1] };
    struct spd p2 = { pm + 0x300, 0, 0xFF, hposp[2] };
    struct spd p3 = { pm + 0x400, 0, 0xFF, hposp[3] };
    uint8_t have0 = win(&w0, (uint8_t)(PY - 2), 25);   /* P0 и P1 — по Y игрока */
#ifndef HOST
    pf_cchk();
#endif

    if (have0)
    {
#ifndef HOST
        if ((coll[P1PF] & 2) == 0 && pf_hit1(&p1, &w0)) coll[P1PF] |= 2;
#else
        if ((coll[P1PF] & 2) == 0 && pf_hit(&p1, &w0, K_PF1)) coll[P1PF] |= 2;
#endif
        if ((coll[P1PL] & 4) == 0 && win(&w2, (uint8_t)(P2Y - 2), 22) && pl_hit(&p1, &w0, &p2, &w2))
            coll[P1PL] |= 4;
        if ((coll[P1PL] & 8) == 0 && win(&w3, (uint8_t)(P3Y - 2), 26) && pl_hit(&p1, &w0, &p3, &w3))
            coll[P1PL] |= 8;
    }
    if (coll[M1PF] == 0 && win(&wm, (uint8_t)(MYS[1] - 2), 12))
    {
        struct spd m = { pm, 4, 0xC0, hposm[1] };
        if (pf_hit(&m, &wm, K_ANY)) coll[M1PF] |= 1;
    }
    for (uint8_t n = 2; n <= 3; ++n)
    {
        if (!win(&wm, (uint8_t)(MYS[n] - 2), 12)) continue;
        struct spd m = { pm, 0, 0xC0, hposm[n] };
        uint8_t ipf = M3PF, ipl = M3PL;
        if (n == 2)
        {
            m.sh = 2;
            ipf = M2PF;
            ipl = M2PL;
        }
        if ((coll[ipf] & 7) == 0 && pf_hit(&m, &wm, K_PF012)) coll[ipf] |= 1;
        if (have0)
        {
            if ((coll[ipl] & 1) == 0 && pl_hit(&m, &wm, &p0, &w0)) coll[ipl] |= 1;
            if ((coll[ipl] & 2) == 0 && pl_hit(&m, &wm, &p1, &w0)) coll[ipl] |= 2;
        }
    }
#ifndef HOST
    pf_csnap();
#endif
}
#endif
