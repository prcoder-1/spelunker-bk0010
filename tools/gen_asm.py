# Генератор листинга ca65 для Spelunker (Atari, файловая версия Homesoft)
# python3 -I gen_asm.py <образ64k> <шрифт 1 КБ> <out.asm> <out_ref.bin>
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from op6502 import OPS, SIZE
from trace6502 import Tracer

img = bytearray(open(sys.argv[1], 'rb').read())
blk4 = open(sys.argv[2], 'rb').read()
img[0x3C00:0x4000] = blk4[:0x400]     # шрифт игры, распакованный из блока 4
M = img

# ---------------------------------------------------------------- конфигурация
SECTIONS = [
    (0x0400, 0x4000, 'main'),
    (0xB938, 0xBB59, 'hs'),
    (0xC000, 0xD000, 'packed'),
    (0xD800, 0xFE00, 'packed'),
]
CODE_REGIONS = [(0x0400, 0x3C00), (0xB938, 0xB9C7), (0xBA04, 0xBB53)]
ENTRIES = [0x3503, 0x2B65, 0x2C22, 0x2C84, 0xB938, 0xB977, 0xBA04,
           0x3595, 0x045E, 0x3B85, 0x3BA1]
NORETURN = {0xE474}

NAMES = {
    0x0400: 'Start', 0x0403: 'MakeRowTab', 0x044C: 'SmoothScroll', 0x045E: 'JoyScroll',
    0x06D9: 'HS_FetchBlock', 0x0732: 'HS_BlockTab', 0x073F: 'StatusFont',
    0x2964: 'GameStart', 0x2A1A: 'InitAntic', 0x2A29: 'InitColors', 0x2A36: 'InitPokes',
    0x2A8C: 'InitCopyTab', 0x2A96: 'DL_Game', 0x2B65: 'VBI', 0x2C22: 'DLI', 0x2C84: 'KbdIRQ',
    0x30BD: 'DL_30BD', 0x343E: 'DL_343E', 0x3503: 'Title', 0x3595: 'ProtCheck',
    0x392F: 'DL_Title', 0x39E1: 'TitleText', 0x3AA9: 'TitleText2', 0x3B71: 'Digits', 0x3B80: 'XEX_Colors',
    0x3B85: 'XEX_Init1', 0x3BA1: 'XEX_Init2', 0x3C00: 'Charset',
    0xB938: 'HS_CopyUnderROM', 0xB977: 'HS_LoadOverlay', 0xBA00: 'HS_PackStart',
    0xBA02: 'HS_PackEnd', 0xBA04: 'HS_Unpack',
}

