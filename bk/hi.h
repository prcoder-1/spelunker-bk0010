#pragma once
#include <stdint.h>

/*
 * Оверлей HI (логика игры) в окне 0120000 страницы PG_GAME. Ядро зовёт его только
 * через эту таблицу (hihdr.s) при включённой PG_GAME; сам HI зовёт функции ядра по
 * символам (линкуется с -R kernel.out). Общие переменные — только в ядре.
 */
struct hi_ops
{
    void (*init)();   /**< обнулить bss оверлея — один раз после загрузки */
    void (*start)();  /**< GameStart до главного цикла */
    void (*vbi)();    /**< VBI */
    void (*main)();   /**< тело главного цикла (если FRAME сменился) */
    void (*dli)();    /**< DLI */
    void (*sound)();  /**< регистры POKEY -> AY (hiasm.s) */
    void (*rprep)(uint8_t draw); /**< адреса строк DL_Game сменились -> RF_FETCH; часть строки состояния -> stat_txt */
};
#define HI ((const struct hi_ops *)0120000)
