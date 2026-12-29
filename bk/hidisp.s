/ Диспетчер кадра (оверлей HI): game_vbi, game_main, game_dli — порядок и действия как в
/ game3.c (Си-версии — под HOST, для стенда), но первая проверка процедуры — здесь, до вызова
	.include "gen/img.inc"
	.globl	_game_vbi, _game_main, _game_dli, _main_frame
	.globl	_zp, _hposp, _hposm, _porta, _trig0, _pokey, _map4000
	.globl	_hitclr, _hscroll_step, _smooth_scroll, _dl_update, _jump_update, _level_check
	.globl	_gameover_tick, _sound_update
	.globl	_missiles_update, _flare_update, _bat_update, _cart_update, _pickup, _anim_66
	.globl	_jump_start, _hscroll_check, _ghost_update, _ghost_fx_update, _sound_ch0
	.globl	_anim_2f30, _anim_2463, _anim_2511, _anim_27bd, _anim_water, _keys, _bridge1
	.globl	_bridge2, _dynamite_update, _doors, _blaster_update, _teleport_update
	.globl	_script_update, _status_update, _respawn_tick, _flash_update, _sound_ch1
	.globl	_victory_update, _lift2_update, _lift_update, _anim_7b7c, _probe_env
	.globl	_player_anim, _collisions, _lift_draw, _cs_gen
	.globl	_cs, _csd_coll, _csd_draw, _wavp, _t2839p, _t2549p, _t2567p

	ATA	GO0, 0x1240		/ отсчёт после конца игры
	ATA	GO1, 0x1241
	ATA	T3403, 0x3403		/ строки выхода с уровней
	ATA	T1001, 0x1001		/ кадры символов $7B/$7C
	ATA	T104F, 0x104F		/ кадры символов $07/$08
	ATA	T0AB2, 0x0AB2		/ кадры символов $2F/$30
	ATA	T1564, 0x1564		/ глифы лифта $01-$06 по фазам
	ATA	T156C, 0x156C
	ATA	T1574, 0x1574
	ATA	T157C, 0x157C
	ATA	T1584, 0x1584
	ATA	T158C, 0x158C

FRAME = _zp+0140
AIR = _zp+0141
PX = _zp+0146
P2X = _zp+0150
P3X = _zp+0151
HSCR = _zp+0166
SCRUP = _zp+0167
SCRDN = _zp+0170
JOY = _zp+0173
TRIG = _zp+0174
CART_ON = _zp+0204
CART_RIDE = _zp+0206
JUMP = _zp+0227
MXS2 = _zp+0245
MXS3 = _zp+0246
ZAC = _zp+0254
KEY = _zp+0270
KEY_NEW = _zp+0271
PAUSE = _zp+0273
DYN_T = _zp+0276
FLASH_T = _zp+0304
GH_FX_T = _zp+0311
LEVEL = _zp+0312
BLAST_T = _zp+0320
SCRIPT = _zp+0321
TELE_T = _zp+0324
FLARE = _zp+0330
WIN_T = _zp+0337
HIT_CLR = _zp+0341
DEAD_T = _zp+0351

/ zp[$E2..$E8] — временные процедур: VBI и DLI их сохраняют
.macro ZSAVE
	mov	_zp+0342, zsav
	mov	_zp+0344, zsav+2
	mov	_zp+0346, zsav+4
	movb	_zp+0350, zsav+6
.endm
.macro ZREST
	mov	zsav, _zp+0342
	mov	zsav+2, _zp+0344
	mov	zsav+4, _zp+0346
	movb	zsav+6, _zp+0350
.endm

	.text
/ void game_vbi(void) — $2B65
_game_vbi:
	ZSAVE
	tstb	HIT_CLR
	beq	1f
	clrb	HIT_CLR
	jsr	pc, _hitclr
1:	tstb	HSCR
	beq	2f
	jsr	pc, _hscroll_step
2:	movb	PX, r0
	movb	r0, _hposp
	movb	r0, _hposp+1
	movb	P2X, _hposp+2
	movb	P3X, _hposp+3
	movb	HSCR, r0
	decb	r0
	cmpb	r0, $047
	bhis	3f
	jsr	pc, _dl_update		/ шаги перехода: логика стоит
	jsr	pc, _sound_update
	br	9f
3:	tstb	PAUSE
	bne	5f
	movb	SCRUP, r0
	bisb	SCRDN, r0
	beq	4f
	jsr	pc, _smooth_scroll
