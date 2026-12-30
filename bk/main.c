/*
 * Spelunker для БК-0011М + СМК-512: главный цикл. Кадр 50 Гц по таймеру ВИ1:
 * ввод -> VBI -> тело главного цикла (если FRAME сменился) -> вывод и столкновения ->
 * DLI -> звук. При опоздании вывод пропускается (не больше двух кадров подряд).
 */
#include "memory.h"
#include "tools.h"
#include "plat.h"
#include "text.h"
#include "hi.h"
#include "ti.h"
#include "pic.h"

constexpr uint16_t FPS = 50;
constexpr uint8_t TSTEP = 4;    /**< шагов перехода (столбцов) на вывод: 2 или 4 */

static volatile union TVE_CSR *const tve = (volatile union TVE_CSR *)REG_TVE_CSR;

void timer_start(void)
{
    tve->reg = (1 << TVE_CSR_MON) | (1 << TVE_CSR_RUN) | (1 << TVE_CSR_D4);
}

static uint16_t tlim;   /* период кадра в отсчётах таймера */
uint8_t ftick;          /* концы кадров (frame_end): время для ввода (input.c) */

/* дождаться конца кадра; 1 — кадр уже опоздал: тогда следующий — до ближайшей границы периода
   (счётчик после нуля идёт дальше; запись в CSR грузит его из предела) */
uint8_t frame_end(void)
{
    ++ftick;
    if (tve->reg & (1 << TVE_CSR_FL))
    {
        uint16_t c = *(volatile uint16_t *)REG_TVE_COUNT;
        if (c == 0 || c > tlim) c = tlim;
        *(volatile uint16_t *)REG_TVE_LIMIT = c;
        timer_start();
        *(volatile uint16_t *)REG_TVE_LIMIT = tlim;
        return 1;
    }
    while ((tve->reg & (1 << TVE_CSR_FL)) == 0) ;
    timer_start();
    return 0;
}

static void wait_frames(uint16_t n)
{
    timer_start();
    for (; n; --n) frame_end();
}

/* строка текста ANTIC 6 или 7 (dbl: строки глифа вдвое) с y: шрифт ПЗУ Atari, код & $3F,
   цвет — разряды 7..6 */
static void atext(uint8_t y, const uint8_t *t, uint8_t dbl)
{
    static const uint8_t col[4] = { 3, 3, 2, 1 };   /* PF0..PF3, как поле */
    char s[2];
    s[1] = 0;
    for (uint8_t k = 0; k < 24; ++k)
    {
        uint8_t c = t[k];
        s[0] = (char)((c & 0x3F) + 32);
        if (s[0] != ' ') text_at(VADDR(y - 1, 8 + 2 * k), s, col[c >> 6]);
    }
    if (dbl)
        for (int8_t r = 7; r >= 0; --r)     /* снизу: строка r -> 2r, 2r + 1 */
        {
            const volatile uint16_t *src = (const volatile uint16_t *)VADDR(y + r, 8);
            volatile uint16_t *dst = (volatile uint16_t *)VADDR(y + 2 * r, 8);
            for (uint8_t k = 0; k < 24; ++k) dst[k] = dst[k + 32] = src[k];
        }
}

/* палитры БК-0011М: поле — чёрный, светло-зелёный, фиолетово-синий, красно-коричневый (земля Atari
   коричневая); заставка — чёрный, голубой, жёлтый, красный */
constexpr uint8_t PAL_GAME = 9;
constexpr uint8_t PAL_TITLE = 11;

static void palette(uint8_t n)
{
    vflash = 0;
    pal_reg = (uint16_t)(n << 8);   /* разряд 14 = 0: кадровое прерывание (TI->present) */
    if (is_bk11) scr_show();
}

/* экран DL_343E: «NOW ENTERING THE», название, премия */
void level_screen(uint8_t wait)
{
    sound_off();
    palette(PAL_GAME);              /* $32F1: COLBK = 0 */
    vram_clear();
#ifndef SWEEP   /* отладочной сборке не хватает места в ядре */
    atext(93 + YOFF, T(0x3457), 0);   /* DL_343E */
    atext(113 + YOFF, T(0x346F), 1);
    atext(143 + YOFF, T(0x3487), 0);
    atext(155 + YOFF, T(0x349F), 0);
    wait_frames(wait ? 256 : 50);
#endif
    vram_clear();
    render_invalidate();
}

