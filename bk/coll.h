#pragma once
#include <stdint.h>
constexpr uint8_t NANIM = 37;
extern const uint8_t anim_chars[NANIM]; /**< символы, глифы которых меняет игра */
extern uint8_t isanim[128];             /**< номер в anim_chars + 1, 0 — не анимирован */

/** @brief Таблицы точек глифа, isanim (после обнуления bss) */
void coll_init(void);
/** @brief Флаги цветов точек символов по текущему cs (после смены набора символов) */
void coll_chars(void);
/** @brief Добавить в coll[] столкновения кадра (поле и P/M — как перед DLI) */
void collide(void);

extern uint8_t bsh[11][256];   /**< 4 точки байта спрайта при смещении off: bsh[off + 3] */

/** @brief 4 точки байта спрайта d (бит 7 — такт h) в клетке поля j: маска, бит 3 — левая */
static inline uint8_t bits4(uint8_t d, uint8_t h, uint8_t j)
{
    int8_t off = (int8_t)((int16_t)(32 + 4 * j) - h);
    if (off < -3 || off > 7) return 0;
    return bsh[off + 3][d];
}
