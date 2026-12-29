/* Логика Spelunker, $1C41-$34FF: звук, враги, анимация, клавиши, уровни, VBI/DLI. */
#include "game.h"

uint8_t main_frame;

/* ------------------------------------------------------------------ звук */
#define SND_ID  T(0x1C2D)   /* текущий эффект канала */
#define SND_FI  T(0x1C31)   /* позиция в таблице частот */
#define SND_CI  T(0x1C35)   /* позиция в таблице громкости */
#define SND_FT  T(0x1C39)   /* остаток длительности частоты */
#define SND_CT  T(0x1C3D)   /* ... громкости */

#ifdef HOST   /* на БК — hiasm.s */
static void snd_restart(uint8_t x, uint8_t a)  /* $1C59 */
{
    SND_ID[x] = a;
    SND_FI[x] = SND_CI[x] = SND_FT[x] = SND_CT[x] = 0;
}

/* $1C41: четыре канала POKEY по таблицам $1D22 (частоты) и $1D60 (громкость) */
void sound_update(void)
{
    pokey[8] = 0;   /* AUDCTL */
    int8_t x;
    for (x = 3; x >= 0; --x)
    {
        if (x >= 2)
        {
            if (SND_ID[x] < SND[x]) snd_restart((uint8_t)x, SND[x]);
        }
        else if (SND[x] != SND_ID[x]) snd_restart((uint8_t)x, SND[x]);
        SND[x] = SND_ID[x];
    }
    for (x = 3; x >= 0; --x)
    {
        zp[0xDD] = (uint8_t)x;
again:
        if (SND_FT[x] == 0)
        {
            uint8_t id2 = (uint8_t)(SND_ID[x] << 1);
            const uint8_t *p = img_ptr((uint16_t)(T(0x1D22)[id2] | (T(0x1D22)[id2 + 1] << 8)));
            uint8_t y = SND_FI[x];
            uint8_t f = p[y];
            if (f == 0xFF)
            {
                uint8_t a = 0;   /* $1CF4: конец последовательности */
                if (x >= 2)
                {
                    if (x == 3) { if (BAT_ON) a = 0x13; }
                    else if (GH_ON) a = 0x0C;
                    SND_ID[x] = a;
                    SND[x] = a;
                }
                SND_FI[x] = SND_CI[x] = SND_FT[x] = 0;
                goto again;
            }
            SND_FT[x] = p[(uint8_t)(y + 1)];
            SND_FI[x] = (uint8_t)(y + 2);
            pokey[x << 1] = f;
        }
        --SND_FT[x];
        if (SND_CT[x] == 0)
        {
            uint8_t id2 = (uint8_t)(SND_ID[x] << 1);
            const uint8_t *p = img_ptr((uint16_t)(T(0x1D60)[id2] | (T(0x1D60)[id2 + 1] << 8)));
            uint8_t y = SND_CI[x];
            uint8_t c = p[y];
            SND_CT[x] = p[(uint8_t)(y + 1)];
            SND_CI[x] = (uint8_t)(y + 2);
            pokey[(x << 1) + 1] = c;
        }
        --SND_CT[x];
    }
    zp[0xDD] = 0xFF;
    /* pokey[9] (picsnd.s): 1 — игра, 2/3 — мелодия призрака левее/правее игрока, +4 — стук вагонетки */
    uint8_t st = 1;
    if (GH_ON && SND_ID[2] == 0x0C) st = P2X < PX ? 2 : 3;
    if (SND_ID[0] == 4) st |= 4;
    pokey[9] = st;
}

#endif

/* $21C4: звук канала 0 по состоянию игрока */
void sound_ch0(void)
{
    uint8_t x;
    if (AIR < 6) x = 0x0A;
    else if (CLIMB) x = 0;
    else if (BLAST_T) x = 5;
    else if (CART_RIDE && ((JOY & 0x0C) ^ 0x0C)) x = 4;
    else if (zp[0xDE]) x = 3;
    else if (JUMP) x = 2;
    else if ((JOY & 0x0C) ^ 0x0C) x = 1;
    else x = 0;
    SND[0] = x;
}