BLOCK = {
    0x0400: 'Точка входа игры (сюда переходит заставка по JMP $0400).',
    0x0403: 'Таблица адресов строк карты в $BC00: строки по $68 байт от $4000,\n'
            'строка не пересекает границу 4 КБ (требование ANTIC).',
    0x044C: 'Плавная прокрутка (VSCROL/HSCROL) по счётчикам $77/$78.',
    0x045E: 'Прокрутка по джойстику ($7B): ниоткуда не вызывается.',
    0x06D9: 'Homesoft: X = номер блока (0, 2, 4). Ищет сжатый блок под ПЗУ, задаёт\n'
            'параметры распаковщика $BA00-$BA03 и копирует блок через HS_CopyUnderROM.\n'
            'Блок 0 пересекает $D000: переход через дыру $D000-$D7FF сделан\n'
            'проверкой "< $DA → +8 страниц" (верно только для этих данных).',
    0x0732: 'Homesoft: адреса назначения сжатых блоков (начало, конец).',
    0x073F: 'Шрифт нижней части экрана, 64 символа: копируется в $9800-$99FF,\n'
            'DLI переключает на него CHBASE=$98.',
    0x2964: 'Старт игры: оверлей 0 (карта), очистка памяти, инициализация.',
    0x29F7: 'Запись значений по таблице InitPokes (векторы VBI/DLI/клавиатуры и др.).',
    0x2A1A: 'Начальные значения ANTIC $D400-$D40E (копируются по InitCopyTab).',
    0x2A29: 'Начальные цвета $D012-$D01E.',
    0x2A36: 'Пары (адрес, значение), 22 записи.',
    0x2A8C: 'Блоки копирования (длина, откуда, куда), 2 записи.',
    0x2A96: 'Display list игрового экрана: адреса LMS заполняются программно.',
    0x2B65: 'Немедленный VBI (VVBLKI). ОС перед входом уже сохранила A, X, Y.',
    0x2C22: 'DLI: основная часть игровой логики выполняется здесь.',
    0x2C84: 'Прерывание клавиатуры (VKEYBD).',
    0x3367: 'Загрузка оверлея 2.',
    0x33C6: 'Контрольная сумма кода от $3500; при несовпадении — вечный цикл.',
    0x3503: 'Вход после загрузки XEX (DOSINI): заставка, рекорд, ожидание START.',
    0x3595: 'Проверка защиты: в этой версии обойдена (JMP $35B3 выше).',
    0x392F: 'Display list заставки.',
    0x39E1: 'Текст заставки, внутренняя кодировка Atari, 40 символов в строке.',
    0x3B71: 'Коды цифр 0-9 во внутренней кодировке (рекорд на заставке).',
    0x3B7B: 'Переменные заставки.',
    0x3B80: 'Цвета COLOR0-COLOR4 для XEX_Init1.',
    0x3B85: 'Остатки загрузчика XEX (INIT-процедуры). Игрой не используются.',
    0x3BA1: 'Самомодифицирующийся код: в образе операнды уже после выполнения\n'
            '(исходно LDA $4000,X / STA $0400,X — перенос $4000-$5BFF в $0400-$1FFF).',
    0x3C00: 'Набор символов игры (режим ANTIC 4). Заполняется распаковкой блока 4\n'
            '(HS_LoadOverlay); в листинге — уже распакованное содержимое.\n'
            'Код перерисовывает во время игры символы $01-$08, $0C, $1A-$1D, $2F, $30,\n'
            '$40-$4B, $5D-$5F, $66, $75, $7B-$7F (анимация) из таблиц в $0400-$3BFF.',
    0xB938: 'Homesoft: копирование ($34/$35)+1 байт из ($32) в ($30) при отключённом\n'
            'ПЗУ (PORTB=$FE) и запрещённых NMI. Источник обходит $D000-$D7FF.',
    0xB977: 'Homesoft: загрузка оверлея X. Временный шрифт из ПЗУ в $8000,\n'
            'распаковка блока 4 (шрифт в $3C00), затем блока X в $4000-$97FF.',
    0xBA00: 'Параметры распаковщика: начало и конец сжатых данных.',
    0xBA04: 'Распаковщик Homesoft.',
}
INLINE = {
    0x296B: 'вероятно, заглушка Homesoft вместо дисковой загрузки',
    0x336E: 'вероятно, заглушка Homesoft вместо дисковой загрузки',
    0x30BA: 'тёплый перезапуск ОС',
    0x358D: 'обход ProtCheck',
    0x35B8: 'здесь RTS, записанный загрузчиком XEX',
    0xBA37: 'самомодификация',
    0xBA3E: 'самомодификация',
    0x3BAE: 'самомодификация',
    0x3BB1: 'самомодификация',
}
TEXT = [(0x39E1, 0x3B71)]
STRUCTS = {0x0732: ('words', 6), 0x2A36: ('poke', 22), 0x2A8C: ('copy', 2)}
DLS = [0x2A96, 0x30BD, 0x343E, 0x392F]
PACKED_BLOCKS = [
    (0xC000, 'Блок 0 (оверлей 0, часть 1): копируется в $4000-$5955 и распаковывается в $4000-$97FF.'),
    (0xD800, 'Блок 0 (оверлей 0, часть 2).'),
    (0xE156, 'Блок 2 (оверлей 2): копируется в $4000-$59B6 и распаковывается в $4000-$97FF.'),
    (0xFB0D, 'Блок 4 (набор символов): копируется в $3C00-$3E2C и распаковывается в $3C00-$3FFF.'),
    (0xFD3A, 'Не используется.'),
]

