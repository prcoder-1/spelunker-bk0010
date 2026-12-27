/* Оверлей PIC: код в окне страницы PG_PIC с 0140000 (за картинкой заставки), линкуется с -R kernel.out */
OUTPUT_FORMAT("a.out-pdp11")
SECTIONS
{
    . = 0140000;
    .text : { *(.text) }
    .data : { *(.data) }
    .bss : { *(.bss) *(COMMON) }
}
