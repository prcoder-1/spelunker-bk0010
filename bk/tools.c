#include "tools.h"

uint8_t is_bk11;

void machine_init()
{
    is_bk11 = 0; // не через ==: материализация сравнения в переменную ломается (баг 1)
    if ((*(volatile uint16_t *)REG_EXT_DEV & 0177400) == 0140000) is_bk11 = 1;
}

void delay_ms(uint16_t time) // TODO: калибровка задержки (на БК-0011М процессор быстрее)
{
    asm volatile (
        "mov %[time], r1\n"
".l1_%=:\n\t"
        "mov $128, r0\n\r"
".l2_%=:\n\t"
        "sob r0, .l2_%=\n\r"
        "sob r1, .l1_%=\n\t"
        : : [time]"r" (time) : "r0", "r1", "cc"
    );
}

uint16_t rand()
{
    static uint16_t lfsr = 0x1234U;
    lfsr ^= lfsr >> 7;
    lfsr ^= lfsr << 9;
    lfsr ^= lfsr >> 13;

    return lfsr;
}
