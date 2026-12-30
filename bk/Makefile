# Ядро 01000..037777 и оверлеи в страницах СМК-512 (режим Std10): HI — логика, TI — вывод,
# PIC — заставка, правила и звук. БК-0010 и БК-0011М с СМК-512, загрузка с дискеты ANDOS.
# Отладочные сборки (B= и OUT= — свои каталоги): DEBUG=-DTESTMODE — проверка сборок,
# DEBUG=-DSWEEP — обход карты, DEBUG=-DDIAG ASDEBUG="--defsym DIAG=1" — профиль (TECHNICAL.md)

# цель, не прошедшая проверку пределов (mkbin.py --check), удаляется: иначе следующий make её не пересоберёт
.DELETE_ON_ERROR:
# не длиннее 8 знаков — имя файла на дискете ANDOS
PROJECT=SPELUNK
VERSION=1.0

OUT=bin/smk
B=build/smk
BIN=$(OUT)/$(PROJECT).BIN
IMG=$(OUT)/$(PROJECT)_V$(VERSION).IMG

CC=pdp11-aout-gcc
AS=pdp11-aout-as
LD=pdp11-aout-ld
OPT_FLAG=-Os -mlra -fno-reorder-blocks -fno-caller-saves -fno-if-conversion
XGCC=$(HOME)/xgcc
LIBGCC=$(shell $(CC) -m10 -m1801vm1 -msoft-float $(OPT_FLAG) -print-libgcc-file-name)
CFLAGS=-std=gnu23 -fomit-frame-pointer -msoft-float -fcprop-registers -nostartfiles -nodefaultlibs -nostdlib \
	-m10 -m1801vm1 $(OPT_FLAG) -fexec-charset=KOI8-R -I. -I$(XGCC)/include \
	-DVERSION=$(VERSION) $(DEBUG)
ASFLAGS=-mno-fpu -mlimited-eis $(ASDEBUG)

# ядро: helpers.s/div.s подменяют __mulhi3/__divhi3 из libgcc (div.s — верное знаковое деление)
KERNEL_SRC=crt0.s memory.s helpers.s div.s tools.c main.c smk.c load.c text.c glyph.s font.s \
	kasm.s map.c screen.c input.c sound.c gen/tabs.c
HI_SRC=hihdr.s hiasm.s hidisp.s game1.c game2.c game3.c gen/imgb.s gen/sndt.s gen/animt.s
TI_SRC=tihdr.s tiasm.s tispr.s pfhit.s ti.c coll.c tiscr.s
PIC_SRC=pichdr.s pic.c picsnd.s gen/ttab.c
ALL=$(BIN) $(OUT)/LOGIC1.OVL $(OUT)/RENDER1.OVL $(OUT)/INTRO.OVL $(IMG)
KERNEL_OBJ=$(patsubst %,$(B)/%.o,$(basename $(KERNEL_SRC)))
HI_OBJ=$(patsubst %,$(B)/%.o,$(basename $(HI_SRC)))
TI_OBJ=$(patsubst %,$(B)/%.o,$(basename $(TI_SRC)))
PIC_OBJ=$(patsubst %,$(B)/%.o,$(basename $(PIC_SRC)))

# данные в страницах СМК (адреса — files.h); на дискету кладутся следом
include gen/img.mk
DATA=gen/LOGIC1.DAT gen/LOGIC2.DAT gen/RENDER.DAT gen/MAP1A.DAT gen/MAP1B.DAT gen/MAP1C.DAT \
	gen/MAP2A.DAT gen/MAP2B.DAT gen/MAP2C.DAT gen/INTRO.DAT

.PHONY: all asm-files sizes font g-mpi clean
.SECONDARY:

all: $(ALL)

$(B) $(OUT):
	mkdir -p $@

$(B)/%.o: %.c $(wildcard *.h) gen/img.h gen/anim.h | $(B)
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -c -o $@ $<

$(B)/%.o: %.s defs.inc | $(B)
	@mkdir -p $(dir $@)
	$(AS) $(ASFLAGS) -o $@ $<

$(B)/kasm.o $(B)/hiasm.o $(B)/hidisp.o: gen/img.inc
$(B)/hiasm.o $(B)/hidisp.o $(B)/tispr.o $(B)/pfhit.o: gen/zp.inc
$(B)/ti.o $(B)/coll.o: CFLAGS+=-DZK
$(B)/game1.o $(B)/game2.o $(B)/game3.o: CFLAGS+=-DHI_OVL

# данные из образа памяти Atari (../unpacked)
gen/img.h gen/img.mk gen/img.inc gen/imgb.s gen/sndt.s gen/animt.s gen/pick.h $(DATA) gen/tabs.c gen/ttab.c: tools/gen_data.py
	python3 -I tools/gen_data.py ../unpacked gen

