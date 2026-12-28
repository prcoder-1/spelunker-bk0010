/*
 * Стенд на ПК: логика порта с моделью памяти Atari в массивах.
 * host <кадров> <зерно> <каталог gen> > log.bin
 * На каждый кадр пишет ввод, столкновения и снимок состояния — ref.py
 * повторяет те же кадры на эмуляторе 6502 и сравнивает.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "atari.h"
#include "coll.h"
void collide_ref(void);

uint8_t zp[256], pm[0x500], cs[0x400], pmgen[2], pmchg;
uint8_t coll[16], hposp[4], hposm[4], colpm[4], vscrol, pokey[10], porta, trig0;
uint8_t restart;
static uint8_t map[0x5A00];
static uint8_t ovl[3][0x5A00];
static uint16_t rnd = 1;

uint8_t random8(void)
{
    rnd ^= (uint16_t)(rnd << 7);
    rnd ^= (uint16_t)(rnd >> 9);
    rnd ^= (uint16_t)(rnd << 8);
    return (uint8_t)rnd;
}

uint8_t map_rd(uint16_t a)
{
    if (a < 0x4000 || a >= 0x9A00) { fprintf(stderr, "map_rd %04X\n", a); abort(); }
    return map[a - 0x4000];
}

void map_wr(uint16_t a, uint8_t v)
{
    if (a < 0x4000 || a >= 0x9A00) { fprintf(stderr, "map_wr %04X\n", a); exit(2); }
    map[a - 0x4000] = v;
}

uint8_t bkmem[65536];

static uint8_t *img_p(uint16_t a)
{
    unsigned b = (a >> 6) - 0x10;
    if (a < 0x400 || a >= 0x3C00 || img_at[b] == 0 || (a & 63) < img_lo[b] || (a & 63) > img_hi[b])
    {
        fprintf(stderr, "img %04X\n", a);
        abort();
    }
    return &M(a);
}

const uint8_t *img_ptr(uint16_t a)
{
    return img_p(a);
}

uint8_t rd(uint16_t a)
{
    if (a >= 0x9B00 && a < 0xA000) return pm[a - 0x9B00];
    if (a >= 0x9A00) return 0;     /* ПЗУ ОС: взрыв в $0000 при победе читает $FFFD */
    if (a >= 0x4000) return map_rd(a);
    if (a >= 0x3C00) return cs[a - 0x3C00];
    if (a < 0x100) return zp[a];
    return *img_p(a);
}

uint8_t csd_coll[16], csd_draw[16];
static uint8_t csd_check[16];   /* стенд: отмеченные за кадр */

void cs_touch(uint8_t c0, uint8_t n)
{
    static const uint8_t bit[8] = { 1, 2, 4, 8, 16, 32, 64, 128 };
    for (; n; --n, ++c0)
    {
        uint8_t k = (uint8_t)(c0 >> 3), b = bit[c0 & 7];
        csd_coll[k] |= b;
        csd_draw[k] |= b;
        csd_check[k] |= b;
    }
}

void wr(uint16_t a, uint8_t v)
{
    if (a >= 0x9B00 && a < 0xA000)
    {
        pm[a - 0x9B00] = v;
        pmchg = PMC_ALL;
    }
    else if (a >= 0x9A00) return;
    else if (a >= 0x4000) map_wr(a, v);
    else if (a >= 0x3C00)
    {
        cs[a - 0x3C00] = v;
        cs_touch((uint8_t)((a - 0x3C00) >> 3), 1);
    }
    else if (a < 0x100) zp[a] = v;
    else *img_p(a) = v;
}

void hitclr(void) { memset(coll, 0, sizeof coll); }

void load_overlay(uint8_t n)
{
    memcpy(map, ovl[n], sizeof map);
    memcpy(cs, charset0, sizeof cs);
    memset(pokey, 0, sizeof pokey);
    coll_chars();
    memset(csd_check, 0xFF, sizeof csd_check);
}

void level_screen(uint8_t wait) { (void)wait; }
void victory_screen(void) {}

static void load(const char *dir, const char *name, uint8_t *p, size_t n)
{
    char path[512];
    snprintf(path, sizeof path, "%s/%s", dir, name);
    FILE *f = fopen(path, "rb");
    if (!f) { fprintf(stderr, "нет %s\n", path); exit(2); }
    uint8_t hdr[4];
    if (fread(hdr, 1, 4, f) != 4) { fprintf(stderr, "мал %s\n", path); exit(2); }
    size_t got = fread(p, 1, n ? n : 0x10000, f);
    if (n && got != n) { fprintf(stderr, "мал %s\n", path); exit(2); }
    fclose(f);
}