/* $220B: звук канала 1 — водопад, лифт (оверлей 2) */
void sound_ch1(void)
{
    uint8_t y = 0;
    if (map_rd(0x4000) == 0) return;
    if (SROW >= 0x14 && SROW < 0x2C)
    {
        uint8_t x = 0;
        if (PX >= 0x6A)
        {
            ++x;
            if (PX >= 0x98) ++x;
        }
        if (SHALF) x = 3;
        y = T(0x225E)[x];
    }
    if (SROW >= 0x31)
    {
        uint8_t e = (uint8_t)(SROW - 0x31);
        uint8_t a = (uint8_t)(LIFT_ROW - 0x18);
        if (a >= e)
        {
            a = (uint8_t)((uint8_t)(a - e) >> 3);
            if (a < 9) y = T(0x2255)[a];
        }
    }
    SND[1] = y;
}

/* --------------------------------------------------------------- призрак */
/* $22BF: появление призрака раз в 256 кадров */
static void ghost_spawn(void)
{
    if (GH_ON || FRAME) return;
    uint8_t a = T(0x22F0)[LEVEL >> 1];
    if (a < random8()) return;
    GH_ON = 1;
    uint8_t x = 1;
    if (random8() & 8) x = 0xFF;
    P2X = x;
    x = 1;
    if (random8() & 0x80) x = 0x87;
    P2Y = x;
}

/* $22A0: призрак плывёт к игроку */
static void ghost_chase(void)
{
    if (FRAME & 7) return;
    uint8_t x = P2Y;
    if (x >= PY)
    {
        if (--x != 0) goto sy;
    }
    ++x;
sy:
    P2Y = x;
    x = P2X;
    if (x >= PX)
    {
        if (--x != 0) goto sx;
    }
    ++x;
sx:
    P2X = x;
}

/* $2262 */
void ghost_update(void)
{
    if (CART_ON || DEAD_T) return;
    ghost_spawn();
    if (GH_ON == 0) return;
    ghost_chase();
    if (++GH_T != 8) return;
    GH_T = 0;
    if (++GH_F == 5) GH_F = 0;
    uint8_t x = (uint8_t)(GH_F << 1);
    zp[0x9D] = T(0x22F7)[x];
    zp[0x9E] = T(0x22F7)[x + 1];
    pm_copy(2, 0x10);
}

/* ------------------------------------------------------------- вагонетка */
/* $23CF: игрок в вагонетке */
void cart_sprite(void)
{
    ZWS(0x9D, 0x0EC0);
    pm_copy(0, 0x13);
    ZWS(0x9D, 0x0ED3);
    pm_copy(1, 0x13);
}

/* $23EE: вагонетка едет */
static void cart_move(void)
{
    if (TELE_T || (FRAME & 1)) return;
    if ((JOY & 4) == 0)
    {
        if (zp[0xB2] == 0x8B) CART_X = (uint8_t)(CART_X + 2);
        --CART_X;
        if (FACE != 1)
        {
            FACE = 1;
            cart_sprite();
        }
    }
    if ((JOY & 8) == 0)
    {
        if (zp[0xB2] == 0xC7) CART_X = (uint8_t)(CART_X - 2);
        ++CART_X;
        if (FACE != 0)
        {
            FACE = 0;
            cart_sprite();
        }
    }
    PX = P2X = CART_X;
    uint8_t a = zp[0xB2];
    if (a == 0x8B)
    {
        checkpoint();
        CART_RIDE = 0;
        JUMP = 0x0B;
        JUMP_DIR = 2;
        return;
    }
    if (a == 0xC7)
    {
        checkpoint();
        CART_RIDE = 0;
        JUMP = 0x0B;
        JUMP_DIR = 1;
    }
}

/* $2343: вагонетка (оверлей 0, строки $37..$4F) */
void cart_update(void)
{
    if (map_rd(0x4000) || TELE_T) goto off;
    if (CART_RIDE == 0 && HSCR)
    {
        if (CART_ON)
        {
            CART_ON = 0;
            ghost_off();
            P2X = 0xF0;
        }
        return;
    }
    if (SROW < 0x37 || SROW >= 0x50) goto off;
    if (GH_ON) ghost_off();
    colpm[2] = 0x44;
    CART_ON = 1;
    P2Y = (uint8_t)(((uint8_t)(0x50 - SROW) << 3) - VFINE);
    uint8_t x = CART_X;
    if (CART_HALF != SHALF) x = 0xF0;
    P2X = x;
    ZWS(0x9D, 0x0B42);
    pm_copy(2, 0x0E);
    if (CART_RIDE == 0) return;
    if (CART_RIDE == 2)
    {
        cart_move();
        return;
    }
    PX = CART_X;
    PY = P1Y = (uint8_t)(P2Y - 6);
    CART_RIDE = 2;
    checkpoint();
    cart_sprite();
    return;
off:
    CART_ON = 0;
    colpm[2] = 0x0E;
}