EQ_COMMON = {
    0x08: 'WARMST', 0x09: 'BOOTQ', 0x0A: 'DOSVEC', 0x0C: 'DOSINI', 0x10: 'POKMSK', 0x11: 'BRKKEY',
    0x12: 'RTCLOK', 0x41: 'SOUNDR', 0x42: 'CRITIC', 0x4D: 'ATRACT',
    0x0200: 'VDSLST', 0x0208: 'VKEYBD', 0x0216: 'VIMIRQ', 0x0222: 'VVBLKI', 0x0224: 'VVBLKD',
    0x022F: 'SDMCTL', 0x0230: 'SDLSTL', 0x0231: 'SDLSTH', 0x026F: 'GPRIOR', 0x0278: 'STICK0',
    0x0284: 'STRIG0', 0x02C0: 'PCOLR0', 0x02C4: 'COLOR0', 0x02C5: 'COLOR1', 0x02C6: 'COLOR2',
    0x02C7: 'COLOR3', 0x02C8: 'COLOR4', 0x02E0: 'RUNAD', 0x02E2: 'INITAD', 0x02F4: 'CHBAS',
    0x02FC: 'CH', 0x0244: 'COLDST', 0x03F8: 'BASICF',
    0xD300: 'PORTA', 0xD301: 'PORTB', 0xD302: 'PACTL', 0xD303: 'PBCTL',
    0xD400: 'DMACTL', 0xD401: 'CHACTL', 0xD402: 'DLISTL', 0xD403: 'DLISTH', 0xD404: 'HSCROL',
    0xD405: 'VSCROL', 0xD407: 'PMBASE', 0xD409: 'CHBASE', 0xD40A: 'WSYNC', 0xD40B: 'VCOUNT',
    0xD01F: 'CONSOL',
    0xE45C: 'SETVBV', 0xE45F: 'SYSVBV', 0xE462: 'XITVBV', 0xE474: 'WARMSV', 0xE477: 'COLDSV',
}
EQ_EXPR = {0x13: 'RTCLOK+1', 0x14: 'RTCLOK+2', 0x0201: 'VDSLST+1', 0x0209: 'VKEYBD+1',
           0x0223: 'VVBLKI+1', 0x0225: 'VVBLKD+1'}
EQ_W = {0xD000 + i: n for i, n in enumerate(
    'HPOSP0 HPOSP1 HPOSP2 HPOSP3 HPOSM0 HPOSM1 HPOSM2 HPOSM3 SIZEP0 SIZEP1 SIZEP2 SIZEP3 SIZEM '
    'GRAFP0 GRAFP1 GRAFP2 GRAFP3 GRAFM COLPM0 COLPM1 COLPM2 COLPM3 COLPF0 COLPF1 COLPF2 COLPF3 '
    'COLBK PRIOR VDELAY GRACTL HITCLR'.split())}
EQ_W.update({0xD200 + i: n for i, n in enumerate(
    'AUDF1 AUDC1 AUDF2 AUDC2 AUDF3 AUDC3 AUDF4 AUDC4 AUDCTL STIMER SKRES POTGO'.split())})
EQ_W.update({0xD20D: 'SEROUT', 0xD20E: 'IRQEN', 0xD20F: 'SKCTL', 0xD40E: 'NMIEN', 0xD40F: 'NMIRES'})
EQ_R = {0xD000 + i: n for i, n in enumerate(
    'M0PF M1PF M2PF M3PF P0PF P1PF P2PF P3PF M0PL M1PL M2PL M3PL P0PL P1PL P2PL P3PL '
    'TRIG0 TRIG1 TRIG2 TRIG3 PAL'.split())}
EQ_R.update({0xD200 + i: f'POT{i}' for i in range(8)})
EQ_R.update({0xD208: 'ALLPOT', 0xD209: 'KBCODE', 0xD20A: 'RANDOM', 0xD20D: 'SERIN',
             0xD20E: 'IRQST', 0xD20F: 'SKSTAT', 0xD40F: 'NMIST', 0xD40C: 'PENH', 0xD40D: 'PENV'})
