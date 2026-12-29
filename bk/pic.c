/*
 * Оверлей PIC (страница PG_PIC, 0140000): заставка $35C3 и экран правил.
 * Строки — в КОИ-8; шрифт ПЗУ рисует кириллицу прописными, буквы «ё» в нём нет.
 */
#include "text.h"
#include "tools.h"
#include "pic.h"
#include "plat.h"
#include "atari.h"

void timer_start(void);   /* main.c */
uint8_t frame_end(void);

extern char hs_txt[];   /* main.c: рекорд */

#define STR_(x) #x
#define STR(x) STR_(x)

/* ------------------------------------------------- новогодняя ёлка справа от картинки */
#include "gen/tree.c"
constexpr uint8_t TREE_X = 216;     /* кратно 4: крона — байтами; середина — точка 230 */
constexpr uint8_t TREE_Y = 166;
constexpr uint8_t LAMP_T = 12;      /* кадров на шаг бегущего огня */
/* мигать: на заставке, не на правилах. Начальные значения не 0 — иначе попадут в bss,
   а его в оверлее никто не обнуляет */
static uint8_t tree_on = 1, tree_cnt = 1, tree_ph = 1;
static const uint8_t fill[4] = { 0, 0125, 0252, 0377 };

static void pset(uint8_t x, uint8_t y, uint8_t c)
{
    static const uint8_t pm[4] = { 3, 014, 060, 0300 };
    volatile uint8_t *p = VADDR(y, x >> 2);
    uint8_t m = pm[x & 3];
    *p = (uint8_t)((*p & ~m) | (fill[c] & m));
}

/* цвета: крона, звезда, ствол; лампочки — 2 цвета и «погасла» (цвет кроны). Палитра 11 —
   голубой, жёлтый, красный (зелёного нет: ель голубая), БК-0010 — синий, зелёный, красный */
static const uint8_t *tree_col(void)
{
    static const uint8_t c11[7] = { 0, 1, 2, 3, 2, 3, 1 }, c10[7] = { 0, 2, 3, 3, 1, 3, 2 };
    return is_bk11 ? c11 : c10;
}

/* лампочка — 2 точки в одном байте двух строк; раз в LAMP_T кадров, должно быть много
   короче кадра: иначе музыка заставки теряет кадры */
static void tree_lamps(void)
{
    const uint8_t *col = tree_col() + 4;
    for (uint8_t i = 0; i < TREE_NL; ++i)
    {
        uint8_t f = tree_lf[i], k = (uint8_t)(tree_ph + (f & 3)), m = 017;
        if (k >= 3) k -= 3;
        if (f & 4) m = 0360;
        uint8_t v = (uint8_t)(fill[col[k]] & m);
        volatile uint8_t *p = VADDR(TREE_Y, TREE_X >> 2) + tree_lo[i];
        p[0] = (uint8_t)((p[0] & ~m) | v);
        p[64] = (uint8_t)((p[64] & ~m) | v);
    }
}

static void tree_draw(void)
{
    const uint8_t *col = tree_col();
    const uint8_t *t = tree_pix;
    for (uint8_t y = 0; y < TREE_H; ++y)
    {
        volatile uint8_t *p = VADDR(TREE_Y + y, TREE_X >> 2);
        for (uint8_t n = TREE_W / 4; n; --n)
        {
            uint8_t b = *t++, o = 0;
            for (uint8_t q = 4; q; --q, b = (uint8_t)(b << 2))   /* в байте БК левая точка — младшие разряды */
                o = (uint8_t)((o >> 2) | (col[b >> 6] << 6));
            *p++ = o;
        }
    }
    for (uint8_t j = 0; j < 5; ++j)     /* год — под ёлкой, в строке подписи */
    {
        uint16_t w = tree_year[j];
        for (uint8_t x = 0; x < YEAR_W; ++x, w = (uint16_t)(w << 1))
            if (w & 0100000) pset((uint8_t)(TREE_X + 14 - YEAR_W / 2 + x), (uint8_t)(242 + j), C_GREEN);
    }
    tree_ph = 0;
    tree_cnt = LAMP_T;
    tree_lamps();
    tree_on = 1;
}

