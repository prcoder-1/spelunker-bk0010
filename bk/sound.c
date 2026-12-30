/*
 * Звук: регистры POKEY (AUDF1..4, AUDC1..4, частота 64 кГц) -> AY-3-8910 на 0177714 —
 * sound_frame в оверлее PIC (picsnd.s), вызов — sound_out (kasm.s).
 */
#include "plat.h"

uint8_t snd_dyn;    /* PIC: громкость пульсирует — переводить каждый кадр */

void pokey_clear(void)
{
    for (uint8_t i = 0; i < 10; ++i) pokey[i] = 0;
}

void sound_off(void)
{
    pokey_clear();
    sound_out();
}