WRITES = {'sta', 'stx', 'sty', 'inc', 'dec', 'asl', 'lsr', 'rol', 'ror'}

# ---------------------------------------------------------------- анализ
t = Tracer(M, CODE_REGIONS, noreturn=NORETURN)
t.run(ENTRIES)
if t.bad:
    print('Проблемы трассировки:', [(hex(a), w) for a, w in t.bad]); sys.exit(1)
code, owner = t.code, t.owner

def in_sect(a): return any(s <= a < e for s, e, _ in SECTIONS)
def is_main(a): return any(s <= a < e for s, e, k in SECTIONS if k != 'packed')

labels = {}       # адрес -> имя
def add_label(a):
    if not is_main(a): return
    if a in owner and owner[a] != a: a = owner[a]
    if a not in labels: labels[a] = NAMES.get(a) or (('L' if a in code else 'D') + f'{a:04X}')
for a in NAMES: add_label(a)
for a in ENTRIES: add_label(a)
for tg in t.xref: add_label(tg)

def opval(pc):
    m, md = OPS[M[pc]]; n = SIZE[md]
    if n == 2: v = M[pc+1]
    elif n == 3: v = M[pc+1] | M[pc+2] << 8
    else: v = None
    if md == 'rel': v = (pc + 2 + (v - 256 if v > 127 else v)) & 0xFFFF
    return m, md, v

idx_refs = set()
for pc in code:
    m, md, v = opval(pc)
    if md in ('abs', 'abx', 'aby', 'ind') and is_main(v):
        add_label(v)
        if md in ('abx', 'aby'): idx_refs.add(v)

# пары LDx #lo / STx A ... LDx #hi / STx A+1 -> #<метка / #>метка
imm_sym = {}
ins = sorted(code)
stores = []   # (индекс, адрес назначения, pc загрузки, значение)
for k, pc in enumerate(ins):
    m, md, v = opval(pc)
    if md == 'imm' and m in ('lda', 'ldx', 'ldy') and k + 1 < len(ins):
        p2 = ins[k+1]; m2, md2, v2 = opval(p2)
        if m2 == 'st' + m[2] and md2 in ('zp', 'abs'): stores.append((k, v2, pc, v))
for i, (k, a, pc, lo) in enumerate(stores):
    for k2, a2, pc2, hi in stores[i+1:i+4]:
        if a2 == a + 1 and k2 - k <= 6:
            tgt = lo | hi << 8
            if 0x0400 <= tgt < 0x4000 or 0xB938 <= tgt < 0xBB59:
                add_label(tgt); imm_sym[pc] = ('<', tgt); imm_sym[pc2] = ('>', tgt)
            break

# display list: разбор до JVB
dl_items = {}     # адрес -> (размер, текст)
def parse_dl(a):
    while True:
        b = M[a]; md = b & 15
        if md == 1:
            tg = M[a+1] | M[a+2] << 8; add_label(tg)
            dl_items[a] = (3, ('jvb' if b & 0x40 else 'jmp', b, tg))
            if b & 0x40: return
            a = tg if tg not in dl_items else None
            if a is None: return
            continue
        if md and b & 0x40:
            tg = M[a+1] | M[a+2] << 8; add_label(tg)
            dl_items[a] = (3, ('lms', b, tg)); a += 3
        else:
            n = 1
            while M[a+n] == b and n < 16 and (a+n) not in labels: n += 1
            dl_items[a] = (n, ('rep', b, n)); a += n
for d in DLS: parse_dl(d)