/* строка ANTIC 2 на полосе PF2: жёлтые знаки на красном */
static void band_text(uint8_t y, uint8_t xb, const char *s)
{
    for (; *s; ++s, xb += 2)
    {
        volatile uint16_t *p = (volatile uint16_t *)VADDR(y, xb);
        text_at((volatile uint8_t *)p, (const char[]){ *s, 0 }, C_BLUE);
        for (uint8_t r = 10; r; --r, p += 32) *p = (uint16_t)~*p;
    }
}

/* DL_Title: 24 пустые строки, картинка ANTIC E 160x161 ($A000, $B000), 5 строк ANTIC 2 */
constexpr uint8_t PIC_Y = 32;
constexpr uint8_t PIC_XB = 12;
constexpr uint8_t BAND_Y = PIC_Y + 161;

void pic_title(void)
{
    vram_clear();
    const uint16_t *src = (const uint16_t *)0120000;    /* INTRO.DAT в этой же странице */
    for (uint8_t y = 0; y < 161; ++y)
    {
        volatile uint16_t *d = (volatile uint16_t *)VADDR(PIC_Y + y, PIC_XB);
        for (uint8_t k = 20; k; --k) *d++ = *src++;
        __asm__("" : "+r"(src));
    }
    for (uint8_t y = 0; y < 40; ++y)
    {
        volatile uint16_t *d = (volatile uint16_t *)VADDR(BAND_Y + y, PIC_XB);
        for (uint8_t k = 20; k; --k) *d++ = 0177777;
    }
    /* TitleText2: START на БК — пробел или кнопка джойстика */
    band_text(BAND_Y + 7, PIC_XB + 2, "ПРОБЕЛ-начало игры");
    band_text(BAND_Y + 23, PIC_XB + 6, "Рекорд ");
    band_text(BAND_Y + 23, PIC_XB + 20, hs_txt);
    text_at(VADDR(BAND_Y + 46, 20), "PRCODER, 2026", C_GREEN);
    text_at(VADDR(BAND_Y + 46, 2), "V" STR(VERSION), C_GREEN);
    tree_draw();
}

/* строка экрана правил: y — строка точек, x — знакоместо (0..31); цвета — для палитры заставки */
struct line
{
    uint8_t y, x, c;
    const char *s;
};

static const struct line rules[] = {
    { 1, 10, C_GREEN, "Правила игры" },
    { 15, 0, C_BLUE, "Спуститесь на дно пещеры за" },
    { 25, 0, C_BLUE, "сокровищем. Собирайте ключи," },
    { 35, 0, C_BLUE, "динамит, ракеты, ценности и" },
    { 45, 0, C_BLUE, "баллоны с воздухом - воздух все" },
    { 55, 0, C_BLUE, "время убывает. Дверь открывает" },
    { 65, 0, C_BLUE, "ключ ее цвета. Призрака прогонит" },
    { 75, 0, C_BLUE, "бластер (он тратит воздух)," },
    { 85, 0, C_BLUE, "летучих мышей - ракета, скалу" },
    { 95, 0, C_BLUE, "взорвет динамит: отойдите" },
    { 105, 0, C_BLUE, "подальше! Опасны падение с" },
    { 115, 0, C_BLUE, "высоты, пар и помет мышей." },
    { 130, 11, C_GREEN, "Управление" },
    { 144, 0, C_RED, "<- ->" }, { 144, 12, C_BLUE, "идти" },
    { 154, 0, C_RED, "Вверх" }, { 154, 12, C_BLUE, "прыжок на месте" },
    { 164, 0, C_RED, "Вверх, вниз" }, { 164, 12, C_BLUE, "лезть по веревке" },
    { 174, 0, C_RED, "АР2 + <- ->" }, { 174, 12, C_BLUE, "прыжок в сторону" },
    { 184, 0, C_RED, "Пробел" }, { 184, 12, C_BLUE, "бластер" },
    { 194, 0, C_RED, "Y" }, { 194, 2, C_BLUE, "динамит" },
    { 194, 12, C_RED, "F" }, { 194, 14, C_BLUE, "ракета" },
    { 194, 22, C_RED, "СБР" }, { 194, 26, C_BLUE, "пауза" },
    { 209, 0, C_BLUE, "Джойстик, мышь: кнопка 1 -" },
    { 219, 0, C_BLUE, "прыжок, 2 - бластер, 2 с ручкой" },
    { 229, 0, C_BLUE, "вниз - динамит, вверх - ракета." },
    { 244, 0, C_GREEN, "Пробел или кнопка - начать игру" },
};

