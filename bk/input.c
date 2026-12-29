/*
 * Ввод: клавиатура БК и джойстик/мышь «Марсианка» на порту 0177714 -> PORTA, TRIG0,
 * команды как KBCODE Atari ($B8/$B9).
 * Контроллер клавиатуры видит одну клавишу и не повторяет код: стрелка запоминается и
 * действует, пока клавиша нажата (0177716, разряд 6 = 0); прыжок — несколько кадров.
 * Разряд 6 — RC-цепь подавления дребезга ВП1-014: опускается позже прерывания (на БК-0011М
 * замерено ~6 мс, на других машинах и клавишах больше), поэтому после кода стрелка держится,
 * пока разряд не покажет нажатие, но не дольше TAP_FRAMES кадров (клавиша отпущена раньше),
 * а потом снимается, только когда разряд REL_FRAMES кадров подряд во всех чтениях «отпущено».
 * Время — по концам кадров (ftick), а не по вызовам: при переходе в соседнюю комнату вызовы
 * идут через несколько мс. Код другой клавиши значит, что стрелка отпущена.
 * С другой клавишей работает только АР2, а заметна она лишь по вектору прерывания
 * (0274 вместо 060): прерывание клавиатуры разрешено в 0177660 и принимается в коротком
 * окне PSW = 0 раз в кадр. АР2 + стрелка — прыжок в сторону стрелки, стрелка вверх — и прыжок
 * на месте.
 */
#include "plat.h"
#include "tools.h"

constexpr uint8_t JUMP_FRAMES = 8;
constexpr uint8_t TAP_FRAMES = 8;
constexpr uint8_t REL_FRAMES = 2;

uint16_t psw_run = 0340;  /* PSW игры: БК-0011М — 0 (кадровое прерывание), БК-0010 — 0340 */
uint8_t kdir;             /* направление от стрелок: биты PORTA (1 — нажато) */
static uint8_t kjump;     /* кадров кнопки прыжка */

/* код клавиши БК -> KBCODE Atari (0 — не команда) */
static uint8_t command(uint8_t c)
{
    if (c >= 0340) c = (uint8_t)(c - 040);   /* строчные кириллица -> прописные */
    if (c >= 0141 && c <= 0172) c = (uint8_t)(c - 040);
    switch (c)
    {
    case ' ': return 0x21;              /* пробел — Phantom Blaster */
    case 'Y': case 0371: return 0x3A;   /* Ы — динамит */
    case 'F': case 0346: return 0x38;   /* Ф — вспышка */
    case 014: return 0x1C;              /* СБР — пауза */
    default: return 0;
    }
}

#ifdef TESTMODE
/* проверка сборок: ввод по сценарию от номера игрового кадра, без клавиатуры */
uint16_t tframe;

void input_init(void) {}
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
volatile uint8_t kcode;     /* код из прерывания клавиатуры, | 0200 — по вектору 0274 */
volatile uint8_t kgot;
void kint060(void);
void kint274(void);
void kintrti(void);
void vsync(void);   /* kasm.s */
asm("	.text\n"
    "_kint060:\n"
    "	movb	@$0177662, _kcode\n"
    "	movb	$1, _kgot\n"
    "	rti\n"
    "_kint274:\n"
    "	movb	@$0177662, _kcode\n"
    "	bisb	$0200, _kcode\n"
    "	movb	$1, _kgot\n"
    "	rti\n"
    "_kintrti:\n"
    "	rti\n");

extern uint8_t ftick;       /* main.c */
static uint8_t kseen;       /* после кода стрелки разряд 6 уже показал нажатие */
static uint8_t kt;          /* ftick кода стрелки, потом — последнего «нажато» */

/* разряд 6 0177716 = 0 хоть в одном из 32 чтений */
static uint8_t key_down(void)
{
    for (uint8_t n = 32; n; --n)
        if (!(*(volatile uint16_t *)0177716 & 0100)) return 1;
    return 0;
}

