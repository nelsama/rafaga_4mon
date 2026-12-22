; Gráficos que viven en la SD (RAFAGA.GFX, lo genera tools/gfx.py): la segunda flota y los
; seis jefes. Sin el archivo el juego funciona con una sola flota y sin jefes.
; Formato: 16 bytes de cabecera ("RFG",2 y la posición de cada jefe); flota B (1920 de
; sprites y 384 de formación); y por jefe 24 de paletas, 5 poses de 140 bytes (patrones y
; atributos), 2 con el largo de los patrones y los patrones (van al banco 1 del fondo).
.include "hardware.s"
.include "gfx.inc"
.importzp tp
.import rec_sd
.export gfx_ini, gfx_ok, gfx_flota_b, gfx_jefe, jmap, jpal, formb

R_OPEN  = $BF06
R_READ  = $BF09
R_CLOSE = $BF0C
R_SEEK  = $BF84
TROZO   = 128

.bss
gfx_ok: .res 1              ; 1 = RAFAGA.GFX está y es del formato esperado
sbuf:   .res TROZO
formb:  .res 384
jmap:   .res 700            ; las 5 poses del jefe
jpos:   .res 12             ; posición de cada jefe en el archivo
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
    bne @r
    lda #16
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

; Patrones de la flota B a los sprites 32..151 y su formación a formb. C = 1 si falla.
.proc gfx_flota_b
    lda gfx_ok
    beq @mal
    lda #16
    ldx #0
    jsr abre
    bne @mal
    lda #0
    sta VID_ADDR_LO
    lda #AREA_SPR | $01
    sta VID_ADDR_HI
    lda #<1920
    sta quedan
    lda #>1920
    sta quedan+1
    jsr a_video
    lda #<formb
    sta tp
    lda #>formb
    sta tp+1
    .repeat 3
    lda #TROZO
    jsr a_ram
    .endrepeat
    jsr R_CLOSE
    clc
    rts
@mal:
    sec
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

.rodata
t_fich: .byte "RAFAGA.GFX",0
t_cab:  .byte "RFG",2
