#!/usr/bin/env python3
"""Упаковка блоков данных (.BIN с заголовком адрес/длина) в страницы СМК.

    pack.py [--streams N] ИМЯ ПЕРВАЯ_СТРАНИЦА КАТАЛОГ_ВЫХОДА блок.BIN ...

--streams N: каждый блок начинается с N смещений потоков — потоки кладутся отдельными
блоками (каждый в своей странице), индекс блока = элемент * N + поток.

Блоки кладутся подряд в окна страниц 0120000..0157777 (блок не пересекает
границу страницы), страницы режутся на файлы ИМЯ1, ИМЯ2 ... не длиннее 12288
байт (буфер загрузки). Пишет ИМЯ.h: NAME_COUNT, NAME_page[], NAME_addr[] и
NAME_FILES для таблицы загрузчика (страница — ПЕРВАЯ_СТРАНИЦА + n).
"""
import os
import struct
import sys

BASE, PAGE, LIMIT = 0o120000, 16384, 12288


def main():
    args = sys.argv[1:]
    streams = 0
    if args[0] == '--streams':   # блок = заголовок из N смещений + N потоков: потоки — отдельными блоками
        streams = int(args[1])
        args = args[2:]
    name, first, outdir = args[0], args[1], args[2]
    blocks = []
    for p in args[3:]:
        d = open(p, 'rb').read()
        _, ln = struct.unpack('<HH', d[:4])
        b = d[4:4 + ln]
        if not streams:
            blocks.append(b)
            continue
        offs = [struct.unpack('<H', b[k * 2:k * 2 + 2])[0] for k in range(streams)] + [len(b)]
        blocks += [b[offs[k]:offs[k + 1]] for k in range(streams)]
    pages, index = [], []
    for b in blocks:
        if len(b) > PAGE:
            sys.exit('pack: блок %d байт больше страницы' % len(b))
        if not pages or len(pages[-1]) + (len(pages[-1]) & 1) + len(b) > PAGE:
            pages.append(bytearray())
        pg = pages[-1]
        if len(pg) & 1:
            pg.append(0)
        index.append((len(pages) - 1, BASE + len(pg)))
        pg += b
    # старые файлы этого набора (их могло быть больше) — прочь
    import glob
    for old in glob.glob(os.path.join(outdir, name.upper() + '[0-9]*')):
        os.remove(old)
    files = []
    for k, pg in enumerate(pages):
        for off in range(0, len(pg), LIMIT):
            fn = '%s%d' % (name.upper(), len(files) + 1)
            data = pg[off:off + LIMIT]
            with open(os.path.join(outdir, fn), 'wb') as f:
                f.write(struct.pack('<HH', BASE + off, len(data)) + data)
            files.append((fn, k, BASE + off))
    up = name.upper()
    with open(os.path.join(outdir, name.lower() + '.h'), 'w') as f:
        f.write('/* создан tools/pack.py — не править */\n#pragma once\n')
        f.write('#define %s_COUNT %d\n' % (up, len(index) // max(1, streams)))
        if streams:
            f.write('#define %s_STREAMS %d   /* блок i*%d+k — поток k элемента i */\n' % (up, streams, streams))
        f.write('static const uint8_t %s_page[%d] = {%s};\n' % (name.lower(), len(index), ', '.join('%s + %d' % (first, i[0]) for i in index)))
        f.write('static const uint16_t %s_addr[%d] = {%s};\n' % (name.lower(), len(index), ', '.join('0%o' % i[1] for i in index)))
        f.write('#define %s_FILES %s\n' % (up, ', '.join('{"%s", %s + %d, 0%o}' % (fn, first, k, a) for fn, k, a in files)))
    print('%s: %d блоков, страниц %d (%s), файлов %d' % (name, len(index), len(pages), ', '.join(str(len(p)) for p in pages), len(files)))


main()
