/*
 * Оверлей PIC (страница PG_PIC, 0140000): заставка $35C3 и экран правил.
 * Строки — в КОИ-8; шрифт ПЗУ рисует кириллицу прописными, буквы «ё» в нём нет.
 */
#include "text.h"
#include "tools.h"
#include "pic.h"

extern char hs_txt[];   /* main.c: рекорд */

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
    const uint16_t *src = (const uint16_t *)0120000;    /* TITLE в этой же странице */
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
    { 194, 0, C_RED, "D" }, { 194, 2, C_BLUE, "динамит" },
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
    vram_clear();
    for (const struct line *l = rules; l < rules + sizeof rules / sizeof rules[0]; ++l)
        text_at(VADDR(l->y, l->x << 1), l->s, is_bk11 ? l->c : bk10[l->c]);
}