/* ------------------------------------------------------ анимация символов */
/* $2463: символы $41-$44 и обмен $47/$48, $4A/$4B (оверлей 2) */
void anim_2463(void)
{
    if (map_rd(0x4000) == 0) return;
    if (((uint8_t)(FRAME + 1) & 7) == 0)
    {
        if (++zp[0x8B] == 6) zp[0x8B] = 0;
        uint8_t x = (uint8_t)(zp[0x8B] << 1);
        const uint8_t *p = img_ptr((uint16_t)(T(0x24BD)[x] | (T(0x24BD)[x + 1] << 8)));
        uint8_t *d = CSP(0x3E08);
        for (uint8_t y = 0; y < 0x20; ++y) d[y] = p[y];
        cs_touchk(0x41, 4);
    }
    if ((FRAME & 0x0F) == 0)
    {
        uint8_t *a = CSP(0x3E38), *b = CSP(0x3E50);
        cs_touchk(0x47, 2);
        cs_touchk(0x4A, 2);
        for (uint8_t x = 0; x < 8; ++x)
        {
            uint8_t t = a[x]; a[x] = a[x + 8]; a[x + 8] = t;
            t = b[x]; b[x] = b[x + 8]; b[x + 8] = t;
        }
    }
}

#ifdef HOST   /* на БК — hidisp.s */
/* $2511: символы $75, $5F */
void anim_2511(void)
{
    if (FRAME & 3) return;
    if (++zp[0x8C] == 3) zp[0x8C] = 0;
    uint8_t x = (uint8_t)(zp[0x8C] << 1);
    const uint8_t *p1 = img_ptr((uint16_t)(T(0x2549)[x] | (T(0x2549)[x + 1] << 8)));
    const uint8_t *p2 = img_ptr((uint16_t)(T(0x2567)[x] | (T(0x2567)[x + 1] << 8)));
    uint8_t *d1 = CSP(0x3FA8), *d2 = CSP(0x3EF8);
    cs_touchk(0x75, 1);
    cs_touchk(0x5F, 1);
    for (uint8_t y = 0; y < 8; ++y)
    {
        d1[y] = p1[y];
        d2[y] = p2[y];
    }
}

/* $2745: следующая фаза волны x, кадр — в p */
static const uint8_t *wave_step(uint8_t x)
{
    uint8_t a = --WAVE[x];
    if ((int8_t)a < 0) WAVE[x] = a = 0x0F;
    a = (uint8_t)(a << 1);
    return img_ptr((uint16_t)(T(0x275D)[a] | (T(0x275D)[a + 1] << 8)));
}

/* $2708: вода, символы $1A-$1D */
void anim_water(void)
{
    if (FRAME & 3) return;
    uint8_t *d = CSP(0x3CD0);
    cs_touchk(0x1A, 4);
    for (int8_t x = 3; x >= 0; --x)
    {
        const uint8_t *p = wave_step((uint8_t)x);
        for (uint8_t y = 0; y < 8; ++y) d[y] = p[y];
        d += 8;
    }
}

static const uint8_t *tab2839(uint8_t *ph)
{
    if (++*ph == 0x1E) *ph = 0;
    uint8_t x = (uint8_t)(*ph << 1);
    return img_ptr((uint16_t)(T(0x2839)[x] | (T(0x2839)[x + 1] << 8)));
}

/* $27E9: символы $03-$06 снизу вверх (оверлей 0) */
static void anim_27e9(void)
{
    if (map_rd(0x4000)) return;
    const uint8_t *p = tab2839(&zp[0x8E]);
    cs_touchk(3, 4);
    uint8_t *d = CSP(0x3C18);
    for (int8_t y = 15; y >= 0; --y) *d++ = p[y];
    p = tab2839(&zp[0x8F]);
    d = CSP(0x3C28);
    for (int8_t y = 15; y >= 0; --y) *d++ = p[y];
}

