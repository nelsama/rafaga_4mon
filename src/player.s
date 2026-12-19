; Nave del jugador, sus disparos y el dibujado de naves de 2x2 sprites.
.include "hardware.s"
.include "gfx.inc"
.import x5, snd_play, cap_st, esc_hud
.importzp joy, joy_new, invul
.export jug_balas, jug_init, jug_frame, jug_draw, jug_hide, spr16, jug_x
.export esc_t, esc_n, esc_reset, esc_gana
.export b_on, b_xl, b_xh, b_y, dual
.exportzp sx, sy, st, sf, plx
.zeropage
sx:   .res 2                ; posición en píxeles (0-511)
sy:   .res 1
st:   .res 1                ; tile del primer cuadrante (TL; luego TR, BL, BR)
sf:   .res 1                ; FLAGS (paleta, espejos)
plx:  .res 2                ; x del jugador en píxeles
qi:   .res 1
q:    .res 1
tx:   .res 1
th:   .res 1
.bss
jug_x:   .res 2             ; x*128 (9 bits de píxel + 7 de fracción)
jug_cd:  .res 1
dual:    .res 1             ; 1 = nave doble (la gemela va 16 px a la derecha)
fb_lim:  .res 1
jug_fr:  .res 1
jug_bk:  .res 1             ; inclinación 0..4 (2 = recta, 0/1 izquierda, 3/4 derecha)
esc_t:   .res 1             ; frames que le quedan a la barrera (0 = apagada)
esc_n:   .res 1             ; cargas de barrera (máx 3)
b_on:    .res 4
b_xl:    .res 4
b_xh:    .res 4
b_y:     .res 4
.code

.proc jug_init
    lda #<(152*128)
    sta jug_x
    lda #>(152*128)
    sta jug_x+1
    lda #0
    sta jug_cd
    sta jug_fr
    sta dual
    lda #2
    sta jug_bk
    lda #0
    sta esc_t               ; la barrera no sobrevive a una vida
    ldx #3
@b: sta b_on,x
    dex
    bpl @b
    rts
.endproc

; Alabeo: un paso de inclinación cada 2 frames hacia donde se empuja la palanca,
; y de vuelta a la horizontal al soltarla.
.proc jug_frame
    lda esc_t
    beq @e0
    dec esc_t
@e0: lda joy_new            ; botón 2 del joystick o pulsador B: activa la barrera
    and #J_FIRE2|J_PAUSE
    beq @e1
    lda esc_n
    beq @e1
    lda esc_t
    bne @e1
    lda dual
    ora cap_st
    bne @e1
    dec esc_n
    lda #255
    sta esc_t
    lda #FX_BONUS
    jsr snd_play
    jsr esc_hud
@e1:
    lda jug_fr
    and #1
    bne @bkf
    lda joy
    and #J_LEFT
    beq @nl
    lda jug_bk
    beq @bkf
    dec jug_bk
    jmp @bkf
@nl: lda joy
    and #J_RIGHT
    beq @ce
    lda jug_bk
    cmp #4
    bcs @bkf
    inc jug_bk
    jmp @bkf
@ce: lda jug_bk
    cmp #2
    beq @bkf
    bcc @up
    dec jug_bk
    jmp @bkf
@up: inc jug_bk
@bkf:
    lda joy
    and #J_LEFT
    beq @r
    sec
    lda jug_x
    sbc #<288
    sta jug_x
    lda jug_x+1
    sbc #>288
    sta jug_x+1
@r: lda joy
    and #J_RIGHT
    beq @lim
    clc
    lda jug_x
    adc #<288
    sta jug_x
    lda jug_x+1
    adc #>288
    sta jug_x+1
@lim:
    lda jug_x+1             ; 8..296 px: 8*128 = $0400, 296*128 = $9400
    cmp #$04
    bcs @h
    lda #$04
    sta jug_x+1
    lda #0
    sta jug_x
@h: ldy #$94
    lda dual
    beq @lm
    ldy #$8C