/* сценарий ввода: направление держится случайное время, иногда кнопка и клавиши */
static uint32_t in_seed;
static unsigned in_rand(void) { in_seed = in_seed * 1103515245u + 12345u; return (in_seed >> 16) & 0x7FFF; }
static int hold;
static uint8_t cur_joy = 0x0F, cur_trig = 1;

static uint8_t script(void)
{
    uint8_t key = 0;
    if (--hold <= 0)
    {
        hold = 5 + (int)(in_rand() % 60);
        static const uint8_t dirs[] = { 0x0F, 0x0B, 0x07, 0x0E, 0x0D, 0x0F, 0x0B, 0x07, 0x0A, 0x06 };
        cur_joy = dirs[in_rand() % sizeof dirs];
    }
    cur_trig = (in_rand() % 23) ? 1 : 0;
    if (cur_trig == 0 && (in_rand() & 1)) cur_trig = 0;
    unsigned r = in_rand() % 150;
    if (r == 0) key = 0x3A;
    else if (r == 1) key = 0x38;
    else if (r == 2) key = 0x21;
    else if (r == 3 && in_rand() % 8 == 0) key = 0x1C;
    porta = (uint8_t)(0xF0 | cur_joy);
    trig0 = cur_trig;
    return key;
}

/* ---------------------------------------------------------------- телепорты */
static uint8_t pokes[64][3];
static int npokes;

static void poke(uint16_t a, uint8_t v)
{
    pokes[npokes][0] = (uint8_t)a;
    pokes[npokes][1] = (uint8_t)(a >> 8);
    pokes[npokes][2] = v;
    ++npokes;
    if (a == 0xD405) vscrol = v;
    else if (a == 0xFFFF)   /* стереть P/M: иначе старые копии спрайтов */
    {
        memset(pm, 0, sizeof pm);
        pmchg = PMC_ALL;
    }
    else wr(a, v);
}

/* игрок так, чтобы probe(PY, PX) попала в клетку (r, col) */
static void teleport(int r, int col)
{
    int srow = r - 12;
    if (srow < 0) srow = 0;
    if (srow > 0xBF) srow = 0xBF;
    int half = col >= 60;
    int scol = half ? 0x3C : 0x13;
    int px = 32 + (col - scol) * 4 - 4;
    int py = (r - srow) * 8 - 8;
    if (px < 0x30 || px > 0xC8 || py < 0x48 || py > 0x80) return;
    poke(0xFFFF, 0);
    poke(0x72, (uint8_t)srow);
    poke(0x73, (uint8_t)scol);
    poke(0x74, (uint8_t)half);
    poke(0x75, 0);
    poke(0xD405, 0);
    poke(0x66, (uint8_t)px);
    poke(0x6A, (uint8_t)py);
    poke(0x6B, (uint8_t)py);
    poke(0x87, (uint8_t)half);
}

static uint8_t cell(int r, int col) { return map_rd((uint16_t)(rowtab[r] + col)); }

static void random_teleport(void)
{
    static const uint8_t pass[] = {
        0x56, 0x68, 0x7F, 0x57, 0x74, 0x7B, 0x7C, 0x7D, 0x7E, 0x65, 0x6B, 0x26, 0x60, 0x67,
        0x69, 0x75, 0x66, 0x5F, 0xDC, 0x5B, 0x55, 0x0C, 0x2F, 0x30, 0x50, 0x51, 0x52, 0x54 };
    for (int tries = 0; tries < 2000; ++tries)
    {
        int r = 14 + (int)(in_rand() % 190), col = 8 + (int)(in_rand() % 88);
        if (cell(r, col) || cell(r - 1, col) || cell(r - 2, col)) continue;
        uint8_t f = cell(r + 1, col) & 0x7F;
        if (f == 0) continue;
        int ok = 1;
        for (unsigned i = 0; i < sizeof pass; ++i) if (f == pass[i]) ok = 0;
        if (!ok) continue;
        teleport(r + 1, col);
        if (npokes) return;
    }
}

/* к выходу уровня ($32D2) или к сокровищу ($2DB3) */
static void exit_teleport(void)
{
    uint16_t t;
    uint8_t x = LEVEL;
    if (x >= 12 || (in_rand() & 3) == 0) t = 0x82A4;
    else t = (uint16_t)((M(0x3402 + x) + 2) | (M(0x3403 + x) << 8));
    for (int r = 0; r < 215; ++r)
        if (rowtab[r] <= t && t < rowtab[r] + 0x68)
        {
            teleport(r, t - rowtab[r]);
            return;
        }
}