/* $27BD: символы $5D/$5E */
void anim_27bd(void)
{
    if (FRAME & 3) return;
    anim_27e9();
    const uint8_t *p = tab2839(&zp[0x8D]);
    uint8_t *d = CSP(0x3EE8);
    for (uint8_t y = 0; y < 16; ++y) d[y] = p[y];
    cs_touchk(0x5D, 2);
}
#endif

static void fuse_frame(uint8_t a)   /* $290D */
{
    a = (uint8_t)(a << 1);
    const uint8_t *p = img_ptr((uint16_t)(T(0x2924)[a] | (T(0x2924)[a + 1] << 8)));
    uint8_t *d = CSP(0x3FF8);
    for (uint8_t y = 0; y < 8; ++y) d[y] = p[y];
    cs_touchk(0x7F, 1);
}

/* $2909 (вход с A = 0) */
void fuse_reset(void)
{
    DYN_F = 0;
    fuse_frame(0);
}

/* $28F7: горящий фитиль, символ $7F */
void fuse_anim(void)
{
    if (DYN_T == 0 || (FRAME & 7)) return;
    if (++DYN_F == 0x10)
    {
        fuse_reset();
        return;
    }
    fuse_frame(DYN_F);
}

/* --------------------------------------------------------- летучая мышь */
/* $25BC: убрать P3 */
void bat_off(void)
{
    if (BAT_ON == 0) return;
    uint8_t y = (uint8_t)(P3Y - 1);
    for (uint8_t x = 0x10; x; --x) PM3(y++) = 0;
    pmchg |= PMC_P3;
    BAT_ON = 0;
    P3X = 0;
}

/* $26AD: кадры летучей мыши */
static void bat_anim(void)
{
    if (++BAT_T != 3) return;
    BAT_T = 0;
    if (++BAT_F == 4) BAT_F = 0;
    uint8_t x = (uint8_t)(BAT_F << 1);
    zp[0x9D] = T(0x26D9)[x];
    zp[0x9E] = T(0x26D9)[x + 1];
    pm_copy(3, 0x0D);
}

/* $2585: летучая мышь в своих зонах карты, сбрасывает M2/M3 */
void bat_update(void)
{
    if (TELE_T) return;
    if (FLARE && FLARE < 0xE6) return;
    if (HSCR)
    {
        bat_off();
        return;
    }
    /* зона по SROW, SHALF и оверлею: таблицы постоянные — поиск только при их смене (порт) */
    static uint8_t zrow = 0xFF, zhalf, zmap;
    static int8_t zy;
    uint8_t a = SROW, x, m = map_rd(0x4000);
    int8_t y;
    if (a != zrow || SHALF != zhalf || m != zmap)
    {
        zrow = a;
        zhalf = SHALF;
        zmap = m;
        if (m == 0)
        {
            for (y = 7; y >= 0; --y)
                if (T(0x265D)[y] == SHALF && a >= T(0x2645)[y] && a < T(0x264D)[y]) break;
        }
        else
        {
            for (y = 5; y >= 0; --y)
                if (T(0x2677)[y] == SHALF && a >= T(0x2665)[y] && a < T(0x266B)[y]) break;
        }
        zy = y;
    }
    y = zy;
    if (y < 0)
    {
        bat_off();
        return;
    }
    if (m == 0)
    {
        a = T(0x264D)[y];
        x = T(0x2655)[y];
    }
    else
    {
        a = T(0x266B)[y];
        x = T(0x2671)[y];
    }
    P3Y = (uint8_t)(((uint8_t)(a - SROW) << 3) - VFINE);
    a = (uint8_t)(x + T(0x267D)[BAT_PH]);
    P3X = a;
    x = 3;
    BAT_ON = 3;
    if (MXS[3])
    {
        if (FRAME & 0x1F) goto anim;
        x = 2;
        if (MXS[2]) goto anim;
    }
    MXS[x] = (uint8_t)(a + 3);
    MYS[x] = (uint8_t)(P3Y + 3);
anim:
    bat_anim();
    if ((FRAME & 7) == 0)
    {
        if (++BAT_PH == 0x30) BAT_PH = 0;
    }
}

