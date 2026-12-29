/* Логика Spelunker, $1147-$1C2C: столкновения, предметы, лифт, движение, спрайты, пробы карты. */
#include "game.h"
#include "gen/pick.h"

/* $11EE: гибель игрока */
void die(void)
{
    if (GOD || WIN_T || DEAD_T) return;
    JUMP = 0;
    FLARE = 0;
    flare_off();
    bat_off();
    missile_off(2);
    missile_off(3);
    ghost_off();
    TELE_T = 0x70;
    SND[3] = 0x18;
    HIT_CLR = 1;
    DEATH_FX = 1;
    DEAD_T = 0x50;
    --LIVES;
}

/* $1226: отсчёт после конца игры, затем WARMSV (VBI) */
void gameover_tick(void)
{
    if (M(0x1241) == 0) return;
    PAUSE = 1;
    if (--M(0x1240) != 0) return;
    --M(0x1240);
    if (--M(0x1241) != 0) return;
    restart = 1;
}

/* $1297: стереть P0/P1 */
void clear_player(void)
{
    uint8_t y = PY;
    for (uint8_t x = 0x14; x; --x)
    {
        PM0(y) = 0;
        PM1(y) = 0;
        ++y;
    }
    pmchg |= PMC_P0 | PMC_P1;
    ++pmgen[0];
    ++pmgen[1];
}

/* $12A8: убрать призрака (P2) */
void ghost_off(void)
{
    GH_ON = 0;
    GH_FX = 0;
    P2X = 0;
    uint8_t y = P2Y;
    for (uint8_t x = 0x11; x; --x) PM2(y++) = 0;
    pmchg |= PMC_P2;
}

/* $12BC: возрождение по контрольной точке */
void respawn_tick(void)
{
    if (DEAD_T == 0) return;
    if (--DEAD_T >= 1) return;
    for (int8_t x = 6; x >= 0; --x) zp[0x72 + x] = zp[0xEA + x];
    PX = zp[0xF1];
    PY = P1Y = zp[0xF2];
    vscrol = VFINE;
    SCRIPT = zp[0xF3];
    CART_X = zp[0xF4];
    CART_HALF = zp[0xF5];
    AIR = 0x1E;
    BAT_PH = 0;
    if (CART_RIDE == 2) --CART_RIDE;
}

/* $12FD: запомнить контрольную точку */
void checkpoint(void)
{
    if (JUMP || HSCR) return;
    for (int8_t x = 6; x >= 0; --x) zp[0xEA + x] = zp[0x72 + x];
    zp[0xF1] = PX;
    zp[0xF2] = PY;
    zp[0xF4] = CART_X;
    zp[0xF5] = CART_HALF;
    uint8_t a = SCRIPT;
    if (a >= 3) a = 0xFF;
    zp[0xF3] = a;
}

/* $1329: P1 коснулся цвета PF1 */
static void hit_pf1(void)
{
    const uint8_t *tab = T(0x1387);
    int8_t x;
    HIT_CLR = 1;
    uint8_t a = ABOVE_C;
    for (x = 0x0D; x >= 0; --x) if (a == tab[x]) goto found;
    if (a < 7 && a >= 3)
    {
        die();
        return;
    }
    a = HEAD_C;
    for (x = 0x0D; x >= 0; --x) if (a == tab[x]) goto found;
    a = PROBE_C;
    for (x = 0x0D; x >= 0; --x) if (a == tab[x]) goto found;
    return;
found:
    a = tab[x];
    if (a != 0x31 && !(a >= 0x1E && a < 0x21))
    {
        die();
        return;
    }
    if (BLAST_T) return;
    uint8_t d = 2;
    if (FACE) d = 1;
    JUMP_DIR = d;
    FACE ^= 1;
    JUMP = 0x0B;
    BOUNCE = 0x0B;
}

/* $1242: P1 коснулся P2 (вагонетка или призрак) */
static void hit_p2(void)
{
    if ((coll[P1PL] & 4) == 0) return;
    if (CART_ON == 0)
    {
        die();
        return;
    }
    uint8_t a = JUMP;
    if (a == 0)
    {
        a = CART_RIDE;
        if (a == 0)
        {
            a = 1;
            CART_RIDE = 1;
        }
    }
    HIT_CLR = a;
}

