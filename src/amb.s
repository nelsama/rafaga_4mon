; Ambientes de fondo: uno por fase de 4 etapas (tools/ambientes.py). El 0 es el
; original; del 1 al 4 llevan otro cielo, otros colores y un decorado en las
; líneas 152-215 (filas 24-31 del mapa). El cambio es un salto: el decorado viejo
; baja, las estrellas aceleran, el cielo se funde y el decorado nuevo sube.
.include "hardware.s"
.include "gfx.inc"
.export amb_ini, amb_titulo, amb_etapa, amb_frame, amb_col, amb_p
.import gfx_amb, gfx_ok, jmap, vram_addr, rnd, en_stage, stars_llena
.import neb_def, sky_lo, sky_hi, cielo_lo, cielo_hi, pv, pd
.importzp nb_gb, nb_r, warp, st_modo, st_vel, st_tbase, st_tmask

ZY = 152                    ; primera línea de la zona del decorado
ZH = 64
T_RAYO = 244
F_TORMENTA = 1
F_LATIDO   = 2
F_PLANETA  = 4

; parámetros del ambiente, en el orden del archivo
P_RAYO  = amb_p             ; columna del relámpago en el periodo
P_VEL   = amb_p+1           ; velocidad de las estrellas
P_TBASE = amb_p+2
P_TMASK = amb_p+3
P_FX    = amb_p+4
P_AVA   = amb_p+5           ; avance del decorado, 1/256 px por cuadro
P_ORIG  = amb_p+6           ; las 12 casillas que tapa el relámpago

E_QUIETO = 0
E_BAJA   = 1
E_PREPARA = 2
E_CARGA  = 3
E_FUNDE  = 4
E_SUBE   = 5

.zeropage
am_i:   .res 1
am_top: .res 1              ; líneas vacías por encima del decorado
am_t:   .res 1              ; desplazamiento del decorado (0-127)
am_ph:  .res 1              ; fase de la ondulación
.bss
amb_col: .res 16            ; 2 estrellas tenues, 3 vivas, 3 del decorado (lo, hi)
amb_p:  .res 18
am_act: .res 1              ; ambiente cargado
am_new: .res 1              ; ambiente al que se va
am_st:  .res 1
am_h:   .res 1              ; alto visible del decorado (0-64)
am_fr:  .res 1
am_fz:  .res 2              ; avance acumulado 8.8
am_fl:  .res 1              ; relámpago: cuadros que le quedan
am_esp: .res 1              ; y espera hasta el siguiente
am_bc:  .res 1              ; columna del mapa donde cayó
.code

.proc amb_ini
    lda #0
    sta am_act
    sta am_new
    sta am_st
    sta am_h
    sta am_fr
    sta am_fz
    sta am_fz+1
    sta am_fl
    lda #60
    sta am_esp
    jsr col_def
    jmp colores
.endproc

; Al título se vuelve de golpe.
.proc amb_titulo
    lda am_act
    ora am_new
    ora am_st
    beq @r
    lda #0
    sta am_new
    sta am_act
    sta am_st
    sta am_h
    sta am_fl
    sta warp
    jsr neb_def
    jsr col_def
    jsr colores
    jsr sin_deco
@r: rts
.endproc

; Al empezar una etapa: ¿toca otro ambiente?
.proc amb_etapa
    lda gfx_ok
    beq @cmp                ; sin archivo, siempre el original
    lda en_stage
    lsr
    lsr
@m: cmp #5
    bcc @cmp
    sbc #5
    bne @m
@cmp:
    cmp am_new
    beq @r
    sta am_new
    lda #0
    sta am_fl
    sta nb_gb
    sta nb_r
    lda #E_PREPARA
    ldx am_h
    beq @e
    lda #E_BAJA
@e: sta am_st
@r: rts
.endproc

; Una vez por cuadro, después de stars_frame (en el VBLANK).
.proc amb_frame
    lda am_st
    ora am_act
    bne @on
    rts
@on:
    inc am_fr
    lda am_st
    beq @quieto
    lda #3
    sta warp
    lda am_st
    cmp #E_BAJA
    bne @n1
    dec am_h
    dec am_h
    bne @pinta
    lda #E_PREPARA
    sta am_st
    bne @pinta
@n1: cmp #E_PREPARA
    bne @n2
    jsr prepara
    jmp @pinta
@n2: cmp #E_CARGA
    bne @n3
    jsr carga
    jmp @pinta