gen/zp.inc: atari.h tools/mkzp.py
	python3 -I tools/mkzp.py atari.h $@

$(B)/coll.o: gen/colltab.c
$(B)/pic.o: gen/tree.c
gen/tree.c: tools/mktree.py
	python3 -I tools/mktree.py $@
gen/colltab.c: tools/mkcoll.py
	python3 -I tools/mkcoll.py $@ gen/RENDER.DAT
gen/RENDER.DAT gen/anim.h: gen/colltab.c

# шрифт уже лежит в font.s; пересоздать — make font (ПЗУ ОС Atari XL/XE)
ATARI_OS?=$(HOME)/emulators/atari/roms/ATARIXL.ROM
font:
	python3 tools/mkfont.py $(ATARI_OS) font.s

$(B)/kernel.out: $(KERNEL_OBJ) kernel.ld
	$(LD) -T kernel.ld -Map $(B)/kernel.map -o $@ $(KERNEL_OBJ) $(LIBGCC)
	@python3 tools/mkbin.py --check $@ 0o1000 0o40000

# оверлей зовёт ядро по его символам
$(B)/HI.out: $(HI_OBJ) hi.ld $(B)/kernel.out
	$(LD) -T hi.ld -R $(B)/kernel.out -Map $(B)/HI.map -o $@ $(HI_OBJ) $(LIBGCC)
	@python3 tools/mkbin.py --check $@ 0o120000 $(IMGW_BASE)

$(B)/TI.out: $(TI_OBJ) ti.ld $(B)/kernel.out
	$(LD) -T ti.ld -R $(B)/kernel.out -Map $(B)/TI.map -o $@ $(TI_OBJ) $(LIBGCC)
	@python3 tools/mkbin.py --check $@ 0o120000 0o160000

$(OUT)/RENDER1.OVL: $(B)/TI.out | $(OUT)
	python3 tools/mkbin.py --split $< $(OUT)/RENDER.OVL 0o120000 12288

# заставка и правила — за картинкой заставки (INTRO.DAT до 0134450); bss нет
$(B)/PIC.out: $(PIC_OBJ) pic.ld $(B)/kernel.out
	$(LD) -T pic.ld -R $(B)/kernel.out -Map $(B)/PIC.map -o $@ $(PIC_OBJ) $(LIBGCC)
	@python3 tools/mkbin.py --check $@ 0o140000 0o160000

$(OUT)/INTRO.OVL: $(B)/PIC.out | $(OUT)
	python3 tools/mkbin.py $< $@ 0o140000

$(BIN): $(B)/kernel.out | $(OUT)
	python3 tools/mkbin.py $< $@

# всегда два файла по ≤ 12 КБ (буфер загрузки в видеопамяти): LOGIC1.OVL, LOGIC2.OVL
$(OUT)/LOGIC1.OVL: $(B)/HI.out | $(OUT)
	python3 tools/mkbin.py --split $< $(OUT)/LOGIC.OVL 0o120000 12288

# «+» — автостарт с дискеты
$(IMG): ANDOS.IMG tools/mkandos.py $(BIN) $(OUT)/LOGIC1.OVL $(OUT)/RENDER1.OVL $(OUT)/INTRO.OVL $(DATA)
	python3 tools/mkandos.py ANDOS.IMG $@ +$(BIN) $(OUT)/LOGIC1.OVL $(OUT)/LOGIC2.OVL $(OUT)/RENDER1.OVL $(OUT)/RENDER2.OVL $(OUT)/INTRO.OVL $(DATA)

# запуск образа дискеты на Gryphon-MPI (СМК)
GMPI_API_URL=http://10.0.0.55/api
GMPI_UPLOAD_DIR=/BK_Uploads
GMPI_NAME=$(notdir $(IMG))
g-mpi: $(IMG)
	curl -i -o /dev/null -X POST -H "Content-Type: multipart/form-data" -F "storeas=$(GMPI_UPLOAD_DIR)/$(GMPI_NAME)" -F "size=$$(stat -c%s $(IMG))" -F "file=@$(IMG)" "$(GMPI_API_URL)/upload"
	curl -i -s -o /dev/null "$(GMPI_API_URL)/setdrv?drv=F0&path=$(GMPI_UPLOAD_DIR)/$(GMPI_NAME)"
	curl -i -s -o /dev/null "$(GMPI_API_URL)/run?dev=smk&emu10=no"

sizes: all
	@pdp11-aout-size $(B)/*.out

# отладка: .s из .c — в asm/, чтобы посмотреть сгенерированный ассемблер
asm-files:
	mkdir -p asm
	for f in $(filter %.c,$(KERNEL_SRC) $(HI_SRC) $(TI_SRC) $(PIC_SRC)); do $(CC) $(CFLAGS) -S -fverbose-asm -o asm/$${f%.c}.s $$f; done

clean:
	rm -rf build bin asm
