#!/usr/bin/env python3
"""Шрифт из ПЗУ монитора БК-0010, развёрнутый в слова цветного режима.

    mkfont.py monit10.rom font.s

Глиф кода 020 лежит с 0112036, 10 строк, бит 0 — левая точка. В font.s — знаки
040..0177 и кириллица 0300..0337 (128 глифов по 10 слов), цвет «красный» (11),
нужный цвет вырезает маска в glyph.s. Нужен там, где EMT монитора недоступны:
на БК-0011М в режиме СМК Std10 ПЗУ БОС отключено.
"""
import sys

rom = open(sys.argv[1], 'rb').read()
spread = [sum(((v >> b) & 1) * (3 << (2 * b)) for b in range(4)) for v in range(16)]
base = 0o112036 - 0o100000
with open(sys.argv[2], 'w') as f:
    f.write('/ создан tools/mkfont.py из monit10.rom — не править\n\t.globl _font2\n\t.text\n\t.even\n_font2:\n')
    for code in list(range(0o40, 0o200)) + list(range(0o300, 0o340)):
        g = rom[base + (code - 0o20) * 10: base + (code - 0o20) * 10 + 10]
        w = [spread[b & 15] | (spread[b >> 4] << 8) for b in g]
        f.write('\t.word %s\t/ %03o\n' % (', '.join('0%o' % x for x in w), code))
