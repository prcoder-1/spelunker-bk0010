#pragma once
#include <stdint.h>
#include "memory.h"

extern uint8_t is_bk11; /**< 1 — БК-0011М (заполняет machine_init) */

/**
 * @brief Определяет машину по адресу пуска в старшем байте 0177716: 0100000 — БК-0010, 0140000 — БК-0011М
 */
void machine_init();

/**
 * @brief Частота таймера ВИ1 (Fcpu/128) на этой машине
 */
static inline uint16_t tmr_freq()
{
    if (is_bk11) return TMR_FREQ_BK11;
    return TMR_FREQ_BK10;
}
