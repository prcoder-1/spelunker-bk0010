# Стенд сравнения логики с оригиналом (эмулятор 6502 на Python)
# make -C test            — сборка
# make -C test run N=3000 SEED=1
N?=2000
SEED?=1
LOG?=log.bin
TELE?=0
SRC=host.c ../game1.c ../game2.c ../game3.c ../coll.c coll_ref.c ../gen/tabs.c ../gen/charset0.c
CFLAGS=-DHOST -std=gnu23 -O1 -g -Wall -Wno-unused-function -iquote .. -fsanitize=address,undefined

host: $(SRC) $(wildcard ../*.h) ../gen/img.h
	gcc $(CFLAGS) -o $@ $(SRC)

run: host
	./host $(N) $(SEED) ../gen $(TELE) > $(LOG)
	python3 -I ref.py $(LOG) ../../unpacked ../gen/img.h --cov cov.txt

# pf_hit (pfhit.s) против Си-образца на самой БК: make -C test bkpf -> bkpf.bin,
# в эмуляторе (bk10) bk_load bkpf.bin; прогон кончается на HALT, итог — pft[] (nm bkpf.out)
BKOPT=-std=gnu23 -fomit-frame-pointer -msoft-float -nostdlib -m10 -m1801vm1 -Os -mlra \
	-fno-reorder-blocks -fno-caller-saves -fno-if-conversion -I.. -I$(HOME)/xgcc/include -DSMK -DZK
BKLIB=$(shell pdp11-aout-gcc -m10 -m1801vm1 -msoft-float -Os -mlra -print-libgcc-file-name)
BKASM=crt0 memory helpers div
.PHONY: bkpf run clean
bkpf: bkpf.bin
bkpf.bin: bkpf.c ../coll.c ../coll.h ../pfhit.s ../defs.inc ../gen/zp.inc $(addprefix ../,$(addsuffix .s,$(BKASM)))
	sed 's/^\t\.include "defs\.inc"/&\nCK = 070000\nCB = 070200/' ../pfhit.s > bk_pfhit.s
	for f in $(BKASM); do pdp11-aout-as -mno-fpu -mlimited-eis -I.. -o bk_$$f.o ../$$f.s || exit 1; done
	pdp11-aout-as -mno-fpu -mlimited-eis -I.. -o bk_pfhit.o bk_pfhit.s
	pdp11-aout-gcc $(BKOPT) -c -o bk_bkpf.o bkpf.c
	pdp11-aout-ld -T ../kernel.ld -o bkpf.out $(addprefix bk_,$(addsuffix .o,$(BKASM))) bk_bkpf.o bk_pfhit.o $(BKLIB)
	python3 ../tools/mkbin.py --check bkpf.out 0o1000 0o40000
	python3 ../tools/mkbin.py bkpf.out $@

clean:
	rm -f host cov.txt log.bin bkpf.bin bkpf.out bk_*.o bk_pfhit.s
