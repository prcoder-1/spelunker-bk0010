/*
 * Оверлей TI. Вывод игрового поля Atari (ANTIC 4, широкое поле 48 символов) на экран БК 256x256:
 * символ ANTIC 4 — ровно байт цветного режима БК (4 точки), строка развёртки s —
 * строка БК s + YOFF, такт цвета cc — точка БК cc (поле — байты 8..55).
 * Перерисовываются только изменившиеся клетки: запись в карту, смена глифа
 * анимированного символа, спрайты. Вертикальная прокрутка — рулоном 0177664 (переносится
 * строка состояния, дорисовывается край поля), горизонтальная — сдвигом строк на слово
 * (2 столбца). Вывод клеток — tiasm.s.
 */
#include "plat.h"
#include "tools.h"
#include "ti.h"
#include "coll.h"
#pragma GCC optimize("no-tree-loop-distribute-patterns")   /* не memset ядра (ОЗУ БК) */
#ifdef DIAG
#pragma GCC optimize("no-inline-functions-called-once", "no-inline-small-functions")
#endif

#define VRAM ((volatile uint8_t *)040000)

/* цвета БК (палитра 9: 1 светло-зелёный, 2 фиолетово-синий, 3 красно-коричневый) для пикселей
   поля: фон, PF0 ($26 — земля), PF1 ($48: красного в палитре нет), PF2 ($76), PF3 ($B8) */
static const uint8_t pfcol[5] = { 0, 3, 3, 2, 1 };
/* цвета спрайтов: P0 ($8A), P1 ($2E), P0+P1, P2 и P3 ($0E), P2 вагонетки ($44) */
enum { SP_P0 = 2, SP_P1 = 3, SP_P01 = 1, SP_P2 = 1, SP_CART = 3, SP_P3 = 1 };

static const uint8_t fill[4] = { 0, 0125, 0252, 0377 };

/* сегмент 7 страницы TI (tiasm.s): глифы в формате БК по плоскостям, цвета P0+P1, перевод байтов;
   таблицы с PPM — файл TI7 (tools/mkcoll.py: те же pfcol и SP_*) */
#define CS_BK ((uint16_t *)0170000)
#define PPM ((uint8_t *)0174000)
#define PPC ((uint8_t *)0174400)
#define CONV ((uint8_t (*)[256])0175000)   /* байт глифа -> байт БК (обычный, с PF3) */
#define CK ((uint8_t *)0176000)   /* pf_hit: символ -> байт csd_coll */
#define CB ((uint8_t *)0176200)   /* ... и его разряд */
#define ISA ((uint8_t *)0176400)  /* (int8)символ + 0200 -> анимированный (tiasm.s) */

static uint8_t drawn_v;         /* VFINE нарисованного поля */
static uint8_t tr_on, tr_prep;  /* переход: был вывод; другая экранная страница подготовлена */
static uint8_t hid_ok;          /* скрытая страница — поле прошлой пачки перехода, отстаёт на hid_dx */
static int16_t hid_dx;
static uint16_t dlms[24];       /* lms нарисованного поля */
static uint16_t plms[24];       /* lms, к которым приведены dirty и amask */
static int16_t acc_dx;          /* сдвиг окна после вывода: столбцы, строки (acc_ok — известен) */
static int8_t acc_k;
static uint8_t acc_ok;
uint16_t cs_drawn[512];         /* набор символов, каким он переведён в cs_bk */
extern uint8_t nab[16];         /* не анимированные символы (бит на символ; gen/colltab.c) */
uint8_t gdb[16] __attribute__((aligned(2)));    /* символы со сменившимся глифом (glyph_diff) */
extern uint8_t exp4[16];        /* 4 точки спрайта (старший — левая) -> маска БК (gen/colltab.c) */

/* спрайты: 0 — P0+P1, 1 — P2, 2 — P3, 3..5 — M1..M3 */
constexpr uint8_t NSPR = 6;
struct spr
{
    uint8_t y0, y1;             /* строки развёртки с данными (y0 > y1 — пусто) */
    uint8_t h;                  /* HPOS */
    uint8_t j0, j1;             /* столбцы клеток */
    uint8_t pad;
    uint16_t sum;               /* контроль данных */
};
struct spr sp[NSPR];            /* tispr.s */
static struct spr sp_old[NSPR];

