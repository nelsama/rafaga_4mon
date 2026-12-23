; Gráficos que viven en la SD (RAFAGA.GFX, lo genera tools/gfx.py): la segunda flota y los
; seis jefes. Sin el archivo el juego funciona con una sola flota y sin jefes.
; Formato: 32 bytes de cabecera ("RFG",3 y la posición de cada jefe y ambiente); flota B (1920 de
; sprites y 384 de formación); y por jefe 24 de paletas, 5 poses de 140 bytes (patrones y
; atributos), 2 con el largo de los patrones y los patrones (van al banco 1 del fondo).
; Cada ambiente (ambientes.py): cielo, colores, parámetros, 80 patrones y 8 filas de mapa.
.include "hardware.s"
.include "gfx.inc"
.importzp tp
.import rec_sd
.export gfx_ini, gfx_ok, gfx_nav, gfx_jefe, gfx_amb, jmap, jpal
.import amb_col, amb_p

R_OPEN  = $BF06
R_READ  = $BF09
R_CLOSE = $BF0C
R_SEEK  = $BF84
TROZO   = 128

.bss
gfx_ok: .res 1              ; 1 = RAFAGA.GFX está y es del formato esperado
sbuf:   .res TROZO
nave:   .res 1
jmap:   .res 700            ; las 5 poses del jefe
jpos:   .res 12             ; posición de cada jefe en el archivo
apos:   .res 8              ; y de cada ambiente
jpal:   .res 24
quedan: .res 2
n:      .res 1
.code

.proc gfx_ini
    lda #0
    sta gfx_ok
    lda rec_sd              ; rec_carga ya montó la tarjeta
    beq @r
    lda #0
    ldx #0
    jsr abre
    beq @abierto
    rts
@abierto:
    lda #24
    jsr lee
    jsr R_CLOSE
    ldx #3
@c: lda sbuf,x
    cmp t_cab,x
    bne @r
    dex
    bpl @c
    ldx #11
@p: lda sbuf+4,x
    sta jpos,x
    dex
    bpl @p
    ldx #7
@a: lda sbuf+16,x
    sta apos,x
    dex
    bpl @a
    inc gfx_ok
@r: rts
.endproc

; A/X = posición en el archivo. Z = 1 si quedó abierto y posicionado.
.proc abre
    pha
    txa
    pha
    lda #<t_fich
    sta $F4
    lda #>t_fich
    sta $F5
    jsr R_OPEN
    cmp #0
    bne @mal
    pla
    tax
    pla
    jsr R_SEEK
    cmp #0
    rts
@mal:
    tay
    pla
    pla
    tya                     ; Z = 0
    rts
.endproc

; A = bytes (1..TROZO) -> sbuf.
.proc lee
    sta $F2
    lda #0
    sta $F3
    lda #<sbuf
    sta $F0
    lda #>sbuf
    sta $F1
    jmp R_READ
.endproc

; Copia `quedan` bytes del archivo al puerto de vídeo (la dirección ya está puesta).
.proc a_video
@t: lda quedan+1
    bne @lleno
    lda quedan
    beq @fin
    cmp #TROZO
    bcc @n
@lleno:
    lda #TROZO
@n: sta n
    jsr lee
    ldx #0
@c: lda sbuf,x
    sta VID_INC
    inx
    cpx n
    bne @c
    sec
    lda quedan
    sbc n
    sta quedan
    bcs @t
    dec quedan+1
    jmp @t
@fin:
    rts
.endproc

; Igual, pero al puerto de la PSRAM (el puntero ya está puesto).
.proc a_psram
@t: lda quedan+1
    bne @lleno
    lda quedan
    beq @fin
    cmp #TROZO
    bcc @n
@lleno:
    lda #TROZO
@n: sta n
    jsr lee
    ldx #0
@c: lda sbuf,x
    sta $C066
    inx
    cpx n
    bne @c
    sec
    lda quedan
    sbc n
    sta quedan
    bcs @t
    dec quedan+1
    jmp @t
@fin:
    rts
.endproc

; A = bytes (<= TROZO) del archivo a (tp).
.proc a_ram
    sta n
    jsr lee
    ldy #0
@c: lda sbuf,y
    sta (tp),y
    iny
    cpy n
    bne @c
    clc
    lda tp
    adc n
    sta tp
    bcc @r
    inc tp+1
@r: rts
.endproc

