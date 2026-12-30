#pragma once
/* Внутренние функции переведённой логики (имена — по смыслу, в комментарии — адрес). Указан
   файл .s — на БК функция на ассемблере, её Си-версия — под HOST, для стенда. */
#include "atari.h"

void smooth_scroll(void);        /* $044C */
void dl_update(void);            /* $0503 */
void flare_update(void);         /* $0534 */
void flare_drop(void);           /* $058B */
void flare_off(void);            /* $05E6 */
void script_update(void);        /* $0601 */
void status_update(void);        /* $098F, hiasm.s */
void anim_2f30(void);            /* $0A5F, hidisp.s */
void hscroll_check(void);        /* $0F6A */
void hscroll_step(void);         /* $0F91 */
void anim_0fc6(void);            /* $0FC6; на БК — в диспетчере (hidisp.s) */
void anim_66(void);              /* $106F: из anim_0fc6 */
void anim_7b7c(void);            /* $0FD3, hidisp.s */
void jump_update(void);          /* $10BA */
void collisions(void);           /* $1147 */
void die(void);                  /* $11EE */
void gameover_tick(void);        /* $1226 */
void clear_player(void);         /* $1297 */
void ghost_off(void);            /* $12A8 */
void respawn_tick(void);         /* $12BC */
void checkpoint(void);           /* $12FD */
void pickup(void);               /* $1395 */
void lift_update(void);          /* $14AB, hidisp.s */
void lift_draw(uint8_t row);     /* $1513 */
void move_joy(void);             /* $15CA */
void move(uint8_t a);            /* $15DA */
void draw_player(void);          /* $160F, hiasm.s */
void pm_copy(uint8_t x, uint8_t y); /* $1650, hiasm.s */
void missile_draw(uint8_t x, uint8_t y, uint16_t src); /* $173E, hiasm.s */
void missiles_update(void);      /* $1778 */
void missile_off(uint8_t x);     /* $17B7 */
void player_anim(void);          /* $18D9 */
void jump_start(void);           /* $1A0A */
void probe_env(void);            /* $1A63, hiasm.s */
uint8_t probe(uint8_t a, uint8_t y); /* $1BA3; на БК — в probe_env */
void sound_update(void);         /* $1C41, hiasm.s */
void sound_ch0(void);            /* $21C4 */
void sound_ch1(void);            /* $220B */
void ghost_update(void);         /* $2262 */
void cart_update(void);          /* $2343 */
void cart_sprite(void);          /* $23CF */
void anim_2463(void);            /* $2463 */
void anim_2511(void);            /* $2511, hidisp.s */
void bat_update(void);           /* $2585 */
void bat_off(void);              /* $25BC */
void anim_water(void);           /* $2708, hidisp.s */
void anim_27bd(void);            /* $27BD, hidisp.s */
void fuse_anim(void);            /* $28F7 */
void fuse_reset(void);           /* $2909 */
void keys(void);                 /* $2C8F */
void bridge1(void);              /* $2D54 */
void bridge2(void);              /* $2DB3 */
void dynamite_update(void);      /* $2E2F */
void doors(void);                /* $2EAC */
void blaster_update(void);       /* $2F72 */
void air_update(void);           /* $2FAC; на БК — в диспетчере (hidisp.s) */
void teleport_update(void);      /* $2FBD */
void random_item(void);          /* $302B */
void ghost_fx_update(void);      /* $3043 */
void victory_update(void);       /* $3051 */
void lift2_update(void);         /* $3152, hiasm.s */
void lift2_draw(uint8_t row);    /* $3204 */
void flash_update(void);         /* $32AF */
void level_check(void);          /* $32D2 */

uint8_t bcd_add(uint8_t a, uint8_t b, uint8_t *c); /* ADC в десятичном режиме */
