/*
 * Загрузка файлов игры (files.h) в страницы СМК-512.
 *
 * Файлы читаются EMT 36 в раскладке, в которой запущена игра (БК-0010 — Std10,
 * БК-0011М — Std11, страница 0; под ДОС там её резидент с обработчиком EMT 36),
 * во временный буфер в видеопамяти 040000..067777 (не больше 12 КБ на файл) и
 * копируются в свои страницы. На время загрузки экран — в режиме РП: видна
 * только четверть 070000..077777 с надписью.
 */
#include "smk.h"
#include "text.h"
#include "emt.h"
#include "tools.h"
#include "files.h"

#define LOAD_BUF ((uint8_t *)040000)
#define RP_VRAM  0070000

struct file { const char *name; uint8_t page; uint16_t addr; };
static const struct file files[] = { FILES };

static struct EMT_36_PARAMS pb __attribute__((aligned(2)));

static uint8_t load(const char *n)
{
    pb.COMMAND = EMT_36_FILE_READ;
    pb.DATA_PTR = LOAD_BUF;
    pb.SIZE = 0;
    for (uint8_t i = 0; i < 16; ++i)
    {
        char c = *n;
        pb.NAME[i] = c ? c : ' ';
        if (c) ++n;
    }
    EMT_36((const char *)&pb);
    return pb.RESPONSE;
}

static void rp_text(uint8_t row, const char *s)
{
    uint8_t n = 0;
    while (s[n]) ++n;
    text_at((volatile uint8_t *)(RP_VRAM + (uint16_t)row * 64 + 32 - n), s, C_RED);
}

static void fail(const char *msg)
{
    SCROLL = SCROLL_FULL;
    vram_clear();
    text_at(VADDR(120, 4), msg, C_RED);
    for (;;) ;
}

static void copy(uint8_t *dst, const uint8_t *src, uint16_t n)
{
    uint16_t *d = (uint16_t *)dst;
    const uint16_t *s = (const uint16_t *)src;
    for (n = (uint16_t)((n + 1) >> 1); n; --n) *d++ = *s++;
}

void load_all()
{
    smk_home = smk_probe();
    if (!smk_home) fail("NEED SMK-512");
    /* ДОЗУ 128К (код модели в 0167776) — не СМК-512 */
    uint16_t model = *(volatile uint16_t *)0167776 & 0177400;
    if (model >= 0176000 && model <= 0177000) fail("NEED SMK-512 (512K)");
    for (volatile uint16_t *q = (volatile uint16_t *)RP_VRAM; q < (volatile uint16_t *)0100000; ++q) *q = 0;
    rp_text(20, "SPELUNKER");
    rp_text(34, "LOADING...");
    SCROLL = SCROLL_RP;
    constexpr uint16_t total = sizeof files / sizeof files[0];
    for (uint16_t i = 0; i < total; ++i)
    {
        const struct file *f = &files[i];
        rp_text(48, f->name);
        if (load(f->name)) fail(f->name);
        uint16_t len = pb.CUR_SIZE;
        page(f->page);
        copy((uint8_t *)f->addr, LOAD_BUF, len);
        smk_set(smk_home);
        volatile uint8_t *bar = (volatile uint8_t *)(RP_VRAM + 62 * 64 + 4);   /* полоса прогресса */
        uint16_t w = (uint16_t)((i + 1) * 56u / total);
        for (uint16_t k = 0; k < w; ++k)
        {
            bar[k] = 0377;
            bar[k + 64] = 0377;
        }
        rp_text(48, "            ");
    }
    vram_clear();
    SCROLL = SCROLL_FULL;
}
