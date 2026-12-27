#pragma once

/*
 * Оверлей PIC в окне страницы PG_PIC с 0140000, за картинкой заставки: вывод заставки,
 * экран правил и перевод регистров POKEY в AY. Ядро зовёт его через эту таблицу
 * (pichdr.s) после page(PG_PIC) и возвращает свою страницу. bss оверлея не обнуляется:
 * переменные — только в .data.
 */
struct pic_ops
{
    void (*title)(void);  /**< картинка заставки и полоса с текстом и рекордом (hs_txt) */
    void (*rules)(void);  /**< экран правил и клавиш */
    void (*sound)(void);  /**< регистры POKEY -> AY (picsnd.s) */
};
#define PIC ((const struct pic_ops *)0140000)