# таблицы указателей: метка, к которой обращаются и как L,x и как L+1,x
word_tabs = {}
for a in sorted(idx_refs):
    if a + 1 in idx_refs and a not in code and a not in dl_items and a not in owner and a not in STRUCTS:
        n = 0; tg = set()
        while True:
            p = a + 2*n
            if p in code or p in dl_items or p in tg: break
            if n and p in idx_refs and p + 1 in idx_refs: break
            if n and p in labels and p not in idx_refs: break
            w = M[p] | M[p+1] << 8
            if not (0x0400 <= w < 0x4000): break
            tg.add(w); n += 1
        if n >= 2:
            word_tabs[a] = n
            for i in range(n): add_label(M[a+2*i] | M[a+2*i+1] << 8)

# метки внутри составных элементов данных -> база+смещение
STSIZE = {'words': 2, 'poke': 3, 'copy': 5}
item_owner = {}
for a, (k, n) in STRUCTS.items():
    for i in range(1, STSIZE[k]*n): item_owner[a+i] = a
    if k == 'copy':
        for i in range(n):
            p = a + 5*i; add_label(M[p+1] | M[p+2] << 8)
for a, (n, _) in dl_items.items():
    for i in range(1, n): item_owner[a+i] = a
for a, n in word_tabs.items():
    for i in range(1, 2*n): item_owner[a+i] = a
for a in list(labels):
    if a in item_owner and a not in NAMES:
        del labels[a]; add_label(item_owner[a])

# ---------------------------------------------------------------- вывод
def sym(a, write=False, zpmode=False):
    if a in labels and is_main(a): return labels[a]
    if a in item_owner: return f'{labels[item_owner[a]]}+{a - item_owner[a]}'
    if is_main(a) and a in owner: return f'{labels[owner[a]]}+{a - owner[a]}'
    if a in EQ_EXPR: return EQ_EXPR[a]
    if write and a in EQ_W: return EQ_W[a]
    if not write and a in EQ_R: return EQ_R[a]
    if a in EQ_COMMON: return EQ_COMMON[a]
    if a in EQ_W: return EQ_W[a]
    if a in EQ_R: return EQ_R[a]
    return f'${a:02X}' if zpmode else f'${a:04X}'

def fmt_ins(pc):
    m, md, v = opval(pc); w = m in WRITES
    if md in ('imp',): op = ''
    elif md == 'acc': op = 'a'
    elif md == 'imm':
        op = f'#{imm_sym[pc][0]}{labels[imm_sym[pc][1]]}' if pc in imm_sym else f'#${v:02X}'
    elif md == 'rel': op = sym(v)
    elif md in ('zp', 'zpx', 'zpy', 'izx', 'izy'):
        s = sym(v, w, True)
        op = {'zp': s, 'zpx': s + ',x', 'zpy': s + ',y', 'izx': f'({s},x)', 'izy': f'({s}),y'}[md]
    else:
        s = sym(v, w)
        if v < 0x100: s = 'a:' + s
        op = {'abs': s, 'abx': s + ',x', 'aby': s + ',y', 'ind': f'({s})'}[md]
    return f'{m:8}{op}'.rstrip()

out = []
def emit(text, addr=None, com=None):
    if addr is not None or com:
        c = (f'{addr:04X}' if addr is not None else '') + (f' {com}' if com else '')
        text = (f'{text:<40}' if len(text) < 40 else text + ' ') + f'; {c}'
    out.append(text.rstrip())
def block_comment(a):
    if a in BLOCK:
        out.append('')
        for l in BLOCK[a].split('\n'): out.append(f'; {l}')
def label_line(a):
    if a in labels:
        out.append(f'{labels[a]}:')

def dec_char(b):
    b &= 0x7F
    if b < 0x40: return chr(b + 0x20)
    if b >= 0x60: return chr(b)
    return '.'

def emit_bytes(a, e, per):
    while a < e:
        n = min(per, e - a)
        emit('        .byte   ' + ','.join(f'${x:02X}' for x in M[a:a+n]), a); a += n