/* ---------------------------------------------------------------- клавиши */
/* $2D04: D — динамит под ноги */
static void dynamite_place(void)
{
    if (DYN_T || DYNAMITE == 0 || FLOOR == 0) return;
    if (rd(ZW(0xB2)) != 0) return;
    wr(ZW(0xB2), 0x7F);
    DYN_T = 0x80;
    SND[2] = 0x12;
    DYN_F = 0xFF;
    --DYNAMITE;
    zp[0xBF] = zp[0xB2];
    zp[0xC0] = zp[0xB3];
    zp[0xC1] = PX;
    zp[0xC2] = PY;
}

/* $2D3D: F — вспышка */
static void flare_fire(void)
{
    if (FLARES == 0 || FLARE) return;
    --FLARES;
    FLARE = 0xFF;
    SND[3] = 0x17;
}

/* $2F57: пробел — бластер */
static void blaster(void)
{
    if (AIR < 2 || BLAST_T) return;
    AIR = (uint8_t)(AIR - 2);
    BLAST_T = 0x80;
    ANIM_T = 0;
}

/* $2C8F: команды с клавиатуры */
void keys(void)
{
    static const uint8_t nokey[] = { 0x1A, 0x1B, 0x1C, 0x1D, 0x7B, 0x7C, 0x7D, 0x7E, 0x43, 0x44 };
    if (TELE_T || CART_RIDE || KEY_NEW == 0 || JUMP || CLIMB || FLOOR == 0) goto done;
    if (SCRIPT != 2 && SCRIPT != 0) goto done;
    uint8_t a = FOOT_C & 0x7F;
    for (uint8_t i = 0; i < sizeof nokey; ++i) if (a == nokey[i]) goto done;
    if (a < 7) goto done;
    a = KEY;
    if (a == 0x1C) return;       /* Esc — пауза в VBI */
    if (a == 0x3A) dynamite_place();
    if (a == 0x21) blaster();
    if (a == 0x38) flare_fire();
done:
    KEY_NEW = 0;
}

/* ------------------------------------------------------- события карты */
/* $2D54: лестница из $E5 (оверлей 2), после символа $DC */
void bridge1(void)
{
    if (map_rd(0x4000) == 0 || (FRAME & 3)) return;
    uint8_t x = zp[0xBC];
    if (x == 0)
    {
        if (zp[0xD3] == 0) return;
        if (zp[0xAB] != 0x78 || zp[0xAC] != 0x56) return;
        wr(0x5679, 0xDC);
        ++zp[0xD3];
        x = 0x17;
    }
    uint16_t p = (uint16_t)(T(0x2D9B)[x] | (T(0x2D9B)[x - 1] << 8));
    --x;
    wr(p, 0xE5);
    if (x) --x;
    zp[0xBC] = x;
}

/* $2DB3: сокровище — убрать стену и начать финал */
void bridge2(void)
{
    if (map_rd(0x4000) == 0 || (FRAME & 3)) return;
    uint8_t x = zp[0xBD];
    if (x == 0)
    {
        if (zp[0xAB] != 0xA4 || zp[0xAC] != 0x82) return;
        if (WIN_T == 0)
        {
            WIN_T = 4;
            uint8_t c = 0;
            M(0x34FD) = bcd_add(M(0x34FD), 6, &c);
        }
        x = 0x2F;
    }
    uint16_t p = (uint16_t)(T(0x2DFF)[x] | (T(0x2DFF)[x - 1] << 8));
    --x;
    wr(p, 0);
    if (x) --x;
    zp[0xBD] = x;
}

/* $2E2F: взрыв динамита */
void dynamite_update(void)
{
    if (DYN_T == 0) return;
    fuse_anim();
    if (--DYN_T != 0) return;
    uint16_t p = (uint16_t)((uint8_t)(zp[0xBF] + 1) | (zp[0xC0] << 8));
    if (rd(p) != 0x1E)
    {
        p = (uint16_t)(p - 4);
        if (rd(p) != 0x1E) goto fuse;
    }
    wr(p + 2, 0);
    wr(p + 1, 0);
    wr(p, 0);
    p = (uint16_t)(p - 0x67);
    wr(p, 0);
fuse:
    wr(ZW(0xBF), 0);
    fuse_reset();
    uint8_t d;
    if (PX >= zp[0xC1]) d = (uint8_t)(PX - zp[0xC1]);
    else d = (uint8_t)(zp[0xC1] - PX);
    if (d >= 0x0D) return;
    if (PY >= zp[0xC2]) d = (uint8_t)(PY - zp[0xC2]);
    else d = (uint8_t)(zp[0xC2] - PY);
    if (d >= 0x14) return;
    die();
}