/* $125F: кадры гибели */
static void death_anim(void)
{
    uint8_t a = DEAD_T;
    if (a < 4) return;
    if (a >= 5)
    {
        if (CART_RIDE == 0) draw_player();
        else cart_sprite();
        return;
    }
    clear_player();
    DEATH_FX = 0;
    if ((int8_t)LIVES >= 0) return;
    M(0x1240) = 0xFF;
    M(0x1241) = 2;
    pokey[1] = pokey[3] = pokey[5] = pokey[7] = 0;
}

/* $1147: разбор столкновений (DLI) */
void collisions(void)
{
    death_anim();
    if (TELE_T || BOUNCE) return;
    if (coll[P1PF] & 2) hit_pf1();
    if (coll[P1PL] & 8) die();
    hit_p2();
    if (coll[M1PF])
    {
        FLARE = 0;
        flare_drop();
        HIT_CLR = 1;
    }
    if (coll[M2PL] & 3) die();
    if (coll[M3PL] & 3) die();
    if (GOD == 0 && ABOVE == 1)
    {
        JUMP = 1;
        WALL = 1;
    }
    if (coll[M2PF] & 7) missile_off(2);
    if (coll[M3PF] & 7) missile_off(3);
    if (AIR == 0) die();
    if (FALL == 0x19)
    {
        die();
        FALL = 0;
    }
    if (map_rd(0x4000) && SCRIPT == 0)
    {
        uint8_t a = HEAD_C;
        if (a >= 0x40 && a < 0x50)
        {
            die();
            return;
        }
        a = FOOT_C;
        if (a >= 0x40 && a < 0x50) die();
    }
}

/* $1395: подбор предметов под головой ($B2) или в точке пробы ($AB) */
void pickup(void)
{
    int8_t y;
    uint8_t a;
    zp[0xE7] = 0;
    a = HEAD_C;
    zp[0xE6] = a;
    y = (int8_t)(pick_idx[a & 0x7F] - 1);   /* поиск в T($1477) с $0C вниз — таблицей */
    if (y >= 0) goto found;
    ++zp[0xE7];
    a = PROBE_C;
    zp[0xE6] = a;
    y = (int8_t)(pick_idx[a & 0x7F] - 1);
    if (y < 0) goto climb;
found:
    SND[T(0x1491)[y]] = T(0x1484)[y];
    if (zp[0xE6] == 0x75) random_item();
    if (zp[0xE6] == 0xF5) random_item();
    a = zp[0xE6];
    if (a == 0x68) ++DYNAMITE;
    if (map_rd(0x4000) != 0 && a == 0x0C)
    {
        if (JUMP) return;
        if (a != HEAD_C) return;
        if (SCRIPT == 0)
        {
            --SCRIPT;
            ANIM_F = 0;
            ANIM_T = 3;
            zp[0xE6] = (uint8_t)y;   /* STY $E6: дальше в $E6 — номер ($0C), не символ */
            checkpoint();
        }
        else
        {
            if (zp[0xD3] == 0) return;
            SCRIPT = 1;
            move(0xFD);
            move(0xFD);
            checkpoint();
        }
    }
    if (a == 0x60) ++FLARES;
    if (a == 0x67) ++KEYS1;
    if (a == 0xE7) ++KEYS2;
    if (a == 0x66) AIR = 0x1E;
    if (a == 0xDC)
    {
        if (zp[0xD3]) goto climb;
        ++zp[0xD3];
    }
    checkpoint();
    SCORE_ADD = (uint8_t)(SCORE_ADD + T(0x149E)[y]);
    if (zp[0xE7]) wr(ZW(0xAB), 0);
    else wr(ZW(0xB2), 0);
climb:
    a = zp[0xE6] & 0x7F;
    if (a == 0x65 || a == 0x26) CLIMB = 1;
    else CLIMB = 0;
}

/* $1513: нарисовать платформу лифта в строках y..y+3 карты */
void lift_draw(uint8_t row)
{
    LIFT_ROW = row;
    uint8_t x = 0;
    if (row & 1) x = 0x18;
    for (int8_t k = 3; k >= 0; --k, ++x)
    {
        uint16_t p = (uint16_t)(rowtab[(uint8_t)(row + k)] + 0x50);
#ifdef HOST
        wr(p++, T(0x159A)[x]);
        wr(p++, T(0x159E)[x]);
        wr(p++, T(0x15A2)[x]);
        wr(p++, T(0x15A6)[x]);
        wr(p++, T(0x15AA)[x]);
        wr(p, T(0x15AE)[x]);
#else   /* клетки строки не пересекают $8000 (проверено по rowtab) */
        map_wr3(p, T(0x159A)[x], T(0x159E)[x], T(0x15A2)[x]);
        map_wr3((uint16_t)(p + 3), T(0x15A6)[x], T(0x15AA)[x], T(0x15AE)[x]);
#endif
    }
}

