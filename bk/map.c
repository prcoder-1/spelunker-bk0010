/* Память Atari для логики: нулевая страница, P/M, набор символов, карта в страницах СМК. */
#include "plat.h"

/* выравнивание: копируются словами */
uint8_t zk[0x39] __attribute__((aligned(2)));   /* zp $6A..$A2 для TI (atari.h, ZK) */
uint8_t pm[0x500] __attribute__((aligned(2)));
uint8_t cs[0x400] __attribute__((aligned(2)));
uint8_t coll[16] __attribute__((aligned(2)));
uint8_t hposp[4] __attribute__((aligned(2))), hposm[4] __attribute__((aligned(2)));   /* game_dli — словами */
uint8_t colpm[4], vscrol, porta, trig0;
uint8_t pokey[9] __attribute__((aligned(2)));   /* sound_out сверяет словами */
uint8_t restart;
uint8_t cs_gen;
uint8_t pmgen[2];  /* поколения данных P0, P1: растут при каждой записи (pm_copy, wr, стирание) */
uint16_t pmkey[6]; /* pm_copy (hiasm.s): ключ последней записи в P0, P1 */
uint8_t wgen;      /* растёт при каждой смене want (fetch, render_mapwr) */

/* map_rd, map_wr — kasm.s, img_ptr — hiasm.s */
uint8_t map4000;

#ifndef HOST
/* rd, wr — только при видимой странице 2: таблица блоков образа — img_w оверлея HI (ставит hi_init) */
const uint16_t *imgw;
#undef M
#define M(a) (*(uint8_t *)(imgw[((uint16_t)((a) << 2) >> 8) - 0x10] + ((a) & 63)))
#endif

uint8_t rd(uint16_t a)
{
    if (a >= 0x9B00)
    {
        if (a < 0xA000) return pm[a - 0x9B00];
        return 0;               /* ПЗУ ОС: взрыв в $0000 при победе читает $FFFD */
    }
    if (a >= 0x9A00) return 0;
    if (a >= 0x4000) return map_rd(a);
    if (a >= 0x3C00) return cs[a - 0x3C00];
    if (a < 0x100) return zp[a];
    return M(a);
}

uint8_t csd_coll[16] __attribute__((aligned(2))), csd_draw[16] __attribute__((aligned(2)));   /* tiasm.s — словами */

void cs_touch(uint8_t c0, uint8_t n)
{
    static const uint8_t bit[8] = { 1, 2, 4, 8, 16, 32, 64, 128 };
    for (; n; --n, ++c0)
    {
        uint8_t k = (uint8_t)(c0 >> 3), b = bit[c0 & 7];
        csd_coll[k] |= b;
        csd_draw[k] |= b;
    }
}

void wr(uint16_t a, uint8_t v)
{
    if (a >= 0x9B00)
    {
        if (a < 0xA000)
        {
            pm[a - 0x9B00] = v;
            ++pmgen[0];
            ++pmgen[1];
        }
    }
    else if (a >= 0x9A00) return;
    else if (a >= 0x4000) map_wr(a, v);
    else if (a >= 0x3C00)
    {
        cs[a - 0x3C00] = v;
        cs_touch((uint8_t)((a - 0x3C00) >> 3), 1);
        ++cs_gen;
    }
    else if (a < 0x100) zp[a] = v;
    else M(a) = v;
}

void hitclr(void)
{
    uint16_t *p = (uint16_t *)coll;
    for (uint8_t i = 8; i; --i) *p++ = 0;
}

/* страница src -> страница dst: n байт окна с off, через буфер ядра (want) */
static void page_copy(uint8_t src, uint8_t dst, uint16_t off, uint16_t n)
{
    uint16_t c1 = (uint16_t)(060 | page_code[src]), c2 = (uint16_t)(060 | page_code[dst]);
    while (n)
    {
        uint16_t k = n > sizeof want ? (uint16_t)sizeof want : n;
        uint16_t w = (uint16_t)(k >> 1);
        smk_sw(c1);
        const uint16_t *s = (const uint16_t *)(0120000 + off);
        uint16_t *d = (uint16_t *)want;
        for (uint16_t i = w; i; --i) *d++ = *s++;
        smk_sw(c2);
        s = (const uint16_t *)want;
        d = (uint16_t *)(0120000 + off);
        for (uint16_t i = w; i; --i) *d++ = *s++;
        n = (uint16_t)(n - k);
        off = (uint16_t)(off + k);
    }
    smk_sw(cur_code);
}

/* HS_LoadOverlay: исходная карта оверлея n — в рабочие страницы, исходный набор символов */
void load_overlay(uint8_t n)
{
    asm volatile ("mtps $0340" ::: "memory");
    uint8_t a = PG_O0A, b = PG_O0B;
    if (n)
    {
        a = PG_O2A;
        b = PG_O2B;
    }
    page_copy(a, PG_MAPA, 0, 0x4000);
    page_copy(b, PG_MAPB, 0, 0x1A00);
    smk_sw((uint16_t)(060 | page_code[b]));
    const uint16_t *s = (const uint16_t *)(0120000 + 0x1A00);
    uint16_t *d = (uint16_t *)cs;
    for (uint16_t i = 512; i; --i) *d++ = *s++;
    smk_sw(cur_code);
    asm volatile ("mtps _psw_run" ::: "memory");
    ++cs_gen;
    map4000 = (map_rd)(0x4000);
    for (uint8_t i = 0; i < 9; ++i) pokey[i] = 0;
    render_invalidate();
}
