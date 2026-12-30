#include "tools.h"

uint8_t is_bk11;

void machine_init()
{
    is_bk11 = 0;    /* не через ==: материализация сравнения в переменную ломается (баг 1 gcc) */
    if ((*(volatile uint16_t *)REG_EXT_DEV & 0177400) == 0140000) is_bk11 = 1;
}
