/* Оверлей HI: код в окне страницы СМК 0120000..0157777 (TARGET=smk), линкуется с -R kernel.out */
OUTPUT_FORMAT("a.out-pdp11")
SECTIONS
{
    . = 0120000;
    .text : { *(.text) }
    .data : { *(.data) }
    .bss :
    {
        ___hi_bss_start = .;
        *(.bss) *(COMMON)
        . = ALIGN(2);
        ___hi_bss_end = .;
    }
}
