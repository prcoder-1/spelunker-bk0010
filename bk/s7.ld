/* Код в сегменте 7 страницы PG_SCR (scr7.s): с 0170000, без ссылок наружу */
OUTPUT_FORMAT("a.out-pdp11")
SECTIONS
{
    . = 0170000;
    .text : { *(.text) }
    .data : { *(.data) }
    .bss : { *(.bss) *(COMMON) }
}
