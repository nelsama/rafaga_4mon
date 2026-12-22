; Formación de 40 enemigos como tiles del fondo (10 x 5 casillas de 16x16).
; "Respira" desplazando en X las líneas de su banda con la tabla por línea.
.include "hardware.s"
.include "gfx.inc"
.import star_tile
.importzp band_on
.import ls_x
.importzp ls_a, ls_n, ls_vl, ls_vh
.exportzp form_ptr
.export form_centra, form_init, form_frame, form_cell, f_alive, form_dx
.zeropage
fc:   .res 1
fr:   .res 1
fq:   .res 1
fp:   .res 1
fa:   .res 1
fl:   .res 1
fh:   .res 1
qt:   .res 4
form_dx: .res 1             ; desplazamiento actual (con signo)
form_ptr: .res 4            ; los dos cuadros de la flota cargada (fleet.s)
.bss
f_alive: .res 50            ; 0 libre; si no, golpes que le quedan
f_phase: .res 1
f_anim:  .res 1
f_tmr:   .res 1
.code

; Deja la banda de la formación sin desplazar (los textos de título, etapa, fin y tabla
; están en esa banda y se verían corridos por la "respiración" de la partida anterior).
.proc form_centra
    lda #0
    sta form_dx
    sta ls_vl
    sta ls_vh
    lda #48
    sta ls_a
    lda #80
    sta ls_n
    jmp ls_x
.endproc

.proc form_init
    lda #0
    sta f_phase
    sta f_anim
    sta f_tmr
    sta form_dx
    ldy #49
@c: sta f_alive,y
    dey
    bpl @c
    ldy #0                  ; fila
@r: lda row_ini,y
    sta fc
@l: lda rowbase,y
    clc
    adc fc
    tax
    lda row_hp,y
    sta f_alive,x
    inc fc
    lda fc
    cmp row_fin,y
    bcc @l
    beq @l
    iny
    cpy #5
    bne @r
    ldy #0
@fr: ldx #0
@fc: jsr form_cell
    inx
    cpx #10
    bne @fc
    iny
    cpy #5
    bne @fr
    rts
.endproc

; X = columna 0-9, Y = fila 0-4: pinta la casilla según f_alive. Conserva X, Y.
.proc form_cell
    stx fc
    sty fr
    lda rowbase,y
    clc
    adc fc
    tax
    lda f_alive,x
    sta fa
    beq @vacia
    ldx fr
    lda row_tipo,x
    asl
    asl
    clc
    adc #T_FORM
    sta qt
    adc #1
    sta qt+1
    adc #1
    sta qt+2
    adc #1
    sta qt+3
    lda row_pal,x
    sta fp
    lda row_tipo,x
    cmp #2
    bne @dib
    lda fa                  ; comandante con un solo golpe: paleta dañada
    cmp #2
    beq @dib
    lda #5
    sta fp
    bne @dib
@vacia:
    lda band_on             ; en juego las estrellas caen solas; fuera, estrellas fijas
    beq @fijas
    lda #T_VACIO
    sta qt
    sta qt+1
    sta qt+2
    sta qt+3
    lda #0
    sta fp
    beq @dib
@fijas:
    jsr star_tile
    sta qt
    jsr star_tile
    sta qt+1
    jsr star_tile
    sta qt+2
    jsr star_tile
    sta qt+3
    lda #3
    sta fp
@dib:
    ldx fr
    lda row_lo,x
    clc
    adc fc
    adc fc
    adc #10
    sta fl
    lda row_hi,x
    sta fh
    sta VID_ADDR_HI
    lda fl
    sta VID_ADDR_LO
    lda qt
    sta VID_INC
    lda qt+1
    sta VID_INC
    lda fl
    clc
    adc #64
    sta VID_ADDR_LO
    lda qt+2
    sta VID_INC
    lda qt+3
    sta VID_INC
    lda fh
    ora #AREA_ATTR
    sta VID_ADDR_HI
    lda fl
    sta VID_ADDR_LO
    lda fp
    sta VID_INC
    sta VID_INC
    lda fl
    clc
    adc #64
    sta VID_ADDR_LO
    lda fp
    sta VID_INC
    sta VID_INC
    ldx fc
    ldy fr
    rts
.endproc

; Respiración y aleteo. Al empezar el VBLANK.
.proc form_frame
    lda f_phase
    clc
    adc #2
    sta f_phase
    tax
    lda sin_tab,x
    cmp #$80
    ror
    cmp #$80
    ror
    cmp #$80
    ror
    cmp #$80
    ror                     ; -8..7
    sta form_dx
    sta ls_vl
    lda #0
    bit form_dx
    bpl @p
    lda #1
@p: sta ls_vh
    lda #48
    sta ls_a
    lda #80
    sta ls_n
    jsr ls_x
    inc f_tmr
    lda f_tmr
    cmp #24
    bcc @f
    lda #0
    sta f_tmr
    lda f_anim
    eor #1
    sta f_anim
    lda #0                  ; patrones 128-139
    sta VID_ADDR_LO
    lda #AREA_BG0 | $04
    sta VID_ADDR_HI
    ldy #0
    lda f_anim
    bne @b
@a: lda (form_ptr),y
    sta VID_INC
    iny
    cpy #192
    bne @a
    rts
@b: lda (form_ptr+2),y
    sta VID_INC
    iny
    cpy #192
    bne @b
@f: rts
.endproc

.rodata
row_ini:  .byte 3, 1, 1, 0, 0
row_fin:  .byte 6, 8, 8, 9, 9
row_hp:   .byte 2, 1, 1, 1, 1
row_tipo: .byte 2, 1, 1, 0, 0
row_pal:  .byte 4, 2, 2, 1, 1
rowbase:  .byte 0, 10, 20, 30, 40
; fila de mapa 6+2r: línea de VRAM = (6+2r)*64 + 10 + 2c
row_hi:   .byte 1, 2, 2, 3, 3
row_lo:   .byte 128, 0, 128, 0, 128
sin_tab:  GFX_SIN