@lm: sty fb_lim
    lda jug_x+1
    cmp fb_lim
    bcc @fuego
    lda fb_lim
    sta jug_x+1
    lda #0
    sta jug_x
@fuego:
    jsr jug_px
    lda sx
    sta plx
    lda sx+1
    sta plx+1
    ; disparos: avanzan 5 px/frame
    ldx #3
@mv: lda b_on,x
    beq @nx
    lda b_y,x
    sec
    sbc #5
    bcc @mata
    cmp #10
    bcc @mata
    sta b_y,x
    bne @nx
@mata:
    lda #0
    sta b_on,x
@nx: dex
    bpl @mv
    lda jug_cd
    beq @cd
    dec jug_cd
@cd:
    lda joy
    and #J_FIRE
    beq @fin
    lda jug_cd
    bne @fin
    lda dual
    bne @dos
    lda b_on                ; ¿hay hueco? (máximo 2 disparos)
    clc
    adc b_on+1
    cmp #2
    bcs @fin
    ldx #0
    lda b_on
    beq @s1
    inx
@s1:
    lda #4
    jsr nueva
    jmp @sfx
@dos:                       ; nave doble: pareja de disparos
    ldx #0
    lda b_on
    ora b_on+1
    beq @p2
    ldx #2
    lda b_on+2
    ora b_on+3
    bne @fin
@p2:
    lda #4
    jsr nueva
    inx
    lda #20
    jsr nueva
@sfx:
    lda #7
    sta jug_cd
    lda #FX_DISPARO
    jsr snd_play
@fin:
    inc jug_fr
    rts
; Nuevo disparo en el hueco X, A píxeles a la derecha de la nave.
nueva:
    sta tx
    lda #1
    sta b_on,x
    lda #196
    sta b_y,x
    jsr jug_px
    clc
    lda sx
    adc tx
    sta b_xl,x
    lda sx+1
    adc #0
    sta b_xh,x
    rts
.endproc

; Oculta la nave y sus disparos siguen su curso.
.proc jug_hide
    ldx #0
@l: lda #SPR_OFF
    sta OAM_SHADOW+1,x
    txa
    clc
    adc #5
    tax
    cpx #20
    bne @l
    ; los disparos se siguen dibujando
    jmp jug_balas
.endproc

; px de la nave (9 bits) -> sx.
.proc jug_px
    lda jug_x
    asl
    lda jug_x+1
    rol
    sta sx
    lda #0
    rol
    sta sx+1
    rts
.endproc

.proc jug_draw
    jsr jug_px
    lda #196
    sta sy
    lda jug_fr
    and #4                  ; llama: 0 o 4
    sta tx
    lda jug_bk
    cmp #2
    beq @rec
    bcc @iz
    sbc #3                  ; 3,4 -> 0,1 (derecha suave / fuerte)
    clc
    adc #2
    bne @al
@iz: bcc @al                ; 0,1 se quedan (izquierda fuerte / suave)
@al: asl
    asl
    asl                     ; 8 patrones por alabeo
    clc
    adc tx
    adc #S_ALAB
    bne @sv
@rec: lda tx
    clc
    adc #S_JUG
@sv: sta st
    lda invul               ; invulnerable: la nave centellea de color (paleta clara)
    beq @pn
    and #4
    beq @pn
    lda #SP_PAL6
    bne @pf
@pn: lda #0
@pf: sta sf
    ldx #0
    jsr spr16
    lda dual
    beq @nt
    lda sx                  ; la gemela, 16 px a la derecha
    clc
    adc #16
    sta sx
    lda sx+1
    adc #0
    sta sx+1
    ldx #20
    jsr spr16
@nt:
    jsr esc_draw
    jmp jug_balas
.endproc

; Barrera: burbuja de 32x32 (sprites 4-7 con SCALE2X) alrededor de la nave mientras dura.
; No se dibuja con la nave doble ni con la capturada (usan esos sprites); parpadea al acabar.
.proc esc_draw
    lda dual
    ora cap_st
    bne @r
    lda esc_t
    beq @off
    cmp #64
    bcs @ver
    and #4
    beq @off