#ifdef HOST   /* на БК — hidisp.s */
/* $14AB: лифт (оверлей 2, DLI) */
void lift_update(void)
{
    if (map_rd(0x4000) == 0) return;
    uint8_t x = LIFT_PH, y = LIFT_ROW;
    if (FRAME & 1)
    {
        if (LIFT_DIR == 0) goto down;
up:
        LIFT_DIR = 1;
        if ((int8_t)--x >= 0) goto chars;
        if (y >= 0x99) goto down;
        lift_draw((uint8_t)(y + 1));
        x = 7;
        goto chars;
down:
        LIFT_DIR = 0;
        if (++x != 8) goto chars;
        if (y == 0x49) goto up;
        lift_draw((uint8_t)(y - 1));
        x = 0;
    }
chars:
    LIFT_PH = x;
    cs_touchk(1, 6);
    uint8_t *d = CSP(0x3C08);
    for (uint8_t k = 0; k < 8; ++k, ++x)
    {
        d[k] = T(0x1564)[x];
        d[k + 0x08] = T(0x156C)[x];
        d[k + 0x10] = T(0x1574)[x];
        d[k + 0x18] = T(0x157C)[x];
        d[k + 0x20] = T(0x1584)[x];
        d[k + 0x28] = T(0x158C)[x];
    }
}
#endif

/* $1650: спрайт из ($9D) в игрока x: байты источника 0..y-1 — в строки Y+1..Y+y */
#ifdef HOST   /* на БК — hiasm.s */
void pm_copy(uint8_t x, uint8_t y)
{
    uint8_t d = (uint8_t)(y + PYS[x]);
    const uint8_t *src = img_ptr(ZW(0x9D));
    const uint8_t *rev = T(0x17D9);
    uint8_t *p;
    uint8_t mode = 0;   /* 1 — зеркально, 2 — AND RANDOM */
    switch (x)
    {
    case 3: p = pm + 0x400; break;
    case 2: p = pm + 0x300; if (GH_FX) mode = 2; break;
    case 1: p = pm + 0x200; goto pl;
    case 0: p = pm + 0x100;
pl:     if (FACE) mode = 1;
        if (DEATH_FX) mode |= 2;
        break;
    default: return;
    }
    pmchg |= (uint8_t)(PMC_P0 << x);
    /* циклы по режимам: флаги в цикле gcc держит в стеке (ОЗУ БК); индекс d 8-битный */
    switch (mode)
    {
    case 0:
        do p[d--] = src[--y];
        while ((int8_t)y > 0);
        break;
    case 1:
        do p[d--] = rev[src[--y]];
        while ((int8_t)y > 0);
        break;
    case 2:
        do
        {
            uint8_t v = src[--y];
            p[d--] = v & random8();
        } while ((int8_t)y > 0);
        break;
    default:
        do
        {
            uint8_t v = rev[src[--y]];
            p[d--] = v & random8();
        } while ((int8_t)y > 0);
        break;
    }
}

#endif

/* $15DA: движение по битам A (как PORTA) */
void move(uint8_t a)
{
    if (TELE_T) return;
    if ((a & 1) == 0 && ABOVE != 1)
    {
        if (PY < 0x48) ++SCRUP;
        else --PY;
    }
    if ((a & 2) == 0)
    {
        if (PY >= 0x80) ++SCRDN;
        else ++PY;
    }
    if ((a & 4) == 0) --PX;
    if ((a & 8) == 0) ++PX;
    draw_player();
}

/* $15CA: движение от джойстика (через кадр) */
void move_joy(void)
{
    if (FRAME & 1)
    {
        draw_player();
        return;
    }
    uint8_t a = (uint8_t)(JOY | 0xF0);
    if (CLIMB == 0) a |= 0xF3;
    move(a);
}

#ifdef HOST   /* на БК — hiasm.s */
/* $160F: спрайт игрока ($90) в P0, вторая половина — в P1 */
void draw_player(void)
{
    zp[0x9D] = zp[0x90];
    zp[0x9E] = zp[0x91];
    pm_copy(0, 0x13);
    P1Y = PY;
    uint8_t a = 0xF7;
    if (T(0x0D56)[(uint8_t)(ANIM_F << 1)] == zp[0x90]) a = 0x39;
    if (BLAST_T) a = 0x4C;
    if (SCRIPT != 2 && SCRIPT != 0) a = 0x26;
    ZWS(0x9D, ZW(0x9D) + a);
    pm_copy(1, 0x13);
}
#endif

