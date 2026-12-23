; Nebulosa: el color de fondo (entrada 15 de la paleta) cambia cada 8 líneas con
; la interrupción de línea. Un degradado de azul noche a violeta y verde azulado.
.include "hardware.s"
.include "gfx.inc"
.export neb_init, neb_def, sky_lo, sky_hi, cielo_lo, cielo_hi, pv, pd
.exportzp nb_gb, nb_r
.zeropage
nb_i: .res 1
nb_gb: .res 1               ; destello: se suma al verde/azul del cielo
nb_r:  .res 1               ; latido: se suma al rojo
.bss
sky_lo: .res N_CIELO
sky_hi: .res N_CIELO
pv: .res 6                  ; paleta 6 (colores 1-3) por encima del decorado: estrellas vivas
pd: .res 6                  ; y desde la línea 148: el decorado
.code
.proc neb_init
    sei
    jsr neb_def
    lda #<irq_cielo
    sta IRQ_VEC
    lda #>irq_cielo
    sta IRQ_VEC+1
    lda #0
    sta nb_i
    lda cielo_l
    sta IRQ_LINE
    lda #$03
    sta IRQ_STAT
    lda #$02
    sta IRQ_CTRL
    cli
    rts
.endproc

.proc irq_cielo
    pha
    txa
    pha
    lda #15
    sta VID_PAL_PTR
    ldx nb_i
    lda sky_lo,x
    clc
    adc nb_gb
    sta VID_PAL_LO
    lda sky_hi,x
    clc
    adc nb_r
    sta VID_PAL_HI
    cpx #0
    bne @nv
    .repeat 3, I            ; arriba: estrellas
    lda #41+I
    sta VID_PAL_PTR
    lda pv+I*2
    sta VID_PAL_LO
    lda pv+I*2+1
    sta VID_PAL_HI
    .endrepeat
    jmp @nd
@nv: cpx #18                 ; línea 148: decorado
    bne @nd
    .repeat 3, I
    lda #41+I
    sta VID_PAL_PTR
    lda pd+I*2
    sta VID_PAL_LO
    lda pd+I*2+1
    sta VID_PAL_HI
    .endrepeat
@nd: inx
    cpx #N_CIELO
    bcc @n
    ldx #0
@n: stx nb_i
    lda cielo_l,x
    sta IRQ_LINE
    lda #$02
    sta IRQ_STAT
    pla
    tax
    pla
    rti
.endproc

.code
; Cielo y colores originales.
.proc neb_def
    lda #0
    sta nb_gb
    sta nb_r
    ldx #N_CIELO-1
@c: lda cielo_lo,x
    sta sky_lo,x
    lda cielo_hi,x
    sta sky_hi,x
    dex
    bpl @c
    ldx #5
@p: lda pv_def,x
    sta pv,x
    sta pd,x
    dex
    bpl @p
    rts
.endproc

.rodata
pv_def: .byte $68,$06, $D9,$0F, $FF,$0F
cielo_l:  GFX_CIELO_L
cielo_lo: GFX_CIELO_LO
cielo_hi: GFX_CIELO_HI
