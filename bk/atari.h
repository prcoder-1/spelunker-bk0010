#pragma once
/*
 * Модель памяти и устройств Atari, на которой работает переведённая логика.
 * Указатели в нулевой странице хранят адреса Atari (как в оригинале), читаются
 * через rd()/wr(); таблицы образа $0400-$3BFF — M()/T() из gen/img.h.
 */
#include <stdint.h>
#include "gen/img.h"

/* ----------------------------------------------------------- нулевая страница */
#ifdef ZK       /* оверлей TI: zp (страница PG_GAME) не видна — зеркало полей $6A..$A2 в ядре (HI->rprep) */
extern uint8_t zk[0x39];
#define zp (zk - 0x6A)
#else
extern uint8_t zp[256];
#endif
/* скрыть значение от оптимизатора: иначе сумму сдвигов и шаг указателя в цикле gcc сворачивает в __mulhi3 */
#define OPAQUE(x) __asm__("" : "+r"(x))
#define ZW(a) ((uint16_t)(zp[a] | ((uint16_t)zp[(a) + 1] << 8)))
#define ZWS(a, v) do { uint16_t zw_ = (v); zp[a] = (uint8_t)zw_; zp[(a) + 1] = (uint8_t)(zw_ >> 8); } while (0)

#define FRAME     zp[0x60]  /* счётчик кадров (VBI) */
#define AIR       zp[0x61]  /* запас воздуха, 0..$1E */
#define WAVE      (zp + 0x62) /* $62-$65: фазы анимации воды */
#define PX        zp[0x66]  /* X игрока (HPOSP0, HPOSP1) */
#define PX2       zp[0x67]
#define P2X       zp[0x68]  /* X игрока P2: призрак или вагонетка */
#define P3X       zp[0x69]  /* X игрока P3: летучая мышь или вспышка */
#define PYS       (zp + 0x6A) /* Y игроков P0..P3 */
#define PY        zp[0x6A]
#define P1Y       zp[0x6B]
#define P2Y       zp[0x6C]
#define P3Y       zp[0x6D]
#define LIFT_ROW  zp[0x6E]  /* строка карты платформы-лифта (оверлей 2) */
#define LIFT2_ROW zp[0x6F]  /* строка лифта уровня 1 (оверлей 0) */
#define LIFT2_PH  zp[0x70]
#define ANIM71    zp[0x71]
#define SROW      zp[0x72]  /* верхняя строка карты на экране */
#define SCOL      zp[0x73]  /* смещение строки (столбец) */
#define SHALF     zp[0x74]  /* половина пещеры по горизонтали: 0/1 */
#define VFINE     zp[0x75]  /* тонкая вертикальная прокрутка (= VSCROL) */
#define HSCR      zp[0x76]  /* кадры горизонтальной прокрутки */
/* шаги 2..40 из 41 (после hscroll_step): на БК логика в них стоит */
#define SCROLLING ((uint8_t)(HSCR - 1) < 0x27)
#define SCRUP     zp[0x77]  /* строки плавной прокрутки вверх */
#define SCRDN     zp[0x78]  /* ... вниз */
#define HFINE     zp[0x79]  /* HSCROL */
#define JOY       zp[0x7B]  /* PORTA: биты 0-3 вверх/вниз/влево/вправо, 0 — нажато */
#define TRIG      zp[0x7C]  /* TRIG0: 0 — кнопка нажата */
#define BAT_T     zp[0x80]
#define BAT_F     zp[0x81]
#define BAT_PH    zp[0x82]
#define BAT_ON    zp[0x83]
#define CART_ON   zp[0x84]  /* вагонетка на экране */
#define CART_X    zp[0x85]
#define CART_RIDE zp[0x86]  /* 1 — коснулся, 2 — едет */
#define CART_HALF zp[0x87]
#define GH_T      zp[0x88]
#define GH_F      zp[0x89]
#define GH_ON     zp[0x8A]  /* призрак */
#define LIFT_DIR  zp[0x95]
#define LIFT_PH   zp[0x96]
#define JUMP      zp[0x97]  /* кадры прыжка */
#define JUMP_DIR  zp[0x98]  /* 1 — вправо... по таблице D113B, 3 — на месте */
#define JUMP_LOCK zp[0x99]
#define BOUNCE    zp[0x9A]
#define CLIMB     zp[0x9B]  /* на верёвке/лестнице */
#define FACE      zp[0x9C]  /* 0 — вправо, 1 — влево (зеркальный спрайт) */
#define MYS       (zp + 0x9F) /* Y ракет M0..M3 */
#define MXS       (zp + 0xA3) /* X ракет M0..M3 */
#define TELE_X    zp[0xA7]
#define ANIM_T    zp[0xA8]
#define ANIM_F    zp[0xA9]
#define PROBE_C   zp[0xAD]  /* символ под точкой последней пробы (L1BA3) */
#define FOOT_C    zp[0xAE]
#define FOOT2     zp[0xAF]
#define FLOOR     zp[0xB0]
#define WALL      zp[0xB1]
#define HEAD_C    zp[0xB4]
#define ABOVE     zp[0xB5]
#define ABOVE_C   zp[0xB6]
#define FALL      zp[0xB7]
#define KEY       zp[0xB8]  /* KBCODE последней клавиши (KB_*) */
#define KEY_NEW   zp[0xB9]
#define GOD       zp[0xBA]  /* нигде не пишется: всегда 0 */
#define PAUSE     zp[0xBB]
#define DYN_T     zp[0xBE]  /* таймер динамита */
#define DYN_F     zp[0xC3]
#define FLASH_T   zp[0xC4]
#define BKCOL     zp[0xC5]
#define PF0COL    zp[0xC6]
#define DEATH_FX  zp[0xC7]
#define GH_FX     zp[0xC8]
#define GH_FX_T   zp[0xC9]
#define LEVEL     zp[0xCA]  /* уровень × 2 */
#define LIVES     zp[0xCB]
#define DYNAMITE  zp[0xCC]
#define FLARES    zp[0xCD]
#define KEYS1     zp[0xCE]
#define KEYS2     zp[0xCF]
#define BLAST_T   zp[0xD0]
#define SCRIPT    zp[0xD1]  /* движение по сценарию */
#define TELE_T    zp[0xD4]
#define SCORE_ADD zp[0xD5]
#define FLARE     zp[0xD8]
#define SND       (zp + 0xD9) /* $D9-$DC: эффекты каналов 0-3 */
#define WIN_T     zp[0xDF]
#define HIT_CLR   zp[0xE1]
#define DEAD_T    zp[0xE9]