#ifdef HOST   /* на БК — hiasm.s */
/* $173E: ракета x высотой y+1 строк из таблицы src (2 бита на строку) */
void missile_draw(uint8_t x, uint8_t y, uint16_t src)
{
    static const uint8_t mask[4] = { 0xFC, 0xF3, 0xCF, 0x3F };   /* D1774 */
    hposm[x] = MXS[x];
    uint8_t d = (uint8_t)(y + MYS[x] - 1);
    uint8_t m = mask[x];
    int8_t s = (int8_t)y;
    const uint8_t *sp = img_ptr(src);
    do
    {
        uint8_t v = sp[(uint8_t)s];
        for (uint8_t k = x; k; --k) v = (uint8_t)(v << 2);
        uint8_t o = PMM(d), n = (uint8_t)((o & m) | v);
        if (n != o)
        {
            PMM(d) = n;
            pmchg |= PMC_M;
        }
        --d;
    } while (--s >= 0);
}
#endif

/* $17B7: убрать ракету x */
void missile_off(uint8_t x)
{
    MXS[x] = 0;
    missile_draw(x, 6, 0x0B02);
    HIT_CLR = 1;
}

/* $1793: шаг ракеты x вниз */
static void missile_step(uint8_t x)
{
    uint16_t src = 0x17D3;
    if (FRAME & 1) src = 0x17CD;
    missile_draw(x, 6, src);
    if (MYS[x] >= 0xD0 || HSCR) missile_off(x);
}

/* $1778: ракеты летучей мыши M2/M3 */
void missiles_update(void)
{
    if (MXS[3])
    {
        ++MYS[3];
        missile_step(3);
    }
    if (MXS[2])
    {
        ++MYS[2];
        missile_step(2);
    }
}

/* $199D: управление игроком на земле */
static void player_ctl(void)
{
    if (JUMP || BLAST_T) return;
    if (SCRIPT != 2 && SCRIPT != 0) return;
    if ((JOY & 4) == 0) FACE = 1;
    if ((JOY & 8) == 0) FACE = 0;
    if (CLIMB)
    {
        move_joy();
        return;
    }
    if (FOOT2 == 0 && FLOOR && WALL == 0) move_joy();
    if (FOOT2 && FLOOR)
    {
        move(0xFE);
        return;
    }
    if (FLOOR == 0)
    {
        ++FALL;
        move(0xFD);
        return;
    }
    uint8_t x = 0;
    if (FOOT_C < 0x36 && FOOT_C >= 0x32) x = 0xFB;
    FALL = x;
    draw_player();
}

/* $18D9: смена кадра анимации игрока (DLI) */
void player_anim(void)
{
    if (TELE_T || CART_RIDE) return;
    uint8_t a = ++ANIM_T;
    uint8_t walk = 0;
    if (SCRIPT == 2 || SCRIPT == 0) walk = 1;
    if (BLAST_T)
    {
        if (a != 1) goto ctl;
    }
    else if (walk)
    {
        if (a < 4) goto ctl;
    }
    else if (a != 7) goto ctl;
    ANIM_T = 0;
    if (BLAST_T == 0 && walk)
    {
        a = (uint8_t)(JOY | 0xF0);
        if (CLIMB == 0) a |= 0xF3;
        if ((a ^ 0xFF) == 0) ANIM_F = 0xFF;
    }
    a = ++ANIM_F;
    const uint8_t *tab;
    uint8_t n;
    if (CLIMB) { tab = T(0x0D56); n = 4; }
    else if (BLAST_T) { tab = T(0x0DD0); n = 4; }
    else if (walk) { tab = T(0x0B50); n = 0x0C; }
    else { tab = T(0x0E70); n = 2; }
    if (walk && !CLIMB && !BLAST_T)
    {
        if (a == n) a = ANIM_F = 0;     /* только ровно $0C */
    }
    else if (a >= n) a = ANIM_F = 0;
    a = (uint8_t)(a << 1);
    zp[0x90] = tab[a];
    zp[0x91] = tab[a + 1];
    if (!CLIMB && (BLAST_T || !walk))
    {
        draw_player();
        return;
    }
ctl:
    player_ctl();
}

