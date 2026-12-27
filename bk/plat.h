#pragma once
/* Платформа БК-0011М + СМК: функции ядра для логики и главного цикла. */
#include "atari.h"
#include "smk.h"

constexpr uint8_t YOFF = 2;   /**< строка БК = строка развёртки Atari + YOFF */

extern uint8_t want[24 * 48 + 2 + 2 * 48]; /**< буфер видимой части карты */
extern uint8_t *wantp;        /**< символы видимой части карты (строки DL_Game по 48) */
extern const uint8_t statfont[512]; /**< StatusFont $073F (gen/tabs.c) */

/** @brief Логика записала в карту: обновить видимую клетку */
void render_mapwr(uint16_t a, uint8_t v);
/** @brief Перерисовать всё в следующем кадре (после смены карты, экрана) */
void render_invalidate(void);
/** @brief Кадр: столкновения, игровое поле, спрайты, строка состояния (TI); draw = 0 — без вывода */
void render_frame(uint8_t draw);

/** @brief Ввод кадра: porta, trig0, клавиши -> $B8/$B9 */
void input_frame(void);
/** @brief Векторы и прерывание клавиатуры (после загрузки: векторы ДОС уже не нужны) */
void input_init(void);
/** @brief Тишина: регистры POKEY в 0 и в AY (sound_frame — HI->sound()) */
void sound_off(void);