/* $2EAC: двери $6A/$EA открываются ключами */
void doors(void)
{
    uint16_t p = ZW(0xB2);
    uint8_t a = rd(p);
    if (a == 0) return;
    if (a == 0xEA)
    {
        if (KEYS2 == 0) return;
        --KEYS2;
    }
    else if (a == 0x6A)
    {
        if (KEYS1 == 0) return;
        --KEYS1;
    }
    else return;
    SND[2] = 0x11;
    p = (uint16_t)(p + 0x68);
    for (int8_t x = 4; x >= 0; --x)
    {
        a = rd(p);
        if (a == 0x6A || a == 0xEA) wr(p, 0);
        p = (uint16_t)(p - 0x68);
    }
    if (map_rd(0x4000) == 0) return;
    if (zp[0xB3] != 0x76) return;
    if (zp[0xB2] != 0x66 && zp[0xB2] != 0xCE) return;
    for (uint8_t x = 0x24; x; x = (uint8_t)(x - 2))
    {
        p = (uint16_t)(T(0x2F32)[x] | (T(0x2F32)[x - 1] << 8));
        a = 0;
        if (x < 0x0D) a = 0x6A;
        wr(p, a);
    }
}

/* $2F72: бластер действует на призрака */
void blaster_update(void)
{
    if (BLAST_T == 0) return;
    if (--BLAST_T == 0) ANIM_T = 3;
    if (GH_ON == 0) return;
    uint8_t a, x;
    if (PX >= P2X)
    {
        a = (uint8_t)(PX - P2X);
        x = 1;
    }
    else
    {
        a = (uint8_t)(P2X - PX);
        x = 0;
    }
    if (a >= 0x14)
    {
        if (x != FACE) return;
        if (a >= 0x3C) return;
    }
    GH_FX = 0x01;
    GH_FX_T = 0x18;
}

/* $2FAC: воздух убывает раз в 128 кадров */
void air_update(void)
{
    if (WIN_T || AIR == 0) return;
    if ((FRAME & 0x7F) == 0) --AIR;
}

/* $3016: переход через запертую дверь */
static void teleport_start(void)
{
    bat_off();
    SCRUP = 0x18;
    TELE_T = 0x40;
    PX = PX2 = 0;
    BOUNCE = 1;
}

/* $2FBD */
void teleport_update(void)
{
    if (JUMP) return;
    if (TELE_T)
    {
        if (--TELE_T != 0) return;
        ANIM_T = 3;
        if (TELE_X)
        {
            PX = PX2 = TELE_X;
        }
        BOUNCE = 0;
        TELE_X = 0;
        checkpoint();
        return;
    }
    uint8_t a = zp[0xAB], y = zp[0xAC];
    if (a == 0xF1 && y == 0x79)
    {
        if (KEYS1 == 0) return;
        --KEYS1;
        TELE_X = (uint8_t)(PX - 0x0A);
        teleport_start();
        return;
    }
    if (a == 0xE4 && y == 0x77)
    {
        if (KEYS1 == 0) return;
        --KEYS1;
        TELE_X = PX;
        teleport_start();
    }
}

/* $302B */
void random_item(void)
{
    uint8_t a = random8();
    if (a < 0x40) ++FLARES;
    else if (a < 0x80) ++DYNAMITE;
    else ++LIVES;
}

/* $3043 */
void ghost_fx_update(void)
{
    if (GH_FX_T == 0) return;
    if (GH_FX_T == 1) ghost_off();
    --GH_FX_T;
}

/* $3051: финал — переливы цвета, затем экран победы */
void victory_update(void)
{
    if (WIN_T == 0) return;
    if (WIN_T == 4)
    {
        DYN_T = 0x80;
        SND[2] = 0x12;
    }
    if (GH_ON) ghost_off();
    if (BAT_ON) bat_off();
    --PF0COL;
    SND[3] = 0x15;
    if (FRAME) return;
    if (--WIN_T) return;
    for (uint8_t x = 0; x < 4; ++x) hposp[x] = hposm[x] = 0;
    for (uint8_t x = 0; x < 8; ++x) pokey[x] = 0;
    victory_screen();
    restart = 1;
}

