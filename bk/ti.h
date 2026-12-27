#pragma once
#include <stdint.h>

/*
 * Оверлей TI в окне 0120000 страницы PG_TITLE: вывод игрового поля, спрайтов и строки
 * состояния, модель столкновений, заставка. Ядро зовёт его через эту таблицу (tihdr.s)
 * после page(PG_TITLE) и возвращает PG_GAME. Данные образа Atari (страница PG_GAME)
 * отсюда не видны: ядро копирует нужное в свои буферы (want, stat_txt).
 */
struct ti_ops
{
    void (*init)();               /**< bss оверлея, таблицы цветов, палитра */
    void (*frame)(uint8_t draw);  /**< столкновения кадра и вывод */
};
#define TI ((const struct ti_ops *)0120000)

/* rflags: что пересчитать в TI */
enum : uint8_t
{
    RF_FETCH = 1,   /**< (ядро) заново прочитать видимую карту */
    RF_FULL = 2,    /**< перерисовать всё поле */
    RF_STATUS = 4,  /**< перерисовать строку состояния */
    RF_ANIM = 8,    /**< заново построить amask по want (после fetch) */
    RF_CHARS = 16,  /**< сменился набор символов: флаги цветов для столкновений */
    RF_ALIST = 32,  /**< заново построить списки клеток анимированных символов по amask */
};
extern uint8_t rflags;
extern uint8_t dirty[24 * 6];
extern uint8_t amask[24 * 6];   /**< (ядро) клетки, где может стоять анимированный символ */
extern uint8_t drow[24], arow[24]; /**< в строке есть биты dirty / amask */
extern uint8_t stat_part;       /**< обновлённая часть stat_txt: строка 0..3, 4 — вся */
extern uint8_t stat_txt[168];