/* KBCODE Atari, на которые отвечает игра (KEY) */
enum : uint8_t { KB_PAUSE = 0x1C, KB_BLASTER = 0x21, KB_FLARE = 0x38, KB_DYNAMITE = 0x3A };

/* ---------------------------------------------------------------- память */
extern uint8_t pm[0x500];   /* P/M $9B00-$9FFF: ракеты, P0, P1, P2, P3 */
extern uint8_t pmgen[2];    /* поколения данных P0, P1 (порт): кто пишет в них не через pm_copy — ++ */
#define PMM(i) pm[0x000 + (uint8_t)(i)]
#define PM0(i) pm[0x100 + (uint8_t)(i)]
#define PM1(i) pm[0x200 + (uint8_t)(i)]
#define PM2(i) pm[0x300 + (uint8_t)(i)]
#define PM3(i) pm[0x400 + (uint8_t)(i)]
/* кто пишет в P/M — ставит разряд плоскости: вывод (tispr.s) разбирает только отмеченные спрайты */
extern uint8_t pmchg;
enum : uint8_t { PMC_M = 1, PMC_P0 = 2, PMC_P1 = 4, PMC_P2 = 010, PMC_P3 = 020, PMC_ALL = 037 };
extern uint8_t cs[0x400];   /* набор символов $3C00-$3FFF */
#define CSP(a) (cs + ((a) - 0x3C00)) /* указатель на байт набора символов */
/* отметить символы c0..c0+n-1 как изменённые (вывод и столкновения порта; не логика оригинала) */
extern uint8_t csd_coll[16] __attribute__((aligned(2))), csd_draw[16] __attribute__((aligned(2)));
void cs_touch(uint8_t c0, uint8_t n);
typedef uint16_t __attribute__((may_alias)) u16a;
#ifdef HOST
#define cs_touchk cs_touch   /* стенд следит за вызовами cs_touch */
#else
/* cs_touch с постоянными c0, n (c0 % 8 + n <= 16): маски считает компилятор */
static inline __attribute__((always_inline)) void cs_touchk(uint8_t c0, uint8_t n)
{
    uint16_t m = (uint16_t)(((1u << n) - 1u) << (c0 & 7));
    uint8_t k = (uint8_t)(c0 >> 3);
    if ((k & 1) == 0)
    {
        *(u16a *)(csd_coll + k) |= m;
        *(u16a *)(csd_draw + k) |= m;
        return;
    }
    csd_coll[k] |= (uint8_t)m;
    csd_draw[k] |= (uint8_t)m;
    if (m >> 8)
    {
        csd_coll[k + 1] |= (uint8_t)(m >> 8);
        csd_draw[k + 1] |= (uint8_t)(m >> 8);
    }
}
#endif
extern uint8_t cs_gen;        /* растёт при записи в cs не через CSP и при смене оверлея */
extern const uint16_t rowtab[216]; /* $BC00: адреса строк карты (MakeRowTab) */
extern const uint8_t charset0[1024];

