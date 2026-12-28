#pragma once
#include "smk.h"
/*
 * Файлы игры для load.c: имя на дискете, страница СМК, адрес.
 * Оверлеи — *.OVL: HI (логика) — LOGIC1/2, TI (вывод) — RENDER1/2 (mkbin.py --split режет
 * по 12 КБ), PIC (заставка, правила, звук) — INTRO. Данные — *.DAT (tools/gen_data.py, mkcoll.py):
 * LOGIC1/2 — таблицы образа Atari для HI, RENDER — таблицы TI, INTRO — картинка заставки,
 * MAP1 и MAP2 — карты оверлеев Atari 0 (уровни 1–3) и 2 (уровни 4–6): A и B — $4000-$7FFF,
 * C — $8000-$97FF со шрифтом строки состояния и набором символов.
 * Данные, упакованные pack.py, добавлять его макросом: #include "gen/mus.h" и MUS_FILES.
 */
#include "gen/img.h"
#define FILES {"LOGIC1.OVL", PG_GAME, 0120000}, {"LOGIC2.OVL", PG_GAME, 0150000}, \
    {"LOGIC1.DAT", PG_GAME, 0170000}, {"LOGIC2.DAT", PG_GAME, IMGW_BASE}, \
    {"RENDER1.OVL", PG_TITLE, 0120000}, {"RENDER2.OVL", PG_TITLE, 0150000}, {"RENDER.DAT", PG_TITLE, 0174000}, \
    {"MAP1A.DAT", PG_O0A, 0120000}, {"MAP1B.DAT", PG_O0A, 0150000}, {"MAP1C.DAT", PG_O0B, 0120000}, \
    {"MAP2A.DAT", PG_O2A, 0120000}, {"MAP2B.DAT", PG_O2A, 0150000}, {"MAP2C.DAT", PG_O2B, 0120000}, \
    {"INTRO.DAT", PG_PIC, 0120000}, {"INTRO.OVL", PG_PIC, 0140000}