/* ------------------------------------------------------- лифт уровня 1 */
/* $3204: кабина лифта в строках row..row+6, столбцы $19-$1B */
void lift2_draw(uint8_t row)
{
    LIFT2_ROW = row;
    uint8_t x = 0;
    for (int8_t k = 6; k >= 0; --k, ++x)
    {
        uint16_t p = (uint16_t)(rowtab[(uint8_t)(row + k)] + 0x19);
#ifdef HOST
        map_wr(p, T(0x329A)[x]);
        map_wr(p + 1, T(0x32A1)[x]);
        map_wr(p + 2, T(0x32A8)[x]);
#else
        map_wr3(p, T(0x329A)[x], T(0x32A1)[x], T(0x32A8)[x]);
#endif
    }
}

/* $3152: лифт уровня 1 (оверлей 0) — вверх/вниз, стоя на символах $43/$44 */
#ifdef HOST   /* на БК — hiasm.s (глифы — только при смене фазы) */
void lift2_update(void)
{
    if (map_rd(0x4000) || TELE_T) return;
    uint8_t x = LIFT2_PH, y = LIFT2_ROW;
    if (FRAME & 1)
    {
        zp[0xDE] = 0;
        if (PROBE_C != 0x44 && PROBE_C != 0x43) return;
        if ((JOY & 0x0C) ^ 0x0C) return;
        if (JUMP) return;
        if (((JOY & 3) ^ 3) == 0) return;
        checkpoint();
        zp[0xDE] = 1;
        x = LIFT2_PH;
        if (JOY & 1)
        {
            if (JOY & 2) return;
            if ((int8_t)--x < 0)
            {
                if (y >= 0x8E) return;
                lift2_draw((uint8_t)(y + 1));
                x = 7;
            }
        }
        else if (++x == 8)
        {
            if (y == 0x0A) return;
            lift2_draw((uint8_t)(y - 1));
            x = 0;
        }
    }
    LIFT2_PH = x;
    cs_touchk(0x40, 11);
    uint8_t *d = CSP(0x3E00);
    for (uint8_t k = 0; k < 8; ++k, ++x)
    {
        d[k] = T(0x323B)[x];
        d[k + 0x08] = T(0x3243)[x];
        d[k + 0x10] = T(0x324B)[x];
        d[k + 0x18] = T(0x3253)[x];
        d[k + 0x20] = T(0x325B)[x];
        d[k + 0x28] = T(0x3263)[x];
        d[k + 0x30] = T(0x326B)[x];
        d[k + 0x38] = T(0x3273)[x];
        d[k + 0x40] = T(0x327B)[x];
        d[k + 0x48] = T(0x3283)[x];
        d[k + 0x50] = T(0x328B)[x];
    }
}
#endif

/* $32AF: вспышка фона при взрыве */
void flash_update(void)
{
    if (DYN_T == 1) FLASH_T = 0x40;
    uint8_t x = FLASH_T;
    if (x == 0) return;
    FLASH_T = --x;
    BKCOL = T(0x32CA)[x & 7];
}

/* $32D2: выход с уровня — экран «NOW ENTERING THE ...» */
void level_check(void)
{
    uint8_t x = LEVEL;
    if (x)
    {
        if (zp[0xAC] != T(0x3403)[x]) return;
        uint8_t a = T(0x3402)[x];
        if (a >= zp[0xAB]) return;
        if ((uint8_t)(a + 3) < zp[0xAB]) return;
    }
    for (x = 0; x < 4; ++x) hposp[x] = hposm[x] = 0;
    for (x = 0; x < 8; ++x) pokey[x] = 0;
    uint8_t *t = T(0x3477);
    for (int8_t y = 0x40; y >= 0; --y) t[y] = 0;
    for (uint8_t y = 0; y < 8; ++y) t[y] = T(0x340E)[(uint8_t)(LEVEL << 2) + y];
    if (LEVEL)
    {
        ++LIVES;
        uint8_t a = LEVEL >> 1, c = 0;
        M(0x34FD) = bcd_add(a, M(0x34FD), &c);
        M(0x34BD) = (uint8_t)(T(0x0B32)[a] | 0x80);
        for (int8_t y = 0x2F; y >= 0; --y) T(0x3488)[y] = T(0x34B8)[y];
    }
    if (LEVEL == 4)
    {
        level_screen(0);
        load_overlay(2);
        for (uint8_t i = 0; i < 8; ++i) CSP(0x3C60)[i] = T(0x33FA)[i];   /* $33EE */
        cs_touchk(0x0C, 1);
        ghost_off();
        clear_player();
        ZWS(0x90, 0x0B68);
        for (int8_t i = 0x13; i >= 0; --i) zp[0x61 + i] = T(0x2A78)[i];
    }
    else level_screen(1);
    LEVEL = (uint8_t)(LEVEL + 2);
    checkpoint();
}

