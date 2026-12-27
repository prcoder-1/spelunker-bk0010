/*
 * Ввод: клавиатура БК и джойстик/мышь «Марсианка» на порту 0177714 -> PORTA, TRIG0,
 * команды как KBCODE Atari ($B8/$B9).
 * Клавиатура БК не повторяет код при удержании: стрелка запоминается и действует,
 * пока нажата хоть одна клавиша (0177716, разряд 6 = 0); прыжок — несколько кадров.
 */
#include "plat.h"

constexpr uint8_t JUMP_FRAMES = 8;

static uint8_t kdir;      /* направление от стрелок: биты PORTA (1 — нажато) */
static uint8_t kjump;     /* кадров кнопки прыжка */

/* код клавиши БК -> KBCODE Atari (0 — не команда) */
static uint8_t command(uint8_t c)
{
    if (c >= 0340) c = (uint8_t)(c - 040);   /* строчные кириллица -> прописные */
    if (c >= 0141 && c <= 0172) c = (uint8_t)(c - 040);
    switch (c)
    {
    case 'B': case 0342: return 0x21;   /* Б — Phantom Blaster */
    case 'D': case 0344: return 0x3A;   /* Д — динамит */
    case 'F': case 0346: return 0x38;   /* Ф — вспышка */
    case 'P': case 0360: return 0x1C;   /* П — пауза */
    default: return 0;
    }
}

#ifdef TESTMODE
/* проверка сборок: ввод по сценарию от номера игрового кадра, без клавиатуры */
uint16_t tframe;
static uint16_t tr = 1;
static uint8_t thold, tdir;

static uint8_t trnd(void)
{
    uint16_t r = tr;
    r ^= (uint16_t)(r << 7);
    r ^= (uint16_t)(r >> 9);
    r ^= (uint16_t)(r << 8);
    tr = r;
    return (uint8_t)r;
}

void input_frame(void)
{
    static const uint8_t dirs[8] = { 0, 4, 8, 1, 2, 4, 8, 0 };
    ++tframe;
    if (thold == 0)
    {
        thold = (uint8_t)(5 + (trnd() & 63));
        tdir = dirs[trnd() & 7];
    }
    --thold;
    porta = (uint8_t)(0xFF ^ tdir);
    trig0 = 1;
    if ((trnd() & 31) == 0) trig0 = 0;
    uint8_t r = trnd(), k = 0;
    if (r == 1) k = 0x3A;
    else if (r == 2) k = 0x38;
    else if (r == 3) k = 0x21;
    if (k)
    {
        KEY = k;
        KEY_NEW = 0xFF;
    }
}
#else
void input_frame(void)
{
    volatile uint16_t *kst = (volatile uint16_t *)0177660;
    uint8_t fresh = 0;
    if (*kst & 0200)
    {
        fresh = 1;
        uint8_t c = *(volatile uint8_t *)0177662;
        switch (c)
        {
        case 010: kdir = 4; break;    /* влево */
        case 031: kdir = 8; break;    /* вправо */
        case 032: kdir = 1; break;    /* вверх */
        case 033: kdir = 2; break;    /* вниз */
        case 040: case 012: kjump = JUMP_FRAMES; break;
        default:
        {
            uint8_t k = command(c);
            if (k)
            {
                KEY = k;
                KEY_NEW = 0xFF;
            }
        }
        }
    }
    /* клавиши отпущены; разряд опускается позже, чем приходит код (дребезг) — не в кадре нажатия */
    if (!fresh && (*(volatile uint16_t *)0177716 & 0100))
    {
        kdir = 0;
        kjump = 0;
    }
    uint8_t d = kdir, fire = 0;
    if (kjump)
    {
        --kjump;
        fire = 1;
    }
    /* джойстик «Электроника» и мышь: 1 вверх, 2 вправо, 4 вниз, 010 влево, кнопки 020..0200 */
    uint8_t j = *(volatile uint8_t *)0177714;
    if ((j & 5) != 5 && (j & 012) != 012)
    {
        if (j & 1) d |= 1;
        if (j & 4) d |= 2;
        if (j & 010) d |= 4;
        if (j & 2) d |= 8;
        if (j & 0360) fire = 1;
    }
    porta = (uint8_t)(0xFF ^ d);
    trig0 = 1;
    if (fire) trig0 = 0;
}
#endif
