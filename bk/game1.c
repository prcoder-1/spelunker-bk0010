/* Логика Spelunker, $044C-$1146: прокрутка, вспышка, сценарии, строка состояния, прыжок. */
#include "game.h"
#ifndef HOST
#include "ti.h"
#endif

#ifndef HOST
/* память Atari по адресу для логики (только из HI: образ — по img_w оверлея) */
extern const uint16_t img_w[];
#define MW(a) (*(uint8_t *)(img_w[((uint16_t)((a) << 2) >> 8) - 0x10] + ((a) & 63)))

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
    return MW(a);
}

void wr(uint16_t a, uint8_t v)
{
    if (a >= 0x9B00)
    {
        if (a < 0xA000)
        {
            pm[a - 0x9B00] = v;
            pmchg = PMC_ALL;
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
    else MW(a) = v;
}
#endif

uint8_t bcd_add(uint8_t a, uint8_t b, uint8_t *c)
{
    uint8_t lo = (uint8_t)((a & 15) + (b & 15) + *c);
    if (lo > 9) lo = (uint8_t)(lo + 6);
    uint8_t hi = (uint8_t)((a >> 4) + (b >> 4));
    if (lo > 15) ++hi;
    if (hi > 9) hi = (uint8_t)(hi + 6);
    *c = 0;
    if (hi > 15) *c = 1;
    return (uint8_t)((hi << 4) | (lo & 15));
}

/* $0479: изображение на строку вниз (окно вверх) */
static void scroll_line_up(void)
{
    uint8_t x = VFINE;
    if (x == 0)
    {
        if (SROW == 0) return;
        --SROW;
        x = 8;
    }
    --x;
    VFINE = x;
    vscrol = x;
    ++MYS[3];
    ++MYS[2];
    ++MYS[1];
    if (FLARE) ++P3Y;
}

/* $04B9: окно на строку вниз */
static void scroll_line_down(void)
{
    if (SROW > 0xBF) return;
    uint8_t x = VFINE;
    if (x == 7)
    {
        ++SROW;
        x = 0xFF;
    }
    ++x;
    VFINE = x;
    vscrol = x;
    --MYS[3];
    --MYS[2];
    --MYS[1];
    if (FLARE) --P3Y;
}

/* $044C: плавная прокрутка по счётчикам $77/$78 */
void smooth_scroll(void)
{
    if (SCRUP)
    {
        --SCRUP;
        scroll_line_up();
        return;
    }
    if (SCRDN)
    {
        --SCRDN;
        scroll_line_down();
    }
}

/* $0503: адреса LMS 24 строк DL_Game по $72/$73. DL_Game пишет только она: при тех же
   $72/$73 запись не нужна; новые адреса — заново прочитать видимую карту (RF_FETCH) */
void dl_update(void)
{
    static uint16_t last = 0xFFFF;
    uint16_t key = (uint16_t)(SROW | (SCOL << 8));
    if (key == last) return;
    last = key;
#ifndef HOST
    dlkey = key;
    rflags |= RF_FETCH;
#endif
    uint8_t *p = &DLG(1);
    const uint16_t *r = rowtab + SROW;
    for (uint8_t i = 24; i; --i)
    {
        uint16_t a = (uint16_t)(*r++ + SCOL);
        p[0] = (uint8_t)a;
        p[1] = (uint8_t)(a >> 8);
        p += 3;
    }
}

/* $05E6: погасить вспышку (P3) */
void flare_off(void)
{
    if (BAT_ON) return;
    zp[0xD6] = 0;
    uint8_t y = (uint8_t)(P3Y - 1);
    for (uint8_t x = 0x17; x; --x) PM3(y++) = 0;
    pmchg |= PMC_P3;
    P3X = 0;
}

/* $05B2: анимация вспышки в P3 */
static void flare_anim(void)
{
    ++zp[0xD6];
    if (zp[0xD6] == 1)
    {
        zp[0xD6] = 0;
        if (++zp[0xD7] == 6) zp[0xD7] = 0;
        uint8_t x = (uint8_t)(zp[0xD7] << 1);
        zp[0x9D] = T(0x0EE6)[x];
        zp[0x9E] = T(0x0EE6)[x + 1];
        pm_copy(3, 0x14);
    }
    if ((FRAME & 7) == 0) ++P3Y;
}

/* $058B: ракета M1 сменяется светящейся вспышкой P3 */
void flare_drop(void)
{
    bat_off();
    P3X = (uint8_t)(MXS[1] - 3);
    P3Y = (uint8_t)(MYS[1] - 3);
    MXS[1] = 0;
    missile_draw(1, 6, 0x0B02);
}

/* $0534: полёт вспышки (FLARE = $FF..1) */
void flare_update(void)
{
    uint8_t a = FLARE;
    if (a == 0) return;
    if (HSCR)
    {
        FLARE = 0;
        flare_off();
        flare_drop();
        return;
    }
    if (a == 0xFF)
    {
        MYS[1] = (uint8_t)(PY - 4);
        MXS[1] = (uint8_t)(PX + 3);
    }
    if (a == 0xE1) flare_drop();
    if (a == 0xE2) SND[3] = 0x19;
    if (a < 0xE2)
        flare_anim();
    else
    {
        --MYS[1];
        missile_draw(1, 6, 0x17CD);
    }
    if (--FLARE == 0) flare_off();
}

/* $0623: сценарий $D1 = $C2 / 1 — проход по мосту */
static void script_walk(void)
{
    if (FRAME & 3) return;
    uint8_t x = 0xFD;
    zp[0xD2] ^= 1;
    if (zp[0xD2] == 0) x = 0xFE;
    move(x);
    uint8_t a = JOY;
    x = 0;
    if (a != 0xF7)
    {
        ++x;
        if (a != 0xFB) return;
    }
    FACE = x;
    x = zp[0xB2];
    if (x < 0xC3) a = 0xF7;
    else if (x == 0xDF) a = 0xFB;
    move(a);
    if (SCRIPT != 1)
    {
        a = zp[0xB2];
        if (a == 0xC3)
        {
            wr(0x56C3, 0x0C);
            SCRIPT = 2;
            checkpoint();
            ANIM_F = 0;
            ANIM_T = 3;
            return;
        }
        if (a != 0xDE) return;
    }
    else
    {
        if (zp[0xB2] != 0xDE) return;
        if (zp[0xB3] != 0x56) return;
    }
    SCRIPT = 0;
    ANIM_F = 0;
    ANIM_T = 3;
}

/* $0601: движение по сценарию (SCRIPT $FF..$C3 — таблица $069C) */
void script_update(void)
{
    uint8_t a = SCRIPT;
    if (a == 0) return;
    if (a == 0xC2 || a == 1)
    {
        script_walk();
        return;
    }
    if (a == 2) return;
    if (FRAME & 3) return;
    --SCRIPT;
    move(T(0x05DA)[a]);
}

/* $098F: строка состояния (счётчики, воздух, очки, жизни) */
#ifdef HOST   /* на БК — hiasm.s (с выходом, если ничего не сменилось) */
void status_update(void)
{
    uint8_t x, y, a;
    x = (uint8_t)(DYNAMITE + 1);
    a = 1;
    for (y = 5; y; --y)
    {
        if (--x == 0) a = x;
        T(0x08EA)[y] = a;
    }
    x = (uint8_t)(FLARES + 1);
    a = 3;
    for (y = 5; y; --y)
    {
        if (--x == 0) a = x;
        T(0x091A)[y] = a;
    }
    x = (uint8_t)(KEYS1 + 1);
    a = 2;
    for (y = 3; y; --y)
    {
        if (--x == 0) a = x;
        T(0x08EF)[y] = a;
    }
    x = (uint8_t)(KEYS2 + 1);
    a = 0x82;
    for (y = 2; y; --y)
    {
        if (--x == 0) a = x;
        T(0x0920)[y] = a;
    }
    x = (uint8_t)(0x1F - AIR);
    a = 9;
    for (y = 0x1E; y; --y)
    {
        if (--x == 0) a = 8;
        T(0x094F)[y] = a;
    }
    if (SCORE_ADD)
    {
        --SCORE_ADD;
        uint8_t c = 0;
        M(0x34FF) = bcd_add(0x15, M(0x34FF), &c);
        if (c)
        {
            M(0x34FE) = bcd_add(M(0x34FE), 0, &c);
            if (c) M(0x34FD) = bcd_add(M(0x34FD), 0, &c);
        }
    }
    y = 5;
    for (x = 0; x < 3; ++x)
    {
        a = T(0x34FD)[2 - x];
        T(0x0980)[y--] = (uint8_t)((a & 15) + 0x2B);
        T(0x0980)[y--] = (uint8_t)((a >> 4) + 0x2B);
    }
    x = LIVES;
    if (x & 0x80) return;
    zp[0xE6] = (uint8_t)(x + 1);
    x = 0x0B;
    for (;;)
    {
        if (--zp[0xE6] == 0) break;
        T(0x0906)[x] = 4;
        T(0x0907)[x] = 5;
        T(0x0936)[x] = 6;
        T(0x0937)[x] = 7;
        x = (uint8_t)(x - 2);
        if (x & 0x80) return;
    }
    for (;;)
    {
        T(0x0907)[x] = 0;
        T(0x0937)[x] = 0;
        if (--x & 0x80) return;
    }
}
#endif

#ifdef HOST   /* на БК — hidisp.s */
/* $0A5F: символы $2F/$30 */
void anim_2f30(void)
{
    if ((uint8_t)(FRAME + 1) & 7) return;
    ANIM71 = (uint8_t)(ANIM71 + 0x11);
    const uint8_t *p = T(0x0AB2) + ((ANIM71 & 15) << 3);
    uint8_t *d = CSP(0x3D78);
    for (uint8_t y = 0; y < 8; ++y) d[y] = p[y];
    p = T(0x0AB2) + ((ANIM71 & 0xF0) >> 1);
    d = CSP(0x3D80);
    for (uint8_t y = 0; y < 8; ++y) d[y] = p[y];
    cs_touchk(0x2F, 2);
}
#endif

/* $0F6A: у края экрана — начать горизонтальную прокрутку на 41 столбец */
void hscroll_check(void)
{
    if (HSCR) return;
    uint8_t a = PX;
    if (SHALF == 0)
    {
        if (a < 0xD0) return;
    }
    else if (a >= 0x28) return;
    HSCR = 0x29;
    a = (uint8_t)(SHALF ^ 1);
    SHALF = a;
    if (CART_RIDE) CART_HALF = a;
}

/* $0F91: шаг горизонтальной прокрутки (VBI) */
void hscroll_step(void)
{
    if (HSCR == 0) return;
    --HSCR;
    uint8_t a = PX, y = P2X;
    if (SHALF == 0)
    {
        --SCOL;
        if (y < 0xF0) y = (uint8_t)(y + 4);
        a = (uint8_t)(a + 4);
        if (a != 0) goto store;
    }
    ++SCOL;             /* $0FAE (сюда же — при переполнении A, как в оригинале) */
    if (y >= 0x10) y = (uint8_t)(y - 4);
    a = (uint8_t)(a - 4);
store:
    PX = a;
    P2X = y;
    if (CART_RIDE) CART_X = y;
}

#ifdef HOST   /* на БК — в диспетчере hidisp.s */
/* $1021: символы $07/$08 (оверлей 2) */
static void anim_0708(void)
{
    if (map_rd(0x4000) == 0) return;
    zp[0x94] = (uint8_t)(zp[0x94] + 2);
    if (zp[0x94] == 0x10) zp[0x94] = 0;
    const uint8_t *p = T(0x104F) + zp[0x94];
    uint8_t *d = CSP(0x3C38);
    for (uint8_t y = 0; y < 16; ++y) d[y] = p[y];
    cs_touchk(7, 2);
}
#endif

/* $106F: символ $66 (кадр 6 берётся из байтов кода $1199) */
void anim_66(void)
{
    uint8_t x = zp[0x93];
    if (x == 0) zp[0x93] = 6;
    uint16_t a = (uint16_t)(0x109A + T(0x1094)[x]);
    uint8_t *d = CSP(0x3F30);
    const uint8_t *s = img_ptr(a);
    for (uint8_t y = 0; y < 8; ++y) d[y] = s[y];
    cs_touchk(0x66, 1);
    --zp[0x93];
}

#ifdef HOST
/* $0FC6 */
void anim_0fc6(void)
{
    anim_0708();
    if ((FRAME & 3) == 0) anim_66();
}
#endif

#ifdef HOST   /* на БК — hidisp.s */
/* $0FD3: символы $7B/$7C (DLI) */
void anim_7b7c(void)
{
    if (FRAME & 3) return;
    if ((int8_t)--zp[0x92] < 0) zp[0x92] = 0x0F;
    const uint8_t *p = T(0x1001) + zp[0x92];
    uint8_t *d1 = CSP(0x3FD8), *d2 = CSP(0x3FE8);
    cs_touchk(0x7B, 4);
    uint8_t x = 0;
    for (int8_t y = 15; y >= 0; --y)
    {
        uint8_t v = p[y];
        d1[y] = v;
        d2[x++] = v;
    }
}
#endif

/* $1128: отскок от стены во время прыжка */
static void jump_wall(void)
{
    if (WALL == 0) return;
    SND[2] = 0x10;
    if (FACE) JUMP_DIR = 1;
    else JUMP_DIR = 2;
}

/* $10BA: прыжок (VBI) */
void jump_update(void)
{
    uint8_t x = JUMP;
    if (x == 0) return;
    jump_wall();
    if (x < 7)
    {
        BOUNCE = 0;
        if (CLIMB) goto stop;
    }
    if (x < 7 && FLOOR) goto stop;
    if ((FRAME & 1) == 0)
    {
        uint8_t a = JUMP_DIR;
        if (a == 3)
        {
            if (CLIMB) goto stop;
        }
        else
        {
            if (a != 1)
            {
                FACE = 1;
                if (--PX != 0) goto dy;
            }
            FACE = 0;
            ++PX;
        }
dy:
        a = T(0x113B)[x];
        if ((int8_t)a < 0 && PY < 0x48)
            ++SCRUP;
        else
            PY = (uint8_t)(PY + a);
        --JUMP;
    }
    zp[0x91] = 0x0C;
    zp[0x90] = 0x4C;
    draw_player();
    return;
stop:
    JUMP = 0;
}