/* спрайты для tiasm.s в порядке наложения (верхний — последний) */
struct sd
{
    uint8_t y0, y1, h, bit, j0, j1;
    uint8_t nfill;              /* ~заливка цветом */
    uint8_t pair;               /* P0+P1: цвета по PPM/PPC */
    const uint8_t *data;        /* байт строки развёртки s — data[s] */
    uint16_t pad;
};
struct sd sdt[NSPR];
uint8_t rspr[24], rjlo[24], rjhi[24];   /* спрайты, задевающие строку поля, и их столбцы */
uint8_t mdat[3][12];             /* ракеты M1..M3: (PMM << сдвиг) & $C0 по строкам y0..y1 */

void draw_full(uint8_t v, uint8_t j0, uint8_t n);  /* tiasm.s: столбцы j0..j0+n-1 */
void draw_dirty(uint8_t v);
uint8_t glyph_diff(uint8_t *gd);
void hshift(int16_t dx, uint8_t to2);
void scr_prep(void);
void mask_shift(uint8_t *m, int16_t dx);
void amask_rect(uint8_t i0, uint8_t i1, uint8_t j0, uint8_t j1);
void anim_dirty(void);

/* строка состояния: 3 строки ANTIC 4 с D08E7, строка ANTIC 7 с D0977 */
static uint8_t st_have[144 + 24];

/* таблицами: сумму сдвигов gcc сворачивает в __mulhi3 */
static const uint16_t row48[24] = { 0, 48, 96, 144, 192, 240, 288, 336, 384, 432, 480, 528, 576, 624, 672, 720, 768, 816, 864, 912, 960, 1008, 1056, 1104 };
static const uint8_t row6[24] = { 0, 6, 12, 18, 24, 30, 36, 42, 48, 54, 60, 66, 72, 78, 84, 90, 96, 102, 108, 114, 120, 126, 132, 138 };
static inline uint16_t mul48(uint8_t i) { return row48[i]; }

extern uint8_t __hi_bss_start[], __hi_bss_end[];

void ti_init(void)
{
    for (uint8_t *p = __hi_bss_start; p < __hi_bss_end; ++p) *p = 0;
    for (uint16_t *p = CS_BK; p < CS_BK + 1024; ++p) *p = 0;   /* как cs_drawn: нули */
    coll_init();
}

/* amask, arow, avis заново по всему want */
static void find_anim(void)
{
    uint16_t *m = (uint16_t *)amask;
    for (uint8_t k = 72; k; --k) *m++ = 0;
    m = (uint16_t *)avis;
    for (uint8_t k = 8; k; --k) *m++ = 0;
    m = (uint16_t *)crows;
    for (uint16_t k = 256; k; --k) *m++ = 0;
    for (uint8_t i = 0; i < 24; ++i) arow[i] = 0;
    amask_rect(0, 23, 0, 47);
}

/* ------------------------------------------------------------------ спрайты */
void spr_all(uint8_t v);        /* tispr.s: sp[], sdt, rspr/rjlo/rjhi, mdat */
void mark_spr(const struct spr *p, uint8_t v, int16_t dy, int16_t dx);
void mark_span(uint8_t i, uint8_t j0, uint8_t j1);

/* ---------------------------------------------------------- строка состояния */
/* строка экрана l (0..255) при рулоне r -> адрес её байта 8 */
static uint16_t laddr(uint8_t l, uint8_t r)
{
    uint16_t w = (uint16_t)((uint16_t)(uint8_t)(l + YOFF + r) << 8);   /* << 6 — swab и два сдвига, не циклом */
    return (uint16_t)(040010 + (w >> 2));
}

/* следующая строка экрана: за 077777 — снова 040000 */
static inline volatile uint8_t *nextl(volatile uint8_t *p)
{
    p += 64;
    if ((uint16_t)p >= 0100000) p -= 040000;
    return p;
}

static uint8_t st_pend;         /* части stat_txt, отданные rprep и ещё не сверенные (разряд на часть) */
uint8_t st_lo[4], st_n[4];      /* непустые слова строк текста на экране: первое и число (do_roll) */

