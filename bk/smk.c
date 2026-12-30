#include "smk.h"

uint8_t cur_page;
uint16_t cur_code;
uint16_t smk_home;

/* разряды номера страницы в коде 0177130 разбросаны */
const uint16_t page_code[16] =
{
    0, 02000, 04, 02004, 010, 02010, 014, 02014,
    01, 02001, 05, 02005, 011, 02011, 015, 02015,
};

void page(uint8_t n)
{
    cur_page = n;
    cur_code = (uint16_t)(060 | page_code[n & 15]);
    smk_set(cur_code);
}