4:	jsr	pc, _dl_update
	tstb	JUMP
	beq	41f
	jsr	pc, _jump_update
41:	incb	FRAME
	movb	_porta, JOY
	movb	_trig0, TRIG
5:	movb	LEVEL, r0		/ level_check: на уровне — только в строке выхода
	beq	51f
	bic	$0177400, r0
	cmpb	ZAC, T3403(r0)
	bne	52f
51:	jsr	pc, _level_check
52:	tstb	GO1
	beq	6f
	jsr	pc, _gameover_tick
	tstb	GO1
	bne	7f
6:	tstb	KEY_NEW
	beq	7f
	cmpb	KEY, $034
	bne	7f
	clrb	KEY_NEW
	movb	PAUSE, r0
	mov	$1, r1
	xor	r1, r0
	movb	r0, PAUSE
7:	tstb	PAUSE
	beq	9f
	tstb	GO0
	bne	9f
	clrb	_pokey+1
	clrb	_pokey+3
	clrb	_pokey+5
	clrb	_pokey+7
9:	ZREST
	rts	pc

/ void game_main(void) — $2AFF: тело главного цикла, если FRAME сменился
_game_main:
	cmpb	FRAME, _main_frame
	bne	1f
	rts	pc
1:	movb	FRAME, _main_frame
	movb	MXS2, r0
	bisb	MXS3, r0
	beq	2f
	jsr	pc, _missiles_update
2:	tstb	FLARE
	beq	3f
	jsr	pc, _flare_update
3:	jsr	pc, _bat_update
	jsr	pc, _cart_update
	jsr	pc, _pickup
	tstb	_map4000		/ anim_0fc6 — $1021 anim_0708 (оверлей 2): символы $07/$08
	beq	41f
	movb	_zp+0224, r0
	add	$2, r0
	cmpb	r0, $020
	bne	4f
	clr	r0
4:	movb	r0, _zp+0224
	bic	$0177400, r0
	add	$T104F, r0
	mov	$_cs+070, r1		/ CSP($3C38)
	.rept	020
	movb	(r0)+, (r1)+
	.endr
	bis	$0600, _csd_coll	/ cs_touch(7, 2)
	bis	$0600, _csd_draw
41:	bitb	$3, FRAME		/ и раз в 4 кадра anim_66
	bne	5f
	jsr	pc, _anim_66
5:	movb	JUMP, r0		/ jump_start
	bisb	BLAST_T, r0
	bisb	TELE_T, r0
	bisb	CART_RIDE, r0
	bisb	WIN_T, r0
	bne	6f
	jsr	pc, _jump_start
6:	tstb	HSCR
	bne	7f
	jsr	pc, _hscroll_check
7:	movb	CART_ON, r0
	bisb	DEAD_T, r0
	bne	8f
	jsr	pc, _ghost_update
8:	tstb	GH_FX_T
	beq	10f
	jsr	pc, _ghost_fx_update
10:	jsr	pc, _sound_update
	jsr	pc, _sound_ch0
	movb	FRAME, r0		/ anim_2f30: (FRAME + 1) & 7 == 0
	incb	r0
	bitb	$7, r0
	bne	11f
	jsr	pc, _anim_2f30
11:	tstb	_map4000
	beq	12f
	jsr	pc, _anim_2463
12:	bitb	$3, FRAME
	bne	13f
	jsr	pc, _anim_2511
	jsr	pc, _anim_27bd
	jsr	pc, _anim_water
13:	tstb	KEY_NEW
	beq	14f
	jsr	pc, _keys
14:	bitb	$3, FRAME		/ bridge1, bridge2 (оверлей 2)
	bne	15f
	tstb	_map4000
	beq	15f
	jsr	pc, _bridge1
	jsr	pc, _bridge2
15:	tstb	DYN_T
	beq	16f
	jsr	pc, _dynamite_update
16:	jsr	pc, _doors
	tstb	WIN_T			/ air_update: воздух убывает раз в 128 кадров
	bne	17f
	tstb	AIR
	beq	17f
	bitb	$0177, FRAME
	bne	17f
	decb	AIR
17:	tstb	BLAST_T
	beq	18f
	jsr	pc, _blaster_update
18:	tstb	JUMP			/ teleport_update: идёт или запертая дверь $79F1/$77E4
	bne	20f
	tstb	TELE_T
	bne	19f
	cmpb	ZAC, $0171
	beq	19f
	cmpb	ZAC, $0167
	bne	20f
19:	jsr	pc, _teleport_update
20:	movb	SCRIPT, r0
	beq	21f
	cmpb	r0, $2
	beq	21f
	jsr	pc, _script_update