/* экран DL_30BD и 1280 кадров */
void victory_screen(void)
{
    sound_off();
    palette(PAL_GAME);              /* $3083: COLBK = 0 */
    vram_clear();
#ifndef SWEEP
    for (uint8_t i = 0; i < 5; ++i) atext((uint8_t)(93 + 20 * i + YOFF), T(0x30DA) + 24 * i, 0);
    wait_frames(1280);
#endif
    vram_clear();
    render_invalidate();
}

/* видимой и рабочей сделать страницу 5 (переход в соседнюю половину оставляет любую) */
static void scr_home(void)
{
    if (!is_bk11 || !scr6) return;
    scr6 = 0;
    *(volatile uint16_t *)0177716 = MEMREG5;
    scr_show();
}

/* ---------------------------------------------------------------- заставка $3503 */
char hs_txt[] = "000000";           /* D3B37: рекорд на заставке (pic.c) */

static void title(void)             /* $3503 */
{
    scr_home();
#ifndef SWEEP
    const uint8_t *sc = T(0x34FD);
    uint8_t *hs = T(0x34FA);
    uint8_t x;
    for (x = 0; x < 3; ++x)
    {
        if (sc[x] < hs[x]) break;
        if (sc[x] != hs[x])         /* $352D: новый рекорд */
        {
            uint8_t y = 0;
            for (x = 0; x < 3; ++x)
            {
                uint8_t a = sc[x];
                hs[x] = a;
                hs_txt[y++] = (char)('0' + (a >> 4));
                hs_txt[y++] = (char)('0' + (a & 15));
            }
            break;
        }
    }
#endif
    page(PG_PIC);
    PIC->title();
    page(PG_GAME);
    palette(PAL_TITLE);
    page(PG_PIC);
    PIC->wait(1);                   /* CONSOL START или TRIG0, с музыкой */
#ifndef TESTMODE   /* проверка сборок: сценарий ввода — как без экрана правил */
    PIC->rules();
    PIC->wait(0);
#endif
    page(PG_GAME);
    sound_off();                    /* последняя нота не тянется, пока готовится игра */
    /* $3588: обход проверки защиты ($4077 в карте) и JSR $4000 (RTS) — без следа после GameStart */
    vram_clear();
    palette(PAL_GAME);
}

static uint16_t hi_sig;     /* первое слово таблицы HI — признак, что страница PG_GAME видна */
static void game_loop(void) __attribute__((noreturn));
void stop_restart(void);
void stop_entry(void);      /* crt0.s: стек заново, затем stop_restart */

void main()
{
    machine_init();
    *(volatile uint16_t *)REG_KEY_STATE = 0100;   /* без прерывания от клавиатуры */
    (void)*(volatile uint8_t *)REG_KEY_DATA;
    vram_clear();
    load_all();     /* до первого page(): EMT 36 ДОС работает только в раскладке запуска */
    page(PG_GAME);
    HI->init();
    page(PG_TITLE);
    TI->init();
    page(PG_GAME);
    if (is_bk11)    /* страница 6: края строк поля в ней только копирует hshift — пусть будут чистыми */
    {
        *(volatile uint16_t *)0177716 = MEMREG6;
        vram_clear();
        *(volatile uint16_t *)0177716 = MEMREG5;
    }
    tlim = (uint16_t)(tmr_freq() / 4 / FPS);
    *(volatile uint16_t *)REG_TVE_LIMIT = tlim;
    input_init();
    hi_sig = *(volatile uint16_t *)0120000;
    *(volatile uint16_t *)04 = (uint16_t)stop_entry;    /* «СТОП» — с заставки (до этого — отчёт crt0) */
    game_loop();
}

/* вектор 4 («СТОП», и ошибка шины тоже): игра с заставки. СМК по ОСТ сбрасывается в SYS
   и держит его, пока «СТОП» нажата: страницу включать, пока не станет видна таблица HI */
