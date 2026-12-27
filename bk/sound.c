/*
 * Звук: регистры POKEY (AUDF1..4, AUDC1..4, частота 64 кГц) -> AY-3-8910 на 0177714 —
 * sound_frame в оверлее HI (hiasm.s), зовётся при включённой PG_GAME через HI->sound().
 */
#include "plat.h"
#include "hi.h"

void sound_off(void)
{
    for (uint8_t i = 0; i < 9; ++i) pokey[i] = 0;
    HI->sound();
}