static void addr_teleport(uint16_t t)
{
    for (int r = 0; r < 215; ++r)
        if (rowtab[r] <= t && t < rowtab[r] + 0x68)
        {
            teleport(r, t - rowtab[r]);
            return;
        }
}

/* голова игрока (probe(PY-5, PX+3)) — в клетку t */
static void head_teleport(uint16_t t)
{
    for (int r = 0; r < 214; ++r)
        if (rowtab[r] <= t && t < rowtab[r] + 0x68)
        {
            teleport(r + 1, t - rowtab[r]);
            poke(0x9C, 0);
            return;
        }
}

/* случайная клетка карты с символом c */
static void char_teleport(uint8_t c)
{
    for (int tries = 0; tries < 20000; ++tries)
    {
        uint16_t t = (uint16_t)(0x4000 + in_rand() % 0x5800);
        if (map_rd(t) == c)
        {
            head_teleport(t);
            return;
        }
    }
}

/* особые места: двери-телепорты, лестница, сценарии, вагонетка */
static void special_teleport(void)
{
    unsigned k = in_rand() % 9;
    if (map_rd(0x4000))
    {
        switch (k)
        {
        case 0: addr_teleport(0x79F1); poke(0xCE, 2); break;
        case 1: addr_teleport(0x77E4); poke(0xCE, 2); break;
        case 2: addr_teleport(0x5678); poke(0xD3, 1); break;
        case 3: poke(0xD1, (uint8_t)(0xC3 + in_rand() % 0x3C)); break;
        case 4: poke(0xD1, (in_rand() & 1) ? 0xC2 : 1); break;
        case 5:
            char_teleport(0x0C);
            if (in_rand() & 1) { poke(0xD3, 1); poke(0xD1, 0xC5); }
            break;
        case 6: head_teleport((in_rand() & 1) ? 0x7666 : 0x76CE); poke(0xCE, 2); poke(0xCF, 2); break;
        default: addr_teleport(0x82A4); break;
        }
        return;
    }
    if (k < 3)
    {
        poke(0xFFFF, 0); poke(0x72, 0x40); poke(0x73, 0x3C); poke(0x74, 1); poke(0x75, 0); poke(0xD405, 0);
        poke(0x66, 0xA6); poke(0x6A, 0x7A); poke(0x6B, 0x7A); poke(0x85, 0xA6); poke(0x87, 1);
    }
    else if (k == 3) poke(0x61, 5);
    else exit_teleport();
}