def data_run(a, e, kind):
    """Данные от a до e (метки внутри разбивают строки)."""
    while a < e:
        nxt = min([x for x in labels if a < x < e] + [e])
        if a in labels and a != e:
            pass
        if a in dl_items:
            n, it = dl_items[a]
            if it[0] == 'rep':
                b = it[1]; md = b & 15
                if md == 0: desc = f'{(b >> 4 & 7) + 1} пустых строк'
                else: desc = f'режим {md}'
                if n > 1: desc = f'{n} × ' + desc
                if b & 0x80: desc += ', DLI'
                emit('        .byte   ' + ','.join(f'${b:02X}' for _ in range(n)), a, desc)
            else:
                k, b, tg = it
                desc = {'lms': f'режим {b & 15}, LMS', 'jmp': 'JMP', 'jvb': 'JVB'}[k]
                if b & 0x80: desc += ', DLI'
                if b & 0x20: desc += ', VSCROL'
                if b & 0x10: desc += ', HSCROL'
                emit(f'        .byte   ${b:02X}', a, desc)
                emit(f'        .word   {sym(tg)}')
            a += n; continue
        if a in STRUCTS:
            k, n = STRUCTS[a]
            if k == 'words':
                for i in range(0, n, 2):
                    ws = [M[a+2*j] | M[a+2*j+1] << 8 for j in range(i, min(i+2, n))]
                    emit('        .word   ' + ','.join(sym(w) for w in ws), a + 2*i)
            elif k == 'poke':
                ent = [(M[a+3*i] | M[a+3*i+1] << 8, M[a+3*i+2]) for i in range(n)]
                for i, (ad, v) in enumerate(ent):
                    vs = f'${v:02X}'
                    for j, sgn in ((i+1, '<'), (i-1, '>')):
                        if 0 <= j < n and ent[j][0] == ad + (1 if sgn == '<' else -1):
                            w = (v | ent[j][1] << 8) if sgn == '<' else (ent[j][1] | v << 8)
                            if w in labels: vs = f'{sgn}{labels[w]}'
                    s_ = sym(ad, True)
                    if '+' in s_: s_ = f'({s_})'
                    emit(f'        .byte   <{s_},>{s_},{vs}', a + 3*i)
            else:
                for i in range(n):
                    p = a + 5*i
                    sr = sym(M[p+1] | M[p+2] << 8); ds = sym(M[p+3] | M[p+4] << 8, True)
                    sr, ds = [f'({x})' if '+' in x else x for x in (sr, ds)]
                    emit(f'        .byte   ${M[p]:02X},<{sr},>{sr},<{ds},>{ds}', p)
            a += STSIZE[k]*n; continue
        if a in word_tabs:
            n = word_tabs[a]
            for i in range(0, n, 4):
                k = min(4, n - i)
                ws = [M[a+2*j] | M[a+2*j+1] << 8 for j in range(i, i+k)]
                emit('        .word   ' + ','.join(sym(w) for w in ws), a + 2*i)
            a += 2*n
            continue
        if any(s <= a < t2 for s, t2 in TEXT):
            n = min(40 - (a - 0x39E1) % 40, nxt - a)
            txt = ''.join(dec_char(x) for x in M[a:a+n])
            for i in range(0, n, 20):
                k = min(20, n - i)
                emit('        .byte   ' + ','.join(f'${x:02X}' for x in M[a+i:a+i+k]), a + i,
                     f'"{txt[i:i+k]}"')
            a += n; continue
        stop = nxt
        for x in list(dl_items) + list(word_tabs) + list(STRUCTS):
            if a < x < stop: stop = x
        if kind == 'charset':
            while a < stop:
                n = min(8, stop - a)
                emit('        .byte   ' + ','.join(f'${x:02X}' for x in M[a:a+n]), a,
                     f'символ ${(a - 0x3C00) // 8:02X}' if (a - 0x3C00) % 8 == 0 else None)
                a += n
            continue
        # длинные нулевые участки
        z = a
        while z < stop and M[z] == 0: z += 1
        if z - a >= 32:
            emit(f'        .res    {z - a}, $00', a); a = z; continue
        n = stop - a
        if z < stop:   # не трогаем нули в середине, кроме длинных хвостов
            j = a
            while j < stop:
                z2 = j
                while z2 < stop and M[z2] == 0: z2 += 1
                if z2 - j >= 32: break
                j = z2 + 1 if z2 == j else z2
            n = j - a if j > a else n
        emit_bytes(a, a + n, 8 if kind != 'packed' else 16)
        a += n