/* $1A0A: начало прыжка по кнопке */
void jump_start(void)
{
    if (JUMP || BLAST_T || TELE_T || CART_RIDE || WIN_T) return;
    if (SCRIPT != 2 && SCRIPT != 0) return;
    uint8_t x = 0;
    if (TRIG == 0)
    {
        if (JUMP_LOCK == 2) return;
        if (CLIMB == 0)
        {
            if (JUMP_LOCK) return;
            if (FLOOR == 0) return;
            if (WALL) return;
        }
        uint8_t a = (uint8_t)((JOY & 0x0C) >> 2);
        JUMP_DIR = a;
        if (a == 3 && CLIMB)
            x = 1;
        else
        {
            JUMP = 0x0B;
            x = 1;
            if (CLIMB) x = 2;
        }
    }
    JUMP_LOCK = x;
}

#ifdef HOST   /* на БК — hiasm.s */
/* $1B16: символы, сквозь которые можно пройти (результат 0) */
static uint8_t solid_filter(uint8_t a)
{
    static const uint8_t pass[] = {
        0x56, 0x68, 0x7F, 0x57, 0x74, 0x7B, 0x7C, 0x7D, 0x7E, 0x65, 0x6B, 0x26, 0x60, 0x67,
        0x69, 0x75, 0x66, 0x5F, 0xDC, 0x5B, 0x55, 0x0C, 0x2F, 0x30, 0x50, 0x51, 0x52, 0x54 };
    uint8_t c = PROBE_C & 0x7F;
    for (uint8_t i = 0; i < sizeof pass; ++i) if (c == pass[i]) return 0;
    c = PROBE_C;
    if (c == 0x6A && KEYS1) return 0;
    if (c == 0xEA && KEYS2) return 0;
    return a;
}

/* символы без опоры (L1A72, L1AE7) */
static uint8_t no_floor(uint8_t c)
{
    static const uint8_t tab[] = { 0x66, 0x74, 0x09, 0x0A, 0x7F, 0x50, 0x51, 0x52, 0x54 };
    for (uint8_t i = 0; i < sizeof tab; ++i) if (c == tab[i]) return 1;
    return 0;
}

/* $1A63: пробы карты вокруг игрока (DLI) */
void probe_env(void)
{
    if (TELE_T) return;
    uint8_t a = probe((uint8_t)(PY + 1), PX);
    uint8_t c = PROBE_C & 0x7F;
    if (no_floor(c)) a = 0;
    FOOT_C = c;
    FLOOR = a;
    uint8_t y = PX;
    if (FACE == 0)
    {
        y = (uint8_t)(y + 3);
        if (y != 0) goto p2;
    }
    y = (uint8_t)(y - 3);
p2:
    a = probe((uint8_t)(PY - 5), y);
    a = solid_filter(a);
    if (GOD) a = 0;
    WALL = a;
    zp[0xB2] = zp[0xAB];
    zp[0xB3] = zp[0xAC];
    HEAD_C = PROBE_C;
    ABOVE = probe((uint8_t)(PY - 0x0B), PX);
    ABOVE_C = PROBE_C;
    a = probe(PY, PX);
    c = PROBE_C & 0x7F;
    if (no_floor(c)) a = 0;
    FOOT2 = a;
}

/* $1BA3: цвет точки экрана (A — строка P/M - 16, Y — HPOS + 4) по DL_Game и
 * набору символов; PF1 считается пустотой. $AB — адрес клетки, $AD — символ. */
uint8_t probe(uint8_t a, uint8_t y)
{
    uint8_t v = (uint8_t)(a + VFINE + 8);
    zp[0xAA] = (uint8_t)(v >> 3);
    uint8_t line = v & 7;
    uint8_t x2 = (uint8_t)(zp[0xAA] << 1);
    OPAQUE(x2);
    uint8_t xi = (uint8_t)(zp[0xAA] + x2 + 1);
    uint16_t p = (uint16_t)(DLG(xi) | (DLG(xi + 1) << 8));
    uint8_t w = (uint8_t)(y - HFINE - 0x1C);
    uint8_t pix = w & 3;
    p = (uint16_t)(p + (w >> 2));
    ZWS(0xAB, p);
    uint8_t c = map_rd(p);
    PROBE_C = c;
    v = (uint8_t)(cs[((c & 0x7F) << 3) + line] << (pix << 1)) >> 6;
    if (v == 2) v = 0;
    return v;
}
#endif
