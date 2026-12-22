; Flotas enemigas: cada una trae sus naves, su formación y sus colores. Se cargan
; en los mismos patrones, así que cambiar de flota no gasta memoria de vídeo.
.include "hardware.s"
.include "gfx.inc"
.importzp tp, form_ptr
.import gfx_ok, gfx_flota_b, formb
.export flota_carga, flota

.bss
flota:  .res 1              ; la que está en vídeo (0 o 1)
.code

; A = flota (0 o 1). La B está en la SD: si no se puede leer se queda la A.
.proc flota_carga
    tax
    beq @a
    lda gfx_ok
    beq @a
    cpx flota
    beq @colores            ; ya está cargada: sólo reponer los colores
    jsr gfx_flota_b
    bcs @a
    lda #1
    sta flota
    lda #<formb
    sta form_ptr
    lda #>formb
    sta form_ptr+1
    lda #<(formb+192)
    sta form_ptr+2
    lda #>(formb+192)
    sta form_ptr+3
    jsr formacion
@colores:
    lda #<palb
    sta tp
    lda #>palb
    sta tp+1
    jmp pal_pon
@a: lda #0
    sta flota
    lda #<fa0
    sta form_ptr
    lda #>fa0
    sta form_ptr+1
    lda #<fa1
    sta form_ptr+2
    lda #>fa1
    sta form_ptr+3
    ; naves en vuelo: 120 patrones desde el 32
    lda #<nav_a
    sta tp
    lda #>nav_a
    sta tp+1
    lda #0
    sta VID_ADDR_LO
    lda #AREA_SPR | $01
    sta VID_ADDR_HI
    ldy #0
    ldx #7                  ; 1920 = 7 páginas y 128 bytes
@p: lda (tp),y
    sta VID_INC
    iny
    bne @p
    inc tp+1
    dex
    bne @p
@r: lda (tp),y
    sta VID_INC
    iny
    cpy #128
    bne @r
    jsr formacion
    lda #<pala
    sta tp
    lda #>pala
    sta tp+1
    jmp pal_pon
.endproc

; Formación (cuadro 0): 12 patrones desde el 128.
.proc formacion
    lda #0
    sta VID_ADDR_LO
    lda #AREA_BG0 | $04
    sta VID_ADDR_HI
    ldy #0
@f: lda (form_ptr),y
    sta VID_INC
    iny
    cpy #192
    bne @f
    rts
.endproc

; tp -> lista de (entrada, lo, hi) acabada en $FF
.proc pal_pon
    ldy #0
@l: lda (tp),y
    cmp #$FF
    beq @f
    sta VID_PAL_PTR
    iny
    lda (tp),y
    sta VID_PAL_LO
    iny
    lda (tp),y
    sta VID_PAL_HI
    iny
    bne @l
@f: rts
.endproc

.rodata
nav_a: GFX_FLOTA_A
fa0:   GFX_FORM_A0
fa1:   GFX_FORM_A1
pala:  GFX_PALF_A
palb:  GFX_PALF_B