21:	jsr	pc, _status_update
	tstb	DEAD_T
	beq	22f
	jsr	pc, _respawn_tick
22:	cmpb	DYN_T, $1		/ flash_update
	beq	23f
	tstb	FLASH_T
	beq	24f
23:	jsr	pc, _flash_update
24:	tstb	_map4000
	beq	25f
	jsr	pc, _sound_ch1
25:	tstb	WIN_T
	beq	26f
	jsr	pc, _victory_update
26:	rts	pc

/ void game_dli(void) — $2C22: DLI в конце игрового поля
_game_dli:
	mov	$0170360, r0
	mov	r0, _hposp
	mov	r0, _hposp+2
	mov	r0, _hposm
	mov	r0, _hposm+2
	tstb	PAUSE
	bne	9f
	movb	HSCR, r0
	decb	r0
	cmpb	r0, $047
	blo	9f
	ZSAVE
	tstb	_map4000		/ lift2_update (оверлей 0)
	bne	1f
	tstb	TELE_T
	bne	1f
	jsr	pc, _lift2_update
1:	tstb	_map4000
	beq	2f
	jsr	pc, _lift_update
2:	bitb	$3, FRAME
	bne	3f
	jsr	pc, _anim_7b7c
3:	tstb	TELE_T
	bne	4f
	jsr	pc, _probe_env
4:	movb	TELE_T, r0
	bisb	CART_RIDE, r0
	bne	5f
	jsr	pc, _player_anim
5:	jsr	pc, _collisions
	ZREST
9:	rts	pc

/ Анимации символов: диспетчер зовёт их, когда FRAME & 3 == 0 (anim_2f30 — (FRAME + 1) & 7 == 0).
/ Кадры — по таблицам адресов БК (gen/animt.s); cs_touch — маски готовые

/ void anim_2511(void) — $2511: символы $75, $5F
_anim_2511:
	incb	_zp+0214
	cmpb	_zp+0214, $3
	bne	1f
	clrb	_zp+0214
1:	movb	_zp+0214, r0
	asl	r0
	mov	r2, -(sp)
	mov	_t2549p(r0), r1
	mov	$_cs+01650, r2		/ CSP($3FA8)
	.rept	010
	movb	(r1)+, (r2)+
	.endr
	mov	_t2567p(r0), r1
	mov	$_cs+01370, r2		/ CSP($3EF8)
	.rept	010
	movb	(r1)+, (r2)+
	.endr
	bis	$040, _csd_coll+016	/ cs_touch($75, 1)
	bis	$040, _csd_draw+016
	bisb	$0200, _csd_coll+013	/ cs_touch($5F, 1)
	bisb	$0200, _csd_draw+013
	mov	(sp)+, r2
	rts	pc

/ void anim_water(void) — $2708: вода, символы $1A-$1D; фаза волны x — $2745
_anim_water:
	bisb	$074, _csd_coll+3	/ cs_touch($1A, 4)
	bisb	$074, _csd_draw+3
	mov	r2, -(sp)
	mov	$_cs+0320, r1		/ CSP($3CD0)
	mov	$3, r0
1:	decb	_zp+0142(r0)		/ WAVE[x]
	bpl	2f
	movb	$017, _zp+0142(r0)
2:	movb	_zp+0142(r0), r2
	asl	r2
	mov	_wavp(r2), r2
	.rept	010
	movb	(r2)+, (r1)+
	.endr
	dec	r0
	bge	1b
	mov	(sp)+, r2
	rts	pc

/ void anim_27bd(void) — $27BD: символы $5D/$5E; перед ними $27E9 — $03-$06 снизу вверх (оверлей 0)
_anim_27bd:
	mov	r2, -(sp)
	tstb	_map4000
	bne	1f
	mov	$_zp+0216, r0
	jsr	pc, t2839
	bis	$0170, _csd_coll	/ cs_touch(3, 4)
	bis	$0170, _csd_draw
	mov	$_cs+030, r1		/ CSP($3C18)
	jsr	pc, cprev
	mov	$_zp+0217, r0
	jsr	pc, t2839
	mov	$_cs+050, r1		/ CSP($3C28)
	jsr	pc, cprev
1:	mov	$_zp+0215, r0
	jsr	pc, t2839
	mov	$_cs+01350, r1		/ CSP($3EE8)
	.rept	020
	movb	(r2)+, (r1)+
	.endr
	bisb	$0140, _csd_coll+013	/ cs_touch($5D, 2)
	bisb	$0140, _csd_draw+013
	mov	(sp)+, r2
	rts	pc