int main(int argc, char **argv)
{
    int frames = argc > 1 ? atoi(argv[1]) : 1000;
    in_seed = argc > 2 ? (uint32_t)atoi(argv[2]) : 1;
    int tele = argc > 4 ? atoi(argv[4]) : 0;   /* период телепортов, 0 — без них */
    const char *dir = argc > 3 ? argv[3] : "gen";
    uint8_t a[0x4000], b[0x1A00];
    load(dir, "MAP1A.DAT", a, 0x3000);
    load(dir, "MAP1B.DAT", a + 0x3000, 0x1000);
    load(dir, "MAP1C.DAT", b, 0x1A00);
    memcpy(ovl[0], a, 0x4000);
    memcpy(ovl[0] + 0x4000, b, 0x1A00);
    load(dir, "MAP2A.DAT", a, 0x3000);
    load(dir, "MAP2B.DAT", a + 0x3000, 0x1000);
    load(dir, "MAP2C.DAT", b, 0x1A00);
    memcpy(ovl[2], a, 0x4000);
    memcpy(ovl[2] + 0x4000, b, 0x1A00);

    load(dir, "LOGIC1.DAT", bkmem + 0170000, 0);
    load(dir, "LOGIC2.DAT", bkmem + IMGW_BASE, 0);
    porta = 0xFF;
    trig0 = 1;
    coll_init();
    game_start();
    FILE *o = stdout;
    fwrite(zp, 1, 256, o);   /* состояние после GameStart */
    for (int f = 0; f < frames && !restart; ++f)
    {
        npokes = 0;
        if (tele && f % tele == tele - 1 && !DEAD_T && !JUMP && !HSCR && !SCRUP && !SCRDN && !TELE_T && !WIN_T)
        {
            unsigned k = in_rand() % 10;
            if (k < 2) exit_teleport();
            else if (k < 5) special_teleport();
            else random_teleport();
            if (LIVES < 3) poke(0xCB, 5);
            if (DYNAMITE < 2) poke(0xCC, 3);
            if (FLARES < 2) poke(0xCD, 3);
            if (in_rand() % 3 == 0) poke(0xCE, 1);
            if (in_rand() % 5 == 0) poke(0xCF, 1);
        }
        fputc(npokes, stdout);
        fwrite(pokes, 3, npokes, stdout);
        uint8_t key = script();
        if (key)
        {
            KEY = key;
            KEY_NEW = 0xFF;
        }
        game_vbi();
        if (restart) break;
        game_main();
        {
            uint8_t save[16], ref[16];
            memcpy(save, coll, 16);
            collide_ref();
            memcpy(ref, coll, 16);
            memcpy(coll, save, 16);
            collide();
            /* только то, что читает игра */
            static const uint8_t rd_mask[16] = { [P1PF] = 2, [P1PL] = 0x0C, [M1PF] = 0x0F, [M2PF] = 7,
                                                 [M3PF] = 7, [M2PL] = 3, [M3PL] = 3 };
            int bad = 0;
            for (int k = 0; k < 16; ++k)
            {
                uint8_t a = ref[k] & rd_mask[k], b = coll[k] & rd_mask[k];
                if (k == M1PF || k == M2PF || k == M3PF) a = a != 0, b = b != 0;
                if (a != b) bad = 1;
            }
            if (bad)
            {
                fprintf(stderr, "collide != collide_ref, кадр %ld\n", (long)f);
                for (int k = 0; k < 16; ++k)
                    if ((ref[k] & rd_mask[k]) != (coll[k] & rd_mask[k])) fprintf(stderr, " reg %d: ref %02X new %02X (было %02X)\n", k, ref[k], coll[k], save[k]);
                fprintf(stderr, " P1Y %02X PY %02X P2Y %02X P3Y %02X MYS %02X %02X %02X hp %02X %02X %02X %02X hm %02X %02X %02X vs %d\n",
                        zp[0x6B], PY, P2Y, P3Y, MYS[1], MYS[2], MYS[3], hposp[0], hposp[1], hposp[2], hposp[3], hposm[1], hposm[2], hposm[3], vscrol);
                for (int y = 0; y < 256; ++y)
                    if (pm[0x100 + y] | pm[0x200 + y] | pm[0x300 + y] | pm[0x400 + y] | pm[y])
                        fprintf(stderr, "  y %3d: M %02X P0 %02X P1 %02X P2 %02X P3 %02X\n", y, pm[y], pm[0x100 + y], pm[0x200 + y], pm[0x300 + y], pm[0x400 + y]);
                exit(3);
            }
        }
        uint8_t hdr[3 + 16 + 8 + 4 + 1 + 9];
        hdr[0] = porta; hdr[1] = trig0; hdr[2] = key;
        memcpy(hdr + 3, coll, 16);
        memcpy(hdr + 19, hposp, 4);
        memcpy(hdr + 23, hposm, 4);
        memcpy(hdr + 27, colpm, 4);
        hdr[31] = vscrol;
        memcpy(hdr + 32, pokey, 9);
        fwrite(hdr, 1, sizeof hdr, o);
        game_dli();
        {
            static uint8_t shadow[0x400];
            for (int c = 0; c < 128; ++c)
                if (memcmp(shadow + 8 * c, cs + 8 * c, 8) && !(csd_check[c >> 3] & (1 << (c & 7))))
                {
                    fprintf(stderr, "символ %02X изменён без cs_touch, кадр %d\n", c, f);
                    exit(4);
                }
            memcpy(shadow, cs, sizeof shadow);
            memset(csd_check, 0, sizeof csd_check);
        }
        {
            static uint8_t shadow[0x500];
            for (int k = 0; k < 5; ++k)
                if (memcmp(shadow + 0x100 * k, pm + 0x100 * k, 0x100) && !(pmchg & (1 << k)))
                {
                    { int y = 0; while (shadow[0x100 * k + y] == pm[0x100 * k + y]) ++y; fprintf(stderr, "плоскость P/M %d изменена без pmchg, кадр %d (y %d: %02X -> %02X)\n", k, f, y, shadow[0x100 * k + y], pm[0x100 * k + y]); }
                    exit(5);
                }
            memcpy(shadow, pm, sizeof shadow);
            pmchg = 0;
        }
        fwrite(zp, 1, 256, o);
        fwrite(pm, 1, sizeof pm, o);
        fwrite(cs, 1, sizeof cs, o);
        fwrite(map, 1, sizeof map, o);
        for (int b = 0; b < 224; ++b)
            if (img_at[b]) fwrite(bkmem + img_at[b] + img_lo[b], 1, img_hi[b] - img_lo[b] + 1, o);
    }
    return 0;
}
