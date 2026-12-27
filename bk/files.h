#pragma once
#include "smk.h"
/*
 * Файлы игры для load.c: имя на дискете, страница СМК, адрес.
 * HI — оверлей (mkbin.py --split режет его на GAMEHI1/GAMEHI2 по 12 КБ).
 * Данные, упакованные pack.py, добавлять его макросом: #include "gen/mus.h" и MUS_FILES.
 */
#include "gen/img.h"
#define FILES {"GAMEHI1", PG_GAME, 0120000}, {"GAMEHI2", PG_GAME, 0150000}, \
    {"GAMETI1", PG_TITLE, 0120000}, {"GAMETI2", PG_TITLE, 0150000}, {"TI7", PG_TITLE, 0174000}, \
    {"SCR7", PG_SCR, 0170000}, \
    {"IMGW", PG_GAME, IMGW_BASE}, {"IMG7", PG_GAME, 0170000}, \
    {"MAP0A1", PG_O0A, 0120000}, {"MAP0A2", PG_O0A, 0150000}, {"MAP0B", PG_O0B, 0120000}, \
    {"MAP2A1", PG_O2A, 0120000}, {"MAP2A2", PG_O2A, 0150000}, {"MAP2B", PG_O2B, 0120000}, \
    {"TITLE", PG_PIC, 0120000}