out += ['; Spelunker (Atari 8-bit), файловая версия Homesoft — дизассемблированный листинг.',
        '; Образ памяти в момент входа в игру ($3503), синтаксис ca65.',
        '; Метки Lxxxx — код, Dxxxx — данные. Адрес каждой строки — в комментарии.',
        '; Сборка обратно: ca65 spelunker.asm && ld65 -C spelunker.cfg spelunker.o',
        '; (результат — секции подряд, байт в байт как в образе; проверено).',
        ';',
        '; Память во время игры:',
        ';   $0400-$3BFF  код и данные (здесь)',
        ';   $3C00-$3FFF  набор символов (из блока 4)',
        ';   $4000-$97FF  оверлей 0 (уровни 1-2) или 2 (уровни 3-6) из-под ПЗУ: карта',
        ';                пещеры, 216 строк по $68 байт; строки 214-215 по таблице',
        ';                MakeRowTab заходят в $9800-$9887 (под дном пещеры)',
        ';   $9800-$99FF  шрифт нижней части экрана (копия StatusFont)',
        ';   $9B00-$9FFF  P/M-графика, однострочное разрешение (PMBASE=$98)',
        ';   $A000-$B937  картинка заставки (режим E)',
        ';   $B938-$BB58  патч Homesoft (здесь); $BB59-$BBF6 — рабочие таблицы распаковщика',
        ';   $BC00-$BDAF  адреса строк карты (MakeRowTab)',
        ';   $C000-$CFFF, $D800-$FD39  сжатые блоки 0, 2, 4 (здесь, как данные)',
        '',
        '        .setcpu "6502"', '']
out.append('; ---- ОС и аппаратура Atari')
eqs = {}
for d in (EQ_COMMON, EQ_W, EQ_R):
    for a, n in d.items(): eqs[n] = a
used = '\n'.join([])
for n, a in sorted(eqs.items(), key=lambda x: (x[1], x[0])):
    out.append(f'{n:<8}= ${a:02X}' if a < 0x100 else f'{n:<8}= ${a:04X}')

for s, e, kind in SECTIONS:
    out += ['', '; ' + '=' * 70]
    title = {'main': f'Основной код и данные ${s:04X}-${e-1:04X}',
             'hs': f'Патч Homesoft ${s:04X}-${e-1:04X}: копирование из-под ПЗУ, загрузка оверлеев, распаковщик',
             'packed': f'ОЗУ под ПЗУ ${s:04X}-${e-1:04X}: сжатые блоки (формат Homesoft), не код'}[kind]
    out += ['; ' + title, '; ' + '=' * 70, '', f'        .org    ${s:04X}']
    a = s
    while a < e:
        if kind == 'packed':
            nb = [b for b, _ in PACKED_BLOCKS if a < b < e]
            stop = min(nb + [e])
            for b, txt in PACKED_BLOCKS:
                if b == a: out += ['', f'; {txt}']
            z = a
            while z < stop and M[z] == 0: z += 1
            if z == stop and stop - a >= 32:
                emit(f'        .res    {stop - a}, $00', a)
            else:
                emit_bytes(a, stop, 16)
            a = stop; continue
        block_comment(a)
        label_line(a)
        if a in code:
            emit('        ' + fmt_ins(a), a, INLINE.get(a)); a += code[a]
        else:
            b = a + 1
            while b < e and b not in code and b not in labels and b not in BLOCK: b += 1
            k = 'charset' if 0x3C00 <= a < 0x4000 else kind
            data_run(a, b, k); a = b

open(sys.argv[3], 'w').write('\n'.join(out) + '\n')
ref = b''.join(bytes(M[s:e]) for s, e, _ in SECTIONS)
open(sys.argv[4], 'wb').write(ref)
print('код:', sum(code.values()), 'байт; меток:', len(labels), '; таблиц указателей:', len(word_tabs),
      '; строк:', len(out))