static void draw_status(void)
{
    const uint8_t *t = stat_txt;
    uint8_t pend = st_pend, full = 0;
    st_pend = 0;
    if (stat_part == 4)
    {
        full = 1;
        pend = 15;
    }
    for (uint8_t row = 0; row < 3; ++row, pend >>= 1)
    {
        if (!(pend & 1))
        {
            t += 48;
            continue;
        }
        volatile uint8_t *base = (volatile uint8_t *)laddr((uint8_t)(195 + (row << 3)), (uint8_t)sroll);
        uint8_t *h = st_have + mul48(row);
        uint8_t lo = 0xFF, hi = 0;
        for (uint8_t col = 0; col < 48; ++col)
        {
            uint8_t c = *t++;
            if (c & 0x3F)       /* пуст только глиф 0 */
            {
                if (lo == 0xFF) lo = col;
                hi = col;
            }
            if (!full && h[col] == c) continue;
            h[col] = c;
            const uint8_t *g = statfont + ((c & 0x3F) << 3);
            const uint8_t *cv = CONV[c >> 7];
            volatile uint8_t *p = base + col;
            for (uint8_t l = 0; l < 8; ++l, p = nextl(p)) *p = cv[g[l]];
        }
        OPAQUE(t);
        st_n[row] = 0;
        if (lo != 0xFF)
        {
            st_lo[row] = (uint8_t)(lo >> 1);
            st_n[row] = (uint8_t)((hi >> 1) - (lo >> 1) + 1);
        }
    }
    if (!pend)
    {
        rflags &= (uint8_t)~RF_STATUS;
        return;
    }
    uint8_t lo = 0xFF, hi = 0;
    volatile uint8_t *p7 = (volatile uint8_t *)laddr(219, (uint8_t)sroll);
    for (uint8_t k = 0; k < 24; ++k, p7 += 2)
    {
        uint8_t c = *t++;
        if (c & 0x3F)
        {
            if (lo == 0xFF) lo = k;
            hi = k;
        }
        if (!full && st_have[144 + k] == c) continue;
        st_have[144 + k] = c;
        const uint8_t *g = statfont + ((c & 0x3F) << 3);
        uint8_t f = fill[pfcol[1 + (c >> 6)]];
        volatile uint8_t *p = p7;
        for (uint8_t l = 0; l < 8; ++l)
        {
            uint8_t gl = g[l];
            uint8_t bl = (uint8_t)(exp4[gl >> 4] & f), bh = (uint8_t)(exp4[gl & 15] & f);
            p[0] = bl; p[1] = bh;
            p = nextl(p);
            p[0] = bl; p[1] = bh;
            p = nextl(p);
        }
    }
    st_n[3] = 0;
    if (lo != 0xFF)
    {
        st_lo[3] = lo;
        st_n[3] = (uint8_t)(hi - lo + 1);
    }
    rflags &= (uint8_t)~RF_STATUS;
}

/* ------------------------------------------------------------------- кадр */
/* сдвиг окна карты от o к lms: строки на k (новая строка i — старая i + k), столбцы на
   результат (|dx| < 48); NOSHIFT — не сдвиг */
constexpr int16_t NOSHIFT = 0x7FFF;
static int16_t lms_shift(const uint16_t *o, int8_t *pk)
{
    static const int8_t ks[7] = { 0, 1, -1, 2, -2, 3, -3 };
    for (uint8_t t = 0; t < 7; ++t)
    {
        int16_t k = ks[t];
        uint8_t i0 = 0, i1 = 24;
        if (k < 0) i0 = (uint8_t)-k;
        else i1 = (uint8_t)(24 - k);
        const uint16_t *q = o + k;
        int16_t d = (int16_t)(lms[i0] - q[i0]);
        if (d <= -48 || d >= 48) continue;
        uint8_t i = (uint8_t)(i0 + 1);
        for (; i < i1; ++i)
            if ((int16_t)(lms[i] - q[i]) != d) break;
        if (i < i1) continue;
        *pk = (int8_t)k;
        return d;
    }
    return NOSHIFT;
}

/* строки битовой карты (6 байт) и их признаков: новая строка i — старая i + k, новые — нули */
static void rows_move(uint8_t *m, uint8_t *r, int8_t k)
{
    if (k > 0)
    {
        uint8_t n = (uint8_t)(24 - k);
        uint16_t *d = (uint16_t *)m, *s = (uint16_t *)(m + row6[(uint8_t)k]);
        const uint8_t *rs = r + k;
        for (uint8_t i = 0; i < n; ++i, d += 3, s += 3)
        {
            d[0] = s[0];
            d[1] = s[1];
            d[2] = s[2];
            r[i] = rs[i];
        }
        for (uint8_t i = n; i < 24; ++i, d += 3)
        {
            d[0] = 0;
            d[1] = 0;
            d[2] = 0;
            r[i] = 0;
        }
    }
    else
    {
        uint8_t n = (uint8_t)-k;
        uint16_t *d = (uint16_t *)(m + 144), *s = (uint16_t *)(m + 144 - row6[n]);
        const uint8_t *rs = r - n;
        for (uint8_t i = 23; i >= n; --i)
        {
            d -= 3;
            s -= 3;
            d[0] = s[0];
            d[1] = s[1];
            d[2] = s[2];
            r[i] = rs[i];
        }
        d = (uint16_t *)m;
        for (uint8_t i = 0; i < n; ++i, d += 3)
        {
            d[0] = 0;
            d[1] = 0;
            d[2] = 0;
            r[i] = 0;
        }
    }
}