void stop_restart(void)
{
    rpend = rpost = stgf = lbf = 0;   /* «СТОП» посреди TI->frame: отложенный рулон — к старому экрану */
    do page(PG_GAME); while (*(volatile uint16_t *)0120000 != hi_sig);
    if (is_bk11)    /* прерванный вывод мог оставить в окне 040000 другую экранную страницу */
    {
        scr6 = 0;
        *(volatile uint16_t *)0177716 = MEMREG5;
    }
    sound_off();
    game_loop();
}

#ifdef SWEEP
/* отладка: окно по всей карте (карты 0 и 2, половины 0 и 1, SROW 0..192 через 4) — игрок держится
   на месте, бессмертен. На позицию: SW_W игровых кадров разгона, SW_N замера; в страницу 11 с
   0120000 — кадры БК (vcnt, только БК-0011М) и выводы. Конец — 0377 0377, страница 11 остаётся */
constexpr uint8_t SW_W = 8;
constexpr uint8_t SW_N = 64;
static uint8_t sw_f, sw_t0, sw_d, sw_half, sw_row, sw_map;
uint8_t sw_hold;    /* не 0 — стоять на позиции (ставит отладчик) */
static uint16_t sw_i;

static void sw_put(uint8_t a, uint8_t b)
{
    page(11);
    *(volatile uint8_t *)(0120000 + sw_i++) = a;
    *(volatile uint8_t *)(0120000 + sw_i++) = b;
    page(PG_GAME);
}

static void sw_frame(void)
{
    if (sw_f == SW_W)
    {
        sw_t0 = vcnt;
        sw_d = 0;
    }
    if (sw_f == SW_W + SW_N && !sw_hold)
    {
        sw_put((uint8_t)(vcnt - sw_t0), sw_d);
        sw_f = 0;
        if ((sw_row += 4) > 192)
        {
            sw_row = 0;
            if (++sw_half > 1)
            {
                sw_half = 0;
                if (sw_map)
                {
                    sw_put(0377, 0377);
                    asm volatile ("mtps $0340");
                    page(11);
                    for (;;) ;
                }
                sw_map = 2;
                load_overlay(2);
                for (uint8_t i = 0; i < 8; ++i) CSP(0x3C60)[i] = T(0x33FA)[i];
                cs_touch(0x0C, 1);
            }
        }
    }
    SROW = sw_row;
    SHALF = sw_half;
    SCOL = sw_half ? 60 : 19;
    VFINE = 0;
    vscrol = 0;
    HSCR = SCRUP = SCRDN = 0;
    PX = PX2 = 0x80;
    PY = P1Y = 0x58;
    JUMP = FALL = CLIMB = TELE_T = CART_RIDE = 0;
    GOD = 1;
    AIR = 0x1E;
    zp[0xAB] = zp[0xAC] = 0;
}
#endif

static void game_loop(void)
{
    for (;;)
    {
        title();
        restart = 0;
        HI->start();
        render_invalidate();
        timer_start();
        uint8_t late = 0, skipped = 0;
        while (!restart)
        {
#ifdef SWEEP
            sw_frame();
#endif
            input_frame();
            HI->vbi();
            if (restart) break;
            HI->main();
            if (restart) break;
            {   /* $32AF начал вспышку (FLASH_T $40 -> $3F): 64 кадра палитр — в _vsync (kasm.s) */
                static uint8_t fl_last;
                uint8_t f = FLASH_T;
                if (f != fl_last && f == 0x3F) vflash = 0x40;
                fl_last = f;
            }
            uint8_t draw = 1;
#ifndef TESTMODE   /* проверка сборок: вывод в каждом кадре */
            if (SCROLLING)  /* переход: логика стоит, шаги — пачками по TSTEP без ожидания, вывод — раз на пачку */
            {
                if ((HSCR & (TSTEP - 1)) != 1)
                {
                    render_fetch();
                    sound_out();
                    continue;
                }
            }
            else if (late && skipped < 2)
            {
                draw = 0;
                ++skipped;
            }
            else skipped = 0;
#endif
            render_frame(draw);
#ifdef SWEEP
            if (sw_f >= SW_W) sw_d = (uint8_t)(sw_d + draw);
            ++sw_f;
#endif
            HI->dli();
            late = frame_end();
            sound_out();    /* на границе кадра: шаги звука ровно через 20 мс, как бы ни шёл вывод */
        }
        sound_off();
    }
}