/* ------------------------------------------------------------ старт, VBI, DLI */
void game_start(void)
{
    load_overlay(0);
    for (uint16_t i = 0x60; i < 0x100; ++i) zp[i] = 0;
    for (uint16_t i = 0; i < sizeof pm; ++i) pm[i] = 0;
    pmchg = PMC_ALL;
    ++pmgen[0];
    ++pmgen[1];
    for (int8_t x = 0x13; x >= 0; --x) zp[0x61 + x] = T(0x2A78)[x];
    vscrol = 0;
    for (uint8_t x = 0; x < 4; ++x) colpm[x] = T(0x2A29)[x];
    LIVES = 4;
    ZWS(0x90, 0x0B68);
    CART_X = 0xA6;
    CART_HALF = 1;
    zp[0x8F] = 6;
    PF0COL = 0x26;
    M(0x34FD) = M(0x34FE) = M(0x34FF) = 0;
    M(0x1240) = M(0x1241) = 0;
    for (int8_t x = 0x13; x >= 0; --x) SND_ID[x] = 0;
    dl_update();
    clear_player();
    checkpoint();
    level_check();
    main_frame = FRAME;
}

#ifdef HOST   /* на БК — hidisp.s (проверки процедур — до вызова) */
/* $2B65: немедленный VBI */
void game_vbi(void)
{
    uint8_t save[7];
    for (uint8_t i = 0; i < 7; ++i) save[i] = zp[0xE2 + i];
    if (HIT_CLR)
    {
        HIT_CLR = 0;
        hitclr();
    }
    hscroll_step();
    hposp[0] = hposp[1] = PX;
    hposp[2] = P2X;
    hposp[3] = P3X;
#ifndef HOST
    if (SCROLLING)  /* шаги 2..40 перехода: логика стоит (FRAME тот же — game_main пропускается) */
    {
        dl_update();
        sound_update();
        goto out;
    }
#endif
    if (PAUSE == 0)
    {
        smooth_scroll();
        dl_update();
        jump_update();
        ++FRAME;
        JOY = porta;
        TRIG = trig0;
    }
    level_check();
    gameover_tick();
    if (M(0x1241) == 0 && KEY_NEW && KEY == 0x1C)
    {
        KEY_NEW = 0;
        PAUSE ^= 1;
    }
    if (PAUSE && M(0x1240) == 0) pokey[1] = pokey[3] = pokey[5] = pokey[7] = 0;
#ifndef HOST
out:
#endif
    for (uint8_t i = 0; i < 7; ++i) zp[0xE2 + i] = save[i];
}

/* $2AFF: тело главного цикла (после смены FRAME) */
void game_main(void)
{
    if (FRAME == main_frame) return;
    main_frame = FRAME;
    missiles_update();
    flare_update();
    bat_update();
    cart_update();
    pickup();
    anim_0fc6();
    jump_start();
    hscroll_check();
    ghost_update();
    ghost_fx_update();
    sound_update();
    sound_ch0();
    anim_2f30();
    anim_2463();
    anim_2511();
    anim_27bd();
    anim_water();
    keys();
    bridge1();
    bridge2();
    dynamite_update();
    doors();
    air_update();
    blaster_update();
    teleport_update();
    script_update();
    status_update();
    respawn_tick();
    flash_update();
    sound_ch1();
    victory_update();
}

/* $2C22: DLI в конце игрового поля */
void game_dli(void)
{
    for (uint8_t x = 0; x < 4; ++x) hposp[x] = hposm[x] = 0xF0;
    if (PAUSE) return;
#ifndef HOST
    if (SCROLLING) return;
#endif
    uint8_t save[7];
    for (uint8_t i = 0; i < 7; ++i) save[i] = zp[0xE2 + i];
    lift2_update();
    lift_update();
    anim_7b7c();
    probe_env();
    player_anim();
    collisions();
    for (uint8_t i = 0; i < 7; ++i) zp[0xE2 + i] = save[i];
}
#endif