/ r0 — фаза ($8D..$8F) → r2 — кадр T($2839)[фаза]
t2839:	incb	(r0)
	cmpb	(r0), $036
	bne	1f
	clrb	(r0)
1:	movb	(r0), r2
	asl	r2
	mov	_t2839p(r2), r2
	rts	pc

/ 16 байт из r2 в r1 задом наперёд
cprev:	add	$020, r2
	.rept	020
	movb	-(r2), (r1)+
	.endr
	rts	pc

/ void lift_update(void) — $14AB: платформа-лифт (оверлей 2). Глифы $01-$06 пишутся, только если
/ сменилась фаза или cs (cs_gen): в остальных кадрах игра записала бы те же байты
_lift_update:
	movb	_zp+0226, r0		/ x = LIFT_PH
	bitb	$1, FRAME
	beq	5f
	tstb	_zp+0225		/ LIFT_DIR
	beq	2f
1:	movb	$1, _zp+0225		/ вверх
	decb	r0
	bge	5f
	movb	_zp+0156, r1		/ LIFT_ROW
	cmpb	r1, $0231
	bhis	2f
	incb	r1
	mov	r1, -(sp)
	jsr	pc, _lift_draw
	tst	(sp)+
	mov	$7, r0
	br	5f
2:	clrb	_zp+0225		/ вниз
	incb	r0
	cmpb	r0, $010
	bne	5f
	movb	_zp+0156, r1
	cmpb	r1, $0111
	beq	1b
	decb	r1
	mov	r1, -(sp)
	jsr	pc, _lift_draw
	tst	(sp)+
	clr	r0
5:	movb	r0, _zp+0226
	cmpb	r0, lph
	bne	6f
	cmpb	_cs_gen, lgen
	beq	9f
6:	movb	r0, lph
	movb	_cs_gen, lgen
	bisb	$0176, _csd_coll	/ cs_touch(1, 6)
	bisb	$0176, _csd_draw
	mov	r2, -(sp)		/ r0 — 0..7
	mov	r3, -(sp)
	mov	$_cs+010, r1		/ CSP($3C08)
	mov	$lt, r3
7:	mov	(r3)+, r2
	add	r0, r2
	.rept	010
	movb	(r2)+, (r1)+
	.endr
	cmp	r3, $lt+014
	blo	7b
	mov	(sp)+, r3
	mov	(sp)+, r2
9:	rts	pc

/ void anim_7b7c(void) — $0FD3: символы $7B/$7C (DLI) и $7D/$7E — те же байты задом наперёд
_anim_7b7c:
	decb	_zp+0222
	bpl	1f
	movb	$017, _zp+0222
1:	movb	_zp+0222, r0
	add	$T1001, r0
	mov	r2, -(sp)
	bisb	$0170, _csd_coll+017	/ cs_touch($7B, 4)
	bisb	$0170, _csd_draw+017
	mov	r0, r2
	mov	$_cs+01730, r1		/ CSP($3FD8)
	.rept	020
	movb	(r2)+, (r1)+
	.endr
	.rept	020			/ CSP($3FE8)
	movb	-(r2), (r1)+
	.endr
	mov	(sp)+, r2
	rts	pc

/ void anim_2f30(void) — $0A5F: символы $2F/$30
_anim_2f30:
	movb	_zp+0161, r0		/ ANIM71 += $11
	add	$021, r0
	movb	r0, _zp+0161
	mov	r0, r1
	bic	$0177760, r1
	asl	r1
	asl	r1
	asl	r1
	add	$T0AB2, r1
	mov	r2, -(sp)
	mov	$_cs+0570, r2		/ CSP($3D78), CSP($3D80)
	.rept	010
	movb	(r1)+, (r2)+
	.endr
	bic	$0177417, r0
	asr	r0
	add	$T0AB2, r0
	.rept	010
	movb	(r0)+, (r2)+
	.endr
	bisb	$0200, _csd_coll+5	/ cs_touch($2F, 2)
	bisb	$0200, _csd_draw+5
	bisb	$1, _csd_coll+6
	bisb	$1, _csd_draw+6
	mov	(sp)+, r2
	rts	pc

	.data
lt:	.word	T1564, T156C, T1574, T157C, T1584, T158C
lph:	.byte	0377			/ фаза и cs_gen последней записи глифов лифта
lgen:	.byte	0
	.bss
zsav:	.=.+010
