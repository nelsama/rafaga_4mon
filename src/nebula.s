; Nebulosa: el color de fondo (entrada 15 de la paleta) cambia cada 8 líneas con
; la interrupción de línea. Un degradado de azul noche a violeta y verde azulado.
.include "hardware.s"
.include "gfx.inc"
.export neb_init
.zeropage
nb_i: .res 1
.code
.proc neb_init
    sei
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
    lda cielo_lo,x
    sta VID_PAL_LO
    lda cielo_hi,x
    sta VID_PAL_HI
    inx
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

.rodata
cielo_l:  GFX_CIELO_L
cielo_lo: GFX_CIELO_LO
cielo_hi: GFX_CIELO_HI