/* crows: новая строка i — старая i + k */
static void crows_move(int8_t k)
{
    uint16_t *p = (uint16_t *)crows;
    for (uint8_t c = 128; c; --c, p += 2)
    {
        uint16_t lo = p[0], hi = p[1];      /* строки 0..15, 16..23 */
        if (!(lo | hi)) continue;
        if (k > 0)
            for (int8_t n = k; n; --n)
            {
                lo >>= 1;
                if (hi & 1) lo |= 0x8000;
                hi >>= 1;
            }
        else
            for (int8_t n = k; n; ++n)
            {
                hi <<= 1;
                if (lo & 0x8000) hi |= 1;
                hi &= 0xFF;
                lo <<= 1;
            }
        p[0] = lo;
        p[1] = hi;
    }
}

/* fetch сдвинул окно карты: dirty и amask — к новым строкам want (light — переход после первого
   вывода: dirty пуст, amask заново после него) */
static void track_move(uint8_t light)
{
    int8_t k = 0;
    int16_t dx = NOSHIFT;
    if (!(rflags & RF_FULL))
    {
        dx = fshift;                /* plms — lms до fetch */
        if (dx == NOSHIFT) dx = lms_shift(plms, &k);
    }
    fshift = 0;                     /* fetch копит сдвиг до сюда */
    for (uint8_t i = 0; i < 24; ++i) plms[i] = lms[i];
    if (dx == NOSHIFT || (k && dx))
    {
        rflags |= RF_FULL | RF_ANIM;
        acc_ok = 0;
        return;
    }
    if (k == 0) acc_dx += dx;
    else if (acc_dx == 0) acc_k = (int8_t)(acc_k + k);
    else acc_ok = 0;
    if (light && k == 0) return;
    if (k)
    {
        rows_move(dirty, drow, k);
        rows_move(amask, arow, k);
        crows_move(k);
        if (k > 0) amask_rect((uint8_t)(24 - k), 23, 0, 47);
        else amask_rect(0, (uint8_t)(-k - 1), 0, 47);
    }
    else if (dx)
    {
        mask_shift(dirty, dx);
        mask_shift(amask, dx);
        if (dx > 0) amask_rect(0, 23, (uint8_t)(48 - dx), 47);
        else amask_rect(0, 23, 0, (uint8_t)(-dx - 1));
    }
}

/* рулон: поле на dy строк вверх (dy < 0 — вниз); строка состояния остаётся на месте; async —
   регистр смещения и строку состояния в кадровом прерывании (TI->present) */
void do_roll(int16_t dy, uint8_t v, uint8_t async);   /* tiasm.s */

/* прошлый рулон показан (TI->present в кадровом прерывании); дальше прерывание его не делает */
static void rp_wait(void)
{
    while (rpend) ;
    tisafe = 0;
}

/* переход на БК-0011М: сдвинутая копия поля — в другую экранную страницу (подготовить её
   один раз за переход), она и станет видна */
static uint8_t scr_to2(void)
{
    if (!is_bk11) return 0;
    if (!tr_prep) scr_prep();
    tr_prep = 1;
    return 1;
}

/* рабочей (окно 040000) сделать другую страницу; видна станет по scr_show */
static void scr_swap(void)
{
    scr6 ^= 1;
    *(volatile uint16_t *)0177716 = scr6 ? MEMREG6 : MEMREG5;
}

/* сдвиг на dx столбцов: открывшиеся столбцы */
static void mark_cols(int16_t dx)
{
    uint8_t j0 = 0, j1;
    if (dx > 0)
    {
        j0 = (uint8_t)(48 - dx);
        j1 = 47;
    }
    else j1 = (uint8_t)(-dx - 1);
    for (uint8_t i = 0; i < 24; ++i) mark_span(i, j0, j1);
}

