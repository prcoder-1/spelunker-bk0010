/*
 * Эталон для стенда (прежняя попиксельная модель). Программная модель столкновений GTIA для тех регистров, что читает игра:
 * P1PF, P1PL (с P2/P3), M1PF, M2PF, M3PF, M2PL, M3PL (с P0/P1).
 * Строки 8..192 (игровое поле), такт цвета cc: точка поля p = cc - 32 (HSCROL = 0).
 */
#include "atari.h"

static uint8_t row_line;
void collide_ref(void);   /* строка глифа для текущей строки развёртки */
#ifdef HOST
static uint16_t row_lms;   /* адрес строки карты */
#define PFB(p) map_rd((uint16_t)(row_lms + (p)))
#else
#include "plat.h"
static const uint8_t *row_ptr;   /* строка видимой карты want[] (= строка DL) */
#define PFB(p) row_ptr[p]
#endif

/* строка развёртки s: строка DL и строка глифа */
static void pf_row(uint8_t s)
{
    uint8_t v = (uint8_t)(s - 8 + vscrol);
    row_line = v & 7;
#ifdef HOST
    uint8_t i3 = (uint8_t)(v >> 3), i2 = (uint8_t)(i3 << 1);
    OPAQUE(i2);
    uint8_t i = (uint8_t)(i3 + i2 + 1);
    row_lms = (uint16_t)(DLG(i) | (DLG(i + 1) << 8));
#else
    static const uint16_t row48[24] = { 0, 48, 96, 144, 192, 240, 288, 336, 384, 432, 480, 528, 576, 624, 672, 720, 768, 816, 864, 912, 960, 1008, 1056, 1104 };   /* не сдвигами: __mulhi3 */
    row_ptr = want + row48[v >> 3];
#endif
}

/* маска PF-цветов (бит 0 — PF0 ... бит 3 — PF3) под точками bits (бит 7 — левая) с такта cc */
static uint8_t pf_under(uint8_t bits, uint8_t cc, uint8_t w)
{
    uint8_t m = 0;
    for (uint8_t k = 0; k < w; ++k, ++cc, bits = (uint8_t)(bits << 1))
    {
        if ((bits & 0x80) == 0) continue;
        if (cc < 32 || cc >= 224) continue;
        uint8_t p = (uint8_t)(cc - 32);
        uint8_t c = PFB(p >> 2);
        uint8_t g = cs[((c & 0x7F) << 3) + row_line];
        uint8_t px;
        switch (p & 3)
        {
        case 0: px = g >> 6; break;
        case 1: px = (g >> 4) & 3; break;
        case 2: px = (g >> 2) & 3; break;
        default: px = g & 3; break;
        }
        if (px == 0) continue;
        if (px == 3 && (c & 0x80)) px = 4;
        static const uint8_t pfbit[5] = { 0, 1, 2, 4, 8 };
        m |= pfbit[px];
    }
    return m;
}

/* пересекаются ли a (с такта ca) и b (с такта cb), оба по 8 точек */
static uint8_t overlap8(uint8_t a, uint8_t ca, uint8_t b, uint8_t cb)
{
    if (a == 0 || b == 0) return 0;
    if (ca <= cb)
    {
        uint8_t d = (uint8_t)(cb - ca);
        if (d >= 8) return 0;
        return (uint8_t)(a & (uint8_t)(b >> d));
    }
    uint8_t d = (uint8_t)(ca - cb);
    if (d >= 8) return 0;
    return (uint8_t)(b & (uint8_t)(a >> d));
}

void collide_ref(void)
{
    uint8_t s0 = 8, s1 = 192;
    if (s0 < 8) s0 = 8;
    if (s1 > 192) s1 = 192;
    for (uint16_t s = s0; s <= s1; ++s)
    {
        uint8_t p1 = PM1(s);
        uint8_t mm = PMM(s);
        uint8_t m1 = (uint8_t)((mm << 4) & 0xC0);
        uint8_t m2 = (uint8_t)((mm << 2) & 0xC0);
        uint8_t m3 = (uint8_t)(mm & 0xC0);
        if ((p1 | m1 | m2 | m3) == 0) continue;
        pf_row((uint8_t)s);
        if (p1)
        {
            coll[P1PF] |= pf_under(p1, hposp[1], 8);
            if (overlap8(p1, hposp[1], PM2(s), hposp[2])) coll[P1PL] |= 4;
            if (overlap8(p1, hposp[1], PM3(s), hposp[3])) coll[P1PL] |= 8;
            if (overlap8(p1, hposp[1], PM0(s), hposp[0])) coll[P1PL] |= 1;
        }
        if (m1) coll[M1PF] |= pf_under(m1, hposm[1], 2);
        if (m2)
        {
            coll[M2PF] |= pf_under(m2, hposm[2], 2);
            if (overlap8(m2, hposm[2], PM0(s), hposp[0])) coll[M2PL] |= 1;
            if (overlap8(m2, hposm[2], p1, hposp[1])) coll[M2PL] |= 2;
        }
        if (m3)
        {
            coll[M3PF] |= pf_under(m3, hposm[3], 2);
            if (overlap8(m3, hposm[3], PM0(s), hposp[0])) coll[M3PL] |= 1;
            if (overlap8(m3, hposm[3], p1, hposp[1])) coll[M3PL] |= 2;
        }
    }
}