@n3: cmp #E_FUNDE
    bne @n4
    lda am_fr
    and #1
    bne @pinta
    jsr funde
    bne @pinta
    lda am_act
    beq @fin
    lda #E_SUBE
    sta am_st
    bne @pinta
@n4: inc am_h
    lda am_h
    cmp #ZH
    bcc @pinta
@fin:
    lda #E_QUIETO
    sta am_st
    sta warp
    beq @pinta
@quieto:
    jsr efectos
@pinta:
    lda st_modo
    beq @r
    jmp lineas
@r: rts
.endproc

; Deja la zona como al principio: estrellas en las filas 16-31 y sin desplazar.
.proc sin_deco
    lda st_modo
    beq @r
    lda #0
    sta st_modo
    lda #1
    sta st_vel
    lda #T_ESTR
    sta st_tbase
    lda #15
    sta st_tmask
    ldx #4
    jsr stars_llena
    lda #1
    sta LS_COUNT
    lda #128
    sta LS_LINE
    ldx #ZY+ZH-128
    lda #0
@l: sta LS_LO
    sta LS_HI
    dex
    bne @l
@r: rts
.endproc

; Un cuadro antes de leer la SD: el decorado queda oculto y las estrellas ya no
; usan las filas 24-31 (así no se ve cómo se escriben).
.proc prepara
    lda am_new
    bne @deco
    sta am_act              ; vuelta al original: no hay nada que leer
    jsr sin_deco
    ldx #N_CIELO-1
@c: lda cielo_lo,x
    sta jmap,x
    lda cielo_hi,x
    sta jmap+N_CIELO,x
    dex
    bpl @c
    jsr col_def
    jsr colores
    lda #E_FUNDE
    sta am_st
    rts
@deco:
    lda #1
    sta st_modo
    lda #0
    sta am_h
    ldx #2
    jsr stars_llena
    lda #E_CARGA
    sta am_st
    rts
.endproc

.proc carga
    ldx am_new
    jsr gfx_amb
    bcc @ok
    lda #0                  ; no se pudo leer: ambiente original
    sta am_new
    lda #E_PREPARA
    sta am_st
    rts
@ok:
    lda am_new
    sta am_act
    lda P_VEL
    sta st_vel
    lda P_TBASE
    sta st_tbase
    lda P_TMASK
    sta st_tmask
    ldx #2
    jsr stars_llena
    jsr colores
    lda #E_FUNDE
    sta am_st
    rts
.endproc

; Acerca el cielo un nivel por canal al de jmap. Z = 1 si ya son iguales.
.proc funde
    lda #0
    sta am_top              ; cambios hechos
    ldx #N_CIELO-1
@l: lda sky_lo,x            ; azul
    and #$0F
    sta am_i
    lda jmap,x
    and #$0F
    cmp am_i
    beq @g
    inc am_top
    bcc @bm
    inc sky_lo,x
    bne @g
@bm: dec sky_lo,x
@g: lda sky_lo,x            ; verde
    and #$F0
    sta am_i
    lda jmap,x
    and #$F0
    cmp am_i
    beq @r
    inc am_top
    bcc @gm
    lda sky_lo,x
    adc #$0F                ; C = 1: suma $10
    sta sky_lo,x
    jmp @r
@gm: lda sky_lo,x
    sec
    sbc #$10
    sta sky_lo,x
@r: lda jmap+N_CIELO,x      ; rojo
    cmp sky_hi,x
    beq @s
    inc am_top
    bcc @rm
    inc sky_hi,x
    bne @s
@rm: dec sky_hi,x
@s: dex
    bpl @l
    lda am_top
    rts
.endproc

; Colores originales (los del ambiente 0).
.proc col_def
    ldx #15
@l: lda def,x
    sta amb_col,x
    dex
    bpl @l
    rts
.endproc

.proc colores
    php
    sei
    lda #13                 ; paleta 3: estrellas tenues
    sta VID_PAL_PTR
    lda amb_col
    sta VID_PAL_LO
    lda amb_col+1
    sta VID_PAL_HI
    lda #14
    sta VID_PAL_PTR
    lda amb_col+2
    sta VID_PAL_LO
    lda amb_col+3
    sta VID_PAL_HI
    ldx #5                  ; la paleta 6 la pone la interrupción de línea
@l: lda amb_col+4,x
    sta pv,x
    lda amb_col+10,x
    sta pd,x
    dex
    bpl @l
    plp
    rts
.endproc

; Latido del núcleo y relámpagos de la tormenta.
.proc efectos
    lda P_FX
    and #F_LATIDO
    beq @t
    lda am_fr
    asl
    asl
    rol
    and #1
    sta nb_r
