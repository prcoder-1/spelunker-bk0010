/*
 * pf_hit на ассемблере (pfhit.s) против Си-образца из coll.c — на самой БК.
 * Случайные глифы, поле, P/M, флаги символов, окна, спрайты и виды поля; сравниваются
 * ответ и побочные эффекты (cflags, csd_coll). make -C test bkpf, в эмуляторе (bk10):
 * bk_load bkpf.bin — прогон кончается на HALT, итог — pft[] (адрес: nm bkpf.out).
 */
#define PFTEST
#include "../coll.c"

uint8_t zk[0x39], pm[0x500], cs[0x400], csd_coll[16], csd_draw[16], coll[16], hposp[4], hposm[4], vscrol;
uint8_t want[24 * 48 + 2 + 2 * 48];
uint8_t *wantp = want;
uint8_t wgen, pmgen[2];
/* для crt0 игры (ловушки) */
uint8_t is_bk11, cur_page;
uint16_t pal_reg;
void stop_restart(void) { for (;;); }
void vram_clear(void) {}
void text_at(uint16_t a, const char *s, uint8_t c) { (void)a; (void)s; (void)c; }

#define CKT ((uint8_t *)070000)   /* CK, CB pfhit.s: сборка теста ставит их в ОЗУ экрана */
#define CBT ((uint8_t *)070200)

constexpr uint16_t NTRY = 12000;
/* прогонов, совпало, ответов «да», расхождений, номер первого расхождения, вид окна (0 — пусто) */
volatile uint16_t pft[6];

static uint16_t rs = 0xACE1;
static uint8_t rnd(void)
{
    rs ^= (uint16_t)(rs << 7);
    rs ^= (uint16_t)(rs >> 9);
    rs ^= (uint16_t)(rs << 8);
    return (uint8_t)rs;
}

static void fill(uint8_t *p, uint16_t n, uint16_t lim, uint8_t sparse)
{
    for (; n; --n)
    {
        uint16_t k = (uint16_t)((rnd() | (rnd() << 8)) & 2047);
        if (k >= lim) k = (uint16_t)(k - lim);   /* lim — 1024..2047 */
        uint8_t v = rnd();
        if (sparse & 1) v &= rnd();
        if (sparse & 2) v &= rnd();
        p[k] = v;
    }
}

static const uint8_t shs[4] = { 0, 2, 4, 1 };

int main(void)
{
    static uint8_t c0[128], d0[16], c1[128], d1[16];
    coll_init();
    for (uint8_t c = 0; c < 128; ++c)
    {
        CKT[c] = (uint8_t)(c >> 3);
        CBT[c] = (uint8_t)(1 << (c & 7));
    }
    fill(want, 4096, sizeof want, 0);
    for (uint16_t t = 0; t < NTRY; ++t)
    {
        if ((t & 1023) == 0)   /* плотность глифов и P/M: от сплошных до почти пустых */
        {
            uint8_t m = (uint8_t)(t >> 10);
            for (uint16_t k = 0; k < sizeof cs; ++k)
            {
                uint8_t v = rnd();
                if (m & 1) v &= rnd();
                if (m & 2) v &= (uint8_t)(rnd() & rnd());
                if ((m & 4) && (rnd() & 3)) v = 0;
                cs[k] = v;
            }
            for (uint16_t k = 0; k < sizeof pm; ++k)
            {
                uint8_t v = rnd();
                if (m & 2) v &= rnd();
                if ((m & 8) && (rnd() & 1)) v = 0;
                pm[k] = v;
            }
        }
        fill(cs, 24, sizeof cs, (uint8_t)(rnd() & 1));
        fill(want, 24, sizeof want, 0);
        fill(pm, 24, sizeof pm, (uint8_t)(rnd() & 3));
        for (uint8_t c = 0; c < 128; ++c)
        {
            uint8_t f = glyph_flags(cs + (c << 3));
            if ((rnd() & 7) == 0) f = (uint8_t)(rnd() & 0x70);   /* устаревшие флаги — как есть */
            cflags[c] = f;
        }
        for (uint8_t k = 0; k < 16; ++k) csd_coll[k] = (uint8_t)(rnd() & rnd() & rnd());
        vscrol = (uint8_t)(rnd() & 7);
        uint8_t kind;
        do kind = (uint8_t)(rnd() & 3);
        while (kind == 3);
        struct spd d;
        uint8_t len, r = rnd();
        if (r & 1)   /* игрок: sh не действует при mask $FF */
        {
            d.src = pm + 0x100 + ((uint16_t)(r & 6) << 7);
            d.sh = (uint8_t)(rnd() & 6);
            d.mask = 0xFF;
            len = 25;
        }
        else
        {
            d.src = pm;
            d.sh = shs[(r >> 1) & 3];
            d.mask = 0xC0;
            if ((r & 0x18) == 0) d.mask = (uint8_t)(rnd() & 0xC0);   /* у ракет — только $C0 и её части (pfhit.s) */
            len = 12;
        }
        if ((r & 0xE0) == 0)   /* короче; ракета — до 12 строк (rbuf pfhit.s, окно collide) */
        {
            len = (uint8_t)(1 + (rnd() & 31));
            if (len > 12 && d.mask != 0xFF) len = 12;
        }
        d.h = rnd();
        struct win w;
        if (win(&w, rnd(), len) == 0)
        {
            ++pft[5];
            continue;
        }
        for (uint8_t c = 0; c < 128; ++c) c0[c] = cflags[c];
        for (uint8_t k = 0; k < 16; ++k) d0[k] = csd_coll[k];
        uint8_t a = pf_hit_c(&d, &w, kind);
        for (uint8_t c = 0; c < 128; ++c)
        {
            c1[c] = cflags[c];
            cflags[c] = c0[c];
        }
        for (uint8_t k = 0; k < 16; ++k)
        {
            d1[k] = csd_coll[k];
            csd_coll[k] = d0[k];
        }
        uint8_t b = pf_hit(&d, &w, kind), bad = 0;
        if (a != b) bad = 1;
        for (uint8_t c = 0; c < 128; ++c)
            if (c1[c] != cflags[c]) bad = 1;
        for (uint8_t k = 0; k < 16; ++k)
            if (d1[k] != csd_coll[k]) bad = 1;
        ++pft[0];
        if (a) ++pft[2];
        if (bad)
        {
            if (pft[3] == 0) pft[4] = t;
            ++pft[3];
        }
        else ++pft[1];
    }
    return 0;
}
