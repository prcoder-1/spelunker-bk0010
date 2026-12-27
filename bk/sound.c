/*
 * Звук: регистры POKEY (AUDF1..4, AUDC1..4, частота 64 кГц) -> AY-3-8910 на 0177714 —
 * sound_frame в оверлее PIC (picsnd.s).
 */
#include "plat.h"
#include "smk.h"
#include "pic.h"

void sound_out(void)
{
    uint8_t pg = cur_page;
    page(PG_PIC);
    PIC->sound();
    page(pg);
}

void sound_off(void)
{
    for (uint8_t i = 0; i < 9; ++i) pokey[i] = 0;
    sound_out();
}