void input_init(void)
{
    *(volatile uint16_t *)060 = (uint16_t)kint060;
    *(volatile uint16_t *)062 = 0340;
    *(volatile uint16_t *)0274 = (uint16_t)kint274;
    *(volatile uint16_t *)0276 = 0340;
    *(volatile uint16_t *)0100 = (uint16_t)vsync;     /* кадровое БК-0011М (kasm.s) */
    *(volatile uint16_t *)0102 = 0340;
    *(volatile uint16_t *)0270 = (uint16_t)kintrti;
    *(volatile uint16_t *)0272 = 0340;
    (void)*(volatile uint8_t *)0177662;
    *(volatile uint16_t *)0177660 = 0;
    if (is_bk11)    /* кадровое прерывание — всегда, с ним и клавиатура */
    {
        psw_run = 0;
        asm volatile ("mtps $0" ::: "memory");
    }
}

void input_frame(void)
{
    static uint8_t jbtn;      /* вторая кнопка джойстика в прошлом кадре */
    asm volatile ("mtps $0\n\tnop\n\tnop\n\tmtps _psw_run" ::: "memory");
    if (kgot)
    {
        kgot = 0;
        uint8_t c = kcode, c7 = c & 0177, arrow = 1;
        switch (c7)
        {   /* прыжок от ↑ — пока она последняя: ↑, затем ← на верёвке — не прыжок с неё */
        case 010: kdir = 4; kjump = 0; break;    /* влево */
        case 031: kdir = 8; kjump = 0; break;    /* вправо */
        case 032:                     /* вверх: и прыжок на месте, кроме лифта уровня 1 */
            kdir = 1;
            if ((uint8_t)(PROBE_C - 0x43) >= 2) kjump = JUMP_FRAMES;
            break;
        case 033: kdir = 2; kjump = 0; break;    /* вниз */
        default:
        {
            arrow = 0;
            kdir = 0;
            kjump = 0;
            uint8_t k = command(c7);
            if (k)
            {
                KEY = k;
                KEY_NEW = 0xFF;
            }
        }
        }
        if (arrow)
        {
            kseen = 0;
            kt = ftick;
            if (c & 0200) kjump = JUMP_FRAMES;
        }
    }
    if (kdir | kjump)
    {
        uint8_t t = ftick;
        if (key_down())
        {
            kseen = 1;
            kt = t;
        }
        else
        {
            uint8_t lim = TAP_FRAMES;
            if (kseen) lim = REL_FRAMES;
            if ((uint8_t)(t - kt) >= lim)
            {
                kdir = 0;
                kjump = 0;
            }
        }
    }
    uint8_t d = kdir, fire = 0;
    if (kjump)
    {
        --kjump;
        fire = 1;
    }
    /* джойстик и мышь: 1 вверх, 2 вправо, 4 вниз, 010 влево; 020, 040 — прыжок; 0100, 0200 —
       Phantom Blaster, с ручкой вниз — динамит, вверх — вспышка (ручка тогда не двигает) */
    uint8_t j = *(volatile uint8_t *)0177714;
    if ((j & 5) != 5 && (j & 012) != 012)
    {
        if (j & 0300)
        {
            if (!jbtn)
            {
                uint8_t k = 0x21;
                if (j & 4) k = 0x3A;
                else if (j & 1) k = 0x38;
                KEY = k;
                KEY_NEW = 0xFF;
            }
            jbtn = 1;
        }
        else
        {
            jbtn = 0;
            if (j & 1) d |= 1;
            if (j & 4) d |= 2;
            if (j & 010) d |= 4;
            if (j & 2) d |= 8;
        }
        if (j & 060) fire = 1;
    }
    else jbtn = 0;
    porta = (uint8_t)(0xFF ^ d);
    trig0 = 1;
    if (fire) trig0 = 0;
}
#endif
