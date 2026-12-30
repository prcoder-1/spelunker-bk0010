#pragma once
/* Платформа БК-0011М + СМК: функции ядра для логики и главного цикла. */
#include "atari.h"
#include "smk.h"

constexpr uint8_t YOFF = 2;   /**< строка БК = строка развёртки Atari + YOFF */

extern uint8_t want[24 * 48 + 2 + 2 * 48]; /**< буфер видимой части карты */
extern uint8_t *wantp;        /**< символы видимой части карты (строки DL_Game по 48) */
extern const uint8_t statfont[512]; /**< StatusFont $073F (gen/tabs.c) */

/** @brief Логика записала в карту: обновить видимую клетку */
void render_mapwr(uint16_t a, uint8_t v);   /* hiasm.s; map_wr ядра — через rhook */
/** @brief Перерисовать всё в следующем кадре (после смены карты, экрана) */
void render_invalidate(void);
/** @brief Кадр: столкновения, игровое поле, спрайты, строка состояния (TI); draw = 0 — без вывода */
void render_frame(uint8_t draw);
/** @brief Дочитать видимую карту, если сдвинулась (по шагу дешевле, чем всю сразу) */
void render_fetch(void);

/** @brief Запустить отсчёт кадра таймером ВИ1 (main.c) */
void timer_start(void);
/** @brief Дождаться конца кадра (main.c); 1 — кадр опоздал */
uint8_t frame_end(void);
extern uint8_t ftick;         /**< концы кадров (frame_end): время для ввода */

/** @brief Ввод кадра: porta, trig0, клавиши -> $B8/$B9 */
void input_frame(void);
extern uint8_t kdir;          /**< направление от стрелок (биты PORTA, 1 — нажато) */
/** @brief Векторы и прерывание клавиатуры (после загрузки: векторы ДОС уже не нужны) */
void input_init(void);
/** @brief Регистры POKEY -> AY (sound_frame в оверлее PIC; страница — как была) */
void sound_out(void);
/** @brief Регистры POKEY (и раскладку pokey[9]) в 0 */
void pokey_clear(void);
/** @brief Тишина: регистры POKEY в 0 и в AY */
void sound_off(void);

/* БК-0011М: экранные страницы 5 и 6. Видимая — в окне 040000; другую tiscr.s ставит туда же
   на время записи (окно 0100000 рядом с СМК не используется) */
constexpr uint16_t MEMREG5 = 017400;  /**< 0177716: окно 040000 — стр. 5, 0100000 — стр. 6 */
constexpr uint16_t MEMREG6 = 074400;  /**< ... и наоборот */
extern uint8_t scr6;          /**< видна (и в окне 040000) страница 6 */
extern uint16_t pal_reg;      /**< 0177662 без разряда буфера: палитра, кадровый таймер включён */
extern volatile uint8_t vflash;   /**< шагов вспышки ($32AF) осталось: палитры ставит кадровое прерывание */
/** @brief Показать страницу scr6 с палитрой pal_reg (только БК-0011М, kasm.s) */
void scr_show(void);
