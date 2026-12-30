/ Общие константы ассемблера — те же, что в заголовках Си (в скобках)

/ rflags: что пересчитать в TI (ti.h)
RF_FETCH = 1
RF_FULL = 2
RF_STATUS = 4
RF_ANIM = 010
RF_CHARS = 020
RF_MOVED = 040

/ коды 0177130 страниц в режиме Std10 (smk.c, 060 | page_code[n])
PC_MAPA = 060 | 02000 | 4		/ PG_MAPA = 3
PC_MAPB = 060 | 010			/ PG_MAPB = 4
PC_TITLE = 060 | 02001			/ PG_TITLE = 9
PG_PIC = 012

/ включить страницу СМК кодом code: строб, код, снятие строба — только MOV
.macro SMKSW code
	mov	$06, @$0177130
	mov	\code, @$0177130
	mov	$0, @$0177130
.endm

/ входы оверлеев (ti.h, pic.h)
TI_PRESENT = 0120004
PIC_SOUND = 0140004
PIC_PULSE = 0140006

/ экран (plat.h)
VRAM = 040000
YOFF = 2				/ строка БК = строка развёртки Atari + YOFF
MEM5 = 017400				/ 0177716: в окне 040000 страница 5 (MEMREG5)
MEM6 = 074400				/ ... страница 6 (MEMREG6)

/ сегмент 7 страницы TI (ti.c; ti_init и RENDER.DAT из tools/mkcoll.py)
CSBK = 0170000				/ глифы в формате БК: 8 плоскостей по 0400
CSBKC = CSBK + 0200
PPMC = 0174200				/ P0+P1: маска точек по (int8)((d0 << 4) | d1)
PPCC = 0174600				/ ... их цвета
CONV0 = 0175200				/ байт глифа (со знаком) -> байт БК: таблица сдвинута на 128
CONV1 = 0175600				/ ... для инверсного символа (PF3)
CK = 0176000				/ символ & 0177 -> номер байта маски csd_* (c >> 3)
CB = 0176200				/ ... и разряд в нём
ISA = 0176400				/ (int8)символ + 0200 -> анимированный ли (не 0)

/ zp для TI: зеркало $6A..$A2 в ядре (atari.h ZK, заполняет HI->rprep); поля — gen/zp.inc
ZK = _zk - 0152

/ спрайты TI (ti.c): struct spr, struct sd
NSPR = 6
SP_Y0 = 0
SP_Y1 = 1
SP_H = 2
SP_J0 = 3
SP_J1 = 4
SP_SUM = 6
SD_Y0 = 0
SD_Y1 = 1
SD_H = 2
SD_BIT = 3
SD_J0 = 4
SD_J1 = 5
SD_NF = 6
SD_PAIR = 7
SD_DATA = 010
SD_SIZE = 014