void ti_frame(uint8_t draw)
{
    uint8_t v = VFINE & 7;
    uint8_t scr = SCROLLING;        /* логика стоит: без столкновений; спрайты — в первом выводе */
    tisafe = 1;                     /* до rp_wait прошлый рулон может показать прерывание */
    if (scr) rp_wait();             /* переход: смена экранных страниц */

    if (rflags & RF_CHARS)
    {
        rflags &= (uint8_t)~RF_CHARS;
        coll_chars();
    }
    if (rflags & RF_MOVED)
    {
        rflags &= (uint8_t)~RF_MOVED;
        track_move(scr & tr_on);
    }
    if (!scr) collide();
    if (!draw) return;
    if (stat_part < 4) st_pend |= (uint8_t)(1 << stat_part);
    uint8_t tr_end = 0;
    if (!scr && tr_on)              /* конец перехода: всё заново, в скрытой странице */
    {
        tr_end = tr_prep;
        tr_on = tr_prep = 0;
        rflags |= RF_FULL | RF_ANIM;
    }

    uint8_t mode = 0;               /* 1 — рулон на dy строк, 2 — ещё и сдвиг на dx столбцов */
    int16_t dx = 0, dy = 0;
    if (!(rflags & RF_FULL))
    {
        int8_t k = acc_k;
        dx = acc_dx;
        if (!acc_ok) dx = lms_shift(dlms, &k);
        else if (k < -3 || k > 3 || dx <= -48 || dx >= 48) dx = NOSHIFT;
        if (dx == NOSHIFT) rflags |= RF_FULL;
        else
        {
            dy = (int16_t)(k * 8 + v - drawn_v);
            if (dy < -16 || dy > 16) rflags |= RF_FULL;
            else if (dx == 0)
            {
                if (dy != 0) mode = 1;
            }
            else if ((dx & 1) && HSCR) return;  /* нечётный шаг перехода в соседнюю половину не выводится */
            else mode = 2;
        }
    }
    if ((scr & tr_on) && mode == 2 && dy == 0)  /* переход после первого вывода: сдвиг и новые столбцы */
    {
        uint8_t to2 = scr_to2();
        int16_t n = (int16_t)(dx + hid_dx);
        if (to2 && hid_ok && n > -48 && n < 48)
        {   /* скрытую страницу — на месте, на две пачки: копия между страницами идёт через буфер */
            scr_swap();
            hshift(n, 0);
        }
        else
        {
            n = dx;
            hshift(dx, to2);
            if (to2) scr_swap();
        }
        hid_ok = to2;
        hid_dx = dx;
        if (n > 0) draw_full(v, (uint8_t)(48 - n), (uint8_t)n);
        else draw_full(v, 0, (uint8_t)-n);
        if (to2) scr_show();
        for (uint8_t i = 0; i < 24; ++i) dlms[i] = lms[i];
        acc_dx = 0;
        return;
    }
    hid_ok = 0;                     /* вывод с отметками — только в одной странице */

    spr_all(v);

    if (rflags & RF_ANIM)
    {
        rflags &= (uint8_t)~RF_ANIM;
        find_anim();
    }

    uint8_t anyg = glyph_diff(gdb), to2 = 0;

    if (rflags & RF_FULL)
    {
        if (tr_end)
        {
            scr_swap();
            to2 = 1;
        }
        draw_full(v, 0, 48);
        for (uint8_t k = 0; k < 144; ++k) dirty[k] = 0;
        for (uint8_t i = 0; i < 24; ++i) drow[i] = 0;
        for (uint8_t n = 0; n < NSPR; ++n) mark_spr(&sp[n], v, 0, 0);
        rflags &= (uint8_t)~RF_FULL;
    }
    else
    {
        if (dy)
        {
            uint8_t async = 0;
#if !defined(TESTMODE) && !defined(DIAG)  /* проверка сборок сверяет экран в начале кадра; DIAG — без своего стека */
            if (is_bk11 && !scr && dy >= -2 && dy <= 2) async = 1;
#endif
            rp_wait();
            do_roll(dy, v, async);
        }
        if (mode == 2)
        {
            if (scr) to2 = scr_to2();
            hshift(dx, to2);
            if (to2) scr_swap();
            mark_cols(dx);
        }
        if (!(scr & tr_on))
        {
            for (uint8_t n = 0; n < NSPR; ++n)
            {
                struct spr *p = &sp[n], *o = &sp_old[n];
                if (!mode && p->sum == o->sum && p->y0 == o->y0 && p->y1 == o->y1 && p->h == o->h) continue;
                mark_spr(o, v, dy, dx);
                mark_spr(p, v, 0, 0);
            }
            if (anyg) anim_dirty();
        }
    }
    for (uint8_t i = 0; i < 24; ++i) dlms[i] = lms[i];
    acc_dx = 0;
    acc_k = 0;
    acc_ok = 1;
    drawn_v = v;
    draw_dirty(v);
    if (to2) scr_show();
    for (uint8_t n = 0; n < NSPR; ++n) sp_old[n] = sp[n];
    if (scr) tr_on = 1;             /* строка состояния — после перехода (в другой странице — копия) */
    else
    {
        rp_wait();
        draw_status();
    }
}
