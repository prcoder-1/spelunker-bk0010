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

static void timer_start(void)
{
    tve->reg = (1 << TVE_CSR_MON) | (1 << TVE_CSR_RUN) | (1 << TVE_CSR_D4);
}

/* дождаться конца кадра; 1 — кадр уже опоздал */
static uint8_t frame_end(void)
{
    uint8_t late = 0;
    if (tve->reg & (1 << TVE_CSR_FL)) late = 1;
    while ((tve->reg & (1 << TVE_CSR_FL)) == 0) ;
    timer_start();
    return late;
}

static void wait_frames(uint16_t n)
{
    timer_start();
    for (; n; --n) frame_end();
}

/* строка текста ANTIC 6/7 (шрифт ПЗУ Atari: код & $3F, цвет — разряды 7..6) шрифтом БК */
static void atext(uint8_t y, const uint8_t *t)
{
    static const uint8_t col[4] = { 3, 3, 2, 1 };   /* PF0..PF3, как поле */
    char s[2];
    s[1] = 0;
    for (uint8_t k = 0; k < 24; ++k)
    {
        uint8_t c = t[k];
        s[0] = (char)((c & 0x3F) + 32);
        if (s[0] != ' ') text_at(VADDR(y, 8 + 2 * k), s, col[c >> 6]);
    }
}

/* экран DL_343E: «NOW ENTERING THE», название, премия */
void level_screen(uint8_t wait)
{
    sound_off();
    vram_clear();
    atext(93 + YOFF, T(0x3457));
    atext(116 + YOFF, T(0x346F));
    atext(143 + YOFF, T(0x3487));
    atext(155 + YOFF, T(0x349F));
    wait_frames(wait ? 256 : 50);
    vram_clear();
    render_invalidate();
}

/* экран DL_30BD и 1280 кадров */
void victory_screen(void)
{
    sound_off();
    vram_clear();
    atext(93 + YOFF, T(0x30DA));
    for (uint8_t i = 1; i < 5; ++i) atext((uint8_t)(93 + 20 * i + YOFF), T(0x30DA) + 24 * i);
    wait_frames(1280);
    vram_clear();
    render_invalidate();
}

/* палитры БК-0011М: поле — чёрный, светло-зелёный, фиолетово-синий, красно-коричневый (земля Atari
   коричневая); заставка — чёрный, голубой, жёлтый, красный */
constexpr uint8_t PAL_GAME = 9;
constexpr uint8_t PAL_TITLE = 11;

static void palette(uint8_t n)
{
    pal_reg = (uint16_t)(n << 8);   /* разряд 14 = 0: кадровое прерывание (TI->present) */
    if (is_bk11) scr_show();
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
extern const uint8_t title_tab[];   /* $3701-$392E (gen/tabs.c) */
#define TT(a) (title_tab + ((a) - 0x3701))
#define T_ENV  zp[0x89]             /* делитель спада громкости */
#define T_DUR  (zp + 0x8A)          /* $8A-$8D: длительности нот голосов */
#define T_DIV  zp[0x8E]             /* делитель темпа */
#define T_AUDC (zp + 0x91)          /* $91-$94: AUDC голосов */
static const uint8_t *t_ptr;        /* $8F/$90 */
char hs_txt[] = "000000";           /* D3B37: рекорд на заставке (pic.c) */

static void mus_init(void)          /* $360F */
{
    t_ptr = TT(0x3753);
    T_DIV = 1;
    for (uint8_t x = 0; x < 4; ++x) T_DUR[x] = 1;
    for (int8_t x = 8; x >= 0; --x)
    {
        pokey[x] = 0;
        zp[0x91 + x] = 0;
    }
}

/* $369B: событие мелодии; 0 — конец, мелодия начата заново (выход и из $3637) */
static uint8_t mus_event(void)
{
    uint8_t x = t_ptr[0], a = t_ptr[1];
    if (a == 0xFF)
    {
        mus_init();
        return 0;
    }
    uint8_t y = (uint8_t)((a >> 6) << 1);   /* голос — разряды 7..6 */
    pokey[y] = TT(0x3701)[x];
    uint8_t c = TT(0x3743)[(a & 0x30) >> 4];
    if (x < 0x17) c |= 0xC0;
    else c |= 0xA0;
    pokey[y + 1] = c;
    y >>= 1;
    T_AUDC[y] = c;
    T_DUR[y] = TT(0x3747)[a & 15];
    /* $36E7: (D3ADC[$4065] + 7) & $FE пишется в $3FD7+[$4065] — в набор символов или
       карту; GameStart загружает их заново, поэтому здесь опущено */
    t_ptr += 2;
    return 1;
}

static void mus_frame(void)         /* $3637 */
{
    pokey[8] = 0;
    if (--T_DIV == 0)
    {
        T_DIV = 4;
        for (uint8_t i = 0; i < 4; ++i)
            if (--T_DUR[i] == 0 && !mus_event()) return;
    }
    if ((int8_t)--T_ENV >= 0) return;
    T_ENV = 4;
    for (uint8_t y = 0; y < 4; ++y)
    {
        if (T_DUR[y] >= 9) continue;
        uint8_t a = T_AUDC[y];
        if ((a & 15) == 0) continue;
        a = (uint8_t)((a & 0xF0) | ((a & 15) - 1));
        pokey[(y << 1) + 1] = a;
        T_AUDC[y] = a;
    }
}

/* заставка, правила: до нового нажатия пробела или кнопки джойстика (мыши), с музыкой */
static void wait_start(void)
{
    uint8_t held = 1;               /* кнопка, нажатая на прошлом экране, — не старт */
    KEY_NEW = 0;
    timer_start();
    for (;;)
    {
        frame_end();
        mus_frame();
        sound_out();
        input_frame();
        if (KEY_NEW && KEY == 0x21) break;      /* пробел, кнопка 2 */
        if (trig0 || kdir) held = 0;            /* прыжок от стрелки — не кнопка 1 */
        else if (!held) break;
    }
}

static void title(void)             /* $3503 */
{
    scr_home();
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
    mus_init();
    page(PG_PIC);
    PIC->title();
    page(PG_GAME);
    palette(PAL_TITLE);
    wait_start();                   /* CONSOL START или TRIG0 */
#ifndef TESTMODE   /* проверка сборок: сценарий ввода — как без экрана правил */
    page(PG_PIC);
    PIC->rules();
    page(PG_GAME);
    wait_start();
#endif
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
    *(volatile uint16_t *)REG_TVE_LIMIT = (uint16_t)(tmr_freq() / 4 / FPS);
    input_init();
    hi_sig = *(volatile uint16_t *)0120000;
    *(volatile uint16_t *)04 = (uint16_t)stop_entry;    /* «СТОП» — с заставки (до этого — отчёт crt0) */
    game_loop();
}

/* вектор 4 («СТОП», и ошибка шины тоже): игра с заставки. СМК по ОСТ сбрасывается в SYS
   и держит его, пока «СТОП» нажата: страницу включать, пока не станет видна таблица HI */
void stop_restart(void)
{
    rpend = 0;
    do page(PG_GAME); while (*(volatile uint16_t *)0120000 != hi_sig);
    if (is_bk11)    /* прерванный вывод мог оставить в окне 040000 другую экранную страницу */
    {
        scr6 = 0;
        *(volatile uint16_t *)0177716 = MEMREG5;
    }
    sound_off();
    game_loop();
}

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
            input_frame();
            HI->vbi();
            if (restart) break;
            HI->main();
            if (restart) break;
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
            HI->dli();
            sound_out();
            late = frame_end();
        }
        sound_off();
    }
}
