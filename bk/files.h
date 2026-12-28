#pragma once
#include "smk.h"
/*
 * Файлы игры для load.c: имя на дискете, страница СМК, адрес.
 * Оверлеи — *.OVL: HI (логика) — LOGIC1/2, TI (вывод) — RENDER1/2 (mkbin.py --split режет
 * по 12 КБ), PIC (заставка, правила, звук) — INTRO.
 * Данные, упакованные pack.py, добавлять его макросом: #include "gen/mus.h" и MUS_FILES.
 */
#include "gen/img.h"
#define FILES {"LOGIC1.OVL", PG_GAME, 0120000}, {"LOGIC2.OVL", PG_GAME, 0150000}, \
    {"RENDER1.OVL", PG_TITLE, 0120000}, {"RENDER2.OVL", PG_TITLE, 0150000}, {"TI7", PG_TITLE, 0174000}, \
    {"IMGW", PG_GAME, IMGW_BASE}, {"IMG7", PG_GAME, 0170000}, \
    {"MAP0A1", PG_O0A, 0120000}, {"MAP0A2", PG_O0A, 0150000}, {"MAP0B", PG_O0B, 0120000}, \
    {"MAP2A1", PG_O2A, 0120000}, {"MAP2A2", PG_O2A, 0150000}, {"MAP2B", PG_O2B, 0120000}, \
    {"TITLE", PG_PIC, 0120000}, {"INTRO.OVL", PG_PIC, 0140000}