void pic_rules(void)
{
    static const uint8_t bk10[4] = { 0, C_GREEN, C_RED, C_RED };    /* без палитры синий тёмен */
    tree_on = 0;
    vram_clear();
    for (const struct line *l = rules; l < rules + sizeof rules / sizeof rules[0]; ++l)
        text_at(VADDR(l->y, l->x << 1), l->s, is_bk11 ? l->c : bk10[l->c]);
}

/* ---------------------------------------------------------------- музыка заставки $360F */
extern const uint8_t title_tab[];   /* $3701-$392E (gen/ttab.c) */
#define TT(a) (title_tab + ((a) - 0x3701))
#define T_ENV  zp[0x89]             /* делитель спада громкости */
#define T_DUR  (zp + 0x8A)          /* $8A-$8D: длительности нот голосов */
#define T_DIV  zp[0x8E]             /* делитель темпа */
#define T_AUDC (zp + 0x91)          /* $91-$94: AUDC голосов */
static const uint8_t *t_ptr = title_tab;   /* $8F/$90; bss оверлея не обнуляется */

static void mus_init(void)          /* $360F */
{
    t_ptr = TT(0x3753);
    T_DIV = 1;
    for (uint8_t x = 0; x < 4; ++x) T_DUR[x] = 1;
    for (int8_t x = 8; x >= 0; --x)
    {
        pokey[x] = 0;
        zp[0x91 + x] = 0;
    }
}

/* $369B: событие мелодии; 0 — конец, мелодия начата заново (выход и из $3637) */
static uint8_t mus_event(void)
{
    uint8_t x = t_ptr[0], a = t_ptr[1];
    if (a == 0xFF)
    {
        mus_init();
        return 0;
    }
    uint8_t y = (uint8_t)((a >> 6) << 1);   /* голос — разряды 7..6 */
    pokey[y] = TT(0x3701)[x];
    uint8_t c = TT(0x3743)[(a & 0x30) >> 4];
    if (x < 0x17) c |= 0xC0;
    else c |= 0xA0;
    pokey[y + 1] = c;
    y >>= 1;
    T_AUDC[y] = c;
    T_DUR[y] = TT(0x3747)[a & 15];
    /* $36E7: (D3ADC[$4065] + 7) & $FE пишется в $3FD7+[$4065] — в набор символов или
       карту; GameStart загружает их заново, поэтому здесь опущено */
    t_ptr += 2;
    return 1;
}

static void mus_frame(void)         /* $3637 */
{
    pokey[8] = 0;
    if (--T_DIV == 0)
    {
        T_DIV = 4;
        for (uint8_t i = 0; i < 4; ++i)
            if (--T_DUR[i] == 0 && !mus_event()) return;
    }
    if ((int8_t)--T_ENV >= 0) return;
    T_ENV = 4;
    for (uint8_t y = 0; y < 4; ++y)
    {
        if (T_DUR[y] >= 9) continue;
        uint8_t a = T_AUDC[y];
        if ((a & 15) == 0) continue;
        a = (uint8_t)((a & 0xF0) | ((a & 15) - 1));
        pokey[(y << 1) + 1] = a;
        T_AUDC[y] = a;
    }
}

/* заставка, правила: до нового нажатия пробела или кнопки джойстика (мыши), с музыкой
   (init — мелодия сначала) */
void pic_wait(uint8_t init)
{
    if (init) mus_init();
    uint8_t held = 1;               /* кнопка, нажатая на прошлом экране, — не старт */
    KEY_NEW = 0;
    timer_start();
    for (;;)
    {
        frame_end();
        if (tree_on && --tree_cnt == 0)
        {
            tree_cnt = LAMP_T;
            if (++tree_ph == 3) tree_ph = 0;
            tree_lamps();
        }
        mus_frame();
        sound_out();
        input_frame();
        if (KEY_NEW && KEY == 0x21) break;      /* пробел, кнопка 2 */
        if (trig0 || kdir) held = 0;            /* прыжок от стрелки — не кнопка 1 */
        else if (!held) break;
    }
}
