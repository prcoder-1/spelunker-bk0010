#pragma once
#include <stdint.h>

/*
 * Оверлей TI в окне 0120000 страницы PG_TITLE: вывод игрового поля, спрайтов и строки
 * состояния, модель столкновений. Ядро зовёт его через эту таблицу (tihdr.s)
 * после page(PG_TITLE) и возвращает PG_GAME. Данные образа Atari (страница PG_GAME)
 * отсюда не видны: ядро копирует нужное в свои буферы (want, stat_txt).
 */
struct ti_ops
{
    void (*init)();               /**< bss оверлея, таблицы цветов, палитра */
    void (*frame)(uint8_t draw);  /**< столкновения кадра и вывод */
    void (*present)(void);        /**< (кадровое прерывание) отложенный рулон: регистр, строка состояния */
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
    RF_MOVED = 32,  /**< (ядро) fetch: окно карты сдвинулось — сдвинуть отметки или всё заново */
};
extern uint8_t rflags;
extern uint8_t dirty[24 * 6];
extern uint8_t amask[24 * 6];   /**< (ядро) клетки, где может стоять анимированный символ */
extern uint8_t drow[24], arow[24]; /**< в строке есть биты dirty / менялся amask (список acol заново) */
extern uint8_t avis[16];        /**< анимированные символы с клетками на экране (бит на символ) */
extern uint8_t crows[128 * 4];  /**< строки want с анимированным символом (24 разряда на символ, с избытком) */
extern uint16_t lms[24];        /**< адреса строк карты для want */
extern uint8_t wgen;            /**< (ядро) растёт при каждой смене want */
extern uint16_t dlkey;          /**< (ядро) dl_update: SROW | SCOL << 8 последнего DL_Game */
extern int16_t fshift;          /**< (ядро) fetch: сдвиг всех строк на столбцы, 0x7FFF — не сдвиг */
extern uint16_t roll;           /**< рулон экрана (строки), 0 — как после vram_clear */
extern uint16_t sroll;          /**< рулон, при котором нарисована строка состояния */
extern volatile uint8_t vcnt;   /**< кадровые прерывания (БК-0011М) */
extern volatile uint8_t rpend;  /**< рулон ждёт кадрового прерывания */
extern uint8_t rpost;           /**< (TI) рулон отложен до кадрового прерывания */
extern uint8_t stgf, lbf;       /**< (TI) список клеток stg / строки lb ждут TI->present */
extern uint8_t stat_part;       /**< обновлённая часть stat_txt: строка 0..3, 4 — вся */
extern uint8_t stat_txt[168];