uint8_t rd(uint16_t a);     /* чтение по адресу Atari */
const uint8_t *img_ptr(uint16_t a); /* таблица образа $0400-$3BFF по адресу из переменной */
void wr(uint16_t a, uint8_t v);
uint8_t map_rd(uint16_t a); /* карта $4000-$99FF (страницы СМК) */
#ifndef HOST
extern uint8_t map4000;     /* копия байта карты $4000 (флаг оверлея): читается много раз за кадр */
#define map_rd(a) ((__builtin_constant_p(a) && (a) == 0x4000) ? map4000 : (map_rd)(a))
#endif
void map_wr(uint16_t a, uint8_t v);
void map_wr3(uint16_t a, uint8_t v0, uint8_t v1, uint8_t v2);   /* a..a+2 (не $4000, одна страница) */

/* слово таблицы образа (младший байт первый): адрес Atari */
#define TW(a, i) ((uint16_t)(T(a)[i] | (T(a)[(i) + 1] << 8)))
/* DL_Game: LMS строки i — DLG(1 + 3 * i) */
#define DLG(i) (T(0x2A96)[i])

/* ------------------------------------------------------------ устройства */
enum { M0PF, M1PF, M2PF, M3PF, P0PF, P1PF, P2PF, P3PF,
       M0PL, M1PL, M2PL, M3PL, P0PL, P1PL, P2PL, P3PL };
extern uint8_t coll[16];    /* регистры столкновений GTIA */
extern uint8_t hposp[4], hposm[4];
extern uint8_t colpm[4];
extern uint8_t vscrol;
extern uint8_t pokey[10];   /* AUDF1, AUDC1, ... AUDF4, AUDC4, AUDCTL; раскладка по каналам AY и стук вагонетки (picsnd.s) */
extern uint8_t porta, trig0; /* ввод на этот кадр */
uint8_t random8(void);      /* RANDOM */

/* ------------------------------------------------------------- платформа */
void hitclr(void);
void load_overlay(uint8_t n);       /* HS_LoadOverlay: карта n и набор символов */
void level_screen(uint8_t wait);    /* экран DL_343E; wait — ждать 256 кадров */
void victory_screen(void);          /* экран DL_30BD и 1280 кадров */
#ifdef HI_OVL   /* HI на своём стеке в ОЗУ СМК: вызовы ядра, включающие страницы, — со стека ядра (hihdr.s) */
void k_load_overlay(uint8_t n);
void k_level_screen(uint8_t wait);
void k_victory_screen(void);
#define load_overlay k_load_overlay
#define level_screen k_level_screen
#define victory_screen k_victory_screen
#endif
extern uint8_t restart;             /* WARMSV: вернуться на заставку */

/* ----------------------------------------------------------------- игра */
void game_start(void);   /* GameStart: до главного цикла */
void game_vbi(void);
void game_main(void);    /* тело главного цикла L2B05..L2B5F */
void game_dli(void);
extern uint8_t main_frame; /* значение FRAME, с которым прошло тело цикла */
