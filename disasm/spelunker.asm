; Spelunker (Atari 8-bit), файловая версия Homesoft — дизассемблированный листинг.
; Образ памяти в момент входа в игру ($3503), синтаксис ca65.
; Метки Lxxxx — код, Dxxxx — данные. Адрес каждой строки — в комментарии.
; Сборка обратно: ca65 spelunker.asm && ld65 -C spelunker.cfg spelunker.o
; (результат — секции подряд, байт в байт как в образе; проверено).
;
; Память во время игры:
;   $0400-$3BFF  код и данные (здесь)
;   $3C00-$3FFF  набор символов (из блока 4)
;   $4000-$97FF  оверлей 0 (уровни 1-2) или 2 (уровни 3-6) из-под ПЗУ: карта
;                пещеры, 216 строк по $68 байт; строки 214-215 по таблице
;                MakeRowTab заходят в $9800-$9887 (под дном пещеры)
;   $9800-$99FF  шрифт нижней части экрана (копия StatusFont)
;   $9B00-$9FFF  P/M-графика, однострочное разрешение (PMBASE=$98)
;   $A000-$B937  картинка заставки (режим E)
;   $B938-$BB58  патч Homesoft (здесь); $BB59-$BBF6 — рабочие таблицы распаковщика
;   $BC00-$BDAF  адреса строк карты (MakeRowTab)
;   $C000-$CFFF, $D800-$FD39  сжатые блоки 0, 2, 4 (здесь, как данные)

        .setcpu "6502"

; ---- ОС и аппаратура Atari
WARMST  = $08
BOOTQ   = $09
DOSVEC  = $0A
DOSINI  = $0C
POKMSK  = $10
BRKKEY  = $11
RTCLOK  = $12
SOUNDR  = $41
CRITIC  = $42
ATRACT  = $4D
VDSLST  = $0200
VKEYBD  = $0208
VIMIRQ  = $0216
VVBLKI  = $0222
VVBLKD  = $0224
SDMCTL  = $022F
SDLSTL  = $0230
SDLSTH  = $0231
COLDST  = $0244
GPRIOR  = $026F
STICK0  = $0278
STRIG0  = $0284
PCOLR0  = $02C0
COLOR0  = $02C4
COLOR1  = $02C5
COLOR2  = $02C6
COLOR3  = $02C7
COLOR4  = $02C8
RUNAD   = $02E0
INITAD  = $02E2
CHBAS   = $02F4
CH      = $02FC
BASICF  = $03F8
HPOSP0  = $D000
M0PF    = $D000
HPOSP1  = $D001
M1PF    = $D001
HPOSP2  = $D002
M2PF    = $D002
HPOSP3  = $D003
M3PF    = $D003
HPOSM0  = $D004
P0PF    = $D004
HPOSM1  = $D005
P1PF    = $D005
HPOSM2  = $D006
P2PF    = $D006
HPOSM3  = $D007
P3PF    = $D007
M0PL    = $D008
SIZEP0  = $D008
M1PL    = $D009
SIZEP1  = $D009
M2PL    = $D00A
SIZEP2  = $D00A
M3PL    = $D00B
SIZEP3  = $D00B
P0PL    = $D00C
SIZEM   = $D00C
GRAFP0  = $D00D
P1PL    = $D00D
GRAFP1  = $D00E
P2PL    = $D00E
GRAFP2  = $D00F
P3PL    = $D00F
GRAFP3  = $D010
TRIG0   = $D010
GRAFM   = $D011
TRIG1   = $D011
COLPM0  = $D012
TRIG2   = $D012
COLPM1  = $D013
TRIG3   = $D013
COLPM2  = $D014
PAL     = $D014
COLPM3  = $D015
COLPF0  = $D016
COLPF1  = $D017
COLPF2  = $D018
COLPF3  = $D019
COLBK   = $D01A
PRIOR   = $D01B
VDELAY  = $D01C
GRACTL  = $D01D
HITCLR  = $D01E
CONSOL  = $D01F
AUDF1   = $D200
POT0    = $D200
AUDC1   = $D201
POT1    = $D201
AUDF2   = $D202
POT2    = $D202
AUDC2   = $D203
POT3    = $D203
AUDF3   = $D204
POT4    = $D204
AUDC3   = $D205
POT5    = $D205
AUDF4   = $D206
POT6    = $D206
AUDC4   = $D207
POT7    = $D207
ALLPOT  = $D208
AUDCTL  = $D208
KBCODE  = $D209
STIMER  = $D209
RANDOM  = $D20A
SKRES   = $D20A
POTGO   = $D20B
SERIN   = $D20D
SEROUT  = $D20D
IRQEN   = $D20E
IRQST   = $D20E
SKCTL   = $D20F
SKSTAT  = $D20F
PORTA   = $D300
PORTB   = $D301
PACTL   = $D302
PBCTL   = $D303
DMACTL  = $D400
CHACTL  = $D401
DLISTL  = $D402
DLISTH  = $D403
HSCROL  = $D404
VSCROL  = $D405
PMBASE  = $D407
CHBASE  = $D409
WSYNC   = $D40A
VCOUNT  = $D40B
PENH    = $D40C
PENV    = $D40D
NMIEN   = $D40E
NMIRES  = $D40F
NMIST   = $D40F
SETVBV  = $E45C
SYSVBV  = $E45F
XITVBV  = $E462
WARMSV  = $E474
COLDSV  = $E477

; ======================================================================
; Основной код и данные $0400-$3FFF
; ======================================================================

        .org    $0400

; Точка входа игры (сюда переходит заставка по JMP $0400).
Start:
        jmp     GameStart               ; 0400

; Таблица адресов строк карты в $BC00: строки по $68 байт от $4000,
; строка не пересекает границу 4 КБ (требование ANTIC).
MakeRowTab:
        ldy     #$00                    ; 0403
        lda     #$00                    ; 0405
        sta     $E2                     ; 0407
        lda     #$BC                    ; 0409
        sta     $E3                     ; 040B
        lda     #$00                    ; 040D
        sta     $E4                     ; 040F
        lda     #$40                    ; 0411
        sta     $E5                     ; 0413
        jsr     L043D                   ; 0415
        ldx     #$D7                    ; 0418
L041A:
        lda     $E4                     ; 041A
        clc                             ; 041C
        adc     #$68                    ; 041D
        sta     $E4                     ; 041F
        bcc     L0436                   ; 0421
        inc     $E5                     ; 0423
        lda     $E5                     ; 0425
        and     #$0F                    ; 0427
        bne     L0436                   ; 0429
        lda     $E4                     ; 042B
        beq     L0436                   ; 042D
        inx                             ; 042F
        lda     #$00                    ; 0430
        sta     $E4                     ; 0432
        dey                             ; 0434
        dey                             ; 0435
L0436:
        jsr     L043D                   ; 0436
        dex                             ; 0439
        bne     L041A                   ; 043A
        rts                             ; 043C
L043D:
        lda     $E4                     ; 043D
        sta     ($E2),y                 ; 043F
        iny                             ; 0441
        lda     $E5                     ; 0442
        sta     ($E2),y                 ; 0444
        iny                             ; 0446
        bne     L044B                   ; 0447
        inc     $E3                     ; 0449
L044B:
        rts                             ; 044B

; Плавная прокрутка (VSCROL/HSCROL) по счётчикам $77/$78.
SmoothScroll:
        lda     $77                     ; 044C
        beq     L0455                   ; 044E
        dec     $77                     ; 0450
        jmp     L0479                   ; 0452
L0455:
        lda     $78                     ; 0455
        beq     L0478                   ; 0457
        dec     $78                     ; 0459
        jmp     L04B9                   ; 045B

; Прокрутка по джойстику ($7B): ниоткуда не вызывается.
JoyScroll:
        lda     $7B                     ; 045E
        rol     a                       ; 0460
        bcs     L0466                   ; 0461
        jmp     L04EB                   ; 0463
L0466:
        rol     a                       ; 0466
        bcs     L046C                   ; 0467
        jmp     L04A4                   ; 0469
L046C:
        rol     a                       ; 046C
        bcs     L0472                   ; 046D
        jmp     L04B9                   ; 046F
L0472:
        rol     a                       ; 0472
        bcs     L0478                   ; 0473
        jmp     L0479                   ; 0475
L0478:
        rts                             ; 0478
L0479:
        ldx     $75                     ; 0479
        bne     L0485                   ; 047B
        lda     $72                     ; 047D
        beq     L04A3                   ; 047F
        dec     $72                     ; 0481
        ldx     #$08                    ; 0483
L0485:
        dex                             ; 0485
        stx     $75                     ; 0486
        stx     VSCROL                  ; 0488
        ldx     $A2                     ; 048B
        inx                             ; 048D
        stx     $A2                     ; 048E
        ldx     $A1                     ; 0490
        inx                             ; 0492
        stx     $A1                     ; 0493
        ldx     $A0                     ; 0495
        inx                             ; 0497
        stx     $A0                     ; 0498
        ldx     $D8                     ; 049A
        beq     L04A3                   ; 049C
        ldx     $6D                     ; 049E
        inx                             ; 04A0
        stx     $6D                     ; 04A1
L04A3:
        rts                             ; 04A3
L04A4:
        lda     $73                     ; 04A4
        beq     L04B8                   ; 04A6
        ldx     $79                     ; 04A8
        cpx     #$03                    ; 04AA
        bne     L04B2                   ; 04AC
        dec     $73                     ; 04AE
        ldx     #$FF                    ; 04B0
L04B2:
        inx                             ; 04B2
        stx     $79                     ; 04B3
        stx     HSCROL                  ; 04B5
L04B8:
        rts                             ; 04B8
L04B9:
        lda     #$D8                    ; 04B9
        sec                             ; 04BB
        sbc     #$19                    ; 04BC
        cmp     $72                     ; 04BE
        bcc     L04EA                   ; 04C0
        ldx     $75                     ; 04C2
        cpx     #$07                    ; 04C4
        bne     L04CC                   ; 04C6
        inc     $72                     ; 04C8
        ldx     #$FF                    ; 04CA
L04CC:
        inx                             ; 04CC
        stx     $75                     ; 04CD
        stx     VSCROL                  ; 04CF
        ldx     $A2                     ; 04D2
        dex                             ; 04D4
        stx     $A2                     ; 04D5
        ldx     $A1                     ; 04D7
        dex                             ; 04D9
        stx     $A1                     ; 04DA
        ldx     $A0                     ; 04DC
        dex                             ; 04DE
        stx     $A0                     ; 04DF
        ldx     $D8                     ; 04E1
        beq     L04EA                   ; 04E3
        ldx     $6D                     ; 04E5
        dex                             ; 04E7
        stx     $6D                     ; 04E8
L04EA:
        rts                             ; 04EA
L04EB:
        lda     #$80                    ; 04EB
        sec                             ; 04ED
        sbc     #$30                    ; 04EE
        cmp     $73                     ; 04F0
        bcc     L0502                   ; 04F2
        ldx     $79                     ; 04F4
        bne     L04FC                   ; 04F6
        inc     $73                     ; 04F8
        ldx     #$04                    ; 04FA
L04FC:
        dex                             ; 04FC
        stx     $79                     ; 04FD
        stx     HSCROL                  ; 04FF
L0502:
        rts                             ; 0502
L0503:
        lda     #$18                    ; 0503
        sta     $E6                     ; 0505
        lda     $72                     ; 0507
        asl     a                       ; 0509
        php                             ; 050A
        clc                             ; 050B
        adc     #$00                    ; 050C
        sta     $E2                     ; 050E
        lda     #$00                    ; 0510
        plp                             ; 0512
        adc     #$BC                    ; 0513
        sta     $E3                     ; 0515
        ldx     #$00                    ; 0517
        ldy     #$00                    ; 0519
L051B:
        lda     ($E2),y                 ; 051B
        clc                             ; 051D
        adc     $73                     ; 051E
        sta     DL_Game+1,x             ; 0520
        iny                             ; 0523
        lda     ($E2),y                 ; 0524
        adc     #$00                    ; 0526
        sta     DL_Game+2,x             ; 0528
        iny                             ; 052B
        inx                             ; 052C
        inx                             ; 052D
        inx                             ; 052E
        dec     $E6                     ; 052F
        bne     L051B                   ; 0531
        rts                             ; 0533
L0534:
        lda     $D8                     ; 0534
        beq     L058A                   ; 0536
        ldx     $76                     ; 0538
        beq     L0546                   ; 053A
        lda     #$00                    ; 053C
        sta     $D8                     ; 053E
        jsr     L05E6                   ; 0540
        jmp     L058B                   ; 0543
L0546:
        cmp     #$FF                    ; 0546
        bne     L0559                   ; 0548
        ldx     $6A                     ; 054A
        dex                             ; 054C
        dex                             ; 054D
        dex                             ; 054E
        dex                             ; 054F
        stx     $A0                     ; 0550
        ldx     $66                     ; 0552
        inx                             ; 0554
        inx                             ; 0555
        inx                             ; 0556
        stx     $A4                     ; 0557
L0559:
        cmp     #$E1                    ; 0559
        bne     L0560                   ; 055B
        jsr     L058B                   ; 055D
L0560:
        cmp     #$E2                    ; 0560
        bne     L0568                   ; 0562
        ldx     #$19                    ; 0564
        stx     $DC                     ; 0566
L0568:
        cmp     #$E2                    ; 0568
        bcs     L0572                   ; 056A
        jsr     L05B2                   ; 056C
        jmp     L0583                   ; 056F
L0572:
        dec     $A0                     ; 0572
        ldx     #$01                    ; 0574
        ldy     #$06                    ; 0576
        lda     #<D17CD                 ; 0578
        sta     $E2                     ; 057A
        lda     #>D17CD                 ; 057C
        sta     $E3                     ; 057E
        jsr     L173E                   ; 0580
L0583:
        dec     $D8                     ; 0583
        bne     L058A                   ; 0585
        jmp     L05E6                   ; 0587
L058A:
        rts                             ; 058A
L058B:
        pha                             ; 058B
        jsr     L25BC                   ; 058C
        ldx     $A4                     ; 058F
        dex                             ; 0591
        dex                             ; 0592
        dex                             ; 0593
        stx     $69                     ; 0594
        ldx     $A0                     ; 0596
        dex                             ; 0598
        dex                             ; 0599
        dex                             ; 059A
        stx     $6D                     ; 059B
        lda     #$00                    ; 059D
        sta     $A4                     ; 059F
        ldx     #$01                    ; 05A1
        ldy     #$06                    ; 05A3
        lda     #<D0B02                 ; 05A5
        sta     $E2                     ; 05A7
        lda     #>D0B02                 ; 05A9
        sta     $E3                     ; 05AB
        jsr     L173E                   ; 05AD
        pla                             ; 05B0
        rts                             ; 05B1
L05B2:
        inc     $D6                     ; 05B2
        lda     $D6                     ; 05B4
        cmp     #$01                    ; 05B6
        bne     L05DD                   ; 05B8
        lda     #$00                    ; 05BA
        sta     $D6                     ; 05BC
        inc     $D7                     ; 05BE
        lda     $D7                     ; 05C0
        cmp     #$06                    ; 05C2
        bne     L05CA                   ; 05C4
        lda     #$00                    ; 05C6
        sta     $D7                     ; 05C8
L05CA:
        asl     a                       ; 05CA
        tax                             ; 05CB
        lda     D0EE6,x                 ; 05CC
        sta     $9D                     ; 05CF
        lda     D0EE6+1,x               ; 05D1
        sta     $9E                     ; 05D4
        ldy     #$14                    ; 05D6
        ldx     #$03                    ; 05D8
L05DA:
        jsr     L1650                   ; 05DA
L05DD:
        lda     $60                     ; 05DD
        and     #$07                    ; 05DF
        bne     L05E5                   ; 05E1
        inc     $6D                     ; 05E3
L05E5:
        rts                             ; 05E5
L05E6:
        lda     $83                     ; 05E6
        bne     L0600                   ; 05E8
        sei                             ; 05EA
        lda     #$00                    ; 05EB
        sta     $D6                     ; 05ED
        ldy     $6D                     ; 05EF
        dey                             ; 05F1
        ldx     #$16                    ; 05F2
        lda     #$00                    ; 05F4
L05F6:
        sta     $9F00,y                 ; 05F6
        iny                             ; 05F9
        dex                             ; 05FA
        bpl     L05F6                   ; 05FB
        sta     $69                     ; 05FD
        cli                             ; 05FF
L0600:
        rts                             ; 0600
L0601:
        lda     $D1                     ; 0601
        bne     L0606                   ; 0603
        rts                             ; 0605
L0606:
        cmp     #$C2                    ; 0606
        beq     L0623                   ; 0608
        cmp     #$02                    ; 060A
        bne     L060F                   ; 060C
        rts                             ; 060E
L060F:
        cmp     #$01                    ; 060F
        beq     L0623                   ; 0611
        tax                             ; 0613
        lda     $60                     ; 0614
        and     #$03                    ; 0616
        beq     L061B                   ; 0618
        rts                             ; 061A
L061B:
        dec     $D1                     ; 061B
        lda     L05DA,x                 ; 061D
        jmp     L15DA                   ; 0620
L0623:
        lda     $60                     ; 0623
        and     #$03                    ; 0625
        bne     L069B                   ; 0627
        ldx     #$FD                    ; 0629
        lda     $D2                     ; 062B
        eor     #$01                    ; 062D
        sta     $D2                     ; 062F
        bne     L0635                   ; 0631
        ldx     #$FE                    ; 0633
L0635:
        txa                             ; 0635
        jsr     L15DA                   ; 0636
        ldx     #$00                    ; 0639
        lda     $7B                     ; 063B
        cmp     #$F7                    ; 063D
        beq     L0646                   ; 063F
        inx                             ; 0641
        cmp     #$FB                    ; 0642
        bne     L069B                   ; 0644
L0646:
        stx     $9C                     ; 0646
        ldx     $B2                     ; 0648
        cpx     #$C3                    ; 064A
        bcc     L0654                   ; 064C
        cpx     #$DF                    ; 064E
        beq     L0658                   ; 0650
        bne     L065A                   ; 0652
L0654:
        lda     #$F7                    ; 0654
        bne     L065A                   ; 0656
L0658:
        lda     #$FB                    ; 0658
L065A:
        jsr     L15DA                   ; 065A
        ldy     $D1                     ; 065D
        cpy     #$01                    ; 065F
        beq     L0685                   ; 0661
        lda     $B2                     ; 0663
        cmp     #$C3                    ; 0665
        beq     L066F                   ; 0667
        cmp     #$DE                    ; 0669
        bne     L069B                   ; 066B
        beq     L0691                   ; 066D
L066F:
        lda     #$0C                    ; 066F
        sta     $56C3                   ; 0671
        lda     #$02                    ; 0674
        sta     $D1                     ; 0676
        jsr     L12FD                   ; 0678
        lda     #$00                    ; 067B
        sta     $A9                     ; 067D
        lda     #$03                    ; 067F
        sta     $A8                     ; 0681
        bne     L069B                   ; 0683
L0685:
        lda     $B2                     ; 0685
        cmp     #$DE                    ; 0687
        bne     L069B                   ; 0689
        lda     $B3                     ; 068B
        cmp     #$56                    ; 068D
        bne     L069B                   ; 068F
L0691:
        lda     #$00                    ; 0691
        sta     $D1                     ; 0693
        sta     $A9                     ; 0695
        lda     #$03                    ; 0697
        sta     $A8                     ; 0699
L069B:
        rts                             ; 069B
        .byte   $FD,$FD,$F5,$FD,$F5,$FD,$F5,$FD ; 069C
        .byte   $F5,$F5,$FD,$F5,$FD,$F5,$F5,$FD ; 06A4
        .byte   $F5,$F5,$FD,$F5,$F5,$FD,$F5,$F5 ; 06AC
        .byte   $FD,$F5,$FD,$F5,$FD,$F5,$FD,$F5 ; 06B4
        .byte   $FD,$F5,$FD,$F5,$FD,$F5,$FD,$F5 ; 06BC
        .byte   $FD,$FD,$F5,$FD,$F5,$FD,$F5,$FD ; 06C4
        .byte   $FD,$F5,$F5,$F5,$F5,$F5,$F5,$F5 ; 06CC
        .byte   $F7,$F7,$F7,$F7,$F7     ; 06D4

; Homesoft: X = номер блока (0, 2, 4). Ищет сжатый блок под ПЗУ, задаёт
; параметры распаковщика $BA00-$BA03 и копирует блок через HS_CopyUnderROM.
; Блок 0 пересекает $D000: переход через дыру $D000-$D7FF сделан
; проверкой "< $DA → +8 страниц" (верно только для этих данных).
HS_FetchBlock:
        txa                             ; 06D9
        asl     a                       ; 06DA
        sta     $36                     ; 06DB
        ldy     #$00                    ; 06DD
        sty     $32                     ; 06DF
        lda     #$C0                    ; 06E1
        sta     $33                     ; 06E3
L06E5:
        lda     HS_BlockTab,y           ; 06E5
        sta     $30                     ; 06E8
        sta     HS_PackStart            ; 06EA
        lda     HS_BlockTab+1,y         ; 06ED
        sta     $31                     ; 06F0
        sta     DBA01                   ; 06F2
        lda     HS_BlockTab+2,y         ; 06F5
        sta     HS_PackEnd              ; 06F8
        sec                             ; 06FB
        sbc     $30                     ; 06FC
        sta     $34                     ; 06FE
        lda     HS_BlockTab+3,y         ; 0700
        sta     DBA03                   ; 0703
        sbc     $31                     ; 0706
        sta     $35                     ; 0708
        cpy     $36                     ; 070A
        beq     L072F                   ; 070C
        inc     $32                     ; 070E
        bne     L0714                   ; 0710
        inc     $33                     ; 0712
L0714:
        lda     $32                     ; 0714
        clc                             ; 0716
        adc     $34                     ; 0717
        sta     $32                     ; 0719
        lda     $33                     ; 071B
        adc     $35                     ; 071D
        cmp     #$DA                    ; 071F
        bcs     L0726                   ; 0721
        clc                             ; 0723
        adc     #$08                    ; 0724
L0726:
        sta     $33                     ; 0726
        tya                             ; 0728
        clc                             ; 0729
        adc     #$04                    ; 072A
        tay                             ; 072C
        bne     L06E5                   ; 072D
L072F:
        jmp     HS_CopyUnderROM         ; 072F

; Homesoft: адреса назначения сжатых блоков (начало, конец).
HS_BlockTab:
        .word   $4000,$5955             ; 0732
        .word   $4000,$59B6             ; 0736
        .word   Charset,$3E2C           ; 073A
        .byte   $00                     ; 073E

; Шрифт нижней части экрана, 64 символа: копируется в $9800-$99FF,
; DLI переключает на него CHBASE=$98.
StatusFont:
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 073F
        .byte   $0C,$33,$30,$54,$A8,$54,$A8,$54 ; 0747
        .byte   $30,$CC,$CC,$30,$3C,$30,$3C,$00 ; 074F
        .byte   $00,$28,$3C,$00,$3C,$28,$00,$00 ; 0757
        .byte   $00,$00,$00,$03,$0A,$0A,$0A,$02 ; 075F
        .byte   $00,$00,$00,$C0,$00,$A0,$80,$00 ; 0767
        .byte   $05,$15,$01,$15,$05,$03,$03,$03 ; 076F
        .byte   $40,$50,$00,$50,$40,$00,$00,$C0 ; 0777
        .byte   $00,$FF,$33,$AA,$AA,$33,$FF,$00 ; 077F
        .byte   $00,$FF,$33,$00,$00,$33,$FF,$00 ; 0787
        .byte   $0F,$3F,$FF,$FC,$FC,$FF,$3F,$0F ; 078F
        .byte   $00,$3F,$FF,$F0,$F0,$FF,$3F,$03 ; 0797
        .byte   $00,$C0,$F3,$F3,$03,$03,$C3,$F3 ; 079F
        .byte   $00,$FF,$FF,$C3,$C3,$CF,$CF,$C0 ; 07A7
        .byte   $00,$03,$CF,$CF,$CF,$CF,$0F,$0F ; 07AF
        .byte   $00,$FF,$FF,$00,$00,$FC,$FC,$00 ; 07B7
        .byte   $00,$3C,$3C,$3C,$3C,$3C,$3C,$3C ; 07BF
        .byte   $00,$03,$03,$03,$03,$03,$03,$03 ; 07C7
        .byte   $00,$C3,$C3,$C3,$C3,$C3,$C3,$C3 ; 07CF
        .byte   $00,$CF,$CF,$CF,$CF,$CF,$CF,$CF ; 07D7
        .byte   $00,$0F,$CF,$CF,$CF,$FF,$FF,$3F ; 07DF
        .byte   $00,$3C,$3C,$3C,$3F,$3F,$3F,$3F ; 07E7
        .byte   $00,$3C,$3C,$FC,$F0,$C0,$00,$C0 ; 07EF
        .byte   $00,$3F,$FF,$F0,$F0,$FF,$FF,$F0 ; 07F7
        .byte   $00,$F0,$F3,$03,$03,$C3,$C3,$03 ; 07FF
        .byte   $00,$FF,$FF,$C3,$C3,$FF,$FF,$CF ; 0807
        .byte   $00,$00,$C0,$C0,$C0,$C0,$00,$00 ; 080F
        .byte   $00,$F0,$FF,$3F,$00,$00,$00,$00 ; 0817
        .byte   $F3,$F3,$F3,$C3,$00,$00,$00,$00 ; 081F
        .byte   $C0,$C0,$C0,$C0,$00,$00,$00,$00 ; 0827
        .byte   $0F,$0F,$0F,$03,$00,$00,$00,$00 ; 082F
        .byte   $00,$00,$FF,$FF,$00,$00,$00,$00 ; 0837
D083F:
        .byte   $3C,$3C,$3F,$0F,$00,$00,$00,$00 ; 083F
        .byte   $03,$03,$F3,$F0,$00,$00,$00,$00 ; 0847
        .byte   $C3,$C3,$FF,$FF,$00,$00,$00,$00 ; 084F
        .byte   $CF,$CF,$CF,$0F,$00,$00,$00,$00 ; 0857
        .byte   $3F,$3F,$0F,$0F,$00,$00,$00,$00 ; 085F
        .byte   $3F,$3C,$3C,$3C,$00,$00,$00,$00 ; 0867
        .byte   $F0,$FC,$3C,$3C,$00,$00,$00,$00 ; 086F
        .byte   $F0,$F0,$FF,$3F,$00,$00,$00,$00 ; 0877
        .byte   $03,$03,$F3,$F3,$00,$00,$00,$00 ; 087F
        .byte   $CF,$CF,$C3,$C3,$00,$00,$00,$00 ; 0887
        .byte   $00,$00,$C0,$C0,$00,$00,$00,$00 ; 088F
        .byte   $00,$3C,$66,$66,$66,$66,$3C,$00 ; 0897
        .byte   $00,$18,$38,$18,$18,$18,$7E,$00 ; 089F
        .byte   $00,$3C,$66,$0C,$18,$30,$7E,$00 ; 08A7
        .byte   $00,$7E,$0C,$18,$0C,$66,$3C,$00 ; 08AF
        .byte   $00,$0C,$1C,$3C,$6C,$7E,$0C,$00 ; 08B7
        .byte   $00,$7E,$60,$7C,$06,$66,$3C,$00 ; 08BF
        .byte   $00,$3C,$60,$7C,$66,$66,$3C,$00 ; 08C7
        .byte   $00,$7E,$06,$0C,$18,$30,$30,$00 ; 08CF
        .byte   $00,$3C,$66,$3C,$66,$66,$3C,$00 ; 08D7
        .byte   $00,$3C,$66,$3E,$06,$0C,$38,$00 ; 08DF
D08E7:
        .byte   $00,$00,$00             ; 08E7
D08EA:
        .byte   $00,$01,$01,$01,$01     ; 08EA
D08EF:
        .byte   $01,$00,$02,$02,$00,$00,$00,$00 ; 08EF
        .byte   $8B,$8C,$8D,$8E,$8F,$90,$91,$92 ; 08F7
        .byte   $93,$94,$95,$96,$97,$98,$99 ; 08FF
D0906:
        .byte   $9A                     ; 0906
D0907:
        .byte   $00,$00,$00,$00,$04,$05,$04,$05 ; 0907
        .byte   $04,$05,$04,$05,$00,$00,$00,$00 ; 090F
        .byte   $00,$00,$00             ; 0917
D091A:
        .byte   $00,$03,$03,$03,$03,$03 ; 091A
D0920:
        .byte   $00,$82,$82,$00,$00,$00,$00,$9B ; 0920
        .byte   $9C,$9D,$9E,$9F,$A0,$A1,$A2,$A3 ; 0928
        .byte   $A4,$A5,$A6,$A7,$A8,$A9 ; 0930
D0936:
        .byte   $AA                     ; 0936
D0937:
        .byte   $00,$00,$00,$00,$06,$07,$06,$07 ; 0937
        .byte   $06,$07,$06,$07,$00,$00,$00,$00 ; 093F
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 0947
D094F:
        .byte   $0A,$08,$08,$08,$08,$08,$08,$08 ; 094F
        .byte   $08,$08,$08,$08,$08,$08,$08,$08 ; 0957
        .byte   $08,$08,$08,$08,$09,$09,$09,$09 ; 095F
        .byte   $09,$09,$09,$09,$09,$09,$09,$00 ; 0967
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 096F
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 0977
        .byte   $00                     ; 097F
D0980:
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 0980
        .byte   $00,$00,$00,$00,$00,$00,$00 ; 0988
L098F:
        ldx     $CC                     ; 098F
        ldy     #$05                    ; 0991
        lda     #$01                    ; 0993
        inx                             ; 0995
L0996:
        dex                             ; 0996
        bne     L099A                   ; 0997
        txa                             ; 0999
L099A:
        sta     D08EA,y                 ; 099A
        dey                             ; 099D
        bne     L0996                   ; 099E
        ldx     $CD                     ; 09A0
        ldy     #$05                    ; 09A2
        lda     #$03                    ; 09A4
        inx                             ; 09A6
L09A7:
        dex                             ; 09A7
        bne     L09AB                   ; 09A8
        txa                             ; 09AA
L09AB:
        sta     D091A,y                 ; 09AB
        dey                             ; 09AE
        bne     L09A7                   ; 09AF
        ldx     $CE                     ; 09B1
        ldy     #$03                    ; 09B3
        lda     #$02                    ; 09B5
        inx                             ; 09B7
L09B8:
        dex                             ; 09B8
        bne     L09BC                   ; 09B9
        txa                             ; 09BB
L09BC:
        sta     D08EF,y                 ; 09BC
        dey                             ; 09BF
        bne     L09B8                   ; 09C0
        ldx     $CF                     ; 09C2
        ldy     #$02                    ; 09C4
        lda     #$82                    ; 09C6
        inx                             ; 09C8
L09C9:
        dex                             ; 09C9
        bne     L09CD                   ; 09CA
        txa                             ; 09CC
L09CD:
        sta     D0920,y                 ; 09CD
        dey                             ; 09D0
        bne     L09C9                   ; 09D1
        lda     #$1F                    ; 09D3
        sec                             ; 09D5
        sbc     $61                     ; 09D6
        tax                             ; 09D8
        ldy     #$1E                    ; 09D9
        lda     #$09                    ; 09DB
L09DD:
        dex                             ; 09DD
        bne     L09E2                   ; 09DE
        lda     #$08                    ; 09E0
L09E2:
        sta     D094F,y                 ; 09E2
        dey                             ; 09E5
        bne     L09DD                   ; 09E6
        ldx     $D5                     ; 09E8
        beq     L0A0C                   ; 09EA
        dec     $D5                     ; 09EC
        sed                             ; 09EE
        clc                             ; 09EF
        lda     #$15                    ; 09F0
        adc     D34FF                   ; 09F2
        sta     D34FF                   ; 09F5
        bcc     L0A0C                   ; 09F8
        lda     D34FE                   ; 09FA
        adc     #$00                    ; 09FD
        sta     D34FE                   ; 09FF
        bcc     L0A0C                   ; 0A02
        lda     D34FD                   ; 0A04
        adc     #$00                    ; 0A07
        sta     D34FD                   ; 0A09
L0A0C:
        cld                             ; 0A0C
        ldx     #$02                    ; 0A0D
        ldy     #$05                    ; 0A0F
L0A11:
        lda     D34FD,x                 ; 0A11
        pha                             ; 0A14
        and     #$0F                    ; 0A15
        clc                             ; 0A17
        adc     #$2B                    ; 0A18
        sta     D0980,y                 ; 0A1A
        dey                             ; 0A1D
        pla                             ; 0A1E
        lsr     a                       ; 0A1F
        lsr     a                       ; 0A20
        lsr     a                       ; 0A21
        lsr     a                       ; 0A22
        clc                             ; 0A23
        adc     #$2B                    ; 0A24
        sta     D0980,y                 ; 0A26
        dey                             ; 0A29
        dex                             ; 0A2A
        bpl     L0A11                   ; 0A2B
        ldx     $CB                     ; 0A2D
        bmi     L0A5E                   ; 0A2F
        inx                             ; 0A31
        stx     $E6                     ; 0A32
        ldx     #$0B                    ; 0A34
L0A36:
        dec     $E6                     ; 0A36
        beq     L0A53                   ; 0A38
        lda     #$04                    ; 0A3A
        sta     D0906,x                 ; 0A3C
        lda     #$05                    ; 0A3F
        sta     D0907,x                 ; 0A41
        lda     #$06                    ; 0A44
        sta     D0936,x                 ; 0A46
        lda     #$07                    ; 0A49
        sta     D0937,x                 ; 0A4B
        dex                             ; 0A4E
        dex                             ; 0A4F
        bpl     L0A36                   ; 0A50
        rts                             ; 0A52
L0A53:
        lda     #$00                    ; 0A53
L0A55:
        sta     D0907,x                 ; 0A55
        sta     D0937,x                 ; 0A58
        dex                             ; 0A5B
        bpl     L0A55                   ; 0A5C
L0A5E:
        rts                             ; 0A5E
L0A5F:
        ldx     $60                     ; 0A5F
        inx                             ; 0A61
        txa                             ; 0A62
        and     #$07                    ; 0A63
        beq     L0A68                   ; 0A65
        rts                             ; 0A67
L0A68:
        clc                             ; 0A68
        lda     $71                     ; 0A69
        adc     #$11                    ; 0A6B
        sta     $71                     ; 0A6D
        lda     #<D0AB2                 ; 0A6F
        sta     $E4                     ; 0A71
        lda     #>D0AB2                 ; 0A73
        sta     $E5                     ; 0A75
        lda     $71                     ; 0A77
        and     #$0F                    ; 0A79
        asl     a                       ; 0A7B
        asl     a                       ; 0A7C
        asl     a                       ; 0A7D
        clc                             ; 0A7E
        adc     $E4                     ; 0A7F
        sta     $E4                     ; 0A81
        bcc     L0A87                   ; 0A83
        inc     $E5                     ; 0A85
L0A87:
        ldy     #$07                    ; 0A87
L0A89:
        lda     ($E4),y                 ; 0A89
        sta     D3D78,y                 ; 0A8B
        dey                             ; 0A8E
        bpl     L0A89                   ; 0A8F
        lda     #<D0AB2                 ; 0A91
        sta     $E4                     ; 0A93
        lda     #>D0AB2                 ; 0A95
        sta     $E5                     ; 0A97
        lda     $71                     ; 0A99
        and     #$F0                    ; 0A9B
        lsr     a                       ; 0A9D
        clc                             ; 0A9E
        adc     $E4                     ; 0A9F
        sta     $E4                     ; 0AA1
        bcc     L0AA7                   ; 0AA3
        inc     $E5                     ; 0AA5
L0AA7:
        ldy     #$07                    ; 0AA7
L0AA9:
        lda     ($E4),y                 ; 0AA9
        sta     D3D80,y                 ; 0AAB
        dey                             ; 0AAE
        bpl     L0AA9                   ; 0AAF
        rts                             ; 0AB1
D0AB2:
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 0AB2
        .byte   $00,$00,$00,$00,$00,$28,$33,$00 ; 0ABA
        .byte   $00,$00,$00,$00,$00,$33,$28,$00 ; 0AC2
        .byte   $00,$00,$00,$00,$30,$EB,$BE,$38 ; 0ACA
        .byte   $00,$00,$00,$2C,$BE,$EB,$2C,$00 ; 0AD2
        .byte   $00,$00,$38,$EB,$BE,$38,$00,$00 ; 0ADA
        .byte   $00,$2C,$BE,$EB,$2C,$00,$00,$00 ; 0AE2
        .byte   $38,$EB,$BE,$38,$00,$00,$00,$00 ; 0AEA
        .byte   $00,$3C,$28,$00,$00,$00,$00,$00 ; 0AF2
        .byte   $00,$20,$0C,$00,$00,$00,$00,$00 ; 0AFA
D0B02:
        .res    48, $00                 ; 0B02
D0B32:
        .byte   $10,$11,$12,$13,$14,$15,$16,$17 ; 0B32
        .byte   $18,$19,$21,$22,$23,$24,$25,$26 ; 0B3A
D0B42:
        .byte   $00,$00,$00,$FF,$FF,$7E,$7E,$3C ; 0B42
        .byte   $18,$66,$66,$00,$00,$00 ; 0B4A
D0B50:
        .word   D0B68,D0B7B,D0B8E,D0BA1 ; 0B50
        .word   D0BB4,D0BC7,D0BDA,D0BED ; 0B58
        .word   D0C00,D0C13,D0C26,D0C39 ; 0B60
D0B68:
        .byte   $00,$00,$00,$18,$00,$00,$00,$00 ; 0B68
        .byte   $28,$6C,$00,$7C,$38,$10,$10,$18 ; 0B70
        .byte   $00,$00,$00             ; 0B78
D0B7B:
        .byte   $00,$00,$00,$18,$00,$00,$00,$00 ; 0B7B
        .byte   $28,$6C,$00,$7C,$38,$18,$30,$18 ; 0B83
        .byte   $00,$00,$00             ; 0B8B
D0B8E:
        .byte   $00,$00,$00,$18,$00,$00,$00,$00 ; 0B8E
        .byte   $28,$6C,$00,$7C,$38,$2C,$28,$34 ; 0B96
        .byte   $00,$00,$00             ; 0B9E
D0BA1:
        .byte   $00,$00,$00,$18,$00,$00,$00,$00 ; 0BA1
        .byte   $28,$74,$00,$7C,$38,$24,$44,$66 ; 0BA9
        .byte   $00,$00,$00             ; 0BB1
D0BB4:
        .byte   $00,$00,$00,$18,$00,$00,$00,$00 ; 0BB4
        .byte   $28,$74,$00,$7C,$38,$28,$48,$4C ; 0BBC
        .byte   $00,$00,$00             ; 0BC4
D0BC7:
        .byte   $00,$00,$00,$18,$00,$00,$00,$00 ; 0BC7
        .byte   $28,$6C,$00,$7C,$38,$18,$38,$2C ; 0BCF
        .byte   $00,$00,$00             ; 0BD7
D0BDA:
        .byte   $00,$00,$00,$18,$00,$00,$00,$00 ; 0BDA
        .byte   $28,$6C,$00,$7C,$38,$10,$10,$18 ; 0BE2
        .byte   $00,$00,$00             ; 0BEA
D0BED:
        .byte   $00,$00,$00,$18,$00,$00,$00,$00 ; 0BED
        .byte   $28,$6C,$00,$7C,$38,$18,$30,$18 ; 0BF5
        .byte   $00,$00,$00             ; 0BFD
D0C00:
        .byte   $00,$00,$00,$18,$00,$00,$00,$00 ; 0C00
        .byte   $28,$5C,$00,$7C,$38,$2C,$28,$34 ; 0C08
        .byte   $00,$00,$00             ; 0C10
D0C13:
        .byte   $00,$00,$00,$18,$00,$00,$00,$00 ; 0C13
        .byte   $28,$5C,$00,$7C,$38,$24,$44,$66 ; 0C1B
        .byte   $00,$00,$00             ; 0C23
D0C26:
        .byte   $00,$00,$00,$18,$00,$00,$00,$00 ; 0C26
        .byte   $28,$5C,$00,$7C,$38,$28,$48,$4C ; 0C2E
        .byte   $00,$00,$00             ; 0C36
D0C39:
        .byte   $00,$00,$00,$18,$00,$00,$00,$00 ; 0C39
        .byte   $28,$5C,$00,$7C,$38,$18,$38,$2C ; 0C41
        .byte   $00,$00,$00,$00,$00,$00,$18,$00 ; 0C49
        .byte   $00,$00,$00,$28,$74,$00,$7C,$38 ; 0C51
        .byte   $24,$44,$46,$00,$00,$00,$00,$00 ; 0C59
        .byte   $00,$00,$30,$3C,$38,$10,$28,$6C ; 0C61
        .byte   $10,$7C,$38,$00,$00,$00,$00,$00 ; 0C69
        .byte   $00,$00,$00,$00,$00,$30,$3C,$38 ; 0C71
        .byte   $10,$28,$6C,$10,$7C,$38,$00,$00 ; 0C79
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 0C81
        .byte   $30,$3C,$38,$10,$28,$6C,$08,$7C ; 0C89
        .byte   $38,$00,$00,$00,$00,$00,$00,$00 ; 0C91
        .byte   $00,$00,$00,$30,$3C,$38,$10,$28 ; 0C99
        .byte   $74,$04,$7C,$38,$00,$00,$00,$00 ; 0CA1
        .byte   $00,$00,$00,$00,$00,$00,$30,$3C ; 0CA9
        .byte   $38,$10,$28,$74,$04,$7C,$38,$00 ; 0CB1
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 0CB9
        .byte   $00,$30,$3C,$38,$10,$28,$6C,$08 ; 0CC1
        .byte   $7C,$38,$00,$00,$00,$00,$00,$00 ; 0CC9
        .byte   $00,$00,$00,$00,$30,$3C,$38,$10 ; 0CD1
        .byte   $28,$6C,$10,$7C,$38,$00,$00,$00 ; 0CD9
        .byte   $00,$00,$00,$00,$00,$00,$00,$30 ; 0CE1
        .byte   $3C,$38,$10,$28,$6C,$10,$7C,$38 ; 0CE9
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 0CF1
        .byte   $00,$00,$30,$3C,$38,$10,$28,$5C ; 0CF9
        .byte   $20,$7C,$38,$00,$00,$00,$00,$00 ; 0D01
        .byte   $00,$00,$00,$00,$00,$30,$3C,$38 ; 0D09
        .byte   $10,$28,$5C,$40,$7C,$38,$00,$00 ; 0D11
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 0D19
        .byte   $30,$3C,$38,$10,$28,$5C,$40,$7C ; 0D21
        .byte   $38,$00,$00,$00,$00,$00,$00,$00 ; 0D29
        .byte   $00,$00,$00,$30,$3C,$38,$10,$28 ; 0D31
        .byte   $5C,$20,$7C,$38,$00,$00,$00,$00 ; 0D39
        .byte   $00,$00,$00,$00,$00,$00,$30,$3C ; 0D41
        .byte   $38,$10,$28,$74,$04,$7C,$38,$00 ; 0D49
        .byte   $00,$00,$00,$00,$00     ; 0D51
D0D56:
        .word   D0D5E,D0D71,D0D84,D0D71 ; 0D56
D0D5E:
        .byte   $00,$00,$00,$10,$38,$00,$00,$00 ; 0D5E
        .byte   $38,$7C,$40,$3C,$78,$28,$20,$20 ; 0D66
        .byte   $00,$00,$00             ; 0D6E
D0D71:
        .byte   $00,$00,$00,$10,$38,$00,$00,$00 ; 0D71
        .byte   $38,$7C,$44,$7C,$38,$28,$28,$00 ; 0D79
        .byte   $00,$00,$00             ; 0D81
D0D84:
        .byte   $00,$00,$00,$10,$38,$00,$00,$00 ; 0D84
        .byte   $38,$7C,$04,$78,$3C,$28,$08,$08 ; 0D8C
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 0D94
        .byte   $38,$38,$10,$38,$7C,$40,$3C,$78 ; 0D9C
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 0DA4
        .byte   $00,$00,$00,$38,$38,$10,$38,$7C ; 0DAC
        .byte   $44,$7C,$38,$00,$00,$00,$00,$00 ; 0DB4
        .byte   $00,$00,$00,$00,$00,$00,$38,$38 ; 0DBC
        .byte   $10,$38,$7C,$04,$78,$3C,$00,$00 ; 0DC4
        .byte   $00,$00,$00,$00         ; 0DCC
D0DD0:
        .word   D0DD8,D0DFE,D0DEB,D0E11 ; 0DD0
D0DD8:
        .byte   $00,$00,$00,$18,$00,$00,$00,$00 ; 0DD8
        .byte   $28,$74,$00,$7C,$38,$10,$10,$18 ; 0DE0
        .byte   $00,$00,$00             ; 0DE8
D0DEB:
        .byte   $00,$00,$00,$18,$00,$00,$00,$00 ; 0DEB
        .byte   $28,$74,$00,$7C,$38,$10,$10,$18 ; 0DF3
        .byte   $00,$00,$00             ; 0DFB
D0DFE:
        .byte   $00,$00,$00,$18,$00,$00,$00,$00 ; 0DFE
        .byte   $28,$74,$00,$7C,$38,$10,$10,$18 ; 0E06
        .byte   $00,$00,$00             ; 0E0E
D0E11:
        .byte   $00,$00,$00,$18,$00,$00,$00,$00 ; 0E11
        .byte   $28,$74,$00,$7C,$38,$10,$10,$18 ; 0E19
        .byte   $00,$00,$00,$00,$00,$00,$00,$30 ; 0E21
        .byte   $3C,$38,$12,$2A,$76,$01,$7D,$38 ; 0E29
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 0E31
        .byte   $00,$00,$30,$3C,$38,$11,$29,$76 ; 0E39
        .byte   $02,$7E,$38,$00,$00,$00,$00,$00 ; 0E41
        .byte   $00,$00,$00,$00,$00,$30,$3C,$38 ; 0E49
        .byte   $10,$29,$76,$02,$7C,$38,$00,$00 ; 0E51
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 0E59
        .byte   $30,$3C,$38,$10,$2A,$76,$01,$7C ; 0E61
        .byte   $38,$00,$00,$00,$00,$00,$00 ; 0E69
D0E70:
        .word   D0E74,D0E87             ; 0E70
D0E74:
        .byte   $00,$00,$00,$18,$00,$00,$00,$00 ; 0E74
        .byte   $28,$6C,$00,$6C,$7C,$00,$7C,$38 ; 0E7C
        .byte   $00,$00,$00             ; 0E84
D0E87:
        .byte   $00,$00,$18,$00,$00,$00,$00,$28 ; 0E87
        .byte   $28,$6C,$00,$7C,$7C,$00,$7C,$38 ; 0E8F
        .byte   $00,$00,$00,$00,$00,$00,$00,$30 ; 0E97
        .byte   $3C,$38,$10,$00,$00,$00,$00,$00 ; 0E9F
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 0EA7
        .byte   $00,$30,$3C,$38,$10,$00,$00,$00 ; 0EAF
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 0EB7
        .byte   $00                     ; 0EBF
D0EC0:
        .byte   $00,$00,$00,$18,$00,$00,$00,$00 ; 0EC0
        .byte   $28,$6C,$00,$00,$00,$00,$00,$00 ; 0EC8
        .byte   $00,$00,$00             ; 0ED0
D0ED3:
        .byte   $00,$00,$00,$00,$30,$3C,$38,$10 ; 0ED3
        .byte   $28,$6C,$10,$00,$00,$00,$00,$00 ; 0EDB
        .byte   $00,$00,$00             ; 0EE3
D0EE6:
        .word   D0EF2,D0F2E,D0F06,D0F42 ; 0EE6
        .word   D0F1A,D0F56             ; 0EEE
D0EF2:
        .byte   $00,$00,$00,$00,$08,$08,$08,$08 ; 0EF2
        .byte   $08,$F8,$1F,$10,$10,$10,$10,$10 ; 0EFA
        .byte   $00,$00,$00,$00         ; 0F02
D0F06:
        .byte   $00,$00,$00,$00,$10,$10,$10,$10 ; 0F06
        .byte   $10,$1F,$F8,$08,$08,$08,$08,$08 ; 0F0E
        .byte   $00,$00,$00,$00         ; 0F16
D0F1A:
        .byte   $00,$00,$00,$00,$00,$00,$81,$42 ; 0F1A
        .byte   $24,$18,$18,$24,$42,$81,$00,$00 ; 0F22
        .byte   $00,$00,$00,$00         ; 0F2A
D0F2E:
        .byte   $00,$00,$00,$00,$00,$00,$00,$08 ; 0F2E
        .byte   $08,$78,$1E,$10,$10,$00,$00,$00 ; 0F36
        .byte   $00,$00,$00,$00         ; 0F3E
D0F42:
        .byte   $00,$00,$00,$00,$00,$00,$00,$10 ; 0F42
        .byte   $10,$1E,$78,$08,$08,$00,$00,$00 ; 0F4A
        .byte   $00,$00,$00,$00         ; 0F52
D0F56:
        .byte   $00,$00,$00,$00,$00,$00,$00,$42 ; 0F56
        .byte   $24,$18,$18,$24,$42,$00,$00,$00 ; 0F5E
        .byte   $00,$00,$00,$00         ; 0F66
L0F6A:
        lda     $76                     ; 0F6A
        bne     L0F90                   ; 0F6C
        lda     $66                     ; 0F6E
        ldy     $9C                     ; 0F70
        ldx     $74                     ; 0F72
        bne     L0F7C                   ; 0F74
        cmp     #$D0                    ; 0F76
        bcs     L0F80                   ; 0F78
        bne     L0F90                   ; 0F7A
L0F7C:
        cmp     #$28                    ; 0F7C
        bcs     L0F90                   ; 0F7E
L0F80:
        lda     #$29                    ; 0F80
        sta     $76                     ; 0F82
        lda     #$01                    ; 0F84
        eor     $74                     ; 0F86
        sta     $74                     ; 0F88
        ldx     $86                     ; 0F8A
        beq     L0F90                   ; 0F8C
        sta     $87                     ; 0F8E
L0F90:
        rts                             ; 0F90
L0F91:
        lda     $76                     ; 0F91
        beq     L0FC5                   ; 0F93
        dec     $76                     ; 0F95
        lda     $66                     ; 0F97
        ldy     $68                     ; 0F99
        ldx     $74                     ; 0F9B
        bne     L0FAE                   ; 0F9D
        dec     $73                     ; 0F9F
        cpy     #$F0                    ; 0FA1
        bcs     L0FA9                   ; 0FA3
        iny                             ; 0FA5
        iny                             ; 0FA6
        iny                             ; 0FA7
        iny                             ; 0FA8
L0FA9:
        clc                             ; 0FA9
        adc     #$04                    ; 0FAA
        bne     L0FBB                   ; 0FAC
L0FAE:
        inc     $73                     ; 0FAE
        cpy     #$10                    ; 0FB0
        bcc     L0FB8                   ; 0FB2
        dey                             ; 0FB4
        dey                             ; 0FB5
        dey                             ; 0FB6
        dey                             ; 0FB7
L0FB8:
        sec                             ; 0FB8
        sbc     #$04                    ; 0FB9
L0FBB:
        sta     $66                     ; 0FBB
        sty     $68                     ; 0FBD
        lda     $86                     ; 0FBF
        beq     L0FC5                   ; 0FC1
        sty     $85                     ; 0FC3
L0FC5:
        rts                             ; 0FC5
L0FC6:
        jsr     L1021                   ; 0FC6
        lda     $60                     ; 0FC9
        and     #$03                    ; 0FCB
        bne     L0FD2                   ; 0FCD
        jsr     L106F                   ; 0FCF
L0FD2:
        rts                             ; 0FD2
L0FD3:
        lda     $60                     ; 0FD3
        and     #$03                    ; 0FD5
        bne     L1000                   ; 0FD7
        dec     $92                     ; 0FD9
        bpl     L0FE1                   ; 0FDB
        lda     #$0F                    ; 0FDD
        sta     $92                     ; 0FDF
L0FE1:
        lda     #$10                    ; 0FE1
        sta     $E5                     ; 0FE3
        lda     #$01                    ; 0FE5
        clc                             ; 0FE7
        adc     $92                     ; 0FE8
        bcc     L0FEE                   ; 0FEA
        inc     $E5                     ; 0FEC
L0FEE:
        sta     $E4                     ; 0FEE
        ldx     #$00                    ; 0FF0
        ldy     #$0F                    ; 0FF2
L0FF4:
        lda     ($E4),y                 ; 0FF4
        sta     D3FD8,y                 ; 0FF6
        sta     D3FE8,x                 ; 0FF9
        inx                             ; 0FFC
        dey                             ; 0FFD
        bpl     L0FF4                   ; 0FFE
L1000:
        rts                             ; 1000
        .byte   $00,$00,$00,$00,$00,$00,$FF,$FF ; 1001
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 1009
        .byte   $00,$00,$00,$00,$00,$00,$FF,$FF ; 1011
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 1019
L1021:
        lda     $4000                   ; 1021
        bne     L1027                   ; 1024
        rts                             ; 1026
L1027:
        inc     $94                     ; 1027
        inc     $94                     ; 1029
        lda     $94                     ; 102B
        cmp     #$10                    ; 102D
        bne     L1035                   ; 102F
        lda     #$00                    ; 1031
        sta     $94                     ; 1033
L1035:
        lda     #$10                    ; 1035
        sta     $E5                     ; 1037
        lda     #$4F                    ; 1039
        clc                             ; 103B
        adc     $94                     ; 103C
        bcc     L1042                   ; 103E
        inc     $E5                     ; 1040
L1042:
        sta     $E4                     ; 1042
        ldy     #$0F                    ; 1044
L1046:
        lda     ($E4),y                 ; 1046
        sta     D3C38,y                 ; 1048
        dey                             ; 104B
        bpl     L1046                   ; 104C
        rts                             ; 104E
        .byte   $C0,$00,$C2,$00,$32,$03,$08,$20 ; 104F
        .byte   $00,$83,$00,$80,$0C,$20,$00,$C8 ; 1057
        .byte   $C0,$00,$C2,$00,$32,$03,$08,$20 ; 105F
        .byte   $00,$83,$00,$80,$0C,$20,$00,$C8 ; 1067
L106F:
        lda     #$10                    ; 106F
        sta     $E5                     ; 1071
        lda     #$9A                    ; 1073
        ldx     $93                     ; 1075
        bne     L107D                   ; 1077
        ldy     #$06                    ; 1079
        sty     $93                     ; 107B
L107D:
        clc                             ; 107D
        adc     D1094,x                 ; 107E
        bcc     L1085                   ; 1081
        inc     $E5                     ; 1083
L1085:
        sta     $E4                     ; 1085
        ldy     #$07                    ; 1087
L1089:
        lda     ($E4),y                 ; 1089
        sta     D3F30,y                 ; 108B
        dey                             ; 108E
        bpl     L1089                   ; 108F
        dec     $93                     ; 1091
        rts                             ; 1093
D1094:
        .byte   $00,$08,$10,$18,$10,$08,$FF,$28 ; 1094
        .byte   $FF,$28,$FF,$28,$28,$28,$28,$FF ; 109C
        .byte   $28,$FF,$28,$FF,$28,$28,$28,$28 ; 10A4
        .byte   $FF,$28,$FF,$28,$FF,$28,$28,$28 ; 10AC
        .byte   $28,$FF,$28,$FF,$28,$FF ; 10B4
L10BA:
        ldx     $97                     ; 10BA
        beq     L1122                   ; 10BC
        jsr     L1128                   ; 10BE
        cpx     #$07                    ; 10C1
        bcs     L10D0                   ; 10C3
        lda     #$00                    ; 10C5
        sta     $9A                     ; 10C7
        lda     $9B                     ; 10C9
        beq     L10D0                   ; 10CB
        jmp     L1123                   ; 10CD
L10D0:
        cpx     #$07                    ; 10D0
        bcs     L10DB                   ; 10D2
        lda     $B0                     ; 10D4
        beq     L10DB                   ; 10D6
        jmp     L1123                   ; 10D8
L10DB:
        lda     $60                     ; 10DB
        and     #$01                    ; 10DD
        bne     L1117                   ; 10DF
        lda     $98                     ; 10E1
        cmp     #$03                    ; 10E3
        bne     L10EE                   ; 10E5
        lda     $9B                     ; 10E7
        beq     L1100                   ; 10E9
        jmp     L1123                   ; 10EB
L10EE:
        cmp     #$01                    ; 10EE
        beq     L10FA                   ; 10F0
        lda     #$01                    ; 10F2
        sta     $9C                     ; 10F4
        dec     $66                     ; 10F6
        bne     L1100                   ; 10F8
L10FA:
        lda     #$00                    ; 10FA
        sta     $9C                     ; 10FC
        inc     $66                     ; 10FE
L1100:
        lda     D113B,x                 ; 1100
        bpl     L1110                   ; 1103
        ldy     $6A                     ; 1105
        cpy     #$48                    ; 1107
        bcs     L1110                   ; 1109
        inc     $77                     ; 110B
        jmp     L1115                   ; 110D
L1110:
        clc                             ; 1110
        adc     $6A                     ; 1111
        sta     $6A                     ; 1113
L1115:
        dec     $97                     ; 1115
L1117:
        lda     #$0C                    ; 1117
        sta     $91                     ; 1119
        lda     #$4C                    ; 111B
        sta     $90                     ; 111D
        jsr     L160F                   ; 111F
L1122:
        rts                             ; 1122
L1123:
        lda     #$00                    ; 1123
        sta     $97                     ; 1125
        rts                             ; 1127
L1128:
        lda     $B1                     ; 1128
        beq     L113A                   ; 112A
        lda     #$10                    ; 112C
        sta     $DB                     ; 112E
        ldy     #$01                    ; 1130
        lda     $9C                     ; 1132
        bne     L1138                   ; 1134
        ldy     #$02                    ; 1136
L1138:
        sty     $98                     ; 1138
L113A:
        rts                             ; 113A
D113B:
        .byte   $00,$02,$02,$01,$01,$00,$FF,$FF ; 113B
        .byte   $FF,$FE,$FE,$FD         ; 1143
L1147:
        jsr     L125F                   ; 1147
        lda     $D4                     ; 114A
        bne     L1152                   ; 114C
        lda     $9A                     ; 114E
        beq     L1153                   ; 1150
L1152:
        rts                             ; 1152
L1153:
        lda     P1PF                    ; 1153
        and     #$02                    ; 1156
        beq     L115D                   ; 1158
        jsr     L1329                   ; 115A
L115D:
        lda     P1PL                    ; 115D
        and     #$08                    ; 1160
        beq     L1167                   ; 1162
        jsr     L11EE                   ; 1164
L1167:
        jsr     L1242                   ; 1167
        lda     M1PF                    ; 116A
        beq     L117A                   ; 116D
        lda     #$00                    ; 116F
        sta     $D8                     ; 1171
        jsr     L058B                   ; 1173
        lda     #$01                    ; 1176
        sta     $E1                     ; 1178
L117A:
        lda     M2PL                    ; 117A
        and     #$03                    ; 117D
        beq     L1184                   ; 117F
        jsr     L11EE                   ; 1181
L1184:
        lda     M3PL                    ; 1184
        and     #$03                    ; 1187
        beq     L118E                   ; 1189
        jsr     L11EE                   ; 118B
L118E:
        lda     $BA                     ; 118E
        bne     L119E                   ; 1190
        lda     $B5                     ; 1192
        cmp     #$01                    ; 1194
        bne     L119E                   ; 1196
        sta     $97                     ; 1198
        lda     #$01                    ; 119A
        sta     $B1                     ; 119C
L119E:
        lda     M2PF                    ; 119E
        and     #$07                    ; 11A1
        beq     L11AA                   ; 11A3
        ldx     #$02                    ; 11A5
        jsr     L17B7                   ; 11A7
L11AA:
        lda     M3PF                    ; 11AA
        and     #$07                    ; 11AD
        beq     L11B6                   ; 11AF
        ldx     #$03                    ; 11B1
        jsr     L17B7                   ; 11B3
L11B6:
        lda     $61                     ; 11B6
        bne     L11BD                   ; 11B8
        jsr     L11EE                   ; 11BA
L11BD:
        lda     $B7                     ; 11BD
        cmp     #$19                    ; 11BF
        bne     L11CA                   ; 11C1
        jsr     L11EE                   ; 11C3
        lda     #$00                    ; 11C6
        sta     $B7                     ; 11C8
L11CA:
        lda     $4000                   ; 11CA
        beq     L11ED                   ; 11CD
        lda     $D1                     ; 11CF
        bne     L11ED                   ; 11D1
        lda     $B4                     ; 11D3
        cmp     #$40                    ; 11D5
        bcc     L11E0                   ; 11D7
        cmp     #$50                    ; 11D9
        bcs     L11E0                   ; 11DB
        jmp     L11EE                   ; 11DD
L11E0:
        lda     $AE                     ; 11E0
        cmp     #$40                    ; 11E2
        bcc     L11ED                   ; 11E4
        cmp     #$50                    ; 11E6
        bcs     L11ED                   ; 11E8
        jmp     L11EE                   ; 11EA
L11ED:
        rts                             ; 11ED
L11EE:
        lda     $BA                     ; 11EE
        bne     L1225                   ; 11F0
        lda     $DF                     ; 11F2
        bne     L1225                   ; 11F4
        lda     $E9                     ; 11F6
        bne     L1225                   ; 11F8
        sta     $97                     ; 11FA
        sta     $D8                     ; 11FC
        jsr     L05E6                   ; 11FE
        jsr     L25BC                   ; 1201
        ldx     #$02                    ; 1204
        jsr     L17B7                   ; 1206
        ldx     #$03                    ; 1209
        jsr     L17B7                   ; 120B
        jsr     L12A8                   ; 120E
        lda     #$70                    ; 1211
        sta     $D4                     ; 1213
        lda     #$18                    ; 1215
        sta     $DC                     ; 1217
        lda     #$01                    ; 1219
        sta     $E1                     ; 121B
        sta     $C7                     ; 121D
        lda     #$50                    ; 121F
        sta     $E9                     ; 1221
        dec     $CB                     ; 1223
L1225:
        rts                             ; 1225
L1226:
        lda     D1241                   ; 1226
        beq     L123F                   ; 1229
        lda     #$01                    ; 122B
        sta     $BB                     ; 122D
        dec     D1240                   ; 122F
        bne     L123F                   ; 1232
        dec     D1240                   ; 1234
        dec     D1241                   ; 1237
        bne     L123F                   ; 123A
        jmp     WARMSV                  ; 123C
L123F:
        rts                             ; 123F
D1240:
        .byte   $00                     ; 1240
D1241:
        .byte   $00                     ; 1241
L1242:
        lda     P1PL                    ; 1242
        and     #$04                    ; 1245
        beq     L125E                   ; 1247
        ldx     $84                     ; 1249
        bne     L1250                   ; 124B
        jmp     L11EE                   ; 124D
L1250:
        lda     $97                     ; 1250
        bne     L125C                   ; 1252
        lda     $86                     ; 1254
        bne     L125C                   ; 1256
        lda     #$01                    ; 1258
        sta     $86                     ; 125A
L125C:
        sta     $E1                     ; 125C
L125E:
        rts                             ; 125E
L125F:
        lda     $E9                     ; 125F
        cmp     #$04                    ; 1261
        bcc     L128C                   ; 1263
        cmp     #$05                    ; 1265
        bcs     L128D                   ; 1267
        jsr     L1297                   ; 1269
        ldx     #$00                    ; 126C
        stx     $C7                     ; 126E
        lda     $CB                     ; 1270
        bpl     L128C                   ; 1272
        lda     #$FF                    ; 1274
        sta     D1240                   ; 1276
        lda     #$02                    ; 1279
        sta     D1241                   ; 127B
        lda     #$00                    ; 127E
        sta     AUDC1                   ; 1280
        sta     AUDC2                   ; 1283
        sta     AUDC3                   ; 1286
        sta     AUDC4                   ; 1289
L128C:
        rts                             ; 128C
L128D:
        lda     $86                     ; 128D
        bne     L1294                   ; 128F
        jmp     L160F                   ; 1291
L1294:
        jmp     L23CF                   ; 1294
L1297:
        lda     #$00                    ; 1297
        ldx     #$13                    ; 1299
        ldy     $6A                     ; 129B
L129D:
        sta     $9C00,y                 ; 129D
        sta     $9D00,y                 ; 12A0
        iny                             ; 12A3
        dex                             ; 12A4
        bpl     L129D                   ; 12A5
        rts                             ; 12A7
L12A8:
        lda     #$00                    ; 12A8
        sta     $8A                     ; 12AA
        sta     $C8                     ; 12AC
        sta     $68                     ; 12AE
        ldy     $6C                     ; 12B0
        ldx     #$10                    ; 12B2
L12B4:
        sta     $9E00,y                 ; 12B4
        iny                             ; 12B7
        dex                             ; 12B8
        bpl     L12B4                   ; 12B9
        rts                             ; 12BB
L12BC:
        lda     $E9                     ; 12BC
        beq     L12FC                   ; 12BE
        dec     $E9                     ; 12C0
        lda     $E9                     ; 12C2
        cmp     #$01                    ; 12C4
        bcs     L12FC                   ; 12C6
        ldx     #$06                    ; 12C8
L12CA:
        lda     $EA,x                   ; 12CA
        sta     $72,x                   ; 12CC
        dex                             ; 12CE
        bpl     L12CA                   ; 12CF
        lda     $F1                     ; 12D1
        sta     $66                     ; 12D3
        lda     $F2                     ; 12D5
        sta     $6A                     ; 12D7
        sta     $6B                     ; 12D9
        lda     $75                     ; 12DB
        sta     VSCROL                  ; 12DD
        lda     $F3                     ; 12E0
        sta     $D1                     ; 12E2
        lda     $F4                     ; 12E4
        sta     $85                     ; 12E6
        lda     $F5                     ; 12E8
        sta     $87                     ; 12EA
        lda     #$1E                    ; 12EC
        sta     $61                     ; 12EE
        lda     #$00                    ; 12F0
        sta     $82                     ; 12F2
        lda     $86                     ; 12F4
        cmp     #$02                    ; 12F6
        bne     L12FC                   ; 12F8
        dec     $86                     ; 12FA
L12FC:
        rts                             ; 12FC
L12FD:
        lda     $97                     ; 12FD
        bne     L1328                   ; 12FF
        lda     $76                     ; 1301
        bne     L1328                   ; 1303
        ldx     #$06                    ; 1305
L1307:
        lda     $72,x                   ; 1307
        sta     $EA,x                   ; 1309
        dex                             ; 130B
        bpl     L1307                   ; 130C
        lda     $66                     ; 130E
        sta     $F1                     ; 1310
        lda     $6A                     ; 1312
        sta     $F2                     ; 1314
        lda     $85                     ; 1316
        sta     $F4                     ; 1318
        lda     $87                     ; 131A
        sta     $F5                     ; 131C
        lda     $D1                     ; 131E
        cmp     #$03                    ; 1320
        bcc     L1326                   ; 1322
        lda     #$FF                    ; 1324
L1326:
        sta     $F3                     ; 1326
L1328:
        rts                             ; 1328
L1329:
        ldx     #$01                    ; 1329
        stx     $E1                     ; 132B
        ldx     #$0D                    ; 132D
        lda     $B6                     ; 132F
L1331:
        cmp     D1387,x                 ; 1331
        beq     L135D                   ; 1334
        dex                             ; 1336
        bpl     L1331                   ; 1337
        cmp     #$07                    ; 1339
        bcs     L1344                   ; 133B
        cmp     #$03                    ; 133D
        bcc     L1344                   ; 133F
        jmp     L11EE                   ; 1341
L1344:
        ldx     #$0D                    ; 1344
        lda     $B4                     ; 1346
L1348:
        cmp     D1387,x                 ; 1348
        beq     L135D                   ; 134B
        dex                             ; 134D
        bpl     L1348                   ; 134E
        ldx     #$0D                    ; 1350
        lda     $AD                     ; 1352
L1354:
        cmp     D1387,x                 ; 1354
        beq     L135D                   ; 1357
        dex                             ; 1359
        bpl     L1354                   ; 135A
        rts                             ; 135C
L135D:
        lda     D1387,x                 ; 135D
        cmp     #$31                    ; 1360
        beq     L136F                   ; 1362
        cmp     #$1E                    ; 1364
        bcc     L136C                   ; 1366
        cmp     #$21                    ; 1368
        bcc     L136F                   ; 136A
L136C:
        jmp     L11EE                   ; 136C
L136F:
        lda     $D0                     ; 136F
        bne     L1386                   ; 1371
        ldx     #$02                    ; 1373
        lda     $9C                     ; 1375
        beq     L137A                   ; 1377
        dex                             ; 1379
L137A:
        stx     $98                     ; 137A
        eor     #$01                    ; 137C
        sta     $9C                     ; 137E
        lda     #$0B                    ; 1380
        sta     $97                     ; 1382
        sta     $9A                     ; 1384
L1386:
        rts                             ; 1386
D1387:
        .byte   $07,$08,$1E,$1F,$20,$50,$2D,$5E ; 1387
        .byte   $30,$2F,$31,$36,$37,$2E ; 138F
L1395:
        lda     #$00                    ; 1395
        sta     $E7                     ; 1397
        lda     $B4                     ; 1399
        sta     $E6                     ; 139B
        and     #$7F                    ; 139D
        ldy     #$0C                    ; 139F
L13A1:
        cmp     D1477,y                 ; 13A1
        beq     L13BE                   ; 13A4
        dey                             ; 13A6
        bpl     L13A1                   ; 13A7
        inc     $E7                     ; 13A9
        lda     $AD                     ; 13AB
        sta     $E6                     ; 13AD
        and     #$7F                    ; 13AF
        ldy     #$0C                    ; 13B1
L13B3:
        cmp     D1477,y                 ; 13B3
        beq     L13BE                   ; 13B6
        dey                             ; 13B8
        bpl     L13B3                   ; 13B9
        jmp     L1464                   ; 13BB
L13BE:
        lda     D1484,y                 ; 13BE
        ldx     D1491,y                 ; 13C1
        sta     $D9,x                   ; 13C4
        lda     $E6                     ; 13C6
        cmp     #$75                    ; 13C8
        bne     L13CF                   ; 13CA
        jsr     L302B                   ; 13CC
L13CF:
        lda     $E6                     ; 13CF
        cmp     #$F5                    ; 13D1
        bne     L13D8                   ; 13D3
        jsr     L302B                   ; 13D5
L13D8:
        lda     $E6                     ; 13D8
        cmp     #$68                    ; 13DA
        bne     L13E0                   ; 13DC
        inc     $CC                     ; 13DE
L13E0:
        ldx     $4000                   ; 13E0
        beq     L1427                   ; 13E3
        cmp     #$0C                    ; 13E5
        bne     L1427                   ; 13E7
        ldx     $97                     ; 13E9
        bne     L13F1                   ; 13EB
        cmp     $B4                     ; 13ED
        beq     L13F2                   ; 13EF
L13F1:
        rts                             ; 13F1
L13F2:
        lda     $D1                     ; 13F2
        bne     L140C                   ; 13F4
        dec     $D1                     ; 13F6
        ldx     #$00                    ; 13F8
        stx     $A9                     ; 13FA
        ldx     #$03                    ; 13FC
        stx     $A8                     ; 13FE
        pha                             ; 1400
        sty     $E6                     ; 1401
        jsr     L12FD                   ; 1403
        ldy     $E6                     ; 1406
        pla                             ; 1408
        jmp     L1427                   ; 1409
L140C:
        ldx     $D3                     ; 140C
        beq     L1476                   ; 140E
        ldx     #$01                    ; 1410
        stx     $D1                     ; 1412
        pha                             ; 1414
        tya                             ; 1415
        pha                             ; 1416
        lda     #$FD                    ; 1417
        jsr     L15DA                   ; 1419
        lda     #$FD                    ; 141C
        jsr     L15DA                   ; 141E
        jsr     L12FD                   ; 1421
        pla                             ; 1424
        tay                             ; 1425
        pla                             ; 1426
L1427:
        cmp     #$60                    ; 1427
        bne     L142D                   ; 1429
        inc     $CD                     ; 142B
L142D:
        cmp     #$67                    ; 142D
        bne     L1433                   ; 142F
        inc     $CE                     ; 1431
L1433:
        cmp     #$E7                    ; 1433
        bne     L1439                   ; 1435
        inc     $CF                     ; 1437
L1439:
        cmp     #$66                    ; 1439
        bne     L1441                   ; 143B
        ldx     #$1E                    ; 143D
        stx     $61                     ; 143F
L1441:
        cmp     #$DC                    ; 1441
        bne     L144B                   ; 1443
        ldx     $D3                     ; 1445
        bne     L1464                   ; 1447
        inc     $D3                     ; 1449
L144B:
        jsr     L12FD                   ; 144B
        lda     D149E,y                 ; 144E
        clc                             ; 1451
        adc     $D5                     ; 1452
        sta     $D5                     ; 1454
        lda     #$00                    ; 1456
        tay                             ; 1458
        ldx     $E7                     ; 1459
        beq     L1462                   ; 145B
        sta     ($AB),y                 ; 145D
        jmp     L1464                   ; 145F
L1462:
        sta     ($B2),y                 ; 1462
L1464:
        ldx     #$01                    ; 1464
        lda     $E6                     ; 1466
        and     #$7F                    ; 1468
        cmp     #$65                    ; 146A
        beq     L1474                   ; 146C
        cmp     #$26                    ; 146E
        beq     L1474                   ; 1470
        ldx     #$00                    ; 1472
L1474:
        stx     $9B                     ; 1474
L1476:
        rts                             ; 1476
D1477:
        .byte   $55,$56,$57,$5B,$5C,$5F,$60,$66 ; 1477
        .byte   $67,$68,$69,$75,$0C     ; 147F
D1484:
        .byte   $0E,$0E,$0D,$0F,$00,$0D,$0E,$15 ; 1484
        .byte   $14,$0F,$0D,$16,$0F     ; 148C
D1491:
        .byte   $02,$02,$02,$02,$03,$02,$02,$03 ; 1491
        .byte   $03,$02,$02,$03,$02     ; 1499
D149E:
        .byte   $86,$64,$FF,$A7,$DC,$DC,$43,$32 ; 149E
        .byte   $C8,$43,$86,$EA,$64     ; 14A6
L14AB:
        lda     $4000                   ; 14AB
        beq     L1512                   ; 14AE
        ldx     $96                     ; 14B0
        ldy     $6E                     ; 14B2
        lda     $60                     ; 14B4
        and     #$01                    ; 14B6
        beq     L14E4                   ; 14B8
        lda     $95                     ; 14BA
        beq     L14D1                   ; 14BC
L14BE:
        lda     #$01                    ; 14BE
        sta     $95                     ; 14C0
        dex                             ; 14C2
        bpl     L14E4                   ; 14C3
        cpy     #$99                    ; 14C5
        bcs     L14D1                   ; 14C7
        iny                             ; 14C9
        jsr     L1513                   ; 14CA
        ldx     #$07                    ; 14CD
        bne     L14E4                   ; 14CF
L14D1:
        lda     #$00                    ; 14D1
        sta     $95                     ; 14D3
        inx                             ; 14D5
        cpx     #$08                    ; 14D6
        bne     L14E4                   ; 14D8
        cpy     #$49                    ; 14DA
        beq     L14BE                   ; 14DC
        dey                             ; 14DE
        jsr     L1513                   ; 14DF
        ldx     #$00                    ; 14E2
L14E4:
        ldy     #$00                    ; 14E4
        stx     $96                     ; 14E6
L14E8:
        lda     D1564,x                 ; 14E8
        sta     D3C08,y                 ; 14EB
        lda     D156C,x                 ; 14EE
        sta     D3C10,y                 ; 14F1
        lda     D1574,x                 ; 14F4
        sta     D3C18,y                 ; 14F7
        lda     D157C,x                 ; 14FA
        sta     D3C20,y                 ; 14FD
        lda     D1584,x                 ; 1500
        sta     D3C28,y                 ; 1503
        lda     D158C,x                 ; 1506
        sta     D3C30,y                 ; 1509
        inx                             ; 150C
        iny                             ; 150D
        cpy     #$08                    ; 150E
        bne     L14E8                   ; 1510
L1512:
        rts                             ; 1512
L1513:
        sty     $6E                     ; 1513
        tya                             ; 1515
        asl     a                       ; 1516
        sta     $E4                     ; 1517
        lda     #$BC                    ; 1519
        adc     #$00                    ; 151B
        sta     $E5                     ; 151D
        ldx     #$00                    ; 151F
        ldy     #$07                    ; 1521
        lda     $6E                     ; 1523
        and     #$01                    ; 1525
        beq     L152B                   ; 1527
        ldx     #$18                    ; 1529
L152B:
        lda     ($E4),y                 ; 152B
        sta     $E3                     ; 152D
        dey                             ; 152F
        lda     ($E4),y                 ; 1530
        sta     $E2                     ; 1532
        dey                             ; 1534
        sty     $E7                     ; 1535
        ldy     #$50                    ; 1537
        lda     D159A,x                 ; 1539
        sta     ($E2),y                 ; 153C
        iny                             ; 153E
        lda     D159E,x                 ; 153F
        sta     ($E2),y                 ; 1542
        iny                             ; 1544
        lda     D15A2,x                 ; 1545
        sta     ($E2),y                 ; 1548
        iny                             ; 154A
        lda     D15A6,x                 ; 154B
        sta     ($E2),y                 ; 154E
        iny                             ; 1550
        lda     D15AA,x                 ; 1551
        sta     ($E2),y                 ; 1554
        iny                             ; 1556
        lda     D15AE,x                 ; 1557
        sta     ($E2),y                 ; 155A
        inx                             ; 155C
        ldy     $E7                     ; 155D
        cpy     #$FF                    ; 155F
        bne     L152B                   ; 1561
        rts                             ; 1563
D1564:
        .byte   $00,$00,$00,$00,$00,$00,$00,$40 ; 1564
D156C:
        .byte   $D0,$F5,$BF,$AF,$2B,$0A,$02,$00 ; 156C
D1574:
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 1574
D157C:
        .byte   $00,$41,$55,$FF,$FF,$FF,$AA,$00 ; 157C
D1584:
        .byte   $00,$00,$00,$00,$00,$00,$00,$01 ; 1584
D158C:
        .byte   $07,$5F,$FE,$FA,$E8,$A0,$80,$00 ; 158C
        .byte   $00,$00,$00,$00,$00,$00 ; 1594
D159A:
        .byte   $08,$00,$00,$00         ; 159A
D159E:
        .byte   $07,$82,$81,$00         ; 159E
D15A2:
        .byte   $08,$84,$83,$00         ; 15A2
D15A6:
        .byte   $07,$84,$83,$00         ; 15A6
D15AA:
        .byte   $08,$86,$85,$00         ; 15AA
D15AE:
        .byte   $07,$00,$00,$00,$07,$00,$00,$00 ; 15AE
        .byte   $08,$82,$81,$00,$07,$84,$83,$00 ; 15B6
        .byte   $08,$84,$83,$00,$07,$86,$85,$00 ; 15BE
        .byte   $08,$00,$00,$00         ; 15C6
L15CA:
        lda     $60                     ; 15CA
        and     #$01                    ; 15CC
        bne     L160F                   ; 15CE
        lda     $7B                     ; 15D0
        ora     #$F0                    ; 15D2
        ldx     $9B                     ; 15D4
        bne     L15DA                   ; 15D6
        ora     #$F3                    ; 15D8
L15DA:
        ldx     $D4                     ; 15DA
        beq     L15DF                   ; 15DC
        rts                             ; 15DE
L15DF:
        lsr     a                       ; 15DF
        bcs     L15F5                   ; 15E0
        ldx     $B5                     ; 15E2
        cpx     #$01                    ; 15E4
        beq     L15F5                   ; 15E6
        ldx     $6A                     ; 15E8
        cpx     #$48                    ; 15EA
        bcs     L15F3                   ; 15EC
        inc     $77                     ; 15EE
        jmp     L15F5                   ; 15F0
L15F3:
        dec     $6A                     ; 15F3
L15F5:
        lsr     a                       ; 15F5
        bcs     L1605                   ; 15F6
        ldx     $6A                     ; 15F8
        cpx     #$80                    ; 15FA
        bcc     L1603                   ; 15FC
        inc     $78                     ; 15FE
        jmp     L1605                   ; 1600
L1603:
        inc     $6A                     ; 1603
L1605:
        lsr     a                       ; 1605
        bcs     L160A                   ; 1606
        dec     $66                     ; 1608
L160A:
        lsr     a                       ; 160A
        bcs     L160F                   ; 160B
        inc     $66                     ; 160D
L160F:
        lda     $90                     ; 160F
        sta     $9D                     ; 1611
        lda     $91                     ; 1613
        sta     $9E                     ; 1615
        ldx     #$00                    ; 1617
        ldy     #$13                    ; 1619
        jsr     L1650                   ; 161B
        lda     $6A                     ; 161E
        sta     $6B                     ; 1620
        lda     $A9                     ; 1622
        asl     a                       ; 1624
        tax                             ; 1625
        lda     #$F7                    ; 1626
        ldy     D0D56,x                 ; 1628
        cpy     $90                     ; 162B
        bne     L1631                   ; 162D
        lda     #$39                    ; 162F
L1631:
        ldy     $D0                     ; 1631
        beq     L1637                   ; 1633
        lda     #$4C                    ; 1635
L1637:
        ldy     $D1                     ; 1637
        cpy     #$02                    ; 1639
        beq     L1643                   ; 163B
        cpy     #$00                    ; 163D
        beq     L1643                   ; 163F
        lda     #$26                    ; 1641
L1643:
        ldy     #$13                    ; 1643
        clc                             ; 1645
        ldx     #$01                    ; 1646
        adc     $9D                     ; 1648
        sta     $9D                     ; 164A
        bcc     L1650                   ; 164C
        inc     $9E                     ; 164E
L1650:
        tya                             ; 1650
        clc                             ; 1651
        adc     $6A,x                   ; 1652
        dey                             ; 1654
        cpx     #$03                    ; 1655
        bne     L165C                   ; 1657
        jmp     L1672                   ; 1659
L165C:
        cpx     #$02                    ; 165C
        bne     L1663                   ; 165E
        jmp     L167D                   ; 1660
L1663:
        cpx     #$01                    ; 1663
        bne     L166A                   ; 1665
        jmp     L169C                   ; 1667
L166A:
        cpx     #$00                    ; 166A
        bne     L1671                   ; 166C
        jmp     L16ED                   ; 166E
L1671:
        rts                             ; 1671
L1672:
        tax                             ; 1672
L1673:
        lda     ($9D),y                 ; 1673
        sta     $9F00,x                 ; 1675
        dex                             ; 1678
        dey                             ; 1679
        bpl     L1673                   ; 167A
        rts                             ; 167C
L167D:
        tax                             ; 167D
        lda     $C8                     ; 167E
        beq     L1685                   ; 1680
        jmp     L168F                   ; 1682
L1685:
        lda     ($9D),y                 ; 1685
        sta     $9E00,x                 ; 1687
        dex                             ; 168A
        dey                             ; 168B
        bpl     L1685                   ; 168C
        rts                             ; 168E
L168F:
        lda     ($9D),y                 ; 168F
        and     RANDOM                  ; 1691
        sta     $9E00,x                 ; 1694
        dex                             ; 1697
        dey                             ; 1698
        bpl     L168F                   ; 1699
        rts                             ; 169B
L169C:
        tax                             ; 169C
        lda     $9C                     ; 169D
        bne     L16B2                   ; 169F
        lda     $C7                     ; 16A1
        beq     L16A8                   ; 16A3
        jmp     L16CB                   ; 16A5
L16A8:
        lda     ($9D),y                 ; 16A8
        sta     $9D00,x                 ; 16AA
        dex                             ; 16AD
        dey                             ; 16AE
        bpl     L16A8                   ; 16AF
        rts                             ; 16B1
L16B2:
        lda     $C7                     ; 16B2
        beq     L16B9                   ; 16B4
        jmp     L16D8                   ; 16B6
L16B9:
        lda     ($9D),y                 ; 16B9
        sty     $E6                     ; 16BB
        tay                             ; 16BD
        lda     D17D9,y                 ; 16BE
        sta     $9D00,x                 ; 16C1
        ldy     $E6                     ; 16C4
        dex                             ; 16C6
        dey                             ; 16C7
        bpl     L16B9                   ; 16C8
        rts                             ; 16CA
L16CB:
        lda     ($9D),y                 ; 16CB
        and     RANDOM                  ; 16CD
        sta     $9D00,x                 ; 16D0
        dex                             ; 16D3
        dey                             ; 16D4
        bpl     L16CB                   ; 16D5
        rts                             ; 16D7
L16D8:
        lda     ($9D),y                 ; 16D8
        sty     $E6                     ; 16DA
        tay                             ; 16DC
        lda     D17D9,y                 ; 16DD
        and     RANDOM                  ; 16E0
        sta     $9D00,x                 ; 16E3
        ldy     $E6                     ; 16E6
        dex                             ; 16E8
        dey                             ; 16E9
        bpl     L16D8                   ; 16EA
        rts                             ; 16EC
L16ED:
        tax                             ; 16ED
        lda     $9C                     ; 16EE
        bne     L1703                   ; 16F0
        lda     $C7                     ; 16F2
        beq     L16F9                   ; 16F4
        jmp     L171C                   ; 16F6
L16F9:
        lda     ($9D),y                 ; 16F9
        sta     $9C00,x                 ; 16FB
        dex                             ; 16FE
        dey                             ; 16FF
        bpl     L16F9                   ; 1700
        rts                             ; 1702
L1703:
        lda     $C7                     ; 1703
        beq     L170A                   ; 1705
        jmp     L1729                   ; 1707
L170A:
        lda     ($9D),y                 ; 170A
        sty     $E6                     ; 170C
        tay                             ; 170E
        lda     D17D9,y                 ; 170F
        sta     $9C00,x                 ; 1712
        ldy     $E6                     ; 1715
        dex                             ; 1717
        dey                             ; 1718
        bpl     L170A                   ; 1719
        rts                             ; 171B
L171C:
        lda     ($9D),y                 ; 171C
        and     RANDOM                  ; 171E
        sta     $9C00,x                 ; 1721
        dex                             ; 1724
        dey                             ; 1725
        bpl     L171C                   ; 1726
        rts                             ; 1728
L1729:
        lda     ($9D),y                 ; 1729
        sty     $E6                     ; 172B
        tay                             ; 172D
        lda     D17D9,y                 ; 172E
        and     RANDOM                  ; 1731
        sta     $9C00,x                 ; 1734
        ldy     $E6                     ; 1737
        dex                             ; 1739
        dey                             ; 173A
        bpl     L1729                   ; 173B
        rts                             ; 173D
L173E:
        lda     $A3,x                   ; 173E
        sta     HPOSM0,x                ; 1740
        lda     $9F,x                   ; 1743
        sta     $E6                     ; 1745
        tya                             ; 1747
        clc                             ; 1748
        adc     $E6                     ; 1749
        sty     $E6                     ; 174B
        tay                             ; 174D
        dey                             ; 174E
L174F:
        lda     $9B00,y                 ; 174F
        and     D1774,x                 ; 1752
        sty     $E7                     ; 1755
        ldy     $E6                     ; 1757
        pha                             ; 1759
        stx     $E8                     ; 175A
        lda     ($E2),y                 ; 175C
L175E:
        asl     a                       ; 175E
        asl     a                       ; 175F
        dec     $E8                     ; 1760
        bne     L175E                   ; 1762
        sta     $E8                     ; 1764
        pla                             ; 1766
        ora     $E8                     ; 1767
        ldy     $E7                     ; 1769
        sta     $9B00,y                 ; 176B
        dey                             ; 176E
        dec     $E6                     ; 176F
        bpl     L174F                   ; 1771
        rts                             ; 1773
D1774:
        .byte   $FC,$F3,$CF,$3F         ; 1774
L1778:
        lda     $A6                     ; 1778
        beq     L1785                   ; 177A
        inc     $A2                     ; 177C
        ldy     #$06                    ; 177E
        ldx     #$03                    ; 1780
        jsr     L1793                   ; 1782
L1785:
        lda     $A5                     ; 1785
        beq     L1792                   ; 1787
        inc     $A1                     ; 1789
        ldy     #$06                    ; 178B
        ldx     #$02                    ; 178D
        jsr     L1793                   ; 178F
L1792:
        rts                             ; 1792
L1793:
        lda     $60                     ; 1793
        and     #$01                    ; 1795
        bne     L17A1                   ; 1797
        lda     #<D17D3                 ; 1799
        sta     $E2                     ; 179B
        lda     #$17                    ; 179D
        bne     L17A7                   ; 179F
L17A1:
        lda     #<D17CD                 ; 17A1
        sta     $E2                     ; 17A3
        lda     #>D17CD                 ; 17A5
L17A7:
        sta     $E3                     ; 17A7
        jsr     L173E                   ; 17A9
        lda     $9F,x                   ; 17AC
        cmp     #$D0                    ; 17AE
        bcs     L17B7                   ; 17B0
        lda     $76                     ; 17B2
        bne     L17B7                   ; 17B4
        rts                             ; 17B6
L17B7:
        lda     #$00                    ; 17B7
        sta     $A3,x                   ; 17B9
        ldy     #$06                    ; 17BB
        lda     #<D0B02                 ; 17BD
        sta     $E2                     ; 17BF
        lda     #>D0B02                 ; 17C1
        sta     $E3                     ; 17C3
        jsr     L173E                   ; 17C5
        lda     #$01                    ; 17C8
        sta     $E1                     ; 17CA
        rts                             ; 17CC
D17CD:
        .byte   $00,$00,$01,$02,$00,$00 ; 17CD
D17D3:
        .byte   $00,$00,$02,$01,$00,$00 ; 17D3
D17D9:
        .byte   $00,$80,$40,$C0,$20,$A0,$60,$E0 ; 17D9
        .byte   $10,$90,$50,$D0,$30,$B0,$70,$F0 ; 17E1
        .byte   $08,$88,$48,$C8,$28,$A8,$68,$E8 ; 17E9
        .byte   $18,$98,$58,$D8,$38,$B8,$78,$F8 ; 17F1
        .byte   $04,$84,$44,$C4,$24,$A4,$64,$E4 ; 17F9
D1801:
        .byte   $14,$94,$54,$D4,$34,$B4,$74,$F4 ; 1801
        .byte   $0C,$8C,$4C,$CC,$2C,$AC,$6C,$EC ; 1809
        .byte   $1C,$9C,$5C,$DC,$3C,$BC,$7C,$FC ; 1811
        .byte   $02,$82,$42,$C2,$22,$A2,$62,$E2 ; 1819
        .byte   $12,$92,$52,$D2,$32,$B2,$72,$F2 ; 1821
        .byte   $0A,$8A,$4A,$CA,$2A,$AA,$6A,$EA ; 1829
        .byte   $1A,$9A,$5A,$DA,$3A,$BA,$7A,$FA ; 1831
        .byte   $06,$86,$46,$C6,$26,$A6,$66,$E6 ; 1839
        .byte   $16,$96,$56,$D6,$36,$B6,$76,$F6 ; 1841
        .byte   $0E,$8E,$4E,$CE,$2E,$AE,$6E,$EE ; 1849
        .byte   $1E,$9E,$5E,$DE,$3E,$BE,$7E,$FE ; 1851
        .byte   $01,$81,$41,$C1,$21,$A1,$61,$E1 ; 1859
        .byte   $11,$91,$51,$D1,$31,$B1,$71,$F1 ; 1861
        .byte   $09,$89,$49,$C9,$29,$A9,$69,$E9 ; 1869
        .byte   $19,$99,$59,$D9,$39,$B9,$79,$F9 ; 1871
        .byte   $05,$85,$45,$C5,$25,$A5,$65,$E5 ; 1879
        .byte   $15,$95,$55,$D5,$35,$B5,$75,$F5 ; 1881
        .byte   $0D,$8D,$4D,$CD,$2D,$AD,$6D,$ED ; 1889
        .byte   $1D,$9D,$5D,$DD,$3D,$BD,$7D,$FD ; 1891
        .byte   $03,$83,$43,$C3,$23,$A3,$63,$E3 ; 1899
        .byte   $13,$93,$53,$D3,$33,$B3,$73,$F3 ; 18A1
        .byte   $0B,$8B,$4B,$CB,$2B,$AB,$6B,$EB ; 18A9
        .byte   $1B,$9B,$5B,$DB,$3B,$BB,$7B,$FB ; 18B1
        .byte   $07,$87,$47,$C7,$27,$A7,$67,$E7 ; 18B9
        .byte   $17,$97,$57,$D7,$37,$B7,$77,$F7 ; 18C1
        .byte   $0F,$8F,$4F,$CF,$2F,$AF,$6F,$EF ; 18C9
        .byte   $1F,$9F,$5F,$DF,$3F,$BF,$7F,$FF ; 18D1
L18D9:
        lda     $D4                     ; 18D9
        bne     L18E1                   ; 18DB
        lda     $86                     ; 18DD
        beq     L18E2                   ; 18DF
L18E1:
        rts                             ; 18E1
L18E2:
        inc     $A8                     ; 18E2
        lda     $A8                     ; 18E4
        ldx     $D0                     ; 18E6
        bne     L18FB                   ; 18E8
        ldx     $D1                     ; 18EA
        cpx     #$02                    ; 18EC
        beq     L18F4                   ; 18EE
        cpx     #$00                    ; 18F0
        bne     L1902                   ; 18F2
L18F4:
        cmp     #$04                    ; 18F4
        bcs     L1909                   ; 18F6
        jmp     L199D                   ; 18F8
L18FB:
        cmp     #$01                    ; 18FB
        beq     L1909                   ; 18FD
        jmp     L199D                   ; 18FF
L1902:
        cmp     #$07                    ; 1902
        beq     L1909                   ; 1904
        jmp     L199D                   ; 1906
L1909:
        lda     #$00                    ; 1909
        sta     $A8                     ; 190B
        lda     $D0                     ; 190D
        bne     L192D                   ; 190F
        lda     $D1                     ; 1911
        cmp     #$02                    ; 1913
        beq     L191B                   ; 1915
        cmp     #$00                    ; 1917
        bne     L192D                   ; 1919
L191B:
        lda     $7B                     ; 191B
        ora     #$F0                    ; 191D
        ldx     $9B                     ; 191F
        bne     L1925                   ; 1921
        ora     #$F3                    ; 1923
L1925:
        eor     #$FF                    ; 1925
        bne     L192D                   ; 1927
        lda     #$FF                    ; 1929
        sta     $A9                     ; 192B
L192D:
        inc     $A9                     ; 192D
        lda     $A9                     ; 192F
        ldx     $9B                     ; 1931
        bne     L1959                   ; 1933
        ldx     $D0                     ; 1935
        bne     L196F                   ; 1937
        ldx     $D1                     ; 1939
        cpx     #$02                    ; 193B
        beq     L1943                   ; 193D
        cpx     #$00                    ; 193F
        bne     L1986                   ; 1941
L1943:
        cmp     #$0C                    ; 1943
        bne     L194B                   ; 1945
        lda     #$00                    ; 1947
        sta     $A9                     ; 1949
L194B:
        asl     a                       ; 194B
        tax                             ; 194C
        lda     D0B50,x                 ; 194D
        sta     $90                     ; 1950
        lda     D0B50+1,x               ; 1952
        sta     $91                     ; 1955
        bne     L199D                   ; 1957
L1959:
        cmp     #$04                    ; 1959
        bcc     L1961                   ; 195B
        lda     #$00                    ; 195D
        sta     $A9                     ; 195F
L1961:
        asl     a                       ; 1961
        tax                             ; 1962
        lda     D0D56,x                 ; 1963
        sta     $90                     ; 1966
        lda     D0D56+1,x               ; 1968
        sta     $91                     ; 196B
        bne     L199D                   ; 196D
L196F:
        cmp     #$04                    ; 196F
        bcc     L1977                   ; 1971
        lda     #$00                    ; 1973
        sta     $A9                     ; 1975
L1977:
        asl     a                       ; 1977
        tax                             ; 1978
        lda     D0DD0,x                 ; 1979
        sta     $90                     ; 197C
        lda     D0DD0+1,x               ; 197E
        sta     $91                     ; 1981
        jmp     L160F                   ; 1983
L1986:
        cmp     #$02                    ; 1986
        bcc     L198E                   ; 1988
        lda     #$00                    ; 198A
        sta     $A9                     ; 198C
L198E:
        asl     a                       ; 198E
        tax                             ; 198F
        lda     D0E70,x                 ; 1990
        sta     $90                     ; 1993
        lda     D0E70+1,x               ; 1995
        sta     $91                     ; 1998
        jmp     L160F                   ; 199A
L199D:
        lda     $97                     ; 199D
        bne     L19F9                   ; 199F
        lda     $D0                     ; 19A1
        bne     L19F9                   ; 19A3
        lda     $D1                     ; 19A5
        cmp     #$02                    ; 19A7
        beq     L19AF                   ; 19A9
        cmp     #$00                    ; 19AB
        bne     L19F9                   ; 19AD
L19AF:
        lda     $7B                     ; 19AF
        lsr     a                       ; 19B1
        lsr     a                       ; 19B2
        lsr     a                       ; 19B3
        bcs     L19BA                   ; 19B4
        ldx     #$01                    ; 19B6
        stx     $9C                     ; 19B8
L19BA:
        lsr     a                       ; 19BA
        bcs     L19C1                   ; 19BB
        ldx     #$00                    ; 19BD
        stx     $9C                     ; 19BF
L19C1:
        lda     $9B                     ; 19C1
        bne     L19FA                   ; 19C3
        lda     $AF                     ; 19C5
        bne     L19D4                   ; 19C7
        lda     $B0                     ; 19C9
        beq     L19D4                   ; 19CB
        lda     $B1                     ; 19CD
        bne     L19D4                   ; 19CF
        jsr     L15CA                   ; 19D1
L19D4:
        lda     $AF                     ; 19D4
        beq     L19DF                   ; 19D6
        lda     $B0                     ; 19D8
        beq     L19DF                   ; 19DA
        jmp     L1A05                   ; 19DC
L19DF:
        lda     $B0                     ; 19DF
        bne     L19E6                   ; 19E1
        jmp     L19FE                   ; 19E3
L19E6:
        ldx     #$00                    ; 19E6
        lda     $AE                     ; 19E8
        cmp     #$36                    ; 19EA
        bcs     L19F4                   ; 19EC
        cmp     #$32                    ; 19EE
        bcc     L19F4                   ; 19F0
        ldx     #$FB                    ; 19F2
L19F4:
        stx     $B7                     ; 19F4
        jsr     L160F                   ; 19F6
L19F9:
        rts                             ; 19F9
L19FA:
        jsr     L15CA                   ; 19FA
        rts                             ; 19FD
L19FE:
        inc     $B7                     ; 19FE
        lda     #$FD                    ; 1A00
        jmp     L15DA                   ; 1A02
L1A05:
        lda     #$FE                    ; 1A05
        jmp     L15DA                   ; 1A07
L1A0A:
        lda     $97                     ; 1A0A
        bne     L1A62                   ; 1A0C
        lda     $D0                     ; 1A0E
        bne     L1A62                   ; 1A10
        lda     $D4                     ; 1A12
        bne     L1A62                   ; 1A14
        lda     $86                     ; 1A16
        bne     L1A62                   ; 1A18
        lda     $DF                     ; 1A1A
        bne     L1A62                   ; 1A1C
        lda     $D1                     ; 1A1E
        cmp     #$02                    ; 1A20
        beq     L1A28                   ; 1A22
        cmp     #$00                    ; 1A24
        bne     L1A62                   ; 1A26
L1A28:
        ldx     #$00                    ; 1A28
        lda     $7C                     ; 1A2A
        bne     L1A60                   ; 1A2C
        lda     $99                     ; 1A2E
        cmp     #$02                    ; 1A30
        beq     L1A62                   ; 1A32
        lda     $9B                     ; 1A34
        bne     L1A44                   ; 1A36
        lda     $99                     ; 1A38
        bne     L1A62                   ; 1A3A
        lda     $B0                     ; 1A3C
        beq     L1A62                   ; 1A3E
        lda     $B1                     ; 1A40
        bne     L1A62                   ; 1A42
L1A44:
        lda     $7B                     ; 1A44
        and     #$0C                    ; 1A46
        lsr     a                       ; 1A48
        lsr     a                       ; 1A49
        sta     $98                     ; 1A4A
        cmp     #$03                    ; 1A4C
        bne     L1A54                   ; 1A4E
        lda     $9B                     ; 1A50
        bne     L1A5E                   ; 1A52
L1A54:
        lda     #$0B                    ; 1A54
        sta     $97                     ; 1A56
        ldx     #$02                    ; 1A58
        lda     $9B                     ; 1A5A
        bne     L1A60                   ; 1A5C
L1A5E:
        ldx     #$01                    ; 1A5E
L1A60:
        stx     $99                     ; 1A60
L1A62:
        rts                             ; 1A62
L1A63:
        lda     $D4                     ; 1A63
        beq     L1A68                   ; 1A65
        rts                             ; 1A67
L1A68:
        ldx     $6A                     ; 1A68
        inx                             ; 1A6A
        txa                             ; 1A6B
        ldy     $66                     ; 1A6C
        jsr     L1BA3                   ; 1A6E
        pha                             ; 1A71
        lda     $AD                     ; 1A72
        and     #$7F                    ; 1A74
        tay                             ; 1A76
        pla                             ; 1A77
        cpy     #$66                    ; 1A78
        beq     L1A9C                   ; 1A7A
        cpy     #$74                    ; 1A7C
        beq     L1A9C                   ; 1A7E
        cpy     #$09                    ; 1A80
        beq     L1A9C                   ; 1A82
        cpy     #$0A                    ; 1A84
        beq     L1A9C                   ; 1A86
        cpy     #$7F                    ; 1A88
        beq     L1A9C                   ; 1A8A
        cpy     #$50                    ; 1A8C
        beq     L1A9C                   ; 1A8E
        cpy     #$51                    ; 1A90
        beq     L1A9C                   ; 1A92
        cpy     #$52                    ; 1A94
        beq     L1A9C                   ; 1A96
        cpy     #$54                    ; 1A98
        bne     L1A9E                   ; 1A9A
L1A9C:
        lda     #$00                    ; 1A9C
L1A9E:
        sty     $AE                     ; 1A9E
        sta     $B0                     ; 1AA0
        lda     $6A                     ; 1AA2
        sec                             ; 1AA4
        sbc     #$05                    ; 1AA5
        ldy     $66                     ; 1AA7
        ldx     $9C                     ; 1AA9
        bne     L1AB2                   ; 1AAB
        iny                             ; 1AAD
        iny                             ; 1AAE
        iny                             ; 1AAF
        bne     L1AB5                   ; 1AB0
L1AB2:
        dey                             ; 1AB2
        dey                             ; 1AB3
        dey                             ; 1AB4
L1AB5:
        jsr     L1BA3                   ; 1AB5
        jsr     L1B16                   ; 1AB8
        ldx     $BA                     ; 1ABB
        beq     L1AC1                   ; 1ABD
        lda     #$00                    ; 1ABF
L1AC1:
        sta     $B1                     ; 1AC1
        lda     $AB                     ; 1AC3
        sta     $B2                     ; 1AC5
        lda     $AC                     ; 1AC7
        sta     $B3                     ; 1AC9
        lda     $AD                     ; 1ACB
        sta     $B4                     ; 1ACD
        lda     $6A                     ; 1ACF
        sec                             ; 1AD1
        sbc     #$0B                    ; 1AD2
        ldy     $66                     ; 1AD4
        jsr     L1BA3                   ; 1AD6
        sta     $B5                     ; 1AD9
        lda     $AD                     ; 1ADB
        sta     $B6                     ; 1ADD
        lda     $6A                     ; 1ADF
        ldy     $66                     ; 1AE1
        jsr     L1BA3                   ; 1AE3
        pha                             ; 1AE6
        lda     $AD                     ; 1AE7
        and     #$7F                    ; 1AE9
        tay                             ; 1AEB
        pla                             ; 1AEC
        cpy     #$66                    ; 1AED
        beq     L1B11                   ; 1AEF
        cpy     #$74                    ; 1AF1
        beq     L1B11                   ; 1AF3
        cpy     #$09                    ; 1AF5
        beq     L1B11                   ; 1AF7
        cpy     #$0A                    ; 1AF9
        beq     L1B11                   ; 1AFB
        cpy     #$7F                    ; 1AFD
        beq     L1B11                   ; 1AFF
        cpy     #$50                    ; 1B01
        beq     L1B11                   ; 1B03
        cpy     #$51                    ; 1B05
        beq     L1B11                   ; 1B07
        cpy     #$52                    ; 1B09
        beq     L1B11                   ; 1B0B
        cpy     #$54                    ; 1B0D
        bne     L1B13                   ; 1B0F
L1B11:
        lda     #$00                    ; 1B11
L1B13:
        sta     $AF                     ; 1B13
        rts                             ; 1B15
L1B16:
        pha                             ; 1B16
        lda     $AD                     ; 1B17
        and     #$7F                    ; 1B19
        tax                             ; 1B1B
        pla                             ; 1B1C
        cpx     #$56                    ; 1B1D
        beq     L1B8D                   ; 1B1F
        cpx     #$68                    ; 1B21
        beq     L1B8D                   ; 1B23
        cpx     #$7F                    ; 1B25
        beq     L1B8D                   ; 1B27
        cpx     #$57                    ; 1B29
        beq     L1B8D                   ; 1B2B
        cpx     #$74                    ; 1B2D
        beq     L1B8D                   ; 1B2F
        cpx     #$7B                    ; 1B31
        beq     L1B8D                   ; 1B33
        cpx     #$7C                    ; 1B35
        beq     L1B8D                   ; 1B37
        cpx     #$7D                    ; 1B39
        beq     L1B8D                   ; 1B3B
        cpx     #$7E                    ; 1B3D
        beq     L1B8D                   ; 1B3F
        cpx     #$65                    ; 1B41
        beq     L1B8D                   ; 1B43
        cpx     #$6B                    ; 1B45
        beq     L1B8D                   ; 1B47
        cpx     #$26                    ; 1B49
        beq     L1B8D                   ; 1B4B
        cpx     #$60                    ; 1B4D
        beq     L1B8D                   ; 1B4F
        cpx     #$67                    ; 1B51
        beq     L1B8D                   ; 1B53
        cpx     #$69                    ; 1B55
        beq     L1B8D                   ; 1B57
        cpx     #$75                    ; 1B59
        beq     L1B8D                   ; 1B5B
        cpx     #$66                    ; 1B5D
        beq     L1B8D                   ; 1B5F
        cpx     #$5F                    ; 1B61
        beq     L1B8D                   ; 1B63
        cpx     #$DC                    ; 1B65
        beq     L1B8D                   ; 1B67
        cpx     #$5B                    ; 1B69
        beq     L1B8D                   ; 1B6B
        cpx     #$55                    ; 1B6D
        beq     L1B8D                   ; 1B6F
        cpx     #$0C                    ; 1B71
        beq     L1B8D                   ; 1B73
        cpx     #$2F                    ; 1B75
        beq     L1B8D                   ; 1B77
        cpx     #$30                    ; 1B79
        beq     L1B8D                   ; 1B7B
        cpx     #$50                    ; 1B7D
        beq     L1B8D                   ; 1B7F
        cpx     #$51                    ; 1B81
        beq     L1B8D                   ; 1B83
        cpx     #$52                    ; 1B85
        beq     L1B8D                   ; 1B87
        cpx     #$54                    ; 1B89
        bne     L1B90                   ; 1B8B
L1B8D:
        lda     #$00                    ; 1B8D
        rts                             ; 1B8F
L1B90:
        ldx     $AD                     ; 1B90
        cpx     #$6A                    ; 1B92
        bne     L1B9A                   ; 1B94
        ldy     $CE                     ; 1B96
        bne     L1B8D                   ; 1B98
L1B9A:
        cpx     #$EA                    ; 1B9A
        bne     L1BA2                   ; 1B9C
        ldx     $CF                     ; 1B9E
        bne     L1B8D                   ; 1BA0
L1BA2:
        rts                             ; 1BA2
L1BA3:
        clc                             ; 1BA3
        adc     $75                     ; 1BA4
        clc                             ; 1BA6
        adc     #$08                    ; 1BA7
        sta     $AA                     ; 1BA9
        lda     #$00                    ; 1BAB
        sta     $E7                     ; 1BAD
        sta     $E8                     ; 1BAF
        lsr     $AA                     ; 1BB1
        ror     a                       ; 1BB3
        lsr     $AA                     ; 1BB4
        ror     a                       ; 1BB6
        lsr     $AA                     ; 1BB7
        rol     a                       ; 1BB9
        rol     a                       ; 1BBA
        rol     a                       ; 1BBB
        pha                             ; 1BBC
        lda     $AA                     ; 1BBD
        asl     a                       ; 1BBF
        adc     $AA                     ; 1BC0
        clc                             ; 1BC2
        adc     #$01                    ; 1BC3
        tax                             ; 1BC5
        lda     DL_Game,x               ; 1BC6
        sta     $E2                     ; 1BC9
        lda     DL_Game+1,x             ; 1BCB
        sta     $E3                     ; 1BCE
        tya                             ; 1BD0
        sec                             ; 1BD1
        sbc     $79                     ; 1BD2
        sec                             ; 1BD4
        sbc     #$1C                    ; 1BD5
        lsr     a                       ; 1BD7
        ror     $E7                     ; 1BD8
        lsr     a                       ; 1BDA
        rol     $E7                     ; 1BDB
        rol     $E7                     ; 1BDD
        clc                             ; 1BDF
        adc     $E2                     ; 1BE0
        bcc     L1BE6                   ; 1BE2
        inc     $E3                     ; 1BE4
L1BE6:
        sta     $E2                     ; 1BE6
        sta     $AB                     ; 1BE8
        lda     $E3                     ; 1BEA
        sta     $AC                     ; 1BEC
        ldy     #$00                    ; 1BEE
        lda     ($E2),y                 ; 1BF0
        sta     $AD                     ; 1BF2
        jsr     L1C18                   ; 1BF4
        pla                             ; 1BF7
        tay                             ; 1BF8
        lda     ($E2),y                 ; 1BF9
        ldy     $E7                     ; 1BFB
        and     D1C14,y                 ; 1BFD
        ldx     #$04                    ; 1C00
L1C02:
        tay                             ; 1C02
        lsr     a                       ; 1C03
        bcs     L1C0C                   ; 1C04
        lsr     a                       ; 1C06
        bcs     L1C0C                   ; 1C07
        dex                             ; 1C09
        bne     L1C02                   ; 1C0A
L1C0C:
        tya                             ; 1C0C
        cmp     #$02                    ; 1C0D
        bne     L1C13                   ; 1C0F
        lda     #$00                    ; 1C11
L1C13:
        rts                             ; 1C13
D1C14:
        .byte   $C0,$30,$0C,$03         ; 1C14
L1C18:
        ldx     #$00                    ; 1C18
        stx     $E3                     ; 1C1A
        asl     a                       ; 1C1C
        asl     a                       ; 1C1D
        rol     $E3                     ; 1C1E
        asl     a                       ; 1C20
        rol     $E3                     ; 1C21
        sta     $E2                     ; 1C23
        lda     $E3                     ; 1C25
        clc                             ; 1C27
        adc     #$3C                    ; 1C28
        sta     $E3                     ; 1C2A
        rts                             ; 1C2C
D1C2D:
        .byte   $00,$00,$00,$00         ; 1C2D
D1C31:
        .byte   $00,$00,$00,$00         ; 1C31
D1C35:
        .byte   $00,$00,$00,$00         ; 1C35
D1C39:
        .byte   $00,$00,$00,$00         ; 1C39
D1C3D:
        .byte   $00,$00,$00,$00         ; 1C3D
L1C41:
        lda     #$00                    ; 1C41
        sta     AUDCTL                  ; 1C43
        lda     #$03                    ; 1C46
        sta     SKCTL                   ; 1C48
        sta     $0232                   ; 1C4B
        ldx     #$03                    ; 1C4E
L1C50:
        lda     D1C2D,x                 ; 1C50
        cmp     $D9,x                   ; 1C53
        bcs     L1C6A                   ; 1C55
        lda     $D9,x                   ; 1C57
L1C59:
        sta     D1C2D,x                 ; 1C59
        lda     #$00                    ; 1C5C
        sta     D1C31,x                 ; 1C5E
        sta     D1C35,x                 ; 1C61
        sta     D1C39,x                 ; 1C64
        sta     D1C3D,x                 ; 1C67
L1C6A:
        lda     D1C2D,x                 ; 1C6A
        sta     $D9,x                   ; 1C6D
        dex                             ; 1C6F
        bmi     L1C7F                   ; 1C70
        cpx     #$02                    ; 1C72
        beq     L1C50                   ; 1C74
        lda     $D9,x                   ; 1C76
        cmp     D1C2D,x                 ; 1C78
        bne     L1C59                   ; 1C7B
        beq     L1C6A                   ; 1C7D
L1C7F:
        lda     #$03                    ; 1C7F
        sta     $DD                     ; 1C81
L1C83:
        ldx     $DD                     ; 1C83
        lda     D1C39,x                 ; 1C85
        bne     L1CB7                   ; 1C88
        lda     D1C2D,x                 ; 1C8A
        asl     a                       ; 1C8D
        tay                             ; 1C8E
        lda     D1D22,y                 ; 1C8F
        sta     $E2                     ; 1C92
        lda     D1D22+1,y               ; 1C94
        sta     $E3                     ; 1C97
        ldy     D1C31,x                 ; 1C99
        lda     ($E2),y                 ; 1C9C
        sta     $E6                     ; 1C9E
        cmp     #$FF                    ; 1CA0
        beq     L1CF4                   ; 1CA2
        iny                             ; 1CA4
        lda     ($E2),y                 ; 1CA5
        sta     D1C39,x                 ; 1CA7
        iny                             ; 1CAA
        tya                             ; 1CAB
        sta     D1C31,x                 ; 1CAC
        txa                             ; 1CAF
        asl     a                       ; 1CB0
        tax                             ; 1CB1
        lda     $E6                     ; 1CB2
        sta     AUDF1,x                 ; 1CB4
L1CB7:
        ldx     $DD                     ; 1CB7
        dec     D1C39,x                 ; 1CB9
        lda     D1C3D,x                 ; 1CBC
        bne     L1CEA                   ; 1CBF
        lda     D1C2D,x                 ; 1CC1
        asl     a                       ; 1CC4
        tay                             ; 1CC5
        lda     D1D60,y                 ; 1CC6
        sta     $E2                     ; 1CC9
        lda     D1D60+1,y               ; 1CCB
        sta     $E3                     ; 1CCE
        ldy     D1C35,x                 ; 1CD0
        lda     ($E2),y                 ; 1CD3
        sta     $E6                     ; 1CD5
        iny                             ; 1CD7
        lda     ($E2),y                 ; 1CD8
        sta     D1C3D,x                 ; 1CDA
        iny                             ; 1CDD
        tya                             ; 1CDE
        sta     D1C35,x                 ; 1CDF
        txa                             ; 1CE2
        asl     a                       ; 1CE3
        tax                             ; 1CE4
        lda     $E6                     ; 1CE5
        sta     AUDC1,x                 ; 1CE7
L1CEA:
        ldx     $DD                     ; 1CEA
        dec     D1C3D,x                 ; 1CEC
        dec     $DD                     ; 1CEF
        bpl     L1C83                   ; 1CF1
        rts                             ; 1CF3
L1CF4:
        lda     #$00                    ; 1CF4
        ldx     $DD                     ; 1CF6
        cpx     #$02                    ; 1CF8
        bcc     L1D11                   ; 1CFA
        beq     L1D06                   ; 1CFC
        ldy     $83                     ; 1CFE
        beq     L1D0C                   ; 1D00
        lda     #$13                    ; 1D02
        bne     L1D0C                   ; 1D04
L1D06:
        ldy     $8A                     ; 1D06
        beq     L1D0C                   ; 1D08
        lda     #$0C                    ; 1D0A
L1D0C:
        sta     D1C2D,x                 ; 1D0C
        sta     $D9,x                   ; 1D0F
L1D11:
        lda     #$00                    ; 1D11
        sta     D1C31,x                 ; 1D13
        sta     D1C35,x                 ; 1D16
        sta     D1C39,x                 ; 1D19
        sta     D1C39,x                 ; 1D1C
        jmp     L1C83                   ; 1D1F
D1D22:
        .word   D1D9E,D1F4B,D1F54,D1F25 ; 1D22
        .word   D1F2E,D1F16,D204A,D204A ; 1D2A
        .word   D204A,D204A,D2156,D1D9E ; 1D32
        .word   D2059,D1F95,D1F74,D1F65 ; 1D3A
        .word   D2186,D219B,D1ECD,D1DE5 ; 1D42
        .word   D20F7,D2088,D1E5A,D1DA3 ; 1D4A
        .word   D215D,D1DC4,D2051,D2051 ; 1D52
        .word   D2051,D2051,D2051       ; 1D5A
D1D60:
        .word   D1DA1,D1F50,D1F63,D1F28 ; 1D60
        .word   D1F3D,D1F23,D204D,D204E ; 1D68
        .word   D204F,D2050,D2159,D1DA1 ; 1D70
        .word   D2084,D2048,D1F93,D1F72 ; 1D78
        .word   D218B,D21B4,D1EEA,D1E06 ; 1D80
        .word   D210E,D20E9,D1ECB,D1DC7 ; 1D88
        .word   D2162,D1DD1,D2054,D2055 ; 1D90
        .word   D2056,D2057,D2058       ; 1D98
D1D9E:
        .byte   $00,$01,$FF             ; 1D9E
D1DA1:
        .byte   $00,$01                 ; 1DA1
D1DA3:
        .byte   $16,$01,$1A,$01,$1C,$01,$23,$01 ; 1DA3
        .byte   $26,$01,$2B,$01,$2E,$01,$31,$01 ; 1DAB
        .byte   $35,$01,$38,$01,$3F,$01,$43,$01 ; 1DB3
        .byte   $47,$01,$44,$01,$42,$01,$00,$02 ; 1DBB
        .byte   $FF                     ; 1DC3
D1DC4:
        .byte   $00,$8A,$FF             ; 1DC4
D1DC7:
        .byte   $0E,$01,$0F,$01,$0E,$03,$0A,$05 ; 1DC7
        .byte   $06,$05                 ; 1DCF
D1DD1:
        .byte   $01,$11,$0D,$08,$0B,$11,$09,$0D ; 1DD1
        .byte   $07,$0D,$05,$0A,$04,$0A,$03,$10 ; 1DD9
        .byte   $02,$10,$01,$10         ; 1DE1
D1DE5:
        .byte   $16,$01,$14,$02,$17,$01,$14,$01 ; 1DE5
        .byte   $16,$01,$17,$01,$15,$01,$16,$03 ; 1DED
        .byte   $17,$03,$15,$01,$16,$01,$15,$05 ; 1DF5
        .byte   $00,$14,$14,$01,$16,$14,$15,$01 ; 1DFD
        .byte   $FF                     ; 1E05
D1E06:
        .byte   $A4,$01,$A2,$01,$A2,$01,$A2,$01 ; 1E06
        .byte   $A2,$01,$A2,$01,$A4,$01,$A6,$01 ; 1E0E
        .byte   $A4,$01,$A2,$01,$A2,$01,$A2,$01 ; 1E16
        .byte   $A4,$01,$A6,$01,$A8,$01,$A6,$01 ; 1E1E
        .byte   $A4,$01,$A2,$01,$A2,$02,$A0,$01 ; 1E26
        .byte   $00,$14,$A4,$01,$A2,$01,$A2,$01 ; 1E2E
        .byte   $A2,$01,$A2,$01,$A2,$01,$A4,$01 ; 1E36
        .byte   $A2,$01,$A2,$01,$A2,$01,$A2,$01 ; 1E3E
        .byte   $A2,$01,$A4,$01,$A6,$01,$A8,$01 ; 1E46
        .byte   $A6,$01,$A4,$01,$A2,$01,$A2,$02 ; 1E4E
        .byte   $A2,$01,$A2,$01         ; 1E56
D1E5A:
        .byte   $01,$01,$05,$01,$08,$01,$0B,$01 ; 1E5A
        .byte   $05,$01,$0C,$01,$10,$01,$05,$01 ; 1E62
        .byte   $02,$01,$08,$01,$03,$01,$02,$01 ; 1E6A
        .byte   $05,$01,$08,$01,$03,$01,$0B,$01 ; 1E72
        .byte   $09,$01,$06,$01,$05,$01,$03,$01 ; 1E7A
        .byte   $06,$01,$0E,$01,$0B,$01,$09,$01 ; 1E82
        .byte   $09,$01,$03,$01,$06,$01,$05,$01 ; 1E8A
        .byte   $0F,$01,$0C,$01,$08,$01,$0B,$01 ; 1E92
        .byte   $05,$01,$08,$01,$0D,$01,$11,$01 ; 1E9A
        .byte   $0D,$01,$03,$01,$0C,$01,$0D,$01 ; 1EA2
        .byte   $05,$01,$02,$01,$06,$01,$01,$01 ; 1EAA
        .byte   $03,$01,$0B,$01,$13,$01,$03,$01 ; 1EB2
        .byte   $02,$01,$11,$01,$08,$01,$06,$01 ; 1EBA
        .byte   $0E,$01,$06,$01,$09,$01,$4A,$01 ; 1EC2
        .byte   $FF                     ; 1ECA
D1ECB:
        .byte   $A6,$38                 ; 1ECB
D1ECD:
        .byte   $01,$70,$00,$0B,$02,$03,$04,$04 ; 1ECD
        .byte   $11,$04,$23,$06,$31,$04,$3E,$1B ; 1ED5
        .byte   $DF,$08,$9B,$10,$B2,$12,$7E,$16 ; 1EDD
        .byte   $A2,$14,$8B,$0F,$FF     ; 1EE5
D1EEA:
        .byte   $82,$70,$00,$0B,$0F,$04,$0C,$07 ; 1EEA
        .byte   $0B,$07,$09,$06,$08,$04,$0A,$07 ; 1EF2
        .byte   $08,$05,$06,$0C,$09,$03,$0A,$01 ; 1EFA
        .byte   $0B,$01,$0C,$11,$0A,$06,$08,$04 ; 1F02
        .byte   $07,$03,$06,$0A,$04,$0D,$06,$0F ; 1F0A
        .byte   $04,$09,$03,$0D         ; 1F12
D1F16:
        .byte   $31,$01,$2D,$01,$2A,$01,$25,$01 ; 1F16
        .byte   $21,$01,$1D,$01,$FF     ; 1F1E
D1F23:
        .byte   $65,$06                 ; 1F23
D1F25:
        .byte   $12,$15,$FF             ; 1F25
D1F28:
        .byte   $45,$09,$47,$06,$48,$06 ; 1F28
D1F2E:
        .byte   $00,$01,$28,$01,$00,$01,$10,$01 ; 1F2E
        .byte   $00,$01,$2C,$01,$00,$01,$FF ; 1F36
D1F3D:
        .byte   $60,$01,$6A,$01,$60,$01,$6A,$01 ; 1F3D
        .byte   $60,$01,$68,$01,$60,$01 ; 1F45
D1F4B:
        .byte   $24,$01,$00,$15,$FF     ; 1F4B
D1F50:
        .byte   $82,$01,$00,$15         ; 1F50
D1F54:
        .byte   $55,$03,$63,$03,$6D,$03,$75,$03 ; 1F54
        .byte   $6E,$03,$60,$03,$54,$03,$FF ; 1F5C
D1F63:
        .byte   $E8,$15                 ; 1F63
D1F65:
        .byte   $CA,$07,$DE,$07,$CA,$07,$DE,$07 ; 1F65
        .byte   $9B,$0F,$B2,$11,$FF     ; 1F6D
D1F72:
        .byte   $E8,$3C                 ; 1F72
D1F74:
        .byte   $54,$01,$52,$01,$4F,$01,$49,$01 ; 1F74
        .byte   $46,$01,$3C,$01,$36,$01,$30,$01 ; 1F7C
        .byte   $29,$01,$1F,$01,$16,$01,$0F,$01 ; 1F84
        .byte   $09,$01,$06,$01,$01,$01,$FF ; 1F8C
D1F93:
        .byte   $EA,$0F                 ; 1F93
D1F95:
        .byte   $A6,$01,$A2,$01,$9E,$01,$98,$01 ; 1F95
        .byte   $95,$01,$92,$01,$8E,$01,$88,$01 ; 1F9D
        .byte   $86,$01,$83,$01,$98,$01,$95,$01 ; 1FA5
        .byte   $91,$01,$8E,$01,$8A,$01,$85,$01 ; 1FAD
        .byte   $81,$01,$7E,$01,$7B,$01,$8F,$01 ; 1FB5
        .byte   $8B,$01,$87,$01,$83,$01,$75,$01 ; 1FBD
        .byte   $7A,$01,$75,$01,$72,$01,$6F,$01 ; 1FC5
        .byte   $6B,$01,$7D,$01,$79,$01,$76,$01 ; 1FCD
        .byte   $73,$01,$6F,$01,$6A,$01,$66,$01 ; 1FD5
        .byte   $62,$01,$5F,$01,$5B,$01,$74,$01 ; 1FDD
        .byte   $72,$01,$6C,$01,$6A,$01,$65,$01 ; 1FE5
        .byte   $61,$01,$5D,$01,$58,$01,$56,$01 ; 1FED
        .byte   $51,$01,$6C,$01,$6A,$01,$65,$01 ; 1FF5
        .byte   $60,$01,$5C             ; 1FFD
D2000:
        .byte   $01,$58,$01,$56,$01,$52,$01,$4E ; 2000
        .byte   $01,$4B,$01,$60,$01,$5C,$01,$59 ; 2008
        .byte   $01,$56,$01,$53,$01,$4F,$01,$4A ; 2010
        .byte   $01,$45,$01,$41,$01,$3F,$01,$5B ; 2018
        .byte   $01,$57,$01,$52,$01,$4E,$01,$49 ; 2020
        .byte   $01,$44,$01,$42,$01,$3D,$01,$39 ; 2028
        .byte   $01,$36,$01,$4F,$01,$49,$01,$47 ; 2030
        .byte   $01,$40,$01,$3C,$01,$39,$01,$35 ; 2038
        .byte   $01,$31,$01,$2C,$01,$28,$01,$FF ; 2040
D2048:
        .byte   $E9,$59                 ; 2048
D204A:
        .byte   $10,$01,$FF             ; 204A
D204D:
        .byte   $03                     ; 204D
D204E:
        .byte   $04                     ; 204E
D204F:
        .byte   $05                     ; 204F
D2050:
        .byte   $08                     ; 2050
D2051:
        .byte   $0C,$01,$FF             ; 2051
D2054:
        .byte   $02                     ; 2054
D2055:
        .byte   $04                     ; 2055
D2056:
        .byte   $06                     ; 2056
D2057:
        .byte   $08                     ; 2057
D2058:
        .byte   $0A                     ; 2058
D2059:
        .byte   $78,$18,$65,$18,$51,$18,$3C,$18 ; 2059
        .byte   $4C,$04,$51,$04,$4C,$04,$51,$04 ; 2061
        .byte   $4C,$04,$51,$04,$4C,$04,$51,$04 ; 2069
        .byte   $4C,$04,$51,$04,$4C,$05,$00,$01 ; 2071
        .byte   $5A,$0C,$65,$0A,$6C,$0A,$78,$0A ; 2079
        .byte   $00,$B4,$FF             ; 2081
D2084:
        .byte   $E6,$B8,$00,$B4         ; 2084
D2088:
        .byte   $0D,$01,$13,$01,$17,$01,$1D,$01 ; 2088
        .byte   $27,$01,$2C,$01,$31,$01,$34,$01 ; 2090
        .byte   $3A,$01,$41,$01,$4C,$01,$57,$01 ; 2098
        .byte   $5F,$01,$65,$01,$6C,$01,$7A,$01 ; 20A0
        .byte   $7D,$01,$81,$01,$85,$01,$8A,$01 ; 20A8
        .byte   $90,$01,$97,$01,$93,$01,$8F,$01 ; 20B0
        .byte   $8B,$01,$83,$01,$7A,$01,$71,$01 ; 20B8
        .byte   $69,$01,$65,$01,$63,$01,$5D,$01 ; 20C0
        .byte   $59,$01,$55,$01,$52,$01,$4E,$01 ; 20C8
        .byte   $47,$01,$43,$01,$3E,$01,$39,$01 ; 20D0
        .byte   $36,$01,$31,$01,$2C,$01,$2A,$01 ; 20D8
        .byte   $24,$01,$1D,$01,$17,$01,$11,$01 ; 20E0
        .byte   $FF                     ; 20E8
D20E9:
        .byte   $A7,$06,$A8,$07,$AA,$09,$AC,$06 ; 20E9
        .byte   $AB,$07,$A9,$07,$17,$06 ; 20F1
D20F7:
        .byte   $B7,$02,$B6,$02,$B4,$01,$CC,$04 ; 20F7
        .byte   $CF,$03,$DA,$01,$D9,$08,$E8,$08 ; 20FF
        .byte   $D9,$07,$CA,$08,$EB,$02,$FF ; 2107
D210E:
        .byte   $AE,$01,$AC,$01,$AA,$01,$A8,$01 ; 210E
        .byte   $A6,$01,$A4,$01,$A2,$01,$A4,$01 ; 2116
        .byte   $A6,$01,$A9,$01,$AA,$01,$AC,$01 ; 211E
        .byte   $AA,$01,$A9,$01,$A6,$01,$A4,$01 ; 2126
        .byte   $A2,$01,$A4,$01,$A6,$01,$A9,$01 ; 212E
        .byte   $AA,$01,$AC,$01,$AA,$01,$A8,$01 ; 2136
        .byte   $A6,$01,$A4,$01,$A2,$01,$A4,$01 ; 213E
        .byte   $A2,$01,$A4,$01,$A6,$01,$A9,$01 ; 2146
        .byte   $AA,$01,$AC,$01,$AA,$01,$A9,$02 ; 214E
D2156:
        .byte   $00,$10,$FF             ; 2156
D2159:
        .byte   $48,$08,$00,$08         ; 2159
D215D:
        .byte   $49,$75,$1C,$02,$FF     ; 215D
D2162:
        .byte   $C1,$05,$C3,$04,$C5,$03,$C6,$04 ; 2162
        .byte   $C8,$04,$CA,$03,$CC,$01,$CD,$06 ; 216A
        .byte   $CF,$05,$CC,$03,$CA,$03,$C8,$02 ; 2172
        .byte   $C6,$03,$C4,$16,$C6,$04,$C4,$09 ; 217A
        .byte   $C2,$11,$C0,$0A         ; 2182
D2186:
        .byte   $58,$04,$48,$08,$FF     ; 2186
D218B:
        .byte   $CE,$04,$CC,$01,$CA,$01,$C8,$01 ; 218B
        .byte   $C6,$01,$C4,$01,$C2,$01,$C0,$02 ; 2193
D219B:
        .byte   $20,$01,$1C,$01,$18,$01,$14,$01 ; 219B
        .byte   $10,$01,$0C,$01,$08,$01,$04,$01 ; 21A3
        .byte   $00,$04,$14,$01,$10,$01,$0C,$05 ; 21AB
        .byte   $FF                     ; 21B3
D21B4:
        .byte   $6E,$05,$6C,$01,$6A,$01,$68,$01 ; 21B4
        .byte   $66,$01,$64,$01,$62,$01,$60,$08 ; 21BC
L21C4:
        lda     $61                     ; 21C4
        cmp     #$06                    ; 21C6
        bcs     L21CE                   ; 21C8
        ldx     #$0A                    ; 21CA
        bne     L2208                   ; 21CC
L21CE:
        lda     $9B                     ; 21CE
        bne     L2206                   ; 21D0
        lda     $D0                     ; 21D2
        beq     L21DA                   ; 21D4
        ldx     #$05                    ; 21D6
        bne     L2208                   ; 21D8
L21DA:
        lda     $86                     ; 21DA
        beq     L21EA                   ; 21DC
        lda     $7B                     ; 21DE
        and     #$0C                    ; 21E0
        eor     #$0C                    ; 21E2
        beq     L21EA                   ; 21E4
        ldx     #$04                    ; 21E6
        bne     L2208                   ; 21E8
L21EA:
        lda     $DE                     ; 21EA
        beq     L21F2                   ; 21EC
        ldx     #$03                    ; 21EE
        bne     L2208                   ; 21F0
L21F2:
        lda     $97                     ; 21F2
        beq     L21FA                   ; 21F4
        ldx     #$02                    ; 21F6
        bne     L2208                   ; 21F8
L21FA:
        lda     $7B                     ; 21FA
        and     #$0C                    ; 21FC
        eor     #$0C                    ; 21FE
        beq     L2206                   ; 2200
        ldx     #$01                    ; 2202
        bne     L2208                   ; 2204
L2206:
        ldx     #$00                    ; 2206
L2208:
        stx     $D9                     ; 2208
L220A:
        rts                             ; 220A
L220B:
        ldy     #$00                    ; 220B
        lda     $4000                   ; 220D
        beq     L220A                   ; 2210
        lda     $72                     ; 2212
        cmp     #$14                    ; 2214
        bcc     L2234                   ; 2216
        cmp     #$2C                    ; 2218
        bcs     L2234                   ; 221A
        ldx     #$00                    ; 221C
        lda     $66                     ; 221E
        cmp     #$6A                    ; 2220
        bcc     L222A                   ; 2222
        inx                             ; 2224
        cmp     #$98                    ; 2225
        bcc     L222A                   ; 2227
        inx                             ; 2229
L222A:
        lda     $74                     ; 222A
        beq     L2230                   ; 222C
        ldx     #$03                    ; 222E
L2230:
        lda     D225E,x                 ; 2230
        tay                             ; 2233
L2234:
        lda     $72                     ; 2234
        sec                             ; 2236
        sbc     #$31                    ; 2237
        bcc     L2252                   ; 2239
        sta     $E6                     ; 223B
        lda     $6E                     ; 223D
        sec                             ; 223F
        sbc     #$18                    ; 2240
        sec                             ; 2242
        sbc     $E6                     ; 2243
        bcc     L2252                   ; 2245
        lsr     a                       ; 2247
        lsr     a                       ; 2248
        lsr     a                       ; 2249
        cmp     #$09                    ; 224A
        bcs     L2252                   ; 224C
        tax                             ; 224E
        ldy     D2255,x                 ; 224F
L2252:
        sty     $DA                     ; 2252
        rts                             ; 2254
D2255:
        .byte   $00,$1A,$1B,$1C,$1D,$1C,$1B,$1A ; 2255
        .byte   $00                     ; 225D
D225E:
        .byte   $06,$07,$08,$09         ; 225E
L2262:
        lda     $84                     ; 2262
        bne     L229F                   ; 2264
        lda     $E9                     ; 2266
        bne     L229F                   ; 2268
        jsr     L22BF                   ; 226A
        lda     $8A                     ; 226D
        beq     L229F                   ; 226F
        jsr     L22A0                   ; 2271
        inc     $88                     ; 2274
        lda     $88                     ; 2276
        cmp     #$08                    ; 2278
        bne     L229F                   ; 227A
        lda     #$00                    ; 227C
        sta     $88                     ; 227E
        inc     $89                     ; 2280
        lda     $89                     ; 2282
        cmp     #$05                    ; 2284
        bne     L228C                   ; 2286
        lda     #$00                    ; 2288
        sta     $89                     ; 228A
L228C:
        asl     a                       ; 228C
        tax                             ; 228D
        lda     D22F7,x                 ; 228E
        sta     $9D                     ; 2291
        lda     D22F7+1,x               ; 2293
        sta     $9E                     ; 2296
        ldy     #$10                    ; 2298
        ldx     #$02                    ; 229A
        jsr     L1650                   ; 229C
L229F:
        rts                             ; 229F
L22A0:
        lda     $60                     ; 22A0
        and     #$07                    ; 22A2
        bne     L22BE                   ; 22A4
        ldx     $6C                     ; 22A6
        cpx     $6A                     ; 22A8
        bcc     L22AF                   ; 22AA
        dex                             ; 22AC
        bne     L22B0                   ; 22AD
L22AF:
        inx                             ; 22AF
L22B0:
        stx     $6C                     ; 22B0
        ldx     $68                     ; 22B2
        cpx     $66                     ; 22B4
        bcc     L22BB                   ; 22B6
        dex                             ; 22B8
        bne     L22BC                   ; 22B9
L22BB:
        inx                             ; 22BB
L22BC:
        stx     $68                     ; 22BC
L22BE:
        rts                             ; 22BE
L22BF:
        lda     $8A                     ; 22BF
        bne     L22EF                   ; 22C1
        lda     $60                     ; 22C3
        bne     L22EF                   ; 22C5
        lda     $CA                     ; 22C7
        lsr     a                       ; 22C9
        tax                             ; 22CA
        lda     D22F0,x                 ; 22CB
        cmp     RANDOM                  ; 22CE
        bcc     L22EF                   ; 22D1
        ldx     #$01                    ; 22D3
        stx     $8A                     ; 22D5
        lda     RANDOM                  ; 22D7
        and     #$08                    ; 22DA
        beq     L22E0                   ; 22DC
        ldx     #$FF                    ; 22DE
L22E0:
        stx     $68                     ; 22E0
        ldx     #$01                    ; 22E2
        lda     RANDOM                  ; 22E4
        and     #$80                    ; 22E7
        beq     L22ED                   ; 22E9
        ldx     #$87                    ; 22EB
L22ED:
        stx     $6C                     ; 22ED
L22EF:
        rts                             ; 22EF
D22F0:
        .byte   $00,$10,$20,$30,$40,$55,$FF ; 22F0
D22F7:
        .word   D2313,D2303,D2323,D2333 ; 22F7
        .word   D2323,D2303             ; 22FF
D2303:
        .byte   $00,$00,$38,$54,$7C,$38,$B9,$7E ; 2303
        .byte   $3C,$1C,$1C,$1C,$38,$20,$00,$00 ; 230B
D2313:
        .byte   $00,$00,$38,$54,$7C,$28,$B9,$7E ; 2313
        .byte   $3C,$1C,$1C,$38,$70,$40,$00,$00 ; 231B
D2323:
        .byte   $00,$00,$38,$54,$7C,$28,$38,$BD ; 2323
        .byte   $7E,$38,$38,$38,$18,$10,$00,$00 ; 232B
D2333:
        .byte   $00,$00,$38,$54,$7C,$28,$38,$BD ; 2333
        .byte   $7E,$38,$1C,$1C,$0C,$04,$00,$00 ; 233B
L2343:
        lda     $4000                   ; 2343
        bne     L2399                   ; 2346
        lda     $D4                     ; 2348
        bne     L2399                   ; 234A
        lda     $86                     ; 234C
        bne     L2354                   ; 234E
        lda     $76                     ; 2350
        bne     L23A3                   ; 2352
L2354:
        lda     $72                     ; 2354
        cmp     #$37                    ; 2356
        bcc     L2399                   ; 2358
        cmp     #$50                    ; 235A
        bcs     L2399                   ; 235C
        lda     $8A                     ; 235E
        beq     L2365                   ; 2360
        jsr     L12A8                   ; 2362
L2365:
        lda     #$44                    ; 2365
        sta     COLPM2                  ; 2367
        lda     #$01                    ; 236A
        sta     $84                     ; 236C
        lda     #$50                    ; 236E
        sec                             ; 2370
        sbc     $72                     ; 2371
        asl     a                       ; 2373
        asl     a                       ; 2374
        asl     a                       ; 2375
        sec                             ; 2376
        sbc     $75                     ; 2377
        sta     $6C                     ; 2379
        ldx     $85                     ; 237B
        lda     $87                     ; 237D
        cmp     $74                     ; 237F
        beq     L2385                   ; 2381
        ldx     #$F0                    ; 2383
L2385:
        stx     $68                     ; 2385
        lda     #<D0B42                 ; 2387
        sta     $9D                     ; 2389
        lda     #>D0B42                 ; 238B
        sta     $9E                     ; 238D
        ldx     #$02                    ; 238F
        ldy     #$0E                    ; 2391
        jsr     L1650                   ; 2393
        jmp     L23B3                   ; 2396
L2399:
        lda     #$00                    ; 2399
        sta     $84                     ; 239B
        lda     #$0E                    ; 239D
        sta     COLPM2                  ; 239F
        rts                             ; 23A2
L23A3:
        lda     $84                     ; 23A3
        beq     L23B2                   ; 23A5
        lda     #$00                    ; 23A7
        sta     $84                     ; 23A9
        jsr     L12A8                   ; 23AB
        lda     #$F0                    ; 23AE
        sta     $68                     ; 23B0
L23B2:
        rts                             ; 23B2
L23B3:
        lda     $86                     ; 23B3
        beq     L23ED                   ; 23B5
        cmp     #$02                    ; 23B7
        beq     L23EE                   ; 23B9
        ldx     $85                     ; 23BB
        stx     $66                     ; 23BD
        lda     $6C                     ; 23BF
        sec                             ; 23C1
        sbc     #$06                    ; 23C2
        sta     $6A                     ; 23C4
        sta     $6B                     ; 23C6
        lda     #$02                    ; 23C8
        sta     $86                     ; 23CA
        jsr     L12FD                   ; 23CC
L23CF:
        lda     #<D0EC0                 ; 23CF
        sta     $9D                     ; 23D1
        lda     #>D0EC0                 ; 23D3
        sta     $9E                     ; 23D5
        ldx     #$00                    ; 23D7
        ldy     #$13                    ; 23D9
        jsr     L1650                   ; 23DB
        lda     #<D0ED3                 ; 23DE
        sta     $9D                     ; 23E0
        lda     #>D0ED3                 ; 23E2
        sta     $9E                     ; 23E4
        ldx     #$01                    ; 23E6
        ldy     #$13                    ; 23E8
        jsr     L1650                   ; 23EA
L23ED:
        rts                             ; 23ED
L23EE:
        lda     $D4                     ; 23EE
        bne     L2462                   ; 23F0
        lda     $60                     ; 23F2
        and     #$01                    ; 23F4
        bne     L2462                   ; 23F6
        lda     $7B                     ; 23F8
        lsr     a                       ; 23FA
        lsr     a                       ; 23FB
        lsr     a                       ; 23FC
        bcs     L2418                   ; 23FD
        ldy     $B2                     ; 23FF
        cpy     #$8B                    ; 2401
        bne     L2409                   ; 2403
        inc     $85                     ; 2405
        inc     $85                     ; 2407
L2409:
        dec     $85                     ; 2409
        ldy     #$01                    ; 240B
        cpy     $9C                     ; 240D
        beq     L2418                   ; 240F
        sty     $9C                     ; 2411
        pha                             ; 2413
        jsr     L23CF                   ; 2414
        pla                             ; 2417
L2418:
        lsr     a                       ; 2418
        bcs     L2434                   ; 2419
        ldy     $B2                     ; 241B
        cpy     #$C7                    ; 241D
        bne     L2425                   ; 241F
        dec     $85                     ; 2421
        dec     $85                     ; 2423
L2425:
        inc     $85                     ; 2425
        ldy     #$00                    ; 2427
        cpy     $9C                     ; 2429
        beq     L2434                   ; 242B
        sty     $9C                     ; 242D
        pha                             ; 242F
        jsr     L23CF                   ; 2430
        pla                             ; 2433
L2434:
        ldx     $85                     ; 2434
        stx     $66                     ; 2436
        stx     $68                     ; 2438
        lda     $B2                     ; 243A
        cmp     #$8B                    ; 243C
        bne     L244F                   ; 243E
        jsr     L12FD                   ; 2440
        ldx     #$00                    ; 2443
        stx     $86                     ; 2445
        ldx     #$0B                    ; 2447
        stx     $97                     ; 2449
        ldx     #$02                    ; 244B
        stx     $98                     ; 244D
L244F:
        cmp     #$C7                    ; 244F
        bne     L2462                   ; 2451
        jsr     L12FD                   ; 2453
        ldx     #$00                    ; 2456
        stx     $86                     ; 2458
        ldx     #$0B                    ; 245A
        stx     $97                     ; 245C
        ldx     #$01                    ; 245E
        stx     $98                     ; 2460
L2462:
        rts                             ; 2462
L2463:
        lda     $4000                   ; 2463
        beq     L24BC                   ; 2466
        ldx     $60                     ; 2468
        inx                             ; 246A
        txa                             ; 246B
        and     #$07                    ; 246C
        bne     L2492                   ; 246E
        inc     $8B                     ; 2470
        lda     $8B                     ; 2472
        cmp     #$06                    ; 2474
        bne     L247C                   ; 2476
        lda     #$00                    ; 2478
        sta     $8B                     ; 247A
L247C:
        asl     a                       ; 247C
        tax                             ; 247D
        lda     D24BD,x                 ; 247E
        sta     $E4                     ; 2481
        lda     D24BD+1,x               ; 2483
        sta     $E5                     ; 2486
        ldy     #$1F                    ; 2488
L248A:
        lda     ($E4),y                 ; 248A
        sta     D3E08,y                 ; 248C
        dey                             ; 248F
        bpl     L248A                   ; 2490
L2492:
        lda     $60                     ; 2492
        and     #$0F                    ; 2494
        bne     L24BC                   ; 2496
        ldx     #$07                    ; 2498
L249A:
        lda     D3E38,x                 ; 249A
        ldy     D3E40,x                 ; 249D
        sta     D3E40,x                 ; 24A0
        tya                             ; 24A3
        sta     D3E38,x                 ; 24A4
        dex                             ; 24A7
        bpl     L249A                   ; 24A8
        ldx     #$07                    ; 24AA
L24AC:
        lda     D3E50,x                 ; 24AC
        ldy     D3E58,x                 ; 24AF
        sta     D3E58,x                 ; 24B2
        tya                             ; 24B5
        sta     D3E50,x                 ; 24B6
        dex                             ; 24B9
        bpl     L24AC                   ; 24BA
L24BC:
        rts                             ; 24BC
D24BD:
        .word   D24C9,D24D1,D24D9,D24E1 ; 24BD
        .word   D24E9,D24F1             ; 24C5
D24C9:
        .byte   $00,$00,$30,$00,$C0,$30,$CC,$30 ; 24C9
D24D1:
        .byte   $00,$30,$00,$C0,$0C,$00,$33,$0C ; 24D1
D24D9:
        .byte   $30,$C0,$00,$03,$00,$CC,$00,$C0 ; 24D9
D24E1:
        .byte   $00,$00,$00,$00,$33,$00,$C3,$30 ; 24E1
D24E9:
        .byte   $00,$00,$03,$00,$00,$00,$C0,$0C ; 24E9
D24F1:
        .byte   $00,$00,$00,$00,$00,$C0,$30,$C0 ; 24F1
        .byte   $00,$00,$30,$00,$C0,$30,$CC,$30 ; 24F9
        .byte   $00,$30,$00,$C0,$0C,$00,$33,$0C ; 2501
        .byte   $30,$C0,$00,$03,$00,$CC,$00,$C0 ; 2509
L2511:
        lda     $60                     ; 2511
        and     #$03                    ; 2513
        bne     L2548                   ; 2515
        inc     $8C                     ; 2517
        lda     $8C                     ; 2519
        cmp     #$03                    ; 251B
        bne     L2523                   ; 251D
        lda     #$00                    ; 251F
        sta     $8C                     ; 2521
L2523:
        asl     a                       ; 2523
        tax                             ; 2524
        lda     D2549,x                 ; 2525
        sta     $E4                     ; 2528
        lda     D2549+1,x               ; 252A
        sta     $E5                     ; 252D
        lda     D2567,x                 ; 252F
        sta     $E2                     ; 2532
        lda     D2567+1,x               ; 2534
        sta     $E3                     ; 2537
        ldy     #$07                    ; 2539
L253B:
        lda     ($E4),y                 ; 253B
        sta     D3FA8,y                 ; 253D
        lda     ($E2),y                 ; 2540
        sta     D3EF8,y                 ; 2542
        dey                             ; 2545
        bpl     L253B                   ; 2546
L2548:
        rts                             ; 2548
D2549:
        .word   D254F,D2557,D255F       ; 2549
D254F:
        .byte   $00,$30,$00,$C3,$00,$0C,$00,$00 ; 254F
D2557:
        .byte   $00,$0C,$C0,$00,$03,$30,$00,$00 ; 2557
D255F:
        .byte   $00,$C0,$03,$00,$C0,$03,$00,$00 ; 255F
D2567:
        .word   D256D,D2575,D257D       ; 2567
D256D:
        .byte   $30,$EB,$0C,$00,$00,$33,$28,$CC ; 256D
D2575:
        .byte   $CC,$28,$33,$00,$00,$CC,$28,$33 ; 2575
D257D:
        .byte   $33,$28,$CC,$00,$00,$30,$E8,$0C ; 257D
L2585:
        lda     $D4                     ; 2585
        bne     L2591                   ; 2587
        lda     $D8                     ; 2589
        beq     L2592                   ; 258B
        cmp     #$E6                    ; 258D
        bcs     L2592                   ; 258F
L2591:
        rts                             ; 2591
L2592:
        lda     $76                     ; 2592
        bne     L25BC                   ; 2594
        lda     $72                     ; 2596
        ldx     $4000                   ; 2598
        bne     L25D5                   ; 259B
        ldy     #$07                    ; 259D
L259F:
        ldx     D265D,y                 ; 259F
        cpx     $74                     ; 25A2
        bne     L25B9                   ; 25A4
        cmp     D2645,y                 ; 25A6
        bcc     L25B9                   ; 25A9
        cmp     D264D,y                 ; 25AB
        bcs     L25B9                   ; 25AE
        lda     D264D,y                 ; 25B0
        ldx     D2655,y                 ; 25B3
        jmp     L25F6                   ; 25B6
L25B9:
        dey                             ; 25B9
        bpl     L259F                   ; 25BA
L25BC:
        lda     $83                     ; 25BC
        beq     L25D4                   ; 25BE
        sei                             ; 25C0
        ldx     #$0F                    ; 25C1
        ldy     $6D                     ; 25C3
        dey                             ; 25C5
        lda     #$00                    ; 25C6
L25C8:
        sta     $9F00,y                 ; 25C8
        iny                             ; 25CB
        dex                             ; 25CC
        bpl     L25C8                   ; 25CD
        sta     $83                     ; 25CF
        sta     $69                     ; 25D1
        cli                             ; 25D3
L25D4:
        rts                             ; 25D4
L25D5:
        ldy     #$05                    ; 25D5
L25D7:
        ldx     D2677,y                 ; 25D7
        cpx     $74                     ; 25DA
        bne     L25F1                   ; 25DC
        cmp     D2665,y                 ; 25DE
        bcc     L25F1                   ; 25E1
        cmp     D266B,y                 ; 25E3
        bcs     L25F1                   ; 25E6
        lda     D266B,y                 ; 25E8
L25EB:
        ldx     D2671,y                 ; 25EB
        jmp     L25F6                   ; 25EE
L25F1:
        dey                             ; 25F1
        bpl     L25D7                   ; 25F2
        bmi     L25BC                   ; 25F4
L25F6:
        sec                             ; 25F6
        sbc     $72                     ; 25F7
        asl     a                       ; 25F9
        asl     a                       ; 25FA
        asl     a                       ; 25FB
        sec                             ; 25FC
        sbc     $75                     ; 25FD
        sta     $6D                     ; 25FF
        txa                             ; 2601
        ldy     $82                     ; 2602
        clc                             ; 2604
        adc     D267D,y                 ; 2605
        sta     $69                     ; 2608
        ldx     #$03                    ; 260A
        stx     $83                     ; 260C
        ldy     $A6                     ; 260E
        beq     L2623                   ; 2610
        pha                             ; 2612
        lda     $60                     ; 2613
        and     #$1F                    ; 2615
        tax                             ; 2617
        pla                             ; 2618
        inx                             ; 2619
        dex                             ; 261A
        bne     L262F                   ; 261B
        ldx     #$02                    ; 261D
        ldy     $A5                     ; 261F
        bne     L262F                   ; 2621
L2623:
        clc                             ; 2623
        adc     #$03                    ; 2624
        sta     $A3,x                   ; 2626
        ldy     $6D                     ; 2628
        iny                             ; 262A
        iny                             ; 262B
        iny                             ; 262C
        sty     $9F,x                   ; 262D
L262F:
        jsr     L26AD                   ; 262F
        lda     $60                     ; 2632
        and     #$07                    ; 2634
        bne     L2644                   ; 2636
        inc     $82                     ; 2638
        lda     $82                     ; 263A
        cmp     #$30                    ; 263C
        bne     L2644                   ; 263E
        lda     #$00                    ; 2640
        sta     $82                     ; 2642
L2644:
        rts                             ; 2644
D2645:
        .byte   $1B,$2E,$4E,$61,$77,$99,$89,$A9 ; 2645
D264D:
        .byte   $34,$47,$67,$7A,$90,$B2,$A2,$C2 ; 264D
D2655:
        .byte   $40,$70,$70,$80,$90,$70,$90,$65 ; 2655
D265D:
        .byte   $01,$00,$01,$00,$01,$01,$00,$00 ; 265D
D2665:
        .byte   $15,$2D,$56,$64,$6F,$AB ; 2665
D266B:
        .byte   $2E,$46,$6F,$7D,$88,$C4 ; 266B
D2671:
        .byte   $90,$78,$50,$80,$B8,$60 ; 2671
D2677:
        .byte   $00,$01,$01,$00,$01,$00 ; 2677
D267D:
        .byte   $01,$02,$03,$04,$03,$02,$03,$04 ; 267D
        .byte   $05,$06,$07,$06,$07,$08,$09,$0A ; 2685
        .byte   $0B,$0A,$09,$08,$09,$0A,$0B,$0C ; 268D
        .byte   $0D,$0C,$0B,$0A,$09,$08,$07,$06 ; 2695
        .byte   $05,$06,$07,$08,$07,$06,$05,$04 ; 269D
        .byte   $03,$02,$01,$00,$FF,$FE,$FF,$00 ; 26A5
L26AD:
        inc     $80                     ; 26AD
        lda     $80                     ; 26AF
        cmp     #$03                    ; 26B1
        bne     L26D8                   ; 26B3
        lda     #$00                    ; 26B5
        sta     $80                     ; 26B7
        inc     $81                     ; 26B9
        lda     $81                     ; 26BB
        cmp     #$04                    ; 26BD
        bne     L26C5                   ; 26BF
        lda     #$00                    ; 26C1
        sta     $81                     ; 26C3
L26C5:
        asl     a                       ; 26C5
        tax                             ; 26C6
        lda     D26D9,x                 ; 26C7
        sta     $9D                     ; 26CA
        lda     D26D9+1,x               ; 26CC
        sta     $9E                     ; 26CF
        ldy     #$0D                    ; 26D1
        ldx     #$03                    ; 26D3
        jsr     L1650                   ; 26D5
L26D8:
        rts                             ; 26D8
D26D9:
        .word   D26E1,D26EE,D26FA,D26EE ; 26D9
D26E1:
        .byte   $00,$00,$00,$00,$82,$44,$28,$10 ; 26E1
        .byte   $00,$00,$00,$00,$00     ; 26E9
D26EE:
        .byte   $00,$00,$00,$00,$00,$00,$6C,$10 ; 26EE
        .byte   $00,$00,$00,$00         ; 26F6
D26FA:
        .byte   $00,$00,$00,$00,$00,$00,$28,$54 ; 26FA
        .byte   $82,$00,$00,$00,$00,$00 ; 2702
L2708:
        lda     $60                     ; 2708
        and     #$03                    ; 270A
        bne     L2744                   ; 270C
        ldx     #$03                    ; 270E
        jsr     L2745                   ; 2710
        ldy     #$07                    ; 2713
L2715:
        lda     ($E2),y                 ; 2715
        sta     D3CD0,y                 ; 2717
        dey                             ; 271A
        bpl     L2715                   ; 271B
        jsr     L2745                   ; 271D
        ldy     #$07                    ; 2720
L2722:
        lda     ($E2),y                 ; 2722
        sta     D3CD8,y                 ; 2724
        dey                             ; 2727
        bpl     L2722                   ; 2728
        jsr     L2745                   ; 272A
        ldy     #$07                    ; 272D
L272F:
        lda     ($E2),y                 ; 272F
        sta     D3CE0,y                 ; 2731
        dey                             ; 2734
        bpl     L272F                   ; 2735
        jsr     L2745                   ; 2737
        ldy     #$07                    ; 273A
L273C:
        lda     ($E2),y                 ; 273C
        sta     D3CE8,y                 ; 273E
        dey                             ; 2741
        bpl     L273C                   ; 2742
L2744:
        rts                             ; 2744
L2745:
        dec     $62,x                   ; 2745
        lda     $62,x                   ; 2747
        bpl     L274F                   ; 2749
        lda     #$0F                    ; 274B
        sta     $62,x                   ; 274D
L274F:
        asl     a                       ; 274F
        tay                             ; 2750
        lda     D275D,y                 ; 2751
        sta     $E2                     ; 2754
        lda     D275D+1,y               ; 2756
        sta     $E3                     ; 2759
        dex                             ; 275B
        rts                             ; 275C
D275D:
        .word   D277D,D2785,D278D,D2795 ; 275D
        .word   D279D,D27A5,D27AD,D27B5 ; 2765
        .word   D27B5,D27AD,D27A5,D279D ; 276D
        .word   D2795,D278D,D2785,D277D ; 2775
D277D:
        .byte   $44,$55,$55,$55,$55,$55,$55,$55 ; 277D
D2785:
        .byte   $00,$14,$55,$55,$55,$55,$55,$55 ; 2785
D278D:
        .byte   $00,$00,$45,$55,$55,$55,$55,$55 ; 278D
D2795:
        .byte   $00,$00,$00,$54,$55,$55,$55,$55 ; 2795
D279D:
        .byte   $00,$00,$00,$00,$11,$55,$55,$55 ; 279D
D27A5:
        .byte   $00,$00,$00,$00,$00,$45,$55,$55 ; 27A5
D27AD:
        .byte   $00,$00,$00,$00,$00,$00,$15,$55 ; 27AD
D27B5:
        .byte   $00,$00,$00,$00,$00,$00,$00,$44 ; 27B5
L27BD:
        lda     $60                     ; 27BD
        and     #$03                    ; 27BF
        bne     L27E8                   ; 27C1
        jsr     L27E9                   ; 27C3
        inc     $8D                     ; 27C6
        lda     $8D                     ; 27C8
        cmp     #$1E                    ; 27CA
        bne     L27D2                   ; 27CC
        lda     #$00                    ; 27CE
        sta     $8D                     ; 27D0
L27D2:
        asl     a                       ; 27D2
        tax                             ; 27D3
        lda     D2839,x                 ; 27D4
        sta     $E4                     ; 27D7
        lda     D2839+1,x               ; 27D9
        sta     $E5                     ; 27DC
        ldy     #$0F                    ; 27DE
L27E0:
        lda     ($E4),y                 ; 27E0
        sta     D3EE8,y                 ; 27E2
        dey                             ; 27E5
        bpl     L27E0                   ; 27E6
L27E8:
        rts                             ; 27E8
L27E9:
        lda     $4000                   ; 27E9
        bne     L2838                   ; 27EC
        inc     $8E                     ; 27EE
        lda     $8E                     ; 27F0
        cmp     #$1E                    ; 27F2
        bne     L27FA                   ; 27F4
        lda     #$00                    ; 27F6
        sta     $8E                     ; 27F8
L27FA:
        asl     a                       ; 27FA
        tax                             ; 27FB
        lda     D2839,x                 ; 27FC
        sta     $E4                     ; 27FF
        lda     D2839+1,x               ; 2801
        sta     $E5                     ; 2804
        ldx     #$00                    ; 2806
        ldy     #$0F                    ; 2808
L280A:
        lda     ($E4),y                 ; 280A
        sta     D3C18,x                 ; 280C
        inx                             ; 280F
        dey                             ; 2810
        bpl     L280A                   ; 2811
        inc     $8F                     ; 2813
        lda     $8F                     ; 2815
        cmp     #$1E                    ; 2817
        bne     L281F                   ; 2819
        lda     #$00                    ; 281B
        sta     $8F                     ; 281D
L281F:
        asl     a                       ; 281F
        tax                             ; 2820
        lda     D2839,x                 ; 2821
        sta     $E4                     ; 2824
        lda     D2839+1,x               ; 2826
        sta     $E5                     ; 2829
        ldx     #$00                    ; 282B
        ldy     #$0F                    ; 282D
L282F:
        lda     ($E4),y                 ; 282F
        sta     D3C28,x                 ; 2831
        inx                             ; 2834
        dey                             ; 2835
        bpl     L282F                   ; 2836
L2838:
        rts                             ; 2838
D2839:
        .word   D2877,D2887,D2877,D2887 ; 2839
        .word   D2897,D28A7,D2897,D28A7 ; 2841
        .word   D28B7,D28A7,D2897,D28A7 ; 2849
        .word   D28B7,D28C7,D28D7,D28E7 ; 2851
        .word   D28D7,D28E7,D28C7,D28D7 ; 2859
        .word   D28C7,D28B7,D28A7,D28B7 ; 2861
        .word   D2897,D28A7,D2887,D2877 ; 2869
        .word   D2887,D2877,D2887       ; 2871
D2877:
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 2877
        .byte   $00,$00,$00,$00,$00,$00,$00,$A0 ; 287F
D2887:
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 2887
        .byte   $00,$00,$00,$00,$00,$20,$80,$20 ; 288F
D2897:
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 2897
        .byte   $00,$00,$00,$00,$20,$80,$20,$02 ; 289F
D28A7:
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 28A7
        .byte   $00,$00,$00,$82,$20,$A0,$28,$A2 ; 28AF
D28B7:
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 28B7
        .byte   $08,$00,$20,$82,$08,$28,$22,$A0 ; 28BF
D28C7:
        .byte   $00,$00,$00,$00,$00,$00,$08,$A0 ; 28C7
        .byte   $00,$28,$08,$20,$A8,$A0,$28,$A8 ; 28CF
D28D7:
        .byte   $00,$00,$00,$02,$80,$08,$22,$0A ; 28D7
        .byte   $80,$22,$0A,$24,$98,$0A,$B8,$AE ; 28DF
D28E7:
        .byte   $08,$20,$00,$22,$80,$08,$20,$08 ; 28E7
        .byte   $A0,$26,$94,$2A,$A8,$2E,$AE,$BA ; 28EF
L28F7:
        lda     $BE                     ; 28F7
        beq     L2923                   ; 28F9
        lda     $60                     ; 28FB
        and     #$07                    ; 28FD
        bne     L2923                   ; 28FF
        inc     $C3                     ; 2901
        lda     $C3                     ; 2903
        cmp     #$10                    ; 2905
        bne     L290D                   ; 2907
L2909:
        lda     #$00                    ; 2909
        sta     $C3                     ; 290B
L290D:
        asl     a                       ; 290D
        tax                             ; 290E
        lda     D2924,x                 ; 290F
        sta     $E4                     ; 2912
        lda     D2924+1,x               ; 2914
        sta     $E5                     ; 2917
        ldy     #$07                    ; 2919
L291B:
        lda     ($E4),y                 ; 291B
        sta     D3FF8,y                 ; 291D
        dey                             ; 2920
        bpl     L291B                   ; 2921
L2923:
        rts                             ; 2923
D2924:
        .word   D2944,D2944,D2944,D2944 ; 2924
        .word   D294C,D294C,D294C,D294C ; 292C
        .word   D2954,D2954,D2954,D2954 ; 2934
        .word   D295C,D295C,D295C,D295C ; 293C
D2944:
        .byte   $0C,$32,$30,$54,$A8,$54,$A8,$54 ; 2944
D294C:
        .byte   $08,$30,$30,$54,$A8,$54,$A8,$54 ; 294C
D2954:
        .byte   $00,$20,$30,$54,$A8,$54,$A8,$54 ; 2954
D295C:
        .byte   $00,$00,$20,$54,$A8,$54,$A8,$54 ; 295C

; Старт игры: оверлей 0 (карта), очистка памяти, инициализация.
GameStart:
        ldx     #$00                    ; 2964
        jsr     HS_LoadOverlay          ; 2966
        ldx     #$04                    ; 2969
        nop                             ; 296B вероятно, заглушка Homesoft вместо дисковой загрузки
        nop                             ; 296C
        nop                             ; 296D
        lda     #$00                    ; 296E
        sta     DMACTL                  ; 2970
        sei                             ; 2973
        jsr     MakeRowTab              ; 2974
        lda     #$00                    ; 2977
        sta     DMACTL                  ; 2979
        sta     GRACTL                  ; 297C
        sta     NMIEN                   ; 297F
        tax                             ; 2982
        txs                             ; 2983
        ldx     #$60                    ; 2984
L2986:
        sta     $00,x                   ; 2986
        inx                             ; 2988
        bne     L2986                   ; 2989
        tay                             ; 298B
        lda     #$9B                    ; 298C
        sta     $E3                     ; 298E
L2990:
        tya                             ; 2990
L2991:
        sta     ($E2),y                 ; 2991
        iny                             ; 2993
        bne     L2991                   ; 2994
        inc     $E3                     ; 2996
        lda     $E3                     ; 2998
        cmp     #$A0                    ; 299A
        bne     L2990                   ; 299C
        ldx     #$00                    ; 299E
L29A0:
        lda     StatusFont,x            ; 29A0
        sta     $9800,x                 ; 29A3
        lda     D083F,x                 ; 29A6
        sta     $9900,x                 ; 29A9
        inx                             ; 29AC
        bne     L29A0                   ; 29AD
        ldx     #$13                    ; 29AF
L29B1:
        lda     D2A78,x                 ; 29B1
        sta     $61,x                   ; 29B4
        dex                             ; 29B6
        bpl     L29B1                   ; 29B7
        lda     #$02                    ; 29B9
        sta     $E6                     ; 29BB
        lda     #$00                    ; 29BD
        sta     $E7                     ; 29BF
L29C1:
        ldy     $E7                     ; 29C1
        lda     InitCopyTab,y           ; 29C3
        tax                             ; 29C6
        lda     InitCopyTab+1,y         ; 29C7
        sta     $E4                     ; 29CA
        lda     InitCopyTab+2,y         ; 29CC
        sta     $E5                     ; 29CF
        lda     InitCopyTab+3,y         ; 29D1
        sta     $E2                     ; 29D4
        lda     InitCopyTab+4,y         ; 29D6
        sta     $E3                     ; 29D9
        tya                             ; 29DB
        clc                             ; 29DC
        adc     #$05                    ; 29DD
        sta     $E7                     ; 29DF
        ldy     #$00                    ; 29E1
L29E3:
        lda     ($E4),y                 ; 29E3
        sta     ($E2),y                 ; 29E5
        iny                             ; 29E7
        dex                             ; 29E8
        bne     L29E3                   ; 29E9
        dec     $E6                     ; 29EB
        bne     L29C1                   ; 29ED
        lda     #$16                    ; 29EF
        sta     $E6                     ; 29F1
        ldy     #$00                    ; 29F3
        ldx     #$00                    ; 29F5

; Запись значений по таблице InitPokes (векторы VBI/DLI/клавиатуры и др.).
L29F7:
        lda     InitPokes,x             ; 29F7
        sta     $E2                     ; 29FA
        lda     InitPokes+1,x           ; 29FC
        sta     $E3                     ; 29FF
        lda     InitPokes+2,x           ; 2A01
        sta     ($E2),y                 ; 2A04
        inx                             ; 2A06
        inx                             ; 2A07
        inx                             ; 2A08
        dec     $E6                     ; 2A09
        bne     L29F7                   ; 2A0B
        lda     #$00                    ; 2A0D
        ldx     #$13                    ; 2A0F
L2A11:
        sta     D1C2D,x                 ; 2A11
        dex                             ; 2A14
        bpl     L2A11                   ; 2A15
        jmp     L2AE8                   ; 2A17

; Начальные значения ANTIC $D400-$D40E (копируются по InitCopyTab).
InitAntic:
        .byte   $00,$00,$96,$2A,$00,$00,$00,$98 ; 2A1A
        .byte   $00,$3C,$00,$00,$00,$00,$00 ; 2A22

; Начальные цвета $D012-$D01E.
InitColors:
        .byte   $8A,$2E,$0E,$0E,$26,$48,$76,$B8 ; 2A29
        .byte   $00,$21,$00,$00,$08     ; 2A31

; Пары (адрес, значение), 22 записи.
InitPokes:
        .byte   <VVBLKI,>VVBLKI,<VBI    ; 2A36
        .byte   <(VVBLKI+1),>(VVBLKI+1),>VBI ; 2A39
        .byte   <VDSLST,>VDSLST,<DLI    ; 2A3C
        .byte   <(VDSLST+1),>(VDSLST+1),>DLI ; 2A3F
        .byte   <VKEYBD,>VKEYBD,<KbdIRQ ; 2A42
        .byte   <(VKEYBD+1),>(VKEYBD+1),>KbdIRQ ; 2A45
        .byte   <PACTL,>PACTL,$B4       ; 2A48
        .byte   <GRACTL,>GRACTL,$03     ; 2A4B
        .byte   <IRQEN,>IRQEN,$40       ; 2A4E
        .byte   <POKMSK,>POKMSK,$40     ; 2A51
        .byte   <$00CB,>$00CB,$04       ; 2A54
        .byte   <$0090,>$0090,<D0B68    ; 2A57
        .byte   <$0091,>$0091,>D0B68    ; 2A5A
        .byte   <$0085,>$0085,$A6       ; 2A5D
        .byte   <$0087,>$0087,$01       ; 2A60
        .byte   <$008F,>$008F,$06       ; 2A63
        .byte   <$00C6,>$00C6,$26       ; 2A66
        .byte   <D34FD,>D34FD,$00       ; 2A69
        .byte   <D34FE,>D34FE,$00       ; 2A6C
        .byte   <D34FF,>D34FF,$00       ; 2A6F
        .byte   <D1240,>D1240,$00       ; 2A72
        .byte   <D1241,>D1241,$00       ; 2A75
D2A78:
        .byte   $1E,$00,$08,$04,$0E,$3A,$00,$90 ; 2A78
        .byte   $80,$62,$00,$80,$50,$80,$0D,$07 ; 2A80
        .byte   $18,$04,$13,$00         ; 2A88

; Блоки копирования (длина, откуда, куда), 2 записи.
InitCopyTab:
        .byte   $0F,<InitAntic,>InitAntic,<DMACTL,>DMACTL ; 2A8C
        .byte   $0D,<InitColors,>InitColors,<COLPM0,>COLPM0 ; 2A91

; Display list игрового экрана: адреса LMS заполняются программно.
DL_Game:
        .byte   $64                     ; 2A96 режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2A99 режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2A9C режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2A9F режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2AA2 режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2AA5 режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2AA8 режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2AAB режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2AAE режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2AB1 режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2AB4 режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2AB7 режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2ABA режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2ABD режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2AC0 режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2AC3 режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2AC6 режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2AC9 режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2ACC режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2ACF режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2AD2 режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2AD5 режим 4, LMS, VSCROL
        .word   $0000
        .byte   $64                     ; 2AD8 режим 4, LMS, VSCROL
        .word   $0000
        .byte   $D4                     ; 2ADB режим 4, LMS, DLI, HSCROL
        .word   $0000
        .byte   $10                     ; 2ADE 2 пустых строк
        .byte   $44                     ; 2ADF режим 4, LMS
        .word   D08E7
        .byte   $04,$04                 ; 2AE2 2 × режим 4
        .byte   $07                     ; 2AE4 режим 7
        .byte   $41                     ; 2AE5 JVB
        .word   DL_Game
L2AE8:
        jsr     L0503                   ; 2AE8
        lda     #$3F                    ; 2AEB
        sta     DMACTL                  ; 2AED
        lda     #$C0                    ; 2AF0
        sta     NMIEN                   ; 2AF2
        jsr     L1297                   ; 2AF5
        cli                             ; 2AF8
        jsr     L12FD                   ; 2AF9
        jsr     L32D2                   ; 2AFC
L2AFF:
        lda     $60                     ; 2AFF
L2B01:
        cmp     $60                     ; 2B01
        beq     L2B01                   ; 2B03
        jsr     L1778                   ; 2B05
        jsr     L0534                   ; 2B08
        jsr     L2585                   ; 2B0B
        jsr     L2343                   ; 2B0E
        jsr     L1395                   ; 2B11
        jsr     L0FC6                   ; 2B14
        jsr     L1A0A                   ; 2B17
        jsr     L0F6A                   ; 2B1A
        jsr     L2262                   ; 2B1D
        jsr     L3043                   ; 2B20
        jsr     L1C41                   ; 2B23
        jsr     L21C4                   ; 2B26
        jsr     L0A5F                   ; 2B29
        jsr     L2463                   ; 2B2C
        jsr     L2511                   ; 2B2F
        jsr     L27BD                   ; 2B32
        jsr     L2708                   ; 2B35
        jsr     L2C8F                   ; 2B38
        jsr     L2D54                   ; 2B3B
        jsr     L2DB3                   ; 2B3E
        jsr     L2E2F                   ; 2B41
        jsr     L2EAC                   ; 2B44
        jsr     L2FAC                   ; 2B47
        jsr     L2F72                   ; 2B4A
        jsr     L2FBD                   ; 2B4D
        jsr     L0601                   ; 2B50
        jsr     L098F                   ; 2B53
        jsr     L12BC                   ; 2B56
        jsr     L32AF                   ; 2B59
        jsr     L220B                   ; 2B5C
        jsr     L3051                   ; 2B5F
        jmp     L2AFF                   ; 2B62

; Немедленный VBI (VVBLKI). ОС перед входом уже сохранила A, X, Y.
VBI:
        sei                             ; 2B65
        lda     $E6                     ; 2B66
        pha                             ; 2B68
        lda     $E7                     ; 2B69
        pha                             ; 2B6B
        lda     $E8                     ; 2B6C
        pha                             ; 2B6E
        lda     $E2                     ; 2B6F
        pha                             ; 2B71
        lda     $E3                     ; 2B72
        pha                             ; 2B74
        lda     $E4                     ; 2B75
        pha                             ; 2B77
        lda     $E5                     ; 2B78
        pha                             ; 2B7A
        lda     $C5                     ; 2B7B
        sta     COLBK                   ; 2B7D
        lda     $C6                     ; 2B80
        sta     COLPF0                  ; 2B82
        lda     #$B8                    ; 2B85
        sta     COLPF3                  ; 2B87
        lda     #$48                    ; 2B8A
        sta     COLPF1                  ; 2B8C
        lda     #$76                    ; 2B8F
        sta     COLPF2                  ; 2B91
        lda     #$3C                    ; 2B94
        sta     CHBASE                  ; 2B96
        lda     $E1                     ; 2B99
        beq     L2BA4                   ; 2B9B
        lda     #$00                    ; 2B9D
        sta     $E1                     ; 2B9F
        sta     HITCLR                  ; 2BA1
L2BA4:
        jsr     L0F91                   ; 2BA4
        lda     $66                     ; 2BA7
        sta     HPOSP0                  ; 2BA9
        sta     HPOSP1                  ; 2BAC
        lda     $68                     ; 2BAF
        sta     HPOSP2                  ; 2BB1
        lda     $69                     ; 2BB4
        sta     HPOSP3                  ; 2BB6
        lda     $BB                     ; 2BB9
        bne     L2BD2                   ; 2BBB
        jsr     SmoothScroll            ; 2BBD
        jsr     L0503                   ; 2BC0
        jsr     L10BA                   ; 2BC3
        inc     $60                     ; 2BC6
        lda     PORTA                   ; 2BC8
        sta     $7B                     ; 2BCB
        lda     TRIG0                   ; 2BCD
        sta     $7C                     ; 2BD0
L2BD2:
        jsr     L32D2                   ; 2BD2
        jsr     L1226                   ; 2BD5
        lda     D1241                   ; 2BD8
        bne     L2BF1                   ; 2BDB
        lda     $B9                     ; 2BDD
        beq     L2BF1                   ; 2BDF
        lda     $B8                     ; 2BE1
        cmp     #$1C                    ; 2BE3
        bne     L2BF1                   ; 2BE5
        lda     #$00                    ; 2BE7
        sta     $B9                     ; 2BE9
        lda     $BB                     ; 2BEB
        eor     #$01                    ; 2BED
        sta     $BB                     ; 2BEF
L2BF1:
        lda     $BB                     ; 2BF1
        beq     L2C06                   ; 2BF3
        lda     D1240                   ; 2BF5
        bne     L2C06                   ; 2BF8
        sta     AUDC1                   ; 2BFA
        sta     AUDC2                   ; 2BFD
        sta     AUDC3                   ; 2C00
        sta     AUDC4                   ; 2C03
L2C06:
        pla                             ; 2C06
        sta     $E5                     ; 2C07
        pla                             ; 2C09
        sta     $E4                     ; 2C0A
        pla                             ; 2C0C
        sta     $E3                     ; 2C0D
        pla                             ; 2C0F
        sta     $E2                     ; 2C10
        pla                             ; 2C12
        sta     $E8                     ; 2C13
        pla                             ; 2C15
        sta     $E7                     ; 2C16
        pla                             ; 2C18
        sta     $E6                     ; 2C19
        pla                             ; 2C1B
        tay                             ; 2C1C
        pla                             ; 2C1D
        tax                             ; 2C1E
        pla                             ; 2C1F
        cli                             ; 2C20
        rti                             ; 2C21

; DLI: основная часть игровой логики выполняется здесь.
DLI:
        sta     WSYNC                   ; 2C22
        pha                             ; 2C25
        txa                             ; 2C26
        pha                             ; 2C27
        tya                             ; 2C28
        pha                             ; 2C29
        lda     #$98                    ; 2C2A
        sta     CHBASE                  ; 2C2C
        lda     #$F0                    ; 2C2F
        ldx     #$07                    ; 2C31
L2C33:
        sta     HPOSP0,x                ; 2C33
        dex                             ; 2C36
        bpl     L2C33                   ; 2C37
        lda     #$90                    ; 2C39
        sta     COLBK                   ; 2C3B
        lda     $E6                     ; 2C3E
        pha                             ; 2C40
        lda     $E7                     ; 2C41
        pha                             ; 2C43
        lda     $E8                     ; 2C44
        pha                             ; 2C46
        lda     $E2                     ; 2C47
        pha                             ; 2C49
        lda     $E3                     ; 2C4A
        pha                             ; 2C4C
        lda     $E4                     ; 2C4D
        pha                             ; 2C4F
        lda     $E5                     ; 2C50
        pha                             ; 2C52
        lda     $BB                     ; 2C53
        bne     L2C69                   ; 2C55
        jsr     L3152                   ; 2C57
        jsr     L14AB                   ; 2C5A
        jsr     L0FD3                   ; 2C5D
        jsr     L1A63                   ; 2C60
        jsr     L18D9                   ; 2C63
        jsr     L1147                   ; 2C66
L2C69:
        pla                             ; 2C69
        sta     $E5                     ; 2C6A
        pla                             ; 2C6C
        sta     $E4                     ; 2C6D
        pla                             ; 2C6F
        sta     $E3                     ; 2C70
        pla                             ; 2C72
        sta     $E2                     ; 2C73
        pla                             ; 2C75
        sta     $E8                     ; 2C76
        pla                             ; 2C78
        sta     $E7                     ; 2C79
        pla                             ; 2C7B
        sta     $E6                     ; 2C7C
        pla                             ; 2C7E
        tay                             ; 2C7F
        pla                             ; 2C80
        tax                             ; 2C81
        pla                             ; 2C82
        rti                             ; 2C83

; Прерывание клавиатуры (VKEYBD).
KbdIRQ:
        lda     KBCODE                  ; 2C84
        sta     $B8                     ; 2C87
        lda     #$FF                    ; 2C89
        sta     $B9                     ; 2C8B
        pla                             ; 2C8D
        rti                             ; 2C8E
L2C8F:
        lda     $D4                     ; 2C8F
        bne     L2CFF                   ; 2C91
        lda     $86                     ; 2C93
        bne     L2CFF                   ; 2C95
        ldx     #$00                    ; 2C97
        lda     $B9                     ; 2C99
        beq     L2CFF                   ; 2C9B
        lda     $97                     ; 2C9D
        bne     L2CFF                   ; 2C9F
        lda     $9B                     ; 2CA1
        bne     L2CFF                   ; 2CA3
        lda     $B0                     ; 2CA5
        beq     L2CFF                   ; 2CA7
        lda     $D1                     ; 2CA9
        cmp     #$02                    ; 2CAB
        beq     L2CB3                   ; 2CAD
        cmp     #$00                    ; 2CAF
        bne     L2CFF                   ; 2CB1
L2CB3:
        lda     $AE                     ; 2CB3
        and     #$7F                    ; 2CB5
        cmp     #$1A                    ; 2CB7
        beq     L2CFF                   ; 2CB9
        cmp     #$1B                    ; 2CBB
        beq     L2CFF                   ; 2CBD
        cmp     #$1C                    ; 2CBF
        beq     L2CFF                   ; 2CC1
        cmp     #$1D                    ; 2CC3
        beq     L2CFF                   ; 2CC5
        cmp     #$7B                    ; 2CC7
        beq     L2CFF                   ; 2CC9
        cmp     #$7C                    ; 2CCB
        beq     L2CFF                   ; 2CCD
        cmp     #$7D                    ; 2CCF
        beq     L2CFF                   ; 2CD1
        cmp     #$7E                    ; 2CD3
        beq     L2CFF                   ; 2CD5
        cmp     #$43                    ; 2CD7
        beq     L2CFF                   ; 2CD9
        cmp     #$44                    ; 2CDB
        beq     L2CFF                   ; 2CDD
        cmp     #$07                    ; 2CDF
        bcc     L2CFF                   ; 2CE1
        lda     $B8                     ; 2CE3
        cmp     #$1C                    ; 2CE5
        bne     L2CEA                   ; 2CE7
        rts                             ; 2CE9
L2CEA:
        cmp     #$3A                    ; 2CEA
        bne     L2CF1                   ; 2CEC
        jsr     L2D04                   ; 2CEE
L2CF1:
        cmp     #$21                    ; 2CF1
        bne     L2CF8                   ; 2CF3
        jsr     L2F57                   ; 2CF5
L2CF8:
        cmp     #$38                    ; 2CF8
        bne     L2CFF                   ; 2CFA
        jsr     L2D3D                   ; 2CFC
L2CFF:
        lda     #$00                    ; 2CFF
        sta     $B9                     ; 2D01
        rts                             ; 2D03
L2D04:
        pha                             ; 2D04
        lda     $BE                     ; 2D05
        bne     L2D3B                   ; 2D07
        lda     $CC                     ; 2D09
        beq     L2D3B                   ; 2D0B
        lda     $B0                     ; 2D0D
        beq     L2D3B                   ; 2D0F
        ldy     #$00                    ; 2D11
        lda     ($B2),y                 ; 2D13
        bne     L2D3B                   ; 2D15
        lda     #$7F                    ; 2D17
        sta     ($B2),y                 ; 2D19
        lda     #$80                    ; 2D1B
        sta     $BE                     ; 2D1D
        lda     #$12                    ; 2D1F
        sta     $DB                     ; 2D21
        lda     #$FF                    ; 2D23
        sta     $C3                     ; 2D25
        dec     $CC                     ; 2D27
        lda     $B2                     ; 2D29
        sta     $BF                     ; 2D2B
        lda     $B3                     ; 2D2D
        sta     $C0                     ; 2D2F
        lda     $66                     ; 2D31
        sta     $C1                     ; 2D33
        lda     $6A                     ; 2D35
        sta     $C2                     ; 2D37
        ldx     #$06                    ; 2D39
L2D3B:
        pla                             ; 2D3B
        rts                             ; 2D3C
L2D3D:
        pha                             ; 2D3D
        lda     $CD                     ; 2D3E
        beq     L2D52                   ; 2D40
        lda     $D8                     ; 2D42
        bne     L2D52                   ; 2D44
        dec     $CD                     ; 2D46
        ldx     #$1E                    ; 2D48
        lda     #$FF                    ; 2D4A
        sta     $D8                     ; 2D4C
        lda     #$17                    ; 2D4E
        sta     $DC                     ; 2D50
L2D52:
        pla                             ; 2D52
        rts                             ; 2D53
L2D54:
        lda     $4000                   ; 2D54
        beq     L2D9A                   ; 2D57
        lda     $60                     ; 2D59
        and     #$03                    ; 2D5B
        bne     L2D9A                   ; 2D5D
        ldx     $BC                     ; 2D5F
        bne     L2D82                   ; 2D61
        ldy     $D3                     ; 2D63
        beq     L2D9A                   ; 2D65
        ldy     $AB                     ; 2D67
        cpy     #$78                    ; 2D69
        bne     L2D9A                   ; 2D6B
        iny                             ; 2D6D
        sty     $E2                     ; 2D6E
        ldy     $AC                     ; 2D70
        cpy     #$56                    ; 2D72
        bne     L2D9A                   ; 2D74
        sty     $E3                     ; 2D76
        ldy     #$00                    ; 2D78
        lda     #$DC                    ; 2D7A
        sta     ($E2),y                 ; 2D7C
        inc     $D3                     ; 2D7E
        ldx     #$17                    ; 2D80
L2D82:
        lda     D2D9B,x                 ; 2D82
        sta     $E2                     ; 2D85
        dex                             ; 2D87
        lda     D2D9B,x                 ; 2D88
        sta     $E3                     ; 2D8B
        lda     #$E5                    ; 2D8D
        ldy     #$00                    ; 2D8F
        sta     ($E2),y                 ; 2D91
        cpx     #$00                    ; 2D93
        beq     L2D98                   ; 2D95
        dex                             ; 2D97
L2D98:
        stx     $BC                     ; 2D98
L2D9A:
        rts                             ; 2D9A
D2D9B:
        .byte   $51,$99,$52,$01,$52,$69,$52,$D1 ; 2D9B
        .byte   $53,$39,$53,$A1,$54,$09,$54,$71 ; 2DA3
        .byte   $54,$D9,$55,$41,$55,$A9,$56,$11 ; 2DAB
L2DB3:
        lda     $4000                   ; 2DB3
        beq     L2DFE                   ; 2DB6
        lda     $60                     ; 2DB8
        and     #$03                    ; 2DBA
        bne     L2DFE                   ; 2DBC
        ldx     $BD                     ; 2DBE
        bne     L2DE7                   ; 2DC0
        ldy     $AB                     ; 2DC2
        cpy     #$A4                    ; 2DC4
        bne     L2DFE                   ; 2DC6
        sty     $E2                     ; 2DC8
        ldy     $AC                     ; 2DCA
        cpy     #$82                    ; 2DCC
        bne     L2DFE                   ; 2DCE
        sty     $E3                     ; 2DD0
        ldx     $DF                     ; 2DD2
        bne     L2DE5                   ; 2DD4
        ldx     #$04                    ; 2DD6
        stx     $DF                     ; 2DD8
        sed                             ; 2DDA
        clc                             ; 2DDB
        lda     D34FD                   ; 2DDC
        adc     #$06                    ; 2DDF
        sta     D34FD                   ; 2DE1
        cld                             ; 2DE4
L2DE5:
        ldx     #$2F                    ; 2DE5
L2DE7:
        lda     D2DFF,x                 ; 2DE7
        sta     $E2                     ; 2DEA
        dex                             ; 2DEC
        lda     D2DFF,x                 ; 2DED
        sta     $E3                     ; 2DF0
        lda     #$00                    ; 2DF2
        tay                             ; 2DF4
        sta     ($E2),y                 ; 2DF5
        cpx     #$00                    ; 2DF7
        beq     L2DFC                   ; 2DF9
        dex                             ; 2DFB
L2DFC:
        stx     $BD                     ; 2DFC
L2DFE:
        rts                             ; 2DFE
D2DFF:
        .byte   $82,$30,$82,$98,$82,$31,$82,$99 ; 2DFF
        .byte   $82,$32,$82,$9A,$82,$33,$82,$9B ; 2E07
        .byte   $82,$34,$82,$9C,$82,$35,$82,$9D ; 2E0F
        .byte   $82,$36,$82,$9E,$82,$37,$82,$9F ; 2E17
        .byte   $82,$38,$82,$A0,$82,$39,$82,$A1 ; 2E1F
        .byte   $82,$3A,$82,$A2,$82,$3B,$82,$A3 ; 2E27
L2E2F:
        ldy     $BE                     ; 2E2F
        beq     L2EAB                   ; 2E31
        jsr     L28F7                   ; 2E33
        ldy     $BE                     ; 2E36
        dey                             ; 2E38
        sty     $BE                     ; 2E39
        bne     L2EAB                   ; 2E3B
        ldy     $BF                     ; 2E3D
        iny                             ; 2E3F
        sty     $E2                     ; 2E40
        ldy     $C0                     ; 2E42
        sty     $E3                     ; 2E44
        ldy     #$00                    ; 2E46
        lda     ($E2),y                 ; 2E48
        cmp     #$1E                    ; 2E4A
        beq     L2E5F                   ; 2E4C
        lda     $E2                     ; 2E4E
        sec                             ; 2E50
        sbc     #$04                    ; 2E51
        sta     $E2                     ; 2E53
        bcs     L2E59                   ; 2E55
        dec     $E3                     ; 2E57
L2E59:
        lda     ($E2),y                 ; 2E59
        cmp     #$1E                    ; 2E5B
        bne     L2E78                   ; 2E5D
L2E5F:
        ldy     #$02                    ; 2E5F
        lda     #$00                    ; 2E61
L2E63:
        sta     ($E2),y                 ; 2E63
        dey                             ; 2E65
        bpl     L2E63                   ; 2E66
        lda     $E2                     ; 2E68
        sec                             ; 2E6A
        sbc     #$67                    ; 2E6B
        sta     $E2                     ; 2E6D
        bcs     L2E73                   ; 2E6F
        dec     $E3                     ; 2E71
L2E73:
        ldy     #$00                    ; 2E73
        tya                             ; 2E75
        sta     ($E2),y                 ; 2E76
L2E78:
        tya                             ; 2E78
        sta     ($BF),y                 ; 2E79
        jsr     L2909                   ; 2E7B
        lda     $66                     ; 2E7E
        cmp     $C1                     ; 2E80
        bcc     L2E8A                   ; 2E82
        sec                             ; 2E84
        sbc     $C1                     ; 2E85
        jmp     L2E8F                   ; 2E87
L2E8A:
        lda     $C1                     ; 2E8A
        sec                             ; 2E8C
        sbc     $66                     ; 2E8D
L2E8F:
        cmp     #$0D                    ; 2E8F
        bcs     L2EAB                   ; 2E91
        lda     $6A                     ; 2E93
        cmp     $C2                     ; 2E95
        bcc     L2E9F                   ; 2E97
        sec                             ; 2E99
        sbc     $C2                     ; 2E9A
        jmp     L2EA4                   ; 2E9C
L2E9F:
        lda     $C2                     ; 2E9F
        sec                             ; 2EA1
        sbc     $6A                     ; 2EA2
L2EA4:
        cmp     #$14                    ; 2EA4
        bcs     L2EAB                   ; 2EA6
        jmp     L11EE                   ; 2EA8
L2EAB:
        rts                             ; 2EAB
L2EAC:
        ldy     $B2                     ; 2EAC
        sty     $E2                     ; 2EAE
        ldy     $B3                     ; 2EB0
        sty     $E3                     ; 2EB2
        ldy     #$00                    ; 2EB4
        lda     ($E2),y                 ; 2EB6
        beq     L2F31                   ; 2EB8
        cmp     #$EA                    ; 2EBA
        beq     L2ECB                   ; 2EBC
        cmp     #$6A                    ; 2EBE
        bne     L2F31                   ; 2EC0
        lda     $CE                     ; 2EC2
        beq     L2F31                   ; 2EC4
        dec     $CE                     ; 2EC6
        jmp     L2ED1                   ; 2EC8
L2ECB:
        lda     $CF                     ; 2ECB
        beq     L2F31                   ; 2ECD
        dec     $CF                     ; 2ECF
L2ED1:
        lda     #$11                    ; 2ED1
        sta     $DB                     ; 2ED3
        ldx     #$04                    ; 2ED5
        ldy     #$00                    ; 2ED7
        lda     $E2                     ; 2ED9
        clc                             ; 2EDB
        adc     #$68                    ; 2EDC
        sta     $E2                     ; 2EDE
        bcc     L2EE4                   ; 2EE0
        inc     $E3                     ; 2EE2
L2EE4:
        lda     ($E2),y                 ; 2EE4
        cmp     #$6A                    ; 2EE6
        beq     L2EEE                   ; 2EE8
        cmp     #$EA                    ; 2EEA
        bne     L2EF1                   ; 2EEC
L2EEE:
        tya                             ; 2EEE
        sta     ($E2),y                 ; 2EEF
L2EF1:
        lda     $E2                     ; 2EF1
        sec                             ; 2EF3
        sbc     #$68                    ; 2EF4
        sta     $E2                     ; 2EF6
        bcs     L2EFC                   ; 2EF8
        dec     $E3                     ; 2EFA
L2EFC:
        dex                             ; 2EFC
        bpl     L2EE4                   ; 2EFD
        lda     $4000                   ; 2EFF
        beq     L2F31                   ; 2F02
        lda     $B3                     ; 2F04
        cmp     #$76                    ; 2F06
        bne     L2F31                   ; 2F08
        lda     $B2                     ; 2F0A
        cmp     #$66                    ; 2F0C
        beq     L2F14                   ; 2F0E
        cmp     #$CE                    ; 2F10
        bne     L2F31                   ; 2F12
L2F14:
        ldy     #$00                    ; 2F14
        ldx     #$24                    ; 2F16
L2F18:
        lda     D2F32,x                 ; 2F18
        sta     $E2                     ; 2F1B
        lda     L2F31,x                 ; 2F1D
        sta     $E3                     ; 2F20
        cpx     #$0D                    ; 2F22
        bcs     L2F2A                   ; 2F24
        lda     #$6A                    ; 2F26
        bne     L2F2B                   ; 2F28
L2F2A:
        tya                             ; 2F2A
L2F2B:
        sta     ($E2),y                 ; 2F2B
        dex                             ; 2F2D
        dex                             ; 2F2E
        bne     L2F18                   ; 2F2F
L2F31:
        rts                             ; 2F31
D2F32:
        .byte   $00,$77,$38,$77,$39,$77,$3A,$77 ; 2F32
        .byte   $3B,$77,$3C,$77,$3D,$75,$97,$75 ; 2F3A
        .byte   $FF,$76,$67,$76,$CF,$75,$9E,$76 ; 2F42
        .byte   $06,$76,$6E,$76,$D6,$75,$9F,$76 ; 2F4A
        .byte   $07,$76,$6F,$76,$D7     ; 2F52
L2F57:
        pha                             ; 2F57
        lda     $61                     ; 2F58
        cmp     #$02                    ; 2F5A
        bcc     L2F70                   ; 2F5C
        lda     $D0                     ; 2F5E
        bne     L2F70                   ; 2F60
        dec     $61                     ; 2F62
        dec     $61                     ; 2F64
        lda     #$80                    ; 2F66
        sta     $D0                     ; 2F68
        lda     #$00                    ; 2F6A
        sta     $A8                     ; 2F6C
        ldx     #$10                    ; 2F6E
L2F70:
        pla                             ; 2F70
        rts                             ; 2F71
L2F72:
        lda     $D0                     ; 2F72
        beq     L2F82                   ; 2F74
        dec     $D0                     ; 2F76
        bne     L2F7E                   ; 2F78
        lda     #$03                    ; 2F7A
        sta     $A8                     ; 2F7C
L2F7E:
        lda     $8A                     ; 2F7E
        bne     L2F83                   ; 2F80
L2F82:
        rts                             ; 2F82
L2F83:
        lda     $66                     ; 2F83
        cmp     $68                     ; 2F85
        bcc     L2F90                   ; 2F87
        sec                             ; 2F89
        sbc     $68                     ; 2F8A
        ldx     #$01                    ; 2F8C
        bne     L2F97                   ; 2F8E
L2F90:
        lda     $68                     ; 2F90
        sec                             ; 2F92
        sbc     $66                     ; 2F93
        ldx     #$00                    ; 2F95
L2F97:
        cmp     #$14                    ; 2F97
        bcc     L2FA3                   ; 2F99
        cpx     $9C                     ; 2F9B
        bne     L2FAB                   ; 2F9D
        cmp     #$3C                    ; 2F9F
        bcs     L2FAB                   ; 2FA1
L2FA3:
        lda     #<D1801                 ; 2FA3
        sta     $C8                     ; 2FA5
        lda     #>D1801                 ; 2FA7
        sta     $C9                     ; 2FA9
L2FAB:
        rts                             ; 2FAB
L2FAC:
        lda     $DF                     ; 2FAC
        bne     L2FBC                   ; 2FAE
        lda     $61                     ; 2FB0
        beq     L2FBC                   ; 2FB2
        lda     $60                     ; 2FB4
        and     #$7F                    ; 2FB6
        bne     L2FBC                   ; 2FB8
        dec     $61                     ; 2FBA
L2FBC:
        rts                             ; 2FBC
L2FBD:
        lda     $97                     ; 2FBD
        bne     L3015                   ; 2FBF
        lda     $D4                     ; 2FC1
        bne     L2FFC                   ; 2FC3
        lda     $AB                     ; 2FC5
        ldy     $AC                     ; 2FC7
        cmp     #$F1                    ; 2FC9
        bne     L2FE4                   ; 2FCB
        cpy     #$79                    ; 2FCD
        bne     L2FE4                   ; 2FCF
        lda     $CE                     ; 2FD1
        beq     L3015                   ; 2FD3
        dec     $CE                     ; 2FD5
        lda     $66                     ; 2FD7
        sec                             ; 2FD9
        sbc     #$0A                    ; 2FDA
        sta     $A7                     ; 2FDC
        jsr     L3016                   ; 2FDE
        jmp     L3015                   ; 2FE1
L2FE4:
        cmp     #$E4                    ; 2FE4
        bne     L3015                   ; 2FE6
        cpy     #$77                    ; 2FE8
        bne     L3015                   ; 2FEA
        lda     $CE                     ; 2FEC
        beq     L3015                   ; 2FEE
        dec     $CE                     ; 2FF0
        lda     $66                     ; 2FF2
        sta     $A7                     ; 2FF4
        jsr     L3016                   ; 2FF6
        jmp     L3015                   ; 2FF9
L2FFC:
        dec     $D4                     ; 2FFC
        bne     L3015                   ; 2FFE
        ldx     #$03                    ; 3000
        stx     $A8                     ; 3002
        lda     $A7                     ; 3004
        beq     L300C                   ; 3006
        sta     $66                     ; 3008
        sta     $67                     ; 300A
L300C:
        lda     #$00                    ; 300C
        sta     $9A                     ; 300E
        sta     $A7                     ; 3010
        jsr     L12FD                   ; 3012
L3015:
        rts                             ; 3015
L3016:
        jsr     L25BC                   ; 3016
        lda     #$18                    ; 3019
        sta     $77                     ; 301B
        lda     #$40                    ; 301D
        sta     $D4                     ; 301F
        ldx     #$00                    ; 3021
        stx     $66                     ; 3023
        stx     $67                     ; 3025
        inx                             ; 3027
        stx     $9A                     ; 3028
        rts                             ; 302A
L302B:
        lda     RANDOM                  ; 302B
        cmp     #$40                    ; 302E
        bcs     L3037                   ; 3030
        inc     $CD                     ; 3032
        jmp     L3042                   ; 3034
L3037:
        cmp     #$80                    ; 3037
        bcs     L3040                   ; 3039
        inc     $CC                     ; 303B
        jmp     L3042                   ; 303D
L3040:
        inc     $CB                     ; 3040
L3042:
        rts                             ; 3042
L3043:
        lda     $C9                     ; 3043
        beq     L3050                   ; 3045
        cmp     #$01                    ; 3047
        bne     L304E                   ; 3049
        jsr     L12A8                   ; 304B
L304E:
        dec     $C9                     ; 304E
L3050:
        rts                             ; 3050
L3051:
        lda     $DF                     ; 3051
        beq     L307D                   ; 3053
        cmp     #$04                    ; 3055
        bne     L3061                   ; 3057
        lda     #$80                    ; 3059
        sta     $BE                     ; 305B
        lda     #$12                    ; 305D
        sta     $DB                     ; 305F
L3061:
        lda     $8A                     ; 3061
        beq     L3068                   ; 3063
        jsr     L12A8                   ; 3065
L3068:
        lda     $83                     ; 3068
        beq     L306F                   ; 306A
        jsr     L25BC                   ; 306C
L306F:
        dec     $C6                     ; 306F
        lda     #$15                    ; 3071
        sta     $DC                     ; 3073
        lda     $60                     ; 3075
        bne     L307D                   ; 3077
        dec     $DF                     ; 3079
        beq     L307E                   ; 307B
L307D:
        rts                             ; 307D
L307E:
        lda     #$00                    ; 307E
        sta     NMIEN                   ; 3080
        sta     COLBK                   ; 3083
        ldx     #$07                    ; 3086
L3088:
        sta     HPOSP0,x                ; 3088
        sta     AUDF1,x                 ; 308B
        dex                             ; 308E
        bpl     L3088                   ; 308F
        lda     #$E0                    ; 3091
        sta     CHBASE                  ; 3093
        lda     #<DL_30BD               ; 3096
        sta     DLISTL                  ; 3098
        lda     #>DL_30BD               ; 309B
        sta     DLISTH                  ; 309D
        ldy     #$05                    ; 30A0
        ldx     #$00                    ; 30A2
L30A4:
        lda     VCOUNT                  ; 30A4
        beq     L30A4                   ; 30A7
        stx     COLPF2                  ; 30A9
        stx     COLPF3                  ; 30AC
L30AF:
        lda     VCOUNT                  ; 30AF
        bne     L30AF                   ; 30B2
        dex                             ; 30B4
        bne     L30A4                   ; 30B5
        dey                             ; 30B7
        bne     L30A4                   ; 30B8
        jmp     WARMSV                  ; 30BA тёплый перезапуск ОС
DL_30BD:
        .byte   $70,$70,$70,$70,$70,$70,$70,$70,$70,$70 ; 30BD 10 × 8 пустых строк
        .byte   $40                     ; 30C7 5 пустых строк
        .byte   $46                     ; 30C8 режим 6, LMS
        .word   D30DA
        .byte   $70                     ; 30CB 8 пустых строк
        .byte   $30                     ; 30CC 4 пустых строк
        .byte   $06                     ; 30CD режим 6
        .byte   $70                     ; 30CE 8 пустых строк
        .byte   $30                     ; 30CF 4 пустых строк
        .byte   $06                     ; 30D0 режим 6
        .byte   $70                     ; 30D1 8 пустых строк
        .byte   $30                     ; 30D2 4 пустых строк
        .byte   $06                     ; 30D3 режим 6
        .byte   $70                     ; 30D4 8 пустых строк
        .byte   $30                     ; 30D5 4 пустых строк
        .byte   $06                     ; 30D6 режим 6
        .byte   $41                     ; 30D7 JVB
        .word   DL_30BD
D30DA:
        .byte   $80,$80,$80,$80,$B9,$EF,$F5,$80 ; 30DA
        .byte   $E1,$F2,$E5,$80,$EE,$EF,$F7,$80 ; 30E2
        .byte   $EF,$EE,$E5,$80,$80,$80,$80,$80 ; 30EA
        .byte   $80,$80,$80,$80,$EF,$E6,$80,$F4 ; 30F2
        .byte   $E8,$E5,$80,$F3,$EB,$E9,$EC,$EC ; 30FA
        .byte   $E6,$F5,$EC,$80,$80,$80,$80,$80 ; 3102
        .byte   $80,$80,$80,$80,$E1,$EE,$E4,$80 ; 310A
        .byte   $F4,$E8,$E5,$80,$E2,$F2,$E1,$F6 ; 3112
        .byte   $E5,$80,$F7,$E8,$EF,$80,$80,$80 ; 311A
        .byte   $80,$80,$80,$80,$E8,$E1,$F6,$E5 ; 3122
        .byte   $80,$F2,$E5,$E1,$E3,$E8,$E5,$E4 ; 312A
        .byte   $80,$F4,$E8,$E5,$80,$80,$80,$80 ; 3132
        .byte   $80,$80,$80,$80,$A8,$E9,$E4,$E4 ; 313A
        .byte   $E5,$EE,$80,$B4,$F2,$E5,$E1,$F3 ; 3142
        .byte   $F5,$F2,$E5,$8E,$80,$80,$80,$80 ; 314A
L3152:
        lda     $4000                   ; 3152
        bne     L3173                   ; 3155
        lda     $D4                     ; 3157
        bne     L3173                   ; 3159
        ldx     $70                     ; 315B
        ldy     $6F                     ; 315D
        lda     $60                     ; 315F
        and     #$01                    ; 3161
        beq     L31B7                   ; 3163
        lda     #$00                    ; 3165
        sta     $DE                     ; 3167
        lda     $AD                     ; 3169
        cmp     #$44                    ; 316B
        beq     L3174                   ; 316D
        cmp     #$43                    ; 316F
        beq     L3174                   ; 3171
L3173:
        rts                             ; 3173
L3174:
        lda     $7B                     ; 3174
        and     #$0C                    ; 3176
        eor     #$0C                    ; 3178
        bne     L3173                   ; 317A
        lda     $97                     ; 317C
        bne     L3173                   ; 317E
        lda     $7B                     ; 3180
        and     #$03                    ; 3182
        eor     #$03                    ; 3184
        beq     L3173                   ; 3186
        jsr     L12FD                   ; 3188
        lda     #$01                    ; 318B
        sta     $DE                     ; 318D
        ldx     $70                     ; 318F
        lda     $7B                     ; 3191
        ror     a                       ; 3193
        bcc     L31A8                   ; 3194
        ror     a                       ; 3196
        bcs     L3173                   ; 3197
        dex                             ; 3199
        bpl     L31B7                   ; 319A
        cpy     #$8E                    ; 319C
        bcs     L3173                   ; 319E
        iny                             ; 31A0
        jsr     L3204                   ; 31A1
        ldx     #$07                    ; 31A4
        bne     L31B7                   ; 31A6
L31A8:
        inx                             ; 31A8
        cpx     #$08                    ; 31A9
        bne     L31B7                   ; 31AB
        cpy     #$0A                    ; 31AD
        beq     L3173                   ; 31AF
        dey                             ; 31B1
        jsr     L3204                   ; 31B2
        ldx     #$00                    ; 31B5
L31B7:
        ldy     #$00                    ; 31B7
        stx     $70                     ; 31B9
L31BB:
        lda     D323B,x                 ; 31BB
        sta     D3E00,y                 ; 31BE
        lda     D3243,x                 ; 31C1
        sta     D3E08,y                 ; 31C4
        lda     D324B,x                 ; 31C7
        sta     D3E10,y                 ; 31CA
        lda     D3253,x                 ; 31CD
        sta     D3E18,y                 ; 31D0
        lda     D325B,x                 ; 31D3
        sta     D3E20,y                 ; 31D6
        lda     D3263,x                 ; 31D9
        sta     D3E28,y                 ; 31DC
        lda     D326B,x                 ; 31DF
        sta     D3E30,y                 ; 31E2
        lda     D3273,x                 ; 31E5
        sta     D3E38,y                 ; 31E8
        lda     D327B,x                 ; 31EB
        sta     D3E40,y                 ; 31EE
        lda     D3283,x                 ; 31F1
        sta     D3E48,y                 ; 31F4
        lda     D328B,x                 ; 31F7
        sta     D3E50,y                 ; 31FA
        inx                             ; 31FD
        iny                             ; 31FE
        cpy     #$08                    ; 31FF
        bne     L31BB                   ; 3201
        rts                             ; 3203
L3204:
        sty     $6F                     ; 3204
        tya                             ; 3206
        asl     a                       ; 3207
        sta     $E4                     ; 3208
        lda     #$BC                    ; 320A
        adc     #$00                    ; 320C
        sta     $E5                     ; 320E
        ldy     #$0D                    ; 3210
        ldx     #$00                    ; 3212
L3214:
        lda     ($E4),y                 ; 3214
        sta     $E3                     ; 3216
        dey                             ; 3218
        lda     ($E4),y                 ; 3219
        sta     $E2                     ; 321B
        dey                             ; 321D
        sty     $E7                     ; 321E
        ldy     #$19                    ; 3220
        lda     D329A,x                 ; 3222
        sta     ($E2),y                 ; 3225
        iny                             ; 3227
        lda     D32A1,x                 ; 3228
        sta     ($E2),y                 ; 322B
        iny                             ; 322D
        lda     D32A8,x                 ; 322E
        sta     ($E2),y                 ; 3231
        inx                             ; 3233
        ldy     $E7                     ; 3234
        cpy     #$FF                    ; 3236
        bne     L3214                   ; 3238
        rts                             ; 323A
D323B:
        .byte   $0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C ; 323B
D3243:
        .byte   $0C,$0C,$0C,$0C,$0C,$0C,$0C,$EA ; 3243
D324B:
        .byte   $EA,$00,$00,$00,$00,$00,$00,$00 ; 324B
D3253:
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 3253
D325B:
        .byte   $00,$FF,$FF,$CC,$FF,$00,$00,$00 ; 325B
D3263:
        .byte   $00,$00,$00,$00,$00,$00,$00,$3F ; 3263
D326B:
        .byte   $FF,$EC,$CC,$EC,$CC,$EC,$CC,$EC ; 326B
D3273:
        .byte   $CC,$EC,$CC,$EC,$CC,$EC,$CC,$EC ; 3273
D327B:
        .byte   $CC,$EC,$CC,$EC,$CC,$EC,$CC,$EC ; 327B
D3283:
        .byte   $CC,$FF,$FF,$FC,$3F,$00,$00,$00 ; 3283
D328B:
        .byte   $00,$00,$00,$00,$00,$00,$00,$FF ; 328B
        .byte   $00,$00,$00,$00,$00,$00,$00 ; 3293
D329A:
        .byte   $00,$49,$48,$47,$46,$45,$00 ; 329A
D32A1:
        .byte   $00,$44,$43,$00,$42,$41,$40 ; 32A1
D32A8:
        .byte   $00,$44,$43,$00,$00,$4A,$00 ; 32A8
L32AF:
        lda     $BE                     ; 32AF
        cmp     #$01                    ; 32B1
        bne     L32B9                   ; 32B3
        lda     #$40                    ; 32B5
        sta     $C4                     ; 32B7
L32B9:
        ldx     $C4                     ; 32B9
        beq     L32C9                   ; 32BB
        dex                             ; 32BD
        stx     $C4                     ; 32BE
        txa                             ; 32C0
        and     #$07                    ; 32C1
        tax                             ; 32C3
        lda     D32CA,x                 ; 32C4
        sta     $C5                     ; 32C7
L32C9:
        rts                             ; 32C9
D32CA:
        .byte   $00,$0F,$0F,$00,$08,$0F,$08,$00 ; 32CA
L32D2:
        ldx     $CA                     ; 32D2
        beq     L32EC                   ; 32D4
        lda     $AC                     ; 32D6
        cmp     D3403,x                 ; 32D8
        bne     L32EB                   ; 32DB
        lda     D3402,x                 ; 32DD
        cmp     $AB                     ; 32E0
        bcs     L32EB                   ; 32E2
        clc                             ; 32E4
        adc     #$03                    ; 32E5
        cmp     $AB                     ; 32E7
        bcs     L32EC                   ; 32E9
L32EB:
        rts                             ; 32EB
L32EC:
        lda     #$00                    ; 32EC
        sta     NMIEN                   ; 32EE
        sta     COLBK                   ; 32F1
        ldx     #$07                    ; 32F4
L32F6:
        sta     HPOSP0,x                ; 32F6
        sta     AUDF1,x                 ; 32F9
        dex                             ; 32FC
        bpl     L32F6                   ; 32FD
        lda     #$E0                    ; 32FF
        sta     CHBASE                  ; 3301
        lda     #<DL_343E               ; 3304
        sta     DLISTL                  ; 3306
        lda     #>DL_343E               ; 3309
        sta     DLISTH                  ; 330B
        ldy     #$40                    ; 330E
        lda     #$00                    ; 3310
L3312:
        sta     D3477,y                 ; 3312
        dey                             ; 3315
        bpl     L3312                   ; 3316
        lda     $CA                     ; 3318
        asl     a                       ; 331A
        asl     a                       ; 331B
        tax                             ; 331C
        ldy     #$00                    ; 331D
L331F:
        lda     D340E,x                 ; 331F
        sta     D3477,y                 ; 3322
        inx                             ; 3325
        iny                             ; 3326
        cpy     #$08                    ; 3327
        bne     L331F                   ; 3329
        lda     $CA                     ; 332B
        beq     L334F                   ; 332D
        inc     $CB                     ; 332F
        lsr     a                       ; 3331
        tay                             ; 3332
        sed                             ; 3333
        clc                             ; 3334
        adc     D34FD                   ; 3335
        sta     D34FD                   ; 3338
        cld                             ; 333B
        lda     D0B32,y                 ; 333C
        ora     #$80                    ; 333F
        sta     D34BD                   ; 3341
        ldx     #$2F                    ; 3344
L3346:
        lda     D34B8,x                 ; 3346
        sta     D3488,x                 ; 3349
        dex                             ; 334C
        bpl     L3346                   ; 334D
L334F:
        lda     $CA                     ; 334F
        cmp     #$04                    ; 3351
        bne     L3399                   ; 3353
        lda     VVBLKD                  ; 3355
        sta     VVBLKI                  ; 3358
        lda     VVBLKD+1                ; 335B
        sta     VVBLKI+1                ; 335E
        cli                             ; 3361
        lda     #$40                    ; 3362
        sta     NMIEN                   ; 3364

; Загрузка оверлея 2.
        ldx     #$02                    ; 3367
        jsr     HS_LoadOverlay          ; 3369
        ldx     #$04                    ; 336C
        nop                             ; 336E вероятно, заглушка Homesoft вместо дисковой загрузки
        nop                             ; 336F
        nop                             ; 3370
        sei                             ; 3371
        jsr     L33EE                   ; 3372
        jsr     L12A8                   ; 3375
        jsr     L1297                   ; 3378
        lda     #<D0B68                 ; 337B
        sta     $90                     ; 337D
        lda     #>D0B68                 ; 337F
        sta     $91                     ; 3381
        lda     #<VBI                   ; 3383
        sta     VVBLKI                  ; 3385
        lda     #>VBI                   ; 3388
        sta     VVBLKI+1                ; 338A
        ldx     #$13                    ; 338D
L338F:
        lda     D2A78,x                 ; 338F
        sta     $61,x                   ; 3392
        dex                             ; 3394
        bpl     L338F                   ; 3395
        bmi     L33B1                   ; 3397
L3399:
        ldx     #$00                    ; 3399
L339B:
        lda     VCOUNT                  ; 339B
        beq     L339B                   ; 339E
        txa                             ; 33A0
        tay                             ; 33A1
L33A2:
        sty     COLPF3                  ; 33A2
        sta     WSYNC                   ; 33A5
        iny                             ; 33A8
        lda     VCOUNT                  ; 33A9
        bne     L33A2                   ; 33AC
        dex                             ; 33AE
        bne     L339B                   ; 33AF
L33B1:
        inc     $CA                     ; 33B1
        inc     $CA                     ; 33B3
        jsr     L12FD                   ; 33B5
        lda     #<D3500                 ; 33B8
        sta     $E2                     ; 33BA
        lda     #>D3500                 ; 33BC
        sta     $E3                     ; 33BE
        ldx     #$01                    ; 33C0
        lda     #$02                    ; 33C2
        sta     $E6                     ; 33C4

; Контрольная сумма кода от $3500; при несовпадении — вечный цикл.
        lda     #$00                    ; 33C6
        tay                             ; 33C8
        clc                             ; 33C9
L33CA:
        adc     ($E2),y                 ; 33CA
        iny                             ; 33CC
        bne     L33D1                   ; 33CD
        inc     $E3                     ; 33CF
L33D1:
        dex                             ; 33D1
        bne     L33CA                   ; 33D2
        dec     $E6                     ; 33D4
        bpl     L33CA                   ; 33D6
L33D8:
        cmp     #$38                    ; 33D8
        beq     L33DE                   ; 33DA
        bne     L33D8                   ; 33DC
L33DE:
        lda     #<DL_Game               ; 33DE
        sta     DLISTL                  ; 33E0
        lda     #>DL_Game               ; 33E3
        sta     DLISTH                  ; 33E5
        lda     #$C0                    ; 33E8
        sta     NMIEN                   ; 33EA
        rts                             ; 33ED
L33EE:
        ldx     #$07                    ; 33EE
L33F0:
        lda     D33FA,x                 ; 33F0
        sta     D3C60,x                 ; 33F3
        dex                             ; 33F6
        bpl     L33F0                   ; 33F7
        rts                             ; 33F9
D33FA:
        .byte   $3C,$FF,$00,$FF,$FF,$00,$FF,$3C ; 33FA
D3402:
        .byte   $00                     ; 3402
D3403:
        .byte   $00,$CA,$80,$31,$91,$41,$5A,$BF ; 3403
        .byte   $7E,$89,$91             ; 340B
D340E:
        .byte   $E5,$EC,$E5,$F6,$E1,$F4,$EF,$F2 ; 340E
        .byte   $00,$F2,$EF,$F0,$E5,$F3,$00,$00 ; 3416
        .byte   $00,$E6,$E1,$EC,$EC,$F3,$00,$00 ; 341E
        .byte   $00,$F3,$E8,$E1,$E6,$F4,$00,$00 ; 3426
        .byte   $F0,$F9,$F2,$E1,$ED,$E9,$E4,$00 ; 342E
        .byte   $F4,$F2,$E5,$E1,$F3,$F5,$F2,$E5 ; 3436
DL_343E:
        .byte   $70,$70,$70,$70,$70,$70,$70,$70,$70,$70 ; 343E 10 × 8 пустых строк
        .byte   $40                     ; 3448 5 пустых строк
        .byte   $46                     ; 3449 режим 6, LMS
        .word   D3457
        .byte   $70                     ; 344C 8 пустых строк
        .byte   $30                     ; 344D 4 пустых строк
        .byte   $07                     ; 344E режим 7
        .byte   $70                     ; 344F 8 пустых строк
        .byte   $50                     ; 3450 6 пустых строк
        .byte   $06                     ; 3451 режим 6
        .byte   $30                     ; 3452 4 пустых строк
        .byte   $06                     ; 3453 режим 6
        .byte   $41                     ; 3454 JVB
        .word   DL_343E
D3457:
        .byte   $80,$80,$80,$80,$AE,$AF,$B7,$80 ; 3457
        .byte   $A5,$AE,$B4,$A5,$B2,$A9,$AE,$A7 ; 345F
        .byte   $80,$B4,$A8,$A5,$80,$80,$80,$80 ; 3467
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 346F
D3477:
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 3477
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 347F
        .byte   $00                     ; 3487
D3488:
        .res    48, $00                 ; 3488
D34B8:
        .byte   $80,$80,$80,$80,$80     ; 34B8
D34BD:
        .byte   $93,$AF,$AF,$AF,$AF,$80,$B0,$AF ; 34BD
        .byte   $A9,$AE,$B4,$B3,$80,$80,$80,$80 ; 34C5
        .byte   $80,$80,$80,$80,$80,$80,$A1,$AE ; 34CD
        .byte   $A4,$80,$91,$80,$AC,$A9,$A6,$A5 ; 34D5
        .byte   $80,$A2,$AF,$AE,$B5,$B3,$80,$80 ; 34DD
        .byte   $80,$80,$80,$00,$00,$00,$00,$00 ; 34E5
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 34ED
        .byte   $00,$00,$00,$00,$00     ; 34F5
D34FA:
        .byte   $00,$00,$00             ; 34FA
D34FD:
        .byte   $00                     ; 34FD
D34FE:
        .byte   $00                     ; 34FE
D34FF:
        .byte   $00                     ; 34FF
D3500:
        .byte   $4C,$92,$40             ; 3500

; Вход после загрузки XEX (DOSINI): заставка, рекорд, ожидание START.
Title:
        lda     VVBLKD                  ; 3503
        sta     VVBLKI                  ; 3506
        lda     VVBLKD+1                ; 3509
        sta     VVBLKI+1                ; 350C
        lda     #$00                    ; 350F
        sta     SOUNDR                  ; 3511
        sta     POKMSK                  ; 3513
        sta     IRQEN                   ; 3515
        ldx     #$00                    ; 3518
L351A:
        lda     D34FD,x                 ; 351A
        cmp     D34FA,x                 ; 351D
        bcc     L3559                   ; 3520
        beq     L3526                   ; 3522
        bcs     L352D                   ; 3524
L3526:
        inx                             ; 3526
        cpx     #$03                    ; 3527
        bne     L351A                   ; 3529
        beq     L3559                   ; 352B
L352D:
        ldx     #$00                    ; 352D
        stx     $83                     ; 352F
        ldy     #$00                    ; 3531
L3533:
        lda     D34FD,x                 ; 3533
        sta     D34FA,x                 ; 3536
        pha                             ; 3539
        lsr     a                       ; 353A
        lsr     a                       ; 353B
        lsr     a                       ; 353C
        lsr     a                       ; 353D
        tax                             ; 353E
        lda     Digits,x                ; 353F
        sta     D3B37,y                 ; 3542
        iny                             ; 3545
        pla                             ; 3546
        and     #$0F                    ; 3547
        tax                             ; 3549
        lda     Digits,x                ; 354A
        sta     D3B37,y                 ; 354D
        iny                             ; 3550
        inc     $83                     ; 3551
        ldx     $83                     ; 3553
        cpx     #$03                    ; 3555
        bne     L3533                   ; 3557
L3559:
        jsr     L360F                   ; 3559
        jsr     L35C3                   ; 355C
        lda     #<TitleText2            ; 355F
        sta     D39D7+1                 ; 3561
        lda     #>TitleText2            ; 3564
        sta     D39D7+2                 ; 3566
L3569:
        lda     VCOUNT                  ; 3569
        bne     L3569                   ; 356C
        jsr     L3637                   ; 356E
        lda     CONSOL                  ; 3571
        and     #$01                    ; 3574
        beq     L357D                   ; 3576
        lda     TRIG0                   ; 3578
        bne     L3580                   ; 357B
L357D:
        jmp     L3588                   ; 357D
L3580:
        lda     VCOUNT                  ; 3580
        bne     L3569                   ; 3583
        jmp     L3580                   ; 3585
L3588:
        lda     D3B7E                   ; 3588
        bne     L35BB                   ; 358B
        lda     #$10                    ; 358D обход ProtCheck
        sta     $4077                   ; 358F
        jmp     L35B3                   ; 3592

; Проверка защиты: в этой версии обойдена (JMP $35B3 выше).
ProtCheck:
        ldx     #$67                    ; 3595
        lda     #$01                    ; 3597
        sta     $86                     ; 3599
        lda     #$00                    ; 359B
        tay                             ; 359D
        clc                             ; 359E
L359F:
        adc     ($84),y                 ; 359F
        iny                             ; 35A1
        bne     L35A6                   ; 35A2
        inc     $85                     ; 35A4
L35A6:
        dex                             ; 35A6
        bne     L359F                   ; 35A7
        dec     $86                     ; 35A9
        bpl     L359F                   ; 35AB
        cmp     #$55                    ; 35AD
        beq     L35B3                   ; 35AF
        bne     L3588                   ; 35B1
L35B3:
        ldx     #$02                    ; 35B3
        stx     D3B7E                   ; 35B5
        jsr     $4000                   ; 35B8 здесь RTS, записанный загрузчиком XEX
L35BB:
        lda     #$00                    ; 35BB
        sta     COLDST                  ; 35BD
        jmp     Start                   ; 35C0
L35C3:
        sta     D3B7B                   ; 35C3
        sty     D3B7C                   ; 35C6
        stx     D3B7D                   ; 35C9
        lda     VCOUNT                  ; 35CC
        bne     L35C3                   ; 35CF
        lda     #$00                    ; 35D1
        sta     NMIEN                   ; 35D3
        lda     #$22                    ; 35D6
        sta     DMACTL                  ; 35D8
        lda     #<DL_Title              ; 35DB
        sta     DLISTL                  ; 35DD
        lda     #>DL_Title              ; 35E0
        sta     DLISTH                  ; 35E2
        lda     #$90                    ; 35E5
        sta     COLBK                   ; 35E7
        lda     #$C5                    ; 35EA
        sta     COLPF0                  ; 35EC
        lda     #<L25EB                 ; 35EF
        sta     COLPF1                  ; 35F1
        lda     #>L25EB                 ; 35F4
        sta     COLPF2                  ; 35F6
        lda     VVBLKD                  ; 35F9
        sta     VVBLKI                  ; 35FC
        lda     VVBLKD+1                ; 35FF
        sta     VVBLKI+1                ; 3602
        lda     D3B7B                   ; 3605
        ldy     D3B7C                   ; 3608
        ldx     D3B7D                   ; 360B
        rts                             ; 360E
L360F:
        lda     #<D3753                 ; 360F
        sta     $8F                     ; 3611
        lda     #>D3753                 ; 3613
        sta     $90                     ; 3615
        ldx     #$01                    ; 3617
        stx     $8E                     ; 3619
        ldx     #$01                    ; 361B
        stx     $8A                     ; 361D
        stx     $8B                     ; 361F
        stx     $8C                     ; 3621
        stx     $8D                     ; 3623
        ldx     #$03                    ; 3625
        stx     SKCTL                   ; 3627
        ldx     #$08                    ; 362A
        lda     #$00                    ; 362C
L362E:
        sta     AUDF1,x                 ; 362E
        sta     $91,x                   ; 3631
        dex                             ; 3633
        bpl     L362E                   ; 3634
        rts                             ; 3636
L3637:
        lda     #$00                    ; 3637
        sta     AUDCTL                  ; 3639
        lda     #$03                    ; 363C
        sta     SKCTL                   ; 363E
        dec     $8E                     ; 3641
        bne     L3665                   ; 3643
        lda     #$04                    ; 3645
        sta     $8E                     ; 3647
        dec     $8A                     ; 3649
        bne     L3650                   ; 364B
        jsr     L369B                   ; 364D
L3650:
        dec     $8B                     ; 3650
        bne     L3657                   ; 3652
        jsr     L369B                   ; 3654
L3657:
        dec     $8C                     ; 3657
        bne     L365E                   ; 3659
        jsr     L369B                   ; 365B
L365E:
        dec     $8D                     ; 365E
        bne     L3665                   ; 3660
        jsr     L369B                   ; 3662
L3665:
        dec     $89                     ; 3665
        bpl     L369A                   ; 3667
        lda     #$04                    ; 3669
        sta     $89                     ; 366B
        ldy     #$00                    ; 366D
L366F:
        lda     a:$008A,y               ; 366F
        cmp     #$09                    ; 3672
        bcs     L3695                   ; 3674
        lda     a:$0091,y               ; 3676
        sta     $87                     ; 3679
        and     #$0F                    ; 367B
        beq     L3695                   ; 367D
        tax                             ; 367F
        dex                             ; 3680
        stx     $86                     ; 3681
        tya                             ; 3683
        asl     a                       ; 3684
        tay                             ; 3685
        lda     $87                     ; 3686
        and     #$F0                    ; 3688
        ora     $86                     ; 368A
        sta     AUDC1,y                 ; 368C
        tax                             ; 368F
        tya                             ; 3690
        lsr     a                       ; 3691
        tay                             ; 3692
        stx     $91,y                   ; 3693
L3695:
        iny                             ; 3695
        cpy     #$04                    ; 3696
        bne     L366F                   ; 3698
L369A:
        rts                             ; 369A
L369B:
        ldy     #$00                    ; 369B
        lda     ($8F),y                 ; 369D
        tax                             ; 369F
        iny                             ; 36A0
        lda     ($8F),y                 ; 36A1
        cmp     #$FF                    ; 36A3
        bne     L36AC                   ; 36A5
        pla                             ; 36A7
        pla                             ; 36A8
        jmp     L360F                   ; 36A9
L36AC:
        pha                             ; 36AC
        pha                             ; 36AD
        rol     a                       ; 36AE
        rol     a                       ; 36AF
        rol     a                       ; 36B0
        and     #$03                    ; 36B1
        asl     a                       ; 36B3
        tay                             ; 36B4
        lda     D3701,x                 ; 36B5
        sta     AUDF1,y                 ; 36B8
        pla                             ; 36BB
        and     #$30                    ; 36BC
        lsr     a                       ; 36BE
        lsr     a                       ; 36BF
        lsr     a                       ; 36C0
        lsr     a                       ; 36C1
        sty     $86                     ; 36C2
        tay                             ; 36C4
        lda     D3743,y                 ; 36C5
        ldy     $86                     ; 36C8
        cpx     #$17                    ; 36CA
        bcc     L36D2                   ; 36CC
        ora     #$A0                    ; 36CE
        bne     L36D4                   ; 36D0
L36D2:
        ora     #$C0                    ; 36D2
L36D4:
        sta     AUDC1,y                 ; 36D4
        tax                             ; 36D7
        tya                             ; 36D8
        lsr     a                       ; 36D9
        tay                             ; 36DA
        stx     $91,y                   ; 36DB
        pla                             ; 36DD
        and     #$0F                    ; 36DE
        tax                             ; 36E0
        lda     D3747,x                 ; 36E1
        tax                             ; 36E4
        stx     $8A,y                   ; 36E5
        ldx     $4065                   ; 36E7
        lda     D3ADC,x                 ; 36EA
        clc                             ; 36ED
        adc     #$07                    ; 36EE
        and     #$FE                    ; 36F0
        sta     D3FD7,x                 ; 36F2
        lda     #$02                    ; 36F5
        clc                             ; 36F7
        adc     $8F                     ; 36F8
        sta     $8F                     ; 36FA
        bcc     L3700                   ; 36FC
        inc     $90                     ; 36FE
L3700:
        rts                             ; 3700
D3701:
        .byte   $82,$79,$73,$6C,$66,$61,$5B,$57 ; 3701
        .byte   $F5,$E9,$DD,$CE,$C5,$B9,$AD,$A7 ; 3709
        .byte   $9B,$92,$89,$83,$7A,$74,$6E,$FF ; 3711
        .byte   $F3,$E6,$D9,$CC,$C1,$B6,$AC,$A2 ; 3719
        .byte   $99,$90,$88,$80,$79,$72,$6C,$66 ; 3721
        .byte   $60,$5B,$55,$51,$4C,$48,$44,$40 ; 3729
        .byte   $3C,$39,$35,$32,$2F,$2D,$2A,$28 ; 3731
        .byte   $25,$23,$21,$1F,$1E,$1C,$1A,$19 ; 3739
        .byte   $17,$16                 ; 3741
D3743:
        .byte   $00,$09,$0A,$0C         ; 3743
D3747:
        .byte   $01,$02,$03,$04,$06,$08,$0C,$10 ; 3747
        .byte   $18,$10,$28,$30         ; 374F
D3753:
        .byte   $1D,$35,$00,$4A,$00,$8A,$00,$CA ; 3753
        .byte   $1B,$35,$20,$35,$22,$33,$27,$33 ; 375B
        .byte   $24,$35,$22,$33,$00,$4B,$00,$8B ; 3763
        .byte   $00,$CB,$27,$33,$24,$35,$20,$35 ; 376B
        .byte   $22,$35,$1D,$35,$1B,$35,$1D,$25 ; 3773
        .byte   $2C,$55,$29,$95,$25,$D5,$1B,$25 ; 377B
        .byte   $2E,$55,$2B,$95,$22,$D5,$20,$25 ; 3783
        .byte   $30,$55,$2C,$95,$27,$D5,$22,$23 ; 378B
        .byte   $33,$55,$2E,$95,$2B,$D5,$27,$23 ; 3793
        .byte   $24,$25,$38,$55,$33,$95,$30,$D5 ; 379B
        .byte   $22,$23,$37,$55,$33,$95,$2E,$D5 ; 37A3
        .byte   $27,$23,$24,$25,$33,$55,$30,$95 ; 37AB
        .byte   $2B,$D5,$20,$25,$35,$55,$30,$95 ; 37B3
        .byte   $2C,$D5,$22,$25,$3A,$55,$35,$95 ; 37BB
        .byte   $31,$D5,$1D,$25,$3C,$55,$38,$95 ; 37C3
        .byte   $35,$D5,$1B,$23,$3F,$53,$3A,$93 ; 37CB
        .byte   $37,$D3,$00,$03,$00,$43,$00,$83 ; 37D3
        .byte   $00,$C3,$1B,$25,$00,$4A,$00,$8A ; 37DB
        .byte   $00,$CA,$1D,$25,$18,$25,$1B,$23 ; 37E3
        .byte   $1D,$23,$16,$25,$1D,$23,$00,$4B ; 37EB
        .byte   $00,$8B,$00,$CB,$1F,$23,$1B,$25 ; 37F3
        .byte   $27,$25,$24,$25,$22,$23,$20,$23 ; 37FB
        .byte   $1B,$25,$1B,$25,$33,$65,$2E,$A5 ; 3803
        .byte   $2B,$E5,$1D,$25,$31,$65,$2C,$A5 ; 380B
        .byte   $29,$E5,$18,$25,$33,$65,$30,$A5 ; 3813
        .byte   $2C,$E5,$1B,$23,$37,$65,$33,$A5 ; 381B
        .byte   $2E,$E5,$1D,$23,$16,$25,$3A,$65 ; 3823
        .byte   $35,$A5,$31,$E5,$1D,$23,$3D,$65 ; 382B
        .byte   $3A,$A5,$35,$E5,$1F,$23,$1B,$25 ; 3833
        .byte   $37,$65,$3A,$A5,$37,$E5,$27,$25 ; 383B
        .byte   $37,$65,$33,$A5,$30,$E5,$24,$25 ; 3843
        .byte   $33,$65,$30,$A5,$2C,$E5,$22,$23 ; 384B
        .byte   $35,$65,$31,$A5,$2E,$E5,$20,$23 ; 3853
        .byte   $1B,$23,$33,$63,$2E,$A3,$2B,$E3 ; 385B
        .byte   $00,$03,$00,$43,$00,$83,$00,$C3 ; 3863
        .byte   $1B,$38,$29,$65,$25,$A5,$20,$E5 ; 386B
        .byte   $27,$65,$22,$A5,$1F,$E5,$2C,$65 ; 3873
        .byte   $27,$A5,$24,$E5,$14,$37,$2E,$63 ; 387B
        .byte   $2B,$A3,$27,$E5,$33,$63,$00,$83 ; 3883
        .byte   $30,$63,$2C,$A3,$27,$E3,$00,$43 ; 388B
        .byte   $00,$83,$00,$C3,$0F,$38,$2E,$63 ; 3893
        .byte   $29,$A5,$25,$E5,$33,$63,$30,$65 ; 389B
        .byte   $2B,$A5,$27,$E5,$2C,$65,$27,$A5 ; 38A3
        .byte   $24,$E5,$08,$37,$2E,$65,$29,$A5 ; 38AB
        .byte   $25,$E5,$29,$65,$25,$A5,$22,$E5 ; 38B3
        .byte   $00,$05,$27,$65,$22,$A5,$1F,$E5 ; 38BB
        .byte   $2E,$37,$29,$65,$25,$A5,$20,$E5 ; 38C3
        .byte   $27,$65,$22,$A5,$1F,$E5,$33,$38 ; 38CB
        .byte   $2C,$65,$27,$A5,$24,$E5,$2E,$63 ; 38D3
        .byte   $2B,$A3,$27,$E5,$33,$63,$00,$83 ; 38DB
        .byte   $30,$63,$2C,$A3,$27,$E3,$00,$43 ; 38E3
        .byte   $00,$83,$00,$C3,$37,$37,$2E,$63 ; 38EB
        .byte   $29,$A5,$25,$E5,$33,$63,$30,$65 ; 38F3
        .byte   $2B,$A5,$27,$E5,$38,$35,$2C,$65 ; 38FB
        .byte   $27,$A5,$24,$E5,$3A,$37,$2E,$65 ; 3903
        .byte   $29,$A5,$26,$E5,$29,$65,$26,$A5 ; 390B
        .byte   $22,$E5,$3A,$39,$27,$69,$22,$A9 ; 3913
        .byte   $1F,$E9,$00,$09,$00,$49,$00,$89 ; 391B
        .byte   $00,$C9,$00,$09,$00,$49,$00,$89 ; 3923
        .byte   $00,$C9,$00,$FF         ; 392B

; Display list заставки.
DL_Title:
        .byte   $70,$70,$70             ; 392F 3 × 8 пустых строк
        .byte   $4E                     ; 3932 режим 14, LMS
        .word   $A000
        .byte   $0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E ; 3935 16 × режим 14
        .byte   $0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E ; 3945 16 × режим 14
        .byte   $0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E ; 3955 16 × режим 14
        .byte   $0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E ; 3965 16 × режим 14
        .byte   $0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E ; 3975 16 × режим 14
        .byte   $0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E ; 3985 16 × режим 14
        .byte   $0E,$0E,$0E,$0E,$0E     ; 3995 5 × режим 14
        .byte   $4E                     ; 399A режим 14, LMS
        .word   $B000
        .byte   $0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E ; 399D 16 × режим 14
        .byte   $0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E ; 39AD 16 × режим 14
        .byte   $0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E ; 39BD 16 × режим 14
        .byte   $0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E ; 39CD 10 × режим 14
D39D7:
        .byte   $42                     ; 39D7 режим 2, LMS
        .word   TitleText
        .byte   $02,$02,$02,$02         ; 39DA 4 × режим 2
        .byte   $41                     ; 39DE JVB
        .word   DL_Title

; Текст заставки, внутренняя кодировка Atari, 40 символов в строке.
TitleText:
        .byte   $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$62,$79,$00,$34,$69,$6D,$00 ; 39E1 "             by Tim "
        .byte   $2D,$61,$72,$74,$69,$6E,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00 ; 39F5 "Martin              "
        .byte   $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00 ; 3A09 "                    "
        .byte   $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00 ; 3A1D "                    "
        .byte   $00,$00,$00,$00,$00,$00,$00,$00,$00,$61,$6E,$64,$00,$2D,$69,$63,$72,$6F,$00,$27 ; 3A31 "         and Micro G"
        .byte   $72,$61,$70,$68,$69,$63,$29,$6D,$61,$67,$65,$00,$00,$00,$00,$00,$00,$00,$00,$00 ; 3A45 "raphicImage         "
        .byte   $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$08,$23,$09,$00,$11 ; 3A59 "               (C) 1"
        .byte   $19,$18,$13,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00 ; 3A6D "983                 "
        .byte   $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00 ; 3A81 "                    "
        .byte   $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00 ; 3A95 "                    "
TitleText2:
        .byte   $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00 ; 3AA9 "                    "
        .byte   $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00 ; 3ABD "                    "
        .byte   $00,$00,$00,$00,$00,$00,$00,$00,$00,$30,$72 ; 3AD1 "         Pr"
D3ADC:
        .byte   $65,$73,$73,$00,$B3,$B4,$A1,$B2,$B4,$00,$74,$6F,$00,$62,$65,$67,$69,$6E,$0E,$00 ; 3ADC "ess START to begin. "
        .byte   $00,$00,$00,$00,$00,$00,$00,$00,$00 ; 3AF0 "         "
        .byte   $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00 ; 3AF9 "                    "
        .byte   $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00 ; 3B0D "                    "
        .byte   $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$28,$69,$67,$68,$00,$33,$63,$6F,$72 ; 3B21 "           High Scor"
        .byte   $65,$00                 ; 3B35 "e "
D3B37:
        .byte   $10,$10,$10,$10,$10,$10,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00 ; 3B37 "000000            "
        .byte   $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00 ; 3B49 "                    "
        .byte   $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00 ; 3B5D "                    "

; Коды цифр 0-9 во внутренней кодировке (рекорд на заставке).
Digits:
        .byte   $10,$11,$12,$13,$14,$15,$16,$17 ; 3B71
        .byte   $18,$19                 ; 3B79

; Переменные заставки.
D3B7B:
        .byte   $00                     ; 3B7B
D3B7C:
        .byte   $00                     ; 3B7C
D3B7D:
        .byte   $00                     ; 3B7D
D3B7E:
        .byte   $00,$00                 ; 3B7E

; Цвета COLOR0-COLOR4 для XEX_Init1.
XEX_Colors:
        .byte   $C5,$EB,$25,$00,$90     ; 3B80

; Остатки загрузчика XEX (INIT-процедуры). Игрой не используются.
XEX_Init1:
        ldx     #$04                    ; 3B85
L3B87:
        lda     XEX_Colors,x            ; 3B87
        sta     COLOR0,x                ; 3B8A
        dex                             ; 3B8D
        bpl     L3B87                   ; 3B8E
        lda     #<DL_Title              ; 3B90
        sta     SDLSTL                  ; 3B92
        lda     #>DL_Title              ; 3B95
        sta     SDLSTH                  ; 3B97
        lda     RTCLOK+2                ; 3B9A
L3B9C:
        cmp     RTCLOK+2                ; 3B9C
        beq     L3B9C                   ; 3B9E
        rts                             ; 3BA0

; Самомодифицирующийся код: в образе операнды уже после выполнения
; (исходно LDA $4000,X / STA $0400,X — перенос $4000-$5BFF в $0400-$1FFF).
XEX_Init2:
        ldy     #$1C                    ; 3BA1
        ldx     #$00                    ; 3BA3
L3BA5:
        lda     $5C00,x                 ; 3BA5
L3BA8:
        sta     D2000,x                 ; 3BA8
        inx                             ; 3BAB
        bne     L3BA5                   ; 3BAC
        inc     L3BA5+2                 ; 3BAE самомодификация
        inc     L3BA8+2                 ; 3BB1 самомодификация
        dey                             ; 3BB4
        bne     L3BA5                   ; 3BB5
        lda     #<Title                 ; 3BB7
        sta     DOSINI                  ; 3BB9
        lda     #>Title                 ; 3BBB
        sta     $0D                     ; 3BBD
        lda     #$01                    ; 3BBF
        sta     BOOTQ                   ; 3BC1
        lda     #$60                    ; 3BC3
        sta     $4000                   ; 3BC5
        lda     #$00                    ; 3BC8
        sta     COLDST                  ; 3BCA
        jmp     Title                   ; 3BCD
        .res    48, $00                 ; 3BD0

; Набор символов игры (режим ANTIC 4). Заполняется распаковкой блока 4
; (HS_LoadOverlay); в листинге — уже распакованное содержимое.
; Код перерисовывает во время игры символы $01-$08, $0C, $1A-$1D, $2F, $30,
; $40-$4B, $5D-$5F, $66, $75, $7B-$7F (анимация) из таблиц в $0400-$3BFF.
Charset:
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 3C00 символ $00
D3C08:
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 3C08 символ $01
D3C10:
        .byte   $40,$D0,$F5,$BF,$AF,$2B,$0A,$02 ; 3C10 символ $02
D3C18:
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 3C18 символ $03
D3C20:
        .byte   $00,$00,$41,$55,$FF,$FF,$FF,$AA ; 3C20 символ $04
D3C28:
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 3C28 символ $05
D3C30:
        .byte   $01,$07,$5F,$FE,$FA,$E8,$A0,$80 ; 3C30 символ $06
D3C38:
        .byte   $C0,$00,$C2,$00,$32,$03,$08,$20 ; 3C38 символ $07
        .byte   $00,$83,$00,$80,$0C,$20,$00,$C8 ; 3C40 символ $08
        .byte   $A3,$2A,$08,$02,$FF,$D5,$D5,$DD ; 3C48 символ $09
        .byte   $CA,$A8,$20,$80,$FF,$57,$57,$77 ; 3C50 символ $0A
        .byte   $22,$EE,$22,$EE,$22,$CC,$FF,$C3 ; 3C58 символ $0B
D3C60:
        .byte   $0A,$0A,$8A,$2A,$8A,$0A,$0A,$0A ; 3C60 символ $0C
        .byte   $8A,$2A,$8A,$0A,$0A,$0A,$8A,$2A ; 3C68 символ $0D
        .byte   $A8,$A2,$A0,$A0,$A0,$A2,$A8,$A2 ; 3C70 символ $0E
        .byte   $A0,$A0,$A0,$A2,$A8,$A2,$A0,$A0 ; 3C78 символ $0F
        .byte   $02,$02,$0A,$0A,$2A,$2A,$2A,$AA ; 3C80 символ $10
        .byte   $00,$00,$02,$02,$02,$02,$0A,$0A ; 3C88 символ $11
        .byte   $A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0 ; 3C90 символ $12
        .byte   $0A,$0A,$0A,$2A,$2A,$2A,$AA,$AA ; 3C98 символ $13
        .byte   $0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A ; 3CA0 символ $14
        .byte   $00,$FF,$AA,$AA,$AA,$AA,$AA,$AA ; 3CA8 символ $15
        .byte   $AA,$AA,$AA,$AA,$AA,$AA,$AA,$AA ; 3CB0 символ $16
        .byte   $80,$80,$A0,$A0,$A8,$A8,$A8,$AA ; 3CB8 символ $17
        .byte   $00,$00,$80,$80,$80,$80,$A0,$A0 ; 3CC0 символ $18
        .byte   $A0,$A0,$A0,$A8,$A8,$A8,$AA,$AA ; 3CC8 символ $19
D3CD0:
        .byte   $00,$00,$00,$00,$00,$00,$45,$55 ; 3CD0 символ $1A
D3CD8:
        .byte   $00,$00,$00,$00,$45,$55,$55,$55 ; 3CD8 символ $1B
D3CE0:
        .byte   $00,$00,$45,$55,$55,$55,$55,$55 ; 3CE0 символ $1C
D3CE8:
        .byte   $45,$55,$55,$55,$55,$55,$55,$55 ; 3CE8 символ $1D
        .byte   $00,$02,$02,$02,$0A,$08,$2A,$A2 ; 3CF0 символ $1E
        .byte   $A8,$A8,$8A,$AA,$2A,$A2,$AA,$AA ; 3CF8 символ $1F
        .byte   $80,$80,$A0,$20,$A8,$A8,$AA,$AA ; 3D00 символ $20
        .byte   $05,$15,$15,$05,$15,$05,$05,$01 ; 3D08 символ $21
        .byte   $01,$05,$15,$05,$01,$05,$01,$05 ; 3D10 символ $22
        .byte   $55,$55,$55,$55,$15,$45,$55,$14 ; 3D18 символ $23
        .byte   $55,$55,$55,$55,$55,$45,$04,$00 ; 3D20 символ $24
        .byte   $55,$55,$55,$55,$55,$55,$54,$10 ; 3D28 символ $25
        .byte   $C3,$FF,$C3,$FF,$C3,$FF,$C3,$FF ; 3D30 символ $26
        .byte   $00,$41,$55,$55,$55,$55,$54,$10 ; 3D38 символ $27
        .byte   $40,$50,$54,$54,$50,$50,$54,$10 ; 3D40 символ $28
        .byte   $00,$40,$50,$55,$55,$55,$54,$50 ; 3D48 символ $29
        .byte   $40,$54,$55,$55,$55,$55,$54,$40 ; 3D50 символ $2A
        .byte   $05,$15,$55,$55,$55,$55,$15,$01 ; 3D58 символ $2B
        .byte   $01,$15,$55,$55,$55,$55,$15,$04 ; 3D60 символ $2C
        .byte   $01,$09,$09,$25,$25,$25,$95,$55 ; 3D68 символ $2D
        .byte   $40,$80,$80,$60,$60,$58,$58,$56 ; 3D70 символ $2E
D3D78:
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 3D78 символ $2F
D3D80:
        .byte   $00,$00,$00,$00,$30,$EB,$BE,$38 ; 3D80 символ $30
        .byte   $00,$00,$00,$00,$08,$28,$2A,$AA ; 3D88 символ $31
        .byte   $55,$55,$55,$55,$55,$54,$50,$40 ; 3D90 символ $32
        .byte   $55,$55,$54,$50,$40,$00,$00,$00 ; 3D98 символ $33
        .byte   $55,$55,$15,$05,$01,$00,$00,$00 ; 3DA0 символ $34
        .byte   $55,$55,$55,$55,$15,$15,$05,$01 ; 3DA8 символ $35
        .byte   $00,$00,$00,$00,$00,$02,$0A,$2A ; 3DB0 символ $36
        .byte   $00,$00,$00,$00,$00,$80,$A0,$A8 ; 3DB8 символ $37
        .byte   $55,$55,$55,$55,$15,$15,$05,$05 ; 3DC0 символ $38
        .byte   $55,$15,$05,$01,$00,$00,$00,$00 ; 3DC8 символ $39
        .byte   $55,$55,$55,$55,$55,$55,$55,$55 ; 3DD0 символ $3A
        .byte   $50,$55,$54,$50,$54,$55,$54,$55 ; 3DD8 символ $3B
        .byte   $00,$00,$00,$00,$01,$05,$15,$55 ; 3DE0 символ $3C
        .byte   $00,$00,$01,$15,$55,$55,$55,$55 ; 3DE8 символ $3D
        .byte   $15,$54,$54,$15,$55,$54,$54,$10 ; 3DF0 символ $3E
        .byte   $11,$55,$15,$55,$55,$15,$15,$04 ; 3DF8 символ $3F
D3E00:
        .byte   $00,$00,$00,$30,$C0,$30,$CC,$30 ; 3E00 символ $40
D3E08:
        .byte   $00,$00,$30,$00,$C0,$30,$CC,$30 ; 3E08 символ $41
D3E10:
        .byte   $00,$30,$00,$C0,$0C,$00,$33,$0C ; 3E10 символ $42
D3E18:
        .byte   $30,$C0,$00,$03,$00,$CC,$00,$C0 ; 3E18 символ $43
D3E20:
        .byte   $00,$00,$00,$00,$33,$00,$C3,$30 ; 3E20 символ $44
D3E28:
        .byte   $CC,$33,$CC,$33,$CC,$33,$CC,$33 ; 3E28 символ $45
D3E30:
        .byte   $CC,$30,$CC,$30,$C0,$33,$CC,$33 ; 3E30 символ $46
D3E38:
        .byte   $0C,$33,$CC,$33,$CC,$33,$CC,$33 ; 3E38 символ $47
D3E40:
        .byte   $C0,$33,$CC,$33,$CC,$33,$CC,$33 ; 3E40 символ $48
D3E48:
        .byte   $CC,$30,$C0,$30,$CC,$30,$CC,$33 ; 3E48 символ $49
D3E50:
        .byte   $00,$03,$0C,$03,$0C,$33,$00,$33 ; 3E50 символ $4A
D3E58:
        .byte   $00,$00,$03,$00,$C3,$30,$00,$CC ; 3E58 символ $4B
        .byte   $CD,$31,$CC,$33,$C4,$31,$CD,$33 ; 3E60 символ $4C
        .byte   $CC,$33,$CC,$33,$CC,$33,$CC,$51 ; 3E68 символ $4D
        .byte   $CC,$73,$4C,$13,$CC,$73,$5C,$33 ; 3E70 символ $4E
        .byte   $00,$0C,$33,$CC,$77,$14,$45,$54 ; 3E78 символ $4F
        .byte   $00,$03,$03,$0C,$0C,$30,$30,$C0 ; 3E80 символ $50
        .byte   $F0,$F0,$F0,$F0,$F0,$FC,$FF,$F3 ; 3E88 символ $51
        .byte   $0F,$0F,$0F,$0F,$0F,$3F,$FF,$CF ; 3E90 символ $52
        .byte   $F0,$FF,$5F,$00,$00,$00,$00,$00 ; 3E98 символ $53
        .byte   $00,$C0,$C0,$30,$30,$0C,$0C,$03 ; 3EA0 символ $54
        .byte   $00,$00,$3C,$C3,$FF,$EB,$EB,$FF ; 3EA8 символ $55
        .byte   $00,$00,$30,$54,$31,$30,$30,$30 ; 3EB0 символ $56
        .byte   $00,$41,$3C,$55,$3C,$3C,$FF,$FF ; 3EB8 символ $57
        .byte   $40,$50,$54,$55,$55,$55,$55,$55 ; 3EC0 символ $58
        .byte   $00,$00,$00,$00,$40,$50,$54,$55 ; 3EC8 символ $59
        .byte   $54,$15,$45,$04,$01,$40,$54,$55 ; 3ED0 символ $5A
        .byte   $82,$38,$2C,$38,$82,$00,$00,$00 ; 3ED8 символ $5B
        .byte   $30,$30,$0C,$0C,$FF,$3C,$3C,$FF ; 3EE0 символ $5C
D3EE8:
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 3EE8 символ $5D
        .byte   $00,$00,$00,$00,$00,$00,$EC,$A3 ; 3EF0 символ $5E
D3EF8:
        .byte   $30,$EB,$0C,$00,$00,$0C,$EB,$30 ; 3EF8 символ $5F
        .byte   $00,$00,$00,$28,$3C,$00,$3C,$28 ; 3F00 символ $60
        .byte   $11,$55,$55,$55,$55,$55,$55,$55 ; 3F08 символ $61
        .byte   $41,$55,$55,$55,$55,$55,$55,$55 ; 3F10 символ $62
        .byte   $00,$04,$45,$55,$55,$55,$55,$55 ; 3F18 символ $63
        .byte   $00,$04,$55,$55,$55,$55,$51,$10 ; 3F20 символ $64
        .byte   $30,$30,$0C,$0C,$30,$30,$0C,$0C ; 3F28 символ $65
D3F30:
        .byte   $28,$28,$FF,$28,$FF,$28,$FF,$28 ; 3F30 символ $66
        .byte   $30,$CC,$CC,$30,$3C,$30,$3C,$00 ; 3F38 символ $67
        .byte   $0C,$33,$30,$54,$A8,$54,$A8,$54 ; 3F40 символ $68
        .byte   $00,$FF,$28,$28,$FF,$FF,$FF,$3C ; 3F48 символ $69
        .byte   $FF,$CF,$C3,$F3,$CF,$C3,$F3,$FF ; 3F50 символ $6A
        .byte   $00,$00,$00,$FF,$FF,$3C,$00,$00 ; 3F58 символ $6B
        .byte   $44,$55,$55,$55,$55,$45,$04,$00 ; 3F60 символ $6C
        .byte   $14,$55,$55,$55,$55,$55,$54,$10 ; 3F68 символ $6D
        .byte   $11,$55,$55,$15,$55,$55,$54,$15 ; 3F70 символ $6E
        .byte   $00,$00,$00,$40,$50,$54,$55,$55 ; 3F78 символ $6F
        .byte   $40,$50,$54,$55,$55,$00,$00,$00 ; 3F80 символ $70
        .byte   $01,$15,$01,$05,$15,$15,$05,$01 ; 3F88 символ $71
        .byte   $40,$50,$54,$40,$50,$54,$54,$50 ; 3F90 символ $72
        .byte   $FF,$00,$FF,$00,$FF,$00,$FF,$FF ; 3F98 символ $73
        .byte   $C3,$C3,$C3,$C3,$C3,$C3,$C3,$C3 ; 3FA0 символ $74
D3FA8:
        .byte   $00,$30,$00,$C3,$00,$0C,$00,$00 ; 3FA8 символ $75
        .byte   $40,$00,$40,$40,$00,$00,$40,$40 ; 3FB0 символ $76
        .byte   $00,$40,$40,$00,$50,$40,$00,$40 ; 3FB8 символ $77
        .byte   $01,$00,$01,$01,$00,$00,$01,$01 ; 3FC0 символ $78
        .byte   $00,$01,$01,$00,$05,$01,$00,$01 ; 3FC8 символ $79
        .byte   $11,$15,$55,$15,$05,$15,$55 ; 3FD0 символ $7A
D3FD7:
        .byte   $15                     ; 3FD7
D3FD8:
        .byte   $00,$00,$00,$00,$00,$00,$FF,$FF ; 3FD8 символ $7B
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 3FE0 символ $7C
D3FE8:
        .byte   $FF,$FF,$00,$00,$00,$00,$00,$00 ; 3FE8 символ $7D
        .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; 3FF0 символ $7E
D3FF8:
        .byte   $0C,$33,$30,$54,$A8,$54,$A8,$54 ; 3FF8 символ $7F

; ======================================================================
; Патч Homesoft $B938-$BB58: копирование из-под ПЗУ, загрузка оверлеев, распаковщик
; ======================================================================

        .org    $B938

; Homesoft: копирование ($34/$35)+1 байт из ($32) в ($30) при отключённом
; ПЗУ (PORTB=$FE) и запрещённых NMI. Источник обходит $D000-$D7FF.
HS_CopyUnderROM:
        sei                             ; B938
        ldy     #$00                    ; B939
        sty     NMIEN                   ; B93B
        lda     #$FE                    ; B93E
        sta     PORTB                   ; B940
LB943:
        lda     ($32),y                 ; B943
        sta     ($30),y                 ; B945
        inc     $30                     ; B947
        bne     LB94D                   ; B949
        inc     $31                     ; B94B
LB94D:
        inc     $32                     ; B94D
        bne     LB95E                   ; B94F
        lda     $33                     ; B951
        clc                             ; B953
        adc     #$01                    ; B954
        cmp     #$D0                    ; B956
        bne     LB95C                   ; B958
        lda     #$D8                    ; B95A
LB95C:
        sta     $33                     ; B95C
LB95E:
        lda     $34                     ; B95E
        bne     LB966                   ; B960
        dec     $35                     ; B962
        bmi     LB96B                   ; B964
LB966:
        dec     $34                     ; B966
        clc                             ; B968
        bcc     LB943                   ; B969
LB96B:
        lda     #$FF                    ; B96B
        sta     PORTB                   ; B96D
        lda     #$40                    ; B970
        sta     NMIEN                   ; B972
        cli                             ; B975
        rts                             ; B976

; Homesoft: загрузка оверлея X. Временный шрифт из ПЗУ в $8000,
; распаковка блока 4 (шрифт в $3C00), затем блока X в $4000-$97FF.
HS_LoadOverlay:
        lda     CHBAS                   ; B977
        pha                             ; B97A
        txa                             ; B97B
        pha                             ; B97C
        ldx     #$08                    ; B97D
        lda     #$00                    ; B97F
LB981:
        sta     AUDF1,x                 ; B981
        dex                             ; B984
        bpl     LB981                   ; B985
        lda     #$03                    ; B987
        sta     SKCTL                   ; B989
        ldx     #$00                    ; B98C
LB98E:
        lda     $E000,x                 ; B98E
        sta     $8000,x                 ; B991
        lda     $E100,x                 ; B994
        sta     $8100,x                 ; B997
        lda     $E200,x                 ; B99A
        sta     $8200,x                 ; B99D
        lda     $E300,x                 ; B9A0
        sta     $8300,x                 ; B9A3
        inx                             ; B9A6
        bne     LB98E                   ; B9A7
        lda     #$80                    ; B9A9
        sta     CHBAS                   ; B9AB
        sta     CHBASE                  ; B9AE
        ldx     #$04                    ; B9B1
        jsr     HS_FetchBlock           ; B9B3
        jsr     HS_Unpack               ; B9B6
        pla                             ; B9B9
        tax                             ; B9BA
        jsr     HS_FetchBlock           ; B9BB
        pla                             ; B9BE
        sta     CHBAS                   ; B9BF
        sta     CHBASE                  ; B9C2
        jmp     HS_Unpack               ; B9C5
        .res    56, $00                 ; B9C8

; Параметры распаковщика: начало и конец сжатых данных.
HS_PackStart:
        .byte   $00                     ; BA00
DBA01:
        .byte   $40                     ; BA01
HS_PackEnd:
        .byte   $A1                     ; BA02
DBA03:
        .byte   $52                     ; BA03

; Распаковщик Homesoft.
HS_Unpack:
        ldx     #$0B                    ; BA04
LBA06:
        lda     $20,x                   ; BA06
        pha                             ; BA08
        cpx     #$04                    ; BA09
        bcs     LBA12                   ; BA0B
        lda     HS_PackStart,x          ; BA0D
        sta     $20,x                   ; BA10
LBA12:
        dex                             ; BA12
        bpl     LBA06                   ; BA13
        ldy     #$00                    ; BA15
        lda     ($22),y                 ; BA17
        tax                             ; BA19
        sta     $24                     ; BA1A
        lda     $22                     ; BA1C
        sec                             ; BA1E
        sbc     $24                     ; BA1F
        sta     $22                     ; BA21
        lda     $23                     ; BA23
        sbc     #$00                    ; BA25
        sta     $23                     ; BA27
LBA29:
        lda     ($22),y                 ; BA29
        sta     $BBF6,y                 ; BA2B
        iny                             ; BA2E
        dex                             ; BA2F
        bne     LBA29                   ; BA30
        dey                             ; BA32
        tya                             ; BA33
        clc                             ; BA34
        adc     #$F6                    ; BA35
        sta     LBAB9+1                 ; BA37 самомодификация
        lda     #$BB                    ; BA3A
        adc     #$00                    ; BA3C
        sta     LBABD+1                 ; BA3E самомодификация
        ldx     #$03                    ; BA41
        ldy     #$00                    ; BA43
LBA45:
        lda     $22                     ; BA45
        bne     LBA4B                   ; BA47
        dec     $23                     ; BA49
LBA4B:
        dec     $22                     ; BA4B
        cpx     #$00                    ; BA4D
        beq     LBA56                   ; BA4F
        lda     ($22),y                 ; BA51
        sta     a:$0024,x               ; BA53
LBA56:
        dex                             ; BA56
        bpl     LBA45                   ; BA57
        inx                             ; BA59
LBA5A:
        inx                             ; BA5A
        tya                             ; BA5B
        and     #$0F                    ; BA5C
        beq     LBA74                   ; BA5E
        txa                             ; BA60
        lsr     a                       ; BA61
        ldx     DBB58,y                 ; BA62
LBA65:
        rol     a                       ; BA65
        rol     $29                     ; BA66
        dex                             ; BA68
        bpl     LBA65                   ; BA69
        adc     $BB8C,y                 ; BA6B
        tax                             ; BA6E
        lda     $29                     ; BA6F
        adc     $BBC0,y                 ; BA71
LBA74:
        sta     $BBC1,y                 ; BA74
        txa                             ; BA77
        sta     $BB8D,y                 ; BA78
        ldx     #$04                    ; BA7B
        jsr     LBA96                   ; BA7D
        sta     $BB59,y                 ; BA80
        iny                             ; BA83
        cpy     #$34                    ; BA84
        bne     LBA5A                   ; BA86
        ldy     #$00                    ; BA88
        jsr     LBAE7                   ; BA8A
        ldx     #$0B                    ; BA8D
LBA8F:
        pla                             ; BA8F
        sta     $20,x                   ; BA90
        dex                             ; BA92
        bpl     LBA8F                   ; BA93
        rts                             ; BA95
LBA96:
        lda     #$00                    ; BA96
        sta     $29                     ; BA98
        cpx     #$01                    ; BA9A
        bcc     LBAD9                   ; BA9C
LBA9E:
        lsr     $25                     ; BA9E
        bne     LBAD3                   ; BAA0
        pha                             ; BAA2
LBAA3:
        sty     $24                     ; BAA3
        ldy     #$00                    ; BAA5
        lda     ($22),y                 ; BAA7
        php                             ; BAA9
        pha                             ; BAAA
        ldy     $24                     ; BAAB
        lda     $23                     ; BAAD
        cmp     $21                     ; BAAF
        bne     LBAC3                   ; BAB1
        lda     $22                     ; BAB3
        cmp     $20                     ; BAB5
        bne     LBAC3                   ; BAB7
LBAB9:
        lda     #$F7                    ; BAB9
        sta     $22                     ; BABB
LBABD:
        lda     #$BB                    ; BABD
        sta     $23                     ; BABF
        bne     LBACB                   ; BAC1
LBAC3:
        lda     $22                     ; BAC3
        bne     LBAC9                   ; BAC5
        dec     $23                     ; BAC7
LBAC9:
        dec     $22                     ; BAC9
LBACB:
        pla                             ; BACB
        plp                             ; BACC
        bcc     LBAE2                   ; BACD
        ror     a                       ; BACF
        sta     $25                     ; BAD0
        pla                             ; BAD2
LBAD3:
        rol     a                       ; BAD3
        rol     $29                     ; BAD4
        dex                             ; BAD6
        bne     LBA9E                   ; BAD7
LBAD9:
        rts                             ; BAD9
LBADA:
        dex                             ; BADA
        dec     $27                     ; BADB
        dec     $2B                     ; BADD
LBADF:
        dey                             ; BADF
        lda     ($2A),y                 ; BAE0
LBAE2:
        sta     ($26),y                 ; BAE2
LBAE4:
        tya                             ; BAE4
        bne     LBADF                   ; BAE5
LBAE7:
        txa                             ; BAE7
        bne     LBADA                   ; BAE8
        dey                             ; BAEA
LBAEB:
        inx                             ; BAEB
        jsr     LBA9E                   ; BAEC
        lsr     a                       ; BAEF
        iny                             ; BAF0
        bcc     LBAEB                   ; BAF1
        beq     LBB20                   ; BAF3
        cpy     #$11                    ; BAF5
        bcs     LBB52                   ; BAF7
        ldx     DBB58,y                 ; BAF9
        jsr     LBA96                   ; BAFC
        adc     $BB8C,y                 ; BAFF
        sta     $28                     ; BB02
        lda     $29                     ; BB04
        adc     $BBC0,y                 ; BB06
        pha                             ; BB09
        bne     LBB12                   ; BB0A
        ldy     $28                     ; BB0C
        cpy     #$04                    ; BB0E
        bcc     LBB14                   ; BB10
LBB12:
        ldy     #$03                    ; BB12
LBB14:
        ldx     LBB52,y                 ; BB14
        jsr     LBA96                   ; BB17
        adc     DBB55,y                 ; BB1A
        tay                             ; BB1D
        lda     $28                     ; BB1E
LBB20:
        sbc     $26                     ; BB20
        bcc     LBB26                   ; BB22
        dec     $27                     ; BB24
LBB26:
        eor     #$FF                    ; BB26
        sta     $26                     ; BB28
        cpy     #$01                    ; BB2A
        bcs     LBB31                   ; BB2C
        jmp     LBAA3                   ; BB2E
LBB31:
        ldx     $BB59,y                 ; BB31
        jsr     LBA96                   ; BB34
        adc     $BB8D,y                 ; BB37
        bcc     LBB3F                   ; BB3A
        inc     $29                     ; BB3C
        clc                             ; BB3E
LBB3F:
        adc     $26                     ; BB3F
        sta     $2A                     ; BB41
        lda     $29                     ; BB43
        adc     $BBC1,y                 ; BB45
        adc     $27                     ; BB48
        sta     $2B                     ; BB4A
        pla                             ; BB4C
        tax                             ; BB4D
        ldy     $28                     ; BB4E
        bcc     LBAE4                   ; BB50
LBB52:
        rts                             ; BB52
        .byte   $02,$04                 ; BB53
DBB55:
        .byte   $04,$30,$20             ; BB55
DBB58:
        .byte   $10                     ; BB58

; ======================================================================
; ОЗУ под ПЗУ $C000-$CFFF: сжатые блоки (формат Homesoft), не код
; ======================================================================

        .org    $C000

; Блок 0 (оверлей 0, часть 1): копируется в $4000-$5955 и распаковывается в $4000-$97FF.
        .byte   $00,$21,$C0,$00,$38,$47,$C0,$7A,$7F,$91,$6E,$18,$DE,$38,$25,$7B ; C000
        .byte   $EB,$1F,$88,$5A,$3E,$30,$A8,$96,$37,$E7,$08,$B0,$79,$43,$8D,$BC ; C010
        .byte   $76,$CB,$FC,$36,$AE,$5A,$88,$76,$60,$1C,$74,$96,$ED,$E7,$02,$B5 ; C020
        .byte   $6F,$A0,$C4,$3B,$61,$21,$E0,$09,$79,$3F,$5A,$BE,$5C,$64,$39,$B7 ; C030
        .byte   $03,$92,$24,$79,$1B,$89,$23,$14,$4D,$23,$C2,$6B,$E7,$90,$64,$DD ; C040
        .byte   $14,$79,$DE,$0A,$7D,$A1,$12,$9F,$A1,$CF,$5A,$12,$98,$81,$93,$75 ; C050
        .byte   $64,$3B,$4E,$D5,$33,$AD,$E0,$D2,$9F,$76,$6C,$ED,$3F,$22,$6C,$B3 ; C060
        .byte   $37,$B7,$63,$71,$0E,$6C,$C0,$18,$C0,$B2,$D0,$30,$FE,$0F,$1E,$1C ; C070
        .byte   $F3,$80,$10,$30,$6A,$7A,$9B,$61,$8A,$39,$26,$FE,$3E,$8E,$1D,$BD ; C080
        .byte   $3A,$A6,$A8,$7D,$FB,$36,$DE,$3C,$DB,$C7,$EF,$74,$8C,$5A,$56,$C9 ; C090
        .byte   $BC,$55,$B0,$40,$E0,$D5,$06,$25,$CC,$B4,$1F,$19,$48,$59,$4C,$69 ; C0A0
        .byte   $6E,$58,$F2,$64,$CC,$72,$21,$4A,$56,$13,$D9,$C2,$6B,$3C,$C0,$F6 ; C0B0
        .byte   $72,$45,$41,$4A,$1E,$C3,$60,$D7,$91,$9F,$49,$92,$BF,$99,$9D,$25 ; C0C0
        .byte   $8A,$B8,$56,$32,$B6,$57,$AD,$32,$7B,$19,$0A,$AF,$8C,$8B,$06,$D4 ; C0D0
        .byte   $27,$CA,$2C,$6C,$32,$F4,$99,$4F,$BA,$C4,$B0,$E5,$6D,$BA,$26,$32 ; C0E0
        .byte   $DA,$C7,$2D,$CB,$B2,$D6,$2C,$B0,$9A,$DB,$96,$F5,$3C,$46,$42,$75 ; C0F0
        .byte   $D4,$B9,$B1,$34,$3E,$38,$6B,$50,$1E,$30,$5C,$FD,$96,$0C,$47,$C0 ; C100
        .byte   $6E,$33,$5D,$34,$72,$FD,$96,$3E,$CE,$90,$1E,$11,$CB,$8C,$47,$85 ; C110
        .byte   $6C,$DA,$71,$7E,$2E,$76,$30,$DF,$E6,$28,$9E,$6C,$22,$31,$25,$C2 ; C120
        .byte   $3F,$5D,$A6,$8A,$1C,$79,$21,$8F,$9D,$A4,$48,$20,$43,$B8,$93,$5A ; C130
        .byte   $22,$79,$91,$31,$3B,$94,$91,$5E,$2A,$F3,$69,$21,$38,$8E,$07,$D6 ; C140
        .byte   $AC,$8A,$FE,$A5,$0E,$3F,$47,$89,$68,$49,$41,$44,$71,$78,$35,$2B ; C150
        .byte   $6C,$10,$BE,$D5,$F5,$BA,$85,$24,$6C,$3E,$BD,$96,$3A,$22,$5A,$C6 ; C160
        .byte   $8D,$DD,$51,$21,$10,$E1,$3F,$A3,$2D,$2A,$28,$7C,$C6,$DA,$3E,$05 ; C170
        .byte   $E8,$3F,$32,$E0,$F8,$18,$B2,$FA,$53,$07,$57,$25,$8D,$2C,$C7,$DC ; C180
        .byte   $5F,$80,$3C,$76,$C6,$FE,$E6,$C9,$3E,$1A,$E0,$4F,$6D,$6F,$AC,$12 ; C190
        .byte   $9D,$22,$0F,$49,$AC,$20,$24,$87,$98,$38,$EB,$CD,$A9,$59,$78,$11 ; C1A0
        .byte   $99,$EB,$A1,$74,$69,$A3,$56,$19,$DE,$10,$8F,$98,$3D,$64,$B5,$43 ; C1B0
        .byte   $08,$66,$23,$9E,$F6,$CE,$3B,$78,$77,$6E,$4F,$C0,$E6,$6D,$36,$EC ; C1C0
        .byte   $83,$C8,$05,$2D,$5D,$70,$23,$D3,$E1,$22,$B1,$1F,$CD,$D5,$0D,$4B ; C1D0
        .byte   $65,$3F,$7D,$EE,$3C,$11,$72,$A4,$88,$19,$C8,$99,$22,$7B,$C6,$D4 ; C1E0
        .byte   $86,$B7,$0C,$BE,$C2,$97,$21,$D9,$AC,$74,$60,$9A,$AB,$A4,$78,$7D ; C1F0
        .byte   $51,$D9,$F0,$1B,$12,$3E,$2C,$D8,$3F,$A9,$38,$B5,$20,$44,$55,$6E ; C200
        .byte   $49,$2B,$AC,$04,$DA,$28,$8F,$A7,$54,$D0,$72,$A8,$42,$D3,$32,$D9 ; C210
        .byte   $28,$AB,$E8,$8E,$D1,$2E,$32,$5E,$5B,$02,$23,$FA,$2B,$6A,$32,$A8 ; C220
        .byte   $49,$62,$C9,$21,$2B,$B7,$1F,$4F,$2A,$EC,$A4,$3A,$3E,$F5,$6A,$1D ; C230
        .byte   $BD,$28,$C2,$ED,$3C,$91,$67,$30,$8C,$3F,$25,$E6,$4F,$33,$ED,$78 ; C240
        .byte   $1E,$F5,$60,$A6,$3F,$08,$58,$1E,$9E,$F0,$E4,$B7,$40,$66,$14,$8A ; C250
        .byte   $D4,$23,$FB,$A7,$51,$BE,$02,$F2,$21,$FE,$CF,$B3,$F4,$FE,$10,$1B ; C260
        .byte   $C8,$96,$8F,$C0,$CE,$3A,$C2,$4C,$CC,$55,$2F,$AB,$79,$B5,$C0,$84 ; C270
        .byte   $DF,$B9,$9B,$40,$6F,$B7,$F4,$96,$EB,$99,$67,$54,$3D,$89,$68,$FD ; C280
        .byte   $59,$88,$53,$2D,$86,$17,$93,$E9,$DE,$01,$A9,$6D,$6D,$3E,$15,$06 ; C290
        .byte   $17,$E2,$CF,$A4,$51,$56,$2A,$B4,$90,$AC,$46,$90,$7F,$1B,$1A,$7B ; C2A0
        .byte   $52,$D3,$1F,$63,$3E,$5F,$0B,$BD,$24,$F1,$B7,$DD,$32,$55,$DC,$76 ; C2B0
        .byte   $BC,$07,$29,$DC,$EF,$BD,$A9,$42,$95,$B6,$EA,$23,$05,$E1,$AF,$64 ; C2C0
        .byte   $7E,$06,$9F,$4F,$7F,$04,$C2,$B0,$4A,$06,$63,$33,$4A,$53,$39,$90 ; C2D0
        .byte   $7A,$D3,$73,$07,$DB,$3F,$69,$34,$38,$E3,$46,$77,$37,$C8,$B4,$24 ; C2E0
        .byte   $D5,$7A,$0A,$7F,$3F,$27,$5B,$19,$D9,$CD,$EA,$61,$95,$D8,$D4,$94 ; C2F0
        .byte   $A8,$44,$98,$FA,$F6,$32,$82,$2B,$F6,$C3,$B4,$EF,$36,$3E,$68,$82 ; C300
        .byte   $35,$1F,$AA,$63,$9A,$D0,$09,$1B,$95,$33,$3F,$BA,$B9,$E8,$21,$9A ; C310
        .byte   $13,$A5,$30,$DE,$F6,$4F,$30,$64,$76,$14,$F9,$50,$22,$3C,$9C,$66 ; C320
        .byte   $4C,$93,$BE,$46,$47,$B6,$69,$22,$8E,$17,$1F,$53,$79,$2B,$F0,$0C ; C330
        .byte   $4B,$CC,$04,$2C,$5A,$5A,$26,$3E,$CC,$AA,$E0,$63,$5A,$42,$2A,$BD ; C340
        .byte   $29,$63,$F1,$FD,$F3,$AE,$5F,$24,$DE,$D2,$3F,$B3,$F3,$0D,$C0,$58 ; C350
        .byte   $3B,$C8,$73,$33,$1B,$38,$0A,$69,$72,$6B,$21,$5D,$63,$B8,$01,$F9 ; C360
        .byte   $67,$DF,$B8,$85,$8A,$05,$A4,$AF,$51,$6C,$67,$D4,$4C,$60,$31,$0D ; C370
        .byte   $06,$62,$2E,$3A,$66,$91,$A2,$6C,$A1,$81,$C1,$EE,$5D,$DD,$DA,$51 ; C380
        .byte   $54,$D3,$41,$B6,$E8,$9A,$76,$CD,$77,$DB,$C2,$63,$1F,$4C,$4E,$8C ; C390
        .byte   $DD,$25,$F5,$7E,$DF,$AB,$91,$FB,$E3,$9B,$61,$DD,$89,$2B,$6D,$6F ; C3A0
        .byte   $72,$DE,$5D,$CA,$BB,$46,$0F,$BB,$26,$21,$BE,$4D,$C0,$38,$7B,$8B ; C3B0
        .byte   $E0,$C4,$8D,$B8,$E0,$4F,$46,$B2,$B1,$1F,$71,$3B,$ED,$D9,$08,$72 ; C3C0
        .byte   $68,$C9,$C7,$61,$67,$67,$9F,$1F,$A3,$1D,$6A,$77,$ED,$73,$EE,$1F ; C3D0
        .byte   $80,$79,$27,$D2,$5A,$12,$84,$EF,$4F,$FA,$23,$D2,$75,$5E,$5B,$94 ; C3E0
        .byte   $9C,$76,$21,$2A,$B9,$5A,$1A,$EA,$EB,$5B,$9B,$92,$35,$D2,$72,$79 ; C3F0
        .byte   $B7,$3E,$78,$AB,$91,$D7,$EB,$0A,$CA,$83,$57,$EE,$2A,$2B,$A5,$6C ; C400
        .byte   $AC,$23,$E8,$B7,$77,$78,$AE,$92,$6D,$24,$2F,$58,$9B,$22,$1C,$A8 ; C410
        .byte   $58,$99,$8C,$35,$27,$B3,$77,$15,$22,$A2,$62,$94,$68,$13,$D6,$6C ; C420
        .byte   $2C,$F9,$34,$26,$78,$46,$B9,$D6,$34,$1B,$84,$49,$F2,$EF,$C0,$08 ; C430
        .byte   $AF,$34,$31,$3E,$FA,$5A,$8C,$88,$71,$54,$9D,$3B,$66,$9B,$1A,$58 ; C440
        .byte   $C1,$2F,$EA,$2B,$27,$E5,$DF,$00,$3F,$81,$04,$E5,$25,$6D,$BA,$33 ; C450
        .byte   $24,$FB,$22,$5D,$D6,$07,$EB,$C1,$EE,$A9,$E0,$0E,$01,$CD,$3E,$99 ; C460
        .byte   $A2,$23,$0F,$70,$8D,$20,$DE,$B9,$AD,$60,$31,$10,$20,$ED,$EE,$A6 ; C470
        .byte   $78,$62,$71,$93,$D5,$CF,$75,$77,$AB,$B0,$10,$BD,$EB,$94,$72,$8D ; C480
        .byte   $B1,$E9,$68,$4C,$55,$93,$93,$9B,$04,$41,$8F,$02,$A2,$0E,$5D,$22 ; C490
        .byte   $7C,$ED,$A0,$BC,$A5,$6C,$7E,$A4,$85,$2B,$59,$29,$54,$7C,$29,$B5 ; C4A0
        .byte   $3E,$6F,$E5,$2B,$BA,$1B,$2A,$6F,$1D,$7A,$FA,$F7,$29,$F5,$E2,$B5 ; C4B0
        .byte   $8A,$8A,$78,$63,$6D,$FE,$55,$60,$E3,$10,$C3,$6E,$6C,$4A,$E6,$56 ; C4C0
        .byte   $56,$1D,$7E,$76,$F2,$14,$98,$55,$C8,$AE,$40,$4A,$8F,$5B,$75,$39 ; C4D0
        .byte   $ED,$27,$4B,$4B,$6F,$2C,$3F,$7C,$33,$74,$62,$25,$36,$9C,$5A,$D5 ; C4E0
        .byte   $5C,$BD,$B9,$15,$DD,$5E,$7B,$4F,$27,$28,$AE,$83,$3A,$53,$16,$7D ; C4F0
        .byte   $0E,$DB,$4E,$B1,$6E,$26,$98,$76,$F7,$50,$42,$65,$AA,$9D,$3C,$94 ; C500
        .byte   $E0,$7B,$70,$6D,$8D,$24,$47,$6A,$38,$B5,$0B,$2C,$64,$3F,$17,$77 ; C510
        .byte   $E8,$33,$28,$66,$F5,$83,$A3,$73,$BC,$BB,$87,$21,$2A,$79,$A4,$3E ; C520
        .byte   $8F,$36,$A3,$B6,$30,$34,$26,$9F,$4E,$87,$36,$60,$11,$BF,$BF,$AA ; C530
        .byte   $B1,$CB,$D9,$D9,$CC,$A6,$12,$93,$CD,$42,$D6,$6E,$26,$F5,$20,$3D ; C540
        .byte   $25,$95,$E2,$2B,$D6,$E1,$1E,$6D,$DD,$73,$A3,$27,$7A,$28,$37,$D9 ; C550
        .byte   $CC,$F4,$34,$81,$10,$2F,$49,$AE,$04,$44,$C1,$A4,$23,$61,$7B,$A5 ; C560
        .byte   $ED,$2C,$6C,$63,$01,$7A,$EA,$1D,$70,$89,$18,$BB,$8E,$A5,$3F,$F7 ; C570
        .byte   $CB,$8C,$0F,$12,$75,$7D,$60,$DD,$95,$F1,$5F,$12,$93,$59,$B4,$D6 ; C580
        .byte   $24,$72,$4A,$D1,$D1,$B9,$DB,$D4,$78,$6C,$FF,$26,$2E,$8A,$49,$1B ; C590
        .byte   $12,$FB,$DC,$5F,$86,$65,$0F,$9B,$F3,$28,$15,$A6,$2C,$9F,$B1,$FD ; C5A0
        .byte   $4B,$14,$2F,$4C,$27,$6D,$D0,$B6,$25,$DA,$58,$3F,$9C,$85,$58,$79 ; C5B0
        .byte   $AB,$3B,$09,$14,$A2,$3F,$CD,$D0,$45,$3A,$C8,$35,$8B,$38,$9F,$3E ; C5C0
        .byte   $B4,$C1,$2C,$95,$34,$B4,$99,$31,$BA,$35,$3E,$7B,$A9,$21,$8E,$E5 ; C5D0
        .byte   $36,$43,$71,$3E,$66,$30,$F1,$7C,$F3,$07,$E0,$0E,$7A,$E0,$AB,$57 ; C5E0
        .byte   $08,$3F,$6D,$9D,$BF,$0A,$2B,$EF,$54,$D2,$58,$24,$4D,$96,$9E,$64 ; C5F0
        .byte   $2A,$4C,$52,$67,$D5,$48,$63,$28,$C5,$EA,$D0,$1C,$23,$79,$48,$31 ; C600
        .byte   $5A,$1B,$E8,$80,$48,$DA,$4D,$65,$A3,$89,$7B,$3A,$7D,$20,$97,$9E ; C610
        .byte   $E5,$43,$80,$39,$23,$4F,$36,$A1,$12,$3B,$51,$47,$6F,$3E,$F1,$57 ; C620
        .byte   $6E,$C3,$9D,$8D,$66,$BD,$74,$FA,$68,$3E,$24,$F3,$31,$1E,$2E,$76 ; C630
        .byte   $55,$64,$1D,$6E,$DE,$2A,$A4,$3A,$BB,$E7,$BB,$F6,$58,$2C,$3E,$1A ; C640
        .byte   $E4,$E5,$6B,$4D,$83,$33,$52,$BC,$6C,$AF,$56,$5E,$CC,$B6,$AD,$65 ; C650
        .byte   $F8,$ED,$50,$B2,$26,$AC,$27,$AB,$25,$4C,$1A,$D8,$53,$75,$51,$B4 ; C660
        .byte   $DA,$99,$A3,$73,$2E,$DE,$57,$65,$1F,$BB,$DC,$2B,$79,$F8,$1E,$10 ; C670
        .byte   $06,$27,$FB,$77,$21,$CB,$32,$23,$DF,$99,$2B,$27,$6D,$B7,$28,$71 ; C680
        .byte   $6C,$EC,$5B,$5D,$23,$79,$4E,$26,$7B,$6E,$2E,$6A,$A2,$EE,$65,$84 ; C690
        .byte   $69,$E4,$ED,$E6,$4F,$29,$FC,$E7,$75,$4C,$19,$3A,$6C,$77,$EE,$76 ; C6A0
        .byte   $6E,$02,$8D,$1B,$08,$CB,$27,$65,$ED,$5E,$C9,$4E,$36,$AD,$AE,$38 ; C6B0
        .byte   $0A,$EB,$AB,$0C,$B3,$6F,$69,$76,$A6,$ED,$EA,$5D,$5A,$2A,$81,$93 ; C6C0
        .byte   $F5,$F9,$5A,$69,$0E,$A6,$01,$75,$E7,$61,$5A,$F7,$B0,$2D,$6E,$76 ; C6D0
        .byte   $BF,$FF,$3E,$49,$A6,$4A,$F3,$32,$E6,$DD,$33,$4D,$AE,$21,$51,$89 ; C6E0
        .byte   $DA,$86,$E0,$47,$C0,$FF,$DE,$6D,$2B,$1F,$5F,$A3,$14,$22,$DA,$8E ; C6F0
        .byte   $6E,$6D,$D8,$CE,$0E,$A6,$47,$37,$30,$71,$DF,$B2,$36,$08,$69,$68 ; C700
        .byte   $6C,$44,$90,$24,$C1,$D4,$EF,$53,$15,$75,$54,$81,$F2,$78,$9B,$A3 ; C710
        .byte   $3A,$77,$F3,$6A,$76,$5F,$64,$94,$C2,$35,$A5,$31,$5F,$D9,$60,$01 ; C720
        .byte   $E6,$84,$E1,$3C,$D5,$FF,$0E,$39,$C5,$4A,$A1,$6D,$51,$1B,$4B,$28 ; C730
        .byte   $22,$62,$6E,$55,$AF,$CD,$D7,$7B,$BF,$5B,$6E,$6B,$39,$3E,$B6,$C6 ; C740
        .byte   $6C,$BD,$25,$C2,$23,$2B,$F9,$D9,$F0,$6C,$47,$A4,$88,$6E,$3A,$FA ; C750
        .byte   $1F,$29,$35,$3D,$FA,$7C,$B6,$38,$31,$76,$6C,$77,$F9,$1E,$9B,$AE ; C760
        .byte   $C4,$22,$50,$AA,$99,$C7,$D4,$CE,$A3,$7C,$08,$F0,$7F,$52,$58,$E6 ; C770
        .byte   $44,$86,$A8,$EC,$64,$2B,$D8,$76,$8D,$2C,$46,$BA,$35,$25,$A3,$22 ; C780
        .byte   $27,$B7,$DB,$A8,$6B,$98,$72,$63,$23,$23,$06,$3B,$33,$61,$F5,$7F ; C790
        .byte   $B9,$55,$B2,$F4,$2C,$F2,$2D,$0C,$B5,$72,$10,$FA,$2A,$FB,$6E,$38 ; C7A0
        .byte   $24,$60,$35,$B1,$D9,$89,$E5,$F4,$78,$79,$27,$6C,$6D,$2C,$6E,$38 ; C7B0
        .byte   $7E,$91,$61,$37,$1A,$5B,$5A,$28,$A6,$B4,$A5,$39,$23,$85,$A0,$A2 ; C7C0
        .byte   $6B,$61,$5A,$20,$ED,$1E,$76,$D5,$22,$45,$E3,$99,$12,$0F,$AC,$8E ; C7D0
        .byte   $EB,$44,$EB,$E8,$21,$A2,$35,$A2,$F8,$B6,$6E,$DA,$01,$63,$64,$4C ; C7E0
        .byte   $0F,$61,$28,$5B,$C3,$DF,$02,$79,$41,$EC,$BA,$BA,$C7,$D1,$78,$8C ; C7F0
        .byte   $06,$B8,$3E,$BD,$15,$B9,$72,$71,$75,$16,$6C,$6E,$2B,$B8,$23,$99 ; C800
        .byte   $AA,$9E,$66,$27,$33,$AD,$7A,$77,$C9,$5B,$07,$A8,$B2,$E5,$1C,$81 ; C810
        .byte   $B6,$25,$10,$34,$33,$EA,$23,$23,$F1,$5E,$05,$7C,$DD,$BC,$D7,$A5 ; C820
        .byte   $E5,$5E,$38,$C2,$25,$5A,$5A,$23,$6F,$50,$61,$5C,$79,$F9,$71,$71 ; C830
        .byte   $04,$FE,$AA,$EB,$0B,$84,$B9,$D2,$B9,$DF,$90,$67,$ED,$A9,$07,$A7 ; C840
        .byte   $8E,$36,$29,$D7,$C1,$57,$65,$08,$82,$FC,$7E,$AC,$45,$77,$1B,$BE ; C850
        .byte   $00,$D9,$A9,$82,$B1,$B2,$F1,$82,$7E,$9E,$7D,$5A,$2A,$EF,$F2,$6D ; C860
        .byte   $25,$62,$BD,$F8,$F0,$E4,$C8,$17,$03,$0B,$CD,$95,$EA,$69,$06,$71 ; C870
        .byte   $27,$F5,$29,$16,$2C,$96,$17,$0F,$2A,$65,$22,$27,$B2,$9D,$29,$69 ; C880
        .byte   $87,$10,$6F,$56,$B3,$3D,$B7,$63,$64,$24,$95,$0A,$A1,$2C,$66,$7D ; C890
        .byte   $27,$A5,$58,$29,$DC,$5E,$7D,$19,$4B,$94,$7F,$8D,$38,$BC,$7A,$DB ; C8A0
        .byte   $8A,$A5,$95,$3A,$F2,$96,$C4,$0C,$66,$C7,$A8,$06,$7D,$63,$ED,$38 ; C8B0
        .byte   $AD,$EA,$34,$25,$DB,$2A,$FA,$8C,$81,$34,$AD,$AA,$4D,$B3,$F9,$BD ; C8C0
        .byte   $05,$3E,$6A,$11,$F9,$6C,$5C,$94,$52,$DC,$3E,$A1,$9C,$25,$76,$FB ; C8D0
        .byte   $8A,$29,$78,$2C,$2A,$B3,$97,$50,$6B,$62,$23,$EE,$B5,$72,$EB,$D0 ; C8E0
        .byte   $4E,$34,$23,$33,$3F,$4F,$4A,$57,$63,$27,$A2,$58,$0A,$9B,$02,$00 ; C8F0
        .byte   $76,$F7,$2B,$84,$CE,$70,$C2,$05,$57,$18,$51,$46,$43,$18,$A5,$71 ; C900
        .byte   $03,$DE,$05,$3A,$DB,$34,$F8,$1A,$38,$7C,$BB,$78,$85,$8B,$26,$BB ; C910
        .byte   $4E,$10,$4C,$12,$06,$B8,$C2,$8A,$32,$18,$CC,$65,$04,$34,$06,$EA ; C920
        .byte   $66,$3D,$24,$28,$A7,$FD,$96,$72,$19,$C9,$7C,$0C,$00,$0B,$C8,$5A ; C930
        .byte   $38,$DD,$83,$61,$5E,$42,$90,$31,$73,$3B,$8C,$28,$E6,$61,$42,$E6 ; C940
        .byte   $48,$B9,$86,$44,$2F,$66,$AF,$54,$23,$F7,$84,$5D,$24,$07,$B2,$EE ; C950
        .byte   $E3,$03,$30,$60,$38,$25,$24,$A9,$F5,$B5,$4C,$77,$22,$B5,$A4,$F1 ; C960
        .byte   $1F,$30,$D6,$67,$31,$9D,$DC,$E3,$33,$30,$B2,$C6,$33,$2F,$3A,$1C ; C970
        .byte   $66,$33,$D5,$72,$0E,$0C,$22,$3F,$5A,$B9,$B7,$00,$9C,$B5,$9F,$31 ; C980
        .byte   $35,$99,$CC,$61,$3B,$9C,$21,$31,$B2,$C6,$33,$38,$59,$C6,$67,$76 ; C990
        .byte   $57,$0F,$0D,$23,$21,$23,$3B,$F4,$28,$C2,$20,$5E,$6D,$59,$67,$8B ; C9A0
        .byte   $62,$89,$2C,$FD,$BA,$AB,$3E,$7E,$C5,$94,$F6,$5A,$B0,$55,$A5,$27 ; C9B0
        .byte   $54,$3E,$AC,$5D,$48,$8D,$ED,$A0,$AB,$2C,$D6,$44,$C6,$2A,$17,$66 ; C9C0
        .byte   $85,$76,$A8,$E7,$D0,$99,$85,$24,$A7,$D0,$2A,$DB,$F0,$3C,$6E,$16 ; C9D0
        .byte   $5A,$53,$A5,$D2,$22,$24,$56,$6C,$2B,$C1,$CD,$B9,$2B,$71,$68,$4C ; C9E0
        .byte   $4B,$8C,$8C,$BB,$1E,$89,$3F,$69,$21,$54,$2A,$DF,$5A,$10,$C3,$D1 ; C9F0
        .byte   $2E,$F2,$23,$B7,$A8,$4F,$27,$EC,$65,$28,$22,$60,$12,$DA,$21,$57 ; CA00
        .byte   $DB,$1B,$32,$00,$13,$DB,$8A,$D6,$3E,$F9,$73,$42,$6C,$F6,$F3,$3E ; CA10
        .byte   $0F,$B8,$BC,$34,$70,$6B,$6C,$52,$3F,$3C,$DB,$9A,$8E,$FD,$45,$3E ; CA20
        .byte   $1A,$3F,$A7,$CB,$38,$64,$9B,$F7,$16,$01,$97,$5E,$87,$13,$E8,$03 ; CA30
        .byte   $50,$C5,$B7,$B2,$33,$10,$61,$C9,$8F,$A2,$04,$FE,$68,$10,$54,$79 ; CA40
        .byte   $31,$62,$FA,$1B,$A0,$66,$2C,$26,$B2,$25,$5B,$75,$48,$E9,$D2,$13 ; CA50
        .byte   $62,$39,$B7,$1E,$A3,$B0,$DA,$A6,$3A,$AB,$BE,$07,$A6,$78,$23,$F7 ; CA60
        .byte   $1A,$2A,$3E,$3F,$0E,$CA,$18,$2B,$D7,$FB,$5C,$3E,$B1,$03,$1E,$44 ; CA70
        .byte   $AC,$CB,$D4,$C9,$47,$07,$7A,$B4,$A5,$E9,$C2,$2B,$64,$7B,$1A,$AB ; CA80
        .byte   $B7,$92,$2B,$25,$33,$DD,$05,$D5,$27,$B7,$82,$69,$A6,$79,$5A,$3F ; CA90
        .byte   $AA,$48,$21,$36,$9B,$C0,$CE,$30,$07,$2C,$4A,$F9,$BD,$4C,$66,$EB ; CAA0
        .byte   $AC,$CE,$3C,$E6,$DC,$74,$E7,$C4,$A8,$FC,$7B,$2B,$26,$F3,$EA,$64 ; CAB0
        .byte   $6C,$0D,$A3,$B8,$72,$7E,$63,$E0,$67,$6A,$95,$18,$B6,$D3,$23,$90 ; CAC0
        .byte   $35,$6D,$6E,$9B,$DB,$28,$6E,$0F,$36,$33,$6E,$2D,$18,$C2,$26,$B0 ; CAD0
        .byte   $28,$54,$A1,$51,$93,$EE,$DE,$63,$BA,$36,$32,$96,$C7,$17,$EA,$0D ; CAE0
        .byte   $DC,$3F,$B0,$A0,$71,$B3,$B5,$3B,$76,$41,$DD,$6E,$EB,$5E,$C8,$F8 ; CAF0
        .byte   $71,$3B,$3E,$21,$A2,$3F,$8F,$36,$E7,$50,$3E,$8A,$3F,$26,$A8,$3B ; CB00
        .byte   $35,$20,$37,$72,$8D,$E6,$DC,$1B,$14,$79,$CD,$70,$07,$0A,$65,$F0 ; CB10
        .byte   $76,$F6,$2C,$8F,$E0,$F4,$3E,$30,$50,$C9,$D4,$7A,$6B,$87,$33,$60 ; CB20
        .byte   $22,$7B,$2C,$E2,$9B,$28,$DE,$91,$E6,$8B,$23,$F8,$33,$3C,$31,$88 ; CB30
        .byte   $53,$28,$75,$22,$EA,$21,$6D,$83,$E4,$09,$62,$75,$64,$B9,$F3,$61 ; CB40
        .byte   $22,$F5,$B5,$3A,$3E,$79,$A9,$3F,$F5,$13,$F3,$B9,$B7,$22,$41,$22 ; CB50
        .byte   $5D,$8A,$4E,$DC,$29,$93,$59,$6D,$59,$44,$64,$BB,$5B,$43,$1F,$29 ; CB60
        .byte   $A0,$97,$25,$F5,$21,$29,$AD,$2B,$87,$7E,$CB,$6D,$0B,$DA,$71,$5A ; CB70
        .byte   $B5,$98,$6C,$4E,$1E,$67,$5A,$3F,$4F,$79,$D8,$3B,$88,$C2,$3B,$29 ; CB80
        .byte   $66,$FB,$E2,$4B,$4A,$E6,$E4,$23,$B5,$FD,$6E,$8B,$B5,$14,$C8,$23 ; CB90
        .byte   $17,$78,$D6,$38,$6E,$24,$F6,$97,$65,$2C,$7E,$36,$D0,$2B,$25,$61 ; CBA0
        .byte   $C5,$65,$33,$29,$3F,$B4,$65,$01,$6D,$49,$11,$F3,$9B,$10,$4A,$72 ; CBB0
        .byte   $D5,$27,$27,$96,$26,$2C,$DC,$3F,$F0,$8D,$81,$44,$27,$45,$79,$BA ; CBC0
        .byte   $24,$59,$55,$94,$F4,$EF,$00,$A8,$B1,$72,$21,$3E,$7C,$71,$5E,$6D ; CBD0
        .byte   $38,$1B,$6C,$DD,$1B,$3E,$F6,$2A,$A9,$A6,$34,$5C,$7D,$F3,$45,$F5 ; CBE0
        .byte   $51,$0F,$EA,$57,$7A,$6A,$3E,$83,$FE,$AF,$78,$E3,$DB,$CC,$22,$D4 ; CBF0
        .byte   $44,$AE,$7C,$A8,$CC,$2C,$D1,$A4,$65,$75,$0D,$ED,$2A,$BF,$03,$77 ; CC00
        .byte   $C3,$5C,$2B,$10,$2F,$74,$42,$B7,$29,$D5,$6F,$9B,$56,$79,$53,$A6 ; CC10
        .byte   $B5,$5F,$2D,$1E,$DE,$E0,$1C,$39,$B7,$2A,$69,$21,$BC,$80,$A7,$3F ; CC20
        .byte   $5E,$69,$7E,$27,$2A,$6D,$24,$28,$FD,$10,$35,$D4,$81,$47,$EF,$29 ; CC30
        .byte   $43,$52,$79,$03,$D0,$CE,$40,$56,$C9,$33,$B4,$4B,$33,$60,$4F,$BF ; CC40
        .byte   $57,$03,$66,$95,$71,$C3,$EF,$5A,$09,$68,$3F,$A6,$D5,$CC,$68,$B5 ; CC50
        .byte   $2B,$66,$05,$B7,$9A,$9A,$33,$64,$7A,$D4,$AA,$CE,$C1,$F6,$6F,$F7 ; CC60
        .byte   $D9,$DF,$60,$22,$14,$29,$78,$B4,$41,$E7,$CF,$9E,$8A,$72,$DB,$6D ; CC70
        .byte   $63,$77,$DD,$25,$6F,$59,$E0,$D7,$CC,$A3,$72,$71,$27,$5C,$54,$63 ; CC80
        .byte   $55,$43,$D9,$22,$C7,$2B,$28,$5C,$06,$58,$AE,$7A,$F0,$8F,$03,$63 ; CC90
        .byte   $78,$0D,$52,$7E,$22,$FB,$78,$52,$21,$72,$5A,$D5,$32,$31,$DD,$4D ; CCA0
        .byte   $1A,$28,$18,$0C,$B1,$54,$23,$F4,$4F,$0E,$97,$5B,$25,$95,$91,$C4 ; CCB0
        .byte   $D4,$BB,$D1,$6D,$2A,$F7,$36,$EE,$31,$6C,$15,$77,$BC,$A3,$6D,$B4 ; CCC0
        .byte   $9D,$6C,$8B,$E0,$8F,$C9,$72,$C2,$50,$DA,$71,$1D,$90,$1B,$62,$87 ; CCD0
        .byte   $5D,$63,$35,$20,$3F,$6B,$2B,$33,$9D,$5C,$3E,$7D,$8B,$C5,$0B,$90 ; CCE0
        .byte   $1B,$AC,$6D,$B4,$7E,$63,$E0,$AE,$0F,$99,$23,$35,$E7,$10,$67,$3D ; CCF0
        .byte   $C6,$A9,$2E,$0A,$50,$C6,$EE,$4F,$22,$90,$3B,$D2,$80,$1A,$E8,$DB ; CD00
        .byte   $3C,$3D,$47,$28,$30,$F9,$78,$5B,$D0,$CE,$EB,$95,$E9,$4D,$DD,$92 ; CD10
        .byte   $E5,$A9,$60,$BB,$2B,$ED,$27,$15,$04,$61,$9B,$F7,$DC,$03,$95,$70 ; CD20
        .byte   $F5,$2D,$B0,$A2,$64,$50,$59,$5D,$D9,$22,$DA,$99,$9C,$8C,$A1,$8C ; CD30
        .byte   $3E,$64,$CB,$5A,$D2,$4D,$51,$EF,$28,$2F,$64,$02,$C0,$5A,$B4,$60 ; CD40
        .byte   $78,$66,$53,$03,$95,$CB,$32,$D7,$42,$C8,$54,$F4,$3B,$2F,$B6,$1C ; CD50
        .byte   $28,$3F,$27,$59,$79,$14,$09,$7E,$2D,$F2,$B3,$E0,$E2,$B7,$51,$F7 ; CD60
        .byte   $DC,$60,$CD,$8F,$05,$9B,$3E,$31,$DC,$D4,$3B,$82,$47,$87,$62,$76 ; CD70
        .byte   $A6,$DE,$00,$C3,$83,$D2,$02,$60,$EC,$7A,$2B,$A6,$71,$27,$78,$E4 ; CD80
        .byte   $7A,$19,$15,$8D,$B7,$22,$7B,$38,$28,$C7,$9B,$5B,$C9,$9B,$B2,$07 ; CD90
        .byte   $70,$25,$CF,$97,$10,$22,$4C,$27,$38,$29,$FB,$D5,$21,$41,$31,$B3 ; CDA0
        .byte   $ED,$6E,$5B,$B9,$ED,$6D,$31,$01,$99,$11,$5A,$71,$3B,$EC,$2F,$2A ; CDB0
        .byte   $4B,$F5,$F7,$2D,$4B,$74,$39,$47,$7A,$6F,$89,$78,$4E,$4B,$20,$CB ; CDC0
        .byte   $20,$DA,$D5,$22,$DA,$24,$54,$40,$75,$6D,$3F,$25,$73,$91,$E4,$06 ; CDD0
        .byte   $18,$3F,$35,$FE,$E9,$D2,$77,$34,$DC,$9A,$25,$3E,$B3,$C2,$3C,$78 ; CDE0
        .byte   $1E,$6C,$3E,$DA,$E8,$0E,$90,$3E,$58,$8C,$3B,$74,$77,$F3,$D1,$BD ; CDF0
        .byte   $9B,$27,$7A,$25,$AB,$9F,$D8,$EC,$13,$9B,$83,$F6,$8C,$7A,$5B,$A1 ; CE00
        .byte   $A4,$3C,$5A,$63,$DB,$6E,$DF,$80,$BA,$2B,$31,$82,$A9,$FF,$A9,$5C ; CE10
        .byte   $F2,$E2,$2C,$08,$36,$A5,$E5,$79,$51,$6F,$D6,$D1,$95,$4D,$64,$59 ; CE20
        .byte   $BF,$41,$79,$76,$8E,$C7,$52,$B8,$53,$BB,$BC,$BC,$78,$22,$25,$62 ; CE30
        .byte   $0D,$29,$9A,$D1,$67,$DC,$C7,$5E,$8F,$87,$C7,$15,$E9,$AE,$E0,$72 ; CE40
        .byte   $05,$1F,$B1,$6D,$6C,$25,$64,$2A,$7E,$9B,$A8,$69,$BD,$2A,$63,$AB ; CE50
        .byte   $E5,$C4,$76,$13,$5C,$7E,$2F,$55,$9D,$48,$65,$EA,$29,$59,$37,$33 ; CE60
        .byte   $06,$58,$90,$63,$29,$59,$5F,$BE,$6A,$2A,$2C,$64,$6C,$9E,$9A,$2B ; CE70
        .byte   $EB,$44,$7A,$10,$6C,$40,$6B,$57,$4C,$D7,$91,$75,$AE,$71,$25,$23 ; CE80
        .byte   $26,$B1,$FF,$79,$23,$13,$38,$BF,$BA,$90,$D5,$6F,$56,$D6,$5F,$A2 ; CE90
        .byte   $8E,$AC,$76,$1F,$2E,$72,$F5,$A6,$04,$6D,$21,$A6,$A6,$E5,$78,$A4 ; CEA0
        .byte   $72,$21,$B6,$E9,$74,$CC,$28,$AD,$24,$47,$AB,$38,$EF,$73,$58,$59 ; CEB0
        .byte   $9D,$AC,$BD,$45,$9D,$AC,$77,$1E,$2B,$68,$23,$24,$7A,$76,$42,$5E ; CEC0
        .byte   $64,$3B,$2A,$A3,$2C,$A5,$8F,$BA,$85,$BB,$8A,$66,$F8,$72,$58,$F3 ; CED0
        .byte   $DF,$57,$18,$1B,$68,$79,$EF,$BC,$BC,$18,$2E,$5A,$7D,$35,$28,$78 ; CEE0
        .byte   $32,$4C,$4D,$AF,$28,$7B,$5B,$0E,$D3,$2A,$31,$E6,$C4,$13,$76,$4E ; CEF0
        .byte   $F2,$F0,$E4,$2F,$12,$5A,$6C,$D2,$5C,$9F,$DD,$6A,$45,$59,$3E,$B0 ; CF00
        .byte   $27,$B8,$75,$55,$6C,$0E,$E4,$F2,$2D,$B9,$3B,$1F,$2E,$90,$72,$2A ; CF10
        .byte   $9E,$8C,$3E,$6B,$81,$E4,$46,$6D,$2B,$58,$22,$29,$13,$27,$2F,$5B ; CF20
        .byte   $B6,$C2,$3E,$22,$B0,$71,$7D,$DB,$23,$DD,$AB,$00,$65,$68,$A3,$15 ; CF30
        .byte   $72,$9C,$3F,$9E,$57,$71,$68,$76,$83,$5C,$18,$EA,$B8,$05,$44,$38 ; CF40
        .byte   $46,$80,$E1,$48,$3C,$03,$2F,$E5,$EC,$E3,$D6,$83,$83,$6D,$00,$CA ; CF50
        .byte   $6A,$CE,$7A,$67,$9B,$30,$60,$37,$9D,$CE,$03,$36,$01,$69,$B3,$4A ; CF60
        .byte   $75,$7D,$BD,$48,$AB,$2B,$33,$15,$55,$95,$61,$26,$65,$3C,$23,$79 ; CF70
        .byte   $E6,$CC,$09,$5A,$8D,$2A,$C2,$42,$1B,$1C,$1A,$1D,$2B,$BE,$46,$60 ; CF80
        .byte   $26,$CC,$C2,$39,$54,$1D,$AA,$73,$1D,$0E,$5E,$76,$A0,$23,$E1,$83 ; CF90
        .byte   $6C,$C5,$4D,$EF,$63,$FA,$C9,$CF,$54,$B6,$7D,$F2,$2C,$1A,$E7,$66 ; CFA0
        .byte   $28,$41,$E0,$2B,$3F,$3B,$E5,$63,$E7,$C9,$9E,$45,$1A,$A9,$CB,$C5 ; CFB0
        .byte   $35,$22,$77,$1B,$72,$63,$C5,$52,$6E,$69,$15,$48,$1C,$3A,$A6,$99 ; CFC0
        .byte   $63,$49,$CA,$B2,$AB,$5A,$46,$6C,$AD,$A5,$21,$7A,$21,$76,$C9,$A2 ; CFD0
        .byte   $35,$97,$3B,$78,$5A,$B0,$9A,$D3,$BA,$AC,$88,$8E,$75,$29,$2A,$5F ; CFE0
        .byte   $43,$6D,$24,$5B,$77,$22,$27,$EA,$D6,$F8,$6C,$A3,$A3,$29,$42,$24 ; CFF0

; ======================================================================
; ОЗУ под ПЗУ $D800-$FDFF: сжатые блоки (формат Homesoft), не код
; ======================================================================

        .org    $D800

; Блок 0 (оверлей 0, часть 2).
        .byte   $34,$1E,$C4,$29,$7E,$CB,$4A,$C8,$B9,$87,$32,$6C,$23,$DF,$4A,$E9 ; D800
        .byte   $EA,$29,$A8,$D5,$59,$8A,$F8,$C7,$92,$26,$21,$F7,$B8,$B0,$22,$5F ; D810
        .byte   $81,$F8,$4A,$3E,$B0,$96,$6C,$99,$29,$25,$38,$96,$46,$6B,$22,$09 ; D820
        .byte   $16,$62,$76,$DF,$97,$30,$3E,$D4,$80,$3B,$C0,$6E,$41,$63,$53,$25 ; D830
        .byte   $64,$52,$B3,$2E,$EC,$3E,$A9,$E2,$2B,$6F,$57,$7D,$36,$F2,$B8,$3D ; D840
        .byte   $C4,$33,$83,$01,$82,$07,$87,$8E,$25,$28,$21,$5A,$CA,$7D,$6A,$58 ; D850
        .byte   $2C,$A9,$F7,$2B,$2A,$5D,$0A,$00,$1A,$BD,$25,$F6,$18,$10,$0B,$ED ; D860
        .byte   $22,$A2,$29,$99,$1D,$BD,$41,$48,$65,$01,$78,$9F,$D4,$56,$6F,$62 ; D870
        .byte   $5B,$EA,$28,$C2,$AD,$8F,$30,$6C,$76,$35,$B1,$D8,$CE,$85,$D6,$60 ; D880
        .byte   $77,$AC,$78,$7D,$E5,$C7,$2B,$1B,$EE,$E7,$D3,$BE,$15,$C3,$E0,$F7 ; D890
        .byte   $22,$1E,$27,$1A,$08,$2F,$B5,$61,$B2,$88,$77,$13,$E1,$11,$5F,$72 ; D8A0
        .byte   $F5,$8F,$31,$A4,$E0,$66,$F9,$13,$56,$21,$11,$27,$AA,$4C,$26,$A0 ; D8B0
        .byte   $3F,$48,$4B,$6F,$AB,$2E,$56,$79,$C7,$BE,$DE,$1D,$EA,$F8,$27,$97 ; D8C0
        .byte   $98,$2A,$D8,$70,$29,$7D,$D2,$63,$B6,$EA,$C8,$CA,$56,$7A,$F9,$73 ; D8D0
        .byte   $27,$27,$22,$48,$2F,$3E,$EB,$5A,$9D,$94,$BA,$9B,$C0,$9E,$80,$77 ; D8E0
        .byte   $C9,$CD,$5A,$36,$1E,$F3,$41,$BA,$87,$FE,$E6,$47,$24,$19,$3D,$30 ; D8F0
        .byte   $79,$7E,$43,$A6,$CB,$D3,$3E,$13,$68,$A1,$D9,$86,$F5,$10,$E8,$27 ; D900
        .byte   $CD,$C4,$8B,$71,$D1,$F6,$BB,$88,$4E,$21,$E4,$6A,$1F,$31,$0F,$AB ; D910
        .byte   $E1,$1A,$57,$26,$3B,$D8,$67,$70,$8B,$2B,$21,$C1,$C1,$18,$E5,$EF ; D920
        .byte   $3E,$29,$49,$CE,$6C,$DA,$6B,$48,$5F,$27,$25,$4B,$F0,$3E,$2A,$79 ; D930
        .byte   $23,$8D,$29,$8C,$1A,$CE,$DE,$E0,$2B,$EF,$15,$3E,$8D,$72,$3B,$AB ; D940
        .byte   $DD,$54,$CE,$B6,$42,$AC,$48,$3E,$55,$DE,$2B,$2C,$32,$71,$7A,$E3 ; D950
        .byte   $02,$6C,$F1,$48,$75,$6D,$21,$6C,$81,$34,$41,$51,$AB,$8D,$23,$2C ; D960
        .byte   $25,$6D,$5F,$8E,$2F,$27,$95,$79,$E2,$0C,$21,$6E,$D9,$1B,$D1,$9D ; D970
        .byte   $69,$E5,$DC,$1A,$9C,$32,$4E,$B0,$35,$6E,$63,$77,$B6,$5B,$7A,$2C ; D980
        .byte   $1A,$BA,$B2,$02,$3E,$D8,$66,$24,$6E,$F8,$33,$25,$72,$6E,$A2,$23 ; D990
        .byte   $4F,$0D,$58,$51,$0D,$84,$3E,$34,$60,$79,$76,$51,$78,$23,$B3,$F2 ; D9A0
        .byte   $2D,$05,$60,$00,$F1,$D7,$49,$E8,$1A,$74,$4D,$07,$26,$C0,$0E,$42 ; D9B0
        .byte   $91,$05,$9D,$71,$21,$80,$1F,$03,$4B,$31,$E0,$D0,$05,$34,$3E,$CD ; D9C0
        .byte   $0F,$2E,$EE,$63,$66,$3D,$18,$A0,$19,$E9,$D2,$8D,$C1,$71,$7F,$4F ; D9D0
        .byte   $95,$CD,$9E,$67,$08,$F0,$01,$9E,$25,$6C,$6F,$64,$7A,$FE,$94,$4A ; D9E0
        .byte   $3B,$D0,$48,$53,$24,$5A,$6D,$6F,$F8,$32,$50,$51,$9C,$04,$84,$52 ; D9F0
        .byte   $54,$71,$E3,$31,$4F,$C0,$D4,$34,$64,$2D,$45,$8F,$7B,$8B,$C5,$30 ; DA00
        .byte   $22,$37,$5C,$69,$3E,$47,$26,$D4,$89,$4D,$C9,$88,$FB,$32,$25,$6E ; DA10
        .byte   $B0,$53,$E4,$61,$97,$0A,$32,$E6,$43,$AB,$29,$69,$21,$BD,$B5,$28 ; DA20
        .byte   $5D,$22,$2B,$6F,$02,$63,$3E,$B2,$6C,$37,$DB,$D7,$65,$8B,$50,$2D ; DA30
        .byte   $B6,$C4,$D2,$07,$4D,$6D,$6A,$7E,$91,$F9,$B3,$65,$11,$81,$6E,$75 ; DA40
        .byte   $D0,$79,$36,$2F,$3F,$6B,$33,$1E,$51,$CD,$25,$6D,$8D,$28,$86,$D4 ; DA50
        .byte   $78,$D2,$0B,$5E,$A4,$36,$92,$2B,$D4,$2C,$41,$5D,$35,$AD,$79,$E4 ; DA60
        .byte   $38,$78,$39,$81,$33,$6E,$25,$45,$AA,$76,$2C,$64,$38,$4F,$5A,$FC ; DA70
        .byte   $4C,$2B,$64,$E9,$AB,$3F,$3E,$35,$DC,$32,$64,$72,$BC,$09,$2B,$BC ; DA80
        .byte   $51,$BB,$27,$AD,$39,$A9,$2B,$82,$4D,$43,$7E,$E4,$34,$43,$45,$71 ; DA90
        .byte   $9B,$63,$72,$69,$26,$29,$3E,$F4,$6D,$63,$24,$96,$64,$49,$25,$EE ; DAA0
        .byte   $56,$38,$62,$77,$F5,$3E,$51,$A2,$79,$7B,$79,$85,$73,$EB,$76,$BD ; DAB0
        .byte   $8F,$AB,$D7,$24,$75,$BD,$6A,$6D,$87,$1B,$2A,$09,$F2,$76,$E5,$AF ; DAC0
        .byte   $32,$38,$A5,$53,$2C,$BB,$2D,$0C,$94,$40,$54,$2B,$31,$0E,$AE,$0B ; DAD0
        .byte   $BF,$29,$2F,$5F,$36,$2B,$A6,$7A,$6C,$6A,$C3,$34,$31,$EB,$24,$3C ; DAE0
        .byte   $22,$7A,$3B,$DB,$2E,$22,$5A,$73,$77,$E9,$78,$54,$A1,$A5,$30,$77 ; DAF0
        .byte   $00,$5A,$3C,$BB,$BD,$0D,$21,$19,$CD,$78,$4D,$14,$14,$3F,$88,$06 ; DB00
        .byte   $C8,$6A,$BA,$64,$32,$6C,$FC,$D8,$8D,$4E,$B6,$64,$2B,$63,$D8,$F8 ; DB10
        .byte   $F1,$65,$26,$AB,$70,$A4,$1C,$73,$69,$7C,$BA,$21,$9E,$11,$60,$4C ; DB20
        .byte   $77,$CD,$80,$D7,$3E,$1A,$A5,$16,$6D,$C9,$D5,$31,$01,$3E,$6E,$90 ; DB30
        .byte   $5A,$77,$D7,$52,$4F,$16,$04,$F5,$76,$F5,$7A,$6E,$27,$E0,$AB,$ED ; DB40
        .byte   $78,$62,$76,$7E,$DE,$20,$AE,$00,$99,$E3,$B8,$F9,$35,$3C,$3F,$77 ; DB50
        .byte   $3E,$7C,$22,$B7,$6F,$BD,$D3,$2D,$DB,$DC,$6D,$64,$DD,$AA,$21,$D2 ; DB60
        .byte   $28,$71,$23,$5A,$79,$25,$77,$FF,$DB,$C4,$15,$2C,$2B,$DD,$2D,$6F ; DB70
        .byte   $66,$AE,$8B,$E9,$DB,$60,$74,$3A,$AE,$3F,$76,$3F,$69,$23,$77,$A7 ; DB80
        .byte   $2C,$5D,$3B,$1E,$72,$87,$2A,$71,$9E,$11,$76,$A1,$A2,$78,$47,$2D ; DB90
        .byte   $42,$22,$B1,$31,$F3,$61,$72,$70,$1B,$94,$71,$C1,$18,$9A,$51,$46 ; DBA0
        .byte   $22,$B4,$74,$3B,$34,$22,$CC,$96,$3E,$28,$60,$37,$12,$D9,$F0,$A6 ; DBB0
        .byte   $36,$11,$4A,$79,$4C,$22,$D5,$33,$0D,$79,$32,$FB,$0F,$3B,$90,$50 ; DBC0
        .byte   $1B,$89,$6C,$DA,$1B,$2E,$30,$6A,$8D,$98,$6F,$93,$8B,$65,$23,$C8 ; DBD0
        .byte   $5E,$16,$FC,$D8,$AB,$78,$AC,$52,$56,$11,$0D,$7A,$48,$AF,$26,$2B ; DBE0
        .byte   $90,$9C,$D5,$A7,$82,$AC,$26,$9E,$5A,$26,$EE,$72,$66,$75,$E1,$D7 ; DBF0
        .byte   $51,$0C,$C2,$D5,$79,$3A,$62,$A1,$3B,$30,$E8,$21,$97,$D8,$71,$16 ; DC00
        .byte   $C6,$6D,$61,$E1,$7A,$44,$A7,$2A,$52,$A0,$A8,$2C,$94,$12,$29,$28 ; DC10
        .byte   $0E,$5A,$12,$1B,$0B,$55,$6D,$BC,$34,$95,$46,$A8,$8D,$43,$59,$5E ; DC20
        .byte   $3F,$6E,$23,$16,$97,$43,$36,$63,$6D,$DB,$2E,$6D,$EA,$31,$19,$CB ; DC30
        .byte   $79,$49,$9A,$87,$C0,$4C,$19,$AE,$11,$F7,$1D,$41,$61,$38,$1E,$D4 ; DC40
        .byte   $31,$CC,$CE,$5A,$F0,$D1,$91,$26,$0D,$3E,$21,$27,$6D,$B9,$58,$ED ; DC50
        .byte   $63,$6F,$0C,$15,$38,$37,$F8,$C2,$CE,$3C,$2B,$99,$C2,$A6,$09,$09 ; DC60
        .byte   $E9,$D6,$A7,$EE,$41,$91,$56,$B2,$2A,$17,$AB,$7A,$34,$13,$A3,$D3 ; DC70
        .byte   $28,$49,$EF,$4F,$30,$64,$FA,$0C,$AD,$EF,$38,$8F,$7D,$AC,$DD,$57 ; DC80
        .byte   $97,$32,$26,$69,$B5,$55,$2B,$C7,$B4,$B4,$2A,$65,$B1,$34,$9C,$10 ; DC90
        .byte   $F8,$FE,$6A,$3F,$20,$D8,$35,$62,$AF,$79,$C8,$52,$3E,$1A,$E1,$77 ; DCA0
        .byte   $2A,$5B,$44,$19,$30,$66,$23,$28,$E9,$21,$7F,$85,$2E,$30,$2F,$3E ; DCB0
        .byte   $BC,$C1,$1F,$5A,$C7,$DC,$58,$73,$66,$00,$8E,$27,$28,$BA,$E4,$2A ; DCC0
        .byte   $F8,$22,$AC,$03,$32,$77,$6C,$1E,$32,$C1,$D0,$AE,$32,$F3,$6E,$41 ; DCD0
        .byte   $97,$85,$9C,$20,$A2,$84,$3E,$05,$30,$1F,$75,$4F,$0A,$98,$85,$4B ; DCE0
        .byte   $10,$AA,$40,$71,$D5,$77,$0F,$08,$E5,$D2,$1D,$5D,$10,$83,$2E,$50 ; DCF0
        .byte   $56,$6A,$98,$70,$07,$D7,$87,$36,$E7,$43,$60,$59,$63,$AB,$61,$96 ; DD00
        .byte   $69,$14,$78,$F6,$C4,$28,$D8,$0D,$C0,$3C,$24,$69,$E1,$16,$2C,$18 ; DD10
        .byte   $5B,$23,$62,$2A,$D9,$1A,$28,$22,$22,$33,$6F,$23,$70,$F9,$2E,$B0 ; DD20
        .byte   $1B,$80,$87,$4F,$63,$13,$C2,$2C,$33,$6D,$04,$DB,$3B,$DA,$B8,$65 ; DD30
        .byte   $C7,$BB,$D6,$FF,$4D,$08,$D8,$65,$D6,$5F,$54,$29,$DC,$8C,$EA,$60 ; DD40
        .byte   $E7,$22,$8E,$1D,$C2,$2C,$71,$35,$5A,$2E,$2D,$3E,$6F,$6F,$65,$23 ; DD50
        .byte   $C5,$D8,$2A,$FB,$73,$3F,$68,$2D,$75,$75,$55,$1C,$EE,$EB,$05,$8A ; DD60
        .byte   $DC,$33,$AD,$5F,$29,$D0,$66,$21,$DB,$04,$A9,$07,$08,$F4,$83,$B4 ; DD70
        .byte   $01,$FB,$24,$28,$9C,$A8,$B2,$8E,$A5,$05,$70,$DF,$86,$B7,$67,$70 ; DD80
        .byte   $2E,$4E,$27,$69,$20,$F9,$21,$D5,$A8,$D6,$76,$0F,$6F,$79,$32,$43 ; DD90
        .byte   $6F,$30,$35,$2F,$23,$7D,$C4,$D2,$F0,$3B,$B9,$7D,$58,$86,$7A,$24 ; DDA0
        .byte   $3B,$F3,$22,$8C,$BD,$28,$BD,$7D,$3D,$64,$32,$76,$93,$7C,$09,$0E ; DDB0
        .byte   $DE,$A0,$95,$57,$73,$DF,$68,$D5,$DA,$19,$30,$A7,$98,$48,$67,$69 ; DDC0
        .byte   $63,$7D,$60,$E4,$94,$74,$45,$51,$5B,$2C,$64,$9B,$FD,$59,$6B,$33 ; DDD0
        .byte   $85,$72,$AD,$3E,$33,$D1,$34,$72,$1E,$6D,$7A,$D2,$2B,$C3,$33,$0D ; DDE0
        .byte   $2C,$EB,$D2,$F2,$19,$78,$34,$BD,$6B,$2C,$C3,$02,$22,$B5,$4A,$C8 ; DDF0
        .byte   $8C,$ED,$69,$E7,$3F,$7F,$32,$25,$2B,$28,$C0,$1B,$3B,$4D,$34,$2B ; DE00
        .byte   $41,$9D,$A1,$CD,$21,$BB,$83,$56,$3E,$3F,$F2,$79,$94,$AF,$4B,$4E ; DE10
        .byte   $CD,$7A,$91,$92,$22,$A0,$65,$E4,$64,$28,$FD,$29,$52,$7A,$3E,$B3 ; DE20
        .byte   $5D,$79,$14,$52,$F3,$F0,$3B,$E3,$CD,$A2,$33,$38,$31,$1A,$6C,$6D ; DE30
        .byte   $E6,$2B,$87,$0B,$23,$AC,$88,$28,$B6,$D2,$77,$5B,$43,$18,$A9,$38 ; DE40
        .byte   $22,$1D,$69,$F2,$B8,$33,$F3,$6E,$A4,$21,$88,$99,$35,$AD,$10,$EE ; DE50
        .byte   $CD,$5A,$CE,$F5,$25,$46,$15,$A7,$64,$D6,$93,$E9,$76,$75,$5D,$18 ; DE60
        .byte   $AB,$8D,$DD,$28,$41,$FD,$74,$FB,$F4,$25,$22,$73,$29,$2B,$35,$3B ; DE70
        .byte   $39,$2D,$EB,$33,$CE,$EA,$81,$7A,$15,$B1,$9E,$A5,$22,$57,$E5,$C4 ; DE80
        .byte   $72,$79,$E6,$7A,$48,$6D,$FE,$74,$FC,$79,$77,$68,$D6,$B2,$6A,$EA ; DE90
        .byte   $6B,$4E,$44,$3F,$21,$24,$2B,$7E,$3B,$79,$25,$2E,$C7,$70,$64,$4D ; DEA0
        .byte   $F4,$C2,$07,$26,$7A,$25,$E6,$18,$01,$4D,$CF,$56,$A4,$FB,$68,$F2 ; DEB0
        .byte   $3F,$62,$77,$D7,$D6,$C5,$7A,$72,$1C,$DC,$22,$23,$D7,$89,$1A,$59 ; DEC0
        .byte   $76,$78,$0C,$21,$65,$44,$2A,$78,$40,$87,$E8,$D0,$86,$62,$96,$CF ; DED0
        .byte   $40,$64,$82,$33,$34,$2F,$B5,$8B,$98,$0C,$81,$2F,$22,$1D,$05,$C2 ; DEE0
        .byte   $81,$1C,$70,$A0,$1B,$5C,$28,$1A,$15,$E8,$BC,$00,$A2,$09,$0A,$5F ; DEF0
        .byte   $F9,$F2,$C4,$23,$40,$C3,$61,$99,$F4,$9A,$67,$85,$45,$7D,$50,$10 ; DF00
        .byte   $3C,$99,$72,$29,$AC,$77,$15,$CD,$B2,$38,$6A,$45,$F6,$22,$A0,$A1 ; DF10
        .byte   $11,$15,$81,$40,$03,$5E,$AA,$63,$62,$6F,$68,$5E,$03,$75,$E1,$BD ; DF20
        .byte   $DF,$1B,$C9,$B1,$EE,$BA,$84,$84,$C2,$32,$C0,$DC,$79,$31,$6A,$A5 ; DF30
        .byte   $F1,$33,$68,$65,$6E,$A8,$76,$B0,$0A,$93,$6F,$50,$6B,$50,$09,$E2 ; DF40
        .byte   $14,$F4,$78,$3C,$3D,$B7,$79,$5A,$77,$92,$49,$C8,$99,$CC,$33,$3D ; DF50
        .byte   $AC,$28,$92,$25,$30,$2A,$77,$22,$6C,$6B,$32,$5D,$B5,$20,$C4,$00 ; DF60
        .byte   $6D,$4E,$52,$2C,$D1,$22,$2A,$64,$4A,$05,$6B,$4B,$31,$51,$2E,$BF ; DF70
        .byte   $34,$46,$4C,$D3,$15,$0A,$36,$37,$00,$57,$2C,$D9,$6F,$55,$5E,$78 ; DF80
        .byte   $E9,$7A,$D0,$70,$04,$C2,$51,$9F,$8C,$C5,$4F,$C2,$8F,$8A,$24,$96 ; DF90
        .byte   $4A,$25,$22,$6A,$2D,$46,$27,$A8,$38,$04,$26,$32,$48,$B7,$26,$DA ; DFA0
        .byte   $B6,$74,$7F,$18,$82,$48,$96,$25,$33,$C9,$27,$34,$6D,$9D,$6E,$F3 ; DFB0
        .byte   $6C,$29,$E2,$B7,$8C,$5C,$61,$11,$20,$45,$52,$14,$8C,$27,$68,$71 ; DFC0
        .byte   $3E,$A8,$55,$11,$51,$F0,$34,$32,$24,$B7,$38,$C4,$61,$5D,$56,$16 ; DFD0
        .byte   $3A,$F1,$50,$65,$A6,$2A,$35,$32,$D9,$64,$5A,$5C,$AD,$CA,$C2,$A6 ; DFE0
        .byte   $C5,$24,$A6,$36,$A1,$21,$28,$6A,$D5,$56,$29,$54,$3B,$95,$90,$50 ; DFF0
        .byte   $25,$27,$B6,$DD,$6A,$42,$E7,$36,$E1,$53,$10,$19,$23,$A2,$55,$38 ; E000
        .byte   $32,$6A,$51,$33,$3F,$33,$9D,$88,$92,$B9,$B1,$72,$E2,$68,$35,$82 ; E010
        .byte   $0B,$00,$E5,$54,$76,$F7,$28,$63,$9F,$1D,$BD,$40,$72,$29,$13,$51 ; E020
        .byte   $5D,$61,$44,$2A,$40,$98,$CE,$51,$1E,$2F,$69,$4E,$6D,$40,$28,$3C ; E030
        .byte   $CE,$DB,$EB,$F7,$08,$BA,$66,$9C,$E7,$1C,$77,$28,$F5,$68,$55,$54 ; E040
        .byte   $9D,$C7,$1E,$BB,$AC,$FB,$A8,$2B,$86,$BE,$14,$26,$2A,$45,$A2,$27 ; E050
        .byte   $AA,$24,$57,$58,$77,$E5,$78,$DD,$8A,$1B,$2A,$62,$64,$57,$A4,$2C ; E060
        .byte   $CB,$61,$34,$5F,$3A,$36,$4A,$A5,$8A,$29,$2B,$16,$23,$CB,$C5,$27 ; E070
        .byte   $69,$3A,$61,$72,$0C,$00,$28,$3C,$24,$33,$34,$2A,$27,$3A,$BF,$2B ; E080
        .byte   $23,$25,$F0,$16,$BF,$7A,$21,$87,$CB,$A8,$51,$09,$39,$23,$28,$AF ; E090
        .byte   $9B,$54,$50,$3E,$4D,$71,$F3,$B9,$D5,$D6,$77,$07,$18,$51,$53,$1C ; E0A0
        .byte   $DB,$81,$CA,$A4,$32,$1E,$1F,$20,$9E,$82,$60,$A5,$0A,$68,$EF,$66 ; E0B0
        .byte   $00,$1B,$71,$D1,$72,$0E,$33,$8B,$C2,$E5,$5D,$30,$FB,$74,$FD,$C7 ; E0C0
        .byte   $0E,$42,$30,$D0,$22,$44,$8A,$63,$82,$27,$C2,$4C,$2A,$00,$21,$62 ; E0D0
        .byte   $AF,$76,$78,$24,$E8,$99,$12,$2E,$2C,$DD,$26,$2D,$F0,$62,$76,$14 ; E0E0
        .byte   $E5,$2B,$4E,$56,$AF,$38,$EC,$5D,$E6,$19,$FC,$74,$FE,$4E,$1C,$31 ; E0F0
        .byte   $85,$96,$73,$21,$3A,$64,$97,$63,$62,$61,$28,$26,$F8,$3C,$00,$22 ; E100
        .byte   $61,$3A,$F1,$3E,$3F,$35,$91,$2A,$3E,$29,$27,$24,$25,$5F,$76,$C5 ; E110
        .byte   $E5,$79,$23,$6D,$6C,$FA,$2A,$2B,$2E,$32,$34,$35,$B0,$3A,$23,$27 ; E120
        .byte   $6E,$05,$73,$2C,$60,$24,$56,$22,$20,$44,$67,$B8,$49,$A9,$88,$91 ; E130
        .byte   $11,$CF,$75,$64,$44,$78,$1A,$A1,$01,$07,$88,$2A,$31,$33,$11,$09 ; E140
        .byte   $44,$00,$98,$80,$00,$02 ; E150

; Блок 2 (оверлей 2): копируется в $4000-$59B6 и распаковывается в $4000-$97FF.
        .byte   $01,$21,$80,$00,$67,$D5,$23,$9B,$70,$03,$3B,$5E,$30,$44,$3E,$00 ; E156
        .byte   $31,$6F,$82,$19,$23,$70,$BE,$31,$3F,$62,$77,$FA,$35,$01,$C0,$03 ; E166
        .byte   $4C,$FE,$27,$11,$01,$7C,$C1,$2F,$51,$A8,$30,$04,$91,$F6,$C2,$82 ; E176
        .byte   $1C,$E1,$43,$88,$FD,$05,$2B,$24,$D1,$87,$DF,$0F,$E9,$61,$F3,$DC ; E186
        .byte   $D4,$6E,$DE,$40,$20,$38,$6E,$29,$4B,$1D,$C5,$73,$6C,$8E,$1B,$97 ; E196
        .byte   $34,$6C,$10,$78,$3F,$06,$03,$05,$1F,$C4,$4D,$62,$6F,$70,$B7,$7D ; E1A6
        .byte   $C7,$F8,$63,$27,$DF,$58,$91,$88,$42,$B8,$7D,$8F,$E7,$7D,$8C,$BE ; E1B6
        .byte   $33,$5A,$38,$6E,$EA,$1D,$B6,$01,$39,$6F,$A8,$6B,$5D,$B3,$CC,$F2 ; E1C6
        .byte   $CD,$0D,$76,$90,$4F,$28,$2F,$9B,$13,$98,$6F,$F6,$85,$A1,$FA,$30 ; E1D6
        .byte   $72,$D3,$6C,$6E,$23,$5D,$A9,$06,$78,$06,$2F,$7C,$2C,$96,$22,$2B ; E1E6
        .byte   $6C,$57,$28,$31,$21,$F7,$E3,$8D,$AA,$11,$D2,$72,$2C,$54,$29,$36 ; E1F6
        .byte   $37,$58,$CF,$3B,$52,$6F,$5E,$78,$FC,$7A,$74,$0E,$00,$89,$62,$CE ; E206
        .byte   $62,$63,$61,$1D,$2D,$7F,$21,$8C,$A0,$98,$1E,$43,$7A,$83,$01,$4C ; E216
        .byte   $EE,$C6,$D1,$7B,$AF,$27,$44,$7A,$3D,$46,$91,$25,$99,$71,$98,$F3 ; E226
        .byte   $6D,$6E,$26,$04,$FF,$AF,$5D,$19,$A8,$C2,$24,$81,$95,$53,$3A,$27 ; E236
        .byte   $C9,$4A,$3E,$35,$4A,$AA,$A8,$72,$34,$32,$67,$3E,$61,$E9,$23,$6F ; E246
        .byte   $79,$50,$E3,$A7,$2A,$35,$32,$23,$FB,$0E,$90,$AB,$0A,$B0,$A9,$B2 ; E256
        .byte   $CB,$BF,$59,$1D,$28,$6A,$75,$57,$29,$AF,$4F,$33,$6B,$20,$A7,$7E ; E266
        .byte   $7E,$75,$A6,$73,$9B,$70,$2F,$D0,$C5,$1A,$96,$9B,$38,$D8,$BF,$7C ; E276
        .byte   $B5,$37,$A5,$89,$EE,$34,$3F,$97,$67,$3E,$C6,$35,$88,$28,$B0,$0E ; E286
        .byte   $55,$47,$60,$28,$F4,$1E,$2A,$87,$65,$3B,$04,$33,$7C,$8A,$EF,$31 ; E296
        .byte   $2A,$22,$00,$DC,$88,$A2,$7C,$8E,$6D,$F0,$28,$14,$33,$7C,$5B,$89 ; E2A6
        .byte   $1E,$66,$A4,$2D,$1C,$21,$95,$E6,$7A,$71,$AB,$D3,$86,$3D,$EE,$B2 ; E2B6
        .byte   $1E,$A2,$2B,$1E,$1F,$6C,$25,$09,$F6,$3E,$E9,$4A,$24,$D9,$77,$E5 ; E2C6
        .byte   $1B,$78,$B1,$40,$75,$2A,$62,$66,$25,$92,$8D,$F3,$A7,$3F,$49,$5C ; E2D6
        .byte   $A9,$29,$45,$2B,$82,$83,$FC,$B6,$3A,$D6,$5C,$59,$AD,$AA,$A1,$CD ; E2E6
        .byte   $A8,$3D,$19,$09,$36,$3E,$E5,$29,$8A,$96,$A4,$9D,$2E,$23,$6D,$DD ; E2F6
        .byte   $D3,$3B,$2B,$66,$51,$58,$BD,$23,$27,$3E,$36,$2C,$B4,$2E,$23,$23 ; E306
        .byte   $68,$7A,$2A,$DD,$81,$BD,$B4,$3D,$28,$FB,$0C,$19,$06,$38,$D8,$51 ; E316
        .byte   $34,$35,$0C,$48,$AD,$C2,$66,$3E,$35,$C8,$32,$7D,$22,$8B,$88,$7C ; E326
        .byte   $28,$9C,$A3,$8E,$12,$B1,$4D,$6D,$5C,$8C,$22,$68,$D2,$8C,$19,$71 ; E336
        .byte   $2C,$6D,$E5,$E1,$3A,$44,$E5,$7A,$8A,$70,$7B,$C7,$B4,$53,$22,$5F ; E346
        .byte   $4A,$C5,$59,$BF,$5D,$D9,$71,$2F,$76,$22,$24,$6F,$56,$AD,$2E,$2C ; E356
        .byte   $B8,$D9,$2D,$6D,$73,$CC,$29,$B9,$4F,$31,$38,$29,$5D,$91,$02,$76 ; E366
        .byte   $09,$47,$09,$69,$ED,$89,$3F,$41,$CA,$F0,$71,$9D,$BE,$2D,$22,$7E ; E376
        .byte   $9B,$38,$81,$76,$D7,$71,$68,$2A,$AD,$52,$BF,$27,$60,$FA,$DA,$52 ; E386
        .byte   $15,$55,$BD,$5B,$5E,$35,$21,$92,$19,$64,$5E,$6D,$22,$DC,$D2,$B0 ; E396
        .byte   $43,$70,$ED,$23,$CB,$64,$61,$16,$B3,$4E,$C1,$5F,$62,$55,$6E,$E7 ; E3A6
        .byte   $76,$F9,$DD,$73,$FA,$32,$35,$BB,$61,$6C,$B5,$3E,$43,$5D,$A3,$64 ; E3B6
        .byte   $5F,$0D,$CE,$F3,$2D,$A6,$25,$6E,$6E,$A8,$B7,$36,$E0,$8C,$BB,$72 ; E3C6
        .byte   $71,$7E,$8A,$FD,$63,$15,$86,$E5,$CD,$36,$A8,$A9,$5E,$99,$71,$4C ; E3D6
        .byte   $D4,$25,$21,$A7,$DE,$5D,$7D,$34,$24,$3F,$C5,$6C,$E5,$1A,$24,$28 ; E3E6
        .byte   $46,$F3,$34,$29,$79,$B1,$43,$1D,$A1,$35,$99,$64,$A5,$6D,$96,$2B ; E3F6
        .byte   $B7,$13,$78,$5A,$82,$D6,$30,$4D,$89,$17,$64,$35,$64,$CD,$F2,$24 ; E406
        .byte   $F5,$22,$58,$2E,$A3,$E0,$6C,$23,$92,$6A,$84,$28,$79,$B7,$05,$0C ; E416
        .byte   $27,$1A,$9A,$DD,$29,$B0,$3E,$7C,$4C,$F2,$1B,$75,$38,$15,$43,$28 ; E426
        .byte   $12,$36,$70,$5F,$1F,$3E,$67,$9B,$77,$F7,$B1,$8E,$94,$D0,$3D,$C9 ; E436
        .byte   $34,$63,$0F,$95,$3E,$13,$C6,$38,$D4,$E3,$5F,$AA,$EA,$C1,$82,$CC ; E446
        .byte   $11,$B7,$36,$21,$47,$9F,$31,$CD,$65,$2F,$79,$5F,$EF,$78,$C6,$98 ; E456
        .byte   $07,$57,$00,$63,$9B,$73,$53,$51,$19,$3F,$BD,$19,$AF,$95,$B0,$C6 ; E466
        .byte   $58,$59,$6F,$CC,$A3,$69,$4A,$75,$30,$5C,$22,$FD,$F8,$47,$28,$A1 ; E476
        .byte   $CA,$75,$54,$30,$55,$95,$CA,$FC,$74,$FE,$3F,$63,$AC,$C2,$B4,$09 ; E486
        .byte   $6D,$E4,$09,$EE,$A2,$BA,$30,$B5,$56,$98,$AE,$3B,$2F,$2B,$5D,$19 ; E496
        .byte   $1F,$EB,$8C,$DF,$C5,$D7,$A1,$CA,$52,$B8,$D4,$CF,$60,$C4,$9F,$91 ; E4A6
        .byte   $1D,$56,$74,$FD,$60,$21,$F8,$B0,$A1,$7F,$24,$30,$5B,$03,$23,$5A ; E4B6
        .byte   $6F,$CF,$37,$A0,$74,$3E,$D5,$08,$3A,$B9,$71,$79,$29,$93,$B4,$F2 ; E4C6
        .byte   $44,$84,$E7,$B0,$69,$BB,$58,$A6,$C3,$2C,$E4,$2F,$6B,$01,$73,$62 ; E4D6
        .byte   $5C,$93,$5A,$04,$BB,$D2,$42,$6F,$47,$3D,$D8,$B3,$6F,$60,$9E,$08 ; E4E6
        .byte   $5A,$0F,$B4,$BA,$5A,$69,$5A,$C1,$88,$F4,$6E,$A2,$96,$F1,$DF,$3F ; E4F6
        .byte   $1D,$F1,$6E,$EC,$BE,$77,$30,$21,$E7,$27,$6D,$DD,$2F,$71,$ED,$09 ; E506
        .byte   $FC,$05,$94,$F2,$28,$B4,$21,$D4,$3A,$A2,$2A,$8D,$6C,$8A,$25,$69 ; E516
        .byte   $1A,$94,$03,$B6,$91,$16,$2C,$C8,$73,$F1,$F0,$24,$6D,$3E,$B7,$38 ; E526
        .byte   $9D,$6C,$5D,$22,$8D,$77,$2F,$12,$D8,$E9,$03,$28,$30,$3C,$77,$E3 ; E536
        .byte   $8F,$03,$93,$71,$96,$DB,$28,$3B,$18,$3F,$F2,$68,$22,$89,$E5,$B8 ; E546
        .byte   $85,$C1,$5E,$6D,$70,$27,$63,$D3,$E1,$07,$EE,$00,$3B,$D3,$40,$78 ; E556
        .byte   $64,$89,$01,$36,$7B,$24,$E7,$D4,$DF,$40,$24,$DB,$C0,$A6,$34,$21 ; E566
        .byte   $61,$37,$3A,$27,$C2,$36,$A2,$3A,$DE,$8F,$11,$E0,$0A,$49,$F4,$98 ; E576
        .byte   $6B,$DA,$DC,$68,$F2,$11,$EF,$81,$E7,$22,$92,$2A,$ED,$DA,$8D,$5B ; E586
        .byte   $B9,$3F,$F3,$4A,$2D,$5B,$75,$7B,$72,$57,$F3,$6D,$32,$FB,$29,$EF ; E596
        .byte   $57,$00,$93,$3D,$6C,$9D,$23,$71,$78,$6D,$3F,$27,$F6,$0F,$AD,$61 ; E5A6
        .byte   $AC,$36,$97,$B6,$7A,$BF,$75,$33,$B5,$21,$D1,$AE,$13,$2B,$FA,$8F ; E5B6
        .byte   $8E,$D4,$3E,$91,$A2,$B3,$77,$21,$FB,$E6,$0D,$82,$A8,$CF,$72,$25 ; E5C6
        .byte   $82,$5F,$B4,$AF,$F1,$A2,$09,$1B,$FA,$44,$3F,$49,$64,$A8,$E7,$D5 ; E5D6
        .byte   $C1,$64,$36,$8E,$12,$C1,$D0,$DE,$29,$9A,$E6,$C5,$FE,$F0,$FD,$33 ; E5E6
        .byte   $AD,$6C,$45,$47,$3C,$F7,$02,$FB,$F0,$9E,$80,$15,$37,$25,$60,$70 ; E5F6
        .byte   $6A,$DC,$68,$E1,$F8,$C0,$46,$FC,$0A,$C1,$27,$B0,$68,$4E,$6D,$C3 ; E606
        .byte   $ED,$CF,$E0,$47,$7D,$58,$DC,$1B,$6D,$DC,$11,$AE,$02,$33,$30,$4F ; E616
        .byte   $60,$E7,$67,$F9,$CF,$42,$43,$0F,$88,$3F,$DC,$8E,$05,$5E,$68,$AA ; E626
        .byte   $21,$8E,$1A,$3B,$01,$29,$F4,$1D,$CE,$7B,$07,$C0,$88,$BA,$0C,$88 ; E636
        .byte   $75,$10,$22,$D1,$66,$AF,$E9,$88,$5E,$E7,$95,$7A,$71,$E1,$89,$1A ; E646
        .byte   $C5,$EC,$90,$FA,$24,$4F,$40,$F6,$99,$D4,$03,$47,$09,$40,$72,$BF ; E656
        .byte   $EE,$04,$AE,$DB,$D1,$38,$60,$8D,$29,$6E,$4E,$B7,$4B,$D9,$19,$9A ; E666
        .byte   $78,$63,$E7,$98,$76,$20,$F1,$08,$1B,$38,$67,$3C,$F4,$35,$2B,$8F ; E676
        .byte   $0D,$43,$5F,$2D,$72,$0F,$3C,$DC,$81,$0E,$A4,$21,$0D,$42,$34,$28 ; E686
        .byte   $74,$5B,$28,$A1,$2C,$D7,$A0,$97,$24,$D6,$99,$9F,$94,$22,$41,$4E ; E696
        .byte   $D3,$41,$40,$84,$3D,$5C,$25,$80,$0E,$BC,$63,$53,$99,$1E,$42,$C1 ; E6A6
        .byte   $A6,$49,$43,$44,$E0,$B0,$33,$78,$89,$E1,$34,$15,$D2,$21,$1A,$57 ; E6B6
        .byte   $F1,$95,$23,$D4,$41,$43,$4A,$9C,$0A,$45,$46,$41,$44,$42,$FD,$D8 ; E6C6
        .byte   $3D,$D1,$89,$67,$6F,$34,$69,$DC,$27,$79,$85,$14,$79,$FE,$72,$60 ; E6D6
        .byte   $2F,$58,$80,$2B,$19,$54,$44,$A0,$9D,$85,$45,$05,$8B,$8A,$0A,$48 ; E6E6
        .byte   $45,$47,$4C,$DB,$1A,$5A,$DC,$DD,$4E,$48,$DD,$10,$6F,$2D,$38,$29 ; E6F6
        .byte   $3D,$57,$2B,$69,$4E,$66,$11,$5A,$13,$F2,$68,$33,$FC,$F1,$4E,$10 ; E706
        .byte   $B8,$A2,$61,$35,$50,$4E,$69,$4D,$4C,$FC,$9D,$90,$56,$22,$63,$2B ; E716
        .byte   $F3,$AF,$E4,$2A,$17,$CD,$3E,$3F,$B8,$9B,$2D,$76,$2F,$2B,$F7,$3B ; E726
        .byte   $65,$30,$A9,$8B,$27,$6B,$A0,$DF,$C1,$70,$01,$2A,$DE,$C4,$22,$3B ; E736
        .byte   $23,$B5,$91,$6C,$61,$DD,$96,$62,$3B,$34,$8A,$71,$8D,$D3,$21,$F7 ; E746
        .byte   $E8,$5A,$02,$23,$D0,$C0,$79,$2F,$AE,$F4,$6E,$38,$CA,$03,$6E,$2A ; E756
        .byte   $2B,$2B,$0F,$64,$6B,$89,$29,$9A,$85,$05,$5A,$06,$E9,$23,$6E,$EB ; E766
        .byte   $4E,$62,$D4,$23,$97,$1C,$B4,$5A,$86,$40,$05,$BD,$25,$D9,$F5,$87 ; E776
        .byte   $48,$3F,$C0,$66,$69,$5C,$4E,$A9,$2C,$CB,$B7,$1C,$36,$A9,$52,$F7 ; E786
        .byte   $BE,$18,$24,$94,$2D,$E4,$04,$E3,$58,$A6,$76,$BD,$37,$73,$8C,$24 ; E796
        .byte   $05,$29,$32,$72,$F4,$2D,$91,$AD,$35,$3F,$3E,$27,$1C,$38,$7B,$9E ; E7A6
        .byte   $8A,$E0,$45,$B6,$63,$43,$B9,$17,$B4,$7C,$8F,$0A,$A1,$7C,$1D,$58 ; E7B6
        .byte   $0A,$A5,$38,$A2,$33,$99,$31,$DA,$F8,$32,$24,$8E,$43,$5D,$A9,$85 ; E7C6
        .byte   $F6,$6C,$B8,$D6,$AE,$B1,$B3,$F8,$57,$32,$F1,$7F,$61,$C7,$6D,$CE ; E7D6
        .byte   $1F,$5E,$4A,$CA,$A4,$0D,$4D,$2C,$FD,$06,$1D,$29,$63,$B5,$9B,$26 ; E7E6
        .byte   $76,$CA,$DD,$55,$21,$A5,$22,$62,$C8,$89,$E8,$95,$28,$A8,$B1,$27 ; E7F6
        .byte   $DA,$EF,$72,$A9,$91,$D7,$61,$05,$3F,$07,$84,$75,$88,$71,$76,$BA ; E806
        .byte   $F9,$7B,$30,$F3,$B3,$1D,$72,$5A,$F9,$67,$6F,$F6,$CF,$A9,$65,$1D ; E816
        .byte   $ED,$64,$31,$09,$F9,$3C,$2D,$88,$D3,$20,$4C,$3D,$65,$FA,$6E,$BA ; E826
        .byte   $C3,$3E,$69,$8F,$37,$61,$6F,$6F,$AC,$7F,$36,$8B,$DF,$91,$FC,$2B ; E836
        .byte   $79,$52,$69,$C6,$71,$2C,$8D,$7B,$0B,$9A,$06,$04,$6E,$DB,$E5,$03 ; E846
        .byte   $55,$21,$4D,$92,$28,$AC,$B6,$FA,$4B,$5E,$25,$96,$38,$FA,$C9,$DB ; E856
        .byte   $49,$19,$4D,$29,$A8,$44,$82,$6D,$A1,$B4,$64,$4A,$47,$97,$25,$D3 ; E866
        .byte   $A6,$CF,$D0,$A1,$23,$89,$98,$76,$CD,$41,$7B,$76,$0D,$44,$4D,$23 ; E876
        .byte   $9D,$3F,$BA,$66,$38,$05,$63,$BB,$3D,$3E,$23,$61,$C5,$26,$31,$5A ; E886
        .byte   $22,$89,$2A,$8A,$2B,$CA,$77,$D6,$25,$3B,$D0,$E0,$FE,$6D,$88,$25 ; E896
        .byte   $29,$3E,$5F,$9C,$A4,$3B,$1A,$F8,$7A,$FC,$CB,$33,$68,$53,$95,$CB ; E8A6
        .byte   $23,$3F,$20,$50,$80,$56,$79,$EA,$38,$7E,$46,$85,$50,$0A,$E1,$A4 ; E8B6
        .byte   $56,$F3,$6E,$80,$60,$75,$22,$FC,$63,$41,$57,$12,$51,$30,$F7,$26 ; E8C6
        .byte   $A1,$6D,$6C,$64,$6F,$58,$10,$C8,$6C,$ED,$E3,$16,$06,$DF,$49,$25 ; E8D6
        .byte   $E0,$40,$21,$A9,$80,$87,$A9,$E0,$DA,$B7,$3A,$2A,$DD,$72,$8F,$6A ; E8E6
        .byte   $2F,$3B,$B4,$7A,$E5,$C6,$4E,$5F,$E0,$CC,$EA,$EF,$76,$D0,$77,$ED ; E8F6
        .byte   $5B,$E8,$23,$26,$6D,$8E,$EF,$14,$7B,$66,$4B,$11,$55,$22,$84,$3C ; E906
        .byte   $DB,$97,$E0,$0C,$08,$89,$3B,$F7,$66,$7E,$45,$D0,$5D,$D7,$6D,$6D ; E916
        .byte   $BD,$62,$5C,$AE,$27,$A8,$53,$49,$24,$7B,$24,$2A,$6A,$61,$95,$86 ; E926
        .byte   $37,$6E,$29,$6C,$5E,$C3,$1E,$D1,$25,$5F,$1D,$27,$48,$20,$FE,$72 ; E936
        .byte   $A0,$64,$BA,$6A,$29,$6D,$72,$F1,$5F,$63,$5C,$5F,$82,$A8,$84,$86 ; E946
        .byte   $5E,$03,$62,$5A,$64,$D7,$6D,$C5,$11,$A7,$B6,$D5,$3B,$65,$21,$27 ; E956
        .byte   $76,$1C,$D8,$0E,$01,$89,$6A,$A8,$49,$91,$97,$34,$5B,$65,$5F,$8C ; E966
        .byte   $EC,$72,$11,$35,$0F,$E9,$54,$72,$11,$4B,$65,$35,$6C,$48,$52,$53 ; E976
        .byte   $83,$D3,$A7,$F5,$BF,$3E,$87,$71,$3B,$B9,$E9,$3F,$BE,$1A,$4F,$3D ; E986
        .byte   $3B,$43,$4C,$CA,$77,$51,$5C,$23,$33,$F9,$B5,$00,$5A,$BA,$57,$38 ; E996
        .byte   $A5,$90,$7D,$9C,$9F,$99,$53,$01,$C2,$78,$41,$5E,$A4,$79,$8F,$60 ; E9A6
        .byte   $90,$F5,$91,$D3,$F0,$3A,$2B,$9D,$45,$79,$E1,$26,$B6,$E7,$DA,$2A ; E9B6
        .byte   $B9,$C0,$9B,$07,$62,$27,$B7,$6E,$94,$17,$E9,$58,$DD,$3E,$6B,$BF ; E9C6
        .byte   $AD,$11,$A4,$D5,$70,$6C,$71,$B4,$78,$A3,$5C,$6C,$D7,$61,$D9,$E5 ; E9D6
        .byte   $35,$CC,$C9,$78,$B5,$13,$DD,$3E,$87,$6D,$DB,$0F,$F6,$6B,$9B,$F1 ; E9E6
        .byte   $95,$59,$D2,$B8,$39,$2F,$5E,$5D,$61,$AA,$28,$A5,$71,$62,$64,$3E ; E9F6
        .byte   $FE,$4A,$63,$25,$B3,$A4,$8C,$6E,$7E,$C1,$0B,$F0,$05,$13,$64,$5A ; EA06
        .byte   $99,$4A,$CA,$6D,$26,$B5,$B8,$62,$D2,$64,$5B,$7F,$29,$6D,$92,$89 ; EA16
        .byte   $9A,$D8,$29,$72,$2C,$F7,$F7,$AC,$22,$22,$80,$D6,$2D,$23,$D2,$38 ; EA26
        .byte   $22,$52,$F4,$1E,$CC,$FC,$39,$5D,$DA,$84,$BA,$D8,$0D,$4F,$A4,$6C ; EA36
        .byte   $6C,$C1,$3F,$9A,$FE,$AC,$97,$4D,$26,$88,$F7,$8D,$2D,$53,$2A,$DD ; EA46
        .byte   $3D,$62,$58,$D5,$D0,$60,$B6,$76,$38,$B9,$F4,$1C,$A2,$C6,$6A,$0F ; EA56
        .byte   $DD,$3D,$A1,$6E,$68,$2B,$92,$42,$DD,$EA,$6E,$76,$BA,$35,$1C,$EF ; EA66
        .byte   $90,$AE,$7F,$40,$58,$B7,$14,$BE,$2C,$2B,$F0,$9A,$22,$64,$B7,$F7 ; EA76
        .byte   $2C,$6D,$69,$33,$64,$FB,$22,$63,$0B,$BF,$7A,$3E,$64,$3E,$6D,$D0 ; EA86
        .byte   $B5,$E6,$6E,$ED,$B2,$64,$21,$9D,$0D,$2C,$56,$EF,$AF,$7A,$28,$F0 ; EA96
        .byte   $28,$FD,$7A,$EB,$70,$26,$71,$2A,$DE,$AA,$6C,$14,$04,$99,$5B,$CA ; EAA6
        .byte   $A0,$55,$46,$48,$62,$28,$78,$D8,$5C,$51,$9D,$28,$22,$59,$21,$28 ; EAB6
        .byte   $2A,$2B,$3E,$97,$28,$8D,$B4,$76,$47,$2B,$6D,$B7,$C9,$5B,$34,$35 ; EAC6
        .byte   $8F,$C9,$DD,$0D,$72,$D3,$C6,$9E,$93,$48,$DB,$87,$53,$BB,$77,$F6 ; EAD6
        .byte   $88,$71,$B4,$E3,$B0,$58,$33,$42,$29,$07,$EF,$62,$B4,$C2,$6E,$7D ; EAE6
        .byte   $E6,$D4,$6E,$36,$D5,$E5,$A4,$6C,$FE,$76,$87,$C7,$1B,$4A,$2F,$21 ; EAF6
        .byte   $C2,$CA,$6F,$3A,$23,$BE,$7A,$85,$72,$15,$1F,$B9,$B7,$7F,$96,$98 ; EB06
        .byte   $1E,$71,$AB,$F0,$53,$0F,$C8,$4E,$27,$27,$09,$DB,$66,$55,$2D,$04 ; EB16
        .byte   $31,$D3,$54,$94,$29,$C3,$49,$78,$16,$D6,$79,$D2,$87,$D2,$68,$C3 ; EB26
        .byte   $27,$93,$B5,$D5,$21,$31,$3E,$6D,$10,$03,$64,$DA,$78,$EA,$63,$3B ; EB36
        .byte   $22,$97,$0F,$AB,$6D,$FB,$3F,$3E,$6F,$9B,$2C,$32,$4B,$38,$2A,$49 ; EB46
        .byte   $DF,$2C,$6A,$C0,$77,$EB,$F2,$2C,$3B,$24,$72,$6E,$BB,$D3,$AF,$E5 ; EB56
        .byte   $78,$DA,$FE,$38,$32,$3E,$6F,$B4,$D2,$3F,$8F,$28,$B6,$8A,$35,$77 ; EB66
        .byte   $02,$6D,$1B,$B2,$63,$C9,$6A,$53,$E4,$78,$53,$22,$5F,$3B,$3B,$A3 ; EB76
        .byte   $66,$77,$E5,$B0,$21,$59,$1E,$79,$84,$2A,$2F,$79,$23,$7E,$C6,$E7 ; EB86
        .byte   $36,$77,$61,$AC,$88,$A8,$F8,$C1,$DF,$97,$E7,$2F,$21,$11,$58,$DC ; EB96
        .byte   $8F,$3C,$F9,$00,$CF,$46,$87,$5A,$F8,$A6,$9E,$36,$D0,$28,$B1,$C9 ; EBA6
        .byte   $DD,$74,$6F,$66,$D8,$4B,$CC,$13,$4E,$91,$D7,$66,$5F,$F5,$22,$13 ; EBB6
        .byte   $3B,$A2,$C6,$69,$DE,$60,$F2,$3F,$73,$2A,$78,$71,$52,$8B,$2C,$38 ; EBC6
        .byte   $6E,$76,$5F,$76,$E9,$EB,$75,$0F,$36,$08,$E9,$CC,$97,$87,$63,$EA ; EBD6
        .byte   $0D,$76,$32,$36,$7D,$B9,$27,$31,$24,$4C,$9A,$D5,$8F,$41,$10,$41 ; EBE6
        .byte   $E4,$8E,$AB,$53,$5F,$2A,$A4,$F9,$64,$BC,$25,$3E,$63,$4D,$EE,$48 ; EBF6
        .byte   $19,$1B,$6A,$65,$23,$6C,$27,$2F,$25,$2A,$4A,$4B,$62,$23,$68,$51 ; EC06
        .byte   $57,$5B,$6A,$C8,$2A,$CD,$2C,$64,$E7,$23,$3E,$26,$70,$5A,$27,$44 ; EC16
        .byte   $2F,$27,$73,$12,$67,$71,$3C,$D9,$E0,$3F,$D3,$48,$8A,$6D,$EA,$0C ; EC26
        .byte   $A9,$B7,$2B,$A5,$FE,$AF,$D0,$7E,$3D,$93,$D6,$F3,$AE,$52,$A6,$4F ; EC36
        .byte   $BA,$EC,$12,$15,$F0,$1C,$C9,$6D,$2D,$4D,$24,$0A,$23,$B5,$28,$79 ; EC46
        .byte   $B3,$22,$46,$6F,$DD,$79,$2A,$24,$BB,$2E,$4B,$DE,$FD,$49,$D6,$FD ; EC56
        .byte   $EB,$0C,$0C,$D6,$2B,$8D,$C4,$35,$8A,$BB,$3F,$24,$3F,$77,$7A,$28 ; EC66
        .byte   $EA,$2F,$23,$3B,$78,$39,$3B,$2B,$D6,$2F,$45,$76,$64,$A7,$EC,$E6 ; EC76
        .byte   $BC,$6A,$D6,$43,$6F,$9D,$55,$47,$CF,$32,$FF,$68,$34,$FF,$53,$46 ; EC86
        .byte   $3E,$71,$3C,$AE,$73,$6E,$57,$93,$CC,$14,$86,$40,$D6,$5D,$8C,$DA ; EC96
        .byte   $6D,$AC,$61,$2A,$ED,$82,$CC,$48,$19,$2C,$AF,$26,$D7,$72,$09,$51 ; ECA6
        .byte   $6E,$56,$45,$FB,$DC,$B7,$35,$BE,$72,$E8,$E6,$56,$F3,$6E,$E4,$A8 ; ECB6
        .byte   $C1,$79,$5A,$3E,$47,$82,$B1,$1C,$22,$98,$3E,$23,$2C,$BA,$0D,$A6 ; ECC6
        .byte   $6E,$73,$6D,$79,$13,$3A,$75,$B5,$36,$C4,$51,$23,$64,$2E,$32,$3B ; ECD6
        .byte   $6E,$D6,$6D,$15,$49,$28,$D6,$BA,$65,$5D,$3E,$F5,$B4,$31,$78,$4F ; ECE6
        .byte   $72,$06,$99,$F2,$3A,$72,$69,$3E,$A3,$A1,$4E,$3E,$51,$A2,$65,$7F ; ECF6
        .byte   $CE,$4B,$27,$EF,$69,$6C,$E8,$76,$69,$CE,$67,$3F,$66,$3D,$82,$F5 ; ED06
        .byte   $41,$E1,$7A,$C2,$AA,$DD,$AA,$E8,$3F,$D7,$43,$1E,$E7,$E2,$B8,$2B ; ED16
        .byte   $64,$8F,$5A,$6C,$5D,$22,$D7,$0B,$C0,$5A,$76,$DF,$2A,$62,$3E,$3F ; ED26
        .byte   $7D,$50,$22,$61,$64,$6C,$3E,$33,$FE,$9E,$01,$94,$D0,$DA,$27,$9D ; ED36
        .byte   $80,$D9,$0F,$36,$32,$F3,$66,$69,$1B,$90,$5B,$49,$57,$B9,$B3,$2B ; ED46
        .byte   $2C,$24,$35,$63,$7F,$B0,$68,$21,$4E,$85,$A2,$98,$0D,$1B,$EA,$44 ; ED56
        .byte   $3D,$2E,$59,$C5,$46,$76,$7C,$AA,$6E,$91,$27,$BB,$E2,$70,$B6,$28 ; ED66
        .byte   $83,$5C,$0E,$AE,$8D,$A6,$9A,$73,$60,$CA,$ED,$3F,$3F,$CD,$F6,$9B ; ED76
        .byte   $25,$5A,$26,$71,$6A,$2D,$7C,$7B,$E1,$01,$3B,$64,$2C,$63,$DF,$45 ; ED86
        .byte   $CD,$72,$45,$C6,$57,$0F,$F3,$9C,$90,$4A,$C5,$C5,$6D,$1A,$E4,$74 ; ED96
        .byte   $6D,$5E,$2C,$B7,$37,$AA,$51,$2A,$7A,$4D,$B0,$7B,$51,$35,$A0,$82 ; EDA6
        .byte   $78,$3E,$55,$E5,$0C,$79,$EA,$1F,$67,$09,$2D,$63,$9E,$BE,$1F,$C1 ; EDB6
        .byte   $69,$76,$C9,$A7,$08,$6F,$62,$6B,$69,$52,$28,$7B,$72,$23,$6C,$47 ; EDC6
        .byte   $F2,$2E,$A3,$E1,$B8,$09,$D0,$7F,$0A,$3F,$3E,$3A,$9D,$86,$52,$95 ; EDD6
        .byte   $9A,$62,$0D,$82,$A5,$A5,$41,$44,$BA,$DD,$FB,$CF,$36,$25,$B1,$BD ; EDE6
        .byte   $57,$47,$9E,$61,$30,$1A,$E3,$60,$D0,$6F,$42,$F4,$78,$6E,$46,$D4 ; EDF6
        .byte   $68,$22,$CB,$3A,$56,$6F,$3E,$85,$BF,$15,$BC,$31,$79,$CB,$DB,$CF ; EE06
        .byte   $10,$D5,$21,$B7,$DF,$88,$00,$6C,$3F,$89,$B9,$7A,$6E,$28,$3A,$E7 ; EE16
        .byte   $1B,$7A,$3D,$4B,$2F,$5D,$B4,$FA,$BE,$F5,$2D,$15,$2C,$2A,$F2,$B6 ; EE26
        .byte   $E2,$36,$28,$43,$01,$8A,$06,$0B,$30,$C9,$B9,$5C,$F6,$97,$51,$E1 ; EE36
        .byte   $9B,$F7,$32,$0D,$BB,$09,$62,$27,$6E,$D1,$38,$D8,$39,$D4,$1C,$63 ; EE46
        .byte   $B8,$9C,$E1,$5D,$9F,$C2,$77,$B2,$76,$4F,$51,$EA,$78,$77,$5A,$78 ; EE56
        .byte   $E7,$80,$A2,$76,$5F,$1D,$90,$81,$EB,$57,$91,$D8,$C7,$21,$08,$EB ; EE66
        .byte   $D6,$64,$46,$5E,$76,$8B,$A6,$2A,$C6,$DF,$75,$64,$A5,$EA,$68,$93 ; EE76
        .byte   $F6,$2C,$9C,$27,$80,$E7,$3B,$B5,$C1,$36,$B0,$5A,$9D,$19,$8A,$2C ; EE86
        .byte   $88,$8B,$B5,$DE,$BB,$35,$A8,$32,$9D,$90,$33,$6C,$3E,$71,$32,$63 ; EE96
        .byte   $A5,$3B,$CF,$6C,$23,$EB,$6F,$83,$FB,$D6,$0F,$6C,$61,$26,$AF,$F4 ; EEA6
        .byte   $26,$F5,$D0,$2E,$3A,$64,$62,$DF,$BE,$AC,$22,$D6,$47,$CE,$E0,$28 ; EEB6
        .byte   $01,$D3,$25,$7D,$3C,$F7,$E7,$92,$25,$61,$DA,$86,$E0,$63,$BD,$3E ; EEC6
        .byte   $FC,$36,$B6,$36,$37,$34,$4F,$2E,$E6,$DC,$23,$D7,$94,$A6,$A9,$29 ; EED6
        .byte   $57,$71,$3A,$23,$E1,$5F,$29,$22,$3B,$38,$57,$0A,$12,$B0,$3E,$3F ; EEE6
        .byte   $AC,$41,$36,$E5,$6E,$23,$4B,$25,$89,$54,$14,$26,$2F,$07,$51,$DA ; EEF6
        .byte   $F0,$EC,$E9,$EF,$04,$C0,$FE,$72,$D3,$21,$49,$36,$7D,$3F,$6D,$27 ; EF06
        .byte   $72,$4F,$7C,$72,$0D,$70,$F2,$DE,$22,$3E,$47,$2A,$3C,$00,$56,$3E ; EF16
        .byte   $7A,$D0,$DD,$33,$D9,$3B,$2D,$3A,$8A,$CB,$01,$72,$3E,$69,$34,$23 ; EF26
        .byte   $5C,$2A,$3C,$67,$57,$00,$C4,$3F,$57,$FC,$63,$4C,$94,$C9,$2E,$B9 ; EF36
        .byte   $3B,$2D,$76,$3C,$DA,$71,$9F,$3D,$2C,$D1,$A2,$0D,$8D,$7D,$C7,$2F ; EF46
        .byte   $67,$60,$B8,$0C,$71,$D6,$CF,$2A,$D8,$AB,$78,$8E,$6C,$91,$37,$1F ; EF56
        .byte   $51,$42,$FD,$52,$27,$E1,$7A,$E3,$5A,$A6,$EE,$CD,$2A,$BC,$82,$E7 ; EF66
        .byte   $01,$0D,$EE,$25,$45,$46,$CC,$72,$F1,$4B,$77,$E6,$AA,$1C,$35,$C8 ; EF76
        .byte   $33,$35,$2B,$81,$24,$B9,$9B,$D4,$77,$79,$B5,$1F,$25,$B1,$99,$E6 ; EF86
        .byte   $D9,$C0,$98,$7A,$3B,$1A,$48,$0D,$91,$23,$EC,$66,$88,$E6,$DC,$77 ; EF96
        .byte   $68,$E2,$E9,$A2,$86,$30,$4F,$29,$F5,$71,$27,$F2,$28,$65,$10,$60 ; EFA6
        .byte   $8C,$16,$2A,$21,$25,$ED,$48,$FC,$E9,$EF,$08,$AE,$62,$76,$9C,$16 ; EFB6
        .byte   $33,$2F,$78,$62,$2A,$DF,$30,$22,$FB,$85,$D0,$72,$83,$C4,$30,$50 ; EFC6
        .byte   $CC,$E6,$1C,$1B,$D1,$75,$4B,$E3,$26,$B9,$B5,$04,$86,$83,$67,$6D ; EFD6
        .byte   $30,$BA,$4F,$E3,$3E,$1B,$B0,$3B,$68,$F5,$EE,$42,$21,$7B,$BE,$3B ; EFE6
        .byte   $A2,$29,$F4,$60,$70,$1B,$43,$C0,$72,$87,$5E,$76,$32,$FA,$23,$F3 ; EFF6
        .byte   $06,$2C,$C9,$9D,$5C,$DA,$EC,$72,$2F,$FE,$5E,$98,$AA,$64,$38,$E8 ; F006
        .byte   $86,$2D,$B6,$64,$25,$24,$6C,$C5,$95,$2B,$D2,$8A,$9B,$02,$5A,$7D ; F016
        .byte   $19,$FC,$EA,$7A,$D2,$BE,$D6,$D1,$66,$8B,$21,$2A,$2B,$7B,$3F,$06 ; F026
        .byte   $47,$9E,$6E,$6D,$C0,$22,$76,$15,$34,$30,$2D,$28,$FE,$7B,$A8,$6E ; F036
        .byte   $85,$E4,$B4,$81,$39,$7E,$1B,$13,$CA,$E4,$56,$63,$7D,$A3,$50,$72 ; F046
        .byte   $BB,$B0,$59,$5D,$BB,$6D,$38,$25,$B9,$C7,$28,$5A,$21,$EC,$74,$BB ; F056
        .byte   $40,$19,$E6,$7D,$A5,$E4,$8A,$E5,$C1,$E5,$1A,$A0,$B5,$29,$BD,$93 ; F066
        .byte   $E5,$72,$ED,$7A,$79,$B9,$F1,$A9,$2F,$04,$CF,$4C,$25,$E6,$D6,$79 ; F076
        .byte   $B7,$3C,$66,$2B,$D3,$83,$6C,$8D,$D7,$5D,$D2,$BE,$B7,$60,$71,$6A ; F086
        .byte   $B3,$06,$57,$22,$61,$3E,$36,$90,$67,$C9,$5A,$7C,$97,$C6,$7B,$A1 ; F096
        .byte   $2F,$34,$2B,$58,$2A,$CD,$77,$E5,$71,$6C,$AF,$6D,$2C,$D7,$2D,$D3 ; F0A6
        .byte   $3A,$36,$EF,$16,$25,$6D,$4F,$9B,$6D,$61,$53,$29,$87,$57,$6D,$65 ; F0B6
        .byte   $8D,$F3,$DC,$62,$32,$2A,$3C,$9B,$44,$2D,$6C,$68,$2A,$53,$3D,$C4 ; F0C6
        .byte   $BD,$CA,$28,$35,$8D,$CB,$84,$5A,$71,$C5,$29,$B7,$9B,$32,$8D,$2A ; F0D6
        .byte   $27,$5D,$F9,$78,$9C,$AC,$67,$B0,$9A,$18,$05,$C8,$13,$A5,$E3,$E5 ; F0E6
        .byte   $88,$DE,$60,$B8,$D2,$99,$E6,$1F,$36,$53,$60,$7D,$05,$6D,$21,$93 ; F0F6
        .byte   $A6,$A8,$49,$77,$08,$70,$CF,$33,$97,$1E,$E2,$5E,$67,$5B,$1D,$60 ; F106
        .byte   $A9,$71,$3C,$27,$74,$09,$D8,$3C,$22,$8F,$0F,$6D,$0B,$21,$62,$3E ; F116
        .byte   $70,$E7,$73,$6F,$C3,$60,$34,$08,$CF,$33,$56,$97,$94,$5E,$88,$18 ; F126
        .byte   $C9,$27,$8D,$2C,$2A,$C5,$29,$25,$56,$0D,$3E,$AF,$23,$CB,$22,$C7 ; F136
        .byte   $B9,$F7,$36,$28,$34,$32,$25,$62,$FC,$88,$7E,$7A,$5A,$7A,$24,$C3 ; F146
        .byte   $26,$D7,$B3,$2A,$AC,$1C,$7C,$0E,$16,$C7,$C0,$18,$F2,$8D,$7A,$B6 ; F156
        .byte   $CD,$70,$96,$35,$8F,$7D,$00,$69,$5A,$B4,$F4,$33,$87,$E4,$10,$59 ; F166
        .byte   $22,$72,$4C,$00,$C7,$84,$17,$90,$6B,$28,$9F,$19,$3B,$4D,$E1,$35 ; F176
        .byte   $15,$AD,$77,$6D,$63,$32,$17,$0E,$C0,$FC,$11,$91,$E9,$29,$22,$50 ; F186
        .byte   $8A,$12,$00,$14,$E1,$16,$18,$DA,$A8,$B5,$C8,$F3,$84,$67,$7B,$64 ; F196
        .byte   $27,$7D,$79,$93,$56,$55,$E8,$09,$78,$3D,$45,$40,$D1,$5F,$AC,$E6 ; F1A6
        .byte   $BA,$24,$43,$B8,$E4,$88,$FB,$8E,$23,$C4,$7A,$6F,$B4,$8C,$75,$D5 ; F1B6
        .byte   $14,$F5,$D5,$08,$BE,$69,$76,$29,$6C,$DC,$5A,$8E,$AA,$28,$F3,$66 ; F1C6
        .byte   $01,$27,$1A,$5C,$2F,$2B,$BA,$35,$DF,$56,$29,$2C,$27,$28,$0F,$65 ; F1D6
        .byte   $8D,$38,$2A,$1B,$B1,$2D,$25,$4C,$6C,$35,$ED,$25,$3E,$C2,$A2,$39 ; F1E6
        .byte   $AC,$17,$22,$91,$63,$87,$49,$67,$9C,$DB,$8F,$4D,$3E,$64,$2B,$6F ; F1F6
        .byte   $C2,$4E,$77,$4F,$0B,$58,$72,$35,$43,$07,$3F,$6D,$76,$89,$34,$5A ; F206
        .byte   $6C,$B8,$70,$E1,$2D,$7A,$1C,$97,$6C,$C1,$3E,$2C,$6B,$E5,$3D,$D4 ; F216
        .byte   $5C,$0A,$3E,$66,$98,$54,$56,$66,$72,$53,$38,$EC,$1A,$87,$AE,$A4 ; F226
        .byte   $34,$89,$18,$BE,$5A,$B5,$3B,$F1,$37,$D5,$08,$F5,$76,$57,$72,$7D ; F236
        .byte   $E8,$1A,$A5,$7A,$4D,$62,$72,$FE,$CC,$DB,$45,$EC,$31,$E7,$96,$AD ; F246
        .byte   $CD,$B9,$5C,$29,$91,$94,$3F,$FC,$8D,$0E,$C1,$60,$64,$F8,$BC,$03 ; F256
        .byte   $54,$58,$29,$6D,$B6,$E7,$E9,$23,$76,$95,$24,$5B,$45,$0C,$AE,$29 ; F266
        .byte   $50,$94,$A7,$32,$DE,$46,$56,$E9,$CD,$3B,$AD,$EC,$12,$8D,$AA,$BA ; F276
        .byte   $8A,$F5,$CF,$1C,$6C,$15,$B5,$38,$4B,$63,$6F,$66,$3C,$3D,$61,$7E ; F286
        .byte   $EE,$6D,$AC,$6C,$8D,$64,$CC,$72,$AC,$43,$7A,$23,$2A,$95,$C2,$63 ; F296
        .byte   $25,$BC,$74,$64,$DB,$2B,$CB,$2E,$21,$6C,$25,$37,$EF,$EB,$72,$7B ; F2A6
        .byte   $07,$5F,$9B,$98,$21,$C9,$6E,$AD,$09,$B5,$63,$D7,$B0,$78,$79,$3F ; F2B6
        .byte   $A2,$C4,$6D,$BC,$82,$82,$85,$A5,$3B,$B4,$7C,$65,$0C,$73,$9C,$E6 ; F2C6
        .byte   $DC,$7A,$96,$7D,$52,$24,$1E,$24,$F6,$0F,$57,$79,$EA,$01,$1A,$AE ; F2D6
        .byte   $31,$FB,$E5,$70,$0E,$E6,$CC,$3E,$35,$24,$33,$FF,$91,$A4,$2D,$69 ; F2E6
        .byte   $E0,$56,$FE,$29,$07,$1A,$A3,$80,$FD,$12,$73,$6A,$39,$97,$21,$94 ; F2F6
        .byte   $8E,$F5,$2B,$77,$D4,$D0,$71,$A0,$EA,$E2,$79,$73,$01,$CD,$A9,$76 ; F306
        .byte   $31,$98,$77,$BD,$A6,$02,$9D,$C1,$FD,$62,$3D,$F0,$B2,$DB,$56,$44 ; F316
        .byte   $DA,$32,$3F,$05,$7A,$7A,$75,$61,$C1,$63,$56,$5C,$B4,$4D,$6D,$23 ; F326
        .byte   $6C,$B7,$62,$F7,$EE,$21,$2B,$6C,$29,$27,$7D,$6A,$E5,$AB,$16,$B6 ; F336
        .byte   $0E,$0B,$E0,$DF,$AF,$82,$FE,$FE,$F5,$BB,$7B,$D7,$E5,$61,$EB,$78 ; F346
        .byte   $0D,$62,$A1,$6D,$55,$79,$6D,$DA,$9B,$77,$6B,$97,$19,$76,$F5,$4F ; F356
        .byte   $71,$52,$44,$D5,$2B,$53,$A6,$A7,$F2,$33,$CF,$A9,$E0,$6C,$F0,$F5 ; F366
        .byte   $8D,$AD,$27,$5A,$32,$34,$FC,$C5,$B6,$7E,$8F,$B5,$2D,$2F,$4E,$00 ; F376
        .byte   $35,$77,$5D,$71,$38,$BF,$58,$65,$CD,$B3,$AC,$3F,$77,$46,$CF,$AC ; F386
        .byte   $23,$C7,$27,$73,$C9,$28,$99,$B4,$56,$61,$C8,$1C,$01,$6A,$AC,$2B ; F396
        .byte   $CF,$33,$BD,$14,$AF,$1A,$F7,$29,$E6,$29,$D2,$2D,$3B,$5E,$FC,$6F ; F3A6
        .byte   $47,$C9,$F0,$C9,$28,$99,$24,$39,$28,$58,$A4,$2B,$49,$97,$4F,$02 ; F3B6
        .byte   $29,$60,$CF,$CF,$70,$AE,$CB,$2D,$71,$6D,$47,$0E,$ED,$90,$13,$EA ; F3C6
        .byte   $6C,$D0,$D1,$F7,$16,$60,$EF,$15,$77,$57,$75,$23,$05,$56,$3B,$91 ; F3D6
        .byte   $08,$07,$D9,$8F,$6F,$D5,$36,$5F,$21,$19,$30,$AD,$54,$10,$E1,$09 ; F3E6
        .byte   $89,$8A,$F5,$7C,$E9,$7C,$C1,$C4,$25,$D9,$0B,$12,$C7,$CD,$B4,$9F ; F3F6
        .byte   $3F,$5F,$AD,$7C,$38,$AB,$F7,$24,$5C,$2A,$52,$2E,$2D,$B2,$6C,$23 ; F406
        .byte   $59,$CA,$65,$AD,$D1,$6D,$2B,$2A,$6E,$38,$62,$3F,$23,$64,$2A,$BF ; F416
        .byte   $80,$24,$75,$77,$8A,$55,$61,$9A,$61,$26,$16,$0A,$01,$A8,$6B,$52 ; F426
        .byte   $6D,$5A,$74,$0D,$72,$26,$34,$99,$8A,$35,$71,$53,$EC,$24,$3D,$CB ; F436
        .byte   $34,$B3,$A5,$3F,$B5,$CE,$63,$33,$BD,$49,$6D,$0A,$6D,$61,$2E,$19 ; F446
        .byte   $58,$C9,$18,$6A,$DC,$D9,$70,$58,$A9,$D5,$37,$09,$E8,$0E,$AF,$01 ; F456
        .byte   $39,$38,$D9,$34,$23,$8E,$78,$5F,$09,$10,$03,$32,$91,$5B,$12,$3A ; F466
        .byte   $A1,$54,$98,$68,$00,$EA,$5A,$43,$BB,$84,$D4,$08,$03,$77,$F4,$0E ; F476
        .byte   $3F,$CE,$16,$0F,$28,$13,$86,$04,$E6,$28,$15,$19,$1B,$D6,$CF,$6C ; F486
        .byte   $B1,$D5,$24,$60,$64,$D5,$ED,$36,$EA,$DC,$73,$5D,$4B,$D0,$BE,$76 ; F496
        .byte   $0B,$0A,$AB,$69,$71,$E8,$2F,$F7,$8E,$3F,$46,$44,$09,$24,$78,$8D ; F4A6
        .byte   $01,$DE,$23,$5A,$C5,$09,$28,$DC,$6C,$6D,$57,$05,$67,$B4,$80,$D2 ; F4B6
        .byte   $05,$65,$02,$F3,$6C,$2B,$6D,$64,$E8,$D7,$B9,$33,$6F,$28,$D4,$63 ; F4C6
        .byte   $8A,$D6,$44,$5C,$3D,$6F,$0F,$B6,$0E,$76,$64,$F4,$08,$D6,$63,$49 ; F4D6
        .byte   $43,$E6,$9C,$23,$36,$9C,$6E,$EC,$D9,$61,$E8,$D9,$2C,$77,$6F,$CF ; F4E6
        .byte   $30,$5E,$EE,$C1,$65,$64,$2F,$35,$2C,$58,$AB,$23,$E0,$90,$4B,$64 ; F4F6
        .byte   $62,$6E,$63,$29,$2B,$F0,$61,$17,$2B,$23,$27,$5B,$81,$7A,$38,$64 ; F506
        .byte   $72,$71,$F6,$44,$D8,$25,$92,$2B,$2A,$23,$33,$35,$DF,$3B,$9F,$E6 ; F516
        .byte   $CA,$05,$2A,$27,$96,$35,$2B,$56,$4E,$27,$76,$E5,$B7,$A2,$AB,$3B ; F526
        .byte   $52,$F0,$34,$47,$3B,$22,$96,$90,$38,$EA,$74,$DE,$73,$35,$2D,$51 ; F536
        .byte   $6B,$01,$32,$75,$7B,$16,$41,$06,$26,$A8,$58,$34,$11,$35,$23,$32 ; F546
        .byte   $28,$F5,$CE,$B4,$73,$64,$84,$4C,$DA,$03,$14,$3E,$69,$22,$A3,$44 ; F556
        .byte   $35,$3D,$4E,$A8,$20,$38,$57,$79,$51,$05,$28,$A8,$1B,$9E,$E4,$61 ; F566
        .byte   $82,$5D,$02,$E9,$6A,$A8,$D3,$3A,$5D,$A7,$0F,$8E,$78,$B2,$ED,$49 ; F576
        .byte   $E6,$40,$DC,$D4,$EE,$45,$77,$5A,$7C,$14,$CE,$D7,$DD,$9D,$AA,$3C ; F586
        .byte   $D3,$38,$B0,$5A,$2A,$9E,$D5,$58,$A3,$E2,$E0,$DF,$F4,$08,$48,$22 ; F596
        .byte   $58,$56,$C9,$37,$3C,$2F,$60,$CD,$00,$55,$78,$F5,$43,$6C,$28,$6F ; F5A6
        .byte   $36,$6E,$50,$1D,$27,$A6,$C8,$24,$77,$78,$DD,$1C,$B2,$D1,$B4,$D4 ; F5B6
        .byte   $13,$77,$15,$79,$98,$14,$91,$D9,$F4,$86,$EB,$23,$7B,$96,$2B,$C5 ; F5C6
        .byte   $F6,$7A,$E3,$AC,$29,$4A,$EE,$5B,$D9,$3E,$D1,$A8,$2A,$4C,$B3,$9E ; F5D6
        .byte   $A0,$26,$B5,$D5,$82,$5D,$63,$30,$A6,$32,$AA,$C6,$24,$98,$DD,$D6 ; F5E6
        .byte   $65,$6F,$C0,$79,$D9,$23,$3E,$DA,$8D,$F2,$71,$3D,$06,$FF,$3F,$2D ; F5F6
        .byte   $F0,$DC,$2A,$E1,$A9,$B7,$32,$77,$58,$38,$4D,$74,$AB,$98,$7B,$AE ; F606
        .byte   $2A,$22,$94,$34,$AF,$2A,$25,$3B,$2E,$8E,$7B,$34,$35,$77,$3E,$B7 ; F616
        .byte   $24,$23,$F3,$BA,$2C,$65,$32,$33,$F4,$28,$8D,$AE,$3E,$8A,$3A,$2B ; F626
        .byte   $D3,$2C,$25,$23,$2A,$78,$B7,$5F,$0F,$6C,$25,$5B,$29,$12,$3E,$3F ; F636
        .byte   $72,$DC,$0A,$78,$A8,$5B,$3B,$21,$5D,$C8,$B2,$0F,$3D,$D2,$41,$3E ; F646
        .byte   $8D,$3C,$34,$66,$45,$AB,$9C,$3E,$13,$5C,$35,$83,$05,$D3,$AA,$D8 ; F656
        .byte   $2F,$D3,$C5,$E8,$B7,$C8,$F0,$39,$4C,$21,$DF,$6B,$E0,$77,$D7,$07 ; F666
        .byte   $0B,$D1,$68,$3B,$D7,$27,$9E,$31,$42,$94,$78,$3E,$DF,$34,$BA,$0B ; F676
        .byte   $B6,$B9,$B7,$68,$41,$82,$DB,$2D,$29,$E7,$36,$A4,$D5,$55,$D3,$D1 ; F686
        .byte   $59,$66,$B2,$B0,$9F,$79,$6A,$77,$5A,$69,$6C,$24,$83,$EE,$CD,$63 ; F696
        .byte   $28,$2F,$B9,$20,$1C,$B4,$4E,$A4,$1A,$16,$90,$13,$82,$1B,$00,$C2 ; F6A6
        .byte   $1D,$30,$79,$EA,$35,$45,$5A,$BD,$72,$ED,$27,$13,$5D,$41,$64,$6A ; F6B6
        .byte   $0E,$D5,$E6,$64,$62,$A2,$A7,$2D,$05,$98,$92,$2E,$6A,$C0,$34,$3F ; F6C6
        .byte   $CA,$4B,$DA,$4E,$61,$88,$00,$8D,$A1,$B9,$21,$30,$52,$2F,$78,$2B ; F6D6
        .byte   $25,$9E,$6E,$58,$14,$72,$9A,$E3,$BA,$71,$B8,$52,$56,$E7,$2A,$3A ; F6E6
        .byte   $BF,$05,$27,$E9,$B7,$7B,$BB,$BD,$E7,$B8,$53,$1D,$35,$A0,$AA,$16 ; F6F6
        .byte   $E8,$48,$4E,$29,$86,$6D,$EF,$96,$E5,$5E,$7A,$62,$94,$63,$24,$2C ; F706
        .byte   $CE,$AC,$B7,$DD,$4A,$F5,$5C,$3F,$CF,$F4,$3F,$A3,$4D,$F4,$D2,$A6 ; F716
        .byte   $0D,$BF,$5B,$22,$7B,$28,$3F,$E6,$9E,$A8,$3A,$4C,$2A,$3E,$89,$27 ; F726
        .byte   $21,$1B,$D7,$6B,$32,$E2,$B6,$5A,$56,$F1,$27,$EA,$05,$12,$08,$AE ; F736
        .byte   $AC,$34,$E5,$AA,$AA,$87,$60,$F0,$52,$22,$6B,$6D,$2C,$64,$17,$D7 ; F746
        .byte   $3E,$6B,$B0,$52,$6D,$74,$E5,$DE,$3F,$8D,$C6,$28,$82,$76,$EA,$6A ; F756
        .byte   $5F,$8E,$4A,$D0,$77,$A6,$78,$25,$A8,$AE,$0E,$21,$30,$44,$9C,$A8 ; F766
        .byte   $22,$D3,$08,$A4,$31,$9D,$A1,$2C,$71,$F3,$6E,$02,$14,$D5,$98,$1D ; F776
        .byte   $68,$2D,$FC,$2F,$3E,$46,$3B,$75,$83,$59,$4A,$41,$31,$92,$F4,$66 ; F786
        .byte   $22,$6F,$9B,$70,$72,$65,$50,$77,$99,$43,$D1,$79,$57,$D3,$5C,$2C ; F796
        .byte   $22,$E1,$18,$9D,$3E,$64,$4A,$5E,$63,$31,$D5,$C6,$28,$FC,$8B,$00 ; F7A6
        .byte   $4B,$46,$B1,$2F,$23,$48,$64,$62,$AB,$91,$CD,$E7,$98,$63,$BC,$C5 ; F7B6
        .byte   $52,$8F,$6B,$61,$5C,$5D,$45,$43,$61,$27,$75,$5E,$25,$28,$25,$12 ; F7C6
        .byte   $80,$61,$AE,$C0,$F5,$C9,$E1,$3F,$15,$3B,$AE,$9E,$61,$F0,$EA,$36 ; F7D6
        .byte   $D7,$87,$3E,$23,$2C,$A7,$AC,$F2,$8E,$23,$D5,$81,$2C,$65,$D7,$60 ; F7E6
        .byte   $93,$B3,$74,$15,$4C,$AD,$3A,$27,$BD,$E1,$63,$F5,$83,$A4,$61,$72 ; F7F6
        .byte   $E2,$8D,$6E,$3C,$66,$7A,$58,$62,$AD,$B9,$41,$CD,$55,$2A,$67,$E4 ; F806
        .byte   $3E,$49,$E6,$D4,$3F,$65,$36,$3E,$3A,$22,$33,$59,$C3,$57,$60,$3F ; F816
        .byte   $3E,$B6,$B6,$27,$23,$AE,$09,$C7,$4F,$27,$50,$89,$38,$70,$23,$AF ; F826
        .byte   $53,$25,$2A,$5F,$93,$53,$46,$72,$F6,$08,$40,$09,$62,$38,$2C,$52 ; F836
        .byte   $D3,$9F,$5B,$DC,$27,$02,$92,$76,$34,$3F,$CD,$73,$58,$AC,$3F,$E3 ; F846
        .byte   $5A,$6A,$6F,$36,$C6,$70,$2B,$3E,$EA,$F5,$8D,$5A,$24,$F5,$0F,$79 ; F856
        .byte   $69,$2F,$02,$1C,$A6,$22,$DB,$9D,$44,$19,$4F,$23,$E6,$77,$79,$B1 ; F866
        .byte   $2C,$24,$BD,$BA,$24,$3E,$E8,$78,$9E,$82,$A0,$58,$E6,$69,$44,$A6 ; F876
        .byte   $A8,$B9,$28,$66,$EC,$2A,$E8,$0E,$84,$8C,$76,$D8,$0D,$CA,$22,$E6 ; F886
        .byte   $62,$2D,$10,$68,$DD,$C9,$EE,$AD,$83,$22,$27,$5A,$07,$D2,$3C,$77 ; F896
        .byte   $6D,$71,$9E,$37,$33,$B5,$DF,$4E,$1C,$17,$30,$99,$5D,$72,$51,$80 ; F8A6
        .byte   $DC,$AA,$2D,$18,$7E,$AF,$E2,$F0,$F7,$1E,$C5,$71,$CD,$72,$F2,$24 ; F8B6
        .byte   $B1,$23,$5E,$22,$38,$5F,$C0,$76,$6D,$D7,$56,$09,$FA,$71,$8A,$31 ; F8C6
        .byte   $43,$85,$65,$E7,$28,$95,$E9,$F1,$6B,$D5,$C1,$88,$79,$F7,$EE,$80 ; F8D6
        .byte   $82,$71,$77,$0D,$56,$38,$21,$9F,$A3,$3B,$7E,$9D,$96,$56,$24,$C3 ; F8E6
        .byte   $2A,$3A,$7C,$29,$55,$6A,$2B,$AB,$0C,$79,$D6,$8A,$6C,$27,$C7,$3A ; F8F6
        .byte   $40,$8B,$3B,$D7,$67,$21,$63,$77,$25,$3E,$BC,$99,$60,$30,$68,$8B ; F906
        .byte   $71,$53,$C5,$11,$57,$D0,$96,$34,$25,$CB,$77,$21,$56,$68,$76,$2F ; F916
        .byte   $2D,$3E,$DE,$77,$78,$4B,$12,$8E,$DE,$88,$5A,$C0,$50,$F3,$72,$49 ; F926
        .byte   $40,$22,$CD,$25,$B8,$17,$00,$38,$76,$0B,$22,$0C,$B9,$C5,$7D,$18 ; F936
        .byte   $CC,$D6,$1E,$75,$2A,$27,$B6,$C7,$55,$3F,$33,$CE,$EC,$A8,$F3,$C4 ; F946
        .byte   $28,$1A,$98,$3E,$D7,$C3,$0E,$28,$6D,$30,$21,$D3,$40,$02,$AA,$21 ; F956
        .byte   $8F,$77,$76,$D6,$98,$2A,$E0,$72,$EC,$79,$66,$B8,$77,$6B,$E0,$1A ; F966
        .byte   $81,$A4,$AC,$2F,$8D,$74,$68,$58,$25,$6A,$2A,$65,$5B,$3A,$59,$00 ; F976
        .byte   $5F,$78,$9E,$B8,$72,$68,$E3,$FC,$71,$3B,$5E,$27,$22,$28,$AD,$30 ; F986
        .byte   $19,$4C,$CA,$39,$AE,$5D,$21,$5B,$9A,$97,$73,$79,$35,$61,$5A,$BA ; F996
        .byte   $4A,$6A,$C2,$A0,$2D,$63,$27,$69,$E7,$0B,$95,$65,$84,$2F,$F3,$60 ; F9A6
        .byte   $88,$21,$DF,$B3,$77,$E5,$D8,$71,$06,$A4,$30,$5A,$71,$EA,$CA,$76 ; F9B6
        .byte   $5E,$5A,$62,$F3,$2C,$DA,$22,$C0,$FA,$A6,$CE,$16,$CC,$28,$10,$18 ; F9C6
        .byte   $EB,$8B,$60,$16,$89,$75,$22,$DB,$7E,$76,$E8,$34,$55,$5A,$1E,$1F ; F9D6
        .byte   $20,$5D,$86,$EF,$1E,$26,$22,$EA,$35,$45,$CE,$E1,$49,$07,$46,$8A ; F9E6
        .byte   $1A,$1D,$96,$47,$1B,$1C,$61,$1D,$1A,$78,$27,$54,$29,$C4,$A2,$7E ; F9F6
        .byte   $82,$49,$12,$6E,$48,$65,$2A,$2A,$11,$2A,$CA,$90,$CB,$AB,$92,$8C ; FA06
        .byte   $79,$E8,$63,$8D,$69,$6E,$00,$F7,$1A,$8C,$6C,$D6,$67,$0F,$A6,$C1 ; FA16
        .byte   $7E,$E7,$31,$83,$F6,$18,$63,$CC,$33,$4B,$86,$5A,$A8,$B0,$3A,$4F ; FA26
        .byte   $64,$5A,$3C,$53,$49,$71,$6F,$12,$BB,$73,$8E,$48,$21,$D3,$14,$22 ; FA36
        .byte   $BA,$C3,$CA,$C0,$5A,$EB,$E2,$2D,$89,$10,$94,$30,$4B,$B3,$22,$58 ; FA46
        .byte   $B1,$01,$98,$22,$D2,$3D,$70,$0F,$F9,$62,$A0,$CB,$94,$44,$24,$31 ; FA56
        .byte   $84,$66,$78,$87,$11,$0B,$01,$38,$28,$25,$2B,$11,$15,$38,$4A,$1C ; FA66
        .byte   $D0,$82,$01,$AA,$64,$F0,$24,$DA,$E1,$07,$90,$29,$45,$56,$62,$D5 ; FA76
        .byte   $9C,$72,$64,$8A,$3E,$3F,$C5,$BF,$2F,$3E,$3B,$78,$24,$D6,$83,$15 ; FA86
        .byte   $99,$63,$87,$6C,$7B,$6A,$25,$68,$C6,$3B,$10,$00,$31,$E7,$C3,$76 ; FA96
        .byte   $3E,$24,$5C,$3E,$02,$2B,$94,$D4,$21,$E5,$09,$5A,$23,$4D,$E9,$28 ; FAA6
        .byte   $31,$5D,$8A,$1C,$26,$62,$B1,$77,$3F,$00,$22,$5A,$5F,$A1,$80,$19 ; FAB6
        .byte   $D5,$46,$34,$2C,$68,$76,$8C,$5E,$50,$00,$3C,$3D,$6E,$25,$5A,$79 ; FAC6
        .byte   $6F,$42,$00,$30,$34,$F5,$C0,$04,$29,$4A,$63,$2E,$2D,$F4,$46,$61 ; FAD6
        .byte   $05,$62,$63,$C1,$5C,$00,$3A,$62,$00,$04,$5B,$9B,$98,$9A,$98,$B1 ; FAE6
        .byte   $11,$1C,$F5,$66,$78,$7B,$82,$1A,$90,$20,$5B,$23,$90,$88,$A1,$10 ; FAF6
        .byte   $91,$04,$00,$98,$80,$00,$02 ; FB06

; Блок 4 (набор символов): копируется в $3C00-$3E2C и распаковывается в $3C00-$3FFF.
        .byte   $02,$00,$D5,$D0,$F5,$BF,$F7,$AF,$2B,$0A,$02,$F0,$C0,$EA,$E0,$60 ; FB0D
        .byte   $6E,$04,$34,$BC,$07,$5F,$FE,$FA,$E8,$A0,$80,$C0,$FF,$C2,$94,$32 ; FB1D
        .byte   $03,$08,$D7,$83,$CD,$17,$0C,$20,$00,$C8,$A3,$2A,$08,$7F,$02,$FA ; FB2D
        .byte   $D5,$DD,$CA,$17,$A8,$20,$80,$FF,$F1,$57,$77,$71,$EE,$22,$CC,$38 ; FB3D
        .byte   $6F,$0A,$05,$41,$8A,$19,$2A,$8A,$05,$57,$CE,$A2,$E6,$DB,$45,$EC ; FB4D
        .byte   $21,$B9,$7D,$99,$60,$A0,$C3,$50,$2A,$36,$AC,$18,$0A,$00,$FF,$70 ; FB5D
        .byte   $60,$3A,$C4,$E4,$23,$60,$94,$70,$A0,$48,$6D,$8C,$0C,$0A,$04,$16 ; FB6D
        .byte   $2B,$BB,$31,$38,$FD,$E8,$03,$7C,$08,$F7,$35,$8A,$5A,$2A,$A2,$57 ; FB7D
        .byte   $16,$14,$CF,$20,$A8,$45,$AA,$17,$1A,$42,$94,$DA,$CE,$44,$D5,$E8 ; FB8D
        .byte   $B8,$F5,$14,$28,$BA,$FE,$01,$8C,$E9,$08,$27,$F5,$FF,$71,$F4,$15 ; FB9D
        .byte   $FE,$0D,$58,$F2,$C7,$8D,$50,$34,$CE,$40,$05,$3A,$40,$50,$8F,$09 ; FBAD
        .byte   $7E,$09,$14,$25,$95,$55,$37,$40,$80,$8A,$60,$28,$58,$56,$B0,$81 ; FBBD
        .byte   $9A,$3F,$BE,$38,$BD,$0A,$08,$28,$2A,$AA,$3C,$27,$30,$2E,$40,$66 ; FBCD
        .byte   $B0,$B2,$1B,$D8,$01,$6B,$02,$0A,$2A,$1D,$79,$80,$A0,$E3,$A8,$F8 ; FBDD
        .byte   $70,$4C,$57,$AD,$AF,$3B,$90,$18,$48,$A2,$69,$16,$8A,$82,$8C,$3E ; FBED
        .byte   $56,$74,$04,$CB,$13,$05,$85,$E1,$D0,$11,$E0,$15,$A4,$FD,$29,$58 ; FBFD
        .byte   $92,$29,$9E,$9E,$5A,$2B,$AC,$EC,$EB,$4C,$CC,$CE,$B8,$23,$46,$7F ; FC0D
        .byte   $B4,$B7,$B0,$4F,$4A,$0C,$9A,$C0,$C3,$21,$40,$C7,$23,$08,$7D,$99 ; FC1D
        .byte   $18,$7D,$91,$A5,$D8,$3D,$8D,$BE,$DA,$71,$56,$AA,$C4,$CD,$31,$CD ; FC2D
        .byte   $E1,$06,$51,$B4,$4C,$13,$9B,$73,$75,$5C,$94,$F4,$CC,$77,$14,$E7 ; FC3D
        .byte   $45,$D2,$F0,$03,$AF,$8D,$C0,$10,$F0,$FC,$47,$F3,$EA,$08,$0F,$3F ; FC4D
        .byte   $FA,$F0,$FF,$7B,$5F,$93,$50,$C0,$14,$94,$03,$62,$3C,$C3,$D9,$42 ; FC5D
        .byte   $EB,$EC,$65,$B7,$31,$43,$49,$41,$3B,$2F,$46,$FF,$19,$DA,$73,$50 ; FC6D
        .byte   $62,$78,$60,$F0,$77,$0C,$F1,$0F,$55,$2C,$38,$82,$2E,$B4,$EA,$82 ; FC7D
        .byte   $3C,$85,$99,$70,$EC,$A3,$0D,$D1,$A2,$92,$5C,$EB,$30,$FD,$B2,$AC ; FC8D
        .byte   $3C,$28,$3B,$11,$D6,$41,$10,$42,$45,$A4,$21,$F6,$04,$59,$51,$10 ; FC9D
        .byte   $46,$C4,$30,$0A,$0C,$28,$A3,$05,$B1,$42,$CC,$A3,$1A,$3C,$F9,$3C ; FCAD
        .byte   $19,$B0,$28,$A1,$BA,$CE,$92,$CF,$C3,$F3,$7A,$96,$1E,$3C,$38,$44 ; FCBD
        .byte   $ED,$A4,$45,$04,$00,$14,$78,$4A,$10,$11,$9E,$35,$59,$67,$5D,$D4 ; FCCD
        .byte   $73,$19,$D0,$55,$51,$53,$0A,$34,$50,$15,$BC,$72,$40,$49,$42,$54 ; FCDD
        .byte   $50,$E3,$1C,$C0,$C0,$30,$9B,$C3,$29,$93,$B3,$4B,$08,$81,$63,$50 ; FCED
        .byte   $64,$40,$56,$58,$44,$0B,$1B,$D4,$00,$01,$11,$BB,$05,$26,$55,$15 ; FCFD
        .byte   $5C,$D0,$00,$FF,$A0,$C0,$00,$0C,$33,$30,$7C,$A8,$54,$4D,$20,$02 ; FD0D
        .byte   $BA,$AA,$91,$B2,$B1,$10,$22,$03,$BB,$BA,$B1,$28,$90,$22,$00,$00 ; FD1D
        .byte   $00,$00,$00,$00,$10,$22,$20,$48,$00,$40,$80,$00,$02 ; FD2D

; Не используется.
        .res    198, $00                ; FD3A