@t: lda P_FX
    and #F_TORMENTA
    beq @r
    lda am_fl
    bne @dura
    dec am_esp
    bne @r
    jsr rnd
    and #127
    ora #64
    sta am_esp
    lda #9
    sta am_fl
    jsr rnd
    and #16                 ; a izquierda o derecha
    clc
    adc P_RAYO
    adc #16
    sta am_bc
    lda #$FF                ; las nubes y el rayo se encienden
    sta pd+4
    lda #$0F
    sta pd+5
    lda #$11
    sta nb_gb
    ldx #1
    jmp rayo
@dura:
    dec am_fl
    beq @apaga
    lda am_fl
    cmp #6                  ; doble destello
    beq @osc
    cmp #4
    bne @r
    lda #$11
    bne @pon
@osc:
    lda #0
@pon:
    sta nb_gb
@r: rts
@apaga:
    lda #0
    sta nb_gb
    lda amb_col+14
    sta pd+4
    lda amb_col+15
    sta pd+5
    ldx #0
    jmp rayo
.endproc

; X = 1 pone las casillas del relámpago en la columna am_bc; X = 0 las quita.
.proc rayo
    stx am_top
    lda #0
    sta am_i
@f: lda am_i
    lsr
    clc
    adc #24
    tay
    ldx am_bc
    lda #AREA_MAP
    jsr vram_addr
    ldx am_i
    lda am_top
    bne @on
    lda P_ORIG,x
    sta VID_INC
    lda P_ORIG+1,x
    sta VID_INC
    jmp @s
@on:
    txa
    clc
    adc #T_RAYO
    sta VID_INC
    adc #1
    sta VID_INC
@s: inc am_i
    inc am_i
    lda am_i
    cmp #12
    bne @f
    rts
.endproc

; Tablas por línea de la zona: el decorado sube am_h líneas y se desplaza en X;
; la tormenta y el salto ondulan además las estrellas de las líneas 128-151.
.proc lineas
    lda P_AVA
    clc
    adc am_fz
    sta am_fz
    bcc @a
    inc am_fz+1
@a: lda am_fz+1
    and #127
    sta am_t
    lda am_fr
    lsr
    lsr
    sta am_ph
    lda #ZH
    sec
    sbc am_h
    sta am_top

    lda #1
    sta LS_COUNT
    lda #128                ; X de las estrellas de abajo
    sta LS_LINE
    ldx #0
@e: lda am_st
    bne @ola
    lda P_FX
    and #F_TORMENTA
    beq @e0
@ola:
    txa
    clc
    adc am_ph
    and #31
    tay
    lda ola,y
@e0: sta LS_LO
    lda #0
    sta LS_HI
    inx
    cpx #ZY-128
    bne @e

    ldx #0                  ; X del decorado (LS_LINE ya está en 152)
@x: txa
    sec
    sbc am_top
    bcc @x0
    tay                     ; Y = línea del decorado
    lda P_FX
    and #F_PLANETA
    beq @gas
    cpy #30                 ; el limbo no gira
    bcc @x0
    lda am_t
    jmp @xw
@gas:
    tya
    clc
    adc am_ph
    and #31
    tay
    lda ola,y
    clc
    adc am_t
    jmp @xw
@x0: lda #0
@xw: sta LS_LO
    lda #0
    sta LS_HI
    inx
    cpx #ZH
    bne @x

    lda #ZY                 ; Y: valor = línea del mapa - línea de pantalla
    sta LS_LINE
    ldx #0
@y: txa
    sec
    sbc am_top
    bcc @vacia
    clc                     ; línea 192 + n del mapa en la línea 152 + i
    adc #192 - ZY
    stx am_i
    sec
    sbc am_i
    jmp @yw
@vacia:
    txa                     ; fila 3 (líneas 24-31), vacía
    and #7
    clc
    adc #24 - ZY + 256
    stx am_i
    sec
    sbc am_i
@yw: sta LS_LO
    lda #$80
    sta LS_HI
    inx
    cpx #ZH
    bne @y
    rts
.endproc

.rodata
def: .byte $13,$01, $5A,$03,  $68,$06, $D9,$0F, $FF,$0F,  $68,$06, $D9,$0F, $FF,$0F
ola: .byte 3,4,4,5,5,6,6,6,6,6,6,6,5,5,4,4,3,2,2,1,1,0,0,0,0,0,0,0,1,1,2,2