; RAFAGA.NAV a la PSRAM: la nave n en $100000 + n*$400 (768 bytes) y los colores
; en $102000. C = 1 si falta el archivo o no es el esperado.
.proc gfx_nav
    lda rec_sd
    beq @mal
    lda #<t_nav
    sta $F4
    lda #>t_nav
    sta $F5
    jsr R_OPEN
    cmp #0
    bne @mal
    lda #4
    jsr lee
    ldx #3
@c: lda sbuf,x
    cmp t_ncab,x
    bne @cierra
    dex
    bpl @c
    lda #0
    sta nave
@n: lda nave
    asl
    asl
    jsr ps_pagina
    lda #<768
    sta quedan
    lda #>768
    sta quedan+1
    jsr a_psram
    inc nave
    lda nave
    cmp #8
    bne @n
    lda #$20
    jsr ps_pagina
    lda #60
    sta quedan
    lda #0
    sta quedan+1
    jsr a_psram
    jsr R_CLOSE
    clc
    rts
@cierra:
    jsr R_CLOSE
@mal:
    sec
    rts
.endproc

; puntero de la PSRAM = $100000 + A*256
.proc ps_pagina
    sta $C064
    lda #0
    sta $C063
    lda #$10
    sta $C065
    rts
.endproc

; X = jefe (0-5): paletas y poses a RAM, patrones al banco 1 del fondo. C = 1 si falla.
.proc gfx_jefe
    lda gfx_ok
    beq @mal
    txa
    asl
    tax
    lda jpos,x
    pha
    lda jpos+1,x
    tax
    pla
    jsr abre
    bne @mal
    lda #<jpal
    sta tp
    lda #>jpal
    sta tp+1
    lda #24
    jsr a_ram
    lda #<jmap
    sta tp
    lda #>jmap
    sta tp+1
    .repeat 5
    lda #TROZO
    jsr a_ram
    .endrepeat
    lda #700 - 5 * TROZO
    jsr a_ram
    lda #2
    jsr lee
    lda sbuf
    sta quedan
    lda sbuf+1
    sta quedan+1
    lda #0
    sta VID_ADDR_LO
    lda #AREA_BG1
    sta VID_ADDR_HI
    jsr a_video
    jsr R_CLOSE
    clc
    rts
@mal:
    sec
    rts
.endproc

; X = ambiente (1-4): cielo nuevo a jmap (transitorio: no hay jefe en una etapa que
; cambia de ambiente), colores y parámetros a amb.s, patrones 176-255 y filas 24-31.
.code
.proc gfx_amb
    lda gfx_ok
    bne @hay
    sec
    rts
@hay:
    dex
    txa
    asl
    tax
    lda apos,x
    pha
    lda apos+1,x
    tax
    pla
    jsr abre
    beq @abierto
    sec
    rts
@abierto:
    lda #<jmap
    sta tp
    lda #>jmap
    sta tp+1
    lda #60
    jsr a_ram
    lda #<amb_col
    sta tp
    lda #>amb_col
    sta tp+1
    lda #16
    jsr a_ram
    lda #<amb_p
    sta tp
    lda #>amb_p
    sta tp+1
    lda #18
    jsr a_ram
    lda #$80                ; patrón 176 = palabra $0580
    sta VID_ADDR_LO
    lda #AREA_BG0 | $05
    sta VID_ADDR_HI
    lda #<1280
    sta quedan
    lda #>1280
    sta quedan+1
    jsr a_video
    lda #0                  ; filas 24-31 del mapa
    sta VID_ADDR_LO
    lda #AREA_MAP | $06
    sta VID_ADDR_HI
    lda amb_p+4             ; el planeta trae las 64 columnas
    and #4
    beq @rep
    lda #<512
    sta quedan
    lda #>512
    sta quedan+1
    jsr a_video
    jmp @cierra
@rep:                       ; los demás, 16 columnas que se repiten 4 veces
    lda #8
    sta quedan
@fila:
    lda #16
    jsr lee
    ldy #4
@v: ldx #0
@c: lda sbuf,x
    sta VID_INC
    inx
    cpx #16
    bne @c
    dey
    bne @v
    dec quedan
    bne @fila
@cierra:
    jsr R_CLOSE
    lda #0
    sta VID_ADDR_LO
    lda #AREA_ATTR | $06
    sta VID_ADDR_HI
    lda #6                  ; el decorado usa la paleta 6
    ldx #2
    ldy #0
@at: sta VID_INC
    iny
    bne @at
    dex
    bne @at
    clc
    rts
.endproc

.rodata
t_fich: .byte "RAFAGA.GFX",0
t_cab:  .byte "RFG",4
t_nav:  .byte "RAFAGA.NAV",0
t_ncab: .byte "NAV",1
