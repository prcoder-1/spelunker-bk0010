#pragma once
#include <stdint.h>
#include "memory.h"

/*
 * Вывод текста шрифтом Atari 65XE/130XE с кириллицей (font.s) прямо в видеопамять, без EMT.
 * Работает на обеих машинах и в любой раскладке СМК.
 * Строки по-русски — в КОИ-8 (-fexec-charset=KOI8-R в Makefile).
 */
#define VRAM ((volatile uint8_t *)MEM_VIDEO)
#define VADDR(y, xb) (VRAM + ((uint16_t)(y) << 6) + (xb)) /**< y — строка точек 0..255, xb — байт 0..63 */
#define SCROLL (*(volatile uint16_t *)REG_V_SCROLL)
constexpr uint16_t SCROLL_FULL = 01330; /**< весь экран */
constexpr uint16_t SCROLL_RP   = 00230; /**< режим РП: видна четверть 070000..077777 */

enum COLOR : uint8_t { C_BLACK = 0, C_BLUE = 1, C_GREEN = 2, C_RED = 3 };

/**
 * @brief Очистить видеопамять
 */
void vram_clear();

/**
 * @brief Вывести строку: знак — 2 байта (8 точек) в ширину, 10 строк в высоту (глиф — строки 1..8)
 *
 * @param p     - адрес левого верхнего угла (VADDR)
 * @param s     - строка
 * @param color - цвет (enum COLOR)
 */
void text_at(volatile uint8_t *p, const char *s, uint8_t color);