@ver:
    lda sx
    sec
    sbc #8
    sta tx
    lda sx+1
    sbc #0
    sta th
    ldx #0
@l: stx q
    lda x5+4,x
    tay
    txa
    and #1
    beq @x0
    lda #16
    bne @xx
@x0: lda #0
@xx: clc
    adc tx
    sta OAM_SHADOW,y
    lda th
    adc #0
    beq @n8
    lda #SP_PAL2|SCALE2X|SPR_X8
    bne @sf
@n8: lda #SP_PAL2|SCALE2X
@sf: sta OAM_SHADOW+3,y
    lda q
    and #2
    asl
    asl
    asl
    clc
    adc #188
    sta OAM_SHADOW+1,y
    lda esc_t
    lsr
    lsr
    and #1
    asl
    asl
    clc
    adc q
    adc #S_ESC
    sta OAM_SHADOW+2,y
    lda #0
    sta OAM_SHADOW+4,y
    ldx q
    inx
    cpx #4
    bne @l
    rts
@off:
    ldx #3
@h: lda x5+4,x
    tay
    lda #SPR_OFF
    sta OAM_SHADOW+1,y
    dex
    bpl @h
@r: rts
.endproc

; Nueva partida: sin cargas. Cada etapa que empieza da una (máximo 3).
.proc esc_reset
    lda #0
    sta esc_n
    sta esc_t
    rts
.endproc

.proc esc_gana
    lda esc_n
    cmp #3
    bcs @h
    inc esc_n
@h: jmp esc_hud
.endproc

.proc jug_balas
    ; disparos: sprites 8-11
    ldx #3
@b: lda b_on,x
    beq @off
    lda x5+8,x
    tay
    lda b_xl,x
    sta OAM_SHADOW,y
    lda b_y,x
    sta OAM_SHADOW+1,y
    lda #S_BALA
    sta OAM_SHADOW+2,y
    lda #$0A                ; paleta 6 (bit 3 + 2)
    ldy b_xh,x
    beq @f
    ora #SPR_X8
@f: ldy x5+8,x
    sta OAM_SHADOW+3,y
    jmp @n
@off:
    lda x5+8,x
    tay
    lda #SPR_OFF
    sta OAM_SHADOW+1,y
@n: dex
    bpl @b
    rts
.endproc

; Dibuja una nave de 16x16 con 4 sprites desde el índice de OAM X.
; sx (9 bits), sy, st = tile base, sf = flags (paleta y espejos).
; Con los espejos cambia el orden de los cuadrantes.
.proc spr16
    lda sf
    lsr
    lsr
    lsr
    lsr
    lsr
    lsr                     ; bit 0 = espejo X, bit 1 = espejo Y
    asl
    asl
    sta qi
    lda #0
    sta q
@l: lda q
    and #1
    asl
    asl
    asl
    clc
    adc sx
    sta tx
    lda sx+1
    adc #0
    sta th
    lda sf
    and #$FB
    ldy th
    beq @a
    ora #SPR_X8
@a: sta OAM_SHADOW+3,x
    lda tx
    sta OAM_SHADOW,x
    lda q
    and #2
    asl
    asl
    clc
    adc sy
    bcs @h
    cmp #240
    bcs @h
    sta OAM_SHADOW+1,x
    bne @t
@h: lda #SPR_OFF
    sta OAM_SHADOW+1,x
@t: lda qi
    clc
    adc q
    tay
    lda qtab,y
    clc
    adc st
    sta OAM_SHADOW+2,x
    lda #0
    sta OAM_SHADOW+4,x
    txa
    clc
    adc #5
    tax
    inc q
    lda q
    cmp #4
    bne @l
    rts
.endproc

.rodata
; orden de los cuadrantes: sin espejo, espejo X, espejo Y, ambos
qtab: .byte 0,1,2,3, 1,0,3,2, 2,3,0,1, 3,2,1,0
